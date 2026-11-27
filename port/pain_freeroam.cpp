/*
 * pain_freeroam.cpp -- groundwork for a "Free Roam" mode (work\free_roam_study.md).
 *
 * STEP 1 (this file): prove that a host tick hooked on the level script's DLLUpdate can
 *   - list the level's characters (CPlayer objects), and
 *   - make a level NPC play a chosen animation (0x149BFC = engine PlayAnimation)
 * all without touching the shared lifted code (work\recompiled760).
 *
 * Off by default. PAIN_FREEROAM=1 enables it; nothing is hooked otherwise, so normal play
 * and the perf campaign see no difference.
 *
 *   PAIN_FREEROAM=1       install the DLLUpdate tick on every level script that loads
 *   PAIN_FR_LOG=<frames>  log the character table every <frames> ticks (default 600; 0 = never)
 *
 * Keys (only while the game window is in the foreground; F1/F2 belong to the overlay):
 *   F4  control mode on/off: left stick or ZQSD/WASD/arrows -> idle/walk/run animation of the
 *       selected NPC, Space or pad A -> jump animation (the body does not move yet)
 *   F5  select the next character of the table
 *   F6  selected NPC plays MoveLoop      (anim 0)
 *   F7  selected NPC plays MoveFastLoop  (anim 1)
 *   F8  selected NPC plays BasicIdle     (anim 30)
 *   F9  log the table and dump the selected CPlayer to work\freeroam_dump_<n>.bin
 *
 * Engine facts used (EBOOT 07.60 virtual addresses, see free_roam_study.md):
 *   theGameVars                0x8C6280
 *   character table lookup     0x5D680(world, id): world+0x1C8 = count, world+0x5CAC = array of 0xD0-byte
 *                              entries, entry+4 = CPlayer*; id is 1-based
 *   PlayAnimation              0x149BFC(char, anim, mode, 0, 0, 0, 0, f1, f2, f3)
 *                              the flee state calls it with mode=1, f1=f2=0.25, f3=0.0
 *   anim state                 char+0xBF0C, previous +0xBF7C
 * The layout of theGameVars -> world is not pinned down yet: both readings are tried and
 * the plausible one (count in 1..512) wins.
 */
#include "ppu_recomp.h"
#include "pain_prx_registry.h"

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "../ps3recomp/runtime/memory/vm.h"

#include <math.h>
#include <windows.h>
#include <xinput.h>

extern "C" uint8_t* vm_base;
extern "C" uint32_t vm_read32(uint64_t a);
extern "C" void     ppu_register_function(uint64_t addr, void (*fn)(ppu_context*));

#define FR_TOC            0x7492A8u
#define FR_GAMEVARS       0x8C6280u
#define FR_DLLUPDATE_NID  0x63100756u
#define FR_FN_PLAYANIM    0x149BFCu

static void (*s_orig_update)(ppu_context*) = nullptr;
static uint32_t s_ticks = 0;
static int      s_sel = 0;                    /* selected table slot (0-based) */
static uint32_t s_log_every = 600;

/* ---- engine access ------------------------------------------------------------------ */

typedef void (*fr_fn)(ppu_context*);

/* Lifted engine function by guest address (linear scan, only done once per address). */
static fr_fn fr_find_engine_fn(uint32_t addr)
{
    for (uint64_t i = 0; i < function_table_count; i++)
        if ((uint32_t)function_table[i].addr == addr) return function_table[i].func;
    return nullptr;
}

/* Call an engine function from inside DLLUpdate, on the live context: the lifted code keeps
 * its own state in the context, so save and restore everything the call may clobber. */
struct fr_call_args {
    uint64_t r[8];       /* r3..r10 */
    double   f[3];       /* f1..f3  */
};

static uint64_t fr_call(ppu_context* ctx, uint32_t addr, const fr_call_args& a)
{
    fr_fn fn = fr_find_engine_fn(addr);
    if (!fn) { fprintf(stderr, "[freeroam] engine fn 0x%06X not in the function table\n", addr); return 0; }
    ppu_context save;
    memcpy(&save, ctx, sizeof save);
    ctx->gpr[2] = FR_TOC;
    for (int i = 0; i < 8; i++) ctx->gpr[3 + i] = a.r[i];
    for (int i = 0; i < 3; i++) ctx->fpr[1 + i] = a.f[i];
    ctx->cia = addr;
    fn(ctx);
    uint64_t ret = ctx->gpr[3];
    memcpy(ctx, &save, sizeof save);
    return ret;
}

/* ---- character table ---------------------------------------------------------------- */

struct fr_world { uint32_t base, count; };

static int fr_plausible(uint32_t base, uint32_t* count)
{
    if (base < 0x10000u || base > 0xD0000000u) return 0;
    uint32_t c = vm_read32((uint64_t)base + 0x1C8);
    if (c < 1 || c > 512) return 0;
    *count = c;
    return 1;
}

static int fr_find_world(fr_world* w)
{
    uint32_t gv = vm_read32(FR_GAMEVARS);               /* theGameVars as a pointer variable */
    uint32_t cand[2] = { gv ? vm_read32((uint64_t)gv + 0x18) : 0, vm_read32(FR_GAMEVARS + 0x18) };
    for (int i = 0; i < 2; i++) {
        uint32_t c;
        if (fr_plausible(cand[i], &c)) { w->base = cand[i]; w->count = c; return 1; }
    }
    return 0;
}

static uint32_t fr_char(const fr_world& w, uint32_t slot)       /* 0-based slot -> CPlayer* or 0 */
{
    if (slot >= w.count) return 0;
    uint32_t arr = vm_read32((uint64_t)w.base + 0x5CAC);
    if (!arr) return 0;
    return vm_read32((uint64_t)arr + slot * 0xD0u + 4);
}

