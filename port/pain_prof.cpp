/* PAIN_PROF=<start s>:<seconds>:<path> -- a whole-process sampling profiler.
 *
 * Every ~1 ms it suspends each other thread of the process, reads its RIP and
 * resumes it, then writes "<host tid> <thread name> <rva hex> <samples>" lines.
 * RVAs resolve against PainRecomp.map (lld-link /MAP) with work\prof_report.py,
 * which turns lifted func_XXXXXXXX symbols back into guest addresses. */
#include <windows.h>
#include <tlhelp32.h>
#include <stdio.h>
#include <stdlib.h>
#include <map>
#include <string>
#include <thread>
#include <vector>

/* Unwind a suspended thread's context: the first frame inside the image (bit 63
 * set when the sample itself was outside it) and up to depth_n further in-image
 * callers. A garbage frame can make RtlVirtualUnwind read unmapped memory, so
 * the whole walk runs under SEH and a fault just drops the sample. No C++
 * objects here: __try needs a frame without unwinding destructors. */
static int prof_unwind(CONTEXT* c, uintptr_t base, uintptr_t image_size, int depth_n,
                       uintptr_t* leaf, uintptr_t* chain, int* nchain)
{
    __try {
        uintptr_t rip = (uintptr_t)c->Rip, tag = 0;
        for (int depth = 0; depth < 48 && (rip < base || rip - base >= image_size); depth++) {
            tag = (uintptr_t)1 << 63;
            DWORD64 ib = 0;
            PRUNTIME_FUNCTION fe = RtlLookupFunctionEntry(c->Rip, &ib, NULL);
            if (!fe) { c->Rip = *(DWORD64*)c->Rsp; c->Rsp += 8; }   /* leaf frame */
            else { PVOID hd = NULL; DWORD64 ef = 0;
                   RtlVirtualUnwind(UNW_FLAG_NHANDLER, ib, c->Rip, fe, c, &hd, &ef, NULL); }
            rip = (uintptr_t)c->Rip;
            if (!rip) break;
        }
        const int in = rip >= base && rip - base < image_size;
        *leaf = in ? ((rip - base) | tag) : (((uintptr_t)1 << 63) | 0xFFFFFFFu);
        if (depth_n > 0 && in) {
            chain[(*nchain)++] = rip - base;
            for (int d = 0; d < 64 && *nchain <= depth_n && *nchain < 16; d++) {
                DWORD64 ib = 0;
                PRUNTIME_FUNCTION fe = RtlLookupFunctionEntry(c->Rip, &ib, NULL);
                if (!fe) break;
                PVOID hd = NULL; DWORD64 ef = 0;
                RtlVirtualUnwind(UNW_FLAG_NHANDLER, ib, c->Rip, fe, c, &hd, &ef, NULL);
                uintptr_t r = (uintptr_t)c->Rip;
                if (!r) break;
                if (r >= base && r - base < image_size) chain[(*nchain)++] = r - base;
            }
        }
        return 1;
    } __except (EXCEPTION_EXECUTE_HANDLER) {
        *nchain = 0;
        return 0;
    }
}

