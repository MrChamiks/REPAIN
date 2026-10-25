/* Native fast paths for PAIN's SPU geometry job (job 203,
 * jobmod_3b6e4ed16a69_e11b00; map in work/JOB203_ANALYSIS.md).
 *
 * Each hook "fast-forwards" one counted loop of the lifted code: it performs
 * every iteration but the last directly on the local store and advances the
 * loop-carried registers, then the lifted body runs the final iteration
 * itself. The registers the loop leaves behind are therefore exactly the
 * lifted ones by construction, and the hook needs to reproduce only the
 * loop's memory effects and its carried counter. A hook does nothing when the
 * loop state is outside what it was written for (the lifted loop then runs
 * every iteration as before).
 *
 *   SPU_J203_NATIVE=0   off (all hooks return at once)
 *   SPU_J203_AB=<n>     every n-th call per hook, also run the same iterations
 *                       with the literal SPU operations on two scratch copies
 *                       of the context and compare registers + local store;
 *                       report the first mismatches.
 *
 * Inserted into the lifted source by work/j203_hooks.py. */
#include "spu_context.h"
#include "spu_helpers.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <windows.h>

static int s_on = -1, s_ab = -1;
static int j203_on(void)
{
    if (s_on < 0) {
        const char* e = getenv("SPU_J203_NATIVE");
        s_on = !(e && *e == '0');
        e = getenv("SPU_J203_AB");
        s_ab = e ? atoi(e) : 0;
        if (s_on) fprintf(stderr, "[j203] native loop hooks on%s\n", s_ab ? " (A/B check)" : "");
    }
    return s_on;
}

/* ---- A/B check -------------------------------------------------------- */
static __declspec(thread) spu_context* t_ref;
static __declspec(thread) spu_context* t_nat;

static spu_context* ab_clone(spu_context** slot, const spu_context* src)
{
    if (!*slot) *slot = (spu_context*)_aligned_malloc(sizeof(spu_context), 64);
    spu_context* d = *slot;
    memcpy(d->gpr, src->gpr, sizeof src->gpr);
    memcpy(d->ls_store, src->ls, SPU_LS_SIZE);
    d->ls = d->ls_store;
    d->image_id = src->image_id; d->policy_mode = src->policy_mode;
    return d;
}

static volatile long s_ab_calls, s_ab_bad;
/* skip: registers the reference writes as scratch but the native path does
 * not (they are rewritten by the final lifted iteration anyway). */
static void ab_compare(const char* name, const spu_context* ref, const spu_context* nat,
                       const unsigned char* skip, int nskip)
{
    int bad = 0;
    for (int r = 0; r < 128; r++) {
        int sk = 0;
        for (int i = 0; i < nskip; i++) sk |= (skip[i] == r);
        if (sk || !memcmp(&ref->gpr[r], &nat->gpr[r], 16)) continue;
        if (bad++ < 4)
            fprintf(stderr, "[j203-ab] %s: r%d ref %08X %08X %08X %08X nat %08X %08X %08X %08X\n", name, r,
                    ref->gpr[r]._u32[0], ref->gpr[r]._u32[1], ref->gpr[r]._u32[2], ref->gpr[r]._u32[3],
                    nat->gpr[r]._u32[0], nat->gpr[r]._u32[1], nat->gpr[r]._u32[2], nat->gpr[r]._u32[3]);
    }
    if (memcmp(ref->ls, nat->ls, SPU_LS_SIZE)) {
        for (uint32_t a = 0; a < SPU_LS_SIZE; a++)
            if (ref->ls[a] != nat->ls[a]) {
                if (bad++ < 8)
                    fprintf(stderr, "[j203-ab] %s: LS[0x%05X] ref %02X nat %02X\n", name, a, ref->ls[a], nat->ls[a]);
                else break;
            }
    }
    const long n = InterlockedIncrement(&s_ab_calls);
    if (bad) InterlockedIncrement(&s_ab_bad);
    if (bad || (n & 0x3FF) == 0)
        fprintf(stderr, "[j203-ab] %ld checks, %ld mismatching (last: %s %s)\n", n, s_ab_bad, name, bad ? "BAD" : "ok");
}

