/*
 * pain_prx.cpp -- sys_prx_load_module / sys_prx_start_module for PAIN's level scripts.
 *
 * Every level ships its script as Themes/<T>/Levels/<M>/<L>/Scripts/PS3_PPU_Release/
 * LevelScript.sprx. Each one is relocated at PAIN_PRX_BASE and lifted ahead of time
 * by work/build_level_prx.py; at run time this file
 *
 *   1. maps the guest path the title asks for onto the lifted module <T>__<M>__<L>,
 *   2. copies its relocated image to PAIN_PRX_BASE and registers its lifted
 *      functions and NID exports (prx_load_module). The EBOOT's LevelScriptExport
 *      imports then reach the module through ps3_hle_call's real-PRX bridge,
 *   3. points each of the module's firmware import stubs at an OPD whose code
 *      address is a host thunk that forwards to ps3_hle_call(nid),
 *   4. runs module_start for sys_prx_start_module.
 *
 * Only one level is resident at a time, so every module shares the same base and a
 * load simply replaces the previous image and re-registers its functions.
 */
#include "ppu_recomp.h"
#include "ps3emu/nid.h"
#include "pain_prx_registry.h"

#include <ctype.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

extern "C" {
#include "../ps3recomp/runtime/prx/prx_loader.h"
}
#include "../ps3recomp/runtime/memory/vm.h"

extern "C" uint8_t*    vm_base;
extern "C" const char* ppu_vfs_root;
extern "C" void        edat_add_klicensee(const uint8_t klic[16]);
extern "C" uint32_t    vm_read32(uint64_t a);
extern "C" void        ps3_gem_level_state(int loaded);   /* cellGem.c: Move on Auto follows the level */
extern "C" void        ps3_hle_register_ctx(uint32_t nid, const char* name, void (*fn)(ppu_context*));
extern "C" void        ps3_hle_call(uint32_t nid, ppu_context* ctx);
extern "C" void        ppu_register_function(uint64_t addr, void (*fn)(ppu_context*));
extern "C" uint64_t    ppu_guest_call(uint32_t opd, uint64_t a0, uint64_t a1, uint64_t a2,
                                      uint64_t a3, uint64_t a4, uint64_t a5, uint64_t a6,
                                      uint64_t a7);

/* Import bridge: OPDs at THUNK_OPD, their code addresses at THUNK_CODE (never real
 * code -- each is registered to pain_prx_import_thunk, which reads the target out of
 * CTR, where the import stub's bctr left it). */
#define PAIN_PRX_THUNK_OPD   0x70F00000u
#define PAIN_PRX_THUNK_CODE  0x70F08000u
#define PAIN_PRX_MAX_IMPORTS 512
#define PAIN_PRX_ID_BASE     0x23000000u

static uint32_t s_thunk_nid[PAIN_PRX_MAX_IMPORTS];
static int      s_loaded = -1;          /* index into pain_prx_modules, -1 = none */

/* The level scripts import sys_libc / sys_libstdcxx, which the HLE table does not
 * cover. Most of it maps onto sysPrxForUser's _sys_* equivalents. */
static const struct { uint32_t nid, alias; } k_import_alias[] = {
    { 0x759E0635u, 0xBDB18F83u },   /* malloc  -> _sys_malloc */
    { 0x77A602DDu, 0xF7F7FB20u },   /* free    -> _sys_free   */
    { 0xD84B3689u, 0xF7F7FB20u },   /* operator delete(void*) -> _sys_free */
    { 0x831D70A5u, 0x6BF66EA7u },   /* memcpy  -> _sys_memcpy */
    { 0x5909E3C4u, 0x68B9B011u },   /* memset  -> _sys_memset */
    { 0x2F45D39Cu, 0x2D36462Bu },   /* strlen  -> _sys_strlen */
    { 0x3D85D6F8u, 0x459B4393u },   /* strcmp  -> _sys_strcmp */
    { 0x273B9711u, 0xA1F9EAFEu },   /* sprintf -> _sys_sprintf (07.60 scripts) */
};