static void fr_log_table(void)
{
    fr_world w;
    if (!fr_find_world(&w)) {
        fprintf(stderr, "[freeroam] tick %u: no character table (gameVars=0x%08X)\n", s_ticks,
                vm_read32(FR_GAMEVARS));
        return;
    }
    fprintf(stderr, "[freeroam] tick %u: world=0x%08X, %u slot(s), selected=%d\n", s_ticks, w.base,
            w.count, s_sel);
    for (uint32_t i = 0; i < w.count && i < 64; i++) {
        uint32_t c = fr_char(w, i);
        if (!c) continue;
        fprintf(stderr, "[freeroam]   #%u char=0x%08X anim=%u prev=%u state=%u script-id=%u\n", i, c,
                vm_read32((uint64_t)c + 0xBF0C), vm_read32((uint64_t)c + 0xBF7C),
                vm_read32((uint64_t)c + 0xC0A0), 100000u + i + 1u);
    }
}

static void fr_dump_selected(void)
{
    fr_world w;
    if (!fr_find_world(&w)) return;
    uint32_t c = fr_char(w, (uint32_t)s_sel);
    if (!c) { fprintf(stderr, "[freeroam] dump: slot %d is empty\n", s_sel); return; }
    char path[260];
    snprintf(path, sizeof path, "freeroam_dump_%d.bin", s_sel);
    FILE* f = fopen(path, "wb");
    if (!f) { fprintf(stderr, "[freeroam] dump: cannot open %s\n", path); return; }
    fwrite(vm_base + c, 1, 0xC200, f);      /* CPlayer up to past the state word at +0xC0A0 */
    fclose(f);
    fprintf(stderr, "[freeroam] dumped CPlayer 0x%08X (0xC200 bytes) -> %s\n", c, path);
}

static void fr_play(ppu_context* ctx, int anim)
{
    fr_world w;
    if (!fr_find_world(&w)) { fprintf(stderr, "[freeroam] play: no table\n"); return; }
    uint32_t c = fr_char(w, (uint32_t)s_sel);
    if (!c) { fprintf(stderr, "[freeroam] play: slot %d is empty\n", s_sel); return; }
    fr_call_args a = {};
    a.r[0] = c; a.r[1] = (uint64_t)anim; a.r[2] = 1;      /* char, anim, mode (loop, as the flee state does) */
    a.f[0] = 0.25; a.f[1] = 0.25; a.f[2] = 0.0;           /* blend times, as the flee state does */
    uint64_t r = fr_call(ctx, FR_FN_PLAYANIM, a);
    fprintf(stderr, "[freeroam] PlayAnimation(char 0x%08X, anim %d) -> %llu, anim now %u\n", c, anim,
            (unsigned long long)r, vm_read32((uint64_t)c + 0xBF0C));
}

/* ---- keys --------------------------------------------------------------------------- */

static int fr_window_focused(void)
{
    HWND h = GetForegroundWindow();
    DWORD pid = 0;
    if (h) GetWindowThreadProcessId(h, &pid);
    return pid == GetCurrentProcessId();
}

static int fr_key_edge(int vk)
{
    static uint8_t prev[256];
    int down = (GetAsyncKeyState(vk) & 0x8000) != 0;
    int edge = down && !prev[vk & 255];
    prev[vk & 255] = (uint8_t)down;
    return edge;
}

/* ---- Free Roam controls --------------------------------------------------------------
 * Move : left stick of pad 0, or Z/Q/S/D (AZERTY), W/A/S/D (QWERTY) or the arrow keys.
 * Jump : Space, or A on the pad.
 * The game's own keyboard fallback (cellPad.c) maps A/S/W/Q/Z/X/arrows to pad buttons, so while
 * the control mode is on the keyboard is cut off from the game (g_pad_keyboard_blocked).
 * TODO: the physical pad still reaches the game (A = cross); it needs a block flag in cellPad.c.
 */
extern "C" volatile int g_pad_keyboard_blocked;

struct fr_input { float x, y; int jump; };      /* x: right+, y: forward+, both within the unit disc */

static void fr_read_input(fr_input* in)
{
    in->x = in->y = 0.0f; in->jump = 0;
    if (!fr_window_focused()) return;
    auto key = [](int vk) { return (GetAsyncKeyState(vk) & 0x8000) != 0; };
    if (key('Z') || key('W') || key(VK_UP))    in->y += 1.0f;
    if (key('S') || key(VK_DOWN))              in->y -= 1.0f;
    if (key('Q') || key('A') || key(VK_LEFT))  in->x -= 1.0f;
    if (key('D') || key(VK_RIGHT))             in->x += 1.0f;
    if (key(VK_SPACE)) in->jump = 1;

    XINPUT_STATE st;
    memset(&st, 0, sizeof st);
    if (XInputGetState(0, &st) == ERROR_SUCCESS) {
        float lx = st.Gamepad.sThumbLX / 32767.0f, ly = st.Gamepad.sThumbLY / 32767.0f;
        float m = sqrtf(lx * lx + ly * ly);
        const float dz = 0.25f;
        if (m > dz) {
            float s = (m - dz) / (1.0f - dz) / m;
            in->x += lx * s; in->y += ly * s;
        }
        if (st.Gamepad.wButtons & XINPUT_GAMEPAD_A) in->jump = 1;
    }
    float len = sqrtf(in->x * in->x + in->y * in->y);
    if (len > 1.0f) { in->x /= len; in->y /= len; }
}

static int s_ctl = 0;            /* control mode (F4) */
static int s_ctl_anim = -1;      /* animation last requested by the control mode */
static int s_jump_left = 0;      /* ticks left before a jump may end */
static int s_prev_jump = 0;

/* Step 1 of the control mode: animation only (idle / walk / run / jump on the selected NPC).
 * Moving the body needs the position field of CPlayer, which the F9 dump should reveal. */
