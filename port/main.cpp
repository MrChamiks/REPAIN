/*
 * ps3recomp game project -- entry point template.
 *
 * This is the runner. It boots a lifted title through the toolkit's PPU
 * scaffold: allocate the flat guest VM, load the PPU ELF named on the command
 * line, register the lifted function table and the HLE NID handlers, start a
 * frame clock, and dispatch the entry OPD.
 *
 * The scaffold does the work; nothing below reimplements it. ppu_load_elf,
 * ppu_recomp_register, ppu_hle_init, ppu_sysprx_register, ppu_fs_register,
 * lv2_init_syscalls and ppu_run all come from the toolkit, compiled into this
 * project from PS3RECOMP_DIR (see CMakeLists.txt). What is left here is the
 * part a port owns: which backend to present through, how the frame clock is
 * paced, and whatever diagnostics the title turns out to need.
 *
 * runtime/ppu/tests/boot_main.cpp in the toolkit is the same boot in its
 * fully-instrumented form -- crash filter, hang watchdog, guest-PC sampling
 * profiler. Read it when a boot goes wrong; copy from it what the title
 * needs. It is deliberately not what a fresh project starts with.
 *
 * The one part that IS duplicated from it is the frame clock below, because a
 * port is expected to change its pacing and a shared one would be the wrong
 * shape for that. It was copied faithfully, comments and all. If a pacing bug
 * is fixed in one of the two, look at the other.
 *
 * This builds on Windows, macOS and Linux. CI builds and runs it against the
 * boot smoke title on the last two, and compile-checks it against clang-cl on
 * the first (tools/check_ppu_scaffold.py).
 */

/* The lifter's generated header, which declares ppu_context and the function
 * table. It comes first: everything below is written against that struct. */
#include "ppu_recomp.h"
#include "ps3emu/ps3_ftrace.h"   /* PS3_FT_REF_WAIT */
extern "C" uint32_t ps3_current_guest_tid(void);

/* The Win32 names -- Sleep, GetTickCount64, CreateThread, InterlockedIncrement,
 * VirtualAlloc, the scalar typedefs -- from one place. On Windows this is a
 * passthrough to <windows.h>; off Windows the toolkit's shim supplies the same
 * names over pthreads and mmap, so the call sites below are written once. */
#include "win32_compat.h"

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#ifndef _WIN32
#include <sys/mman.h>   /* mmap: the guest arena, see alloc_guest_vm */
#endif

#ifdef _WIN32
/* timeBeginPeriod: <windows.h> arrives with WIN32_LEAN_AND_MEAN set, which
 * excludes the multimedia timer API, so it is asked for by name -- and after
 * windows.h, since timeapi.h uses UINT. No shim exists off Windows because
 * there is nothing to shim: the 15.6 ms default timer granularity this works
 * around is a Windows problem. */
#include <timeapi.h>
#include <dwmapi.h>      /* DwmGetCompositionTimingInfo: the display refresh for the vblank beat */
#include <math.h>
#pragma comment(lib, "dwmapi.lib")
#endif

/* ---------------------------------------------------------------------------
 * What the scaffold gives this file
 * -----------------------------------------------------------------------*/
extern "C" {
uint32_t ppu_load_elf(const char* path);      /* ELF -> guest RAM, returns entry OPD */
void     ppu_recomp_register(void);           /* generated: lifted table -> address map */
void     ppu_hle_init(void);                  /* firmware import NID -> HLE handler */
void     ppu_sysprx_register(void);           /* boot-critical CRT (sys_initialize_tls, ...) */
void     ppu_fs_register(void);               /* cellFs over the real game directory */
void     pain_prx_register_hle(void);         /* pain_prx.cpp: level-script PRX loading */
extern "C" void ppu_vm_inline_refresh(void);   /* ppu_loader.cpp: inline-access spans */
extern "C" int rsx_setting_int(const char* key, int def);   /* rsx_d3d12_backend.c: repain_settings.ini */
extern "C" void pain_prof_start(void);      /* pain_prof.cpp: PAIN_PROF sampling profiler */
extern "C" int g_spu_fast_float;           /* spu_workload.c: SPU threads switch MXCSR (SPU_FAST_FLOAT) */
void     lv2_init_syscalls(void);             /* the lv2 syscall table */
int      ppu_run(uint32_t entry_opd, uint32_t stack_top);

/* This project's own: load whatever real system PRX modules the title needs
 * into guest RAM and register their exports. stubs.cpp has the empty version
 * a game with no lifted PRX wants. */
void     ps3_load_prx_modules(void);

extern const char* ppu_vfs_root;              /* host dir the PS3 mount points map into */

/* The status the guest handed to sys_process_exit. A title that exits that way
 * never returns through ppu_run, so this is only read on the path where the
 * entry function unwound instead. */
extern int     g_sys_process_exit_called;
extern int32_t g_sys_process_exit_code;

/* Host-provided symbols the runtime and the HLE libraries link against. */
uint8_t* vm_base = nullptr;
extern uint32_t ppu_vm_size;                  /* ppu_loader.cpp: the OOB guard */

/* Guest-callback dispatch. g_ps3_guest_caller is the hook the HLE runtime
 * calls back into recompiled code through -- cellSysutil events and the GCM
 * vblank/flip handlers. ppu_guest_call does the OPD -> dispatch. */
typedef void (*ps3_guest_caller_fn)(uint32_t, uint64_t, uint64_t, uint64_t, uint64_t,
                                    uint64_t, uint64_t, uint64_t, uint64_t);
extern ps3_guest_caller_fn g_ps3_guest_caller;
uint64_t ppu_guest_call(uint32_t, uint64_t, uint64_t, uint64_t, uint64_t,
                        uint64_t, uint64_t, uint64_t, uint64_t);

/* The GCM half of the frame clock. */
void     cellGcmTickVBlank(void);
void     cellGcmTickFlip(void);
void     cellGcmTickFlipIfReached(void);
void     ppu_gcm_pump(void);                  /* deliver pending vblank/flip/user handlers */
int      cellGcm_take_flip_pending(void);
void     cellGcm_rsx_process_fifo(void);      /* drain get -> put */
void     cellGcm_fifo_kick_wait(unsigned ms);  /* idle wait, cut short by a fence poll */
unsigned cellGcm_flip_request_count(void);
unsigned rsx_dbg_last_draws(void);          /* draws in the last replayed frame */
extern "C" void* rsx_window_handle(void);  /* rsx_d3d12_backend.c: the game window */
extern "C" void gcm_stuck_report(void);     /* cellGcmSys.c: FIFO state + walker history */
extern "C" void rsx_d3d12_stall_report(void);   /* rsx_d3d12_backend.c: pending draws, vertex ring, flips */
extern "C" void linewatch_dump(void);        /* spu_coherency.c: LINEWATCH ring */
extern "C" void spu_atomic_ring_dump_all(void); /* spu_channels.c: ATOMIC_RING lines */
extern "C" void sys_event_history_dump(void); /* sys_event.c: recent event-queue pushes/receives, blocked receivers */
extern "C" volatile long g_rsx_flips_total;       /* rsx_d3d12_backend.c: presents handed to the backend */
extern "C" void pain_prof_trigger(double secs, const char* path);   /* pain_prof.cpp */
}