/* Imports with no _sys_ twin. Returns 1 when handled. */
static int pain_prx_libc_local(uint32_t nid, ppu_context* ctx)
{
    switch (nid) {
    case 0x24C9E021u:   /* abs -- imported by the five Fortress scripts only. Unresolved, it
                         * returned 0 and every hit did fortress -= abs(damage) = 0: the
                         * fortress number never left 10,000. */
    {
        const int32_t v = (int32_t)ctx->gpr[3];
        ctx->gpr[3] = (uint64_t)(int64_t)(v < 0 ? (int32_t)(0u - (uint32_t)v) : v);
        return 1;
    }
    case 0xE3CC73F3u:   /* puts */
        fprintf(stderr, "[level] %s\n", (const char*)(vm_base + (uint32_t)ctx->gpr[3]));
        ctx->gpr[3] = 0;
        return 1;
    case 0x8A6830E7u:   /* abort */
        fprintf(stderr, "[pain-prx] level script called abort()\n");
        ctx->gpr[3] = 0;
        return 1;
    case 0x1A00F889u:   /* std::exception::~exception() */
    case 0x50B34C09u:   /* std::exception::what() -- no exception is ever thrown here */
        ctx->gpr[3] = 0;
        return 1;
    case 0x64ED868Eu:   /* std::terminate() */
        fprintf(stderr, "[pain-prx] level script called std::terminate()\n");
        return 1;
    }
    return 0;
}

static void pain_prx_import_thunk(ppu_context* ctx)
{
    uint32_t i = ((uint32_t)ctx->ctr - PAIN_PRX_THUNK_CODE) / 4u;
    if (i >= PAIN_PRX_MAX_IMPORTS || !s_thunk_nid[i]) {
        fprintf(stderr, "[pain-prx] import thunk: bad target 0x%08X\n", (uint32_t)ctx->ctr);
        ctx->gpr[3] = 0;
        return;
    }
    uint32_t nid = s_thunk_nid[i];
    if (pain_prx_libc_local(nid, ctx)) return;
    for (const auto& a : k_import_alias)
        if (a.nid == nid) { nid = a.alias; break; }
    ps3_hle_call(nid, ctx);
}

static void pain_prx_register(uint32_t addr, void (*host)(void*))
{
    ppu_register_function(addr, (void (*)(ppu_context*))host);
}

/* ".../Themes/<T>/Levels/<M>/<L>/..." -> "<T>__<M>__<L>" */
static int path_to_key(const char* path, char* key, size_t cap)
{
    const char* t = strstr(path, "/Themes/");
    if (!t) return 0;
    char part[3][128];
    const char* p = t + 8;
    int n = 0;
    for (int seg = 0; seg < 4 && *p; seg++) {
        const char* e = strchr(p, '/');
        if (!e) return 0;
        size_t len = (size_t)(e - p);
        if (seg == 1) {                          /* the literal "Levels" */
            if (len != 6 || strncmp(p, "Levels", 6)) return 0;
        } else {
            if (len >= sizeof part[0]) return 0;
            memcpy(part[n], p, len); part[n][len] = 0; n++;
        }
        p = e + 1;
    }
    if (n != 3) return 0;
    snprintf(key, cap, "%s__%s__%s", part[0], part[1], part[2]);
    return 1;
}

static int find_module(const char* key)
{
    for (unsigned i = 0; i < pain_prx_module_count; i++)
        if (!_stricmp(pain_prx_modules[i].key, key)) return (int)i;
    return -1;
}