static void fr_control_tick(ppu_context* ctx)
{
    fr_input in;
    fr_read_input(&in);
    float mag = sqrtf(in.x * in.x + in.y * in.y);
    int jump_edge = in.jump && !s_prev_jump;
    s_prev_jump = in.jump;

    if (jump_edge && s_jump_left == 0) {
        fprintf(stderr, "[freeroam] jump (input %.2f,%.2f)\n", in.x, in.y);
        fr_play(ctx, 22);                      /* DodgeJump */
        s_jump_left = 40; s_ctl_anim = 22;
        return;
    }
    if (s_jump_left > 0) {
        if (--s_jump_left == 0) s_ctl_anim = -1;
        return;
    }
    int want = mag > 0.85f ? 1 : mag > 0.10f ? 0 : 30;   /* run / walk / idle */
    if (want != s_ctl_anim) {
        fprintf(stderr, "[freeroam] move %.2f,%.2f -> anim %d\n", in.x, in.y, want);
        fr_play(ctx, want);
        s_ctl_anim = want;
    }
}

/* PAIN_FR_AUTO=1: scripted run for headless tests (no keyboard, no focus needed).
 *   tick 300  log the table, dump the first four non-empty slots
 *   tick 360  those slots play MoveFastLoop (1)
 *   tick 480  log (did the animation state change?)
 *   tick 540  those slots play BasicIdle (30)
 *   tick 660  log again
 */
static int s_auto = 0;

/* Engine move primitive 0x53954(char, float4* target). The float4 lives in a guest scratch page. */
#define FR_FN_MOVE     0x53954u
#define FR_POS_OFF     0xBF40u            /* CPlayer + 0xBF40 = position (x, y, z, 1.0) */
#define FR_SCRATCH     0x70F0F000u        /* inside the committed import-thunk region, unused */

static float fr_f(uint32_t addr) { uint32_t u = vm_read32(addr); float f; memcpy(&f, &u, 4); return f; }

/* 0x53954's argument is a transform (the flee state builds one at r1+0x90 from the body's matrix at
 * body+0x150, body = *(char+0x6D98)), not a bare position: copy the body matrix, overwrite its
 * translation and pass that. The translation is the 16-byte row whose xyz equal CPlayer+0xBF40. */
#define FR_BODY_PTR   0x6D98u
#define FR_BODY_MAT   0x140u    /* body+0x140: position (xyz,1), +0x150: quaternion, +0x160: scale (1,1,1,0) */

static int fr_mat_trans_row(uint32_t c)
{
    static int row = -1;
    if (row >= 0) return row;
    uint32_t body = vm_read32((uint64_t)c + FR_BODY_PTR);
    if (!body) return 0;
    float px = fr_f(c + FR_POS_OFF), py = fr_f(c + FR_POS_OFF + 4), pz = fr_f(c + FR_POS_OFF + 8);
    for (int r = 0; r < 4; r++) {
        uint32_t m = body + FR_BODY_MAT + 16u * r;
        if (fabsf(fr_f(m) - px) < 0.5f && fabsf(fr_f(m + 4) - py) < 0.5f && fabsf(fr_f(m + 8) - pz) < 0.5f) {
            row = r;
            fprintf(stderr, "[freeroam] body matrix: translation is row %d\n", r);
            return row;
        }
    }
    return 0;
}

static void fr_log_matrix(uint32_t c)
{
    uint32_t body = vm_read32((uint64_t)c + FR_BODY_PTR);
    fprintf(stderr, "[freeroam] char 0x%08X body=0x%08X pos=(%.2f %.2f %.2f)\n", c, body,
            fr_f(c + FR_POS_OFF), fr_f(c + FR_POS_OFF + 4), fr_f(c + FR_POS_OFF + 8));
    if (!body) return;
    for (int r = 0; r < 4; r++) {
        uint32_t m = body + FR_BODY_MAT + 16u * r;
        fprintf(stderr, "[freeroam]   mat row %d: %8.3f %8.3f %8.3f %8.3f\n", r, fr_f(m), fr_f(m + 4),
                fr_f(m + 8), fr_f(m + 12));
    }
}

/* Plain write of the position into the body's keyframed transform and CPlayer's own copies. */
static void fr_set_pos_direct(uint32_t c, float x, float y, float z)
{
    uint32_t body = vm_read32((uint64_t)c + FR_BODY_PTR);
    float v[3] = { x, y, z };
    for (int i = 0; i < 3; i++) {
        uint32_t u; memcpy(&u, &v[i], 4);
        if (body) vm_write32((uint64_t)body + FR_BODY_MAT + 4u * i, u);
        vm_write32((uint64_t)c + FR_POS_OFF + 4u * i, u);
        vm_write32((uint64_t)c + 0xBF80u + 4u * i, u);
    }
}