/* ---------------------------------------------------------------------------
 * RSX present backend
 * -----------------------------------------------------------------------*/
/* D3D12 on Windows, Metal on Apple, and the null backend's headless software
 * path anywhere else -- the same selection runtime/host/host_posix.c and the
 * toolkit's boot harness make. All three expose the same three entry points,
 * so the frame clock below is backend-agnostic. */
#if defined(_WIN32)
extern "C" int  rsx_d3d12_backend_init(uint32_t w, uint32_t h, const char* title);
extern "C" void rsx_d3d12_backend_present(void);
extern "C" int  rsx_d3d12_backend_pump_messages(void);
#  define rsx_backend_init    rsx_d3d12_backend_init
#  define rsx_backend_present rsx_d3d12_backend_present
#  define rsx_backend_pump    rsx_d3d12_backend_pump_messages
#  define RSX_BACKEND_NAME    "D3D12"
#elif defined(__APPLE__)
extern "C" int  rsx_metal_backend_init(uint32_t w, uint32_t h, const char* title);
extern "C" void rsx_metal_backend_present(void);
extern "C" int  rsx_metal_backend_pump_messages(void);
#  define rsx_backend_init    rsx_metal_backend_init
#  define rsx_backend_present rsx_metal_backend_present
#  define rsx_backend_pump    rsx_metal_backend_pump_messages
#  define RSX_BACKEND_NAME    "Metal"
#else
extern "C" int  rsx_null_backend_init(uint32_t w, uint32_t h, const char* title);
extern "C" void rsx_null_backend_present(void);
extern "C" int  rsx_null_backend_pump_messages(void);
#  define rsx_backend_init    rsx_null_backend_init
#  define rsx_backend_present rsx_null_backend_present
#  define rsx_backend_pump    rsx_null_backend_pump_messages
#  define RSX_BACKEND_NAME    "null (headless software)"
#endif

/* ---------------------------------------------------------------------------
 * Configuration
 * -----------------------------------------------------------------------*/
/* The flat VM must span every region the PS3 memory map uses, not just the
 * game image: sys_ppu_thread_create puts thread stacks at 0xD0000000, so a
 * smaller arena makes every spawned thread's stack access out of bounds. */
#define VM_SIZE       0x100010000ull   /* the full 32-bit guest space + a 64K guard */
#define STACK_TOP     0x0FF00000u      /* main-thread stack, below the 0x10000000 segment */
#define WINDOW_WIDTH  1280
#define WINDOW_HEIGHT 720

/* ---------------------------------------------------------------------------
 * Frame clock
 * -----------------------------------------------------------------------*/
/* On real hardware the RSX raises a vblank interrupt about 60 times a second
 * and that is what drives the game's frame loop. With no RSX it is synthesized
 * here: a host thread calls cellGcmTickVBlank/TickFlip, which invoke the
 * handlers the guest registered, and drains the GCM FIFO. Without this the
 * title initialises, registers its handlers and then waits forever.
 *
 * The ticks are driven off real elapsed time rather than off how long present()
 * took. A hidden or occluded window makes present block hard, and pacing the
 * ticks behind it paces the whole game behind it. */
static volatile LONG g_frames_presented = 0;

/* Frames handed to the backend at a guest FLIP boundary -- one per frame the
 * guest actually finished. The presents made before the guest's first flip, so
 * a fresh window is not left blank through a long boot, carry no guest frame
 * and are deliberately not counted. */
extern "C" unsigned ppu_boot_frames_presented(void)
{
    return (unsigned)g_frames_presented;
}

static void present_guest_frame(void)
{
    rsx_backend_present();
    /* This thread increments and guest threads read, so interlocked rather
     * than a volatile ++, which on arm64 is neither atomic nor a fence. */
    InterlockedIncrement(&g_frames_presented);
}

/* VBLANK_THREAD=1 (PAIN default; =0 disables): the 59.94 Hz vblank beat on its own thread,
 * on a high-resolution timer. On the frame clock it shared a thread with the
 * FIFO drain, so a frame's drain (several to ~30 ms) held the beat back and the
 * missed ticks then fired in a burst; PAIN's vblank handler is its 30 FPS
 * limiter (semaphore 2 at two handler calls), and a late beat made a 40 ms
 * frame wait for a 50 ms one. Flips still complete on the frame clock. */
static volatile LONG g_vblank_thread_on = 0;