static int load_module(int idx)
{
    const pain_prx_desc* d = &pain_prx_modules[idx];
    const char* dir = getenv("PAIN_PRX_DIR");
    char path[1024];
    if (dir && *dir) snprintf(path, sizeof path, "%s/%s.bin", dir, d->key);
    else             snprintf(path, sizeof path, "%s/../prx760_lifted/%s.bin", ppu_vfs_root, d->key);

    uint32_t size = 0;
    uint8_t* image = prx_image_load_file(path, &size);
    if (!image) return 0;

    vm_commit(PAIN_PRX_BASE, size);
    vm_commit(PAIN_PRX_THUNK_OPD, 0x10000u);

    /* prx_load_module wants base-relative export addresses. */
    prx_export* exps = (prx_export*)calloc(d->export_count ? d->export_count : 1, sizeof *exps);
    for (uint32_t i = 0; i < d->export_count; i++) {
        exps[i].nid   = d->exports[i].nid;
        exps[i].vaddr = d->exports[i].addr - PAIN_PRX_BASE;
    }
    prx_module m = {};
    m.name         = d->key;
    m.base         = PAIN_PRX_BASE;
    m.image        = image;
    m.image_size   = size;
    m.funcs        = (const prx_func_entry*)d->funcs;
    m.func_count   = *d->func_count;
    m.exports      = exps;
    m.export_count = d->export_count;
    prx_load_result r = prx_load_module(&m, pain_prx_register);
    free(exps);
    free(image);
    if (!r.ok) return 0;

    /* Each import stub is `li r12,0; oris r12,r12,HI; lwz r12,LO(r12); ...` and
     * jumps through the OPD whose address sits in that slot. */
    uint32_t patched = 0;
    for (uint32_t i = 0; i < d->import_count && i < PAIN_PRX_MAX_IMPORTS; i++) {
        uint32_t stub = d->imports[i].addr;
        uint32_t w1 = vm_read32(stub + 4), w2 = vm_read32(stub + 8);
        if ((w1 & 0xFFFF0000u) != 0x658C0000u || (w2 & 0xFFFF0000u) != 0x818C0000u) {
            fprintf(stderr, "[pain-prx] %s: import stub 0x%08X has an unexpected shape\n",
                    d->key, stub);
            continue;
        }
        uint32_t slot = ((w1 & 0xFFFFu) << 16) + (uint32_t)(int32_t)(int16_t)(w2 & 0xFFFFu);
        uint32_t opd  = PAIN_PRX_THUNK_OPD + i * 8u;
        uint32_t code = PAIN_PRX_THUNK_CODE + i * 4u;
        vm_write32(opd, code);
        vm_write32(opd + 4, d->toc);     /* ps3_hle_call restores r2 from this */
        vm_write32(slot, opd);
        s_thunk_nid[i] = d->imports[i].nid;
        ppu_register_function(code, pain_prx_import_thunk);
        patched++;
    }
    fprintf(stderr, "[pain-prx] loaded %s (%u funcs, %u/%u imports bridged)\n",
            d->key, r.funcs_registered, patched, d->import_count);
    s_loaded = idx;
    ps3_gem_level_state(1);   /* Move on Auto: this level's answer again (a restart reloads the script) */
    return 1;
}

/* sys_prx_id_t sys_prx_load_module(const char* path, u64 flags, void* opt) */
static void hle_sys_prx_load_module(ppu_context* ctx)
{
    const char* path = (const char*)(vm_base + (uint32_t)ctx->gpr[3]);
    char key[400];
    int idx = path_to_key(path, key, sizeof key) ? find_module(key) : -1;
    if (idx < 0) {
        fprintf(stderr, "[pain-prx] sys_prx_load_module('%s'): no lifted module\n", path);
        ctx->gpr[3] = (uint64_t)(int64_t)(int32_t)0x8001112Eu;   /* CELL_PRX_ERROR_UNKNOWN_MODULE */
        return;
    }
    if (s_loaded != idx && !load_module(idx)) {
        ctx->gpr[3] = (uint64_t)(int64_t)(int32_t)0x8001112Eu;
        return;
    }
    fprintf(stderr, "[pain-prx] sys_prx_load_module('%s') -> id 0x%08X\n", path,
            PAIN_PRX_ID_BASE + (uint32_t)idx + 1u);
    ctx->gpr[3] = PAIN_PRX_ID_BASE + (uint32_t)idx + 1u;
}

static int id_to_index(uint64_t id)
{
    uint32_t i = (uint32_t)id - PAIN_PRX_ID_BASE - 1u;
    return (i < pain_prx_module_count && (int)i == s_loaded) ? (int)i : -1;
}

/* Shared by start/stop: (id, args, argp, int* modres, flags, opt) */
static void call_module_entry(ppu_context* ctx, int stop)
{
    int idx = id_to_index(ctx->gpr[3]);
    if (idx < 0) { ctx->gpr[3] = (uint64_t)(int64_t)(int32_t)0x8001112Eu; return; }
    const pain_prx_desc* d = &pain_prx_modules[idx];
    uint32_t opd = stop ? d->stop_opd : d->start_opd;
    uint64_t args = ctx->gpr[4], argp = ctx->gpr[5];
    uint32_t modres = (uint32_t)ctx->gpr[6];
    int32_t res = 0;
    if (opd)
        res = (int32_t)ppu_guest_call(opd, args, argp, 0, 0, 0, 0, 0, 0);
    if (modres) vm_write32(modres, (uint32_t)res);
    fprintf(stderr, "[pain-prx] %s %s -> %d\n", d->key, stop ? "module_stop" : "module_start", res);
    ctx->gpr[3] = 0;
}