static void fr_move_to(ppu_context* ctx, uint32_t c, float x, float y, float z)
{
    uint32_t body = vm_read32((uint64_t)c + FR_BODY_PTR);
    if (!body) return;
    for (uint32_t i = 0; i < 16; i++)                      /* copy the 4x4 body matrix as raw words */
        vm_write32(FR_SCRATCH + 4u * i, vm_read32(body + FR_BODY_MAT + 4u * i));
    float v[3] = { x, y, z };
    uint32_t row = (uint32_t)fr_mat_trans_row(c);
    for (int i = 0; i < 3; i++) { uint32_t u; memcpy(&u, &v[i], 4); vm_write32(FR_SCRATCH + 16u * row + 4u * i, u); }
    /* 0x53954 does nothing unless char+0xC160 is set, so go straight to what it (and the walker
     * coroutine 0x56424) end up calling: 0x155238(body+0x140, target, ?, rigid body, 1/dt) with the
     * rigid body from 0x1489d4(char). */
    fr_call_args g = {};
    g.r[0] = c;
    uint32_t rb = (uint32_t)fr_call(ctx, 0x1489D4u, g);
    float dt = fr_f(c + 0xBFF0);
    fr_call_args a = {};
    a.r[0] = body + FR_BODY_MAT; a.r[1] = FR_SCRATCH; a.r[3] = rb;
    a.f[0] = dt > 0.0f ? 1.0 / dt : 0.0;
    /* 0x155238 only acts while the engine's phase word (*(*(gameVars+0x44C)+0xC)) is 2, i.e. inside the
     * physics update; outside it the word is 0. Raise it for the call and put it back. */
    uint32_t gate = vm_read32(FR_GAMEVARS + 0x44C);
    uint32_t gate_old = gate ? vm_read32((uint64_t)gate + 0xC) : 0;
    if (gate) vm_write32((uint64_t)gate + 0xC, 2);
    uint64_t r = fr_call(ctx, 0x155238u, a);
    if (gate) vm_write32((uint64_t)gate + 0xC, gate_old);
    static int logged = 0;
    if (logged < 4) { logged++; fprintf(stderr, "[freeroam] keyframe move char 0x%08X rb=0x%08X dt=%g -> %llu\n", c, rb, dt, (unsigned long long)(r & 0xFF)); }
}

/* Spam phase of the auto script (ticks 400..2400): the first four characters run (anim 1, replayed
 * every 30 ticks) and are pushed along +x by 0.05 m per tick through the engine's move primitive. */
static uint32_t fr_impl_this(void);
static float s_auto_start[8][3];
/* The launched player (CPlayerHuman, vtable 0x702330): find it by the vptr, using the same offset between
 * vtable and vptr as the NPCs (vtable 0x702438). Heap scan, done once. */
static uint32_t s_player = 0;
static void fr_find_player(const fr_world& w)
{
    if (s_player) return;
    uint32_t any = 0;
    for (uint32_t i = 0; i < w.count && !any; i++) any = fr_char(w, i);
    if (!any) return;
    uint32_t vp = vm_read32(any);                          /* an NPC's vptr */
    uint32_t want = vp - 0x702438u + 0x702330u;            /* CPlayerHuman's vptr */
    for (uint32_t a = 0x40000000u; a < 0x4C000000u; a += 16)
        if (vm_read32(a) == want) { s_player = a; break; }
    static int tries = 0;
    if (!s_player && ++tries > 1) return;                  /* quiet retries */
    fprintf(stderr, "[freeroam] t=%u NPC vptr=0x%08X, human vptr=0x%08X -> player object 0x%08X\n", s_ticks, vp, want, s_player);
    if (s_player) fprintf(stderr, "[freeroam] player pos=(%.2f %.2f %.2f %.2f)\n", fr_f(s_player + FR_POS_OFF),
                          fr_f(s_player + FR_POS_OFF + 4), fr_f(s_player + FR_POS_OFF + 8), fr_f(s_player + FR_POS_OFF + 12));
}

/* Debug: heap pointers held by a structure, with the vptr of what they point to. */
static void fr_list_ptrs(const char* what, uint32_t base, uint32_t bytes)
{
    for (uint32_t o = 0; o < bytes; o += 4) {
        uint32_t p = vm_read32((uint64_t)base + o);
        if (p >= 0x10000000u && p < 0xC0000000u && (p & 3) == 0)
            fprintf(stderr, "[freeroam] %s+0x%04X -> 0x%08X (first word 0x%08X)\n", what, o, p, vm_read32(p));
    }
}

/* The launched player is CPlayerHuman slot 0 at 0x009E8AE0; its Havok body (*(+0x6D98)) holds the position
 * at +0x140 (x, y up, z). Zero until the launch, then it follows the flight and the landing. */
#define FR_PLAYER0 0x009E8AE0u
static uint32_t s_hits[64];
static int      s_nhits = 0;
static int fr_jarvis_pos(float p[3])
{
    uint32_t body = vm_read32((uint64_t)FR_PLAYER0 + FR_BODY_PTR);
    if (body < 0x10000u || body > 0xC0000000u) return 0;
    p[0] = fr_f(body + 0x140); p[1] = fr_f(body + 0x144); p[2] = fr_f(body + 0x148);
    return fabsf(p[0]) + fabsf(p[1]) + fabsf(p[2]) > 0.1f && fabsf(p[0]) < 1000 && fabsf(p[2]) < 1000;
}