static DWORD WINAPI vblank_clock(LPVOID)
{
#ifndef CREATE_WAITABLE_TIMER_HIGH_RESOLUTION
#define CREATE_WAITABLE_TIMER_HIGH_RESOLUTION 0x00000002
#endif
    SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_TIME_CRITICAL);
    HANDLE tm = CreateWaitableTimerExW(NULL, NULL, CREATE_WAITABLE_TIMER_HIGH_RESOLUTION, TIMER_ALL_ACCESS);
    LARGE_INTEGER f, c;
    QueryPerformanceFrequency(&f);
    QueryPerformanceCounter(&c);
    /* VBLANK_HZ=<hz> (test): another beat rate. PAIN's limiter posts semaphore 2
     * every second handler call, so 119.88 lets the game run up to 60 FPS. */
    double hz = 60000.0 / 1001.0;   /* 59.94 Hz */
    /* Beat on the display's own refresh (DWM), divided down to ~60 Hz: the 60 FPS
     * interpolation presents twice per 30 FPS game frame at the display's pace, and a
     * beat a hair off it (59.94 against a 120.00 Hz panel, or the reverse) let the
     * present queue drain or fill every ~17 s -- a frame held one refresh too long. */
    { DWM_TIMING_INFO ti; memset(&ti, 0, sizeof ti); ti.cbSize = sizeof ti;
      if (SUCCEEDED(DwmGetCompositionTimingInfo(NULL, &ti)) && ti.rateRefresh.uiDenominator) {
          const double disp = (double)ti.rateRefresh.uiNumerator / ti.rateRefresh.uiDenominator;
          const double n = floor(disp / 60.0 + 0.5);
          /* Only a panel close to a whole multiple of 60 Hz (60, 120, 180, 240...; others keep 59.94). A 165 Hz
           * panel gave 165 / 3 = 55 Hz, and PAIN's limiter (a frame every second beat) then ran the
           * whole game at 27.5 FPS, 8 % slow; 155-195 Hz panels all landed in the old 50-65 window. */
          if (n >= 1.0 && fabs(disp / n - 60.0) < 1.0) hz = disp / n;
          fprintf(stderr, "[vblank] display %.3f Hz -> guest beat %.3f Hz\n", disp, hz);
      } }
    { const char* e = getenv("VBLANK_HZ"); if (e && atof(e) > 1.0) hz = atof(e); }
    double period = (double)f.QuadPart / hz;
    unsigned beats = 0;
    double next = (double)c.QuadPart + period;
    for (;;) {
        QueryPerformanceCounter(&c);
        double left = next - (double)c.QuadPart;
        if (left > 0) {
            LONGLONG hns = (LONGLONG)(left * 1e7 / (double)f.QuadPart);
            if (tm && hns > 0) {
                LARGE_INTEGER due; due.QuadPart = -hns;
                SetWaitableTimer(tm, &due, 0, NULL, NULL, FALSE);
                WaitForSingleObject(tm, INFINITE);
            } else if (!tm) {
                Sleep(1);
                continue;
            }
        }
        cellGcmTickVBlank();
        /* VBLANK_DELIVER (default on): run the handlers here, on the beat. Left to
         * the next guest HLE call or usleep, the beat that releases a light frame
         * landed 5-7 ms late whenever the main thread was itself asleep on the
         * limiter (only the mixer/timer threads pumped). ppu_guest_call runs
         * from a host thread; ppu_gcm_pump serializes against guest pumps. */
        { static int dl = -1;
          if (dl < 0) { const char* e = getenv("VBLANK_DELIVER"); dl = (e && *e == '0') ? 0 : 1; }
          if (dl) ppu_gcm_pump(); }
        next += period;
        /* Follow the monitor the window is on. With mixed refresh rates (a 120 Hz main screen, a 59 Hz second
         * one) the DWM rate above is the main screen's, but vsynced presents wait for the window's own monitor:
         * a beat faster than that monitor filled the present queue and throttled the game (~100 frames over
         * 34 ms in 8 s). Checked every ~2 s, so a window dragged across is followed too; only a different class
         * of rate (> 0.5 Hz apart) replaces the DWM value, which is the more exact one. */
        if (++beats % 120 == 0 && !getenv("VBLANK_HZ")) {
            HWND w = (HWND)rsx_window_handle();
            MONITORINFOEXA mi; mi.cbSize = sizeof mi; DEVMODEA dm; memset(&dm, 0, sizeof dm); dm.dmSize = sizeof dm;
            if (w && GetMonitorInfoA(MonitorFromWindow(w, MONITOR_DEFAULTTONEAREST), (MONITORINFO*)&mi)
                && EnumDisplaySettingsA(mi.szDevice, ENUM_CURRENT_SETTINGS, &dm) && dm.dmDisplayFrequency > 1) {
                double disp = dm.dmDisplayFrequency;
                if (dm.dmDisplayFrequency % 60 == 59) disp = (disp + 1.0) * 1000.0 / 1001.0;   /* 59 = 59.94 */
                const double n = floor(disp / 60.0 + 0.5);
                const double want = (n >= 1.0 && fabs(disp / n - 60.0) < 1.0) ? disp / n : 60000.0 / 1001.0;
                /* 0.01, not 0.5: 59.94 vs 60 is a real mismatch (a dropped or doubled frame every ~17 s), and the
                 * fallback beat for a primary that is no multiple of 60 Hz (165 Hz) is 59.94 */
                if (fabs(want - hz) > 0.01) {
                    fprintf(stderr, "[vblank] window on %s (%u Hz): guest beat %.3f -> %.3f Hz\n", mi.szDevice,
                            (unsigned)dm.dmDisplayFrequency, hz, want);
                    hz = want; period = (double)f.QuadPart / hz;
                }
            }
        }
        QueryPerformanceCounter(&c);
        if ((double)c.QuadPart - next > 8 * period) next = (double)c.QuadPart + period;   /* resync */
    }
    return 0;
}

/* PAIN_PLACE (default on; =0 off): give the hot host threads ideal processors on
 * DISTINCT physical cores. With ~10 busy threads on 8C/16T, the scheduler now and
 * then put two of them (the main PPU thread, a job-203 lane, the RSX drain) on
 * the two SMT siblings of one core, and both ran ~30% slower: the same heavy
 * view measured 22 or 27 FPS from one run to the next. A soft hint
 * (SetThreadIdealProcessor), not an affinity mask. Slots: 0 main PPU thread,
 * 1-3 SecondSpurs lanes (job 203), 4 RSX frame clock, 5 D3D replay, 6-8
 * MainSpurs lanes, 9 ThirdSpurs, 10+ SecondSpurs lanes past the third. Logical CPUs 2k/2k+1 are taken to be SMT
 * siblings (Windows numbers them that way). */
/* PAIN_MAIN_CORE=2: the last physical core (highest CoreIndex) for the calling thread alone. The process default
 * CPU set (every thread without a set of its own, the ones created later included) is all the other CPUs. */
static void pain_reserve_main_core(DWORD cores)
{
    (void)cores;
    ULONG len = 0;
    GetSystemCpuSetInformation(NULL, 0, &len, GetCurrentProcess(), 0);
    if (!len) return;
    char* buf = (char*)malloc(len);
    if (!buf) return;
    if (!GetSystemCpuSetInformation((PSYSTEM_CPU_SET_INFORMATION)buf, len, &len, GetCurrentProcess(), 0)) { free(buf); return; }
    int last = -1;
    for (ULONG o = 0; o < len; o += ((PSYSTEM_CPU_SET_INFORMATION)(buf + o))->Size) {
        const PSYSTEM_CPU_SET_INFORMATION s = (PSYSTEM_CPU_SET_INFORMATION)(buf + o);
        if (s->Type == CpuSetInformation && s->CpuSet.Group == 0 && (int)s->CpuSet.CoreIndex > last) last = s->CpuSet.CoreIndex;
    }
    ULONG mine[8], rest[256]; ULONG nm = 0, nr = 0;
    for (ULONG o = 0; o < len; o += ((PSYSTEM_CPU_SET_INFORMATION)(buf + o))->Size) {
        const PSYSTEM_CPU_SET_INFORMATION s = (PSYSTEM_CPU_SET_INFORMATION)(buf + o);
        if (s->Type != CpuSetInformation) continue;
        if (s->CpuSet.Group == 0 && (int)s->CpuSet.CoreIndex == last) { if (nm < 8) mine[nm++] = s->CpuSet.Id; }
        else if (nr < 256) rest[nr++] = s->CpuSet.Id;
    }
    free(buf);
    if (!nm || !nr) return;
    const BOOL a = SetProcessDefaultCpuSets(GetCurrentProcess(), rest, nr);
    const BOOL b = SetThreadSelectedCpuSets(GetCurrentThread(), mine, nm);
    fprintf(stderr, "[place] main PPU thread alone on core %d (%lu CPU sets; the rest of the process on %lu): %s\n",
            last, nm, nr, a && b ? "ok" : "FAILED");
}