static int s_depth_override;   /* pain_prof_trigger: call chains without PAIN_PROF_DEPTH */
static void prof_run(double start, double secs, std::string path)
{
    /* start < 0: wait for "<path>.go" to appear (the test driver creates it once
     * the level is on screen) instead of a fixed delay. */
    if (start < 0) {
        const std::string go = path + ".go";
        while (GetFileAttributesA(go.c_str()) == INVALID_FILE_ATTRIBUTES) Sleep(100);
    } else
        Sleep((DWORD)(start * 1000.0));
    const DWORD self = GetCurrentThreadId();
    const DWORD pid = GetCurrentProcessId();
    const uintptr_t base = (uintptr_t)GetModuleHandleW(NULL);
    const IMAGE_NT_HEADERS* nt = (const IMAGE_NT_HEADERS*)
        (base + ((const IMAGE_DOS_HEADER*)base)->e_lfanew);
    const uintptr_t image_size = nt->OptionalHeader.SizeOfImage;
    std::map<std::pair<DWORD, uintptr_t>, unsigned> hist;
    std::map<DWORD, std::string> names;
    std::map<DWORD, HANDLE> handles;
    std::map<std::string, unsigned> chains;
    int depth_n = s_depth_override;
    { const char* e = getenv("PAIN_PROF_DEPTH"); if (e) depth_n = atoi(e); }
    fprintf(stderr, "[prof] sampling %.1f s\n", secs);
    const ULONGLONG end = GetTickCount64() + (ULONGLONG)(secs * 1000.0);
    unsigned rounds = 0;
    timeBeginPeriod(1);
    while (GetTickCount64() < end) {
        if ((rounds++ & 255) == 0) {           /* refresh the thread list */
            HANDLE snap = CreateToolhelp32Snapshot(TH32CS_SNAPTHREAD, 0);
            THREADENTRY32 te; te.dwSize = sizeof te;
            if (snap != INVALID_HANDLE_VALUE && Thread32First(snap, &te)) {
                do {
                    if (te.th32OwnerProcessID != pid || te.th32ThreadID == self) continue;
                    if (handles.count(te.th32ThreadID)) continue;
                    HANDLE h = OpenThread(THREAD_SUSPEND_RESUME | THREAD_GET_CONTEXT |
                                          THREAD_QUERY_LIMITED_INFORMATION, FALSE, te.th32ThreadID);
                    if (!h) continue;
                    handles[te.th32ThreadID] = h;
                    PWSTR desc = NULL;
                    char nm[128] = "?";
                    if (SUCCEEDED(GetThreadDescription(h, &desc)) && desc && desc[0])
                        WideCharToMultiByte(CP_UTF8, 0, desc, -1, nm, sizeof nm, NULL, NULL);
                    if (desc) LocalFree(desc);
                    names[te.th32ThreadID] = nm;
                } while (Thread32Next(snap, &te));
            }
            if (snap != INVALID_HANDLE_VALUE) CloseHandle(snap);
        }
        for (auto& kv : handles) {
            /* Nothing that can take a lock (heap, CRT) while the thread is
             * suspended: if it held that lock, the profiler -- and with it the
             * whole process -- would deadlock. Collect into locals, resume,
             * then record. */
            uintptr_t leaf = 0, chain[16]; int nchain = 0; bool ok = false;
            if (SuspendThread(kv.second) == (DWORD)-1) continue;
            CONTEXT c; c.ContextFlags = CONTEXT_FULL;
            const bool got = GetThreadContext(kv.second, &c) != 0;
            ResumeThread(kv.second);
            /* Unwind AFTER the resume: RtlLookupFunctionEntry takes the function-
             * table lock, and a thread suspended inside exception dispatch (the
             * VM's demand-commit faults) holds it -- the profiler then waited on
             * it for ever and never wrote its file. A thread blocked in a wait
             * (the case that needs unwinding) has not moved; a running one may
             * have, and the walk is under SEH, so the cost is a stray sample. */
            if (got)
                ok = prof_unwind(&c, base, image_size, depth_n, &leaf, chain, &nchain) != 0;
            if (!ok) continue;
            hist[{kv.first, leaf}]++;
            if (nchain) {
                char key[320]; int kl = 0;
                for (int i = 0; i < nchain && kl < (int)sizeof key - 20; i++)
                    kl += snprintf(key + kl, sizeof key - kl, i ? ",%llx" : "%llx", (unsigned long long)chain[i]);
                chains[std::to_string(kv.first) + " " + key]++;
            }
        }
        Sleep(1);
    }
    timeEndPeriod(1);
    FILE* f = fopen(path.c_str(), "w");
    if (!f) { fprintf(stderr, "[prof] cannot write %s\n", path.c_str()); return; }
    for (auto& kv : hist)
        fprintf(f, "%lu %s %llx %u\n", (unsigned long)kv.first.first,
                names[kv.first.first].c_str(), (unsigned long long)kv.first.second, kv.second);
    for (auto& kv : chains) fprintf(f, "C %s %u\n", kv.first.c_str(), kv.second);
    fclose(f);
    fprintf(stderr, "[prof] wrote %zu entries (%u rounds) to %s\n", hist.size(), rounds, path.c_str());
}

/* A sample of every thread on demand (the renderer-stall watchdog in main.cpp): `secs` from now
 * into `path`, call chains 12 deep. One at a time. */
extern "C" void pain_prof_trigger(double secs, const char* path)
{
    static volatile long busy = 0;
    if (InterlockedExchange(&busy, 1)) return;
    s_depth_override = 12;
    std::string p(path);
    std::thread([secs, p]() { prof_run(0.0, secs, p); InterlockedExchange(&busy, 0); }).detach();
}

#ifdef PAIN_PGO_GEN
/* Instrumented (-fprofile-generate) builds only: the game is normally killed by its test scripts, so the
 * profile runtime's atexit write never happens. PAIN_PGO_DUMP=<file>: whenever that file appears, write
 * the .profraw (LLVM_PROFILE_FILE) now and delete it. */
extern "C" int __llvm_profile_write_file(void);
extern "C" void __llvm_profile_reset_counters(void);
static void pgo_dump_watch(std::string trig)
{
    for (;;) {
        Sleep(250);
        if (GetFileAttributesA(trig.c_str()) == INVALID_FILE_ATTRIBUTES) continue;
        DeleteFileA(trig.c_str());
        int r = __llvm_profile_write_file();
        fprintf(stderr, "[pgo] profile written (%d)\n", r);
    }
}
#endif

extern "C" void pain_prof_start(void)
{
#ifdef PAIN_PGO_GEN
    if (const char* t = getenv("PAIN_PGO_DUMP")) std::thread(pgo_dump_watch, std::string(t)).detach();
#endif
    const char* e = getenv("PAIN_PROF");
    if (!e) return;
    double start = 0, secs = 0; int used = 0;
    if (sscanf(e, "%lf:%lf:%n", &start, &secs, &used) < 2 || !used) {
        fprintf(stderr, "[prof] PAIN_PROF=<start s>:<seconds>:<path>\n");
        return;
    }
    std::thread(prof_run, start, secs, std::string(e + used)).detach();
}