static void fr_auto_spam(ppu_context* ctx)
{
    fr_world w;
    if (s_ticks == 700 && fr_find_world(&w)) {         /* which animation clips does each NPC have? */
        static const int anims[] = { 0, 1, 2, 22, 23, 29, 30 };
        for (uint32_t i = 0; i < w.count; i++) {
            uint32_t c = fr_char(w, i);
            if (!c) continue;
            char line[160]; int p = snprintf(line, sizeof line, "[freeroam] char #%u has clips:", i);
            for (int a : anims) {
                fr_call_args q = {};
                q.r[0] = c; q.r[1] = (uint64_t)a;
                if (fr_call(ctx, 0x148FE0u, q) & 0xFF) p += snprintf(line + p, sizeof line - p, " %d", a);
            }
            fprintf(stderr, "%s\n", line);
        }
    }
    if (s_ticks == 750 || s_ticks == 1800) {            /* every CPlayer-shaped object, wide range, twice */
        int found = 0;
        fprintf(stderr, "[freeroam] t=%u scanning for CPlayer-shaped objects (0x10000000-0x50000000)\n", s_ticks);
        for (uint32_t a = 0x00800000u; a < 0x50000000u && found < 40; a += 16) {
            uint32_t vp = vm_read32(a);
            if (vp != 0x702250u && vp != 0x702338u) continue;    /* CPlayer / CPlayerHuman vptrs (no body filter) */
            uint32_t body = vm_read32((uint64_t)a + FR_BODY_PTR);
            found++;
            fprintf(stderr, "[freeroam] CPlayer-like object 0x%08X vptr 0x%08X pos=(%.2f %.2f %.2f) state=%u anim=%u\n", a, vp,
                    fr_f(a + FR_POS_OFF), fr_f(a + FR_POS_OFF + 4), fr_f(a + FR_POS_OFF + 8),
                    vm_read32((uint64_t)a + 0xC0A0), vm_read32((uint64_t)a + 0xBF0C));
        }
    }
    if (s_ticks == 1800) {                              /* the human player slot 0: dump it, list position-like float4s */
        const uint32_t pl = 0x009E8AE0u;
        FILE* f = fopen("freeroam_player0.bin", "wb");
        if (f) { fwrite(vm_base + pl, 1, 0xC640, f); fclose(f); }
        for (uint32_t o = 0; o < 0xC640; o += 16) {
            float x = fr_f(pl + o), y = fr_f(pl + o + 4), z = fr_f(pl + o + 8), wv = fr_f(pl + o + 12);
            if (wv == 1.0f && fabsf(x) < 2000 && fabsf(y) < 2000 && fabsf(z) < 2000 && fabsf(x) + fabsf(y) + fabsf(z) > 0.5f)
                fprintf(stderr, "[freeroam] player0 +0x%04X float4 (%.2f %.2f %.2f %.1f)\n", o, x, y, z, wv);
        }
    }
    if (s_ticks % 60 == 0 && s_ticks >= 1800) {         /* the human player's body: does body+0x140 look like a position? */
        const uint32_t pl = 0x009E8AE0u;
        uint32_t body = vm_read32((uint64_t)pl + FR_BODY_PTR);
        if (body > 0x10000u && body < 0xC0000000u)
            fprintf(stderr, "[freeroam] t=%u player0 body=0x%08X +0x140=(%.2f %.2f %.2f %.2f) +0x150=(%.2f %.2f %.2f %.2f)\n", s_ticks, body,
                    fr_f(body + 0x140), fr_f(body + 0x144), fr_f(body + 0x148), fr_f(body + 0x14C),
                    fr_f(body + 0x150), fr_f(body + 0x154), fr_f(body + 0x158), fr_f(body + 0x15C));
    }
    if (s_ticks == 720 && fr_impl_this()) {             /* script object ids below 100000: who is what? */
        for (int id = 0; id <= 40; id++) {
            fr_call_args q = {};
            q.r[0] = fr_impl_this(); q.r[1] = (uint64_t)id;
            uint32_t o = (uint32_t)fr_call(ctx, 0x6DFB0u, q);
            if (o > 0x10000u && o < 0xC0000000u)
                fprintf(stderr, "[freeroam] script object id %d -> 0x%08X (vptr 0x%08X, pos? %.2f %.2f %.2f)\n", id, o,
                        vm_read32(o), fr_f(o + FR_POS_OFF), fr_f(o + FR_POS_OFF + 4), fr_f(o + FR_POS_OFF + 8));
        }
    }
    if (s_ticks == 900 && fr_find_world(&w)) {
        fr_list_ptrs("world", w.base, 0x1C0);
        fr_list_ptrs("gameVars", FR_GAMEVARS, 0x600);
    }
    if (s_ticks < 400 || s_ticks > 6000 || !fr_find_world(&w)) return;
    int done = 0;
    for (uint32_t i = 0; i < w.count && done < 4; i++) {
        uint32_t c = fr_char(w, i);
        if (!c) continue;
        done++;
        if (s_ticks % 300 == 0 && done == 1) {
            uint32_t p = vm_read32(FR_GAMEVARS + 0x44C);
            fprintf(stderr, "[freeroam] t=%u gate: *(gameVars+0x44C)=0x%08X, its +0xC = %u (0x155238 needs 2)\n", s_ticks, p,
                    p ? vm_read32((uint64_t)p + 0xC) : 0xFFFFFFFFu);
        }
        if (s_ticks == 400) {
            for (int k = 0; k < 3; k++) s_auto_start[i][k] = fr_f(c + FR_POS_OFF + 4u * k);
            fr_log_matrix(c);
        }
        float t = (float)(s_ticks - 400);
        s_sel = (int)i;
        if (s_ticks % 30 == 0) fr_play(ctx, 1);
        if (s_ticks % 60 == 0)      /* what the engine left there since our last write */
            fprintf(stderr, "[freeroam] auto t=%u char#%u pos=(%.2f, %.2f, %.2f) body=(%.2f, %.2f, %.2f) wanted x=%.2f anim=%u\n",
                    s_ticks, i, fr_f(c + FR_POS_OFF), fr_f(c + FR_POS_OFF + 4), fr_f(c + FR_POS_OFF + 8),
                    fr_f(vm_read32(c + FR_BODY_PTR) + FR_BODY_MAT), fr_f(vm_read32(c + FR_BODY_PTR) + FR_BODY_MAT + 4),
                    fr_f(vm_read32(c + FR_BODY_PTR) + FR_BODY_MAT + 8),
                    s_auto_start[i][0] + 0.05f * t, vm_read32((uint64_t)c + 0xBF0C));
        if (!s_player && s_ticks >= 600 && s_ticks % 300 == 0 && done == 1) fr_find_player(w);
        if (i == 0 && s_player) {         /* NPC #0 stands 2 m beside the player */
            fr_set_pos_direct(c, fr_f(s_player + FR_POS_OFF) + 2.0f, fr_f(s_player + FR_POS_OFF + 4),
                              fr_f(s_player + FR_POS_OFF + 8));
            if (s_ticks % 60 == 0) fprintf(stderr, "[freeroam] player pos=(%.2f %.2f %.2f)\n", fr_f(s_player + FR_POS_OFF),
                                           fr_f(s_player + FR_POS_OFF + 4), fr_f(s_player + FR_POS_OFF + 8));
        } else if (i == 3) {                /* the avatar: walks a straight line after Jarvis has landed; Jarvis' body follows it */
            float jp[3];
            static int phase = 0, stable = 0; static float prev[3], L[3]; static uint32_t t0 = 0;
            if (phase < 2 && fr_jarvis_pos(jp)) {
                float d = fabsf(jp[0] - prev[0]) + fabsf(jp[1] - prev[1]) + fabsf(jp[2] - prev[2]);
                stable = d < 0.15f ? stable + 1 : 0;
                prev[0] = jp[0]; prev[1] = jp[1]; prev[2] = jp[2];
                if (phase == 0 && stable >= 60 && jp[1] < -10.0f) {          /* landed and at rest */
                    phase = 1; L[0] = jp[0]; L[1] = jp[1]; L[2] = jp[2]; t0 = s_ticks;
                    /* every word triple that equals Jarvis' resting position: camera-side copies are among them */
                    static const uint32_t rng[][2] = { { 0x00800000u, 0x01400000u }, { 0x40000000u, 0x4C000000u } };
                    for (const auto& r : rng)
                        for (uint32_t a = r[0]; a < r[1] && s_nhits < 60; a += 4) {
                            if (a >= 0x46000000u && a < 0x47200000u) continue;          /* the NPC objects */
                            if (fabsf(fr_f(a) - L[0]) < 0.03f && fabsf(fr_f(a + 4) - L[1]) < 0.03f && fabsf(fr_f(a + 8) - L[2]) < 0.03f)
                                s_hits[s_nhits++] = a;
                        }
                    for (int k = 0; k < s_nhits; k++)
                        fprintf(stderr, "[freeroam] copy of Jarvis' position at 0x%08X (prev word 0x%08X)\n", s_hits[k], vm_read32(s_hits[k] - 4));
                    fprintf(stderr, "[freeroam] t=%u Jarvis at rest at (%.2f %.2f %.2f): avatar starts walking\n", s_ticks, L[0], L[1], L[2]);
                    if (fr_impl_this()) { fr_call_args sa = {}; sa.r[0] = fr_impl_this(); sa.r[1] = 100000u + i + 1u; sa.r[2] = 1; fr_call(ctx, 0x6DD84u, sa); }
                }
            }
            if (phase == 1) {
                float x = L[0] + 1.0f + 0.05f * (float)(s_ticks - t0), y = s_auto_start[i][1], z = L[2] + 0.9f;
                fr_set_pos_direct(c, x, y, z);
                uint32_t jb = vm_read32((uint64_t)FR_PLAYER0 + FR_BODY_PTR);   /* camera target: Jarvis' body position */
                float v[3] = { x, L[1], z };
                if (jb) for (int k = 0; k < 3; k++) { uint32_t u; memcpy(&u, &v[k], 4); vm_write32((uint64_t)jb + 0x140 + 4u * k, u); }
                for (int h = 0; h < s_nhits; h++)          /* and every other copy found at rest */
                    for (int k = 0; k < 3; k++) { uint32_t u; memcpy(&u, &v[k], 4); vm_write32((uint64_t)s_hits[h] + 4u * k, u); }
                if (s_ticks % 60 == 0)
                    fprintf(stderr, "[freeroam] t=%u avatar x=%.2f (Jarvis body now %.2f %.2f %.2f)\n", s_ticks, x,
                            fr_f(jb + 0x140), fr_f(jb + 0x144), fr_f(jb + 0x148));
            } else if (phase == 0 && !fr_jarvis_pos(jp)) {
                fr_set_pos_direct(c, s_auto_start[i][0], s_auto_start[i][1], s_auto_start[i][2]);
            }
        } else if (i == 0 && fr_impl_this() && s_ticks >= 700) {
            /* script API: SetCharacterAnimation(this, id, anim) then placement (this, id, x, y, z) */
            static const int seq[3] = { 0, 1, 30 };
            if (s_ticks % 90 == 0) {
                int anim = seq[(s_ticks / 90) % 3];
                fr_call_args sa = {};
                sa.r[0] = fr_impl_this(); sa.r[1] = 100000u + i + 1u; sa.r[2] = (uint64_t)anim;
                uint64_t r = fr_call(ctx, 0x6DD84u, sa);
                fprintf(stderr, "[freeroam] script SetCharacterAnimation(id %u, anim %d) -> %llu; char+0xBF0C now %u\n",
                        100000u + i + 1u, anim, (unsigned long long)r, vm_read32((uint64_t)c + 0xBF0C));
            }
            fr_call_args pa = {};
            pa.r[0] = fr_impl_this(); pa.r[1] = 100000u + i + 1u;
            pa.f[0] = s_auto_start[i][0] + 0.05 * (s_ticks - 700); pa.f[1] = s_auto_start[i][1]; pa.f[2] = s_auto_start[i][2];
            fr_call(ctx, 0x83E50u, pa);
        }
    }
}

