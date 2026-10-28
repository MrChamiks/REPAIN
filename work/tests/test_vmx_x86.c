/* x86 VMX float and integer ops against their scalar _ref forms. */
#include <stdio.h>
#include <stdint.h>
#include "ppu_vmx.h"
#if !defined(VMX_X86_FP)
#error x86 path not active
#endif
static uint64_t rs = 0xABCDEF0123456789ull;
static uint32_t rnd(void) { rs ^= rs << 13; rs ^= rs >> 7; rs ^= rs << 17; return (uint32_t)rs; }
static uint32_t rf(void) {
    static const uint32_t sp[] = {0, 0x80000000u, 0x7F800000u, 0xFF800000u, 0x7FC00000u, 0xFFC00001u, 0x7F800001u,
                                  0x00000001u, 0x807FFFFFu, 0x7F7FFFFFu, 0x00800000u, 0x3F800000u, 0xBF800000u};
    uint32_t r = rnd();
    switch (r & 7) {
    case 0: return sp[(r >> 3) % 13];
    case 1: return (rnd() & 0x807FFFFFu) | ((uint32_t)(rnd() % 4) << 23);
    case 2: case 3: return (rnd() & 0x807FFFFFu) | ((uint32_t)(110 + (rnd() % 36)) << 23);
    default: return rnd();
    }
}
static void rv(uint8_t* v) { for (int i = 0; i < 4; i++) { uint32_t w = rf(); v[4*i] = w >> 24; v[4*i+1] = w >> 16; v[4*i+2] = w >> 8; v[4*i+3] = w; } }
static int fails;
static void chk(const char* n, const uint8_t* x, const uint8_t* y, uint32_t vscr) {
    if (memcmp(x, y, 16) && fails++ < 20) {
        printf("FAIL %s vscr=%X got", n, vscr); for (int i = 0; i < 16; i++) printf("%02X", x[i]);
        printf(" want"); for (int i = 0; i < 16; i++) printf("%02X", y[i]); printf("\n");
    }
}
int main(void) {
    for (long it = 0; it < 3000000; it++) {
        uint8_t a[16], b[16], c[16], r1[16], r2[16];
        rv(a); rv(b); rv(c);
        const uint32_t vscr = (it & 1) ? VMX_NJ : 0;
        vmx_vaddfp(r1, a, b, vscr);  vmx_vaddfp_ref(r2, a, b, vscr);  chk("vaddfp", r1, r2, vscr);
        vmx_vsubfp(r1, a, b, vscr);  vmx_vsubfp_ref(r2, a, b, vscr);  chk("vsubfp", r1, r2, vscr);
        vmx_vmaddfp(r1, a, b, c, vscr);  vmx_vmaddfp_ref(r2, a, b, c, vscr);  chk("vmaddfp", r1, r2, vscr);
        vmx_vnmsubfp(r1, a, b, c, vscr); vmx_vnmsubfp_ref(r2, a, b, c, vscr); chk("vnmsubfp", r1, r2, vscr);
        /* integer: raw random bytes, with some lanes made equal so the == / > edges are hit */
        for (int i = 0; i < 16; i++) { a[i] = (uint8_t)rnd(); b[i] = (rnd() & 3) ? (uint8_t)rnd() : a[i]; }
        #define ICMP(op) { uint32_t c1 = vmx_##op(r1, a, b), c2 = vmx_##op##_ref(r2, a, b); chk(#op, r1, r2, 0); \
            if (c1 != c2 && fails++ < 20) printf("FAIL %s cr6 %X want %X\n", #op, c1, c2); }
        ICMP(vcmpequb) ICMP(vcmpequh) ICMP(vcmpequw) ICMP(vcmpgtub) ICMP(vcmpgtuh) ICMP(vcmpgtuw)
        ICMP(vcmpgtsb) ICMP(vcmpgtsh) ICMP(vcmpgtsw)
        #define IBIN(op) { vmx_##op(r1, a, b); vmx_##op##_ref(r2, a, b); chk(#op, r1, r2, 0); }
        IBIN(vaddubm) IBIN(vsububm) IBIN(vadduhm) IBIN(vsubuhm) IBIN(vadduwm) IBIN(vsubuwm)
        if (!(it & 63)) { uint8_t z[16] = {0}; uint32_t c1 = vmx_vcmpequb(r1, a, a), c2 = vmx_vcmpequb_ref(r2, a, a);
                          if (c1 != c2) fails++; c1 = vmx_vcmpgtub(r1, z, a); c2 = vmx_vcmpgtub_ref(r2, z, a); if (c1 != c2) fails++; }
    }
    printf("%s (%d failures)\n", fails ? "FAILED" : "all ok", fails);
    return fails != 0;
}