extern "C" void cellPad_host_rumble_off(void);   /* cellPad.c: PlayStation pads' motors off */

extern "C" void pain_thread_place(int slot)
{
    static int on = -1;
    if (on < 0) { const char* e = getenv("PAIN_PLACE"); on = !(e && *e == '0'); }
    if (!on || slot < 0) return;
    DWORD n = GetActiveProcessorCount(ALL_PROCESSOR_GROUPS);
    /* A process limited to fewer logical CPUs (PAIN_AFFINITY, or a launcher's affinity) places its threads
     * as on a machine that size, so PAIN_AFFINITY=FF reproduces a 4C/8T layout. The slots below index the
     * mask's own CPUs (allowed[]), so a mask that does not start at CPU 0 (0xFFFC: a tool keeping CPU 0-1
     * for itself) or has holes keeps every hint inside it. */
    DWORD allowed[64]; DWORD na = 0;
    { DWORD_PTR pm = 0, sm = 0;
      if (GetProcessAffinityMask(GetCurrentProcess(), &pm, &sm) && pm && pm != sm) {
          for (DWORD b = 0; b < 64 && b < 8 * sizeof(DWORD_PTR); b++) if (pm & ((DWORD_PTR)1 << b)) allowed[na++] = b;
          if (na < n) n = na;
      } }
    if (n < 4) return;
    auto cpu_of = [&](DWORD idx) -> DWORD { return na ? allowed[idx % na] : idx; };
    const DWORD cores = (n >= 8 && !(n & 1)) ? n / 2 : n, step = cores == n ? 1 : 2;
    /* Slots 10 and up (the SecondSpurs lanes past the third, cellSpurs.c) never share the main PPU thread's
     * core (slot 0) or the frame clock's (slot 4): they wrap over the other cores. Plain "slot % cores"
     * put a 4th job-203 lane on slot 4's core on 6C/12T and 8C/16T, and on slot 0's on 4C/8T. */
    if (slot >= 10) {
        DWORD c = (DWORD)slot % cores;
        for (DWORD k = 0; k < cores && (c == 0 || c == 4 % cores); k++) c = (c + 1) % cores;
        SetThreadIdealProcessor(GetCurrentThread(), cpu_of(c * step));
        return;
    }
    /* More slots than cores (the extra SPURS lanes: MainSpurs 6.., ThirdSpurs 9..):
     * slot % cores wraps slot 8 onto the main thread's own logical CPU and slot 9
     * onto the first job-203 lane's. PAIN_PLACE_OVF=1: overflow slots take the SMT
     * siblings of the last cores instead (measured WORSE, 27 Oct); =2: no hint for
     * them at all, the scheduler places them. */
    static int ovf = -1;
    if (ovf < 0) { const char* e = getenv("PAIN_PLACE_OVF"); ovf = e && *e ? atoi(e) : 0; }
    if (slot >= (int)cores && step == 2 && ovf == 2) return;
    DWORD cpu;
    if (ovf != 1 || slot < (int)cores || step == 1) cpu = (DWORD)(slot % (int)cores) * step;
    else cpu = (cores - 1 - (DWORD)(slot - (int)cores) % cores) * 2 + 1;
    SetThreadIdealProcessor(GetCurrentThread(), cpu_of(cpu));
    /* PAIN_MAIN_CORE=1: a whole physical core (the last one) for the main PPU
     * thread -- hard affinity to its first logical CPU -- and every other placed
     * thread kept off both of its logical CPUs. Some runs slip into a slow mode
     * where the main thread itself computes ~40 instead of ~27 ms per heavy
     * frame (27 Oct): an SMT sibling or a shared core, with ~12 hot threads on
     * 8 cores and only soft hints. */
    { static int mc = -1;
      if (mc < 0) { const char* e = getenv("PAIN_MAIN_CORE"); mc = e && *e ? atoi(e) : 0; }
      /* PAIN_MAIN_CORE=2: the same core reserved through CPU Sets, which also covers the threads
       * nobody places (vertex-fetch worker, audio, the runtime's own): the process default set is
       * every CPU but the last core's two, the main thread's own set is exactly those two. */
      if (mc == 2 && step == 2) {
          static int done = 0;
          if (slot == 0 && !done) { done = 1; pain_reserve_main_core(cores); }
          return;
      }
      if (mc == 1 && step == 2 && n <= 64) {
          const DWORD_PTR all = (n == 64) ? ~(DWORD_PTR)0 : (((DWORD_PTR)1 << n) - 1);
          const DWORD_PTR core = (DWORD_PTR)3 << (2 * (cores - 1));
          if (slot == 0) SetThreadAffinityMask(GetCurrentThread(), (DWORD_PTR)1 << (2 * (cores - 1)));
          else SetThreadAffinityMask(GetCurrentThread(), all & ~core);
      } }
}

/* PAIN's main thread waits for the RSX by spinning on the GCM ref register
 * (func_0019199C, 0x191AFC) with no sleep; the lifted loop calls this instead
 * (work/recompiled/ppu_recomp_002.cpp). Same wait, but visible on the timeline
 * as PS3_FT_REF_WAIT, which a profile counts as main-thread work. */
extern "C" uint32_t vm_read32(uint64_t);
extern "C" void pain_ref_wait(uint32_t ea, uint32_t target)
{
    const uint64_t t0 = PS3_FT_ON() ? ps3_ft_now() : 0;
    const uint32_t r0 = vm_read32(ea);
    while ((int32_t)(vm_read32(ea) - target) < 0) YieldProcessor();
    if (t0) ps3_ft_span(PS3_FT_REF_WAIT, ps3_current_guest_tid(), target, r0, t0, ps3_ft_now());
}