static void fr_auto(ppu_context* ctx)
{
    fr_auto_spam(ctx);
    fr_world w;
    if (s_ticks != 300 && s_ticks != 360 && s_ticks != 480 && s_ticks != 540 && s_ticks != 660) return;
    if (!fr_find_world(&w)) { fprintf(stderr, "[freeroam] auto tick %u: no table\n", s_ticks); return; }
    if (s_ticks == 480 || s_ticks == 660 || s_ticks == 300) fr_log_table();
    int done = 0;
    for (uint32_t i = 0; i < w.count && done < 4; i++) {
        if (!fr_char(w, i)) continue;
        s_sel = (int)i; done++;
        if (s_ticks == 300) fr_dump_selected();
        else if (s_ticks == 360) fr_play(ctx, 1);
        else if (s_ticks == 540) fr_play(ctx, 30);
    }
}

static void fr_tick(ppu_context* ctx)
{
    s_ticks++;
    if (s_log_every && s_ticks % s_log_every == 1) fr_log_table();
    if (s_auto) fr_auto(ctx);

    /* Poll the keys every tick so a held key never replays; act only when focused. */
    int f4 = fr_key_edge(VK_F4);
    int f5 = fr_key_edge(VK_F5), f6 = fr_key_edge(VK_F6), f7 = fr_key_edge(VK_F7),
        f8 = fr_key_edge(VK_F8), f9 = fr_key_edge(VK_F9);
    if (!fr_window_focused()) return;
    if (f4) {
        s_ctl = !s_ctl;
        g_pad_keyboard_blocked = s_ctl;
        s_ctl_anim = -1; s_jump_left = 0;
        fprintf(stderr, "[freeroam] control mode %s (keyboard %s the game)\n", s_ctl ? "ON" : "OFF",
                s_ctl ? "cut from" : "back to");
    }
    if (s_ctl) fr_control_tick(ctx);
    if (f5) {
        fr_world w;
        if (fr_find_world(&w) && w.count) {
            for (uint32_t k = 1; k <= w.count; k++) {          /* next non-empty slot */
                uint32_t slot = ((uint32_t)s_sel + k) % w.count;
                if (fr_char(w, slot)) { s_sel = (int)slot; break; }
            }
            fprintf(stderr, "[freeroam] selected slot %d (char 0x%08X)\n", s_sel, fr_char(w, (uint32_t)s_sel));
        }
    }
    if (f6) fr_play(ctx, 0);
    if (f7) fr_play(ctx, 1);
    if (f8) fr_play(ctx, 30);
    if (f9) { fr_log_table(); fr_dump_selected(); }
}

