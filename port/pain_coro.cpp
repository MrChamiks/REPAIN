/*
 * pain_coro.cpp -- native replacement for PAIN's coroutine stack swap (func_00011810).
 *
 * The game runs its level scripts as coroutines. func_00011810(r3 = slot) saves the
 * full register set in a 0x240-byte frame on the current stack, exchanges r1 with
 * *slot, reloads the registers from the other stack's frame and "returns" into that
 * coroutine through bctr. A static recompile cannot do that: the resume point is a
 * return address in the middle of a lifted C function, and every coroutine also has
 * live HOST frames. So each guest coroutine gets its own Windows fiber:
 *
 *   - the caller's fiber is parked under the frame address it writes into *slot,
 *   - the target is either a parked fiber (resume it: it returns from this call), or
 *     a frame the game built by hand for a new coroutine (start a fiber that loads
 *     that frame exactly like the original restore path and enters it).
 *
 * The coroutines COPY their stacks: the scheduler (func_0023337C) copies a coroutine's
 * saved stack into one shared region before swapping to it, so every coroutine's
 * frame sits at the same guest address. A frame address alone therefore does not name
 * a coroutine; the scheduler's "current coroutine" word (*(TOC+0x2578)), which it sets
 * before every resume and which stays put across the yield back, does. Fibers are
 * parked under (current coroutine, frame).
 *
 * Frame layout (offsets from the frame base = r1 - 0x240):
 *   0x000 r14..r31   0x090 f14..f31   0x120 v20..v31   0x1E0 VSCR   0x1F0 FPSCR
 *   0x200 CR   0x210 r2   0x220 LR (resume target)   0x228 r3   0x230 CTR (-> LR)
 * work/postlift.py renames the lifted body to func_00011810_lifted.
 */
#include "ppu_recomp.h"

#include <windows.h>
#include <stdio.h>
#include <string.h>
#include <mutex>
#include <unordered_map>

extern "C" void ps3_indirect_call(ppu_context* ctx);
/* Per-host-thread dispatch state the runtime asks a coroutine layer to keep per
 * coroutine (runtime/ppu/ppu_loader.cpp): a coroutine that switches away from inside
 * an indirect call never unwinds, so a shared count only grows until the recursion
 * guard starts skipping every indirect call on the thread. */
extern "C" int* ps3_ppu_dispatch_depth_slot(void);
extern "C" int* ps3_ppu_vcall_sp_slot(void);
extern "C" PPU_THREAD_LOCAL ppu_context* g_active_ctx;

#define CORO_FRAME     0x240u
#define CORO_HOST_STACK (32u * 1024u * 1024u)

namespace {

struct Parked { void* fiber; uint64_t resume_lr; };
std::mutex                            g_lock;
std::unordered_map<uint64_t, Parked>  g_parked;   /* (coroutine, frame) -> suspended fiber */

/* PAIN_0760: the 07.60 title update's EBOOT (port/CMakeLists.txt PAIN_GAME_VERSION). Same swap, moved
 * (identical body at 0x11A50); its scheduler (func_00185340) keeps the current coroutine in field 0 of a
 * globals block whose TOC entry is 0x39C -- the same double load as 03.43's *(TOC+0x2578). */
#ifdef PAIN_0760
#define CORO_SWAP            func_00011A50
#define CORO_CURRENT_TOC_OFF 0x39C
#else
#define CORO_SWAP            func_00011810
#define CORO_CURRENT_TOC_OFF 0x2578   /* r2-relative pointer to the current-coroutine word */
#endif

uint64_t park_key(ppu_context* ctx, uint32_t frame)
{
    uint32_t cur = vm_read32(vm_read32(ctx->gpr[2] + CORO_CURRENT_TOC_OFF));
    return ((uint64_t)cur << 32) | frame;
}

struct StartArgs { uint32_t frame; ppu_context tmpl; };

void* current_fiber()
{
    if (!IsThreadAFiber()) return ConvertThreadToFiberEx(nullptr, FIBER_FLAG_FLOAT_SWITCH);
    return GetCurrentFiber();
}

void save_frame(ppu_context* ctx, uint32_t f)
{
    for (int r = 14; r < 32; r++) vm_write64(f + (r - 14) * 8u, ctx->gpr[r]);
    for (int r = 14; r < 32; r++) {
        uint64_t v; memcpy(&v, &ctx->fpr[r], 8); vm_write64(f + 0x90u + (r - 14) * 8u, v);
    }
    for (int r = 20; r < 32; r++) vm_raw_st16(f + 0x120u + (r - 20) * 16u, &ctx->vr[r]);
    vm_write64(f + 0x1E0u, ctx->vscr);
    vm_write64(f + 0x1F0u, ctx->fpscr);
    vm_write64(f + 0x200u, ctx->cr);
    vm_write64(f + 0x210u, ctx->gpr[2]);
    vm_write64(f + 0x220u, ctx->lr);
    vm_write64(f + 0x230u, ctx->ctr);
}

/* The original restore path, for a frame no fiber is parked on. */
void load_frame(ppu_context* ctx, uint32_t f)
{
    for (int r = 14; r < 32; r++) ctx->gpr[r] = vm_read64(f + (r - 14) * 8u);
    for (int r = 14; r < 32; r++) {
        uint64_t v = vm_read64(f + 0x90u + (r - 14) * 8u); memcpy(&ctx->fpr[r], &v, 8);
    }
    for (int r = 20; r < 32; r++) vm_raw_ld16(&ctx->vr[r], f + 0x120u + (r - 20) * 16u);
    ctx->vscr  = (uint32_t)vm_read64(f + 0x1E0u) & 0x00010001u;
    ctx->fpscr = (uint32_t)vm_read64(f + 0x1F0u);   /* mtfsf 0xFF: every field */
    ctx->cr    = (uint32_t)vm_read64(f + 0x200u);
    ctx->gpr[2] = vm_read64(f + 0x210u);
    ctx->ctr   = vm_read64(f + 0x220u);
    ctx->lr    = vm_read64(f + 0x230u);
    ctx->gpr[3] = vm_read64(f + 0x228u);
    ctx->gpr[1] = f + CORO_FRAME;
}

void WINAPI coroutine_main(void* p)
{
    StartArgs* a = (StartArgs*)p;
    ppu_context* ctx = new ppu_context(a->tmpl);   /* same thread id / r13 as its creator */
    uint32_t frame = a->frame;
    delete a;
    *ps3_ppu_dispatch_depth_slot() = 0;   /* a fresh coroutine starts unnested */
    *ps3_ppu_vcall_sp_slot() = 0;
    g_active_ctx = ctx;
    load_frame(ctx, frame);
    static int logged = 0;
    if (logged++ < 16)
        fprintf(stderr, "[coro] start frame 0x%08X entry 0x%08X r3=0x%08X\n",
                frame, (uint32_t)ctx->ctr, (uint32_t)ctx->gpr[3]);
    ps3_indirect_call(ctx);
    /* The entry returned: on hardware it would blr to the LR the frame supplied. */
    ctx->ctr = ctx->lr;
    ps3_indirect_call(ctx);
    fprintf(stderr, "[coro] coroutine from frame 0x%08X ran off its end -- parking forever\n", frame);
    for (;;) Sleep(INFINITE);
}

} // namespace