/* Renderer-stall watchdog. ~1 boot in 15 never leaves the network-init screen's renderer: the game
 * logic runs on (save load, menus) but every frame has a single draw, forever (NOTES.md,
 * "Intermittent boot"); the same stall also hits after a level load (MovieLot, 28 Oct: the level's
 * last image stays on screen). Cause not found yet. 30 s in a row of flipping frames with at most
 * one draw: the FIFO state and the walker's recent jumps go to the log (gcm_stuck_report) and every
 * thread is sampled for 6 s into work\stall_prof_<n>.txt (work\prof_hang.py) -- once per stall,
 * three at most. A boot that never drew a menu (first 3 minutes, < 100 draws in any frame) then
 * ends with exit code 75 and PlayPain*.cmd starts the game again. PAIN_BOOT_WATCHDOG=0 disables it all. */
#define PAIN_EXIT_RESTART 75
static DWORD WINAPI boot_watchdog(LPVOID)
{
    const char* e = getenv("PAIN_BOOT_WATCHDOG");
    if (e && *e == '0') return 0;
    unsigned run = 0, last_flips = cellGcm_flip_request_count(), reports = 0, most = 0;
    /* PAIN_WATCHDOG_SECS / PAIN_WATCHDOG_DRAWS (30 / 1): the stretch and the draw ceiling (for tests) */
    const char* es = getenv("PAIN_WATCHDOG_SECS"); const unsigned secs = es ? (unsigned)atoi(es) : 30u;
    const char* ed = getenv("PAIN_WATCHDOG_DRAWS"); const unsigned ceil_d = ed ? (unsigned)atoi(ed) : 1u;
    /* PAIN_PROF_SLOW=<fps>: when a scene (> 1000 draws) runs under <fps> for 2 s in a row, sample every
     * thread for 4 s into work\slow_prof_<n>.txt (three at most, 20 s apart): where a slowdown that comes
     * and goes (debris piling up) spends its time, without guessing when to profile. */
    const char* esl = getenv("PAIN_PROF_SLOW"); const unsigned slow_fps = esl ? (unsigned)atoi(esl) : 0u;
    unsigned slow_run = 0, slow_n = 0; int slow_next = 0;
    long last_pres = g_rsx_flips_total;
    for (int t = 0;; t++) {
        Sleep(1000);
        const unsigned flips = cellGcm_flip_request_count();
        const unsigned fps = flips - last_flips;
        /* the game is presenting: guest flip requests, or the backend's own presents. In the stall
         * (26-27 Nov: ~39 presents a second, ~1 texture call each, no vertices) the guest's flip
         * counter stood still while the backend kept presenting -- the watchdog never fired. */
        const long pres = g_rsx_flips_total; const long pps = pres - last_pres; last_pres = pres;
        const int flowing = fps >= 10 || pps >= 10;
        last_flips = flips;
        const unsigned d = rsx_dbg_last_draws();
        if (d > most) most = d;
        if (slow_fps && d > 1000 && fps < slow_fps) {
            if (++slow_run >= 2 && slow_n < 3 && t >= slow_next) {
                char path[64]; snprintf(path, sizeof path, "slow_prof_%u.txt", ++slow_n);
                fprintf(stderr, "[slowprof] %u FPS for 2 s at t=%d s (%u draws): sampling 4 s into %s\n", fps, t, d, path);
                pain_prof_trigger(4.0, path);
                slow_next = t + 20; slow_run = 0;
            }
        } else slow_run = 0;
        /* Nothing presented at all (no guest flip, no backend present) while the game runs on: the
         * image is frozen -- the stall caught on 27 Nov, where the guest stopped requesting flips early
         * in the boot while its draws kept coming (the vertex ring filled, every draw was dropped).
         * Counted like the <= 1 draw stretch. */
        const int frozen = t >= 10 && fps == 0 && pps == 0;
        { static int wl = -1; if (wl < 0) { const char* e = getenv("PAIN_WATCHDOG_LOG"); wl = e && *e == '1'; }
          if (wl) fprintf(stderr, "[wdlog] t=%d flips/s=%u presents/s=%ld last draws=%u run=%u\n", t, fps, pps, d, run); }
        if (t < 10 || (!flowing && !frozen)) { run = 0; continue; }
        if (frozen || d <= ceil_d) run++; else run = 0;
        if (run == secs) {
            /* Restart only a boot that never drew a menu: once a level has shown, a restart throws
             * the session away (and an automated run in a level was killed this way, 28 Oct). */
            const int boot = t < 180 && most < 100;
            fprintf(stderr, "[watchdog] renderer stuck (%s) for %u s (t=%d s, most draws seen %u)%s\n",
                    frozen ? "nothing presented" : "<= 1 draw a frame", secs, t, most,
                    boot ? ": boot on the network-init renderer, exit 75 for a restart" : ": report only");
            gcm_stuck_report();
            rsx_d3d12_stall_report();
            sys_event_history_dump();
            linewatch_dump();
            spu_atomic_ring_dump_all();   /* ATOMIC_RING lines: the last commits on each */
            if (reports < 3) {
                char path[64]; snprintf(path, sizeof path, "stall_prof_%u.txt", ++reports);
                pain_prof_trigger(6.0, path);
                Sleep(7000);
            }
            fflush(stderr); fflush(stdout);
            if (boot) { cellPad_host_rumble_off(); TerminateProcess(GetCurrentProcess(), PAIN_EXIT_RESTART); }
        }
    }
    return 0;
}