#define AB_BEGIN(name, cnt)                                                      \
    static volatile long _abn_##cnt;                                             \
    const int _ab = s_ab > 0 && (InterlockedIncrement(&_abn_##cnt) % s_ab) == 0; \
    spu_context *_ref = 0, *_nat = 0;                                            \
    if (_ab) { _ref = ab_clone(&t_ref, ctx); _nat = ab_clone(&t_nat, ctx); }

/* ---- 0x7D9C: identity remap table (called from 0x7D70) ----------------
 *   loop: r5 = r7+r7; r9 = r7 << 4 (halfwords); r7 += 1;
 *         halfword at LS[r8 + r5] = low half of r9's word 0;
 *         until r7 == r10 (preferred slots). Carried: r7. */
static void ff7D9C_ref(spu_context* c, uint32_t k)
{
    for (uint32_t j = 0; j < k; j++) {
        c->gpr[5] = spu_a(c->gpr[7], c->gpr[7]);
        c->gpr[9] = spu_shlhi(c->gpr[7], 4);
        c->gpr[7] = spu_ai(c->gpr[7], 1);
        c->gpr[4] = spu_ls_read128(c, c->gpr[5]._u32[0] + c->gpr[8]._u32[0]);
        c->gpr[6] = spu_chx(c->gpr[5], c->gpr[8]);
        c->gpr[2] = spu_ceq(c->gpr[10], c->gpr[7]);
        c->gpr[4] = spu_shufb(c->gpr[9], c->gpr[4], c->gpr[6]);
        spu_ls_write128(c, c->gpr[5]._u32[0] + c->gpr[8]._u32[0], c->gpr[4]);
    }
}
static void ff7D9C_nat(spu_context* c, uint32_t k)
{
    const uint32_t i0 = c->gpr[7]._u32[0], base = c->gpr[8]._u32[0];
    uint8_t* ls = c->ls;
    for (uint32_t j = 0; j < k; j++) {
        const uint32_t i = i0 + j, a = 2u * i + base;
        const uint16_t v = (uint16_t)(i << 4);
        uint8_t* p = ls + ((a & 0x3FFF0u) | (a & 0xEu));
        p[0] = (uint8_t)(v >> 8); p[1] = (uint8_t)v;
    }
    for (int l = 0; l < 4; l++) c->gpr[7]._u32[l] += k;
}
void j203_ff_7D9C(spu_context* ctx)
{
    if (!j203_on()) return;
    const uint32_t i0 = ctx->gpr[7]._u32[0], n = ctx->gpr[10]._u32[0];
    if (i0 >= n || n - i0 < 2 || n - i0 > 0x10000u) return;
    const uint32_t k = n - i0 - 1;
    AB_BEGIN("7D9C", 7D9C)
    ff7D9C_nat(ctx, k);
    if (_ab) {
        static const unsigned char sk[] = {2, 4, 5, 6, 9};
        ff7D9C_ref(_ref, k); ff7D9C_nat(_nat, k);
        ab_compare("7D9C", _ref, _nat, sk, sizeof sk);
    }
}

/* ---- 0x4E4C: main's clear of the state block S[0..0x500) --------------
 *   loop: word at LS[r7 + r81] = r6 word 0; r7 += 4; until r7 == r4.
 *   Carried: r7. */
static void ff4E4C_ref(spu_context* c, uint32_t k)
{
    for (uint32_t j = 0; j < k; j++) {
        c->gpr[2] = spu_ls_read128(c, c->gpr[7]._u32[0] + c->gpr[81]._u32[0]);
        c->gpr[3] = spu_cwx(c->gpr[7], c->gpr[81]);
        c->gpr[2] = spu_shufb(c->gpr[6], c->gpr[2], c->gpr[3]);
        spu_ls_write128(c, c->gpr[7]._u32[0] + c->gpr[81]._u32[0], c->gpr[2]);
        c->gpr[7] = spu_ai(c->gpr[7], 4);
        c->gpr[2] = spu_ceq(c->gpr[7], c->gpr[4]);
    }
}
static void ff4E4C_nat(spu_context* c, uint32_t k)
{
    const uint32_t i0 = c->gpr[7]._u32[0], base = c->gpr[81]._u32[0], v = c->gpr[6]._u32[0];
    const uint8_t be[4] = { (uint8_t)(v >> 24), (uint8_t)(v >> 16), (uint8_t)(v >> 8), (uint8_t)v };
    uint8_t* ls = c->ls;
    for (uint32_t j = 0; j < k; j++) {
        const uint32_t a = i0 + 4u * j + base;
        memcpy(ls + (a & 0x3FFFCu), be, 4);
    }
    for (int l = 0; l < 4; l++) c->gpr[7]._u32[l] += 4u * k;
}
void j203_ff_4E4C(spu_context* ctx)
{
    if (!j203_on()) return;
    const uint32_t i0 = ctx->gpr[7]._u32[0], e = ctx->gpr[4]._u32[0], d = e - i0;
    if ((d & 3u) || d / 4u < 2 || d / 4u > 0x10000u) return;
    const uint32_t k = d / 4u - 1;
    AB_BEGIN("4E4C", 4E4C)
    ff4E4C_nat(ctx, k);
    if (_ab) {
        static const unsigned char sk[] = {2, 3};
        ff4E4C_ref(_ref, k); ff4E4C_nat(_nat, k);
        ab_compare("4E4C", _ref, _nat, sk, sizeof sk);
    }
}

/* ---- whole-kernel hooks ------------------------------------------------
 * A kernel reached from compiled C (GCC SPU ABI) may leave the volatile
 * registers r2..r79 in any state: the caller only relies on r0/r1, r3 (when
 * it returns a value) and r80..r127. A native kernel performs the local-store
 * effects and returns 1; the lifted entry then returns as `bi $0` would. */

/* Run lifted code on a clone until it returns to ret_pc. */
static void ab_run_lifted(spu_context* c, void (*fn)(spu_context*), uint32_t ret_pc)
{
    void (*saved)(spu_context*) = g_spu_trampoline_fn;
    g_spu_trampoline_fn = 0;
    fn(c);
    for (int guard = 0; g_spu_trampoline_fn && guard < 1000000; guard++) {
        if (((uint32_t)c->pc & SPU_LS_MASK) == (ret_pc & SPU_LS_MASK)) break;
        void (*t)(spu_context*) = g_spu_trampoline_fn;
        g_spu_trampoline_fn = 0;
        t(c);
    }
    g_spu_trampoline_fn = saved;
}
static spu_context* ab_clone_full(spu_context** slot, const spu_context* src)
{
    if (!*slot) *slot = (spu_context*)_aligned_malloc(sizeof(spu_context), 64);
    spu_context* d = *slot;
    memcpy(d, src, sizeof *d);
    memcpy(d->ls_store, src->ls, SPU_LS_SIZE);
    d->ls = d->ls_store;
    return d;
}
static const unsigned char k_volatile[] = {
     2,  4,  5,  6,  7,  8,  9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50,
    51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74,
    75, 76, 77, 78, 79 };

/* ---- 0x11300: F32 attribute stream writer (format 0 of compressor 0x5DF8)
 *   r3 = 16 B-per-vertex work table, r4 = output stream, r5 = stride,
 *   r6 = components (x4 bytes), r7 = u16 remap table (byte offsets into r3),
 *   r8 = vertex count. Net effect (hypothesis checked by the A/B):
 *   for j < count: out[j*stride .. +4*ncomp) = quadword at (r3 + remap[j])
 *   bytes [0, 4*ncomp). */
static int k11300_nat(spu_context* c)
{
    const uint32_t src = c->gpr[3]._u32[0], dst = c->gpr[4]._u32[0], stride = c->gpr[5]._u32[0];
    const uint32_t nb = c->gpr[6]._u32[0] * 4u, remap = c->gpr[7]._u32[0], count = c->gpr[8]._u32[0];
    if (!nb || nb > 16 || stride < nb || stride > 0x1000 || count > 0x4000 ||
        (remap & 1u) || remap + 2u * count > SPU_LS_SIZE ||
        (uint64_t)dst + (uint64_t)count * stride + 16 > SPU_LS_SIZE || src >= SPU_LS_SIZE)
        return 0;
    uint8_t* ls = c->ls;
    for (uint32_t j = 0; j < count; j++) {
        const uint8_t* r = ls + remap + 2u * j;
        const uint32_t idx = ((uint32_t)r[0] << 8) | r[1];
        memcpy(ls + dst + j * stride, ls + ((src + idx) & 0x3FFF0u), nb);
    }
    return 1;
}
void jobmod_3b6e4ed16a69_e11b00_spu_func_00011300(spu_context* ctx);
int j203_k11300(spu_context* ctx)
{
    if (!j203_on()) return 0;
    static volatile long abn;
    if (s_ab > 0 && (InterlockedIncrement(&abn) % s_ab) == 0) {
        spu_context* ref = ab_clone_full(&t_ref, ctx);
        spu_context* nat = ab_clone_full(&t_nat, ctx);
        if (!k11300_nat(nat)) return 0;
        static __declspec(thread) int busy;
        if (busy) return k11300_nat(ctx);
        busy = 1;
        ab_run_lifted(ref, jobmod_3b6e4ed16a69_e11b00_spu_func_00011300, ctx->gpr[0]._u32[0]);
        busy = 0;
        ab_compare("11300", ref, nat, k_volatile, sizeof k_volatile);
    }
    return k11300_nat(ctx);
}

static volatile long s_bail[4];

/* ---- 0xBD40: F32 attribute gather (decompress format 0, from op 9) ------
 *   r3 = input stream, r4 = stride, r5 = 16 B-per-vertex table, r6 = components,
 *   r7 = count. Phases of 2^s vertices keep the source alignment fixed
 *   (s = byte 0x15ED0[stride & 15] & 7). Per vertex: the 16 bytes at
 *   src + j*stride (unaligned) -> table[j]. A phase whose components fit in one
 *   source quadword loads only that one and pads from stale registers: bail
 *   out to the lifted code for those. */
static int kBD40_nat(spu_context* c)
{
    const uint32_t src = c->gpr[3]._u32[0], stride = c->gpr[4]._u32[0], dst = c->gpr[5]._u32[0];
    const uint32_t nb = c->gpr[6]._u32[0] * 4u, count = c->gpr[7]._u32[0];
    if (!count) return 1;
    if (!nb || nb > 16 || !stride || stride > 0x1000 || count > 0x4000 ||
        (uint64_t)src + (uint64_t)count * stride + 32 > SPU_LS_SIZE ||
        (uint64_t)dst + 16ull * count > SPU_LS_SIZE)
        return 0;
    const uint32_t s = c->ls[0x15ED0 + (stride & 15u)] & 7u, ph = 1u << s;
    for (uint32_t p = 0; p < ph && p < count; p++)
        if (((src + p * stride) & 15u) + nb <= 16u) { InterlockedIncrement(&s_bail[0]); return 0; }
    uint8_t* ls = c->ls;
    for (uint32_t j = 0; j < count; j++)
        memcpy(ls + ((dst + 16u * j) & 0x3FFF0u), ls + src + j * stride, 16);
    return 1;
}
void jobmod_3b6e4ed16a69_e11b00_spu_func_0000BD40(spu_context* ctx);
int j203_kBD40(spu_context* ctx)
{
    if (!j203_on()) return 0;
    { static volatile long n; const long k = InterlockedIncrement(&n);
      if (s_ab > 0 && (k & 0xFFF) == 0)
          fprintf(stderr, "[j203] BD40 %ld calls, %ld single-load bails (nb=%u stride=%u src&15=%u)\n", k, s_bail[0],
                  ctx->gpr[6]._u32[0] * 4u, ctx->gpr[4]._u32[0], ctx->gpr[3]._u32[0] & 15u); }
    static volatile long abn;
    if (s_ab > 0 && (InterlockedIncrement(&abn) % s_ab) == 0) {
        spu_context* ref = ab_clone_full(&t_ref, ctx);
        spu_context* nat = ab_clone_full(&t_nat, ctx);
        if (!kBD40_nat(nat)) return 0;
        ab_run_lifted(ref, jobmod_3b6e4ed16a69_e11b00_spu_func_0000BD40, ctx->gpr[0]._u32[0]);
        ab_compare("BD40", ref, nat, k_volatile, sizeof k_volatile);
    }
    return kBD40_nat(ctx);
}

/* ---- 0xBCC0: index expansion (load index list, type 0) ------------------
 *   r3 = 3 x u16 per triangle, r4 = out 4 x u16 per triangle, r5 = triangles.
 *   Groups of 8 triangles (48 B in, 64 B out), ceil(n/8) groups; hypothesis:
 *   out tri = (i0, i1, i2, i0). */
static int kBCC0_nat(spu_context* c)
{
    const uint32_t src = c->gpr[3]._u32[0], dst = c->gpr[4]._u32[0], n = c->gpr[5]._u32[0];
    if (!n) return 1;
    const uint32_t g = (n + 7u) >> 3;
    if (n > 0x10000 || (src & 15u) || (dst & 15u) ||
        (uint64_t)src + 48ull * g > SPU_LS_SIZE || (uint64_t)dst + 64ull * g > SPU_LS_SIZE)
        return 0;
    uint8_t* ls = c->ls;
    for (uint32_t t = 0; t < 8u * g; t++) {
        const uint8_t* i = ls + src + 6u * t;
        uint8_t* o = ls + dst + 8u * t;
        uint8_t tmp[8];
        memcpy(tmp, i, 6); tmp[6] = i[0]; tmp[7] = i[1];
        memcpy(o, tmp, 8);
    }
    return 1;
}
void jobmod_3b6e4ed16a69_e11b00_spu_func_0000BCC0(spu_context* ctx);
int j203_kBCC0(spu_context* ctx)
{
    if (!j203_on()) return 0;
    static volatile long abn;
    if (s_ab > 0 && (InterlockedIncrement(&abn) % s_ab) == 0) {
        spu_context* ref = ab_clone_full(&t_ref, ctx);
        spu_context* nat = ab_clone_full(&t_nat, ctx);
        if (!kBCC0_nat(nat)) return 0;
        ab_run_lifted(ref, jobmod_3b6e4ed16a69_e11b00_spu_func_0000BCC0, ctx->gpr[0]._u32[0]);
        ab_compare("BCC0", ref, nat, k_volatile, sizeof k_volatile);
    }
    return kBCC0_nat(ctx);
}


/* ---- 0x5758: command-list interpreter, operand fetch --------------------
 * Before each handler call the lifted loop rebuilds r82/r83 = the 16 command
 * halfwords at cp = word 0 of LS[r84+0xF0] with 16 lqx/rotqby/shufb steps, then
 * derives the opcode (r81), the end flag (r80) and the handler address (r2).
 * Native: two 16-byte reads. The insertion controls and offsets live in
 * r85..r108, set by the interpreter prologue; the native path is used only
 * while they equal a set the A/B reference has already confirmed. */
static void d5758_ref(spu_context* c)
{
    c->gpr[3] = spu_ori(c->gpr[84], 0);
    c->gpr[9] = spu_ls_read128(c, c->gpr[84]._u32[0] + 0xF0);
    c->gpr[2] = spu_ai(c->gpr[9], 14);
    c->gpr[12] = spu_ls_read128(c, c->gpr[9]._u32[0] + 0x0);
    c->gpr[4] = spu_a(c->gpr[9], c->gpr[104]);
    c->gpr[8] = spu_ls_read128(c, c->gpr[9]._u32[0] + c->gpr[104]._u32[0]);
    c->gpr[5] = spu_a(c->gpr[9], c->gpr[103]);
    c->gpr[10] = spu_ls_read128(c, c->gpr[9]._u32[0] + c->gpr[103]._u32[0]);
    c->gpr[4] = spu_ai(c->gpr[4], 14);
    c->gpr[11] = spu_ls_read128(c, c->gpr[9]._u32[0] + c->gpr[102]._u32[0]);
    c->gpr[5] = spu_ai(c->gpr[5], 14);
    c->gpr[13] = spu_ls_read128(c, c->gpr[9]._u32[0] + c->gpr[99]._u32[0]);
    c->gpr[6] = spu_a(c->gpr[9], c->gpr[102]);
    c->gpr[15] = spu_ls_read128(c, c->gpr[9]._u32[0] + c->gpr[98]._u32[0]);
    c->gpr[7] = spu_a(c->gpr[9], c->gpr[99]);
    c->gpr[2] = spu_rotqby(c->gpr[12], c->gpr[2]);
    c->gpr[6] = spu_ai(c->gpr[6], 14);
    c->gpr[4] = spu_rotqby(c->gpr[8], c->gpr[4]);
    c->gpr[7] = spu_ai(c->gpr[7], 14);
    c->gpr[5] = spu_rotqby(c->gpr[10], c->gpr[5]);
    c->gpr[10] = spu_a(c->gpr[9], c->gpr[98]);
    c->gpr[6] = spu_rotqby(c->gpr[11], c->gpr[6]);
    c->gpr[14] = spu_ai(c->gpr[9], 14);
    c->gpr[82] = spu_shufb(c->gpr[2], c->gpr[82], c->gpr[107]);
    c->gpr[10] = spu_ai(c->gpr[10], 14);
    c->gpr[17] = spu_ls_read128(c, c->gpr[9]._u32[0] + 0x10);
    c->gpr[11] = spu_a(c->gpr[9], c->gpr[95]);
    c->gpr[8] = spu_rotqby(c->gpr[13], c->gpr[7]);
    c->gpr[12] = spu_a(c->gpr[9], c->gpr[92]);
    c->gpr[16] = spu_ls_read128(c, c->gpr[9]._u32[0] + c->gpr[95]._u32[0]);
    c->gpr[11] = spu_ai(c->gpr[11], 14);
    c->gpr[82] = spu_shufb(c->gpr[4], c->gpr[82], c->gpr[105]);
    c->gpr[12] = spu_ai(c->gpr[12], 14);
    c->gpr[7] = spu_rotqby(c->gpr[15], c->gpr[10]);
    c->gpr[13] = spu_a(c->gpr[9], c->gpr[93]);
    c->gpr[4] = spu_ls_read128(c, c->gpr[9]._u32[0] + c->gpr[92]._u32[0]);
    c->gpr[10] = spu_a(c->gpr[9], c->gpr[88]);
    c->gpr[2] = spu_rotqby(c->gpr[17], c->gpr[14]);
    c->gpr[13] = spu_ai(c->gpr[13], 14);
    c->gpr[82] = spu_shufb(c->gpr[5], c->gpr[82], c->gpr[101]);
    c->gpr[14] = spu_a(c->gpr[9], c->gpr[90]);
    c->gpr[17] = spu_ls_read128(c, c->gpr[9]._u32[0] + c->gpr[93]._u32[0]);
    c->gpr[10] = spu_ai(c->gpr[10], 14);
    c->gpr[5] = spu_rotqby(c->gpr[16], c->gpr[11]);
    c->gpr[14] = spu_ai(c->gpr[14], 14);
    c->gpr[18] = spu_ls_read128(c, c->gpr[9]._u32[0] + c->gpr[90]._u32[0]);
    c->gpr[15] = spu_a(c->gpr[9], c->gpr[89]);
    c->gpr[82] = spu_shufb(c->gpr[6], c->gpr[82], c->gpr[100]);
    c->gpr[11] = spu_a(c->gpr[9], c->gpr[87]);
    c->gpr[4] = spu_rotqby(c->gpr[4], c->gpr[12]);
    c->gpr[15] = spu_ai(c->gpr[15], 14);
    c->gpr[83] = spu_shufb(c->gpr[2], c->gpr[83], c->gpr[107]);
    c->gpr[11] = spu_ai(c->gpr[11], 14);
    c->gpr[6] = spu_rotqby(c->gpr[17], c->gpr[13]);
    c->gpr[12] = spu_a(c->gpr[9], c->gpr[86]);
    c->gpr[82] = spu_shufb(c->gpr[8], c->gpr[82], c->gpr[97]);
    c->gpr[8] = spu_a(c->gpr[9], c->gpr[85]);
    c->gpr[16] = spu_ls_read128(c, c->gpr[9]._u32[0] + c->gpr[88]._u32[0]);
    c->gpr[12] = spu_ai(c->gpr[12], 14);
    c->gpr[2] = spu_rotqby(c->gpr[18], c->gpr[14]);
    c->gpr[8] = spu_ai(c->gpr[8], 14);
    c->gpr[83] = spu_shufb(c->gpr[4], c->gpr[83], c->gpr[105]);
    c->gpr[82] = spu_shufb(c->gpr[7], c->gpr[82], c->gpr[96]);
    c->gpr[13] = spu_ls_read128(c, c->gpr[9]._u32[0] + c->gpr[89]._u32[0]);
    c->gpr[7] = spu_ls_read128(c, c->gpr[9]._u32[0] + c->gpr[86]._u32[0]);
    c->gpr[4] = spu_rotqby(c->gpr[16], c->gpr[10]);
    c->gpr[82] = spu_shufb(c->gpr[5], c->gpr[82], c->gpr[94]);
    c->gpr[83] = spu_shufb(c->gpr[2], c->gpr[83], c->gpr[101]);
    c->gpr[2] = spu_ls_read128(c, c->gpr[9]._u32[0] + c->gpr[87]._u32[0]);
    c->gpr[5] = spu_rotqby(c->gpr[13], c->gpr[15]);
    c->gpr[82] = spu_shufb(c->gpr[6], c->gpr[82], c->gpr[91]);
    c->gpr[83] = spu_shufb(c->gpr[4], c->gpr[83], c->gpr[100]);
    c->gpr[9] = spu_ls_read128(c, c->gpr[9]._u32[0] + c->gpr[85]._u32[0]);
    c->gpr[6] = spu_rotqby(c->gpr[7], c->gpr[12]);
    c->gpr[4] = spu_ori(c->gpr[82], 0);
    c->gpr[80] = spu_rotqmbyi(c->gpr[82], -15);
    c->gpr[2] = spu_rotqby(c->gpr[2], c->gpr[11]);
    c->gpr[83] = spu_shufb(c->gpr[5], c->gpr[83], c->gpr[97]);
    c->gpr[80] = spu_shlqbyi(c->gpr[80], 12);
    c->gpr[5] = spu_rotqby(c->gpr[9], c->gpr[8]);
    c->gpr[83] = spu_shufb(c->gpr[2], c->gpr[83], c->gpr[96]);
    c->gpr[81] = spu_andi(c->gpr[80], 255);
    c->gpr[80] = spu_ceqbi(c->gpr[80], 0);
    c->gpr[2] = spu_shli(c->gpr[81], 2);
    c->gpr[83] = spu_shufb(c->gpr[6], c->gpr[83], c->gpr[94]);
    c->gpr[80] = spu_xsbh(c->gpr[80]);
    c->gpr[6] = spu_a(c->gpr[2], c->gpr[108]);
    c->gpr[2] = spu_ls_read128(c, c->gpr[2]._u32[0] + c->gpr[108]._u32[0]);
    c->gpr[83] = spu_shufb(c->gpr[5], c->gpr[83], c->gpr[91]);
    c->gpr[5] = spu_ori(c->gpr[83], 0);
    c->gpr[2] = spu_rotqby(c->gpr[2], c->gpr[6]);
}
static inline u128 be16_to_reg(const uint8_t* p)
{
    u128 v; uint32_t w[4]; memcpy(w, p, 16);
    for (int i = 0; i < 4; i++) v._u32[i] = __builtin_bswap32(w[i]);
    return v;
}
static void d5758_nat(spu_context* c, uint32_t cp)
{
    uint8_t* ls = c->ls;
    c->gpr[3] = spu_ori(c->gpr[84], 0);
    c->gpr[82] = be16_to_reg(ls + cp);
    c->gpr[83] = be16_to_reg(ls + cp + 16);
    c->gpr[4] = spu_ori(c->gpr[82], 0);
    c->gpr[80] = spu_rotqmbyi(c->gpr[82], -15);
    c->gpr[80] = spu_shlqbyi(c->gpr[80], 12);
    c->gpr[81] = spu_andi(c->gpr[80], 255);
    c->gpr[80] = spu_ceqbi(c->gpr[80], 0);
    c->gpr[2] = spu_shli(c->gpr[81], 2);
    c->gpr[80] = spu_xsbh(c->gpr[80]);
    c->gpr[6] = spu_a(c->gpr[2], c->gpr[108]);
    c->gpr[2] = spu_ls_read128(c, c->gpr[2]._u32[0] + c->gpr[108]._u32[0]);
    c->gpr[5] = spu_ori(c->gpr[83], 0);
    c->gpr[2] = spu_rotqby(c->gpr[2], c->gpr[6]);
}
static __declspec(thread) u128 t_d5758_ok[24];   /* r85..r108 confirmed by the A/B */
static __declspec(thread) int t_d5758_have;
int j203_d5758(spu_context* ctx)
{
    if (!j203_on()) return 0;
    const uint32_t cp = spu_ls_read128(ctx, ctx->gpr[84]._u32[0] + 0xF0)._u32[0];
    if ((cp & 1u) || cp + 32u > SPU_LS_SIZE) return 0;
    static volatile long abn;
    const int force = s_ab > 0 && (InterlockedIncrement(&abn) % s_ab) == 0;
    if (!force && t_d5758_have && !memcmp(t_d5758_ok, &ctx->gpr[85], sizeof t_d5758_ok)) {
        d5758_nat(ctx, cp);
        return 1;
    }
    /* unconfirmed constants (or a sampled check): run both on clones */
    spu_context* ref = ab_clone(&t_ref, ctx);
    spu_context* nat = ab_clone(&t_nat, ctx);
    d5758_ref(ref); d5758_nat(nat, cp);
    static const unsigned char sk[] = {7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18};
    int same = !memcmp(ref->ls, nat->ls, SPU_LS_SIZE);
    for (int r = 0; r < 128 && same; r++) {
        int skip = 0; for (unsigned i = 0; i < sizeof sk; i++) skip |= (sk[i] == r);
        if (!skip && memcmp(&ref->gpr[r], &nat->gpr[r], 16)) same = 0;
    }
    if (force || !same) ab_compare("5758", ref, nat, sk, sizeof sk);
    if (!same) return 0;                       /* lifted code runs */
    memcpy(t_d5758_ok, &ctx->gpr[85], sizeof t_d5758_ok); t_d5758_have = 1;
    d5758_nat(ctx, cp);
    return 1;
}

/* ======================================================================
 * Kernel 0x10440 loops (Edge geometry transform + cull; work/JOB203_ANALYSIS.md
 * 4.1, NOTES 25 Oct). Hooked at the loop functions, not the kernel: the lifted
 * setup code computes the matrix columns and masks exactly, the native loop
 * reads them from the registers and does the per-vertex / per-triangle work
 * with the same helper operations (bit-exact SPU float semantics), lane-wise
 * in SoA form -- without the software pipeline, its SPU shuffles and its
 * register-file traffic.
 *
 * Not reproduced (unobservable): the pipeline warm-up writes (the transform's
 * first iterations store garbage 64 bytes past the end of its output; the
 * cull loop stores each candidate at the next free slot whether kept or not)
 * and the pipeline registers left behind. The outputs that matter are exact:
 * the transformed records [0, N16), the kept triangles [0, 8*kept), r24, r41.
 * ====================================================================== */
static __declspec(thread) int t_nohook;   /* A/B reference run: lifted loops only */
static __declspec(thread) int t_in_ab;    /* inside an A/B run: no nested check */
static int s_ab_candx = 0;   /* 1: also ignore the cull candidate quadword (debug; the chain is reproduced) */

/* ---- 0x10660: transform 4 vertices per group (SoA lanes = vertices) ----
 *   in  = r38 - N16 (16 B per vertex, x y z used), out = r8, N16 = r19 - r8
 *   cw = fma(Z,r42, fma(Y,r39, fma(X,r37,r44)))      (clip w)
 *   c1 = fma(Z,r59, fma(Y,r58, fma(X,r2,r26)))       (clip-tested coordinate)
 *   c2 = fma(Z,r50, fma(Y,r49, fma(X,r46,r51)))
 *   c3 = fma(Z,r56, fma(Y,r53, fma(X,r52,r32)))
 *   e = fi(cw, frest(|cw|)); rw = fma(e, 1 - e*cw, e)
 *   record = [rw*c3 - r27, c2*rw - r27, (-|cw| > c1), (c1 > |cw|)] */
static int l10660_nat(spu_context* c)
{
    const uint32_t out = c->gpr[8]._u32[0], n16 = c->gpr[19]._u32[0] - out;
    const uint32_t in = c->gpr[38]._u32[0] - n16;
    if ((n16 & 63u) || n16 == 0 || n16 > 0x20000u || (out & 15u) || (in & 15u) ||
        out + n16 > SPU_LS_SIZE || in + n16 > SPU_LS_SIZE)
        return 0;
    const u128 m37 = c->gpr[37], m44 = c->gpr[44], m39 = c->gpr[39], m42 = c->gpr[42];
    const u128 m2 = c->gpr[2], m26 = c->gpr[26], m58 = c->gpr[58], m59 = c->gpr[59];
    const u128 m46 = c->gpr[46], m51 = c->gpr[51], m49 = c->gpr[49], m50 = c->gpr[50];
    const u128 m52 = c->gpr[52], m32 = c->gpr[32], m53 = c->gpr[53], m56 = c->gpr[56];
    const u128 one = c->gpr[25], bias = c->gpr[27], sign = c->gpr[22];
    for (uint32_t g = 0; g < n16; g += 64) {
        u128 v[4], X, Y, Z;
        for (int j = 0; j < 4; j++) v[j] = spu_ls_read128(c, in + g + 16u * j);
        for (int j = 0; j < 4; j++) { X._u32[j] = v[j]._u32[0]; Y._u32[j] = v[j]._u32[1]; Z._u32[j] = v[j]._u32[2]; }
        const u128 cw = spu_fma(m42, Z, spu_fma(m39, Y, spu_fma(m37, X, m44)));
        const u128 c1 = spu_fma(Z, m59, spu_fma(m58, Y, spu_fma(X, m2, m26)));
        const u128 c2 = spu_fma(Z, m50, spu_fma(m49, Y, spu_fma(m46, X, m51)));
        const u128 c3 = spu_fma(Z, m56, spu_fma(m53, Y, spu_fma(m52, X, m32)));
        const u128 aw = spu_andc(cw, sign);
        const u128 e = spu_fi(cw, spu_frest(aw));
        const u128 rw = spu_fma(e, spu_fnms(e, cw, one), e);
        const u128 sx = spu_fms(rw, c3, bias), sy = spu_fms(c2, rw, bias);
        const u128 fa = spu_fcgt(spu_or(cw, sign), c1), fb = spu_fcgt(c1, aw);
        for (int j = 0; j < 4; j++) {
            u128 r; r._u32[0] = sx._u32[j]; r._u32[1] = sy._u32[j]; r._u32[2] = fa._u32[j]; r._u32[3] = fb._u32[j];
            spu_ls_write128(c, out + g + 16u * j, r);
        }
    }
    return 1;
}

/* ---- 0x10900: cull loop A, 4 triangles per group (SoA lanes = triangles) --
 *   tris at r3 (8 B: i0 i1 i2 pad, u16), records at r8 + index*16 (from 0x10660),
 *   ntris = r12 word 0. Per triangle (same operations as the lifted loop):
 *   edges, area epsilon, cross product; bounding box by fcgt/selb; cflts(172)
 *   sample test; byte flags combined with the r32/r40/r28/r7 patterns; kept if no
 *   byte has bit 7 set. Kept triangles are appended in place at r3 + 8*k. */
static void tri_addrs(const uint8_t* q, int perhalf, uint32_t r8, uint32_t a[2][3])
{
    uint16_t h[8], s[8];
    for (int k = 0; k < 8; k++) h[k] = (uint16_t)((q[2 * k] << 8) | q[2 * k + 1]);
    if (perhalf) for (int k = 0; k < 8; k++) s[k] = (uint16_t)(h[k] << 4);                          /* shlhi 4 */
    else for (int k = 0; k < 8; k++) s[k] = (uint16_t)((h[k] << 4) | (k < 7 ? h[k + 1] >> 12 : 0)); /* shlqbii 4 */
    const uint32_t w[2][3] = { { s[0], ((uint32_t)s[0] << 16) | s[1], ((uint32_t)s[1] << 16) | s[2] },
                               { s[4], ((uint32_t)s[4] << 16) | s[5], ((uint32_t)s[5] << 16) | s[6] } };
    for (int t = 0; t < 2; t++) for (int v = 0; v < 3; v++) a[t][v] = (w[t][v] + r8) & 0x3FFF0u;
}
static int l10900_nat(spu_context* c)
{
    const uint32_t tri = c->gpr[3]._u32[0], r8 = c->gpr[8]._u32[0], ntris = c->gpr[12]._u32[0];
    if (ntris == 0 || ntris > 0x4000u || (tri & 15u) || tri + ((ntris * 8u + 31u) & ~31u) > SPU_LS_SIZE)
        return 0;
    const u128 sign = c->gpr[22], k5 = c->gpr[5], k26 = c->gpr[26], k35 = c->gpr[35];
    const u128 wind = c->gpr[37], sh33 = c->gpr[33], b50 = c->gpr[50], b48 = c->gpr[48];
    const u128 m60 = c->gpr[60], p32 = c->gpr[32], p40 = c->gpr[40], p28 = c->gpr[28], p7 = c->gpr[7];
    const u128 m25 = c->gpr[25];
    uint8_t* ls = c->ls;
    uint32_t kept = 0;
    const uint32_t ngroups = (ntris + 3u) / 4u;
    /* The lifted loop keeps the next groups' records in registers (loaded two
     * iterations ahead), and a group's stores can reach the next group's first
     * slot: read one group ahead. `acc` is the first half of the last stored
     * quadword; after the two warm-up iterations it is triangle 0's record. */
    uint8_t cur[32], nxt[32], acc[8];
    memcpy(cur, ls + tri, 32);
    memcpy(acc, cur, 8);
    for (uint32_t g = 0; g < ngroups; g++) {
        if (g + 1 < ngroups) memcpy(nxt, ls + tri + 32u * (g + 1), 32);
        const uint8_t (*rec)[8] = (const uint8_t (*)[8])cur;
        uint32_t ad[4][3];
        tri_addrs(cur, 1, r8, &ad[0]);        /* tris 0,1: shlhi   */
        tri_addrs(cur + 16, 0, r8, &ad[2]);   /* tris 2,3: shlqbii */
        u128 X[3], Y[3], A[3], B[3];
        for (int t = 0; t < 4; t++)
            for (int v = 0; v < 3; v++) {
                const u128 r = spu_ls_read128(c, ad[t][v]);
                X[v]._u32[t] = r._u32[0]; Y[v]._u32[t] = r._u32[1]; A[v]._u32[t] = r._u32[2]; B[v]._u32[t] = r._u32[3];
            }
        const u128 dx1 = spu_fs(X[1], X[0]), dx2 = spu_fs(X[2], X[0]);
        const u128 dy1 = spu_fs(Y[1], Y[0]), dy2 = spu_fs(Y[2], Y[0]);
        u128 s71 = spu_fa(spu_andc(dy2, sign), spu_andc(dy1, sign));
        s71 = spu_fa(s71, spu_fa(spu_andc(dx2, sign), spu_andc(dx1, sign)));
        const u128 eps = spu_fma(s71, k26, k35);
        const u128 cr = spu_fma(dx2, dy1, spu_fnms(dx1, dy2, eps));
        const u128 bf = spu_shlqby(spu_xor(cr, wind), sh33);
        const u128 deg = spu_ceq(eps, cr);
        const u128 m87 = spu_fcgt(X[0], X[1]);
        const u128 minX01 = spu_selb(X[0], X[1], m87), maxX01 = spu_selb(X[1], X[0], m87);
        const u128 m36 = spu_fcgt(Y[0], Y[1]);
        const u128 minY01 = spu_selb(Y[0], Y[1], m36), maxY01 = spu_selb(Y[1], Y[0], m36);
        const u128 minX = spu_selb(X[2], minX01, spu_fcgt(X[2], minX01));
        const u128 maxX = spu_selb(maxX01, X[2], spu_fcgt(X[2], maxX01));
        const u128 minY = spu_selb(Y[2], minY01, spu_fcgt(Y[2], minY01));
        const u128 maxY = spu_selb(maxY01, Y[2], spu_fcgt(Y[2], maxY01));
        const u128 mxX = spu_fa(maxX, k5), mxY = spu_fa(maxY, k5);
        const u128 g88 = spu_fcgt(minX, b50), g89 = spu_fcgt(minY, b48);
        const u128 pxa = spu_sf(spu_and(spu_cflts(mxX, 172), m60), spu_cflts(minX, 172));
        const u128 pxb = spu_sf(spu_and(spu_cflts(mxY, 172), m60), spu_cflts(minY, 172));
        const u128 o47 = spu_shufb(spu_orc(deg, spu_and(pxa, pxb)), bf, p32);
        const u128 f93 = spu_shufb(spu_shufb(A[0], A[1], p32), A[2], p40);
        const u128 allB = spu_and(spu_and(B[1], B[0]), B[2]);
        u128 c36 = spu_shufb(o47, spu_shufb(spu_ceqi(f93, -1), allB, p28), p7);
        c36 = spu_and(spu_or(spu_clgti(spu_ai(f93, -1), -3), m25), c36);
        const u128 r30 = spu_shufb(spu_shufb(mxX, mxY, p32), spu_shufb(g88, g89, p28), p7);
        const u128 keep = spu_ceqi(spu_andbi(spu_or(c36, r30), 128), 0);
        /* Every lane, kept or not (padding lanes of the last group too), is stored at
         * the next free slot as one merged quadword, as the lifted loop does: the
         * tail's vertex-marking pass reads the quadword holding slot `kept`.
         * Even slot: [T, acc], then acc = T. Odd slot: [acc, T]. */
        for (int t = 0; t < 4; t++) {
            uint8_t* q = ls + tri + 8u * (kept & ~1u);
            if (!(kept & 1u)) { memcpy(q, rec[t], 8); memcpy(q + 8, acc, 8); memcpy(acc, rec[t], 8); }
            else { memcpy(q, acc, 8); memcpy(q + 8, rec[t], 8); }
            if (keep._u32[t] && 4u * g + (uint32_t)t < ntris) kept++;
        }
        memcpy(cur, nxt, 32);
    }
    /* Every lane of r24 accumulates the group's total (the prefix sums add all four
     * increments to each lane) and every lane of r41 steps by 32 per iteration
     * (ngroups + 2 of them: two pipeline stages); the tail reads all lanes. */
    for (int t = 0; t < 4; t++) {
        c->gpr[24]._u32[t] += 8u * kept;
        c->gpr[41]._u32[t] += 32u * (ngroups + 2u);
    }
    return 1;
}

/* ---- A/B for the loop hooks: the rest of the kernel, from the hook to its
 * return, runs on two clones -- the reference with the native loops off, the
 * other with them on -- and the clones are compared (r0/r1/r3/r80+, then a
 * summary of the differing LS ranges; the transform's warm-up garbage past the
 * end of its output is expected there, see above). */
void jobmod_3b6e4ed16a69_e11b00_spu_func_00010660(spu_context* ctx);
void jobmod_3b6e4ed16a69_e11b00_spu_func_00010900(spu_context* ctx);
static void ab_loops(const char* name, spu_context* ctx, void (*fn)(spu_context*), uint32_t ret)
{
    spu_context* ref = ab_clone_full(&t_ref, ctx);
    spu_context* nat = ab_clone_full(&t_nat, ctx);
    t_in_ab = 1;
    t_nohook = 1; ab_run_lifted(ref, fn, ret);
    t_nohook = 0; ab_run_lifted(nat, fn, ret);
    t_in_ab = 0;
    int bad = 0;
    for (int r = 0; r < 128; r++) {
        const int chk = r >= 80 || r == 0 || r == 1 || r == 3;
        if (!chk || !memcmp(&ref->gpr[r], &nat->gpr[r], 16)) continue;
        if (bad++ < 4)
            fprintf(stderr, "[j203-ab] %s: r%d ref %08X %08X %08X %08X nat %08X %08X %08X %08X\n", name, r,
                    ref->gpr[r]._u32[0], ref->gpr[r]._u32[1], ref->gpr[r]._u32[2], ref->gpr[r]._u32[3],
                    nat->gpr[r]._u32[0], nat->gpr[r]._u32[1], nat->gpr[r]._u32[2], nat->gpr[r]._u32[3]);
    }
    /* The two unobservable areas (see the block comment above): the transform's
     * warm-up stores at r8 + 2*N16 (64 B) and the cull loop's candidate store in
     * the quadword holding slot `kept` of the triangle list. Counts from [r4]
     * after the kernel: word 1 = vertices, word 2 = kept triangles. */
    const uint32_t r4 = ctx->gpr[4]._u32[0] & 0x3FFF0u;
    const uint32_t nv = ((uint32_t)ref->ls[r4 + 4] << 24 | ref->ls[r4 + 5] << 16 | ref->ls[r4 + 6] << 8 | ref->ls[r4 + 7]);
    const uint32_t kp = ((uint32_t)ref->ls[r4 + 8] << 24 | ref->ls[r4 + 9] << 16 | ref->ls[r4 + 10] << 8 | ref->ls[r4 + 11]);
    const uint32_t g0 = ctx->gpr[8]._u32[0] + 2u * (((nv + 3u) & ~3u) * 16u);
    const uint32_t c0 = (ctx->gpr[3]._u32[0] + 8u * kp) & ~15u;
    int nr = 0;
    for (uint32_t a = 0; a < SPU_LS_SIZE; ) {
        if (ref->ls[a] == nat->ls[a]) { a++; continue; }
        if ((a >= g0 && a < g0 + 64u) || (s_ab_candx && a >= c0 && a < c0 + 16u)) { a++; continue; }
        uint32_t b = a + 1;
        while (b < SPU_LS_SIZE && !(b >= g0 && b < g0 + 64u) && !(s_ab_candx && b >= c0 && b < c0 + 16u) &&
               (ref->ls[b] != nat->ls[b] || (b + 1 < SPU_LS_SIZE && ref->ls[b + 1] != nat->ls[b + 1]))) b++;
        if (nr++ < 6)
            fprintf(stderr, "[j203-ab] %s: LS [0x%05X,0x%05X) differs (r3=%05X r4=%05X r8=%05X r1=%05X)\n", name, a, b,
                    ctx->gpr[3]._u32[0], ctx->gpr[4]._u32[0], ctx->gpr[8]._u32[0], ctx->gpr[1]._u32[0]);
        a = b;
    }
    if (nr) {
        const uint32_t kn = ((uint32_t)nat->ls[r4 + 8] << 24 | nat->ls[r4 + 9] << 16 | nat->ls[r4 + 10] << 8 | nat->ls[r4 + 11]);
        const uint32_t nt = ((uint32_t)ref->ls[r4] << 24 | ref->ls[r4 + 1] << 16 | ref->ls[r4 + 2] << 8 | ref->ls[r4 + 3]);
        fprintf(stderr, "[j203-ab] %s: ntris %u nverts %u kept ref %u nat %u r9=%05X r58=%05X\n", name, nt, nv, kp, kn,
                ctx->gpr[9]._u32[0], ctx->gpr[58]._u32[0]);
    }
    const long n = InterlockedIncrement(&s_ab_calls);
    if (bad || nr) InterlockedIncrement(&s_ab_bad);
    if (bad || nr || (n & 0xFF) == 0)
        fprintf(stderr, "[j203-ab] %ld checks, %ld differing (last: %s regs %d ls-ranges %d)\n", n, s_ab_bad, name, bad, nr);
}
int j203_l10660(spu_context* ctx)
{
    if (!j203_on() || t_nohook) return 0;
    static volatile long abn;
    if (!t_in_ab && s_ab > 0 && (InterlockedIncrement(&abn) % s_ab) == 0)
        ab_loops("10660", ctx, jobmod_3b6e4ed16a69_e11b00_spu_func_00010660, ctx->gpr[0]._u32[0]);
    return l10660_nat(ctx);
}
int j203_l10900(spu_context* ctx)
{
    if (!j203_on() || t_nohook) return 0;
    static volatile long abn;
    if (!t_in_ab && s_ab > 0 && (InterlockedIncrement(&abn) % s_ab) == 0)   /* return address saved at r1+0x150 */
        ab_loops("10900", ctx, jobmod_3b6e4ed16a69_e11b00_spu_func_00010900,
                 spu_ls_read128(ctx, ctx->gpr[1]._u32[0] + 0x150)._u32[0]);
    return l10900_nat(ctx);
}