/* ---- per-frame hook probe ------------------------------------------------------------
 * DLLUpdate is called once, not every frame. PAIN_FR_PROBE=1 wraps the 51 virtuals of CPlayerNPC
 * (vtable 0x702438) and GameCamera::Update (0x25488) with call counters and prints, every 5 s,
 * how often each was called: the ones near 30/60 per second per object are per-frame candidates.
 * Only indirect calls (through the guest function table) are seen; a direct call is invisible. */
#include <array>
#include <utility>

#define FR_PROBE_MAX 64
static fr_fn          s_probe_orig[FR_PROBE_MAX];
static uint32_t       s_probe_code[FR_PROBE_MAX];
static const char*    s_probe_name[FR_PROBE_MAX];
static volatile LONG  s_probe_cnt[FR_PROBE_MAX];
static int            s_probe_n = 0;
static int            s_probe_trace_slot = -1;   /* the probe index of 0x1031CC, traced more */

template <int N> static void fr_probe_fn(ppu_context* c)
{
    LONG n = InterlockedIncrement(&s_probe_cnt[N]);
    if (n <= 6 || (N == s_probe_trace_slot && n <= 400 && n % 20 == 0))
        fprintf(stderr, "[probe] #%d 0x%06X call %ld: r3=0x%08X thread=%llu host-thread=%lu\n", N,
                s_probe_code[N], (long)n, (uint32_t)c->gpr[3], (unsigned long long)c->thread_id,
                GetCurrentThreadId());
    s_probe_orig[N](c);
}
template <int... I> static std::array<fr_fn, sizeof...(I)> fr_probe_make(std::integer_sequence<int, I...>)
{
    return { { &fr_probe_fn<I>... } };
}

static void fr_probe_add(uint32_t code, const char* name)
{
    if (!code || s_probe_n >= FR_PROBE_MAX) return;
    for (int i = 0; i < s_probe_n; i++) if (s_probe_code[i] == code) return;
    fr_fn orig = fr_find_engine_fn(code);
    if (!orig) return;
    static const auto wr = fr_probe_make(std::make_integer_sequence<int, FR_PROBE_MAX>());
    s_probe_orig[s_probe_n] = orig; s_probe_code[s_probe_n] = code; s_probe_name[s_probe_n] = name;
    if (code == 0x1031CCu) s_probe_trace_slot = s_probe_n;
    ppu_register_function(code, wr[s_probe_n]);
    s_probe_n++;
}

static DWORD WINAPI fr_probe_thread(LPVOID)
{
    LONG last[FR_PROBE_MAX] = {};
    for (;;) {
        Sleep(5000);
        for (int i = 0; i < s_probe_n; i++) {
            LONG now = s_probe_cnt[i];
            if (now != last[i])
                fprintf(stderr, "[probe] %-12s 0x%06X : %ld calls / 5 s\n", s_probe_name[i], s_probe_code[i],
                        (long)(now - last[i]));
            last[i] = now;
        }
        fprintf(stderr, "[probe] ----\n");
    }
}

static void fr_probe_install(void)
{
    static int done = 0;
    if (done) return;
    done = 1;
    const uint32_t vt = 0x702438u;                       /* CPlayerNPC */
    for (int i = 0; i < 51; i++) {
        uint32_t opd = vm_read32((uint64_t)vt + 8 + 4 * i);
        static char names[51][16];
        snprintf(names[i], sizeof names[i], "npc.slot%d", i);
        fr_probe_add(opd ? vm_read32(opd) : 0, names[i]);
    }
    fr_probe_add(0x25488u, "GameCamera");
    fprintf(stderr, "[freeroam] probe: %d function(s) wrapped\n", s_probe_n);
    CreateThread(nullptr, 0, fr_probe_thread, nullptr, 0, nullptr);
}