static void hle_sys_prx_start_module(ppu_context* ctx) { call_module_entry(ctx, 0); }
static void hle_sys_prx_stop_module(ppu_context* ctx)  { call_module_entry(ctx, 1); }

static void hle_sys_prx_unload_module(ppu_context* ctx)
{
    /* The image stays resident until the next load replaces it. */
    if (id_to_index(ctx->gpr[3]) >= 0) { s_loaded = -1; ps3_gem_level_state(0); }   /* left the level: Move on Auto off */
    ctx->gpr[3] = 0;
}

static void hle_sys_prx_ok(ppu_context* ctx) { ctx->gpr[3] = 0; }

/* PAIN_PEEK="<hex addr>,<bytes>,<seconds>": print guest memory periodically.
 * Diagnostic for watching a lock word or queue header while the game runs. */
#include <windows.h>
static void pain_peek_region(unsigned addr, unsigned len);
static DWORD WINAPI pain_peek_thread(LPVOID)
{
    /* "<addr>,<len>,<secs>[;<addr>,<len>...]" -- the period comes from the first. */
    unsigned addr[8], len[8], secs = 0; int n = 0;
    const char* p = getenv("PAIN_PEEK");
    while (p && *p && n < 8) {
        unsigned s = 0;
        int got = sscanf(p, "%x,%u,%u", &addr[n], &len[n], &s);
        if (got < 2) break;
        if (n == 0) secs = got == 3 ? s : 0;
        n++;
        p = strchr(p, ';'); if (p) p++;
    }
    if (!n || !secs) return 0;
    for (;;) {
        Sleep(secs * 1000u);
        for (int i = 0; i < n; i++) pain_peek_region(addr[i], len[i]);
    }
}

static void pain_peek_region(unsigned addr, unsigned len)
{
    {
        char line[1024]; int p = snprintf(line, sizeof line, "[peek] 0x%08X:", addr);
        for (unsigned i = 0; i < len && p < (int)sizeof line - 12; i += 4)
            p += snprintf(line + p, sizeof line - p, " %08X", vm_read32(addr + i));
        fprintf(stderr, "%s\n", line);
        if (getenv("PAIN_PEEK_DEREF")) {   /* also dump the block the first word points at */
            uint32_t at = vm_read32(addr);
            p = snprintf(line, sizeof line, "[peek] *0x%08X=0x%08X:", addr, at);
            for (unsigned i = 0; at && i < len && p < (int)sizeof line - 12; i += 4)
                p += snprintf(line + p, sizeof line - p, " %08X", vm_read32(at + i));
            fprintf(stderr, "%s\n", line);
        }
    }
}

/* PAIN_DUMP="<hex addr>,<bytes>,<seconds>,<path>": write guest memory to a file once,
 * after the delay. For capturing runtime-loaded SPU code or data blocks. */
static DWORD WINAPI pain_dump_thread(LPVOID)
{
    unsigned addr = 0, len = 0, secs = 0; char path[512] = {0};
    if (sscanf(getenv("PAIN_DUMP"), "%x,%u,%u,%511[^\n]", &addr, &len, &secs, path) != 4) return 0;
    Sleep(secs * 1000u);
    FILE* f = fopen(path, "wb");
    if (f) { fwrite(vm_base + addr, 1, len, f); fclose(f); }
    fprintf(stderr, "[dump] 0x%08X+%u -> %s (%s)\n", addr, len, path, f ? "ok" : "FAILED");
    return 0;
}

/* Progression: the main menu locks Single player / Multiplayer / Trophy room until
 * the tutorial (Crash Course) is done -- save key T_TUTORIAL in SYS-DATA, a flat
 * table of 20-byte entries (NUL-padded 16-byte key, big-endian float). The port
 * marks it done on every load and save. PAIN_NO_UNLOCK=1 keeps the game's rule. */
extern "C" void (*g_savedata_file_hook)(const char* save_path, const char* name, int is_write,
                                        void* buf, uint32_t size);