static DWORD WINAPI frame_clock(LPVOID)
{
    pain_thread_place(4);
    const char* title = getenv("PS3_TITLE");
    if (!title || !*title) title = "ps3recomp";

    int rsx_ok = (rsx_backend_init(WINDOW_WIDTH, WINDOW_HEIGHT, title) == 0);
    fprintf(stderr, "[rsx] %s backend init %s\n", RSX_BACKEND_NAME,
            rsx_ok ? "OK -- window open" : "FAILED");

    unsigned  last_flip = 0;
    ULONGLONG next_tick = GetTickCount64();

    for (;;) {
        /* FRAME_CLOCK_MS: drain cadence (default 1 ms; was 4). Titles fence on
         * labels the drain writes several times a frame, so this period is
         * paid per fence. GCM_KICK_WAIT=1 uses the runtime kick event instead
         * (it stalled PAIN's boot on the network-init screen). */
        { static int ms = -1;
          if (ms < 0) { const char* e = getenv("FRAME_CLOCK_MS"); ms = e ? atoi(e) : 1; }
          static int kw = -1;
          if (kw < 0) { const char* e = getenv("GCM_KICK_WAIT"); kw = (e && *e != '0') ? 1 : 0; }
          /* (Not the cause of the ~6 % network-init boot stall: gating the kick off for
           * the first 60 s still stalled 2 / 30 boots.) */
          if (kw) cellGcm_fifo_kick_wait((unsigned)ms); else Sleep((DWORD)ms); }
        ULONGLONG now = GetTickCount64();

        int fired = 0;
        while ((long long)(now - next_tick) >= 0 && fired < 240) {
            if (!g_vblank_thread_on) cellGcmTickVBlank();
            cellGcmTickFlip();
            /* Present a pending flip BEFORE draining any further. The flip
             * fires at a get==put frame boundary on the guest thread, so the
             * batch held right now is exactly the completed frame; presenting
             * after the drain races the guest's next-frame writes and shows a
             * mixed one. */
            if (rsx_ok && cellGcm_take_flip_pending()) {
                present_guest_frame();
                last_flip = cellGcm_flip_request_count();
            }
            /* Drain the FIFO every tick. This is what writes the RSX sync-fence
             * labels the game's per-frame logic blocks on, so it has to keep
             * advancing at 60 Hz even while present() throttles. */
            if (rsx_ok) cellGcm_rsx_process_fifo();
            { static int vb = -1;          /* VBLANK_MS: tick period (diagnostic; default 16 = ~60 Hz) */
              if (vb < 0) { const char* e = getenv("VBLANK_MS"); vb = e ? atoi(e) : 16; if (vb < 1) vb = 16; }
              next_tick += (ULONGLONG)vb; }
            fired++;
        }
        if (fired >= 240) next_tick = now;   /* fell too far behind -- resync */

        /* Drain at the outer cadence too, not only on the 16 ms tick: titles
         * fence every render pass on a label the drain writes, and one wave of
         * those at 16 ms apiece paces the guest into single-figure frame rates.
         * The real RSX writes them in microseconds. */
        if (rsx_ok) {
            if (cellGcm_take_flip_pending()) {
                present_guest_frame();
                last_flip = cellGcm_flip_request_count();
            }
            cellGcm_rsx_process_fifo();
            { static int fi = -1;   /* GCM_FLIP_IMMEDIATE: see cellGcmTickFlipIfReached */
              if (fi < 0) { const char* e = getenv("GCM_FLIP_IMMEDIATE"); fi = (e && *e != '0') ? 1 : 0; }
              if (fi) cellGcmTickFlipIfReached(); }

            if (rsx_backend_pump() != 0) {
                /* Window closed (close button, Alt+F4 or Escape). Stopping only the
                 * renderer left the game running without a window -- audio on, saves
                 * open, PainRecomp.exe still in Task Manager -- until it was killed by
                 * hand. End the process here, as closing the window says to. */
                fprintf(stderr, "[rsx] window closed: exiting%c", 10);
                fflush(stderr); fflush(stdout);
                cellPad_host_rumble_off();   /* a PlayStation pad would keep rumbling */
                TerminateProcess(GetCurrentProcess(), 0);
                rsx_ok = 0;
                continue;
            }
            /* Present on a guest flip. A present on a fixed clock can catch the
             * drain mid-frame and flash a partial one. Before the first flip
             * present freely, so the window is not blank during boot. */
            unsigned fc = cellGcm_flip_request_count();
            if (fc != last_flip) {
                present_guest_frame();
                last_flip = fc;
            } else if (fc == 0) {
                rsx_backend_present();
            }
        }
    }
    return 0;
}

/* ---------------------------------------------------------------------------
 * VFS root
 * -----------------------------------------------------------------------*/
/* Derive the directory holding PS3_GAME from the EBOOT path
 * <root>/PS3_GAME/USRDIR/EBOOT.elf -> <root>. $PS3_VFS_ROOT overrides. */
static char s_vfs_root[1024];

static void derive_vfs_root(const char* eboot)
{
    const char* env = getenv("PS3_VFS_ROOT");
    if (env && *env) { ppu_vfs_root = env; return; }

    strncpy(s_vfs_root, eboot, sizeof s_vfs_root - 1);
    for (char* p = s_vfs_root; *p; p++) if (*p == '\\') *p = '/';
    /* strip EBOOT.elf, USRDIR and PS3_GAME */
    for (int i = 0; i < 3; i++) { char* s = strrchr(s_vfs_root, '/'); if (s) *s = 0; }
    if (!s_vfs_root[0]) strcpy(s_vfs_root, ".");
    ppu_vfs_root = s_vfs_root;
}

/* ---------------------------------------------------------------------------
 * Guest VM
 * -----------------------------------------------------------------------*/
#ifdef _WIN32
/* Demand-paging for the flat VM: reserve the whole 4 GB guest space, which
 * costs no commit, and commit each 64 KB page on first access. Every 32-bit
 * guest offset is then valid, so a garbage guest pointer reads zero instead of
 * killing the process. Faults outside the arena fall through untouched. */
static LONG WINAPI vm_commit_veh(EXCEPTION_POINTERS* ep)
{
    if (ep->ExceptionRecord->ExceptionCode == EXCEPTION_ACCESS_VIOLATION) {
        ULONG_PTR fault = ep->ExceptionRecord->ExceptionInformation[1];
        uintptr_t base  = (uintptr_t)vm_base;
        if (vm_base && fault >= base && fault < base + VM_SIZE) {
            void* page = (void*)(fault & ~(uintptr_t)0xFFFF);
            if (VirtualAlloc(page, 0x10000, MEM_COMMIT, PAGE_READWRITE))
                return EXCEPTION_CONTINUE_EXECUTION;
        }
    }
    return EXCEPTION_CONTINUE_SEARCH;
}
#endif

static bool alloc_guest_vm(void)
{
#ifdef _WIN32
    AddVectoredExceptionHandler(1, vm_commit_veh);
    vm_base = (uint8_t*)VirtualAlloc(NULL, VM_SIZE, MEM_RESERVE, PAGE_READWRITE);
    ppu_vm_size = 0;              /* the whole space is backed; no OOB guard needed */
#else
    /* No vectored exception handlers off Windows, so the arena is mapped up
     * front and lazily backed by the OS: only pages the title touches cost
     * anything. It stops below the 0xE0000000 mark, so ppu_vm_size arms the
     * loader's bounds check for what is left.
     *
     * mmap, not calloc: vm_commit() hands vm_base + addr to mprotect, which
     * takes page-aligned addresses only. glibc serves an allocation this big
     * from its own mmap chunk and returns a pointer 16 bytes past the page
     * start, so every commit failed with EINVAL and sys_memory_allocate
     * answered ENOMEM to every call. mmap's base is page-aligned and zeroed. */
    void* p = mmap(NULL, 0xE0000000u, PROT_READ | PROT_WRITE,
                   MAP_PRIVATE | MAP_ANONYMOUS | MAP_NORESERVE, -1, 0);
    vm_base = (p == MAP_FAILED) ? nullptr : (uint8_t*)p;
    ppu_vm_size = 0xE0000000u;
#endif
    ppu_vm_inline_refresh();   /* ppu_vm_size changed: recompute the inline-access spans */
    return vm_base != nullptr;
}

