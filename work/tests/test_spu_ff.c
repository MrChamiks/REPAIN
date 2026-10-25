/* SPU_FAST_FLOAT (native ops under RZ/FTZ/DAZ) against the exact path. */
#define SPU_FAST_FLOAT 1
#include <stdio.h>
#include <stdint.h>
#include "spu_helpers.h"
#if !defined(__AVX2__)
#error need AVX2
#endif
static uint64_t rs = 0x1234567887654321ull;
static uint32_t rnd(void) { rs ^= rs << 13; rs ^= rs >> 7; rs ^= rs << 17; return (uint32_t)rs; }
static uint32_t rf(void) {
    static const uint32_t sp[] = {0, 0x80000000u, 0x7F800000u, 0xFF800000u, 0x7FFFFFFFu, 0x00000001u, 0x807FFFFFu,
                                  0x7F7FFFFFu, 0xFF7FFFFFu, 0x00800000u, 0x80800000u, 0x3F800000u, 0xBF800000u, 0x7F000000u};
    uint32_t r = rnd();
    switch (r & 7) {
    case 0: return sp[(r >> 3) % 14];
    case 1: return (rnd() & 0x807FFFFFu) | ((uint32_t)(1 + (rnd() % 30)) << 23);     /* near underflow */
    case 2: return (rnd() & 0x807FFFFFu) | ((uint32_t)(225 + (rnd() % 31)) << 23);   /* near overflow */
    case 3: case 4: return (rnd() & 0x807FFFFFu) | ((uint32_t)(110 + (rnd() % 36)) << 23);
    default: return rnd();
    }
}
static u128 rv(void) { u128 v; for (int i = 0; i < 4; i++) v._u32[i] = rf(); return v; }
static int fails; static long long slow;
static void chk(const char* n, u128 a, u128 b, u128 c, u128 x, u128 y) {
    if (memcmp(&x, &y, 16)) {
        for (int i = 0; i < 4; i++) if (x._u32[i] != y._u32[i] && fails++ < 30)
            printf("FAIL %s lane%d a=%08X b=%08X c=%08X got %08X want %08X\n", n, i, a._u32[i], b._u32[i], c._u32[i], x._u32[i], y._u32[i]);
    }
}
int main(void) {
    const unsigned rn = _mm_getcsr();
    for (long it = 0; it < 5000000; it++) {
        u128 a = rv(), b = rv(), c = rv();
        _mm_setcsr((rn & ~0x6000u) | 0x6000u | 0x8040u);
        u128 f0 = spu_fa(a, b), f1 = spu_fs(a, b), f2 = spu_fm(a, b), f3 = spu_fma(a, b, c), f4 = spu_fms(a, b, c), f5 = spu_fnms(a, b, c);
        _mm_setcsr(rn);
        chk("fa", a, b, b, f0, spu__x8_fa(a, b, 0));
        chk("fs", a, b, b, f1, spu__x8_fa(a, b, 0x80000000u));
        chk("fm", a, b, b, f2, spu__x8_fm(a, b));
        chk("fma", a, b, c, f3, spu__x8_fma(a, b, c, 0, 0));
        chk("fms", a, b, c, f4, spu__x8_fma(a, b, c, 0, 0x80000000u));
        chk("fnms", a, b, c, f5, spu__x8_fma(a, b, c, 0x80000000u, 0));
        { static const int i8s[] = {0, 46, 100, 150, 155, 160, 172, 173, 200, 255};
          const int i8 = i8s[it % 10];
          _mm_setcsr((rn & ~0x6000u) | 0x6000u | 0x8040u);
          u128 g = spu_cflts(a, i8);
          _mm_setcsr(rn);
          chk("cflts", a, b, b, g, spu_cflts_ref(a, i8)); }
    }
    printf("%s (%d failures)\n", fails ? "FAILED" : "all ok", fails);
    return fails != 0;
}