static void pain_save_hook(const char*, const char* name, int, void* buf, uint32_t size)
{
    if (!name || strcmp(name, "SYS-DATA") || !buf) return;
    uint8_t* d = (uint8_t*)buf;
    static const uint8_t one[4] = { 0x3F, 0x80, 0x00, 0x00 };   /* 1.0f */
    uint32_t o = 0;
    for (; o + 20 <= size && d[o]; o += 20)
        if (!memcmp(d + o, "T_TUTORIAL", 11)) { memcpy(d + o + 16, one, 4); return; }
    if (o + 20 > size) return;
    memset(d + o, 0, 16); memcpy(d + o, "T_TUTORIAL", 10); memcpy(d + o + 16, one, 4);
    fprintf(stderr, "[pain-save] T_TUTORIAL set: every main-menu mode unlocked\n");
}

/* Texture replacement (pain_mods.cpp: work\mods\textures.txt). */
extern "C" int (*g_rsx_tex_replace)(uint32_t hash, uint32_t tw, uint32_t th, uint32_t* ow, uint32_t* oh,
                                    uint8_t** rgba);
extern "C" int pain_tex_replace(uint32_t hash, uint32_t tw, uint32_t th, uint32_t* ow, uint32_t* oh, uint8_t** out);
extern "C" int (*g_rsx_tex_replace_set)(int set, uint32_t hash, uint32_t tw, uint32_t th, uint32_t* ow, uint32_t* oh,
                                        uint8_t** rgba);
extern "C" int pain_tex_replace_set(int set, uint32_t hash, uint32_t tw, uint32_t th, uint32_t* ow, uint32_t* oh, uint8_t** out);
/* The CONTROLLER page's callout lines moved onto a set's own picture (pain_mods.cpp: "callout" lines). */
extern "C" int (*g_rsx_callouts)(int set, const float** pts);
extern "C" int pain_callouts(int set, const float** pts);
/* Trophy icons for the overlay's F2 list (pain_mods.cpp). */
extern "C" int (*g_rsx_png_decode)(const uint8_t* png, uint32_t size, uint32_t w, uint32_t h, uint32_t* bgra);
extern "C" int pain_png_decode(const uint8_t* png, uint32_t size, uint32_t w, uint32_t h, uint32_t* bgra);

extern "C" void pain_prx_register_hle(void)
{
    if (!getenv("PAIN_NO_UNLOCK")) g_savedata_file_hook = pain_save_hook;
    g_rsx_tex_replace = pain_tex_replace;
    g_rsx_tex_replace_set = pain_tex_replace_set;     /* per-controller prompts + pictures (mods\\xbox, ...) */
    g_rsx_callouts = pain_callouts;                   /* ... and the CONTROLLER page's lines on those pictures */
    g_rsx_png_decode = pain_png_decode;
    /* The game's klicensee (work/find_klic.py, in the EBOOT at file offset 0x75000c): 07.60 opens its
     * free (license 3) EDATs before its first sceNpDrmIsAvailable call, so hand it to the EDAT reader now. */
    static const uint8_t klic[16] = {0xC0,0xA3,0xB3,0x64,0x1C,0x2A,0xD1,0xEF,0x23,0x15,0x3A,0x48,0xA3,0xE1,0x2F,0xE7};
    edat_add_klicensee(klic);
    if (getenv("PAIN_DUMP")) CreateThread(NULL, 0, pain_dump_thread, NULL, 0, NULL);
    if (getenv("PAIN_PEEK")) CreateThread(NULL, 0, pain_peek_thread, NULL, 0, NULL);
    ps3_hle_register_ctx(ps3_compute_nid("sys_prx_load_module"), "sys_prx_load_module",
                         hle_sys_prx_load_module);
    ps3_hle_register_ctx(ps3_compute_nid("sys_prx_start_module"), "sys_prx_start_module",
                         hle_sys_prx_start_module);
    ps3_hle_register_ctx(ps3_compute_nid("sys_prx_stop_module"), "sys_prx_stop_module",
                         hle_sys_prx_stop_module);
    ps3_hle_register_ctx(ps3_compute_nid("sys_prx_unload_module"), "sys_prx_unload_module",
                         hle_sys_prx_unload_module);
    ps3_hle_register_ctx(ps3_compute_nid("sys_prx_register_library"), "sys_prx_register_library",
                         hle_sys_prx_ok);
    fprintf(stderr, "[pain-prx] %u lifted level module(s) available\n", pain_prx_module_count);
}