/* ---------------------------------------------------------------------------
 * Main
 * -----------------------------------------------------------------------*/
static void harness_guest_caller(uint32_t opd, uint64_t a0, uint64_t a1,
                                 uint64_t a2, uint64_t a3, uint64_t a4,
                                 uint64_t a5, uint64_t a6, uint64_t a7)
{
    ppu_guest_call(opd, a0, a1, a2, a3, a4, a5, a6, a7);
}

int main(int argc, char** argv)
{
    if (argc < 2) {
        printf("usage: %s <PPU ELF>\n", argv[0]);
        return 2;
    }

#ifdef _WIN32
#pragma comment(lib, "winmm.lib")
    /* 1 ms timer resolution. The default granularity is about 15.6 ms, which
     * inflates every shorter wait the title makes and throttles the whole
     * thing. POSIX timers are already fine-grained. */
    timeBeginPeriod(1);
    /* PAIN defaults: fences are published by the FIFO walker only. With
     * read-driven publication (GCM_REFPOLL=1, the runtime default) the game saw
     * its skinning buffers released before the RSX had drawn from them and
     * rewrote them between the Z-prepass and the colour pass: characters in
     * flight rendered as background-coloured silhouettes. Same frame rate. */
    if (!getenv("GCM_REFPOLL")) _putenv("GCM_REFPOLL=0");
    /* ...and the RSX really waits on SEMAPHORE_ACQUIRE (bounded, 200 ms): the
     * skinning jobs release the label the character draws acquire. */
    if (!getenv("GCM_SEMA_ACQUIRE")) _putenv("GCM_SEMA_ACQUIRE=1");
    if (!getenv("GCM_SEMA_ACQUIRE_MS")) _putenv("GCM_SEMA_ACQUIRE_MS=200");
    /* ...and the FIFO walker wakes on the guest's kick instead of a 1 ms sleep:
     * the RSX drain is on PAIN's frame critical path (+6%). The old boot stall
     * on the network-init screen no longer happens (REFPOLL is off). */
    if (!getenv("GCM_KICK_WAIT")) _putenv("GCM_KICK_WAIT=1");
    /* ...and the walker publishes the newest RSX reference it passed, not one per
     * pass: PAIN waits on ref with a >= compare (render loop 0x191AFC). */
    if (!getenv("GCM_REF_LATEST")) _putenv("GCM_REF_LATEST=1");
    /* ...and the walker never gives up on a self-JUMP park (cellGcmSys.c, GCM_PARK_RESYNC):
     * PAIN appends its command blocks over the park in place, and a frame that took
     * longer than the 50 ms grace to build lost the rest of its commands, its fence
     * with them -- the game then waited on that label for ever (Fortress, "PICK YOUR
     * DEFENSES"; also seen in the loading-screen stalls). The real RSX waits too. */
    if (!getenv("GCM_PARK_RESYNC")) _putenv("GCM_PARK_RESYNC=0");
    /* ...and the D3D12 replay runs on its own thread (rsx_d3d12_backend.c): with the
     * RSX on the critical path of the heavy views it overlaps the next drain
     * (+~12% there); RSX_ASYNC_REPLAY=0 keeps it on the walker. */
    if (!getenv("RSX_ASYNC_REPLAY")) _putenv("RSX_ASYNC_REPLAY=1");
    /* A third host lane for SecondSpurs (job 203, Edge geometry): in the heaviest
     * view (standing at the tutorial start, ~22M verts / 20 frames) its two lanes
     * were ~90% busy and the RSX waited on their output -- 38 -> 35 ms frames. A
     * fourth lane measured the same. SPURS_EXTRA_SPUS=none disables it.
     * Two more for MainSpurs (Havok tasks + MainSpurs jobs, which the main thread
     * waits on every frame): 07.60 Downtown standing start view, 3 runs each,
     * missed frames (> 34 ms) 112-120 -> 53-56 of ~230 (27 Oct). Three more was
     * unstable (52, 118). */
    /* PAIN_AFFINITY=<hex mask>: run on those logical processors only (tests: 0xFF = a 4-core / 8-thread CPU). */
    if (const char* af = getenv("PAIN_AFFINITY")) {
        const DWORD_PTR m = (DWORD_PTR)strtoull(af, NULL, 16);
        if (m && SetProcessAffinityMask(GetCurrentProcess(), m))
            fprintf(stderr, "[pain] PAIN_AFFINITY: process limited to mask 0x%llX\n", (unsigned long long)m);
    }
    /* The extra lanes also pay off on a 4C/8T CPU, oversubscribed or not: PAIN_AFFINITY=FF (8 logical
     * processors), Downtown standing start, 3+3 runs: with them mean frame 34.6 ms, > 40 ms 6 %; without
     * (SPURS_EXTRA_SPUS=none) 37.4 ms, 31 % (29 Nov). So they stay on everywhere. */
    /* REPAIN: SecondSpurs gets 2 extra lanes, not 1. With one, the WWS geometry jobs (job 203) that skin the
     * character once per pass fell behind the next Havok step, so the depth prepass and the colour pass got two
     * different poses: the colour pass failed the depth test and the clear colour (142,119,127) showed as a grey
     * silhouette, mostly in flight and on a busy CPU. Downtown FreePlay, 5 launches per session, frames with a flat
     * patch of the clear colour: SecondSpurs:0 101-237 (4 of 4 sessions), :1 0-53, :2 0 (3 of 3), :1 under CPU load
     * 149, :2 under the same load 2. No FPS change seen. */
    if (!getenv("SPURS_EXTRA_SPUS")) _putenv("SPURS_EXTRA_SPUS=SecondSpurs:2,MainSpurs:2");
    /* One vertex-fetch worker instead of 3: the heavy view is CPU-saturated (8C/16T,
     * ~12 hot threads), and the two extra workers cost the SPU lanes and the main
     * thread more than they saved the walker. 07.60 Downtown standing start view, 3
     * interleaved runs each, missed frames (> 34 ms) of ~238 in 8 s: 3 workers 39-42,
     * 2 workers 19-27, 1 worker 7-11; 0 (synchronous on the walker) 103-109 (28 Oct). */
    if (!getenv("RSX_VF_THREADS")) _putenv("RSX_VF_THREADS=1");
    /* No network play here: close the boot "connect to the network" dialog as cancelled, so
     * PAIN skips its online init (the "Initialisation De Reseau" screen, the update check,
     * the network-error dialog) and goes straight to the front end. */
    /* (PS3_NETSTART_CANCEL=1 tried: PAIN still runs its update check and shows the network
     * error twice -- off by default.) */
    /* PS3_BDVD_OVERLAY (opt-in only): the official title updates' data merged over the
     * disc. NOT usable with the disc EBOOT (03.43): the updates' Configurations are a
     * newer format it misreads (it asked for edats named after localized strings and
     * listed a single theme). Their content needs the 07.60 EBOOT lifted. */
#ifdef PAIN_0760
    /* The 07.60 build runs on the update data, and its Move modes probe the PlayStation Eye.
     * REPAIN emulates a Move on the mouse (libs/hardware/cellGem.c, "move=" in the settings, F1):
     * the virtual camera is attached, serving a plain dark frame (no test pattern), since the
     * game tracks the Move through it; with no Move connected the levels play as before (the
     * camera alone changes nothing). move=0 reports no camera, as before. */
    if (!getenv("PS3_BDVD_OVERLAY")) _putenv("PS3_BDVD_OVERLAY=../game/update760/USRDIR");
    /* 07.60 installs CacheData.pak onto its USRDIR: keep those writes out of the disc tree and the overlay. */
    if (!getenv("PS3_BDVD_WRITES")) _putenv("PS3_BDVD_WRITES=../game/update760_install");
    if (!getenv("PS3_CAMERA")) _putenv(rsx_setting_int("move", 1) ? "PS3_CAMERA=1" : "PS3_CAMERA=0");
    if (!getenv("PS3_CAMERA_PATTERN")) _putenv("PS3_CAMERA_PATTERN=0");
    /* game\EBOOT_0760.ELF sits outside the disc tree: mount the disc explicitly. */
    if (!getenv("PS3_VFS_ROOT")) _putenv("PS3_VFS_ROOT=../game/disc");
    /* The CACHE partition (/dev_hdd1, cellSysCacheMount 'PAINV1') must be a writable host dir: without it
     * /dev_hdd1 fell into the read-only disc tree, the game's replay buffer REPLAY.DAT could not be opened
     * and the replay feature stayed off. Kept next to the saves (work\gamedata). */
    if (!getenv("PS3_HDD1_ROOT")) _putenv("PS3_HDD1_ROOT=../work/hdd1");
#endif
    /* Game language from the F1 overlay (lang= in repain_settings.ini: 0 = the
     * system's, then the languages PAIN ships). cellSysutil reads PS3_LANG. */
    {
      static const char* codes[] = { NULL, "PS3_LANG=en", "PS3_LANG=fr", "PS3_LANG=de", "PS3_LANG=es", "PS3_LANG=it" };
      const int l = rsx_setting_int("lang", 0);
      if (!getenv("PS3_LANG") && l > 0 && l < (int)(sizeof codes / sizeof codes[0])) _putenv(codes[l]); }
    /* The lifted SPU images are built with SPU_FAST_FLOAT: their threads run
     * with MXCSR = round toward zero + FTZ + DAZ. SPU_FP_RN=1 leaves the host
     * default (A/B test: results then round to nearest). */
    g_spu_fast_float = getenv("SPU_FP_RN") ? 0 : 1;
    setvbuf(stdout, NULL, _IONBF, 0);   /* unbuffered: do not lose prints on a kill */
#endif

    printf("=== ps3recomp game runner ===\n");

    if (!alloc_guest_vm()) {
        fprintf(stderr, "ERROR: could not allocate the guest address space\n");
        return 1;
    }

    uint32_t entry = ppu_load_elf(argv[1]);
    if (!entry) {
        fprintf(stderr, "ERROR: could not load %s\n", argv[1]);
        return 1;
    }

    derive_vfs_root(argv[1]);
    printf("[boot] VFS root: %s\n", ppu_vfs_root);

    ppu_recomp_register();   /* lifted function table -> address map */
    ps3_load_prx_modules();  /* this game's lifted system PRX, if it has any */
    ppu_hle_init();          /* firmware import NID -> HLE handlers */
    ppu_sysprx_register();   /* boot-critical CRT */
    pain_prx_register_hle(); /* PAIN: sys_prx_* over the lifted level scripts */
    pain_prof_start();       /* PAIN_PROF=<start>:<secs>:<path> */
    /* PAIN_PRIORITY=above|high: the process priority class. With ~12 hot threads on 8 cores the game needs every
     * slice it can get; without the focus (a test window, another app in front) the foreground app's threads
     * win and the heavy view drops into the "slow mode" (main thread ~33 % slower, 15-87 missed frames). */
    { const char* e = getenv("PAIN_PRIORITY");
      if (e && *e) {
          const DWORD c = !_stricmp(e, "high") ? HIGH_PRIORITY_CLASS : !_stricmp(e, "above") ? ABOVE_NORMAL_PRIORITY_CLASS
                        : NORMAL_PRIORITY_CLASS;
          fprintf(stderr, "[place] priority class %s: %s\n", e, SetPriorityClass(GetCurrentProcess(), c) ? "ok" : "FAILED");
      } }
    ppu_fs_register();       /* cellFs over the game directory */
    lv2_init_syscalls();     /* the lv2 syscall table */

    /* Install the guest-callback hook, then start the frame clock. It no-ops
     * until the title registers its vblank and flip handlers during init. */
    g_ps3_guest_caller = harness_guest_caller;
    /* bench -Menu failures on 24 Oct were the bench's title-screen input (they
     * happen with VBLANK_THREAD=0 too), not this thread. */
    { const char* e = getenv("VBLANK_THREAD");
      if (!e || *e != '0') {
          g_vblank_thread_on = 1;
          CreateThread(NULL, 64u * 1024, vblank_clock, NULL, 0, NULL);
      } }
    CreateThread(NULL, 4u * 1024 * 1024, frame_clock, NULL, 0, NULL);
    CreateThread(NULL, 64u * 1024, boot_watchdog, NULL, 0, NULL);

    printf("\n[boot] dispatching entry OPD 0x%08X (stack top 0x%08X)\n\n",
           entry, STACK_TOP);

    int rc = ppu_run(entry, STACK_TOP);
    printf("\n[boot] ppu_run returned %d (entry function unwound)\n", rc);

    /* A title that called sys_process_exit never reaches this line: that path
     * ends in the host exit(). Getting here means the entry function returned
     * instead, so hand back the status the guest published if it published
     * one. Returning a hardcoded 0 would report success for a run that never
     * got anywhere. */
    return g_sys_process_exit_called ? (int)g_sys_process_exit_code : 0;
}
