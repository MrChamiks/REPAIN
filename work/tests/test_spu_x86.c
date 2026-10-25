/* Compares the x86 SSE/AVX2 SPU helpers against their scalar _ref forms. */
#include <stdio.h>
#include <stdint.h>
#include "spu_helpers.h"
#if !defined(SPU_X86_PERM) || !defined(__AVX2__)
#error x86 paths not active
#endif

static uint64_t rs = 0x9E3779B97F4A7C15ull;
static uint32_t rnd(void) { rs ^= rs << 13; rs ^= rs >> 7; rs ^= rs << 17; return (uint32_t)rs; }
static uint32_t rf(void) {           /* biased toward interesting floats */
    static const uint32_t sp[] = {0, 0x80000000u, 0x7F800000u, 0xFF800000u, 0x7FFFFFFFu, 0x00000001u, 0x807FFFFFu,
                                  0x4F000000u, 0xCF000000u, 0x4F7FFFFFu, 0x3F000000u, 0xBF800000u, 0x7F000000u};
    uint32_t r = rnd();
    switch (r & 7) {
    case 0: return sp[(r >> 3) % 13];
    case 1: return (rnd() & 0x807FFFFFu) | ((uint32_t)(120 + (rnd() % 40)) << 23);
    default: return rnd();
    }
}
static u128 rv(int f) { u128 v; for (int i = 0; i < 4; i++) v._u32[i] = f ? rf() : rnd(); return v; }
static int fails;
static void chk(const char* n, u128 a, u128 x, u128 y, int extra) {
    if (memcmp(&x, &y, 16)) {
        if (fails++ < 20)
            printf("FAIL %s(%d) a=%08X %08X %08X %08X got %08X %08X %08X %08X want %08X %08X %08X %08X\n", n, extra,
                   a._u32[0], a._u32[1], a._u32[2], a._u32[3], x._u32[0], x._u32[1], x._u32[2], x._u32[3],
                   y._u32[0], y._u32[1], y._u32[2], y._u32[3]);
    }
}
int main(void) {
    for (int it = 0; it < 2000000; it++) {
        u128 a = rv(0), b = rv(0); int k = (int)(rnd() & 0x7F) - 64;
        if (it & 1) b._u32[0] = rnd() & 0xFF;
        { u128 c = rv(0); chk("shufb", c, spu_shufb(a, b, c), spu_shufb_ref(a, b, c), 0); }
        chk("shlqbyi", a, spu_shlqbyi(a, k), spu_shlqbyi_ref(a, k), k);
        chk("rotqbyi", a, spu_rotqbyi(a, k), spu_rotqbyi_ref(a, k), k);
        chk("rotqmbyi", a, spu_rotqmbyi(a, k), spu_rotqmbyi_ref(a, k), k);
        chk("shlqby", a, spu_shlqby(a, b), spu_shlqby_ref(a, b), b._u32[0]);
        chk("rotqby", a, spu_rotqby(a, b), spu_rotqby_ref(a, b), b._u32[0]);
        chk("shlqbybi", a, spu_shlqbybi(a, b), spu_shlqbybi_ref(a, b), b._u32[0]);
        chk("rotqbybi", a, spu_rotqbybi(a, b), spu_rotqbybi_ref(a, b), b._u32[0]);
        chk("rotqmby", a, spu_rotqmby(a, b), spu_rotqmby_ref(a, b), b._u32[0]);
        chk("rotqmbybi", a, spu_rotqmbybi(a, b), spu_rotqmbybi_ref(a, b), b._u32[0]);
        u128 f = rv(1); int i8 = (int)(rnd() & 0xFF);
        if (it & 2) i8 = 155 + (int)(rnd() % 19);
        { u128 g = rv(1); chk("fi", g, spu_fi(f, g), spu_fi_ref(f, g), 0); }
        chk("frest", f, spu_frest(f), spu_frest_ref(f), 0);
        chk("frsqest", f, spu_frsqest(f), spu_frsqest_ref(f), 0);
        chk("andbi", a, spu_andbi(a, k), spu_andbi_ref(a, k), k);
        chk("xorhi", a, spu_xorhi(a, k * 977), spu_xorhi_ref(a, k * 977), k);
        { int pos = (int)rnd();
          chk("cbd", a, spu_cbd_v(pos), spu_cbd_pos(pos), pos & 15);
          chk("chd", a, spu_chd_v(pos), spu_chd_pos(pos), pos & 15);
          chk("cwd", a, spu_cwd_v(pos), spu_cwd_pos(pos), pos & 15);
          chk("cdd", a, spu_cdd_v(pos), spu_cdd_pos(pos), pos & 15); }
        chk("cflts", f, spu_cflts(f, i8), spu_cflts_ref(f, i8), i8);
        chk("cfltu", f, spu_cfltu(f, i8), spu_cfltu_ref(f, i8), i8);
        chk("csflt", a, spu_csflt(a, i8), spu_csflt_ref(a, i8), i8);
        chk("cuflt", a, spu_cuflt(a, i8), spu_cuflt_ref(a, i8), i8);
    }
    printf("%s (%d failures)\n", fails ? "FAILED" : "all ok", fails);
    return fails != 0;
}