void CORO_SWAP(ppu_context* ctx)
{
    uint32_t slot  = (uint32_t)ctx->gpr[3];
    uint32_t frame = (uint32_t)ctx->gpr[1] - CORO_FRAME;
    save_frame(ctx, frame);

    uint32_t target = vm_read32(slot);
    vm_write32(slot, frame);

    void* me = current_fiber();
    void* next = nullptr;
    const uint64_t my_key = park_key(ctx, frame), target_key = park_key(ctx, target);
    {
        std::lock_guard<std::mutex> g(g_lock);
        g_parked[my_key] = Parked{ me, ctx->lr };
        auto it = g_parked.find(target_key);
        if (it != g_parked.end()) {
            /* The scheduler restores a coroutine's stack bytes before resuming it, so
             * a parked coroutine's frame still holds the LR it parked with. A
             * different value means the game built a fresh frame for a new coroutine
             * in a reused object: start that one, abandon the stale fiber. */
            if (vm_read64(target + 0x220u) == it->second.resume_lr) next = it->second.fiber;
            else fprintf(stderr, "[coro] cur=0x%08X frame 0x%08X rebuilt (lr 0x%08X, parked 0x%08X)"
                         " -- starting fresh\n", (uint32_t)(target_key >> 32), target,
                         (uint32_t)vm_read64(target + 0x220u), (uint32_t)it->second.resume_lr);
            g_parked.erase(it);
        }
    }
    { static int verbose = -1, n = 0;
      if (verbose < 0) verbose = getenv("PAIN_CORO_LOG") ? 1 : 0;
      if (verbose && n++ < 400)
          fprintf(stderr, "[coro] swap tid=%llu cur=0x%08X frame=0x%08X -> target=0x%08X %s\n",
                  (unsigned long long)ctx->thread_id, (uint32_t)(my_key >> 32), frame, target,
                  next ? "resume" : "NEW"); }
    if (!next) {
        StartArgs* a = new StartArgs{ target, *ctx };
        next = CreateFiberEx(64u * 1024u, CORO_HOST_STACK, FIBER_FLAG_FLOAT_SWITCH,
                             coroutine_main, a);
        if (!next) {
            fprintf(stderr, "[coro] CreateFiberEx failed (%lu)\n", GetLastError());
            std::lock_guard<std::mutex> g(g_lock);
            g_parked.erase(my_key);
            return;
        }
    }
    const int depth = *ps3_ppu_dispatch_depth_slot(), vcall_sp = *ps3_ppu_vcall_sp_slot();
    SwitchToFiber(next);
    *ps3_ppu_dispatch_depth_slot() = depth;
    *ps3_ppu_vcall_sp_slot() = vcall_sp;
    g_active_ctx = ctx;

    /* Resumed by another coroutine's swap: reload what the original epilogue reloads
     * that this context may not still hold (r3 comes from the frame). */
    ctx->gpr[3] = vm_read64(frame + 0x228u);
    ctx->lr     = vm_read64(frame + 0x230u);
}