/* ---- script API capture ---------------------------------------------------------------
 * The level script drives its characters through CScriptingImplementation methods (r3 = this).
 * SetCharacterAnimation(this, id, anim) is 0x6DD84; it also stores the anim in char+0xBF0C, which the
 * NPC state coroutine replays. Wrap it to capture `this`, then call the script API ourselves. */
#define FR_FN_SETANIM    0x6DD84u
#define FR_FN_SETOBJPOS  0x83E50u     /* (this, id, f1=x, f2=y, f3=z): script-side placement, takes ids >= 100001 for characters */
static fr_fn    s_orig_setanim = nullptr;
static uint32_t s_impl_this = 0;
/* The CScriptingImplementation instance (vtable 0x706970, so vptr 0x706978): find it by scanning memory. */
static uint32_t fr_impl_this(void)
{
    static int tries = 0;
    if (s_impl_this || tries >= 3) return s_impl_this;
    if (s_ticks % 300 != 0) return 0;
    tries++;
    static const uint32_t ranges[][3] = { { 0x00700000u, 0x01800000u, 4 }, { 0x40000000u, 0x4C000000u, 16 } };
    for (const auto& r : ranges)
        for (uint32_t a = r[0]; a < r[1] && !s_impl_this; a += r[2])
            if (vm_read32(a) == 0x706978u && vm_read32((uint64_t)a + 0x74) != 0) s_impl_this = a;
    fprintf(stderr, "[freeroam] t=%u CScriptingImplementation object: 0x%08X (world ptr +0x74 = 0x%08X)\n", s_ticks,
            s_impl_this, s_impl_this ? vm_read32((uint64_t)s_impl_this + 0x74) : 0u);
    return s_impl_this;
}

static void fr_setanim_wrapper(ppu_context* ctx)
{
    static int n = 0;
    if (!s_impl_this) {
        s_impl_this = (uint32_t)ctx->gpr[3];
        fprintf(stderr, "[freeroam] script API this=0x%08X (captured from SetCharacterAnimation)\n", s_impl_this);
    }
    if (n < 12) { n++; fprintf(stderr, "[freeroam] script SetCharacterAnimation(id=%d, anim=%d)\n", (int)ctx->gpr[4], (int)ctx->gpr[5]); }
    s_orig_setanim(ctx);
}

static fr_fn s_orig_setanim2 = nullptr;
static void fr_setanim2_wrapper(ppu_context* ctx)       /* the other ABI variant, 0x7B730 */
{
    static int n = 0;
    if (!s_impl_this) {
        s_impl_this = (uint32_t)ctx->gpr[3];
        fprintf(stderr, "[freeroam] script API this=0x%08X (captured from 0x7B730)\n", s_impl_this);
    }
    if (n < 12) { n++; fprintf(stderr, "[freeroam] script 0x7B730(r4=%d, r5=%d)\n", (int)ctx->gpr[4], (int)ctx->gpr[5]); }
    s_orig_setanim2(ctx);
}

static void fr_setanim_install(void)
{
    static int done = 0;
    if (done) return;
    s_orig_setanim = fr_find_engine_fn(FR_FN_SETANIM);
    if (!s_orig_setanim) return;
    done = 1;
    ppu_register_function(FR_FN_SETANIM, fr_setanim_wrapper);
    s_orig_setanim2 = fr_find_engine_fn(0x7B730u);
    if (s_orig_setanim2) ppu_register_function(0x7B730u, fr_setanim2_wrapper);
}

/* ---- hook --------------------------------------------------------------------------- */

/* Per-frame tick. DLLUpdate runs once, so the tick rides on 0x1031CC: an empty virtual (just `blr`)
 * that the game thread calls once per frame (~30/s) on the global object 0x009A65D8, seen by the
 * probe. Other objects call the same stub too (bursts at level load/exit): they are filtered out. */
#define FR_FRAME_FN   0x1031CCu
#define FR_FRAME_OBJ  0x009A65D8u
static fr_fn s_orig_frame = nullptr;

static void fr_frame_wrapper(ppu_context* ctx)
{
    uint32_t self = (uint32_t)ctx->gpr[3];
    if (s_orig_frame) s_orig_frame(ctx);
    if (self != FR_FRAME_OBJ) return;
    uint64_t ret = ctx->gpr[3];
    fr_tick(ctx);
    ctx->gpr[3] = ret;
}

static void fr_frame_install(void)
{
    static int done = 0;
    if (done) return;
    s_orig_frame = fr_find_engine_fn(FR_FRAME_FN);
    if (!s_orig_frame) { fprintf(stderr, "[freeroam] frame hook: 0x%06X not in the function table\n", FR_FRAME_FN); return; }
    done = 1;
    ppu_register_function(FR_FRAME_FN, fr_frame_wrapper);
    fprintf(stderr, "[freeroam] per-frame tick installed on 0x%06X (object 0x%08X)\n", FR_FRAME_FN, FR_FRAME_OBJ);
}

/* Called by pain_prx.cpp after a level script's functions are registered. */
extern "C" void pain_freeroam_on_module_loaded(const pain_prx_desc* d)
{
    static int enabled = -1;
    if (enabled < 0) {
        enabled = getenv("PAIN_FREEROAM") && *getenv("PAIN_FREEROAM") == '1';
        const char* l = getenv("PAIN_FR_LOG");
        if (l) s_log_every = (uint32_t)strtoul(l, nullptr, 10);
        s_auto = getenv("PAIN_FR_AUTO") && *getenv("PAIN_FR_AUTO") == '1';
        if (enabled) fprintf(stderr, "[freeroam] enabled (log every %u ticks, auto=%d)\n", s_log_every, s_auto);
    }
    if (!enabled) return;
    if (getenv("PAIN_FR_PROBE") && *getenv("PAIN_FR_PROBE") == '1') fr_probe_install();

    fr_frame_install();
    fr_setanim_install();
    fprintf(stderr, "[freeroam] level script %s loaded\n", d->key);
}
