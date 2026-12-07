# PAIN (BCES00548) static recompilation — working notes

Everything lives in `D:\PainRecomp` (portable toolchain, nothing installed system-wide).

## Layout
| Path | What |
|---|---|
| `tools\` | Python 3.13, CMake, Ninja, LLVM/clang-cl, xwin MSVC SDK (`msvc-sdk`), RPCS3 (firmware 2.60 installed), ps3recomp SDK zip |
| `ps3recomp\` | toolkit clone; local fixes saved in `patches\ps3recomp-pain.patch` |
| `game\disc\` | disc contents; `game\EBOOT.ELF`, `game\prx\*.prx` decrypted (RPCS3 "Decrypt PS3 Binaries") |
| `game\prx_lifted\` | relocated level-script images loaded at run time |
| `work\loader\` | ppu_loader output (`EBOOT.functions.json` is patched by `split_functions.py`) |
| `work\recompiled\` | lifted EBOOT (re-run `postlift.py func_00011810` after every re-lift) |
| `port\` | the game project: `main.cpp`, `pain_prx.cpp`, `pain_coro.cpp`, `spu_pm\`, `prx\` |
| `PlayPain.cmd` | launches the port; log goes to `work\last_run.log` |

## Rebuild pipeline
1. `python tools/ppu_loader.py game/EBOOT.ELF -o work/loader`
2. `python work/split_functions.py work/loader/EBOOT.functions.json $(cat work/jt_split.txt)` (inline jump-table targets)
3. `python tools/ppu_lifter.py game/EBOOT.ELF --functions work/loader/EBOOT.functions.json --hle-stubs work/loader/EBOOT.imports.json --code-end 0x964a64 --chunks 32 -o work/recompiled`
4. `python work/postlift.py work/recompiled func_00011810`
5. Level scripts: `python work/build_level_prx.py ps3recomp game/prx port game/prx_lifted <key|all>`
6. `cmake --build port/build -j 8` (configured with `port/toolchain-portable.cmake`, `-DPORT_SPU_INPUTS=game/EBOOT.ELF`)

## Fixed so far
- SPURS job-manager policy module captured (`SPU_DUMP_MISS`), lifted at LS 0xA00 (`work/lift_pm.py`), registered (`port/spu_pm`).
- `cellSpursRemoveWorkload` returned CORE_ERROR_BUSY (0x8041070A); the game retries only on POLICY_MODULE_ERROR_BUSY (0x8041080A).
- D3D12 backend forced depth test on for guest-FP draws; now honours the guest depth state (black screen fix).
- `sys_prx_load_module` / `start_module` for LevelScript.sprx (`port/pain_prx.cpp`), incl. sys_libc/libstdcxx import aliases.
- Coroutines: `func_00011810` is a stack-copying context swap; replaced by Windows fibers keyed by (current coroutine, frame) (`port/pain_coro.cpp`).
- Inline relative jump table in `func_0091F78C` (+1 in `func_00056F18`) the lifter missed → targets split into entries.

## Current blocker (tutorial)
After "X Continue" the main thread loops in the Havok job system (`func_0089AA7C`, PPU getNextJob/processJobs)
and never returns to the frame loop. Facts:
- Havok job queue header at 0x60BE1CE0: 4 sub-queues {buf, cap 0x80, head, tail, count}. Queue 0 drained by SPU ELF 0xC57B00
  (image 395604585), queue 3 by ELF 0xC34400 (image 269686199, loads a 0x1D20-byte overlay from 0x60BEA800).
- Shared lock line 0x60BE3900 (SPU GETLLAR/PUTLLC) + PPU recursive cellSyncMutex at 0x60BE3940: coherent, not stuck.
- hkSpuUtil Helper (tid 18) receives SPU events on queue 3 (ports 10..15) fine. Main also polls queue 4 (normal: RPCS3 does too).
- Havok SPU tasks start with correct args and finish (none blocked).
- RPCS3 reference: reaches the same "Continue" screen; keyboard input there did not get through, so no comparison past it yet.
- The 0x1D20-byte block ELF 0xC34400 GETs from 0x60BEA800 into LS 0x2A280 (.bss) is job DATA (pointer tables),
  not an overlay (dumped with `PAIN_DUMP` to `work\havok_ovl_60BEA800.bin`).
- Main thread stack while stuck: `func_0089AA7C+0xD4` <- `func_00796B38+0x2D8` <- `func_0078BAF8` <- ... <- `func_00221CEC` (frame update).
Next: read `func_0089AA7C` exit condition / which job the PPU waits for; check queue 2 (PPU-side jobs, count 1 seen).

## Other findings (night of 22→23 Oct)
- Havok SPU tasks end with taskset syscall 0 (EXIT) at LS 0xA70 from lr 0x0CEF0 (`SPU_HALT_IMG=269686199`): normal exit, not a crash.
  All SPU task dispatches hit a lifted image (2 Havok ELFs: 0xC57B00 and 0xC34400).
- Title/menu background: the 2560x720 surface at 0x790000 is sampled but never rendered by any PPU-visible draw
  (no offscreen RT from boot to menu, `work\rsxcap_boot`). With Ice, scene command buffers come from SPU (WWS) jobs.
- 11 WWS job modules are embedded in the EBOOT (magic 0xC0DEC0DE at file 0xB49520, 0xB5C220, 0xC640E0, 0xC757E0, 0xC85A20, ...).
  PAIN's header: `3x ila | entry | size | 0 | x | C0DEC0DE` (magic at +0x1C), unlike the toolkit's 4x ila / +0x20.
  They are not lifted yet (job code runs via the SPU interpreter or not at all) -> lead for both missing 3D and level rendering.
  `work\find_jobmods.py` needs its header parse adjusted; `tools\lift_jobmods.py` assumes base 0x4000 and entry at +0x10.
- RPCS3 (portable, fw 2.60) runs PAIN to the tutorial's "Continue" screen; keyboard: X = Cross, Return = Start, arrows.
  Keys go through `work\rpcs3_key.ps1` (no Alt focus trick before a real key) and screenshots through `work\rpcs3_shot.ps1`.

## WWS job modules lifted (later the same night) -> tutorial no longer freezes
- 11 job modules embedded in the EBOOT use the toolkit format (4x ila, magic at +0x20). Extract with
  `python work/find_jobmods.py game/EBOOT.ELF work/jobmods3`, lift with the stock
  `python ps3recomp/tools/lift_jobmods.py --jobmods work/jobmods3 --out port/spu_jobs2 --register port/spu_jobs2/jobmods_register.c --symbol-prefix pain`,
  then `sed -i 's#"../../runtime/spu/#"#g' port/spu_jobs2/*/spu_recomp.[ch]`.
- The job manager is now registered as image id 2 (`port/spu_pm/pain_pm_register.c`), which the runtime's WWS paths key on;
  runtime patch: also match the module signature at LS 0x4000 (PAIN keeps a descriptor at LS[0x1320]).
- Result: modules 204/207/209 resident and lifted; after "X Continue" the tutorial level RUNS (~0.7 FPS, ~498 draws/frame)
  instead of freezing. Image is still black: `work\rsxcap_level` (RSX_CAP=100:3:1 + new RSX_CAP_MINDRAWS=300) shows
  offscreen RTs 0x790000 (flat clear colour, no geometry), 0xF10000 (white), 0x1E10000 2048x2048 shadow map (garbage).
  The final blit samples 0x790000 as a 2560x720 texture while the RT is 1280x720.
- Level frames (`work\rsxcap_level2`): ~494 draws into 0x1E10000 (2048x2048), 1 into 0xF10000, 1 into 0x790000,
  none into the display buffer -> the final image reaches the display some other way (RSX transfer/blit?) that the
  backend does not reproduce, or the main pass is missing.
- Speed: `PS3_HLE_TOP` in the level -> main thread = Havok step: ~9 SPU tasks created/s, 340k cellSyncMutexTryLock vs
  9k unlocks per 15 s. Each physics step takes >1 s -> look at per-task cost (one host thread spawned per SPU task,
  DMA repeat back-off Sleep(1) in spu_dma.h, lock-line polling).
- Next: (1) Havok task speed, (2) how the level image reaches the display buffer, (3) the 2048x2048 pass content.
- Havok task speed (`SPU_TASK_TIMING=1`, new in spu_workload.c): ~150 ms per SPU task (max ~400 ms), ~13 tasks/frame.
  Not the DMA repeat back-off (`SPU_DMA_REPEAT_LIMIT=1e8` no change), not PPU lock contention (yield on empty
  `sys_event_queue_tryreceive` added in sys_event.c, no change). PC samples: image 395604585 sits at LS 0xB360
  = SPU-side cellSync lock acquire (GETLLAR line, wait LR-lost event via RdEventStat mask 0x400, retry).
  Next idea: count GETLLAR retries / measure time in that loop; check who holds the lock word at 0x60BE3940.

## Level image: inline vertex arrays (current work)
- No NV3089 blits in the level (`NV3089_GATE` log empty) and display buffers never change (0x10000 / 0x3D0000).
- The level's full-screen passes (op495 -> RT 0xF10000, op497 -> RT 0x790000, sampling 0xF10000 as 2560x720) are
  recorded with n=1: they send their quad through NV4097_INLINE_ARRAY (0x1818). `libs/video/rsx_dispatch.c`
  collects inline data (M_INLINE_ARRAY, delivered at END) but the D3D12 path (`rsx_commands.c` ->
  `rsx_d3d12_backend.c`) never draws it -> post-processing / final composite missing -> black screen.
- Plan: in `rsx_commands.c`, accumulate 0x1818 words; at SET_BEGIN_END(0) with inline data, copy it to a scratch
  guest area, point each enabled vertex attribute at its interleaved offset (stride from
  SET_VERTEX_DATA_ARRAY_FORMAT, attributes packed in index order), issue the normal draw-arrays path with
  count = bytes / stride, then restore the attribute offsets.
- Also still open: why nothing is drawn into the display buffer itself (maybe also inline), Havok task speed.
- Result: INLINE_ARRAY support added in rsx_commands.c (correct, but PAIN's level does not use it). The n=1 passes are
  plain QUADS (4 verts, float4 a0 stride 16, 976-byte VP) -- they do draw.
- Nothing is ever drawn into the display buffers; added `PAIN_PRESENT_RT=790000` (backend: composite that RT onto
  the backbuffer each frame). With it the level shows a flat mauve frame (fog/sky colour) instead of black.
- RT 0x1E10000 (2048x2048) = shadow map with depth packed into RGBA (looks like noise) -> correct-ish.
- So the MAIN geometry pass never reaches the backend as recorded draws (only 1 quad each into 0x790000/0xF10000).
  Next: log draws that fail to record (draw_indexed / draw_arrays returning emitted=0) for non-shadow surfaces --
  e.g. index buffers in main memory/IO space, unsupported index/vertex formats.
- Debug switches added: `SMALLDRAW_DBG=1`, `RSX_BE_TRACE=<n>`, `PAIN_PRESENT_RT=<hex>`, `SPU_TASK_TIMING=1`.

## Main pass found (03:45, 23 Oct)
- `DROPDRAW_DBG=1` + `VBFULL=1`: main-pass indexed triangles into RT 0xF10000 (16-bit indices in main memory,
  idxdma=0x11) were truncated to 0 vertices because the per-frame VP vertex buffer (MAX_VERTICES 393216 x 256 B)
  was already full after the shadow pass. Raised MAX_VERTICES to 1572864 and MAX_DRAWS to 8192
  (rsx_d3d12_backend.c). A level frame is now ~2290 draws: 788 shadow (0x1E10000) + 1496 main (0xF10000).
- RT 0xF10000 now shows the tutorial city geometry (`work\rsxcap_level3\sheet.png`), but black/white only.
  0x790000 (post/composite) still flat; try `PAIN_PRESENT_RT=F10000` to look at the scene.
- Next: main-pass fragment shading (black/white), composite into 0x790000, then FPS (~0.7, Havok ~150 ms/task).
- MAX_VERTICES raised again to 3145728 (VBFULL now 0). Full level frame (`work\rsxcap_level4`, RSX_CAP_MINDRAWS=1500):
  788 draws 0x1E10000 (shadow) + 1921 draws 0xF10000 + 1613 draws 0x790000 + 4 draws to the display buffer.
  The backbuffer shows the HUD (score counters "0 0 0") -> the frame runs to its end. 0xF10000 and 0x790000 are
  black in that frame -> next: why the main/colour passes shade to black (FP decompile, textures, blend, depth),
  using PAIN_FP_WHITE / PAIN_FP_EXPR / FP_TEX_FP on the 0x790000 draws' fp addresses from the manifest.
- Memory note: VP vertex buffer is now 3145728 x 256 B x 2 = 1.5 GB upload heap; shrink the VPSlot format later.
- Tests on the colour pass into 0x790000 (1613 draws, fps 0x0D81C001 etc., blend=1, cmask=F):
  * `PAIN_FP_WHITE=1` -> 0xF10000 and backbuffer white, 0x790000 STILL black (`work\rsxcap_white2`).
  * `DEPTH_OFF=1` -> 0x790000 still black (`work\rsxcap_nodepth2`).
  => those draws rasterise nothing at all: not depth, not FP. Check next: VP output positions for those draws
     (RSX_DBG_CB / vp constants dump in the manifest), scissor, `CULL_OFF=1`, viewport, and whether the RTV bound
     for "rt=0x790000" is really that surface (MRT / color_target selection, current_rt_off()).
  * `CULL_OFF=1 DEPTH_OFF=1 PAIN_FP_WHITE=1` -> 0x790000 77% lit (geometry rasterises once culling+depth are off).
  * `CULL_FLIP=1` alone -> still black. `CULL_OFF=1 DEPTH_OFF=1` with real shaders -> black again.
  => two problems in the colour pass: (a) triangles rejected by cull (+ depth) state, (b) real FPs output
     black/transparent (blend=1) -> probe with `PAIN_FP_EXPR` on the colour-pass fps (tex sample, tc0, col0)
     plus CULL_OFF/DEPTH_OFF to see which input is empty (textures in main memory? vertex outputs?).
  * `CULL_OFF=1 DEPTH_OFF=1 PAIN_FP_EXPR="float3(frac(input.tc0.xy),0.5)"` -> the whole tutorial city with valid
    UVs (`work\rsxcap_tc0\rt790.png`). Geometry + UVs correct. Next probe: texture samples
    (`rsx_tex[0].Sample(rsx_samp[0], input.tc0.xy)`), then fix cull/depth state for this pass.
  * tex0 probe -> all black. ROOT CAUSE: in the colour pass, t0 is ALWAYS 0xC0F10000 = the previous pass's RT
    0xF10000 (light/prepass buffer), declared as a 2560x720 LN A8R8G8B8 texture (2x horizontal MSAA storage,
    pitch 10240) while the backend made that RT 1280x720. Guest memory there is empty (nz=0), so the RT->texture
    substitution must be failing on the size mismatch. Fix: in the D3D12 texture bind path, map a texture whose
    offset equals an offscreen RT to that RT even when width == 2*RT width (normalized UVs make it transparent);
    look for off_rt_find / SCREENTEX in rsx_d3d12_backend.c.
  * CORRECTION: that root cause was wrong (tex raw is 0x00F10000 and matched the RT already). Real causes, all fixed
    in rsx_d3d12_backend.c / rsx_commands.c:

## LEVEL IMAGE ON SCREEN (05:50, 23 Oct) -- `work\rsxcap_slots\frame_00\rt_00790000.png`
Frame structure: 0x1E10000 depth-only shadow map (cmask=0, zeta=0x1E10000) -> 0xF10000 Z-prepass that writes a
shadow/light MASK (zeta 0x1690000), then z-fail stencil shadow volumes (99 draws cmask=0, two-sided stencil
INCR/DECR_WRAP) + 1 fullscreen black quad stencil-tested -> 0x790000 colour pass (LEQUAL, no Z write, same zeta,
samples 0xF10000 at screen pos + albedo + env cube on unit 14) -> 4 draws to the display buffer.
Fixes:
1. Depth kept across a colour-target switch when the zeta offset is unchanged (`DEPTH_KEEP=0` reverts). Draws now
   record `zeta`; manifest prints zeta/dk/cull and clear masks.
2. Stencil: rsx_commands tracks STENCIL_MASK(0x32C), two-sided + back stencil (0x348-0x364); depth key is now u64
   with full stencil state, PSO builds DepthStencilState, OMSetStencilRef per draw (`STENCIL_OFF=1` disables).
3. RT feedback: a draw sampling its own target reads a CopyResource snapshot (OffRT.fb), refreshed only when dirty
   (`RT_FEEDBACK=0` disables).
4. 16 texture units (RSX_TEX_UNITS): root table t0-t15, 16 static samplers, per-draw SRV window of 16. PAIN binds
   its ambient cube at unit 14 and textures up to unit 8.
5. Texture cache VP_TEX_SLOTS 96 -> 2048: the level binds hundreds of textures; beyond 96 every bind got a null SRV
   (albedo = 0 -> black, alpha 0 -> blended away). THIS was the "black colour pass".
6. off_rt_find also matches offsets with the 0xC0000000 local-EA bits set.
Result: sky, city, reticle, Jarvis on the catapult are visible, but the scene is far too dark: the 0xF10000 shadow
mask is mostly black because the shadow map (depth in zeta 0x1E10000) is never available as a texture (depth-only
pass writes the shared D3D depth buffer only). Next: depth-texture support (typeless depth, copy per zeta, bind
when a texture offset == a rendered zeta), check which format the prepass binds it with (`TEX_UNSUP_DBG=1`).
Also thin bright edge lines (z-equality between prepass and colour pass?).
New probes: `PAIN_FP_ALPHA1=1` (force output alpha 1), `PAIN_FP_EXPR` now also works on MRT FPs, `TEX_UNSUP_DBG=1`.

## FULL LEVEL FRAME CORRECT (06:40, 23 Oct) -- `screens\pain_tutorial_port.png`
7. Per-zeta depth buffers (ZBUF, `ZBUF=0` reverts to the single shared buffer): DSV heap 1+8, each guest zeta
   offset gets an R24G8_TYPELESS buffer sized to its targets; pass switch binds it (no clear, the guest clears).
   A texture bound at a zeta offset (depth formats 0x90-0x95, or no colour RT there) samples it via an R24 SRV.
   PAIN: shadow map = zeta 0x1E10000 bound on unit 0 as DEPTH24_D8 2048x2048 with compare GEQUAL + linear;
   post pass reads zeta 0x1690000 as Y16_X16 (we hand it R24 depth in .r -- fog looks right).
8. Depth-compare sampling: textures now carry ADDRESS/FILTER/CONTROL0; `dr_shadow_bits` folds one shadow unit
   into depth-key bits 55-63; FP compiled with new `rsx_fp_decompile_shadow_ex` (cube mask + shadow descs).
   This also FIXED cube maps: the backend used to decompile with cube mask 0 (Texture2D array) while binding a
   cube SRV. `SHADOW_OFF=1` disables.
Remaining visual issues: none obvious in the tutorial frame. Next: performance (Havok SPU tasks ~150 ms each,
~0.7 FPS), then menus/title background, other levels (lift remaining level PRX modules).

## Performance (07:00-08:00, 23 Oct): 0.33 -> ~3.1 FPS in the tutorial
- `PAIN_PROF=<start s|-1>:<secs>:<path>` (port\pain_prof.cpp): whole-process sampler (suspend + RIP, unwinds out of
  system DLLs to the first caller in the exe, "wait<-X"). `-1` = start when `<path>.go` exists. Symbolize with
  `work\prof_report.py <samples> port\build\PainRecomp.map` (/MAP now emitted by the port build).
- FIX 1 (x10): `mfc_for()` (spu_channels.c) ran getenv("SPU_PCSAMPLE") + a shared-lock list walk on EVERY MFC
  channel access; SPU threads spent 50-76% there. Now a per-thread cached (ctx -> engine) with a release generation.
  Havok SPU tasks 150 ms -> 11 ms.
- FIX 2: `barrier_watch_hit` (every guest store) early-outs unless a watch is armed (was ~11% of the main thread).
- FIX 3: noisy logs gated by `ps3_log_verbose()`; measure with `PS3_VERBOSE=0`.
- FIX 4: indexed draws stay indexed (`VP_INDEXED`, index ring + DrawIndexedInstanced; rsx_commands merges the
  256-index DRAW_INDEX_ARRAY batches of one BEGIN/END, `RSX_IDX_MERGE=0` reverts): verts/frame halved, FPS same.
- Not the bottleneck: GPU (`gpuwait` 0 in PERF), FIFO drain cadence (`FRAME_CLOCK_MS`, default now 1; the runtime's
  kick event `GCM_KICK_WAIT=1` hangs the boot on the network-init screen -> opt-in only).
- Remaining per frame (~320 ms): PPU threads busy in lifted code + waits on RSX refs / semaphores; RSX thread ~40%.
- Boot also redid the HDD install every time: cellSysCacheMount always answered CLEARED and /dev_hdd1 was
  unmapped. Now RELAYED when the host cache dir exists; scripts set `PS3_HDD1_ROOT=D:/PainRecomp/work/hdd1`.
- Intermittent: sometimes the main renderer never starts (stuck on "Initialisation De Reseau", 1 draw/frame) while
  the game logic runs on. Seen ~3 times in ~20 runs. Not investigated yet.
- `work\bench.ps1` [-Seconds n] [-Cap] [-Prof] [-Env @{..}] [-Menu]: boots, reaches the tutorial on log markers,
  then measures; prints phase times. DEFAULT = the game's own dev AUTORUN: `work\autorun_tutorial.txt` is copied to
  `USRDIR\autorun.txt` for the run (format: whitespace tokens `Theme= Downtown`, `Challenge= Tutorial`,
  `Solution= Themes/Downtown/Levels/SinglePlayer/Tutorial/scene_PS3Solution/Solution.chl`; other keys: Character=,
  Character2=, ThemeIcons=, ThemeAudio=, BaseChallenge=, ChallengeName=). Level on screen in ~45 s instead of ~5 min.
  (No Jarvis on the slingshot -- Character= not found yet; `Art/Characters/Models/Jarvis/Jarvis_PS3Data/Jarvis` did not
  take.) `-Menu` uses title/menus instead (START until "LOAD complete", UP x3, X).
- The game's HDD install writes `USRDIR/CacheFlags/CacheDone.flg`; the folder was missing -> created (install still
  shows its dialog on each boot but the autorun path no longer waits on it).
- Later the same morning: texture binds only for units the FP samples (`dr_fp_units`, `FP_ALL_UNITS=1` reverts),
  texture-slot hint table + empty-slot-first eviction, per-draw getenv calls cached, store-watch fast path forced
  inline (`barrier_watch_hit` was 23% of the main thread), batch vertex fetch `rsx_fetch_vertices` (2.2x,
  `VP_BATCH_FETCH=0` reverts), index ring written once (no WC read-back). render_frame 1.2 s -> 0.25 s / 20 frames.
  FPS ~3.5: the bottleneck is now the PPU game code (main thread), not the backend.
- Inline guest STORES (vm_write*_inl in the lifted header, generated by ps3recomp/tools/ppu_lifter.py and patched
  into work/recompiled/ppu_recomp.h): fast path unless a store diagnostic is armed (`vm_inline_st_ok`), the barrier
  probe window is hit, or the 128-byte line is SPU-reserved (exported `g_spu_coh_bitmap_p` / `g_spu_coh_armed`).
  `PPU_NO_INLINE_STORES` in runtime files that define/declare the out-of-line accessors.
- The main thread's hot loop is `func_004F477C` -> `func_0092A480` -> `func_004F2B04`: min() of five 16-bit
  counters vs a target = a SPU job-completion spin (game code is an unoptimised build). So SPU job latency/speed is
  the critical path. `PAIN_PROF_DEPTH=n` makes the profiler record call chains ("C" lines; prof_report.py prints them).
- SPU jobs were partly INTERPRETED: (1) indirect branches to targets with the low 2 bits set (bi 0x123F1) missed
  the lifted table -> `spu_indirect_branch` now masks `& ~3`; (2) computed jumps into mid-function addresses:
  relifted job modules 203 (`jobmod_3b6e4ed16a69_e11b00`, extra entries 0xBC7C..0xBC94 step 4, 0x12560) and 204
  (`jobmod_44bee26f4a72_e80`, 0x4600, 0x4608, 0x5300, 0x5318) with `LBP_JOBMOD_EXTRA_FUNCS` (one module per run:
  copy its .bin into a temp dir, lift_jobmods.py --jobmods tmp --out tmp/out, copy spu_recomp.[ch] into
  port/spu_jobs2/<module>/ and fix the include paths). `SPU_INTERP_LOG=1` lists interpreted entries + overlay
  misses (`[spu-interp]`, `[spu-ovl-miss]`). The overlay lookup also retries the module staged at LS 0x4000.
  -> ~3.7 FPS. Remaining interpreted: PM stub at 0xA68 (runtime-generated, expected).
- SPURS kernel: ReadyCountStore now wakes the kernel; `SPURS_IDLE_MAX` (default 4) caps the PM idle back-off
  (0 was slower). VP vertex buffer back to 1.5M vertices (768 MB), memory pressure made vtx time erratic.
- Build: `PAIN_AVX2` (default ON) compiles everything with /arch:AVX2 so the SPU helpers use SSE4.1/FMA paths
  (spu_shufb was the scalar byte loop under SSE2). Needs an AVX2 CPU (user's: Ryzen 7 5700X3D).
  -> 3.7 -> ~7.5-8 FPS in the tutorial (x24 since this morning).
- autorun: `Character= Jarvis` works (path pattern `Art/Characters/Models/%s/%s_PS3Data/%s`).
- Profiler: the stack walk ran while threads were suspended and could deadlock (heap) or fault in RtlVirtualUnwind
  (a WER dialog "instruction at 0x7FF9... read 0x6FC8" popped up for the user). Now: locals only while suspended,
  unwinding under SEH (`prof_unwind`), maps updated after ResumeThread.
- More log spam gated (`[spu_workload] ... RETURNED`, `PM NOT LIFTED`, `[HOTREAD]`), per-bind getenv cached.
- bench.ps1 `-Actions @('sleep:3000','press:0x4000:12','sleep:2500','cap')`: scripted pad + file-triggered capture
  (`RSX_CAP=go[:count[:stride]]`, the driver creates `<RSX_CAP_DIR>\cap.go`). Holding X 12 polls launches Jarvis.
- BUG (user report): the flying character's body renders in the colour-pass CLEAR colour (142,119,127 pink).
  Not depth (DEPTH_PASS_BIAS[_ALL]/DEPTH_PASS_SLOPE probes: no change), not stencil, not a missing texture format,
  not SEMAPHORE_ACQUIRE (GCM_SEMA_ACQUIRE=1: no change). `PAIN_FP_ALPHA1=1` (force alpha 1) shows him fully
  textured -> his body FP outputs alpha ~0 and SRC_ALPHA blending hides it. `work\bisect_fp.ps1` bisects the
  colour-pass programs (`PAIN_FP_ALPHA1=<lo>-<hi>` now takes an address range; list in work\colour_fps.txt).
  -> WRONG LEAD: alpha forced to 1 everywhere still pink in most frames (pink counts are noisy per launch).
  REAL CAUSE: skinned vertices rewritten between the Z-prepass and the colour pass (colour-pass geometry is a
  different pose, so it fails LEQUAL against the prepass depth; `ZBUF=0 DEPTH_KEEP=0` hid it). FIXED by two PAIN
  defaults set in port/main.cpp: `GCM_REFPOLL=0` (no read-driven fence publication ahead of the walker) and
  `GCM_SEMA_ACQUIRE=1` + `GCM_SEMA_ACQUIRE_MS=200` (RSX waits on SEMAPHORE_ACQUIRE for the skinning jobs).
  3/3 mid-flight captures clean, FPS unchanged (~7). Pink-pixel counter: (142,119,127) in the backbuffer.
- SHADOWS FIXED: the shadow compare was reference-first; texel-first (`RSX_SHADOW_SWAP`, default 1 in
  rsx_fp_decompiler.c) gives a correct mask (it was almost all "in shadow"). Acne fixed by quantizing the reference
  to 24 bits minus `RSX_SHADOW_EPS` (default 1e-3). PAIN uses no polygon offset (methods 0x1870/0x1E78/0x1E7C are
  tracked anyway: rsx_state.poly_offset_*, PSO DepthBias via cull-key bits 8-15, `POLY_OFFSET_*`).
- Colour vs the console (user reference screenshot: brighter, more saturated, pink/teal hotel, sandy ground):
  0x1FD8 SET_SHADER_PACKER = 1 (sRGB output?) -- `SRGB_OUT=1` encodes FP output: hues match the reference but the
  frame is washed out (no texture has gamma bits: TEXTURE_ADDRESS>>20 all 0, `TEX_GAMMA_DBG`). Left OFF. The final
  pass 0x02E66001 is a distance desaturation (depth via Y16_X16 reads ~0.98-1.0, plausible). Open item.
- Tools added: `RSX_CAP_ALPHA=1` (alpha of RTs as *_a.bmp), `RSX_METHOD_SEEN=1` (each RSX method once),
  `TEX_GAMMA_DBG`, `ZTEX_MAP0`, `ZTEX_SKIP_BOUND`, `DEPTH_PASS_BIAS[_ALL]`/`DEPTH_PASS_SLOPE`, `VPFETCH_DBG`.
- Erratic: in some runs the vertex fetch is ~7x slower for the whole run (vtx 3.4 s vs 0.5 s / 20 frames,
  FPS 4.4 vs 7). Not the per-vertex fallback (`VPFETCH_DBG` = 0 hits). Open item.
- CRITICAL PATH (profile 23 Oct ~12:00): ONE SPU worker thread runs job module 203 (`jobmod_3b6e4ed16a69_e11b00`)
  at ~100% while the main thread spins waiting for it; other SPU workers are 60-80% idle. In that thread:
  `spu_ls_read_probe` 11.5% (called on every LS read whenever ctx is the WWS PM image 2 in policy mode) -> now
  range-gated in spu_ls_read128 (spu_context.h): 7 -> ~9-9.7 FPS. Next overheads per trampoline step
  (SPU_DRAIN macro in spu_context.h): yz_lockstep_tick, spu_task_launch_check (spu_drain.c: getenv-cached checks,
  spu_check_stack_reset), spu_take_interrupt check, spu_pchist_tick; plus spu_lookup/spu_indirect_branch/
  spu_depth_guard. Then: can job 203's work be spread over several SPUs (completion = min of 5 counters, i.e. the
  game expects 5 SPUs; check SPURS max contention / ready count / priority lanes in spurs_kernel_thread)?
- SPURS parallelism is faithful: two instances, 2 SPUs (WWS jobs, wid 0) + 3 SPUs (Havok tasks, wid 1), maxcont 3
  (`SPURS_SCHED_DBG=1`). So job 203 is slow because lifted SPU code is slow, not because of scheduling.
- Critical SPU thread after the probe fix: job code ~60%, dispatch overhead ~17% (spu_task_launch_check 4.6,
  spu_lookup 4.0 -> now a per-thread (addr,image)->fn memo, spu_indirect_branch 3.4, spu_drain_call 2.5,
  spu_irq_regs_maybe_restore 2.0 = 2 KB register copy per WWS interrupt return). ~9.3-10 FPS.
- Ideas for the next x3: better SPU lifter codegen (gpr[] kept in host registers / fewer ctx round-trips),
  inline the per-step SPU_DRAIN checks, cheaper WWS interrupt save/restore, PPU spin loop yields.
- USER GOAL: >= 30 FPS (now ~10). Main thread spins on SPU job completion (func_004F477C ->
  func_004F2B04), so SPU job throughput/latency is the critical path; then RSX thread (vertex fetch).

## SPU helper codegen (23 Oct, late morning): ~10 -> ~13.3 FPS standing, 17-26 FPS in flight
- `work\prof_annot.py <prof.txt> <map> <exe> <func> [tid]`: per-instruction annotation of one function
  from a PAIN_PROF profile (llvm-objdump). Showed the hot job loop at ~10 x86 instructions per SPU op.
- spu_helpers.h, x86: byte permutes (rotqby/rotqbyi/shlqby/shlqbyi/rotqmby/rotqmbyi/*bybi) were SPU_W byte
  loops -> pshufb (`spu__perm`, SPU_X86_PERM); cflts/cfltu/csflt/cuflt AVX2 (exact, `_ref` kept);
  shufb rewritten without the 4 byte-swap shuffles (control indexes host bytes directly, specials via a
  nibble table). All checked against the _ref forms: `work\tests\test_spu_x86.c` (2M random, 0 diff).
- spu_context.h: `SPU_LS_NO_HOOKS=1` compiles the LS probes/watches out (set for spu_jobs2 in CMake).
- `SPU_FAST_FLOAT` (all lifted SPU sources): fa/fs/fm/fma/fms/fnms = native SSE/FMA ops, threads running SPU
  code set MXCSR = round-toward-zero + FTZ + DAZ (`spu_host_fp_mode()` in spu_workload.c, called at the
  pm worker / kernel / jc / raw / async / lv2 SPU thread entries; port main.cpp sets `g_spu_fast_float`).
  Zero-sign fixed by +0.0; operands > FLT_MAX or a result AT FLT_MAX go to the exact path under RN.
  DP helpers switch to RN around themselves. `work\tests\test_spu_ff.c`: 5M x 6 ops, 0 diff vs exact.
  `SPU_FP_RN=1` (keep host RN) and `SPU_FP_MXCSR=<hex>` are A/B switches.
- Profile after: critical SPU thread now ~13% idle; main PPU thread is next (vmx_vmaddfp 9.9%, vm_read32 4%,
  the job-completion spin), then spu_task_launch_check/spu_indirect_branch (~11% of the SPU thread).
- PINK JARVIS IS BACK (user report, also "white streaks" on rooftop edges): NOT caused by these changes
  (old helpers: pink too; SPU_FP_RN: pink too) and not a timing race as first thought: GCM_FLIP_NEEDS_FIFO,
  GCM_KICK_WAIT, GCM_FLIPCB_ONTICK, a PPU-side flip->FIFO-drain wait, PPU_NO_INLINE_ST: all still pink.
  `ZBUF=0 DEPTH_KEEP=0` -> textured, so it is still colour pass failing LEQUAL vs the prepass depth.
  A per-frame snapshot of attribute-0 positions proved the raw vertex positions are IDENTICAL between the
  shadow/prepass draws (VBR experiment, removed). So the difference is in what the VP computes: transform
  constants (bone matrices, likely uploaded from SPU-built command segments) or the colour-pass VP itself.
  The colour-pass character draw does NOT go through upload_tris_vp_indexed_ib with the same attrib-0 range.
  Clean captures (2 of ~9) all caught Jarvis in a DIFFERENT flight phase: pink seems tied to the arms-up
  (ragdoll/physics-driven?) pose, so earlier "3/3 clean" after REFPOLL may have been capture timing.
  `SPU_LOOKUP_MEMO=0` switch added (A/B; not the cause).
  `MESHDBG=<n>` (rsx_d3d12_backend.c): every n-th frame one line per indexed draw (surface, index array +
  range, attrib-0 array, fp, VP hash, transform-constant hash). Finding (frame 700 in flight): NO vertex or
  index array is shared between passes -- all 2596 attrib-0 arrays are in main memory (0x80Dxxxxx) and each
  pass (0x1E10000 shadow, 0xF10000 prepass, 0x790000 colour) has its own copy. So Jarvis's skinned vertices
  are written once PER PASS by the WWS render jobs. If those jobs read the bone matrices at different times
  (ragdoll: matrices driven by the Havok SPURS tasks running concurrently on the other instance), prepass and
  colour pass get different poses -> LEQUAL fails -> clear colour. Fits "pink only in the arms-up physics
  pose". Next: find what orders Havok's step vs the render jobs on HW (event flag / barrier / job-chain
  guard / PPU wait) and check our SPURS emulation honours it; compare the skinning output of the prepass and
  colour-pass copies for one frame (`PAIN_PEEK` on two a0 arrays of the character).

## 30 FPS work, continued (23 Oct, midday): ~13-14.5 FPS standing
- ppu_vmx.h: vaddfp/vsubfp/vmaddfp/vnmsubfp as SSE/FMA (one pshufb for the BE words, NJ flush and NaN
  rules as masks; scalar kept as *_ref, `VMX_SCALAR_FP` to force it). `work\tests\test_vmx_x86.c`:
  3M x 4 ops, NJ on/off, 0 diff. Needs a full PPU rebuild (~5 min). No measurable FPS change.
- spu_drain.c: spu_task_launch_check fast path (all trace/drain getenv switches folded into one flag,
  spu_check_stack_reset's first test inlined).
- `work\spu_regpromote.py <orig.c> <out.c>`: post-pass that keeps SPU registers in C locals (write-back
  of assigned registers + reload around every ctx-using statement, inside the braces for conditional
  exits). APPLIED to port\spu_jobs2\jobmod_3b6e4ed16a69_e11b00\spu_recomp.c (original kept as
  work\spu_recomp_e11b00.orig.c; re-run it after any relift). Image identical, gain ~+5% (in the noise):
  with ~60 live SPU registers and 16 XMM the compiler just spills to the stack instead of ctx.
- WHERE THE FRAME GOES (chains, `PAIN_PROF_DEPTH=10`, report prints them): the main loop (func_000C9B00)
  waits for the SPU job list in func_001B8924 = `while (!func_004F3B00(obj+0x1F04)) usleep(80)` (17%)
  plus the func_004F2B04 spin (15%): ~32% of the main thread is waiting on SPU job 203's thread, which is
  ~85-97% busy (job code ~45%, dispatch ~21%: spu_indirect_branch 5, spu_task_launch_check 5,
  spu_lookup 3, spu_drain_call 3, irq regs 2, depth guard 2). Also 8% sys_semaphore_wait in
  func_001988B0 (render submit path) and 8% event-queue wait deep in func_001F4B50.
- Tried and reverted: `work\spu_directxfer.py` (musttail same-image transfers instead of the trampoline
  bounce, 425 sites in job 203): no gain (12.3-13.2 FPS), so the drain bounce is not the cost.
- Main-thread waits, traced: (a) func_0019199C's loop at 0x191AFC spins on the GCM control `ref`
  register (control+8, hence the out-of-line vm_read32 + ppu_rwatch_hit, ~5%) until our RSX walker
  catches up; `GCM_KICK_WAIT=1` (walker woken on put) does not change the standing FPS (~13.8).
  (b) the 8% sys_semaphore_wait is semaphore 2, a hand-off from guest thread 1 (and 16) to the render
  thread 17, ~4 posts per frame (`SEM_POSTDBG=1 [SEM_POSTDBG_SKIP=n]` logs posts/waits with thread+LR).
  So the frame is a serial chain: main PPU thread work (~50% busy, flat profile = general lifted-code
  cost) -> SPU job 203 (~65 ms of its thread per frame, ~2-3x slower than a real SPU) -> RSX walker.
  30 FPS needs ~2x on BOTH lifted PPU code and lifted SPU code; no single hotspot left.
- OPEN (user, to do together with the pink Jarvis): WHITE artifacts on some surfaces -- debris on the
  ground in the start area drawn solid white, white dashes along rooftop edges and on the ground
  (visible in every capture, e.g. bench_rp2 bottom-left). Probably the same family (decals/overlays
  failing or a missing texture/alpha path).
- Next levers for x2: (1) fewer trampoline steps: same-image direct transfers
  (`{ ctx->pc = N; g_spu_trampoline_fn = F; return; }`, 424 sites in job 203) could musttail-call F
  instead of bouncing through SPU_DRAIN -- but SPU_DRAIN is where interrupts, the LS-0 job end and the
  lockstep tick are checked, so only for targets != 0 and with the interrupt check kept; (2) PPU-side
  serial work of the main thread (~50% busy); (3) RSX thread vertex fetch (29% of its time).

## Cost per SPU op + the real critical path (23 Oct, early afternoon): ~16.2 FPS standing, ~30 in flight
- `work\spu_opcost.py <prof> <map> <lines.obj> <spu_recomp.c> <func prefix> [tid]`: share of profile samples
  per SPU operation. <lines.obj> = the image recompiled with the build's flags + `-gdwarf -gline-tables-only`
  into work\lines\ (same code: function sizes are checked against the map). Job 203 before: spu_ls_read128
  22.5%, regpromote entry loads 11.7%, ls_write128 8.5%, exits 8%, spu_cwx 7.1% (35 sites!), spu_chx 5.8%
  (4 sites, 85 samples each), spu_fi 2.6%.
- spu_helpers.h x86: c{b,h,w,d}{d,x} built as words (spu_*_v; the byte loops failed store-forwarding),
  spu_fi in 64-bit AVX2 lanes. test_spu_x86.c extended, 0 diff. Job 203: -17% samples. FPS unchanged ->
  job 203 was no longer THE limit.
- `PS3_FTRACE=<start s>:<secs>:<path>` + `ps3recomp\tools\ftrace_report.py <path>` (existing timeline tool;
  the dump happens on the first span after the window, so keep the run alive: bench -Seconds 35 and a
  start of ~55 s): every ~80 ms frame had ONE ~50 ms RSX FIFO drain on the critical path.
- RSX drain fixes: rsx_d3d12_backend.c printed "[D3D12] draw_arrays #n" every 1000 draws on unbuffered
  stdout (~1 ms each, ~10% of the RSX thread) -> only with `D3D12_DRAWLOG=1`: 13.5 -> 15.3 FPS.
  rsx_fetch_vertices: only slots up to the highest VP input (`VERTEX_ATTRIB_INPUT_MASK`, `VP_SLOT_TRIM=0`
  off), _mm_stream_ps rows instead of a CRT memcpy per vertex, float32 BE attributes in one pshufb.
  `GCM_KICK_WAIT=1` is now a PAIN default in main.cpp (walker woken on the guest kick, not a 1 ms sleep;
  `GCM_KICK_WAIT=0` restores the sleep): +6%. The network-init boot stall it once caused is gone (title ->
  main menu reached in ~40 s with and without it; bench -Menu fails afterwards in BOTH, a bench problem).
- Now: ~16.2 FPS standing, 30.5 FPS in flight (bench_fly_def). Image unchanged.
- Also tried: VBLANK_MS=8 (main.cpp knob, default 16): no change, pacing is not the limit.
- rsx_fp_code_hash per 32-bit word instead of per byte, and rsx_fp_program_size only on the FP_CONSTBUF=0
  path (two byte-wise passes over the FP microcode per draw): render_frame 0.23 -> 0.20 s / 20 frames.
- Timeline now (bench_ft3): main thread polls ~15 ms for the SPU jobs at the start of a frame, then the
  RSX drain (~40-48 ms) is the longest serial block. Next: overlap render_frame (D3D replay of the draw
  records at flip, ~12% of the RSX thread) with the next frame's drain on its own thread (vp_parity rings
  already double-buffer per frame); cheaper per-draw state (vp_record_cb 5%, vp_get_vs 2%,
  rsx_process_method 10%, per-word gcm_io2ea in the walker).

## Async D3D replay -- design notes (23 Oct; implemented, see the next section)
render_frame() (rsx_d3d12_backend.c ~4277-5440, ~1100 lines) replays s_d3d.draws[] into the D3D12 command
list at a flip, on the RSX walker thread (~12% of it: render_frame 5.6% + D3D driver 7%). Moving it to its
own thread so it overlaps the next frame's drain needs, before any code:
- draws[]/draw_count: snapshot (or double-buffer the array) at the flip; render_frame also EDITS it in place
  (RTT_PASS/DRAW_LIMIT/FP_PICK debug filters) -- keep those on the replay side.
- Upload rings are already split per frame (vp_parity: vertices, VP/FP constant slots, index ring); the
  flip of vp_parity and the ring offsets reset at the end of render_frame must move to the snapshot point,
  and the walker must not start writing parity P again until the replay that reads P has been submitted
  (one-frame-in-flight event).
- Shared state the replay READS while the walker WRITES: off_rt[] (replay clears .used and allocates),
  zb (per-zeta depth buffers, zb_get in replay), the VP/VS cache (vs_idx indexes entries the walker
  appends: needs a fixed array + publish-after-init), the texture cache / SRV slots (VP_TEX_SLOTS hint
  table) and the "tex" uploads, which read GUEST memory at replay time (a later frame may have changed it).
  Each needs an owner: simplest is to make all of them replay-thread-only and have the walker record only
  plain values (addresses, formats), which it already mostly does.
- Expected gain: up to ~12% of the RSX thread, which is the frame's critical path (~5 ms a frame).

## Async D3D replay -- result (23 Oct, afternoon): works, image bit-identical, NO FPS gain -> off by default
- `RSX_ASYNC_REPLAY=1` (rsx_d3d12_backend.c, default OFF, NOT made a PAIN default in main.cpp).
  render_frame() is now a walker-side hand-off: waits for the previous replay to be idle, runs the bits
  that read live record-time state (compile_vp on the first frame, legacy R8 atlas dirty/size,
  s_present_this_frame, s_composite_src), snapshots draws[] (memcpy into s_rp_buf when async; the sync
  path just points at s_d3d.draws), count and vp_parity, then resets the ring offsets / draw_count and
  flips vp_parity (both modes now do this at the hand-off). The old body is render_frame_replay(); it
  works on s_rp_draws / s_rp_count / s_rp_parity / s_rp.* (the debug filters RTT_PASS, DRAW_LIMIT,
  DRAW_KEEP_TEX... edit the snapshot, replay side). rsx_capture_frame reads the snapshot too.
- One frame in flight: the replay thread does wait_for_gpu() after submit+present before signalling
  idle, so when the walker hands frame N+1 over, frame N's parity half is free again. The walker's wait
  (rp_wait_idle) is a MsgWaitForMultipleObjects that services sent messages (the walker owns the window);
  the titlebar SetWindowTextA from the replay thread is handed to the walker instead.
  Replay-thread-only: off_rt[], zb_*, texture cache / SRV slots, FP PSO cache, command list.
  vp_vs[] eviction (memmove) and the walker-side compile_vp in vp_get_vs wait for replay idle.
  A frame with legacy (!is_vp) draws is replayed synchronously (legacy vb is not parity-split).
  Known risk (not seen): textures and FP ucode are read from guest memory at replay time, i.e. while the
  guest builds the next frame.
- Measured (bench, PERF=1; new [PERF] field `rpwait` = time the walker waited for the replay):
  standing sync 14.4-16.0 FPS (ar_sync2; ar_sync1 hit the slow-vtx mode), async 14.3-16.0 / 14.5-16.3
  (ar_async1/2); flight sync 28-31 (ar_fly_sync), async 28-31.6 (ar_fly_async). rpwait ~0 standing.
  Standing backbuffer.png of ar_async1/2 and ar_sync2: same SHA-256 as bench_fph1.
- Why no gain: render_frame (~11 ms/frame on the replay thread standing) was NOT on the critical path:
  after a flip the walker otherwise just waits for the guest's next commands, so the replay was already
  hidden in walker idle time. The chain is gated by the guest (main PPU thread + SPU job 203) feeding the
  FIFO, not by what the walker does at the flip. Remaining walker cost is inside the drain itself
  (vertex fetch ~28-30% of the frame time, rsx_process_method, vp_record_cb).

## Afternoon round (23 Oct): ~16.5-16.8 FPS standing
- Register promotion of job 203 REVERTED (back to the plain lift, work\spu_recomp_e11b00.orig.c): same FPS
  (16.3), one post-pass less to maintain.
- spu_helpers.h: fast-float check now tests the RESULT only (an exponent-255 operand is Inf/NaN on x86
  and always yields Inf/NaN, which the result test rejects; test_spu_ff.c still 0 diff); andbi/orbi/xorbi/
  andhi/orhi/xorhi as intrinsics; frest/frsqest via AVX2 gathers (test_spu_x86.c extended, 0 diff).
  ~16.3 -> 16.8 FPS, capture bit-identical to bench_fph1.
- ppu_recomp.h (+ ppu_lifter.py template): vm_inl_ok / vm_st_inl_ok range tests folded into one compare
  against g_vm_inl_span / g_vm_st_span (ppu_vm_inline_refresh() in ppu_loader.cpp, called at static init
  and by main.cpp after alloc_guest_vm; 0 = everything out of line). No measurable FPS change.
  Captures now differ from bench_fph1 by ~196 px in the slingshot/Jarvis area only: animation timing.
  `work\pngdiff.py a.png b.png` counts differing pixels (stdlib only).
- SPU busy spans in the timeline: spurs_pm_worker now emits PS3_FT_SPU_BUSY per policy-module run, so
  ftrace_report shows "spu N" rows.
- Where the frame goes now (bench_p52, ~60 ms frame): main PPU thread works only ~41% (~25 ms: lifted
  code 34%, helpers 7%) and WAITS ~59% (19% spinning in func_004F2B04/func_0092A3F8 + ~40% blocking).
  The two worker threads running job 203 (SecondSpurs wid 0) are ~88% busy each -> job 203 throughput is
  THE limit; the other SPU workers are mostly idle.
- `SPURS_EXTRA_SPUS=<prefix>:<n>` (cellSpurs.c, experiment, off): n more host lanes for an instance, the
  guest still sees its own nSpus (guest_nspus). SecondSpurs wid 0 has maxContention 3 on 2 SPUs, and the
  3rd lane is eligible and used -- but no FPS gain: job 203's work does not split further.
- Tried and reverted: SPU sources at -O3 + `-mtune=znver3` (no gain). Beware: a bench run can drift
  into another scene (vertex count drops 3x, FPS jumps to 25-30): compare the `verts` field, not just FPS.
- So 30 FPS standing needs job 203 ~2x faster. The op-by-op lift is close to what it can be (~4 host
  instructions per SPU op in the hot loops; ls_read128/shufb/fma dominate, all already vectorised).
  Remaining paths: an SSA-level lift of job 203's hot functions (func_00010900 / func_00010660 /
  func_00004E4C / func_00011458 / func_00007D9C) so values stay in registers across ops, or a native
  re-implementation (HLE) of what job 203 computes once its algorithm is understood.

## What job 203 is (23 Oct, late afternoon)
- `SPU_DMASTAT=<img>` (spu_dma.h, in mfc_submit): bytes per MFC command, per 1 MB EA region and transfer
  sizes, summary every 2 s. Matches spu->image_id OR spu->resident_ovl (WWS jobs run as overlays of the
  policy module, image 2; job 203 = resident_ovl 203).
- Job 203 per 2 s (~15 FPS): PUT (cmd 0x20) ~300 MB in ~147k transfers, GET 0x40 ~15 MB + GETL 0x45
  ~7.5 MB (+ 0x44 lists). Reads from game data regions 0x000/0x00B/0x011/0x012/0x015/0x018 (MB), writes
  ~10 MB per frame spread over EA 0x40F00000..0x428xxxxx (the RSX-visible geometry ring: the per-pass
  vertex copies MESHDBG showed at IO offsets 0x80Dxxxxx). Transfers mostly 16-64 bytes.
- So job 203 is the SPU GEOMETRY job (Edge-style): reads compact mesh data, transforms/culls (hot loop
  func_00010900: cflts screen coords + fcgt tests + 4 quadword stores per iteration = triangle culling /
  index output) and emits per-pass vertex+index streams for the RSX. A native re-implementation needs its
  input mesh format reverse-engineered (multi-session). Cheaper ideas to evaluate first: (1) is the work
  per pass redundant (same mesh processed 3x for shadow / prepass / colour)? (2) are the many small PUTs
  costly in our MFC path (mfc_do_transfer per 16-64 B)?

- Dispatch fixes (no FPS change, kept): spu_depth_guard's ring was a SHARED static written on every
  drain step by every SPU thread (cache-line ping-pong) -> _Thread_local; yz_lockstep_tick_fast() inline
  skips the call when lockstep is off (spu_context.h; SPU_DRAIN macro + spu_drain_call).
- `work\prof_split.py <prof> <map>`: per busy thread, share by category (job code per module, policy
  module, SPU runtime/dispatch, PPU code). bench_p53: the two job-203 threads are only ~71% busy (job code
  35%, dispatch 28%, PM 7%), main PPU thread ~60%, RSX ~61%: NO stage is saturated -> the frame is a
  latency chain (each stage waits for another), which is why speeding up job 203 by 17% or the RSX side
  further did not move the FPS (~16.5).
- PS3_FTRACE job spans: spu_task_launch_check emits a PS3_FT_SPU_BUSY span per WWS job run (pc in the job
  code buffer, LS >= 0x4000), who = 100 + spu_id, a = resident job module. spu_id repeats across SPURS
  instances, so rows can merge -- use the module id.
- BENCH CAVEAT: some runs drift into Jarvis' launch/flight (an extra X press while waiting for the level
  mark): verts drop from ~21M to ~4-11M per 20 frames and FPS reads 25-31. Always check `verts`.

## The frame chain, read off the timeline (23 Oct, evening) -- user goal: a STABLE 30 FPS in game
- Timeline rows now distinct: policy-module runs as `spu 10*(instance+1)+lane` (MainSpurs 10-12,
  SecondSpurs 20-21, ThirdSpurs 30), job runs as `spu 1000+thread%1000` painted with the job module's
  last digit (203 -> '3', 205 -> '5', ...). bench_ft7 (~58 ms frame):
  * SecondSpurs (2 lanes) runs job 203 CONTINUOUSLY, all frame: a background geometry job, NOT what the
    main thread waits for.
  * MainSpurs (3 lanes) runs a batch `8 5 5 5 2 0` (jobs 208/205/202/200) for ~18-20 ms at the start
    of the frame; the main thread's ~15 ms usleep poll (func_001B8924) waits for exactly that batch.
  * then the main thread works ~25 ms and the RSX drains in parallel.
- On the MainSpurs workers the SPU runtime/dispatch cost ~= all the job code (21.5% vs ~27%):
  spu_task_launch_check 7.4% (prologue, /GS cookie, TLS ring write), spu_drain_call 3.7%.
  -> inline fast paths in spu_context.h: spu_task_launch_check_fast (full check only when a debug switch
  or PS3_FTRACE is on -- g_spu_tlc_slow --, a host-depth step outside a PM, a branch to LS 0, or the PM
  flow trace's ctx; t_recent/spu_recent_pcs now only filled on that path, SPU_RECENT_PCS=1 forces it)
  and spu_drain_call_fast (macro over spu_drain_call outside spu_drain.c, SPU_DRAIN_IMPL; nothing pending
  and back at the return pc -> just drain_ret_pc = 0). No measurable FPS change (15.7-16.6).
- SPURS_EXTRA_SPUS now also raises maxContention by the added lanes; MainSpurs:3 (6 lanes) is SLOWER
  (14-15 FPS: more contention on the shared atomics/lock lines). Not a lever.
- Status vs the goal: ~16 FPS standing in the tutorial (~60 ms frames), ~30 in flight. A stable 30 needs
  the whole chain ~2x shorter: the MainSpurs batch (~19 ms; job code + dispatch), the main thread's own
  ~25 ms of lifted PPU code, and the RSX drain behind it. Each fix so far shaves 1-2 ms -> invisible in
  the noise. The real levers are structural: (1) the SPU lift's call/return model (every brsl is a host
  call + drain; every cross-function branch a trampoline bounce) -> direct calls/returns where the target
  is static; (2) the PPU lift's generated code (main thread ~25 ms/frame, flat profile).

## SPU call model + async vertex fetch (23 Oct, evening): ~17-18 FPS standing (frame median 55.9 ms)
- `work\ft_main.py <trace> [tid]`: per-frame blocked time of one PPU thread by kind/call site (frames =
  FLIP_REQ spans). Use it instead of FPS to judge a change (the bench is noisy and drifts).
- Direct same-image transfers (work\spu_directxfer.py, musttail + interrupt-pending fallback) applied to ALL
  11 job modules (originals in work\jobs_orig\). The MainSpurs job batch the main thread waits for went from
  12.6 to 2.8 ms/frame of main-thread wait (a cross-function transfer used to unwind to the caller's
  spu_drain_call slow path); the wait moved to semaphore 2 at 0x191BDC (render thread waiting for the
  flip, i.e. the RSX).
- Async vertex fetch (rsx_vertex_fetch.c: rsx_vf_prepare on the walker, rsx_vf_exec on a pool of
  RSX_VF_THREADS=3 workers, 1024-vertex chunks; RSX_VF_THREADS=0 = synchronous). rsx_fetch_sync() at every
  point the walker makes progress guest-visible: back-end/semaphore label writes and report writes
  (rsx_commands.c), ref publication, get publication (JUMP, SEMAPHORE_RELEASE, end of pass),
  cellGcm_syscall_set_fifo, the FEAD flip marker, gcm_flip_request (walker side), cellGcmTickFlip, and
  render_frame. Draws with per-vertex fallback attributes (instancing / remapped pages) or < 64 verts stay
  synchronous. NOT compatible with RSX_ASYNC_REPLAY=1 (render_frame would sync from another thread; that
  mode also once stuck a boot on a loading screen). vtx 0.39 -> 0.15 s/20 frames, semaphore wait
  14.6 -> 6.4 ms/frame, 15.6 -> 16.8-18.1 FPS. Captures identical to bench_fph1 (pngdiff vs vm1 = the
  usual 196 animated px).
- Main thread per frame now (bench_ft9): sem 6.4 ms, Havok event queue (sc130@0x89AF60) 5.8 ms, job
  batch usleep 3.6 ms, ~35 ms running incl. the func_004F2B04 counter spin.
- Job 203 threads: dispatch still 27.5% (spu_indirect_branch 7.3%, spu_lookup 4.2%, spu_drain_call slow
  path 3.0%): next = a fast path in spu_indirect_branch for a WWS job's plain branch (policy_mode, pc in the
  job code, target found via resident_ovl).
- bench.ps1 releases the pad (Press 0x0000 1) as soon as the level mark shows; runs still drift sometimes
  (check verts ~21M). A "drifted" run is Jarvis LAUNCHED by a residual CROSS (bench_late1 frame_01: he has
  landed in the street; ~5.8M verts, 31 FPS). So the standard bench scene (aiming at the slingshot, ~21M
  verts/20 frames) is the WORST case the "30 FPS without drops" goal has to meet; post-launch views are
  already ~25-31 FPS.
- spu_indirect_branch: thin entry with a per-thread memo (pc, resident_ovl) -> fn for a WWS job's plain
  branches (image 2 PM, ovl >= 200, no resident code/task, pc in 0x4000..0x3E000, no irq_saved), filled at
  the slow path's plain dispatch; miss -> musttail into spu_indirect_branch_slow (the old body).
  SPU_IB_NOFAST=1 disables; job debug envs disable it too. spu_lookup on the job-203 threads 4.2 -> 2.0%.
  Capture bit-identical to bench_fph1 (pngdiff 0 px). Standing ~18 FPS (frame median 54.7 ms, ft10).
- RSX reference publication: with REFPOLL=0 only ONE queued reference was published per drain pass, so a
  title waiting `ref - target >= 0` (PAIN's render loop 0x191AFC; the vm_read32/ppu_rwatch_hit spin,
  ~10% of the main thread) saw the RSX advance one fence per pass. `GCM_REF_LATEST=1` (cellGcmSys.c, end
  of pass) publishes the newest passed reference; PAIN default in main.cpp.
- bench.ps1: taps of 2 polls (not 6) while waiting for the level. Runs are now reproducible, and they show
  the real shape of this tutorial start: right after the level appears the heavy view (15-19.5M verts per
  20 frames) runs ~17.7-19.3 FPS, then the camera moves / Jarvis gets launched (bench_view1 frame_01, he is
  in flight and correctly textured -- not pink) and FPS climbs to 29-31 as verts drop to ~5.5-7M.
  Measure the heavy part from the first [PERF] lines after the mark (awk '/mark\] level frame/{f=1} f &&
  /PERF/' run.err). The goal "30 FPS without drops" = these geometry-heavy views (~1M verts/frame) x1.7.
- Heavy-view profile (bench -Seconds 3 -Prof right after the mark, bench_ph1): job-203 threads 73% busy
  (dispatch ~23%), main 68% (still ~11% in the vm_read32/ppu_rwatch_hit ref spin = waiting for the RSX),
  RSX 50% (first seconds include PSO compiles: wait<-vp_get_fp_pso 10%).
  Fixes: spu_indirect_branch_slow marked noinline (clang had inlined it back, so the big prologue ran
  before the fast path); vertex pool wakes workers only when parked (s_vf_sleeping) -- a ReleaseSemaphore
  per draw was ~10% of the walker. Heavy phase now ~19-21 FPS (was 17.7-19.3), capture bit-identical.
- IB memo extended to policy-module targets below 0x3000 (except 0x9C0/0x9D0/0xA70/0xA00); fill no longer
  re-checks the lookup (the slow path's resolution is a function of (pc, ovl) under the eligibility rules).
  Heavy phase unchanged within noise (19-21 FPS), capture bit-identical.
- RSX_ASYNC_REPLAY=1 is now a PAIN default (main.cpp): with the RSX on the heavy views' critical path it
  gives +~12% there (heavy phase ~22-23.5 FPS at 16-18.5M verts/20 frames, was 19-21). Compatible with the
  async vertex fetch (rsx_fetch_sync sits in the walker-side render_frame hand-off). 4/4 boots OK with it.
  Light views are pinned at ~31.2 FPS = the game's own 30 FPS cap (2 vblanks of our 16 ms tick).
  Status vs "30 FPS without drops": light views locked at 30; heaviest views ~22-23; ~1.35x left.
- Heavy view with async replay (bench_ph3): job-203 threads now the busiest (77-78%: job code 43%,
  policy-module code 10% -- flat, no hotspot --, runtime/dispatch ~24%), main 72%, RSX 46%.
  SPURS_IDLE_MAX=0 (no kernel back-off) is much WORSE (8-10 FPS): keep the default 4.
- Heavy-phase timeline (PS3_FTRACE=29:3, bench_ft13): frame median 46.8 ms; main thread blocked 7.8 ms on
  the Havok event queue (sc130@0x89AF60), 2.1 sem, 1.9 job usleep. MainSpurs workers (Havok/physics jobs)
  spend ~7% in the DMA path; gcm_note_spu_put -> gcm_ea2io_range scanned all 512 IO mappings per SPU PUT
  (full scan for every put outside RSX-visible memory) -> last-hit + per-1MB negative cache, invalidated
  by s_io_gen (bumped at every mapping creation). Heavy phase 23-24.5 FPS, capture bit-identical.
- spu_coh_notify_write[_except]: skip the walk over all reserving SPU contexts when the line is not in the
  sticky reservation bitmap (spu_coh_is_reserved); every DMA put line went through it. No measurable change
  (heavy 22-25 FPS), capture bit-identical. Kept.
- NEXT for the heavy views (~23-24 FPS, need 30): the main thread's Havok wait (7.8 ms/frame, physics jobs on
  MainSpurs whose workers are 60% idle -> latency, not throughput: look at how the physics tasks are kicked
  and woken -- SPURS kernel pass cadence, event-queue delivery latency), then job 203 (policy-module code 10%
  + dispatch ~20% of its threads), then the main thread's own lifted PPU code (~30 ms).
- WHAT THE MAIN THREAD'S "HAVOK" WAIT REALLY IS: sc130 @0x89AF60 waits on event queue 4
  (`EVT_RECV_LR=<hex lr>` in sys_event.c names the queue of a call site), fed by
  sys_spu_thread_send_event from SPURS (source 0xFFFFFFFF53505501, lv2_register.c). During those waits
  (3-7 ms and 19-22 ms into a heavy frame) ONLY job 203 runs (SecondSpurs): the main thread consumes job
  203's progress events one by one. So job 203 throughput is on the critical path twice per frame.
  Job 203 enters/leaves its code ~900 times per 4 ms per thread (calls into policy-module services), hence
  the dispatch weight. `PS3_EVQSTAT=<n>` shows per-queue push counts (q4 ~6000 pushes over a short run).
- spu_depth_guard_fast (spu_context.h): per-step check is just host_depth >= g_spu_depth_max (set by the
  first full call); the recent-sites ring is only filled past the limit now. Heavy view within noise.
- JOB 203 THREAD SHAPE (bench_ft13, job-run spans, traced so inflated): ~180k transitions/s between job code
  (LS >= 0x4000) and policy-module code; job stretches median 0.3 us (p90 10.5 us), PM gaps median 0.8 us,
  PM gaps = ~35% of the thread's time. JOBTRACE targets include the interrupt vector 0xA2C / 0xA60 and PM
  routines 0x1BDC/0x1C20/0x1D20/0x2E18/0x3090: the WWS PM takes SPU interrupts (MFC tag / LR events) very
  often, each paying a 2 KB register save + a 2 KB restore (spu_take_interrupt / spu_irq_regs_maybe_restore)
  plus the handler. NEXT: count interrupts/s and their cause (event bit), then (a) make save/restore cheaper
  (only registers the handler can touch? or swap pointers), (b) check whether our synchronous MFC raises
  completion events the real SPU would coalesce.
- `SPU_IRQ_RATE=1` (spu_drain.c, spu_take_interrupt): ~40-50k SPU interrupts/s in the level, ALL event 0x2
  = SPU_EVENT_SN (stall-and-notify): the WWS job manager raises one per pipeline stage (load/run/store) per
  job via barriered null DMA lists -> job 203 is a stream of very many small jobs. SPU_SN_DEFER defaults to
  0 (no added latency). The 2x2 KB register save/restore per interrupt is only ~1%; the cost is the job
  manager's own (lifted) code per stage per job. Only a faster lift in general (or an HLE of the WWS job
  manager loop) can cut it.
- MEASUREMENT NOISE: heavy-phase FPS varies +-10% run to run and with the sampled vertex count; compare at
  equal verts or use several runs. Boots: 3/3 OK with all changes.
- Boot reliability: 2 boots out of ~15 today stalled on the loading screen after module_start / before
  the level PRX (one with RSX_ASYNC_REPLAY=1, one with the IB memo build; "FIFO resync (jump-park)" in
  the failed log only); 6/6 other boots OK. Watch it.

## WWS job manager analysis (work\WWS_HLE_ANALYSIS.md, subagent, code-only, ~half the layout marked guess)
- Full native HLE: feasible but 3-5 weeks, high risk, est. only +20-30% job-203 throughput (~+5-8% FPS heavy).
- Cheaper first, in order: (1) spu_directxfer.py on port\spu_pm\spu_recomp.c (280 trampoline bounces left in
  the PM itself); (2) register a native function at LS 0x3FEC0 for the interrupt save/restore shim the PM
  rebuilds per interrupt -- today it is INTERPRETED through spu_smc_microstep every time (~150 interpreted
  instructions per interrupt, ~45k interrupts/s); (3) in mfc_submit recognise the PM's tag-0 stall-and-notify
  null list and advance loadJobState 1->2 directly (~1 interrupt less per job; tag 3 droppable, keep tag 5).
  Then a lifter peephole for `ila rX,next; bie/bid rX` and native versions of hot services 0x3090/0x2A10.
- The queue-4 event sender is NOT the PM nor job 203 (no send-event there): still to identify.

## WWS fixes 1-3 applied (23 Oct, night): interrupts ~25k/s -> ~2-7k/s, heavy views UNCHANGED (~22-25 FPS)
- (1) work\spu_directxfer.py on port\spu_pm\spu_recomp.c: 280 PM transfers made direct (original in
  work\jobs_orig\spu_pm.c). (2) spu_channels.c: decoded-block cache in front of spu_smc_microstep for the
  generated save/restore shim (runs of stqa/lqa ending in bi; bytes re-checked with memcmp; off with
  SPU_SMC_NOCACHE=1). (3) spu_dma.h mfc_run_list: the PM null list (LS 0x14F0, image 2, policy mode) on tag 0
  sets loadJobState 1->2 directly (quadword of 2s, as PM:0x24C0) and tag 3 is dropped, instead of parking
  + SN event 0x2 (off with SPU_WWS_SN_KEEP=1). Other tags / other states keep the interrupt.
- Results: SPU_IRQ_RATE ~3.5-14k per 2 s (was ~45-52k/s). Heavy phase w13a/w13d: 24.5/23.8/23.7 and
  22.3/24.5/24.3 FPS at 15-19.6M verts (w12 before fix 3: 24.0/25.2/24.4). Captures 0 px / 152 px (animated)
  vs bench_fph1. 11/12 boots reach the level (one loading-screen stall, same rate as before: 2/15).
- WHY NO GAIN (bench_ft14, PS3_FTRACE=30:3, frame median 41.9 ms): main thread blocked per frame 8.1 ms on
  q4 (sc130@0x89AF60, ~22 waits/frame, mean 362 us), 1.7 sem 2, 1.6 usleep@0x89A0B0, 1.4 job-list usleep
  @0x1B8948, 1.0 usleep@0x19F2EC; plus ~2 ms spinning on the RSX ref (vm_read32 + ppu_rwatch_hit = the
  0x191AFC loop, not real work). During the q4 waits the two job-203 threads are 78% inside JOB CODE and the
  PM runs 92% of the time (work\ft_q4.py <trace>): the interrupts were not on the critical path,
  job 203's own computation is. Profile (bench_prof14): job-203 threads job code 44%, runtime/dispatch
  19-20%, PM 7-9%; main thread flat (top lifted function 3.2%), ~25 ms of own work per frame.
- usleep is precise below 1 ms (QPC spin + SwitchToThread, sys_timer.c): the usleep waits are real waits.
- work\prof_top.py <prof> <map> <tid> [n]: top symbols of one thread.
- So 30 FPS standing (33 ms) needs BOTH: job 203 ~2x faster (q4 + job-list waits ~9.5 ms -> ~5) AND the
  main thread's lifted PPU code ~15-20% faster (no hotspot: per-access cost of vm_read/write_inl --
  span compare, inject+0x2008 compare, coherency bitmap per store, ctx->gpr reloads since clang-cl has no
  strict aliasing). Options: PPU lifter register caching (locals for GPRs within a function, write-back
  at calls/exits) = general gain for every PPU thread, also needed for the Steam Deck; SSA lift / HLE of
  job 203's hot functions (0x10900, 0x10660, 0x11458, 0x5758, 0x4E4C).

## PPU register cache + cheaper inline stores (23 Oct, night): main-thread PPU code -20% per frame
- `ps3recomp\tools\ppu_regcache.py` (also `ppu_lifter.py --regcache`): per lifted function, ctx->gpr[N],
  ctx->cr, ctx->xer, ctx->ctr become C locals (_gN, _crl, _xerl, _ctrl), loaded at entry; a forward
  "written since last sync" dataflow over the function's lines (labels/gotos/returns) stores back only
  what may be dirty before each statement that hands ctx out (lifted call + DRAIN_TRAMPOLINE,
  ps3_indirect_call, lv2_syscall, ps3_hle_call, the CTR switch, mtfsf/mtfsb) and before every return;
  everything used is reloaded after a call (clang drops dead reloads). Any other `ctx` use = function
  kept as is (only 4754 register-less stubs in PAIN; 26531 converted). Applied to work\recompiled
  (originals in work\recompiled_orig; re-run `ppu_regcache.py --dir work\recompiled_orig work\recompiled`
  after a relift, or relift with --regcache). Alone: main-thread PPU code ~25.8 -> ~24.3 ms/frame.
- Inline store check (ppu_lifter.py template + work\recompiled\ppu_recomp.h): one span compare + one bit
  of the reservation bitmap, now exported as g_spu_coh_bitmap[] (link-time address). Dropped from the fast
  path: the gcm ref word compare (only its READ is hooked), the g_barrier_sync_watch window (SPU_ATOM_EA
  now zeroes g_vm_st_span instead, so every store goes out of line while it is armed), g_spu_coh_armed
  (the bitmap is all zero until the first reservation).
- Results (bench_prof16 vs prof14): main thread PPU code ~25.8 -> ~20.5 ms/frame, thread busy 70% -> 62%.
  Heavy phase 24.8/25.9/24.1 FPS at 18.6/16.7/14.4M verts (before 22.3-24.5 at similar counts): small FPS
  gain, because the main thread now WAITS more: bench_ft16 frame median 40.0 ms, blocked 16.9 ms/frame
  (q4 = job 203 7.9 ms, sem 2 = render-thread hand-off 4.4 ms (was 1.7), job-list usleep 2.0 ms).
  Captures 0 px vs bench_fph1 (rc1, rc2); 9/9 autorun boots + 1 title/menu boot OK.
- Critical path now: job 203 (SPU, ~75% busy in job code during the q4 waits) and the render thread
  (guest thread 17, semaphore 2), then the main thread's own ~23 ms.

## Job 203 code (23 Oct, night): FP helpers ~-9% of its job-code time; promotion to locals is a LOSS
- Per-op cost now (spu_opcost, bench_prof19): shufb 19%, ls_read128 18%, fma 9% (was 12.5), ls_write128
  5.6%, selb 4%, fa 2.8%, fcgt 2.7%; cflts gone from the top (was 2.8% at 3 samples per site).
- spu_helpers.h (SPU_FAST_FLOAT): (1) the cold exact path is now spu__ff_exact_v, __vectorcall on __m128i,
  __attribute__((const)): with u128 in/out the Win64 ABI went through memory and clang merged fast and slow
  results through a stack slot = a store + reload on every fast fa/fm/fma. (2) spu_cflts: when 2^scale is a
  normal float, x*2^scale (exact; DAZ zeroes denormals) + cvttps2dq, positive overflow lanes (float bits
  > 0x4EFFFFFF: >= 2^31, Inf, exponent-255 "NaN") flipped 0x80000000 -> 0x7FFFFFFF; 4 ops instead of the
  256-bit double path. work\tests\test_spu_ff.c extended with cflts (10 scales incl. 0/46/255): 5M x 7 ops,
  0 diff. Hot function 0x10900: 8880 -> 7536 bytes.
- Job-203 job code per frame (samples% / FPS): 1.82-1.85 -> 1.68-1.69 (~-9%). Heavy views ~23.5-25 FPS,
  i.e. within noise: the main thread's q4 waits shrink less than the job code (PM + dispatch ~26% of the
  thread are unchanged). Capture 0 px vs bench_fph1.
- Tried and reverted:
  * work\spu_regpromote.py on all of job 203: job code 1.82 -> 2.08 per frame (+14%, WORSE); on the hot
    barrier-free loops only (new 3rd arg: function list 00010900,00010660,00005758): 0x10900 8.6% -> 11.0%
    of the thread, 0x10660 3.3 -> 4.6% (WORSE). u128 locals spill worse than ctx->gpr memory.
  * Job modules indexing ctx->ls_store directly (provably not aliasing ctx->gpr; no ls pointer load):
    LS stores became `vmovdqu x, 0x800(ctx,addr)` but no measurable change; clang still does not keep
    SPU registers in host registers across the loop (mixed u128 / _u32[0] accesses block promotion).
  * SPURS_EXTRA_SPUS=SecondSpurs:1 (3rd job-203 lane): 21.5-25.9 FPS, no gain (each q4 wait is a short
    batch: latency of the job code, not lane count).
- One new failure in ~26 boots since the PPU regcache/store-check change (bench_prof20 first attempt):
  "[ppu] FATAL: stuck calling 0xEE2CE046" on guest thread 2 during level load (garbage function pointer,
  never seen in the 289 earlier runs). Not reproduced since (25 OK). Suspects: PPU regcache, the
  simplified inline store check, or the (now reverted) ls_store change. Watch for it; if it recurs, A/B
  with work\recompiled_orig.
- What is left for job 203 is structural: shufb + LS load/store byte swaps (~42% of its code) come from
  storing LS big-endian and registers word-swapped; the dispatch/PM part (~26% of the thread) from the WWS
  call model. A further 2x needs either an LS layout in register byte order (runtime-wide change: DMA,
  channels, every LS accessor) or a native reimplementation of the geometry job.

## Job 203 native kernels + who really sets the frame (23 Oct, night)
- work\JOB203_ANALYSIS.md (subagent, static analysis of the original image work\jobmods3\..., disassembly
  via spu_disasm.py): job 203 = **Edge Geometry** (decompress, blend shapes, skinning, cull + compact,
  compress, ring/atomic output allocation, RSX command holes) driven by a PAIN-specific command-list
  interpreter (0x5648, 45 opcodes). ~2800 jobs per frame (~73k/s), ~4.4 KB PUT each.
- port\spu_jobs2\j203_native.c (+ work\j203_hooks.py, which rebuilds the job source from
  work\jobs_orig\e11b00_directxfer.c; added to PAIN_JOBMOD_SOURCES in port\CMakeLists.txt):
  * loop fast-forward hooks (all iterations but the last done natively, the lifted body runs the last one,
    so the registers it leaves are exact): 0x7D9C identity remap table, 0x4E4C main's state clear;
  * whole-kernel hooks for leaves called from GCC code (only r0/r1/r3/r80-r127 visible to the caller):
    0x11300 F32 stream writer (net effect = copy 4*ncomp bytes per vertex through the u16 remap),
    0xBCC0 index expansion (tri -> i0,i1,i2,i0, ceil(n/8) groups);
  * 0x5758 interpreter operand fetch: r82/r83 = two 16-byte reads instead of 16 lqx/rotqby/shufb, used
    only while r85..r108 equal a set already confirmed against the literal ops.
  * NOT done: 0xBD40 (F32 gather): in the common case (xyz, stride 12) the phases whose components fit in
    one source quadword pad the 4th float from STALE registers of the previous phase (kernel kept lifted).
  * SPU_J203_NATIVE=0 disables; SPU_J203_AB=<n> runs every n-th call also with the literal SPU ops on two
    context clones (kernels: the lifted kernel itself, driven until it returns to r0) and compares GPRs +
    the whole LS. ~135k checks, 0 mismatch. Captures identical (0 B / 222 B animated vs bench_fph1).
- Effect: job-203 threads 61% -> 48% busy, job code 37% -> 26% of the thread. Heavy-view FPS UNCHANGED
  (cmp_on/cmp_off 2x each: 22-28 FPS both; ftc_on/off timelines 32.6 / 31.7 ms median). The main thread's
  q4 + job-list waits shrank (7.9+2.0 -> 6.6+0.1 ms) but its semaphore-2 wait grew by as much (4.4 -> 8.6).
  Kept anyway (less CPU, Steam Deck), default on.
- WHO FEEDS QUEUE 4 (SPU_EVT_STATS=1, lv2_register.c spu_deliver_user_event): a SPURS TASK on MainSpurs,
  image 269686199 (generated_spu\spu_01315b73...), pc 0xC760: a GETLLAR/PUTLLC update of a queue line
  followed by r81 x send_event (0x24318) = the SPU side of a SPURS/LF queue the PPU pops from (port 0,
  ~500 events/s = the ~20 main-thread waits per frame). Its code costs ~0 samples: a relay. The main
  thread wakes ~6 us (median) after a job-203 span ends; waits are 100 us-1 ms (median 230 us).
- Render thread (guest 17 "sdu_graphics_loop") shows no syscall spans and no PPU-code samples: it waits
  through something PS3_FTRACE does not trace (HLE lwcond/lwmutex/event-flag path, guess).
- Conclusion: the frame is a chain of short synchronisations (main <-> relay task <-> job 203 <-> render
  thread), not job-203 throughput. NEXT: trace the remaining waits (HLE waits of thread 17, the relay
  task's input, SPURS kernel/task wake latency) to get the real critical path before optimising further.
  Main thread's own work ~21 ms/frame (busy 58%) is the other half.
- Also: mfc_for() caches the engine in spu_context (mfc_eng_cache/gen): 1.36% -> 0.67% of a job thread.

## The vblank beat was the hidden frame stretcher (24 Oct): heavy frames 47.3 -> 41.7 ms
- PS3_FTRACE extended (ps3_ftrace.h): kind 15 HLE import >= MIN_US (who=tid, a=NID, b=lr);
  16 SIGNAL instants (wake-ups: post/set/send/signal/unlock syscalls, HLE imports named like that,
  SPU user events who=0x10000|spu, a=queue, b=LS pc); 17 OBJ (a = syscall<<24 | lr, b = object id
  r3, at the end of traced waits/signals and of EVERY sema-wait/mutex-lock acquire); 18 GCM_CB
  (vblank=1/flip=2 handler delivered, who = guest tid of the pumping thread, b = vblank count).
  New scripts: work\ft_chain.py (who wakes whom, signal->wake latency), ft_frame.py (one frame's
  waits vs job-row occupancy), ft_frames.py (heavy-frame mean split: main run / q4 / sem2 / other),
  ft_obj.py (object ids of a wait site and their signallers).
- Queue 4 (main @0x89AF60, ~25 waits/frame): ended by the SPURS task pc 0xC760 with ~10 us latency;
  during those waits SecondSpurs' 2 lanes are 100% busy (job code ~80%, PM/dispatch ~20%) -> job 203
  THROUGHPUT, ~8 ms/frame. The render thread (17) is idle all window -- not on the path.
- SEMAPHORE 2 IS THE GAME'S 30 FPS LIMITER: posted by the VBLANK HANDLER (opd 0xBC1DD8 -> 0x198A50:
  count++, post when count >= interval(obj+4)+1 = 2; also flags count>2 = a missed frame), taken and
  count reset to 0 by func_001988B0 (render submit, main thread, lr 0x191BDC). So frames are paced
  to >= 2 handler CALLS since the last frame start.
- Bug: the vblank ticks came from port\main.cpp frame_clock, the same thread as the FIFO drain (and on
  a GetTickCount64 16 ms grid). A drain of several to ~30 ms held the beat back, the missed ticks then
  fired in a burst, and GCM_PENDING is ONE bit -> a burst = ONE handler call (trace: count #1925 ->
  #1930 delivered as a single call 40 ms later). The main thread waited ~9 ms/heavy frame for vblanks
  that had already happened.
- !! OPEN: with VBLANK_THREAD=1 the TITLE -> MENU -> LEVEL path breaks (bench -Menu: main menu reached,
  level module never starts within ~170 s; same run with VBLANK_THREAD=0 starts it). Autorun boots fine
  (3/3). So VBLANK_THREAD is now OPT-IN (default off); s_vblank_owed stays on (the passing -Menu run
  had it). Suspects: menu logic/pad timing vs exact 59.94 Hz or the time-critical thread, or the menu
  waiting on something delivered by the old frame_clock vblank (flip/vblank ordering). Diagnose with a
  -Menu run + PS3_FTRACE, then make it default again.
- Fix: (1) port\main.cpp vblank_clock thread (VBLANK_THREAD=1 enables), 59.94 Hz on a high-resolution
  waitable timer, time-critical priority; frame_clock keeps the flip ticks/present/drain.
  (2) cellGcmSys.c s_vblank_owed: every tick is delivered as its own handler call (max 8 per pump;
  GCM_VBLANK_COALESCE=1 = old behaviour). Also GCM_FLIP_IMMEDIATE=1 (off): complete a flip as soon as
  the drain reaches it (cellGcmTickFlipIfReached at the 1 ms cadence) -- no measurable effect alone.
- Result (ft24 -> vb1, heavy frames >= 36 ms): frame 47.3 -> 41.7 ms, sem2 wait 9.0 -> 3.6 ms (and 0
  in most heavy frames now). Heavy-phase FPS 21-23 -> 23-25 at 18-20M verts. Light views now cap at
  29.97 FPS (true 59.94/2; before 31.25 from the 16 ms ticks). Capture 0 px vs bench_fph1.
- WHY EARLIER SPEED-UPS WERE INVISIBLE: with the late beat, a frame snapped to the next delivered
  vblank pair; shaving 40 -> 36 ms changed nothing. Now a heavy frame = its real work, so every ms
  counts. What is left in a heavy frame (vb1): main thread's own run ~26 ms, q4 (job 203 throughput)
  ~8 ms, other waits ~4 ms (usleep @0x89A0B0 job-list poll, @0x19F2EC) -> need ~8 ms off for 30 FPS.

## Vblank delivery, measurement method, stack fast path (24 Oct, evening 2)
- The bench -Menu failures were NOT the vblank thread: VBLANK_THREAD=0 fails the same way (screenshots,
  work\shot.ps1: the game sits on "APPUIE SUR LA TOUCHE START" after 'LOAD complete', START presses are
  read but ignored). bench.ps1 now sends one more START after the save loads and holds START/CROSS
  12 polls; still fails -> the -Menu driver is broken, the game is fine with autorun. VBLANK_THREAD is
  back ON by default. The menu path itself is untested this session.
- VBLANK_DELIVER (default on, port\main.cpp vblank_clock): the vblank thread runs ppu_gcm_pump() itself
  right after the tick (ppu_guest_call supports host threads; the pump serializes). Without it, a light
  frame's 2nd vblank reached the handler 5-7 ms late whenever the main thread slept on the limiter (only
  the mixer/timer threads pumped) -> 35-40% of light frames took 37-40 ms instead of 33.3.
  A/B is noisy; level-anchored runs show fewer missed frames with it.
- PS3_FTRACE=L<s>:<secs>:<path>: window starts <s> after the "[mark] level frame" line (ps3_ft_mark in
  rsx_d3d12_backend.c) -> runs compare (two identical runs: 35.3/35.8 ms mean frame, 60/64 frames
  > 34 ms of ~225). Use `-Seconds 12` with `L2:8`. ft_frames.py now cuts frames at the main thread's
  semaphore-2 acquires (the game's frame start); it prints "frames > 34 ms" = missed 30 FPS.
- PS3_FT_REF_WAIT (kind 19) + work\ft_refwait.py: the main thread spins on the GCM ref register
  (func_0019199C 0x191AFC, no sleep) until the RSX catches up; the lifted loop now calls
  pain_ref_wait() (port\main.cpp, hand edit in work\recompiled\ppu_recomp_002.cpp). ~2 ms/frame on
  average but 15-17 ms in the heaviest frames: THOSE are RSX-drain bound (frame_clock thread).
- SPURS_EXTRA_SPUS=SecondSpurs:1 re-tested with level-anchored traces: no gain (q4 10.5 vs 9.8 ms).
  The single global lock-line spinlock (spu_coherency.c) is ~0.5% of the job threads: not it either.
- The game's code is partly -O0 style (args stored to the stack and reloaded; func_0092A3F8 = a u16 max,
  3% of the main thread). work\ppu_stackfast.py rewrote the 903k r1-relative vm_read/vm_write of
  work\recompiled to vm_stk_r*/w* (ppu_recomp.h: plain memcpy+bswap, no range test, no SPU coherency
  bitmap probe; PPU_NO_STACK_DIRECT reverts). The regcache-only sources are in work\recompiled_rc.
  Main-thread run -5..-9% on comparable runs; capture 126 px (animation) vs bench_fph1.
- RSX FIFO fast path (cellGcmSys.c, GCM_FIFO_FAST, default on; =0 old loop, =2 no bulk VP path): the
  frame_clock thread spent ~56% of its busy time decoding the FIFO (gcm_rsx_process_fifo_unlocked 15.7%
  + rsx_process_method 14.9% of samples, bench_prof27). GCM_METHOD_HIST: the stream is dominated by
  NV4097_SET_TRANSFORM_PROGRAM (0x0B80..0x0BFC, a vertex program upload with nearly every draw, ~4M
  words/s) + DRAW_INDEX_ARRAY/BEGIN_END (~3000 draws/frame). Subchannel-0 runs now read the words
  straight from guest memory (one gcm_io2ea per run, contiguity checked) and skip the per-word
  diagnostic hooks while none is armed; VP runs go to rsx_vp_words() (rsx_commands.c) in one call
  instead of walking rsx_process_method's if-chain. GET_REPORT body factored into gcm_get_report().
  Level-anchored runs: frames > 34 ms 60/64 -> 48/49 (of ~190-226), main run 20.2 -> ~17.7 ms mean.
  Capture: ~400 px vs the old loop, ALL on the animated characters (pose/phase; scenery identical,
  work\pngdiffshow.py side-by-side) -- timing, not rendering. The few heaviest frames still show 20-30 ms
  of ref spin (RSX-bound).
- Profile (bench_prof26): main thread 52% PPU code, flat (top function 3%); job-203 threads 63% busy:
  job code 33%, SPU runtime/dispatch 18%, PM 8% -> ~40% overhead on top of the job code; culling
  kernels 0x10900+0x10660 = 39% of the job code.

## Third session (night 24 -> 25 Oct): heavy standing view 24.5 -> ~27.5-28 FPS, everything else at 30
- work\ppu_fpfast.py: the -O0 functions copy r1 to r31 (`_g31 = _g1 | _g1;`) and address their frame
  through r31; 8273 such accesses in 345 functions -> vm_stk_*. Rule per function: one setup, other r31
  writes only ctx reloads / epilogue restores, rewrite after the setup and not between a restore and the
  next label, skip if a goto before the setup targets a label after it.
- ThinLTO (port/CMakeLists.txt PAIN_PPU_LTO, ON; /mllvm:-import-instr-limit=400, -inline-threshold=600,
  /lldltocache): main-thread work -25% in the level-anchored window. Full build ~3-4 min, relink with a
  warm cache seconds. NOTE the lld .map of an LTO link misattributes some samples (hot code shows under a
  neighbouring symbol): profile a -DPAIN_PPU_LTO=OFF build to aim precisely.
- RSX_SHADER_CACHE (rsx_d3d12_backend.c rsx_d3dcompile_cached, #define D3DCompile): D3DCompile output on
  disk (work\shadercache, FNV-1a of HLSL + entry/target/flags). Each PSO miss (decompile + D3DCompile on
  the replay thread) held the RSX drain 30-40 ms: the "everybody idle" 45-75 ms stalls (ft_stalls.py)
  were these. Warm cache: 109 load-time misses in 0.18 s instead of 1.88 s, none in game.
- MEASUREMENT TRAP: bench.ps1 taps CROSS through the loading screen; a tap landing as the level appears
  fires the slingshot and the window measures Jarvis' flight (verts 22M -> 6-12M per 20 frames). The
  "3 missed frames" runs before the shader cache were partly flight. With the warm cache the level shows
  earlier and the window lands in the standing heavy view (22M verts): THAT is the reference now.
- Heavy view (standing): frame 38.6 ms (main run 27, q4 6.6, usleeps 5) -> with SPURS_EXTRA_SPUS=
  SecondSpurs:1 (now a PAIN default in main.cpp) 35.1-35.5 ms (main run 22.3, q4 7.1, usleeps 4.3, no
  ref spin). The two job-203 lanes were 90% busy there; a 4th lane = 3 lanes (the job chain runs 3 PMs at
  once). During q4 waits the 3 lanes are 100% busy (job code 81%, PM 19%): job-203 throughput.
- pain_thread_place (main.cpp, PAIN_PLACE): ideal processors on distinct physical cores for main PPU,
  SecondSpurs lanes, frame_clock, replay, MainSpurs lanes. No measurable gain; runs look less scattered.
- Native helpers (work\pain_natives.py): func_0092A3F8 = min of two u16 (not max), func_004F2B04 = handle
  check `v <= min(p->u16[0x12], p->u16[0x14..0x1E])` with p = *(u32*)(obj+4) + sync, func_0092A480 =
  wrapper (assert obj, then the check). ~345k checks per frame from the loop in func_004F3C28 (frame loop
  -> func_0018FBE4 -> 004F3C28). Native versions: no measurable change -> memory bound, keep for clarity.
- SPURS_IDLE_MAX=0 re-tested: much worse (idle PMs spin, 60-80 ms frames).
- pain_prof.cpp: unwind after ResumeThread (a thread suspended inside exception dispatch holds the
  function-table lock; the profiler hung on it and never wrote prof.txt). bench.ps1: -Exe <path>, waits
  60 s for '[prof] wrote'.
- New tools: ft_stalls.py (long ref spins + who was busy), ft_refwait.py, shot_at_level.ps1 (screen shot
  N s after the level appears), pngdiffshow.py (side-by-side + diff mask), pain_natives.py, ppu_fpfast.py.

## Fourth session (25 Oct): job-203 kernel loops native (exact), SPURS task thread pool -> heavy 35.2 -> 34.1 ms
- Kernel 0x10440 (Edge cull) native at the LOOP level (port\spu_jobs2\j203_native.c l10660_nat/l10900_nat,
  hooks inserted by work\j203_hooks.py): the lifted setup still computes the matrix columns/masks, the
  native loops read them from the registers and use the same spu_helpers ops lane-wise (SoA, 4 vertices
  / 4 triangles per group). Decoded with new tools: work\spu_live.py (register liveness over the
  disassembly), work\spu_slice.py (expression trees across pipeline stages), work\spu_emu.py (byte-exact
  SPU interpreter, symbolic labels for lane mapping). k10440.dis = the kernel's disassembly.
  * transform: record = [rw*c3 - 1/64, c2*rw - 1/64, (-|cw| > c1), (c1 > |cw|)], cw/c1/c2/c3 = fma chains,
    rw = fma(e, 1-e*cw, e), e = fi(cw, frest(|cw|)). 4-stage pipeline: the first 4 iterations store garbage
    64 B at r8 + 2*N16 (past the output) -- not reproduced, never read.
  * cull A: edges/eps/cross, bbox via fcgt/selb, cflts(172) sample test, byte flags via the r32/r40/r28/r7
    patterns. EVERY lane (kept or not, padding lanes too) is stored at the next free slot as a merged
    quadword (even slot [T, acc] then acc=T; odd [acc, T]; acc starts as triangle 0) -- this IS observable:
    the compaction tail's vertex-marking pass reads the quadword holding slot `kept`. r24/r41 advance on
    ALL four lanes (the tail reads them). Reproduced exactly.
  * SPU_J203_AB=<n> now also runs both loop hooks: rest of the kernel on two clones, lifted vs native,
    compares r0/r1/r3/r80+ and the whole LS minus the transform's warm-up garbage: 214k checks, 0 diff.
  * Effect: the two loops 20% -> 9.5% of the job-203 threads (2x). Heavy-view frame UNCHANGED.
- WHAT Q4 REALLY WAITS FOR: not job 203. Event queue 4 is fed by the Havok SPURS TASK (image 269686199,
  MainSpurs taskset), which processes the Havok jobs the main thread pushes (func_0089AA7C loop). The
  runtime ran each task dispatch on a NEW host thread (spu_workload.c CreateThread, 256 MB stack, detached).
  SPU_TASK_POOL (default on): persistent pool workers, a dispatch wakes an idle worker or creates one when
  none is idle (same concurrency, no starvation). q4 7.2 -> 6.2 ms, heavy frame 35.2 -> 34.1, missed frames
  ~165 -> ~100 of 234. Each Havok task then runs ~2.3 ms of real (lifted) work; its busy time is ~37% SPU
  runtime: spu_task_launch_check took the slow path on every step for taskset tasks (host_depth outside a
  PM) -> inline pre-filter on the registered stack-reset pcs (g_spu_stack_reset_pc): q4 6.2 -> 6.1.
- Tried, measured, reverted/off: SPURS_EXTRA_SPUS=SecondSpurs:2/3 (4/5 lanes now really run after the
  SPURS_EXTRA_PRIO fix -- extra lanes borrow a guest lane's priority -- but no gain); SPURS_LR_KICK=1 (a PPU
  store breaking an SPU reservation resets every SPURS back-off and wakes the coordinators: ThirdSpurs
  then polls 6x per wait, frame 35 -> 42 ms); ThirdSpurs was a red herring (runs in only 19% of q4 waits).
- Measurement: work\bench_heavy.ps1 -Name x [-Runs 2] [-Env @{}] keeps only runs that stay in the heavy
  standing view (verts > 20M on PERF lines 2-4; a CROSS tap at level start fires the slingshot).
- Profile tip: SPU sources are not in the ThinLTO set, so job/task symbols are reliable in the LTO build;
  only lifted PPU functions can be misattributed. port\build_nolto = a non-LTO build for PPU profiling.

## ROADMAP (user, 23 Oct)
1. 30 FPS WITHOUT DROPS in game (heaviest views first; WWS job manager analysis in work\WWS_HLE_ANALYSIS.md).
2. Then the texture/rendering issues (pink Jarvis, white artifacts on debris/rooftops), plus an INTERNAL
   RESOLUTION SCALE (user wants it, RPCS3-style: render 1440p/4K, downsample to the window): scale the
   offscreen RTs and per-zeta depth buffers, viewports/scissors and RT-to-texture copies; watch the effects
   that assume native pixel sizes (shadow-map sampling, the depth read back as Y16_X16 in the final pass,
   blur/post kernels with texel-size constants, point-sampled screen-space reads). Keep a per-RT opt-out.
3. General optimisation pass BEFORE any 60 FPS work, with a STEAM DECK target (Zen 2, 4C/8T @ 2.4-3.5 GHz,
   AVX2 OK; SteamOS runs the Windows build through Proton, D3D12 -> vkd3d-proton). Our thread count
   (6 SPU workers + PPU threads + RSX walker + 3 vertex workers + D3D replay) exceeds its 8 threads, and the
   heavy views are ~22-24 FPS on a 5700X3D -> needs roughly 2-3x less CPU per frame. Also check
   RSX_VF_THREADS / worker counts scale down with the core count.
4. Later: 60 FPS -- either a real unlock (flip interval 1 + fixing the game's 30 Hz timestep, needs ~2x
   more emulation speed) or frame interpolation (driver AFMF / Lossless Scaling to evaluate, then FSR3
   frame interpolation in the D3D12 backend; no game motion vectors -> optical flow or camera-matrix
   reconstruction).

## Diagnostics cheat sheet (env vars)
`PAIN_PEEK="addr,len,secs;addr,len"`, `PAIN_CORO_LOG=1`, `PAIN_FP_WHITE=1`, `PAIN_FP_EXPR=<hlsl>`, `RSX_CAP=frame:count:stride`,
`CELLMARK_DUMP*`, `PS3_HLE_TOP=10`, `HLE_BT_EVERY=n`, `SPU_DMATRACE=<image id>`, `SPU_ATOM_EA=<hex>`, `SPU_MBOXTRACE=1`,
`SPU_PCSAMPLE=<s>`, `PAD_FILE=work\pad.txt` (+ `work\live.ps1`, `work\run_tutorial.ps1`).
Also visible: title/menu background (2560x720 surface at 0x790000) is black in the port but drawn in RPCS3.
- SPU_TASK_LS_CACHE (default on, spu_workload.c): a non-persistent task dispatch copies a cached template LS (zeroed + ELF loaded on first dispatch) instead of calloc + ELF load: q4 6.1 -> 6.0 ms, missed frames ~100 -> 90-93 of 234, frame 34.0 ms.
- Taskset exit lock (spu_workload.c ts_lock): SRW lock instead of the Exchange/Sleep(0) spin. Neutral (34.0-34.3 ms).
- **POISON-DMA scan gated** (spu_dma.h, `SPU_POISON_DMA=1` re-arms it): a leftover detector scanned EVERY SPU PUT
  payload word by word for 0xC708C708 -- 53% of mfc_do_transfer samples on the job-203 lanes (vertex output PUTs).
  A/B on the same exe, alternating: 40.2/38.7 ms off vs 40.7/40.5 ms on (~1 ms). Absolute numbers are polluted:
  Le Comptoir (Electron, D:\LeComptoir) was running during these runs (~1.75 cores + GPU) and every config sat at
  ~39-41 ms (main run 26-28 ms instead of 22). Re-measured on an idle machine: off 34.2/33.8 ms (114/83 missed),
  on 34.0/34.1 ms (108/112) -> NO frame gain (the 1 ms was load noise). Kept off: less SPU-lane CPU, no effect.
- Where the heavy frame's "other" goes (ft trace, kind 2 = usleep): poll loops on the main thread, lr 0x1B8948
  (func_001B8924 `while (!func_004F3B00(obj+0x1F04)) usleep(80)`, 2.1 ms/frame), 0x89A0B0 (1.55), 0x19F2EC (1.0);
  all end when job-203 work ends. func_0092A480 (the native handle check, 345k calls) is still 15% of the main
  thread = the spin form of the same wait. So ~16 ms of the 34 ms frame is the main thread waiting on SPU work
  (job 203 + Havok q4); the job-203 lanes are ~70% busy on average, 100% during the waits.
- Job-203 lane split (PAIN_PROF_DEPTH=6, work stage = callee of func_00005758): kernel 9E98 10% (native loops),
  DMA stages 85FC/84A8 8.7% (memcpy + lockline lock + coh notify on PUTs), 9FC8 5.3% (157F8/15420), BB40 4.5%
  (12C58), 6418 4.2% (k11300), B778 3.9% (BE20), PM calls 4%. Runtime: spu_indirect_branch 2.6% (45% on the TLS
  memo-table load), mfc ~6%, wrch/rdch 2.4%. No single hotspot left: next gains are 1% each.
- 60 FPS test (`VBLANK_HZ=119.88`, port/main.cpp, default stays 59.94): the limiter then posts semaphore 2 at
  ~60 Hz and the light (flight) view runs 57-60 FPS -- but the game LOGIC runs 2x fast (seen on screen by the
  user). The game steps per frame: a real 60 is not possible this way -> frame interpolation.
- MAIN MENU (25 Oct, `work\menu_shot.ps1 -Name x -Cap`: boots without autorun to the main menu, screenshot +
  rsxcap; the backbuffer of the capture is the reliable image, the screen grab shows whatever window is on top):
  * padlocks on UN JOUEUR / MULTIJOUEUR / EN LIGNE / SALLE DES TROPHEES, none on PARCOURS CRASH / EXTRAS /
    JUKEBOX = the game's own progression (fresh save: tutorial first). Save NPUA80073PAINSAVE loads and was
    written before (23 Oct) -> should unlock once the tutorial is completed (not verified yet).
  * the missing DLC ids the menu probes: edats/Playground1-24, Day2-12, Museum, PAINBall_2P/_NP, Mime, TheHoff,
    SpaceMonkey, KatoSan, KennethGQ... (later PSN DLC, not on this disc); the disc's edats/*.EDAT are 16-byte
    content-id markers (PAIN000000000000 = base game, PAINAMUSEMENTPRK, PAIN0MOVIELOT000, ...).
  * black background: op000 resolves two 2560x720 surfaces (0x790000 ARGB + 0x1690000), the 2x-MSAA scene
    buffers the levels also composite from -- both all zero: the menu's 3D backdrop pass is never submitted
    (all 107 draws of the frame go to the display buffer = UI only). Cause not found yet.
  * FIXED: the black backdrop was `SCREEN_AS_TEX` (rsx_d3d12_backend.c, default on): every 1280x720 sampler
    source was replaced by the frame copy. PAIN's title/menu paper is a 1280x720 DXT1 (LN) at 0xC3B9B800
    (dumped with PAIN_DUMP and decoded: intact). DXT formats are now never substituted. Levels never hit the
    substitution (0 [SCREENTEX] lines in a level run).

## Colours / lighting (25 Oct, afternoon) -- in-game image now matches the console reference
- **CMP vertex normals** (rsx_vertex_fetch.c): CELL_GCM_VERTEX_CMP (type 6, one BE word: x/y signed 11 bits,
  z signed 10) was not decoded -- read as a float it gave NaN/huge normals. PAIN's buildings carry their
  normals that way (a4, size 1): N.L collapsed, every wall was lit by the ambient term only = dark,
  brown, flat "cel shading" look, and the WHITE ARTIFACTS on the ground (rubble) were the same NaNs.
  Decoded in both the per-vertex and the batch fetch (x,y /1023, z /511, w 1). The PINK JARVIS is gone too.
- **Sky fogged beige** (final pass fp 0x02E66001): it linearises depth from the zeta read as Y16_X16 (0x95)
  and fogs from 150 to 2650 units. On RSX that format over D24S8 gives X = the LOW halfword (depth's low
  byte + stencil) which never exceeds 0xFF00 -> the console never shows that fog; our R24 view gave the
  real depth (sky 1.0 -> 66% fog). The 0x95 zeta view now has X = 0, Y = depth (`ZTEX_Y16X16_RAW=1` reverts).
- Shadow mask (0xF10000, fp 0x02E42001): GEQUAL compare + PCF, RSX_SHADOW_EPS 1e-3 still leaves acne
  streaks on some facades (0.05 removes most); hidden in the final image now that N.L works. Open.
- sRGB output bit (SET_SHADER_PACKER, cmask 0x100) is set on EVERY draw, menu included, and the menu
  matches the reference unencoded -> leave SRGB_OUT off (=1 washes everything out, double encoding).
- Tools: `PAIN_FP_EXPR=ID` (flat colour per fragment program + [FPID] log; work\..\fpid.py-style lookup),
  `PAIN_FP_EXPR=<expr>` with `FP_TEX_FP=<fp>` (expr <= ~200 chars; textures are rsx_texN in most programs),
  rsxcap CLEAR lines now carry z=/s=, `work\menu_shot.ps1`, PAIN_DUMP + a DXT1 decoder for textures.
- Perf after these fixes NOT re-measured on an idle machine (Le Comptoir was running: 36.8 ms, polluted).

## Internal resolution + settings overlay (25 Oct, evening)
- `PAIN_RES_SCALE=1..4` or `res_scale=` in `work\repain_settings.ini` (rsx_d3d12_backend.c, s_rs): swap chain,
  every target up to 2x the display (rs_factor) and their depth buffers are created at scale x guest size
  (OffRT.pw/ph = physical, w/h stay the guest's for lookups); pass/draw viewports scaled; WPOS reads divide
  SV_POSITION back (`_rsx_wpos`, RSX_RES_SCALE define injected only into programs that read WPOS); the
  2048x2048 shadow map keeps its size; DXGI stretches the scaled swap chain to the window.
  * Scaled targets skip the CPU-initialised upload from guest memory. An earlier "keep it unscaled when guest
    memory is non-zero" rule left one target at 1280x720 next to a 2560x1440 shared depth buffer -> corrupt
    top-left quarter. Every screen-sized target is scaled now.
  * x2 heavy view: 26-29 FPS (PERF lines), clean in level and menu.
- Overlay (F1): GDI text in a DIB -> one BGRA texture -> blended quad before present (own root signature/PSO,
  descriptor SRV_HEAP_SIZE: slot 30 belonged to the texture cache's 1+slot SRVs and broke both the panel and
  the scene). Items: internal resolution (saved, next start), vsync (live), FPS counter (live). Keys go to
  the overlay while it is open (`g_pad_keyboard_blocked` in cellPad.c); Esc closes it instead of quitting.
- `work\postkey.ps1 -Keys F1,DOWN,...` posts keys to the bench instance's window (by class + live.pid, no focus).

## Frame interpolation (25 Oct, night) -- F1 "Interpolation 60 FPS" (setting interp=, PAIN_INTERP=0/1)
- rsx_d3d12_backend.c (s_fi): per real frame N, the backbuffer is copied to FI_CUR (N-1 kept in FI_PREV),
  compute passes build luma pyramids (1/4, 1/8, 1/16), symmetric block matching coarse to fine (motion AT THE
  MIDPOINT: prev(x - v/2) ~ cur(x + v/2), +-7 px at 1/16 with 5x5 windows, then +-2 refinements seeded by the
  best of 5 coarser vectors), a 3x3 median, and a full-res synthesis that picks per pixel the best of the 9
  neighbouring cell vectors or zero (3x3 colour error) -> the midpoint is presented, then N (fi_present_real,
  second command-list submission on the next buffer). Overlay drawn on both. Only frames with >= 500 draws
  (PAIN_FI_MIN_DRAWS): loading screens/menus/UI are not interpolated.
- Pacing: sync interval round(refresh/60) on both presents (120 Hz -> 2). With 2 swap buffers and DXGI's
  default 3-frame latency each Present blocked a vblank interval and the replay dropped to 17-24 real
  frames/s; now FRAME_COUNT 4 + FRAME_LATENCY_WAITABLE swap chain + SetMaximumFrameLatency(4): Present 0.2 ms,
  replay cycle 33-35 ms = the game's own rate (PAIN_FI_TIMING=1 prints the split). Adds ~1 frame of latency.
- The F1 FPS counter counts presents; it reads low while rsxcap captures (they stall the frame).
- Quality: standing view clean; flight (fast camera) much better with per-pixel selection; residual errors on
  thin text in motion and at screen borders (content entering the frame). PAIN_FI_INTERVAL=n (diagnostic).
- Seen 3x early on (before the min-draws gate): the loading screen lock-up (LWM-BLOCK tid=1 owner=4) and a
  replay stop after the level appeared; 8 runs since without either. Watch for it.

## Menus, language, mods (25 Oct, late)
- Main-menu locks = progression: save key `T_TUTORIAL` (SYS-DATA is a flat table of 20-byte entries: NUL-padded
  16-byte key + BE float; `work\save_set.py` lists/sets them). cellSaveData.c now has `g_savedata_file_hook`
  (after READ, before WRITE at offset 0); port/pain_prx.cpp sets T_TUTORIAL=1 there (PAIN_NO_UNLOCK=1 off).
  Single player, Multiplayer, Trophy room unlocked; Online stays locked (no PSN).
- Game language: F1 "Langue du jeu" -> lang= (0 auto, 1 en, 2 fr, 3 de, 4 es, 5 it) -> port/main.cpp sets
  PS3_LANG at start (cellSysutil). Verified: PS3_LANG=en gives the English menus. The overlay itself is
  translated in those 5 languages (Auto = Windows' UI language), live.
- Texture replacement: backend hashes each (re)uploaded texture (FNV-1a over guest bytes), asks
  `g_rsx_tex_replace`; port/pain_mods.cpp reads work\mods\textures.txt and decodes the PNG with WIC, fitted into a
  canvas of the original's aspect (centred, transparent margins, premultiplied bilinear). PAIN logo (title +
  main menu) = hash CCC00DF2 (512x256 DXT5) -> work\mods\repain_logo.png. `work\png_key.py` keys out a dark
  background (border flood fill, protect box, rim regrow) if a logo comes without alpha.
- Frame interpolation quality: `PAIN_FI_EVAL=1` (+ `work\fi_eval.ps1 -Fly`) synthesises the middle of (N-2, N) and
  measures it against the real N-1 (mean abs error vs plain blend vs repeat). Flight: 0.551 -> 0.485 of the
  blend's error with the full-resolution sub-pixel refinement pass (FI_MVR). Parameter tweaks: no effect.
  Bicubic final reads (PAIN_FI_P 14th value = 1) not better on that metric; default bilinear. `PAIN_FI_P` tunes.
- The loading-screen lock-up happened once with interpolation never active (0 [FI] lines): it is the known
  intermittent bug, not interpolation.
- Main menu "Online" entry: FrontEnd.uid (custom binary UI) -- 0x0050xxxx = reference into a table at 0x11b9c
  (offsets of strings AND nodes); MainMenuItems (node 0x9c44, type 0xa) and items (type 0xb, 0x174 bytes each,
  SinglePlayer 0xa394 .. Jukebox 0xac4c). Item +0x158 = next item, +0x168 = position. Unlinking Online + shifting
  positions changed the item->action mapping (START went to "Initialisation de réseau") but not the drawn list;
  the 8 at 0x9dac is not a child count. Not removed; original restored (work\FrontEnd.uid.orig = backup).
- DLC PAIN0SKIAREA0001 (UP9000-NPUA80073): `work\pkg_extract.py` (AES-CTR, public PS3 pkg key) -- the 100 KB pkg
  holds only licence tokens: edats/SkiArea.EDAT, SkiAreaFreePlay.EDAT, SkiAreaFreePlayFWE.EDAT,
  FWExplosivesPAINful.EDAT (real NPD EDATs, need the .rap). No SkiArea data on the disc, in CacheData.pak or in the
  EBOOT: the theme's files (Themes/SkiArea/...) come from the separate content pkg. Files in work\dlc (not versioned).

## 07.60 title update: decryption and gap to the disc build (25 Oct, late night)
Goal: run the last official update (07.60) instead of the disc's 03.43 -- the only way to the update themes
(Museum, PAINball, PlatLabs, Axe, SkiArea, MoveModes) and the update data (game\update_off\USRDIR, merged by
work\update_merge.py), which the 03.43 EBOOT misreads (theme list shrinks to PAINLABOS).

Decryption (no licence needed -- everything is NPDRM license type 3, content EP9000-BCES00548_00-PAIN000100000000):
- EBOOT: `tools\rpcs3\rpcs3.exe --no-gui --decrypt <EBOOT.BIN>` (free klic) -> `game\EBOOT_0760.ELF`.
- LevelScript.sprx: encrypted with the game's own klicensee, which the EBOOT hands to sceNpDrmIsAvailable.
  `work\find_klic.py` finds it in the decrypted EBOOT by checking every 16-byte value against the module's NPD
  dev_hash (CMAC(klic ^ NP_OMAC_KEY_2, npd[0:0x60])): C0A3B3641C2AD1EF23153A48A3E12FE7 (file offset 0x75000c).
  `work\decrypt_update_prx.py work/updates/x0760 game/prx760 <klic>` runs RPCS3 once per module (--decrypt takes
  one path; it asks for the KLIC on stdin) -> `game\prx760\<Theme>__<Mode>__<Level>.prx`, 159 modules, 34 MB
  (disc: 91). The DLC themes' scripts (SkiArea...) are in the update too; only their EDAT tokens are licensed.

Gap 03.43 -> 07.60 (`work\match_funcs.py`, branch/TOC/lis immediates masked):
- Different build: SDK 2.50 -> 3.40, entry 0xbb7a20 -> 0x72b880, .text 9.5 MB -> 6.0 MB (same -O0 style: r31
  frame accesses ~2 % of words in both), data 0xb80000 -> 0x700000. Every address changes.
- Only 33 % of the 03.43 functions (15 % of its code) reappear with an identical masked body: it is a fresh lift,
  not a patch of work\recompiled. The ppu_loader finds 9705 functions (03.43: 25505) -- check its discovery
  before trusting that count.
- Imports 418 -> 447: new cellCamera, libgem (Move), cellSysutilAvconfExt, sceNpCommerce2 (+2), cellNetCtl (+4),
  libad_core/libad_async/libad_billboard_util (in-game ads: no module in ps3recomp, need stubs that fail cleanly);
  cellResc dropped. cellGem/cellCamera/cellNetCtl/sceNpCommerce exist in ps3recomp\libs (coverage unchecked).
- SPU job modules embedded in the EBOOT (work\find_jobmods.py): 11 each, 6 identical (incl. 3b6e4ed16a69 = job 203
  with its j203_native.c fast paths), 5 new -> re-lift with work\lift_pain_jobmods.py.
- Port glue tied to 03.43 addresses, and where it lands in 07.60:
  - func_00011810 coroutine swap (pain_coro.cpp, postlift.py) -> identical at 0x11A50;
  - pain_natives.py helpers 0x92A3F8 / 0x4F2B04 / 0x92A480 -> identical at 0x5A8DE0 / 0x2282E4 / 0x5A8E68;
  - jt_split.txt inline jump tables: func_0091F78C -> identical at 0x5A554C (its targets to recompute),
    func_00056F18 changed (find again; the lifter's jump-table misses show up as unresolved branches);
  - render-loop ref wait (func_0019199C / 0x191AFC, hand edit in ppu_recomp_002.cpp -> pain_ref_wait) and the
    scheduler func_0023337C: changed, to find again (ref wait: the GCM ref-register spin).
  - the runtime patch (ps3recomp-pain.patch) and the D3D12 work are address-free; the lift post-passes
    (regcache, stackfast, fpfast) are generic tools to re-run.
- Level scripts: the 07.60 EBOOT goes with the 07.60 scripts only (exports and configs changed), so the
  tutorial PRX in port\prx is redone too (build_level_prx.py on game\prx760).
Plan: lift game\EBOOT_0760.ELF into a separate tree (work\recompiled760, port target alongside the 03.43 one),
stub libad_*, boot with PS3_BDVD_OVERLAY=../game/update_off/USRDIR, then port the address-bound pieces above.

## 07.60 build: lifted, boots to the theme select (25 Oct, around midnight)
Separate build next to the disc one (the 03.43 build is untouched): `port\build760`, configured with
`-DRECOMP_DIR=D:/PainRecomp/work/recompiled760 -DPORT_SPU_INPUTS=D:/PainRecomp/game/EBOOT_0760.ELF
-DPAIN_GAME_VERSION=0760 -DPAIN_PPU_LTO=OFF` (same toolchain file). Run: `port\build760\PainRecomp.exe
game\EBOOT_0760.ELF` from `work\` (`work\menu_shot.ps1 -Ver 0760`). Reached: update check, network notice,
save notice, news page ("Les chutes du mal", free Hurt Falls), main menu, theme select with 8 themes
(incl. the update ones), challenge select. Not tried yet: entering a level (only the 07.60 tutorial is lifted).

Rebuild the lift (not committed, 149 MB, ~2 min):
1. `python tools/ppu_loader.py ../game/EBOOT_0760.ELF -o ../work/loader760` (from ps3recomp\)
2. `python tools/ppu_lifter.py ../game/EBOOT_0760.ELF --functions ../work/loader760/EBOOT.functions.json
   --hle-stubs ../work/loader760/EBOOT.imports.json --code-end 0x5db674 --chunks 32 --regcache -o ../work/recompiled760`
   (boundary recovery splits 4479 merged functions; all 257 jump tables kept internal: no jt_split needed)
3. `python work/postlift.py work/recompiled760 func_00011A50`
4. Level scripts: `PAIN_PRX_SUBDIR=prx760 python work/build_level_prx.py ps3recomp game/prx760 port game/prx760_lifted <key|all>`
5. SPU job modules: `port\spu_jobs760` = the 6 modules shared with 03.43 (copied from spu_jobs2, image ids kept,
   j203 natives included) + the 5 new ones lifted with ps3recomp/tools/lift_jobmods.py (ids 220..224). The
   registry TU must keep its constructor (pain_jobmods_register_ctor): without it no job registers and the
   front end never draws.

Version-bound glue (`PAIN_0760`, set by CMake): pain_coro.cpp swaps func_00011A50 and reads the current
coroutine through TOC+0x39C (field 0 of a globals block); pain_prx.cpp loads game\prx760_lifted and hands the
game's klicensee to the EDAT reader at start (07.60 opens its free EDATs before calling sceNpDrmIsAvailable);
main.cpp sets PS3_BDVD_OVERLAY=../game/update760/USRDIR, PS3_BDVD_WRITES=../game/update760_install,
PS3_VFS_ROOT=../game/disc, PS3_CAMERA=0.

Runtime additions (ps3recomp patch): libs/network/sceAd.c (libad offline: the open fails, the game logs "Ad
System Error" and goes on); cellGameUpdate* in cellNetCtl.c (NO_UPDATE then FINISHED through the callback);
libs/system/cellSearch.c (empty media library: 07.60 waits for INITIALIZE_RESULT before its front end);
PS3_BDVD_WRITES (ppu_fs.cpp write opens under /dev_bdvd go to that dir; sys_fs.c reads it after the overlay).
Why the last one: 07.60 "installs" CacheData.pak (disc-era copies) onto its USRDIR. Written through the overlay
it replaced the update's FrontEnd.uid etc. with 03.43 ones ("no matching routine in UI data", black front end);
refused (EROFS) the install never finished. The writes also used to land in the git disc tree (painVer.txt,
CacheFlags). game\update760_install holds ~8000 installed files (ignored by git).
Still unresolved, harmless so far: cellVideoOutGetScreenSize, cellCameraGetBufferInfoEx, sceNpManagerGetAccountRegion.
EDATs of DLC not owned fail "for DRM Reading" (normal without the licences). The REPAIN logo replacement does
not hit the 07.60 title texture (different hash).

## 07.60 levels: all 159 scripts lifted, PAINdemonium Downtown loads then hangs (26 Oct, night)
- `PAIN_PRX_SUBDIR=prx760 python work/build_level_prx.py ps3recomp game/prx760 port game/prx760_lifted all`:
  159 modules, ~8 min, 505 MB of C++ (port\prx760, not in git: regenerate). Full build760 ~6 min.
- `work\lvl760.ps1 [-Name x] [-Env @{}] [-Keep]`: boot, title, main menu (REPAIN logo shows: same texture hash
  CCC00DF2 as 03.43), Single player, Downtown, PAINdemonium, Jarvis, loading screen, "Continue".
- Reached: character select (full 07.60 roster), loading screen, `Downtown__SinglePlayer__FreePlay` loaded and
  module_start -> 0, "FreePlay_Script Script Initializing". Then it hangs right after
  "Loading sound bank .../Audio/PS3Banks/CITY_FX.bnk": no more flips (window title frozen), ~4 cores busy.
  Profile (PAIN_PROF at 190 s): main thread spins on cellSyncMutexTryLock (func_00523904 <- ... <- func_000BC47C);
  the job-manager PM (pain_pm, identical to 03.43's: fingerprint match) polls ea 0x010B9C00 at LS 0x255C until
  the 30 s DMA-repeat guard halts its lanes (a symptom, not the cause).
- Lead: 03.43 never loaded a sound bank in a level (it asked for ".../PS3Banks/" with an empty name, failed,
  went on), so the SCREAM bank-load path and its SPU side are untested. Next: find who should release the cellSync
  mutex (which SPU job/task), e.g. SPU_INTERP_LOG / resident-module logs without the 32-line cap, or make the
  bank name come out empty again as a test.
- Runtime: cellVideoOutGetScreenSize -> VALUE_IS_NOT_SET (was unresolved, CELL_OK with garbage).

## 07.60 level PLAYS (26 Oct, ~02:40)
PAINdemonium Downtown: launch, ragdoll, scoring, ~25-30 FPS, image clean. Two fixes:
1. The hang after "Loading sound bank" was not audio: `[ppu] unresolved indirect call -> 0x005A59D0` (main
   thread). Same inline relative jump table the 03.43 lift missed (func_0091F78C, identical in 07.60 at 0x5A554C).
   The 03.43 targets in work\jt_split.txt map onto 07.60 at -0x37A240 (checked on a masked 12-word window):
   work\jt_split760.txt (23 of 30; the 7 of func_00056F18 changed and are not needed so far). Pipeline step
   between loader and lifter: `python work/split_functions.py work/loader760/EBOOT.functions.json $(cat work/jt_split760.txt)`.
2. 07.60 level scripts import `sprintf` (NID 0x273B9711): aliased to _sys_sprintf in pain_prx.cpp (it answered
   CELL_OK with an untouched buffer).
Also: cellSync SYNC_BUSY_LOG=1 names a mutex still held after 1M failed TryLocks (unused in the end: the main
thread was not stuck on one lock).

## 07.60 performance pipeline (26 Oct, ~03:10) -> heavy standing view 26 -> 30 FPS
Same passes as the 03.43 tree, after the lift + postlift:
1. ppu_recomp.h: the vm_stk_* block (copied from work\recompiled\ppu_recomp.h, inserted before
   `#ifndef PPU_NO_INLINE_STORES`), then `python work/ppu_stackfast.py work/recompiled760` (216k r1 accesses) and
   `python work/ppu_fpfast.py work/recompiled760` (8.2k r31 accesses in 374 functions);
2. `python work/pain_natives.py work/recompiled760 0760` (the three helpers at 0x5A8DE0 / 0x2282E4 / 0x5A8E68);
3. `spu_directxfer.py` on the 5 new job modules (originals in work\jobs_orig760\; the 6 shared ones already had it);
4. build760 reconfigured with PAIN_PPU_LTO=ON (ThinLTO).
Downtown PAINdemonium start view (~5000 draws): 26 FPS -> locked 30. Flight 30. Not ported: the pain_ref_wait
hand edit (tracing only).

## Boot no longer re-installs CacheData.pak (26 Oct, ~03:40)
Every boot (03.43 too) showed "PAIN va installer les donnees" twice and rewrote the whole install (1.1 GB on
07.60). The game tests its flag as `/CacheFlags/CacheDone.flg` -- device-less, built from a data-root string not
filled yet at that point -- which resolved to <vfs root>/CacheFlags and missed. ppu_fs.cpp host_path: a
device-less absolute path that misses at the root is retried under PS3_GAME/USRDIR (then overlay / writes dir).
Now: "All blu-ray files are cached", no dialog, nothing rewritten. Also cellFsUnlink is real for the writable
places (PS3_BDVD_WRITES, HDD roots when set) and sys_fs_unlink refuses the disc tree / overlay under /dev_bdvd.

## Intermittent boot: renderer never leaves the network-init screen (26 Oct, ~04:30) -- open
- `work\boot_stress.ps1 [-Ver 0760|0343] [-Runs n] [-Secs s] [-Env @{..}]`: boots n times (START every 3 s
  after 20 s) and prints each run's window title at s seconds; `{out}` in an Env value = that run's dir
  (e.g. PAIN_PROF='44:5:{out}\prof.txt'); with RSX_CAP=go:2:1 + RSX_CAP_DIR={out}\cap it captures a stuck run.
- Rate on 07.60 with defaults: 2 / 36 boots stuck at "draws: 1", 39.4 FPS (= the "Initialisation De Reseau"
  screen's own cadence) while the game logic runs on: trophies, save load and menus advance (same stdout as a
  good boot, set-diff of the logs is empty apart from SPURS worker counts). Thread states identical to a good boot
  (profile); the main thread runs its vblank-semaphore frame loop. So the RSX keeps showing the loading-screen
  command stream and never the front end's draws: suspect the hand-over of the FIFO / command buffer from the
  loading-screen renderer to the main one.
- GCM_KICK_WAIT=0: 0 / 20 stuck -- not significant at ~6 % (0.94^20 = 0.32); the walker also wakes every 1 ms
  without a kick, so a lost kick cannot block forever. Next: an RSX capture of a stuck boot (none caught yet in
  12 armed runs), or log FIFO get/put/jump/call around the network-init -> front-end switch.
- Workaround for players: restart the game if the network-init screen stays black.

## OPEN (user, 26 Oct morning): 07.60 "Les chutes du mal" (Axe/FreePlay) -- pink foliage and sky
- User screenshot: palms, ferns and the sky render as flat (142,119,127)-ish mauve silhouettes = the colour-pass
  CLEAR colour (same signature as the 03.43 "pink Jarvis": the Z-prepass writes depth with the alpha-tested
  shape, the colour pass then fails the depth test -- or is dropped -- so the clear colour shows through).
  Other levels (Downtown, Gym, AmusementPark, SkiArea) look right; mid-flight in Axe the ferns looked right.
- Repro without menus: write `game\update760_install\autorun.txt` (read through PS3_BDVD_WRITES) with
  `Theme= Axe` / `Challenge= FreePlay` / `Solution= Themes/Axe/Levels/SinglePlayer/FreePlay/scene_PS3Solution/Solution.chl`
  / `Character= Jarvis`; the level is on screen ~60 s after boot. Capture the START view (before launching):
  RSX_CAP=go:2:1, RSX_CAP_MINDRAWS=1, RSX_CAP_DIR, then touch cap.go (as in work\boot_stress.ps1).
- No unsupported vertex/texture format logged. Next: in the capture, compare the foliage draws' prepass vs colour
  pass (depth func EQUAL/LEQUAL, VP used by each, vertex formats), and the sky draw (depth func / far plane).
- Also reported: the 60 FPS interpolation flickers again a little on 07.60 (not looked at yet).
- FIXED (26 Oct, 08:40): the per-frame VP vertex ring (MAX_VERTICES 1.57M, 256 B/vertex) was FULL before the
  colour pass ended (DROPDRAW_DBG now prints vbroom/ibfill: vbroom=1). Hurt Falls' strip foliage, sky and Jarvis
  uploaded nothing in the colour pass. MAX_VERTICES -> 3145728 (1.5 GB upload heap, process ~2.8 GB private),
  and indexed strips now go through the index ring (each vertex fetched once; VP_INDEXED=0 reverts).
  `work\autorun760.ps1 -Theme Axe -Challenge FreePlay -Press 0x4000,0x0000,0x4000 [-Cap]` reproduces the start view.

## F1 menu restyled + Sixaxis shake binding (26 Oct, ~10:30)
- The overlay: rounded panel, orange gradient header, "Display" / "Game" sections, pill highlight with an accent
  bar, darker footer (rsx_d3d12_backend.c ovl_render; `small` is a Windows macro, hence `sfont`).
- New item "Secousse (Ooch en flamme)": cellPad.c g_pad_shake_bind (setting `shake=`, default 1 = L3; 2 R3,
  3 Select, 4 L1+R1, 5 keyboard E, 0 off). While held, the sensor axes swing (~7 Hz, near full scale) as if the pad
  were shaken, and the bound buttons are not passed to the title. Wired and verified to toggle; the in-game flaming
  Ooch itself not confirmed from screenshots (needs a player).
- Boot stall: NOT GCM_KICK_WAIT (gated off for the first 60 s: still 2 / 30 stuck) and not a RemoveWorkload
  loop (removals succeed in stuck boots). PS3_NETSTART_CANCEL=1 (cancelled net dialog) does not shorten the
  network init either (the update check still runs, the network-error dialog shows twice): off by default.
- WORKAROUND (26 Oct, ~11:30): boot watchdog in port/main.cpp. During the first 3 minutes, 30 s in a row of
  flipping frames with <= 1 draw (rsx_dbg_last_draws(), new in the backend) -> TerminateProcess(75), and
  PlayPain.cmd / PlayPain760.cmd loop on exit code 75. Validation: 24 boots, 23 reached the menu with no false
  trigger, the stuck one (run 17) exited 75. PAIN_BOOT_WATCHDOG=0 disables it.

## 07.60 frame-rate audit (26 Oct, midday)
- Gameplay (Downtown PAINdemonium, launch + flight + impacts, PERF=1, 25 s): 29.92-30.03 FPS per ~0.66 s
  window; only two short dips (27.0, 27.8). Slow windows otherwise = boot/menus and the level load (6 FPS).
- Heaviest start view (Hurt Falls, ~3300 draws, ~1.75M verts/frame): RSX walker ~70 % waiting on the guest
  ("guest" in PERF), main thread ~22 % idle. Not RSX-bound, not saturated on the main thread.
- Tried: RSX_VF_THREADS=6 -> worse (vertex time up, walker waits 17.7 -> 27.8 %); keep 3. pain_natives with
  unchecked vm_stk_r* reads -> no change (the handle check, now LTO-inlined into func_00229408, ~11.7 % of the
  main thread, is cache-miss bound), reverted. VP_SLOT_TRIM (input-mask prefix) and the HLSL disk cache already on.
- Remaining dips look like first-use PSO creation / texture uploads (tex share spikes 8 -> 14 % in those windows).
- Character-select icons (user: some characters show the wrong icon): the texture cache's change check
  (tex_csum) sampled one word per nbytes/1024 bytes -- for a 16 KB DXT5 icon that is bytes 0..3 of every block,
  the alpha endpoints, identical for all opaque icons, so an icon streamed over another one kept the old picture.
  The sample now walks across each 16-byte block. Unverified in game (the first page looked right before too).
- 60 FPS "images qui sautent" (user, Downtown, interpolation on): real frames arrive evenly (PAIN_FI_STATS=1:
  300/300 gaps 30-37 ms, all interpolated), but the guest beat was a fixed 59.94 Hz while the panel runs at
  119.998 Hz (DWM): 0.1 % apart, the present queue slipped one refresh every ~17 s. vblank_clock now derives the
  beat from DwmGetCompositionTimingInfo (display / round(display/60): 59.999 Hz here); VBLANK_HZ still overrides.

## Own DLC licences (26 Oct, afternoon)
- `work\install_dlc.py <dir>...` (.venv python): a folder with a DLC .pkg + the .rap exported from the user's PS3 ->
  tokens in game\update760\USRDIR\edats with <name>.EDAT.rifkey. Refuses a licence whose content ID differs from
  the tokens' (the first Kato-San .pkg was EU, EP9000-NPEA00054, the first .rap US).
- rap2rifkey.py fix: with a borrow pending on 0xFF RPCS3 still subtracts E2 (its `else if (kc == 0xFF)`); the
  script kept the byte, which gave Elvira's licence a wrong key ("block 0 hash mismatch").
- Installed and decrypting at boot: Kato-San (EU), Elvira (+ Holiday, Swimsuit), The Hoff (+ Swimsuit, Tux),
  Ski Area. Not yet checked in the character select.
- 28 Oct: Elf (UP9000-NPUA80073_00-PAIN0ELF00000000; Characters_Launchable/Elf, ELF_PLAYER_ENG.bnk and its card
  are in the update already, the licence was the only missing piece).
- 28 Oct: George Takei (PAIN0GEOGTAKEI01: TakeiSuit, TakeiSamurai, TakeiYoung; models in the update too).
- 28 Oct: the Mime launcher (PAIN0MIMELAUNC01: Mime.EDAT).
- 28 Oct: Ivan Tojakov, the space monkey (PAIN0SPACEMONK01: SpaceMonkey.EDAT).
- 28 Oct: Ao no Kutsu, the sumo (PAIN0SUMO0000001: Sumo.EDAT); Andy Dick (PAIN0ANDYDICK001: AndyDick, AndyDickDaphne,
  AndyDickSuit).
- 28 Oct: Mae Ryder, the cowgirl (PAIN0COWGIRL0001), Jay, the drill sergeant (PAIN0DRILLSARGE0), Fat Princess
  (PAIN0FATPRINCES0), Flavor Flav (PAIN0FLAVORFLAV0: Pink, Red, Yellow).
- 28 Oct: Fluffer the cat (PAIN0FLUFFERCAT0).
- 28 Oct: Fannie, the granny launcher (PAIN0GRANNYLAU01: Granny.EDAT).
- 28 Oct: Squadder, the Hate Squad guy (PAIN0H8SQUADGUY0).
- 28 Oct: Chile, the luchador (PAIN0LUCHADOR001).
- 28 Oct: the Museum theme (PAIN0MUSEUM00001: Museum, MuseumFreePlay + Hard + PAINful, Bowling; the level data
  is in the update).
- 28 Oct: Maxine, the R&B girl (PAIN0RANDBGIRL01), Hilde, the female midget viking (PAIN0MIDVIKINGF1).
- 28 Oct: Smooth Jarvis outfit (PAIN0SMOJARVIS00).
- 28 Oct: Creepie, the monster (PAIN0CREEPIEMON0).
- 28 Oct: the Cowboy (PAIN0COWBOY00001) and Souxie, the punk girl (PAIN0PUNKERGIRL0), one folder with both .pkg/.rap
  (install_dlc.py pairs each licence with its own tokens and reports the cross pairs as skipped).
- 28 Oct: Speed Oocher bundle (PAIN0OLBUNDLE001: SpeedOocherBundle + 3 rules x 3 tracks; the game also probes a
  SpeedOocher.EDAT this package does not hold).
- 60 FPS ghosting (user screenshot: doubled windows/arches while flying past a wall, x2 internal resolution): the
  coarse motion search radius (PAIN_FI_P r16 = 7 at the 1/16 level) is in backbuffer pixels, which are s_rs x the
  guest frame; fast motion at x2 left the window and the synthesis fell back to a blend. r16 now scales with s_rs.
  build760 not relinked yet (the user's game held the exe); 03.43 build relinked.
- Still "plein de flickering" after the radius scaling: the synthesis (fi_synth) now falls back to the real frame
  (CUR at the pixel) where the two warped samples disagree (sum |a-b| over rgb > 0.35) instead of averaging them --
  the average is the doubled image that flickered against the real frames. Both builds relinked; not yet confirmed
  by the user.

## 60 FPS "jumps" (27 Oct, evening): the SOURCE is below 30 FPS in heavy views -- not a pacing bug
- 07.60 Downtown, standing start view (~21M verts / 20 frames), lvl760.ps1 + 30 s: the game runs ~27.8 FPS
  (PERF, 34/40 windows below 29) with interpolation OFF, ON (28.1) and at internal resolution x1 or x2 alike.
  The interpolation itself costs ~0.5 ms of the replay thread (PAIN_FI_TIMING: present 0.3, real 0.3-0.6).
  Real frames then arrive 37-50 ms apart for 15-40 % of them (PAIN_FI_STATS [FI-S]); at 60 FPS each of those is
  a visible jump. The cure is the heavy-view frame time (the 30 FPS goal), not the presentation.
- Tried and left OFF (rsx_d3d12_backend.c, PAIN_FI_PACE=1 to try): present real N-1 then the midpoint when N
  arrives, held for the measured gap N-1 -> N in 60 Hz beats. With the arrival gap it is a positive feedback
  loop -- longer holds fill the 4-buffer queue, the replay blocks on the fences, frames arrive later, holds grow
  -- and the whole game slowed down (>50 ms gaps 0 -> 70-108 per 300). Pacing from the guest's own flip time
  instead (vblank count pushed in gcm_flip_request(in_fifo=1), gcm_flip_vblank_pop) gets no data: PAIN writes
  its 0xFEAD flip markers into the FIFO itself, so that path never runs (backlog always 0).
- DXGI GetFrameStatistics is useless in the windowed flip model ([FI-D], PresentCount moves in bursts).
- Windows Smart App Control blocked one freshly linked build760\PainRecomp.exe (Code Integrity event 3033); the
  user unblocked it.
- Measurements were taken with other apps running (browser video); absolute FPS may be ~1 low.
- OPEN (user screenshot, 27 Oct): green pillars in 07.60 Downtown (solid green instead of their texture).

## 07.60 heavy view baseline + TTY buffering (27 Oct, night)
- Measure (07.60): `work\autorun760.ps1 -Theme Downtown -Challenge FreePlay -Settle 15 -Keep -Press 0x4000,0x0000,0x4000
  -Env @{PS3_FTRACE='L2:8:<trace>'; PERF='1'}`, keep it running ~14 s more, then `work\ft_frames.py <trace>` and
  `work\ft_heavy_sites.py <trace>` (new: per-site split of the frames >= 36 ms without hard-coded 03.43 addresses).
  One X does not start the level; X, release, X lands on the standing start view (~21M verts / 20 frames, check PERF).
- Baseline (with World of Warcraft running on the machine, so absolute numbers ~ +1-2 ms): ~219 frames in 8 s,
  ~108 missed (> 34 ms); heavy frames 39.6 ms = main thread running ~26 ms + Havok queue sc130@0x52450C ~6.9 ms +
  usleep @0x523954 1.7 ms + @0x1086A0 0.9 ms + sys_tty_write ~1.6-3 ms. The limiter wait is sc92@0xF9F04.
- sys_tty_write: stdout is unbuffered (main.cpp) and 07.60 prints two ALTERNATING lines every frame ("Could not play
  sound: bank #13 is not loaded", "SYSTEM CAMERA ERROR - Device not found"; the repeat collapse misses them), so every
  print was a WriteFile on the main thread. ppu_loader.cpp now collects TTY text and writes it every 100 ms / 48 KB
  (TTY_FLUSH=1: immediate) and caches FLOW_PSSGTRACE: tty 1.6 -> 0.5 ms/frame, but the heavy frame is UNCHANGED (A/B
  same scene: 39.7 vs 39.5 ms) -- the main thread waits on the Havok tasks instead. Kept (less CPU).
- 07.60 main-thread profile (heavy view): func_005A8E68 = the native handle check (pain_handle_check2) 12.8 %,
  coherency (spu_coh_notify_write + ppu_resv_break_line + spu_lockline_lock) ~5.4 %, rest flat. Havok/MainSpurs job
  threads: flat (job code + DMA/channel runtime). The global lockline spinlock has 94 users: striping it is a
  larger change (the reservation list is global).
- Pitfall: an autorun A/B whose X press launched Jarvis (flight) gave 52 ms "heavy" frames that had nothing to do with
  the change -- always print PERF verts with the trace.
- Unexplained: the bank #13 sound errors (a missing 07.60 sound bank?) and the camera polling are worth a look as
  correctness issues; neither is a measurable cost now.

## Two more MainSpurs host lanes (27 Oct, night) -- missed frames roughly halved in the 07.60 heavy view
- `work\ab760.ps1 -Rounds n -Configs @{name=@{VAR='v'}}`: interleaved A/B on the 07.60 Downtown standing start view
  (autorun760 + ft_frames + ft_heavy_sites + PERF verts per run). Run it from the PowerShell tool (execution policy).
- SPURS_EXTRA_SPUS default is now `SecondSpurs:1,MainSpurs:2` (port\main.cpp): MainSpurs runs the Havok tasks and
  MainSpurs jobs the main thread waits on. 6 interleaved runs each: missed frames (> 34 ms, of ~230 in 8 s)
  108-120 -> 53-66, frames >= 36 ms ~95 -> ~24, ~28.1 -> ~29.5 FPS. MainSpurs:3 was unstable (52, 118).
- Later in the evening the same configurations all measured 85-114 (machine load changed: World of Warcraft was
  running throughout) -- re-measure on an idle machine before trusting absolute numbers.
- Opt-in, unmeasurable under that load: PAIN_PLACE_NEW=1 (overflow placement slots go to the SMT siblings of the last
  cores instead of wrapping slot 8 onto the main thread's logical CPU and slot 9 onto a job-203 lane), PAIN_MAIN_PRIO=1
  (main PPU thread at THREAD_PRIORITY_HIGHEST).
- Idle machine (WoW closed, 27 Oct ~21:00), interleaved: default (SecondSpurs:1,MainSpurs:2) missed 37, 38, 34 (one bad
  run 91) of ~236 vs old lanes (SecondSpurs:1) 115, 96 -> the two MainSpurs lanes are CONFIRMED (~29.5 FPS in the
  standing heavy view). MainSpurs:3 43, 39 (no better); SecondSpurs:2,MainSpurs:2 40 (one run, scene drifted).
- Placement: PAIN_PLACE_OVF=1 (overflow slots on SMT siblings of the last cores) 83, 78 -- worse; =2 (no hint for
  overflow slots) 40, 76, 102 vs default wrap 67, 66 -- inconclusive, default kept. The main-thread priority knob was
  worse (51, 83) and is removed.
- Runs are bimodal: now and then a run drops to ~195-216 frames in 8 s with 50 ms frames, whatever the configuration
  -- probably hot threads colliding on one core; judge on 3+ runs per configuration.

## 30 FPS held in the heavy views (28 Oct, night) -- CPU saturation, not code speed
- The heavy view was CPU-SATURATED (8C/16T, ~12 hot host threads): more SPU lanes beyond MainSpurs:2 were worse
  (SecondSpurs +2/+3: 45-58 missed), and freeing CPU was the lever. Idle machine, `work\ab760.ps1`, 3 runs each,
  missed frames (> 34 ms) of ~238 in 8 s, 07.60 Downtown standing start view:
  * RSX_VF_THREADS (vertex-fetch workers): 3 -> 39-42, 2 -> 19-27, **1 -> 7-11**, 0 (synchronous) -> 103-109.
    PAIN default is now 1 (port\main.cpp).
  * with 1 worker: lanes default (SecondSpurs:1,MainSpurs:2) 4, 6, 6; MainSpurs:1 3, 7, 6; MainSpurs:3 13, 10, 7;
    SecondSpurs:2 13, 9, 4 -> default kept.
  * PAIN_MAIN_CORE=1 (opt-in, port\main.cpp pain_thread_place): the main PPU thread pinned to the last core's first
    logical CPU, every other placed thread off that core: 33-39 with 3 workers (vs ~40), 8-17 with 1 worker (no gain).
- The remaining "missed" frames are 34-38 ms (max 38.3): flip-time jitter, no 50 ms frames any more.
- Hurt Falls (Axe FreePlay start view, ~35M verts / 20 frames, the heaviest): 0 and 3 missed of ~239.
- 60 FPS interpolation: with the source at a steady 30, real frames arrive 30-37 ms apart for 286-300 of 300 in
  flight (FI-S), PERF 29.4-30.07 throughout. `work\fi_queue_sim.py` on logged arrivals (PAIN_FI_LOG=<file>) showed
  that the present queue needs slack: ~520 hitches in 50 s with an empty queue, 0 with 33 ms. In practice the queue
  now fills by itself (the replay waits ~8.3 ms per frame for a free swap buffer: PAIN_FI_TIMING "real"), and
  PAIN_FI_SLACK (default 2 beats) holds the first midpoint longer at an interpolation (re)start or after a > 250 ms
  stall (a load), when the queue starts empty. Rebuilding the slack in reaction to LATE frames is a feedback loop
  (tried: the game fell to ~25 FPS) -- only at restarts.

## 60 FPS image quality: camera motion vectors (28 Oct, morning)
- User: "artefacts visuels, partout, régulièrement" (doubled edges, shimmer, smearing). Not a pacing issue.
- PAIN's scene programs keep the camera VIEW-PROJECTION in vertex constants c0..c3 (identical for all ~4270 colour-pass
  draws of a heavy frame), the per-object MVP in c100..c103, the world matrix in c104..c107 (identity for ~65 %),
  a light/shadow matrix in c108..c111, fog in c112, the camera position in c113 (VPC_DUMP=<path>:<ms after the
  level mark>:<passes> dumps every draw's target/zeta/constants; work's analysis found it). Scene depth = zeta
  0x1690000 (1280x720 x scale), GL depth convention (ndc z = 2d - 1: the epilogue maps z to 0.5 z + 0.5 w).
- rsx_d3d12_backend.c: the replay notes, per zeta, the full-screen draws (fi_cam_note); fi_prepare takes the busiest
  zeta's last draw's c0..c3, copies the scene depth to FI_DCUR (fi_zcopy; DPREV/DPREV2 keep history), builds
  VP_prev * VP_cur^-1 and back in double (fi_reproj) and fi_camv computes per pixel, at the MIDPOINT (4 fixed-point
  steps), the motion static geometry made: from N's depth (xy) and from N-1's (zw). fi_synth takes both as extra
  candidates with their error x cambias (default 0.35: preferred). PAIN_FI_CAM=0 disables. Root constants 8 -> 48
  (m, n matrices, cam, opt).
- Quality tooling: PAIN_FI_EVAL_AB=1 (B = without the camera) or PAIN_FI_PB="bicubic,selbias,camf,zerof,zerom,camon,
  dclam,border" (B = other synthesis settings) synthesises the SAME frames twice and reports both errors ->
  paired A/B, independent of the scene. `work\fieval760.ps1 -Name x [-Env @{...}]` (Downtown, Jarvis fired, per
  window A/B/blend/repeat). PAIN_FI_DUMP=<dir>:<every n>:<count> writes mid/truth/N-2/N raw frames,
  `work\fi_dump.py <dir>` -> PNGs + error maps, `work\fi_crop.py <dir> dNN x y w h [zoom] [a,b]` full-res crops.
- Paired results (error /255 vs the real N-1, flight windows): camera vectors -22..-35 %; border mode (content
  entering the frame: camera vector taken as is, one-sided sample) -5..-7 % in fast flight; bicubic (Catmull-Rom)
  -7..-10 % in moderate motion; cambias 0.7 -> 0.5 -> 0.35 -2..-4 % each. Neutral or worse, left off: zero-vector
  preference (zerof/zerom), mean-removed matching (dclam). Fast-flight window ~10.3 -> ~6.
- Seen in the dumps: (1) a near-still view showed blur/shift on fine textures (sub-pixel vectors winning over zero
  through bilinear low-pass) -- bicubic + the camera vector (exactly 0 there) address it; (2) PAIN's dynamic
  shadows FLICKER on some facades from frame to frame (hotel entrance lit / shadowed / lit: the shadow acne, see
  "Shadow mask" above) -- a rendering bug visible at 30 FPS too, which the interpolation turns into texture soup;
  RSX_SHADOW_EPS=0.05 did not obviously remove it; (3) still wrong: objects with their own motion (Jarvis at the
  launch, the train, thin scaffolding) -- next step would be per-object vectors from c100..c103 of matched draws.
- The game's own motion is even: PAIN_FI_CAMLOG=<file> (camera position per frame) + `work\camlog.py`: 222 moving
  frames, every step 1.00 +- 0.04 of the local mean.
- "22 FPS in the heavy view" (user, same morning): League of Legends' client (~17 % of the CPU at idle) + a test
  instance of mine running at the same time. Old vs new exe interleaved on a quiet machine: 11, 10 vs 14, 7 missed
  of ~233 -- no regression (ab760.ps1 now takes EXE=<path> in a config; autorun760.ps1 -Exe).
  CORRECTION (28 Oct, afternoon): autorun760.ps1 ignored -Exe (hard-coded path) until then, so that "old vs new"
  run measured the SAME exe twice; the absence of a regression is NOT established. Fixed; to be re-measured on an
  idle machine.
## 60 FPS image quality: per-object motion vectors + the world's camera (28 Oct, afternoon)
- What moves on its own, per frame (VPC_DUMP, now with attribute 0's array/stride/type, vertex+index counts and a
  hash of its first 256 bytes; `work\vpc_motion.py`, `work\vpc_skin.py`, `work\vpc_cam.py`): main-pass draws match
  frame to frame by (target, programs, viewport, occurrence) -- ~4260 of ~4265. ~1600 come from the same array with
  the same bytes; ~1400 from ANOTHER array each frame but the same bytes (the SPU streams them); ~1070 with other
  bytes every frame: ~850 sprites of 6 vertices (rebuilt facing the camera) and the SPU-skinned meshes (Jarvis,
  ragdolls). No bone palettes in the constants (lines < 1 KB): skinning is on the SPU, so per-object vectors need
  the previous VERTICES, not only the previous constants.
- Frame layout: shadows (zeta 0x1E10000) and the world geometry (rt 0xF10000, ~2000 draws, identity world matrix)
  come first and go through c100..c103 alone -- their c0..c3 still hold the PREVIOUS frame's camera; the rest of
  the pass (rt 0x790000) reloads c0..c3. On Downtown the pass's last c0..c3 is the world's camera; on Axe it never
  is (299 of 300 frames): the camera vectors were wrong on Axe. fi_cam_note now also counts the MVPs of the draws
  with an identity world matrix and fi_prepare takes the most common one as the camera (>= 32 votes; else the last
  c0..c3; PAIN_FI_CAMVOTE=0 = old behaviour; eval prints [FI-CAM] how often they differ).
- mv_pass (rsx_d3d12_backend.c, after fi_zcopy): per frame a table of the scene draws (key, hash of c104..c107,
  sampled attribute-0 bytes (mv_sample: 16 vertices of the fetched range), inv(camera) x MVP); a draw MOVED when
  one of the three changed vs the matched draw of N-1 (eval: N-2) with the same vertex count (sprites <= 6
  vertices excluded). Moving draws copy their constant slot and, when their vertices changed, their vertex range
  into a 3-frame GPU ring (1024 slots x 8448 B, 64k vertices x 256 B); from the next frame on they are drawn again
  into FI_OV (RGBA16F, a render target) with a velocity VS = the decompiled VP's body twice (mv_vs_src: second copy
  on vp_cp[] = b1, the previous constants, and v[0] from stream 1 = the previous vertices), no depth buffer: the PS
  keeps a fragment only where its depth matches FI_DCUR (tolerance mvtol + 2 x slope), writes (cur - prev) in
  frame pixels, z = 1. fi_camv: where FI_OV is set, its vector replaces the camera reprojection in the fixed-point
  iteration, and (objdrop) the N-1-depth candidate is dropped. Velocity PSOs are built lazily, one per frame.
- Cost: 35-160 moving draws a frame on Downtown/Axe flight, 30-110 redrawn, ~10k history vertices (3-4 MB of GPU
  copies). The first version counted 450-930: inv(the draw's OWN c0..c3) x MVP drifted for the world geometry
  (stale c0..c3, see above) -- now taken against the frame's camera.
- Params (PAIN_FI_P, 22 values): objv (19; 0 off, 2 = every matched draw, a diagnostic), mvtol (20, 1e-5), objdrop
  (21). PAIN_FI_PB's 9th value = B's objv (B's camera vectors are recomputed). Eval now also prints the error on the
  moving objects' pixels only (FI_OV set; block 19, fi_emask).
- Results (paired, eval N-2 -> N): on the moving objects' pixels -10..-57 % (Axe 7.7 -> 3.3, 20.8 -> 13.0, 23.0 ->
  16.8; Downtown 20.2 -> 14.2, 8.8 -> 5.7); whole frame -1..-2 % (they cover 0.2-2.6 % of it). objv=2 (every draw
  through the velocity pass) vs the camera vectors alone: -1.7 % Axe, +0.3 % Downtown -> with the world's camera the
  camera vectors are as exact as per-draw ones for static geometry; what is left is occlusion, shading changes
  (shadow flicker), particles/sprites and thin geometry, not vectors.

## 60 FPS image quality: Jarvis' limbs and the catapult (28 Oct, evening)
- User: still artefacts on the character himself and on the catapult. Dumps (PAIN_FI_DUMP now takes
  `<dir>:<every>:<count>[:<first frame>]`) + the debug tint PAIN_FI_OVDBG=1 (green: the pixel took an object
  vector, red: its two warped samples disagreed and the real frame was shown) showed three causes.
- (1) Matching. In flight the SPU culls other triangles every frame: ~30 % of the scene draws change index
  count, some vertex count, whole draws come and go. The key no longer holds counts (programs, target,
  viewport, first texture); the previous self is looked up first among the same key + vertex bytes (exact
  chain: still geometry), else among the same key whose origin (own transform x (0,0,0,1)) was in the 2x2x2
  nearest 4-unit cells, nearest own transform, ties to the same bytes / nearest vertex count; rejected beyond
  0.05 relative or when the vertex counts differ by half. (A first try with occurrence order paired neighbours
  -- props of one kind placed through c100..c103 alone -- and gave them each other's constants.) Vertex history
  only when the vertex count is the same (most culling drops triangles, not vertices).
- (2) Gathering at the midpoint missed limbs. The midpoint read N's object vectors at x + v/2, iterated: an arm
  that moved further than its own width was found nowhere, the synthesis tore it. Now the object vectors are
  SPLATTED forward (fi_sclr/fi_vclr/fi_splat1/fi_splat2, blocks 20-23, FI_SD R32_UINT + FI_SV RGBA16F): every
  object pixel of N lands on the 4 pixels around p - v/2, nearest depth wins (InterlockedMin on the depth's
  bits, then the winner writes its vector); fi_camv takes FI_SV at the midpoint (holes: the mean of the
  neighbours when 5 of 9 have one), and no longer gathers FI_OV. PAIN_FI_P splat (22).
- (3) A draw that starts moving had no history (only moving draws keep one): no vector on the catapult's
  first frames, nor at the launch. Rigid path: without history, the velocity VS maps this frame's clip
  position with Cam_prev x W'_prev x MVP^-1 (root constants, vk.w = 2): exact for anything placed through its
  MVP, no copy needed. The history (exact, also for constants-driven deformation) takes over the next frame.
- Jarvis' draws keep their vertex bytes and move through their constants (12 draws sharing one transform);
  skinned meshes whose vertex count changes still get no vertex correspondence (would need matching by a stable
  attribute, e.g. texcoords; attribute 1 looks like one) -- not done.
- Paired A/B (eval N-2 -> N, A = everything, B = no object vectors), moving windows: Downtown whole frame -2.5 %,
  moving objects -21 %; Axe -6.3 % / -32 %. Per frame in flight: ~60-180 draws redrawn (2-11 rigid), 13-29k
  history vertices. Eval at a camera jolt (the launch) stays high for everything: the eval's 2-frame span
  assumes even motion.
- Tools: PAIN_FI_MVLOG=<first frame>:<frames> (matched draws near the screen centre and what the matching made of
  them), PAIN_FI_VTXDUMP=<file>:<fp hex>:<first>:<n> (decoded vertices of one fragment program's draws),
  `work\fiab.py <run>...` (paired A/B summary of fieval760 runs, incl. the moving objects' pixels).
- The user's display runs at 120 Hz ([FI] ready: sync interval 2) -- relevant for a 120 FPS mode (3 midpoints).

## Textures: the guest mip chains (28 Oct, night)
- User: a brick building changes colour as the camera approaches (far: pale pink bricks, light windows; near: dark
  red-brown, dark windows), while its white painted patch stays the same -> the brick TEXTURE changes, not the light.
  Ruled out: texture gamma bits (TEX_GAMMA_DBG: none in PAIN), dynamic shadows (SHADOW_OFF=1: the same), the final
  pass fog (fp 0x02E66001 = lerp(colour, 0.7, saturate((linear depth - 150) / 2500)); with the Y16_X16 X = 0 rule
  it never applies). Cause: vp_upload_tex_slot uploaded level 0 only (MipLevels 1), so distant geometry sampled
  full-resolution texels -- the thin light joints dropped out and the wall read darker/redder than the game's far
  LOD model, whose small texture is the averaged (pink) look. Now the guest's own mip chain is uploaded (levels
  tight one after the other; a cube face is a whole pyramid), swizzled and DXT layouts, GetCopyableFootprints for
  the upload layout, one copy per subresource, SRVs with every level; trilinear static samplers pick them.
  TEX_MIPS=0 = level 0 only. (The cube face size formula used bpp == 8 to tell DXT1 from DXT3/5 while bpp is 1 for
  any DXT: DXT3/5 cubes get a wrong face stride -- not touched, no such cube seen.)
- PAIN_FP_EXPR=ID now takes FP_ID_SKIP=<hex>[,..] (e.g. 2E66001, the final pass) so the scene's per-program
  colours reach the screen.

## Fragment-program constants per draw again (28 Oct, night) -- the dark near walls and the green poles
- The mips did not change the user's building (pink far, almost black near). PAIN draws a building with up to
  three LOD programs of one template (lightmap tex2@tc7 x ambient cube tex3(-N) + sun x mask x N.L + const, x
  albedo tex4, then two material tints driven by tex5.z / tex5.y: albedo x lerp(1, k, mask), k = c.rgb x c.a x 2);
  the nearest one adds a DXT5nm normal map (tex1: x in alpha, y in green). Found with captures + PAIN_FP_EXPR on
  one program (FP_TEX_FP, now a comma list) reading back each term, and FP_PICK=all (fp_<addr>.hlsl per program).
- Cause: the pipeline cache is keyed on the program CODE (rsx_fp_code_hash skips the inline constants) because
  the constants were meant to come from b1 (fp_k[], refilled per draw in vp_record_cb) -- but since the newer
  decompiler the backend called rsx_fp_decompile_shadow_ex, which BAKES them as literals, and nothing hoisted
  them. Every draw of a shared program got the first-compiled draw's material constants: the near brick wall
  the tint of another material (k = 0.43 instead of its own), the street lamps / pillars a green one.
- Fix: rsx_fp_decompile_buffered_shadow_ex (fp_constants[] in cbuffer b1) with 5 float4 of padding inserted so
  fp_constants lines up with fp_k at b1[5]; > 64 constants or a failure -> baked as before (logged). The fp_k
  extraction and the code hash now count a constant on branch instructions too, like the decompiler.
  FP_KCHECK=1 compares the decompiler's constants with the per-draw extraction at compile time: 109/109 programs
  identical. FP_KBAKE=1 = the old baked behaviour. FPS unchanged (30 in the start view).
- Also added: PAIN_FP_EXPR=ID + FP_ID_SKIP, SRGB_SKIP (SRGB_OUT=1 minus the final pass: still washed out, left off),
  workmp2png.py (RSX_CAP bitmaps to PNG, crop/scale).
- DLC: every paid EDAT on disk is licensed (Kato-San EU, Elvira + Holiday + Swimsuit, The Hoff + Swimsuit + Tux,
  Ski Area x3); the rest are license type 3 (free, EP9000-BCES00548_00-PAIN000100000000). 16 of those have no .dec
  yet (Hard / PAINful / Gold Move modes, HORSE 3/4/Aftermath, PAINGAME): unlocked in play, no RAP needed. The
  game references three entitlements with no EDAT on disk: PAIN0SORESPOTS01, PAIN0COOKIE00001, PAIN0MOVECNTRL00.

## CPU for the Steam Deck: first pass (28 Oct, night)
- Where the CPU goes, 07.60 Downtown standing start view (~22M verts / 20 frames, 30 FPS; machine NOT idle:
  Discord/Overwolf/Blitz/Battle.net ~19 % in the background): ~6.5-8 cores busy. `work\cpu_threads.py <prof> <map>
  <cpu.csv>` joins OS thread times (measured over the PAIN_PROF window) with the sampler's symbols: main PPU ~75 %,
  job 203 (geometry) 3 lanes x ~72 %, RSX walker ~85 %, vertex-fetch worker ~56 %, replay ~54 %, MainSpurs jobs
  ~1.5 cores, SPU task pool (Havok) 6 x ~14 %. No idle spinning: every thread's CPU equals its non-wait share.
  A lighter view (5M verts) instead showed the main thread's sorted u16 index array maintenance (func_0053CBA4 /
  CC68 / EB20, a sweep-and-prune-like insert + re-number) at ~22 % of its busy time.
- PPU: integer VMX had no x86 form -- vcmpgt*/vcmpeq* went through scalar helpers, vadd*m/vsub*m through per-byte
  loops written inline by the lifter (105 sites; the u16 re-number loop is vcmpgtuh + vadduhm). ppu_vmx.h: SSE
  forms (pshufb lane swap where order matters, sign-flip for unsigned compares), scalar kept as *_ref;
  `work	ests	est_vmx_x86.c` now also checks 15 integer ops (3M random, incl. CR6) -- identical.
  `work\ppu_vecfast.py work\recompiled760` rewrites the existing byte loops to the helpers (idempotent); the
  lifter emits the call itself now (PPU_VMX_BYTELOOPS=1: the old loops). Full PPU rebuild ~8 min.
- RSX walker (85 % -> ~68 %, PAIN_PROF on): vp_record_cb read c0.x back from the just-written constant slot --
  write-combined upload memory, ~70 % of the function in that one uncached load -- now read from the guest state;
  the slot copy covers c0..cmax-1 (cmax = highest vp_c[] the program reads, >= 114 for the interpolation's camera,
  512 with relative addressing; VP_CB_FULL=1 = all). mv_sample (object-vector vertex signature) ran on every draw
  even with the interpolation off, 16 vertices hashed a byte at a time: now only with interp + objv, 4 vertices
  word-wise. vp_hash_ucode (the per-draw VS cache key -- PAIN re-uploads its VP before almost every draw) hashes
  8 bytes a step. Index rebasing: AVX2 byteswap/min/max/subtract.
- Replay (54 % -> ~42 %): the held-texture check (tex_csum, ~1024 scattered loads per texture per frame) was 58 % of
  the thread; it now checks one interleaved quarter per frame against that quarter's own sum (tex_csum_part):
  a texture replaced whole is still caught the next frame, a local change within 4 (TEX_CSUM_FULL=1: every frame).
  PERF tex 20 % -> 10 %.
- Not done: the vertex fetch worker (~56 %) is store-bandwidth bound (already trimmed to the VP's input mask);
  only a cross-frame cache of unchanged vertex data would cut it. The global lock-line spinlock (spu_lockline_lock,
  ~2.3 % of a job-203 lane, 43 call sites, some multi-line) would want striping. Job 203 lanes: job code + natives
  ~38 %, emulation overhead ~30 % (policy module 10 %, DMA/channels ~5 %, indirect branches ~4 %).
- `work\cpuab760.ps1 -Configs ...`: interleaved process/thread CPU per config (too noisy on a busy machine for
  < 5 % changes -- use the PAIN_PROF shares). One run of 4 hung at the level start (draws: 1): the known boot hang.

## Job 203 lanes: per-job overhead (28 Oct, night) -- findings, nothing changed yet
- Idle machine baseline (Discord/Overwolf/Battle.net closed, ~7 % background): heavy view 10-11 missed of ~238 (30 FPS).
- Busy time of the 3 job-203 lanes (PAIN_PROF, heavy view): job code 37 %, j203 natives 18 %, policy module 15 %,
  indirect branches 7.4 % (already memoised fast path), DMA ~5 %, channels ~4 %, lock-line lock 2.6 %, drain 2.2 %.
- PS3_FTRACE (auto760_ab_base_2_trace.txt): kind 4 (SPU_BUSY) spans per job run, who = 1828/1960/1508 (one per lane),
  image 0xCB: ~544k spans per lane in 8 s = ~68k jobs/s = ~2270 per frame per lane; mean 4.3 us, half < 2 us.
  The spans cover ~29 % of a lane, its CPU is ~72 %: ~43 % of a lane = ~6 us of fixed cost per job OUTSIDE the job
  body (policy-module job fetch, descriptor DMA, atomics, spu_task_launch_check, dispatch). That per-job cost is the
  lever (could nearly halve job 203's ~2.2 cores). Next: break the gap down (what runs between two job spans).
- CORRECTED (same night): that gap is an artefact. The job spans come from spu_task_launch_check and split a job
  every time it calls code below LS 0x4000 (the job manager / PM services), so "68k jobs/s" are fragments.
  `work\prof_injob.py <prof> <map>` on a PAIN_PROF_DEPTH=14 profile classifies each lane sample by its stack:
  inside a job (a jobmod_3b6e4ed16a69 / j203_ frame) 63 %, outside 37 % -- of which 26.9 % is spurs_pm_worker
  as the leaf = the worker parked in SleepConditionVariableSRW (the chain has no wait flag). Real dispatch
  overhead (policy module, kernel, locks) is ~14 % of a lane's busy time; ~86 % is the jobs themselves (lifted
  code, j203 natives, their DMA: mfc_do_transfer 3.6 %, spu_drain_call 1.5 %). The lever for job 203 is the
  lifted SPU code quality (and more native fast paths), not the per-job cost.

## Cross-frame vertex cache: the potential (28 Oct, night)
- Job 203: its hot kernels are already native (23/25 Oct); what is left is ~1 % per function, a 2x would need
  a native Edge Geometry or a host-order local store. Chose the vertex cache instead.
- VF_CACHESTAT=1 (rsx_d3d12_backend.c vfstat_note + rsx_vertex_fetch.c rsx_vf_content_hash: the plan's formats
  and every attribute's source bytes over the fetched range): heavy standing view, ~1.05M vertices in ~4100
  fetches per frame, 94 % of the vertices (and of the fetches) have exactly the bytes of a fetch of the previous
  frame. The conversion (vertex-fetch worker ~56 % of a core) and its upload-heap writes could skip those.
- Plan: key = rsx_vf_content_hash (hashing ~40 MB/frame of source, ~2-3 ms; do it in the fetch worker, not on the
  walker), a persistent DEFAULT-heap buffer of converted vertices (256 B slots as now), the draw record pointing
  either at the ring (miss: converted as now, then copied into the cache at replay) or at a cache offset (hit),
  resolved at replay after rsx_fetch_sync; LRU/ring eviction by last-used frame. Watch: mv_pass reads the draw's
  vertex range from vp_vb (history copies, velocity draws) -- it must follow the record's vertex source.
- Within a frame first (cheaper, no GPU side): VF_CACHESTAT also counts repeats by an address key (source
  pointers, strides, formats, constant registers, slot count, length): ~970 fetches / ~260k vertices a frame (25 %)
  are a second fetch of the same arrays and range in the same sync epoch -- another pass over the same mesh.
  rsx_fetch_vertices_async(..., may_reuse) now returns the earlier destination for those (s_vf_seen, cleared by
  every rsx_fetch_sync: the guest can only rewrite a source after the walker publishes progress, and every such
  point syncs); the backend (vp_fetch) points the draw record at that offset and does not advance the ring. Not
  for a non-indexed batch continuing a split primitive stream (must stay contiguous for the merge).
  RSX_VF_DEDUP=0 off, =2 check mode (converts anyway, memcmp at the next sync): Downtown and Axe with throws,
  ~300k repeats / ~100M vertices compared, 0 differ; FI dumps look right. RSX_VF_TIME=1 (pool cycles via
  QueryThreadCycleTime): converted 31M -> 23M vertices/s, pool 1.66 -> 1.40 and 1.97 -> 1.57 Gcycles/s
  (-16..-20 %; ~55-68 cycles a vertex, varies with machine load).
- Packed vertex rows (VP_PACK, default on): VF_CACHESTAT histogram -- 68 % of the fetched vertices have ONE slot
  (position-only passes), 16 % four, the rest 3/5/6/7: ~34 bytes a row on average, yet every row took 256 bytes of
  vp_vb. upload_vp_ib_core now writes rows of 16 x max(rsx_vf_nslot, the program's inmax) bytes; the draw record
  carries vstride, the replay sets the VB view stride per draw (base vertex = offset / stride, the range starts on
  a multiple of it, the ring fill is re-aligned to 256 after it for the full-row paths -- forgetting that drew
  garbage: the next 256-row draw computed its base vertex from an unaligned offset). The IA DROPS a draw whose input
  layout reaches past the stride (all 16 ATTR elements at i*16 -> black frame), so vp_input_layout puts the
  elements the program does not read (rsx_vp_analyze_inputs -> VPVSEntry.inmax) at offset 0. mv_pass: history in
  256-byte units of nv * stride, the stride in the match key. FI eval interp/blend 0.38 either way; the conversion
  cost barely moves (the trim already wrote only nslot slots) but vp_vb traffic and a future cache shrink ~7x.
- Where the conversion time goes (PAIN_PROF + prof_annot rsx_vf_exec): ~25 % on the streaming stores, then the
  per-type decode (u8/s16 normalisation divides per component, half floats, the type switch). Content hash of the
  source (rsx_vf_content_hash, serial FNV): ~17 TSC ticks a vertex vs ~65 for the conversion -> a cross-frame
  cache (hits skip the conversion and the upload) is still worth it.
- Cross-frame vertex cache (RSX_VF_CACHE_MB, default 64; 0 = off). Indexed VP fetches get a ticket
  (rsx_fetch_vertices_cached); the vertex-fetch worker hashes the fetch first (vf_plan_hash: each slot's format,
  constant register and place in the source, the row size, the source bytes -- interleaved arrays hashed once per
  merged range, 4 multiply-rotate lanes) and a key the cache holds skips the conversion. render_frame (workers idle)
  resolves the tickets: hits get vsrc = 1 and the cache offset, a key that missed in two frames running gets FIFO
  space and its ring rows are copied in AFTER the frame's draws (end of the replay's list; an evicted entry's bytes
  may still be read by that frame's draws, its key is gone before the next frame's lookups). The cache buffer is a
  DEFAULT buffer: COMMON -> GENERIC_READ at the start of the list (buffers decay), -> COPY_DEST for the copies.
  Replay: VB view per (source, stride); mv_pass reads history / velocity vertices from the cache for hits.
  RSX_VFC_STAT=1: per-frame hit rate; RSX_VFC_CHECK=1: hits are converted anyway and compared with a CPU shadow of
  what was cached (slow: reads the write-combined ring). Downtown + Axe with throws, 64 MB and 8 MB (constant
  wrapping): ~0.8M hits compared, 0 differ (a first version reported false mismatches: the shadow must take the
  frame's new entries after the comparisons, like the GPU copies). Downtown heavy view: ~800k cacheable vertices
  a frame, 92 % from the cache; Axe 1.19M, 97 %. Conversion pool 1.45 -> 0.61 Gcycles/s (old FNV hash), 0.39-0.44
  with the new hash (-70 %; ~1.86M vertices/s still converted). Captures: with / without the cache differ only by
  animated objects (police car, NPC, signs) -- two runs with the cache are identical (0.04 %). FI eval interp/blend
  ranges 0.35-0.43 across runs without the cache; no difference attributable to it.
  Not cached: the non-indexed upload_tris_vp / quads / strips (256-byte rows) and fallback-attribute plans.

## Launchers: the verbose log broke the 60 FPS pacing (28 Oct, night)
- User: torn / jumping images at 60 FPS through PlayPain760.cmd, fine in my test runs. Same exe; the launcher
  redirects stdout+stderr to work\last_run760.log, and ps3_log.h turns the verbose per-event log ON when stderr is
  not a TTY: 100 MB / 2M lines a session ([spurs-pm] poll, [WAIT] event_queue_receive, ...) through one FILE lock
  from every thread -- the starvation ps3_log.h warns about. The test scripts set PS3_VERBOSE=0. PlayPain760.cmd
  and PlayPain.cmd now set PS3_VERBOSE=0 unless it is already defined.
- PAIN_FI_SEQ=<dir>[:<count>]: once <dir>/go exists, the next presents (midpoint / real / solo) are written as
  BMPs right before their Present -- what the screen shows at 60 FPS (PAIN_FI_EVAL shows 30 FPS).

## 60 FPS: sky through thin static geometry (28 Oct, night)
- User (screenshots, PlayPain760 after the PS3_VERBOSE fix): "much better", but chimneys, the crane, window
  rows show sky / wall patches in motion, and characters (Jarvis, Buzz) still tear at times.
- Tooling: work\fiflight760.ps1 -Name x [-Env @{}] starts Downtown, then sends the throw and the dump trigger
  together (PAIN_FI_DUMP=<dir>:<every>:<count>:go waits for <dir>/go) -> two runs dump the same moments of the
  flight. The dumps now also hold N's scene depth (dNN_depth.raw, R32F).
- Cause: the chimneys DO have depth. fi_camv's fixed point v = motion(x + v/2) started from 0: at a thin object's
  edge two solutions exist (the object, the sky behind it) and it settled on the sky, from N's depth and from
  N-1's alike -> both camera candidates were the sky's vector, and the sky's flat samples agree perfectly.
- Fixes (all fi_camv / fi_synth / the splat):
  1. Static seeds (PAIN_FI_SSEED, default 1): the splat now also sends every non-object pixel of N to its midpoint
     with its camera vector (tag 2; objects tag 1), nearest depth wins -> the nearest static surface landing on a
     midpoint pixel seeds the fixed point. This is what fixed the chimneys.
  2. Nearer surface (PAIN_FI_NEAR, default 0.05): when both camera candidates converge (residual < 0.75 px), the
     one more than 5 % further away (N-1's view distance, clip w through m) is dropped. Raw GL depth with a 1e-5
     margin was +2.3 % worse (it flipped between surfaces of one object); view distance: neutral.
  3. Camera trust (PAIN_FI_CAMTRUST, default 0.6, fi_synth opt2.x; root constants 48 -> 52): a camera / object
     vector whose 3x3 samples agree that well is taken over the block-matching cells.
  Paired A/B (eval, flight; B = without 2 and 3; PAIN_FI_PB has 11 values now, 10th B's NEAR, 11th B's CAMTRUST):
  whole frame +0.1 / +0.4 %, moving objects -4.0 / 0.0 % -> neutral overall; the chimneys / scaffolding in the
  flight dumps go from eaten by the sky to a few specks.
- Characters: in eval (N-2 -> N) fast-swinging forearms tear (the linear midpoint of an arc; the eval's 2-frame span
  exaggerates it); in the real 60 FPS sequence (PAIN_FI_SEQ, N-1 -> N) Jarvis in flight is clean on the frames
  looked at. A 3x3 splat footprint for objects (PAIN_FI_OFP=1) changed nothing visible: left off. Open: Buzz /
  occasional Jarvis artefacts (skinned meshes whose vertex count changes get no vertex correspondence).
- "Loading-screen lock-up" (level never shows in an automated run): NOT a game bug, see the next section.

## The "loading-screen lock-up" was lost X presses (28 Oct, night)
- PAIN's level load ends on its loading screen (front-end elevator music, ~260 texture calls a second) WAITING
  FOR X; only then does the level script start its coroutines ("[coro] start" in run.err). Runs with no press
  (dd0/dd1) never print it; healthy runs print it right after the press.
- The [LWM-BLOCK] tid=1 lwm=0x0123CB90 lines are ordinary contention: every one is followed by its [LWM-GOT],
  in healthy runs as much as in "hung" ones.
- autorun760.ps1 sent its X presses at module_start + -Settle seconds; a slower load (machine busy -- the user
  playing at the same time) swallowed them and the run looked hung. One series tonight was also polluted by two
  hunt scripts running at once (shared run folders and live.pid, each killing the other's game). Clean series:
  26 / 26 healthy (interpolation on, with and without the profiler, and with 8 busy-loop processes).
- autorun760.ps1 now presses X until "[coro] start" appears (up to 10 tries, "level script never started"
  otherwise). work\hanghunt760.ps1 [-NoProf]: N launches classified by that marker, PAIN_PROF profile kept for a
  hung one; work\prof_hang.py <prof> <map>: per thread, the share outside the exe and its top call chains.
- The earlier notes about this "lock-up" (FI section, 25 Oct) describe the same thing.

## MovieLot freeze = the renderer stall, now also mid-session (28 Oct, late night)
- User: MovieLot "completely blocked", the image frozen from the arrival (after a Downtown session). Their log: the
  game logic runs on (prints keep coming), nothing else. Same signature as the intermittent network-init boot
  stall (NOTES "Intermittent boot"): ~39 FPS, <= 1 draw a frame, ~20 texture calls a second -- the loading-
  screen renderer's stream. Caught once in an automated MovieLot run (ml4, right after a launcher change), where
  the boot watchdog then killed the game (t < 3 min). Not reproduced in 6 + 1 further MovieLot runs.
- NOT the same thing: the level's "press X" screen after a load (30 FPS, 260 texture calls, > 1 draw) and the
  [cellSpurs] RemoveWorkload ... still BUSY streaks (also in healthy levels).
- The watchdog (port/main.cpp) now runs for the whole session: 30 s of flowing flips at <= 1 draw -> [watchdog]
  line + gcm_stuck_report() (cellGcmSys.c: get/put/ref, the current context, the last 32 drain passes and 64
  JUMP/CALL/RET/park/resync with their put, the words around get) + a 6 s sample of every thread into
  work\stall_prof_<n>.txt (pain_prof_trigger; work\prof_hang.py reads it), three at most. It restarts the
  game (exit 75) only for a boot that never drew more than 100 draws in a frame during the first 3 minutes --
  a level in progress is no longer thrown away. PAIN_WATCHDOG_SECS / PAIN_WATCHDOG_DRAWS (30 / 1) for tests
  (SECS=20 DRAWS=100000 exercised the report: a healthy ring walking 4 KB a pass).
- Next: when a stall_prof / [stuck] report comes in (the user's sessions or work\freezehunt760.ps1), read where get
  loops vs where the game's put / current context point.

## "23-25 FPS once the map is wrecked, mostly in the heavy view" (28 Oct, late night)
- work\wreck760.ps1 -Name x [-Throws 20] [-Env @{}]: Downtown, X every 5 s (debris piles up), then 15 s on the
  standing view; PAIN_PROF_SLOW=<fps> (port/main.cpp, in the watchdog loop): a scene (> 1000 draws) under <fps>
  for 2 s -> a 4 s sample of every thread into work\slow_prof_<n>.txt (three at most).
- First series showed 18-22 FPS stretches with the RSX thread idle 70-97 % ("guest" in PERF: the game, not the
  renderer) -- but a second test instance was running at the same time (two of my scripts overlapped and killed
  each other's game through the shared live.pid). Clean run, 24 throws: heavy view after the wreckage 47 s at
  30.0 FPS mean, no second under 29. Not reproduced. My test instances may also have been running while the user
  played tonight (each one takes several cores).

## Releases: the playable build (28 Oct, late night)
- The heavy data stays out of git; a GitHub release carries the playable 07.60 build instead.
  `work\make_release.py` packs five zips (each < 2 GB, the asset limit; ~4.5 GB): 1 programme (exe + app-local
  VC++ runtime msvcp140 / vcruntime140(_1) copied from System32, PlayPain760.cmd, EBOOT_0760.ELF, prx760_lifted
  *.bin -- read at run time --, work\mods, LISEZMOI.txt), 2 disc (minus CacheData.pak and PS3_UPDATE), 3 CacheData.pak,
  4 update760 (DLC licences included), 5 update760_install (minus autorun.txt). Saves (work\gamedata) and settings
  are not packed. Checked: all five extracted into an empty folder boot straight into Downtown (5079 draws).
- `work\gh_release.py <tag> <title> <notes.md> <assets...>` creates the release at main and uploads the assets
  through the REST API with git's own github.com credential (no gh CLI). First: v0.760-2026.10.28.

## Moved to E:\GAMES\PainRecomp; CPU, slow mode and shadows revisited (26 Nov)
- The project moved from D:\PainRecomp to E:\GAMES\PainRecomp. Hard-coded paths rewritten in 31 scripts (work\*.ps1,
  work\*.py, patches\*), .venv\pyvenv.cfg (home / executable) fixed by hand, port\build760 configured afresh (same
  options: 0760, ThinLTO, AVX2 -- the command is in README.md, "Building"), the D:-bound build kept as port\build760_D. Full build
  ~12 min. port\build (03.43) and port\build_nolto still point at D:. Smart App Control blocked the first launch of
  the freshly linked exe once (as on 28 Oct); later launches ran.
- CPU now, Downtown standing start view, 30 FPS (`work\cpuprof760.ps1 -Name x [-Env @{}] [-Depth n]`: PAIN_PROF over
  -Secs + every thread's OS CPU over the same window + cpu_threads.py -> auto760_<x>\cpu_report.txt): ~6.5-7 cores.
  Main PPU 77 %, RSX walker 76 %, job 203 3 x 73 %, replay 49 %, MainSpurs jobs (jobmod_1bd28ed96cb8_ef08) 5 lanes
  29-44 % (~1.8 cores), vertex-fetch worker 20 % (the cross-frame cache did its job), Havok task pool 6 x ~14 %.
- SPURS wake-ups: every lane of an instance slept on the one si->wake and every dispatch / lane return did
  WakeAllConditionVariable -> handing a policy module to one MainSpurs lane woke all five. Each lane now sleeps on
  its own slot->wake (spurs_wake_one / spurs_wake_everyone in cellSpurs.c; si->wake is the coordinator's alone).
  SPURS_WAKEALL=1 = the old behaviour. Interleaved cpuab760 (now prints the process kernel time too): kernel 53-65 %
  vs 62-69 %, process CPU within the noise -> a small gain (~0.1 core), kept. Not the lever for the Steam Deck.
- "Slow mode" (heavy view at 21-23 FPS for a whole run, guest time 35 ms instead of 22 ms a frame, kernel time x2):
  caught twice in 12 cpuab runs, both while the machine was in use (Deadlock running for the first one), and 0 times
  in 8 profiled runs on an idle machine (`work\slowhunt760.ps1 [-Tries n] [-Below fps]` loops cpuprof760 until one
  is slow). Most likely external CPU contention on a saturated 8C/16T machine, not an internal state. No fix.
- Shadows: 12 consecutive RSX_CAP frames of the standing view (RSX_CAP=go:12:1) diffed pair by pair
  (`work\bmpflicker.py a.bmp b.bmp out.png [thr] [scale]`: changed pixels in red + the biggest changed regions):
  only animated objects change (police car, dog, waving statue, green arrow, a car arriving, the FPS counter) --
  no shadow flicker with a still camera. The shadow map pass (zeta 0x1E10000, 2048x2048) draws with no culling and
  no polygon offset (cull=0x0 in the manifest), depth LEQUAL; the guest viewport is plain (scale 1024,-1024,0.5,
  offset 1024,1024,0.5: no half-pixel shift), the z lane uses the guest's scale/offset. The mask program
  (fp 0x02E42001) is just shadow = PCF(tc1.xyz / tc1.w), tc1 from the VP (geometry pass, not a screen-space
  reconstruction, so the undecoded NV4097_SET_SHADER_WINDOW 0x1D88 -- WPOS origin / pixel centre -- is not involved
  here). The mask (rt 0xF10000) is clean except a hatched patch on one billboard (top right). The flicker seen in
  flight is most likely shadow-edge swimming as the light frustum follows the camera -- possibly the game's own
  look; not changed without a hardware reference.
- 03.43 removal: NOT done. The repository holds 03.43 complete (work\recompiled tracked, port\prx, spu_jobs2) but
  07.60 only partly: work\recompiled760 (149 MB) and port\prx760 (505 MB) are git-ignored (regenerated, or taken from
  the release zips). Dropping 03.43 first needs a decision on how 07.60's generated sources are kept.

## 03.43 removed, 07.60 fully versioned (26 Nov)
- User request. 07.60's generated sources are now in git: work/recompiled760 (the lifted EBOOT as built, after the
  stackfast / fpfast / natives / vecfast passes), port/prx760 (159 lifted level-script modules, ~505 MB of C++) and
  game/prx760_lifted (their images, read at run time). Largest file ~6 MB.
- Removed (in the history before this date): PlayPain.cmd, game/EBOOT.ELF and its copy game/disc/PS3_GAME/USRDIR/
  EBOOT.elf (the decrypted 03.43 EBOOT; the disc's EBOOT.BIN stays), game/prx, game/prx_lifted, game/to_decrypt,
  game/sprx_map.csv, work/recompiled, work/jobs_orig, port/prx, port/spu_jobs, port/spu_jobs2, work/bench.ps1 and
  the scripts built on it (bench_heavy, bisect_fp, fi_eval, fpprobe, run_tutorial, shot_at_level). Local only:
  port/build, port/build_nolto, port/build760_D, work/recompiled_orig, work/recompiled_rc deleted.
- port/CMakeLists.txt builds 07.60 only, with defaults that need no -D: PS3RECOMP_DIR=../ps3recomp,
  RECOMP_DIR=../work/recompiled760, PORT_SPU_INPUTS=../game/EBOOT_0760.ELF (a fresh configure finds the same 381
  objects as build760). PAIN_0760 is still defined (main.cpp keeps its block); the 03.43 branches of pain_coro.cpp /
  pain_prx.cpp are gone. pain_prx_registry.h (shared by both) moved from port/prx to port/. menu_shot.ps1 and
  boot_stress.ps1 run 07.60 only. The include-path change rebuilds everything (~9.5 min).

- Run check after the removal (Smart App Control turned off by the user: it blocked every freshly linked exe, state
  VerifiedAndReputablePolicyState=1, no per-file exception): Downtown and Axe (Hurt Falls) FreePlay load and run;
  Axe 30 FPS at ~35M verts / 20 frames, Downtown 30 FPS in 2 of 4 runs. The two others:
  * one in the SLOW MODE again (18.6-22 FPS for the whole run, guest ~0.72 s / 20 frames vs ~0.42) with only
    Firefox busy (~0.6 core): the slow mode is NOT only external contention, as the morning runs suggested -- it
    is a state some runs fall into (3 of ~22 runs today). Open: catch one with cpuprof760 / slowhunt760.
  * one with the known boot renderer stall (NOTES "Intermittent boot" / "MovieLot freeze"): PERF at ~39 FPS, 0
    vertices, 20 texture calls a second from the first seconds of the boot, while the game logic went on into the
    level (module_start, [coro] start). PlayPain760.cmd's watchdog restarts that case (exit 75). work\auto760_rmdt_1
    holds its run.err (no stall_prof: the run was killed after 8 s).

## Night of 26-27 Nov: maps x characters at 30 FPS, the 60 FPS mode, the renderer stall
- Tools: `work\matrix760.ps1 -Scenarios 'Theme/Challenge/Character[/solution]',... [-Secs] [-Env] [-Tag]` (autorun
  into the level, START, then an aimed launch every 5 s -- d-pad LEFT/RIGHT/UP held 0.2-1.2 s, then X -- PERF
  windows after the level script started; verdict OK / DROPS / SLOW / STALL / NOLEVEL; 60 FPS lateness in play
  with PAIN_FI_STATS; also appended to work\matrix760.log). autorun760 -Character / -Solution. `work\shots760.ps1`
  (an RSX capture per scenario -> PNG), `work\fiseq760.ps1` (PAIN_FI_SEQ: the presents as displayed, mid / real,
  around a launch), `work\stallhunt760.ps1`.
- Autorun names: Character= takes the game's internal name (Jarvis, Kenneth, Elvira, Luchador, Sumo, FatPrincess,
  Monster, AndyDick, KatoSan -- not the Art folder names Andy_Dick / Kato_San, which load no model and leave the
  level without its scene). Area51's levels have no scene_PS3Solution: their solution is in SoreSpots
  (`Area51/FreePlay/<char>/../../../../SoreSpots/Levels/SinglePlayer/FreeplayArea51/scene_PS3Solution/Solution.chl`).
  MovieLot / Museum FreePlay open on a "Catapultes multiples" help page (X continues).
- 30 FPS, ~30 runs over Downtown (FreePlay 1-3), Hurt Falls, Amusement Park (1-2), Gym (1-2), Movie Lot (1-2),
  Museum (1-2), Ski Area, Area 51, with Jarvis, Kenneth, Elvira, Luchador, Sumo, Fat Princess, Monster, Andy Dick,
  Kato-San, aimed launches for 30-40 s: every 20-frame window >= 29.2 FPS in play once the shaders are compiled.
  What is left: the level-start transition window, and first-ever shaders (a PSO miss is ~0.75 ms -- decompile
  0.09, D3DCompile from the disk cache 0.11, CreatePSO 0.56, PSO_TIME=1 -- but a first D3DCompile is 10-40 ms; 15
  of them = a 26 FPS window). make_release.py now packs work\shadercache (DXBC is hardware independent, keyed by
  the HLSL): a player starts with this machine's ~2000 compiled shaders. One Axe window at 23.9 (37.8M vertices,
  the vertex-fetch worker saturated) did not come back in 3 more Axe runs.
- 60 FPS (interp on, vsync on, PAIN_FI_STATS, gameplay blocks only): 0.2-1.3 % of the real frames arrive 37-50 ms
  apart (absorbed by the present queue's ~50 ms slack), 0-3 per 900 later than 50 ms. [FI-D] (DXGI frame
  statistics) is meaningless in the test windows (unfocused, DWM-composed, second monitor: queue 114-162).
- 60 FPS image: Jarvis' feet and hands came out torn or missing in the midpoints (fiseq dumps): swinging limbs move
  on an arc, the SPU re-culls skinned meshes (no vertex history), parts like the shoes do not pair across frames,
  and where the two warped samples agreed on the background nothing fell back. PAIN_FI_OBJHOLD (default 1):
  fi_camv tags the pixels where N has a moving object (FI_OV) with 64000 and gives no other pixel an object
  vector; fi_synth shows N there as it is (blue in PAIN_FI_OVDBG). Characters, the train, the worker are sharp
  (30 FPS motion), the scene around them interpolated. Tried first and left off: PAIN_FI_OBJDIS (a lower
  disagreement band on object pixels; falling back to N at x lost the feet, to N along the vector left them ragged).
- Launch (camera jolt): the gym floor's logo came out garbled in the midpoint; the camera vectors were right
  (PAIN_FI_CAMTRUST=5 made it clean; PAIN_FI_CAMDBG=1 prints per real frame whether they are on) but lost to the
  block matching. CAMTRUST default 0.6 -> 2.0: paired eval in flight Downtown -1.4 %, Gym -4.2 %, Axe -0.2 %
  (5.0: Axe +4 %, the foliage). [FI-SEQ] lines now name each dumped present's frame.
- The renderer stall, caught ~8 times tonight (4 in a row in one series, 2 of 4 fiseq runs in 60 FPS, none in
  20+ other boots: it comes in bursts): early in the boot the guest stops requesting flips (cellGcm flip count
  frozen) while its draws keep coming; the walker records them, the per-frame vertex ring fills (VBFULL path:
  getenv on every draw, now cached) and everything after is dropped; PERF lines stop; the replay thread idles.
  The watchdog never fired (it needed >= 10 guest flips a second). Now: 'flowing' also counts the backend's
  presents, and 30 s with no flip and no present at all counts as a stall (report + profile; a boot that never
  drew a menu still exits 75 for PlayPain760.cmd to restart). The report also prints the display buffers and
  the backend's state (rsx_d3d12_stall_report: pending draws per render target, ring fill, presents). Root cause
  (why the guest stops flipping at the network-init -> front-end hand-over) still open; next: read a stall's
  [stuck] / [stuck-d3d] report and stall_prof_<n>.txt.
- Slow mode seen twice more in ~45 runs (a whole run at 21-24 FPS, also with only Firefox busy). PAIN_PROF_SLOW=26
  in the 60 FPS matrix caught none; open.

## The renderer stall: FOUND and FIXED (27 Nov, ~03:10)
- PAIN_WATCHDOG_LOG=1 (per second: guest flips, backend presents, last draws, run) on a caught stall: the guest
  requests ~30 flips a second all along, but the backend presented 27/s at t=1, 8 at t=2 and NONE from t=3 on. The
  watchdog report: the walker runs the game's command lists normally (calls into 0x6A5B98 etc. from the ring at
  0x10000-0x14000), 7984 pending draws to the display buffer + 205 to 0xF10000, MAX_DRAWS (8192) reached, vertex ring
  and index ring full, 37 presents in the whole session.
- Cause: rsx_d3d12_backend_present (the flip-driven present) began with `if (s_clear_presents > 0) return;` -- once a
  display CLEAR had presented a frame (the clear-boundary path written for other titles), flip presents were off
  for good. In PAIN that path almost never fires, but during the network-init screen a display clear can find a
  batch with display draws and a flip since the last present: it presented once or a few times, and from then on
  nothing was ever presented again. The 39 FPS seen in PERF was only its last line (PERF stops with the replay).
- Fix: the gate holds only while clear-boundary presents keep coming (the last one < 500 ms ago); then flip
  presents take over again. Validated: 20 / 20 boots in 60 FPS mode healthy, one of them logged the trigger
  ([clear-present] #1-#4 at guest flips 68-71) and went on into the level at 30 FPS -- before, that boot stalled.
  The October suspicion (a FIFO hand-over between the two renderers) was wrong; the GCM side was fine.
- The watchdog now also logs its state on demand and, besides its old rule, counts 30 s without any flip or
  present; the stall report (gcm_stuck_report + rsx_d3d12_stall_report) stays for whatever comes next.
- The MovieLot "frozen image" of 28 Oct (user session) had the same signature and is very likely the same bug.


## Trophies, F2 trophy list, saves (27 Nov, morning)
- Saves work: leaving a level (module_stop) starts the game's "Pain_Auto_Save" thread -> cellSaveData AutoSave2 ->
  SYS-DATA rewritten (user session of 28 Oct: Museum free play stats, high scores DTtutorHSv1, C_* unlocks --
  characters / outfits earned in play: C_Santa's Helpe, C_BrockLee, C_Daxter, C_FatPrincess...). The test driver
  kills the process inside the level, so test runs never save (SYS-DATA still dated 28 Oct after the night).
- Trophies were broken: every boot logged "sceNpTrophyGetTrophyInfo failed: status = 0x80551605" and nothing was
  ever unlocked. The HLE wrote SceNpTrophyGameDetails host-endian: numTrophies 32 read as 0x20000000; PAIN's
  registration thread (0x14271C -> 0x1423DC; trophy object = [[toc-0xD14]+0x43C], context at +0x1F4, handle at
  +0x1F8) sized its per-trophy table as numTrophies * 8 = 0 bytes and its GetTrophyInfo loop trampled the heap, its
  own context field included -> INVALID_CONTEXT, teardown (DestroyHandle), every later trophy call failed.
- sceNpTrophy rewritten where it matters: the real set is read from /dev_bdvd/PS3_GAME/TROPDIR/NPWR00196_00/
  TROPHY.TRP (TROPCONF.SFM: 29 trophies, 4 gold, 8 silver, 17 bronze, none hidden, no platinum; TROP.SFM / TROP_02
  fr / 03 es / 04 de / 05 it: names and details, UTF-8); GetGameInfo / GetTrophyInfo write the guest structs
  big-endian with the firmware layouts (0x498 / 20 / 0x488 / 16 bytes, CellRtcTick timestamps); the error codes are
  the firmware's 0x800229xx (the game compares HIDDEN 0x80022913); UnlockTrophy queues a notification and awards a
  platinum when a set has one. Unlocks persist in work\gamedata\trophies\NPWR00196.json (as before).
  Now: no trophy error at boot, "trophy pack NPWR00196_00: 29 trophies".
- Overlay: F2 opens the trophy list (rsx_d3d12_backend.c, same GDI -> D3D12 path as F1): title, n/29 and %, counts
  per grade, progress bar, 6 rows a page (icon from the TRP -- greyed while locked --, name, unlock date or
  "Locked", grade, description), arrows / PgUp / PgDn / Home / End, F2 / Esc close. An unlock shows a PS3-style
  notification top right for 5 s (icon, "Trophy unlocked", grade, name), one at a time, held while a panel is open.
  Texts follow the overlay language (F1 setting, Auto = Windows). Icons are decoded by the port's WIC hook
  (g_rsx_png_decode = pain_png_decode, pain_mods.cpp). TROPHY_TOAST_TEST=<id>:<s> shows a notification <s> s in
  (no unlock); work\trophy760.ps1 drives the check (PrintWindow grabs, F2 / PgDn posted to the window).
- Not verified yet: a real unlock in play (no trophy is quick to earn).


## Every game mode at 30 and 60 FPS, 2K (27 Nov, afternoon)
- work\modes760.ps1: 45 modes (single player, multiplayer with Character2 = Kenneth) x 30 / 60 FPS at res_scale 2,
  launches aimed high, verdict on the play only (OK / DROPS / SLOW / STALL / NOLEVEL), one line per run in
  work\modes760.log. [FI-LATE] (PAIN_FI_STATS) now also gives the texture creation / decode time of a late frame.
- MAX_DRAWS 8192 -> 16384. MovieLot's heaviest frames (debris + shadow passes) go up to ~16,000 draws; every draw
  past 8192 was DROPPED, the display pass with them, so the flip had nothing to present: 0.1-3 s frozen images in
  MovieLot (FreePlay2, Cratetastic) and the MP TRAUMA / CallTheShot rounds (4-6 s). Found with the new
  [nodisp-flip] log (a flip whose batch has no display draw); draw_slot_free() now logs [draws-full] once per frame
  if 16384 is ever exceeded. Cost: the per-draw constant buffer is 264 MB of upload memory.
- FI on/off hysteresis: on at >= PAIN_FI_MIN_DRAWS (500), off after 8 frames under 125. Light scenes (Playground,
  HotNCold, ClownToss: 450-600 draws) toggled the interpolation every few frames and each restart rebuilt the
  present queue's slack: 90-140 ms hitches at 60 FPS only. [FI-ON] logs the transitions (with PAIN_FI_STATS).
- Texture SRV slots (vp_upload_tex_slot) were written at heap slot 1 + ts (ts up to 2047), INSIDE the per-draw
  windows (DRAW_SRV_BASE 32 + d * 16): a texture uploaded mid-prepass overwrote an earlier draw's unit with its own
  2D view. Moved to TEX_SRV_BASE (after the windows). Possibly the "character turns grey" reports.
- srv_write_ex keeps what each draw-window slot holds and skips identical writes (s_srv_gen bumped by every release
  of a sampleable resource voids it; SRV_CACHE=0 off): ~85 % of the writes kept in a busy CallTheShot round, srv
  0.15 -> 0.07 s/s, render_frame 0.32 -> 0.22 s/s; CallTheShot 30 FPS from 22-24 to a steady 30. PERF prints
  "srv ... N written M kept".
- HUD held at 60 FPS (PAIN_FI_HUDHOLD=1, default): PAIN draws its scene offscreen, copies it to the display with one
  full-screen draw that samples it, then the HUD without a depth test. Those HUD draws go into FI_OV as still
  objects (mv_pass mode 3: no depth test, identity motion), so fi_synth shows them as in N: the score digit was
  smeared over the moving scenery in the midpoints. Also: a still pixel whose content changed (zero vector) shows N
  from a much lower disagreement (band 0.06-0.2) instead of averaging old and new (timer digits doubled).
  PAIN_FI_HUDDBG=<frame> lists the frame's last 160 draws.
- Textures are created with D3D12_HEAP_FLAG_CREATE_NOT_ZEROED (fallback without): -10-15 % only; a level's first
  frame still spends 200-300 ms creating ~300 textures (FI-LATE "create ..., of it upload buffers ...").
- PS3_FTRACE now has the host presents (PRESENT, a = draws, b = 1 midpoint / 2 real after a midpoint), the fence
  waits after them (GPU_WAIT) and the flip-path render_frame (GPU_ENCODE, a = draws, b = has display).
  work\ft_presgap.py: present gaps, flip requests inside (regular = host's fault, none = the game's);
  work\ft_gaps.py: per-thread blocked time during guest flip gaps.
- Not the renderer:
  - CrateShoot, SuckMode, Bombshell are PlayStation Move modes: without a Move the game reopens "connect the
    motion controller" (cellMsgDialogOpen2) every frame, 24-27 FPS. Not playable anyway.
  - PAINball (MP): two ~360 ms game stalls at every turn change (~20 s apart): the main thread runs ~180 ms of its
    own code and waits ~120 ms on sc 130 @0x52450C (the Havok event queue) with the SPUs nearly idle. Open.
  - Museum FreePlay3 (Kenneth): many 50-60 ms frames at 30 and 60, game side. Open.
  - PAD_FILE (the test driver's input file) can block cellPadGetData 120-220 ms (fopen/truncate under the
    antivirus): test-only; "[cellPad] slow GetData" says which part was slow.
- NOLEVEL / STALL in the autorun: Downtown Bowling (single player: level script runs, 2D screen only, an SPU
  halted after 256 identical DMAs), Darts (null reads, no level script), Fortress, SmashLab, MP Museum Fortress
  (level script never starts). Not yet tried through the real menus.
- Through the real menus (work\menu760.ps1 + press760.ps1): Downtown single player lists PAINdemonium, Explosives,
  Mime toss, ..., Cruel Bowling -- no Darts, no Fortress (those level folders are not offered in single player).
  Cruel Bowling ("Entrainement au bowling") hangs after its loading screen: the Cruel Bowling DLC's data is not in
  the repository, only its licence -- Configurations/TrophyData/Bowling/eBowlingTrophyData.bin is missing (open
  FAIL; the other TrophyData files are encrypted, a stand-in is read but does not help) and so are the mode's
  how-to-play strings: the screen shows "SCENE TEST" with "0" for every text, the main thread loops in the text
  layout (func_0019C63C / 0019BFF0 / 0019BD50, reads through a NULL string, null-write from func_0009A13C) and
  never polls the pad. The SPU halts logged then ("256 identical transfers") are the idle policy module after
  30 s, a symptom. Multiplayer Bowling works. SmashLab* licences (EDAT) are not there either (open FAIL).
- Texture upload ring (TEX_UPLOAD_RING_MB, default 48 MB per back buffer x 4, persistently mapped): new / changed
  textures are staged in the region of the frame being recorded instead of a committed upload buffer of their own;
  a region is rewound at its frame's allocator reset; what does not fit falls back to the old buffer. MovieLot's
  first level frame: texture creation 212 -> 119 ms (the rest of that ~680 ms frame: 65 first PSOs, the game).
- Museum FreePlay3's 50-60 ms frames (3,800 draws) are game side: render_frame ~4 %, guest ~96 %.

## CPU pass: the lock-line lock, one hot guest line, what did NOT matter (27 Nov, evening)
- Starting point (idle-ish machine, 07.60 Downtown standing view, ~21 M verts, `work\ab760.ps1`): the heavy view
  already holds the 33.3 ms vblank cap -- mean frame 33.3 ms, 1.8 % of frames > 34 ms (4 runs), main thread
  RUNNING only ~10.4 ms a frame (the rest is the sem-2 limiter wait, ~18 ms, + ~3 ms on the Havok event queue
  sc130@0x52450C + ~2 ms of usleep polls). The "34.0 ms / ~0.7 ms to find" of the earlier sessions was measured
  on a busier machine / before the 28 Oct-27 Nov work. So on an idle machine the frame time cannot move any more
  (it is the limiter); what a CPU change buys is headroom -- fewer missed frames, and more so under load.
  `work\ft_heavy_sites.py <trace> 34.3` on the rare long frames (1-3 %): main running 24-27 ms, 5.6-8.4 ms on the
  Havok event queue (game side, not understood).
- Measuring a CPU change honestly: process CPU of a 30 FPS-locked run is flat to +-1 % (`work\cpuab760.ps1`, now
  takes `EXE=` per config like ab760), and the frame time is capped. The sensitive bench is LOADED: 6 busy-loop
  processes (scratchpad `burn.ps1`: `while($true){}` x6, ~6 of the 16 logical CPUs, Steam-Deck-like pressure) +
  `ab760.ps1 -Rounds 4` per config, summarised by the new `work\ab_summary.py <names>` (mean frame, % > 34 ms,
  % > 40 ms from the FLIP_REQ instants). Run-to-run noise there is ~+-0.3 ms on the 4-run mean.
  `work\prof_classes.py` / `work\prof_global.py <prof> <map> <cpu.csv>`: PAIN_PROF samples grouped by thread class
  (job 203 lanes, MainSpurs lanes, Havok pool, main, RSX, replay) / by SPU-runtime vs lifted SPU code vs PPU guest,
  weighted by each thread's OS CPU.
- FOUND: ~50 000 PPU stores a frame took the lock-line slow path (a guest line an SPU ever GETLLAR'd stays marked
  in the sticky bitmap forever), ~330 cycles each (rdtsc, PAIN_COHSTAT build): the global spinlock + a walk over ~30
  registered SPU contexts (malloc'd list, each context's cache line owned by another core) + a walk over the 24
  PPU contexts. 91 % of them are ONE guest line, 0x00EB6200 (PPU thread 3, `func_000EDD10` = the job-descriptor
  writer, 7 stores a call; SPU image 2 PUTLLCs the same line ~12k/s), and only ~9 % of the stores found a context
  that currently holds a reservation on their line. Profile before: main thread `spu_coh_notify_write` 5.6 % +
  `ppu_resv_break_line` 2.4 % + `spu_lockline_lock` 2.3 % of its running samples; Havok pool `spu_lockline_lock`
  8.8 %, job-203 lanes 1.8 %.
- Fixes (ps3recomp\runtime\spu\spu_coherency.c/.h, ppu\ppu_loader.cpp VM_WRITE_COH):
  * the registered contexts are a dense slot array (no malloc, per-thread slot hint) + a COUNTING FILTER
    (`g_spu_coh_held[4096]`, hashed by line) of the line each slot last reserved (never cleared on PUTLLC: a
    superset of the live reservations; resv_ea/resv_valid are only set by GETLLAR right after spu_coh_reserve).
    spu_coh_notify_write(_except) = one count lookup; only a hit does the old exact check.
  * PPU plain store to a marked line nobody holds: no lock, no notify -- store, full fence, re-read the filter; if a
    GETLLAR published a count in between, take the lock and notify. Dekker-style: the SPU publishes with a locked
    add BEFORE it copies the line, so either its copy contains the store or the PPU sees the count. A PPU thread
    preempted between the first filter read and the store is the only hole (PUTLLC compare/commit window), ~1e-6/h.
    Plain PPU stores to marked lines no longer call ppu_resv_break_line (it was a side effect of sharing the
    notify; the general plain-store break, PPU_RESV_STORE, is off by default anyway). SPU-originated writes and
    stwcx still do.
  * spu_lockline_unlock: plain release store instead of a locked exchange (x86 TSO).
  * PPU store cost 334 -> 154 cycles (rdtsc, held-line path, with the instrumentation's own overhead); the new
    lock-free path was not timed separately.
  Result: idle bench missed frames > 34 ms 1.8 % -> 0.8 %, > 40 ms 0.2 % -> 0 (4+4 runs, small sample);
  LOADED bench mean frame 36.1 -> 35.2 ms, missed > 34 ms 48 % -> 41 %, > 40 ms 12.5 % -> 8.6 % (4+4 runs, all four
  new runs better than all four old ones; repeat of the new build: 35.5, 35.3, 34.9 ms). Process CPU at 30 FPS: no
  measurable change (475 -> 473 %). over 40 boots to the level on the new build; the "slow mode" (21-23 FPS for a whole run) was seen once in ~12 runs
  of the old build and once in ~45 of the new one (a SPU_LOCK_SPINS=256 test under load) -- not conclusive either way.
- Also kept, neutral within noise (kept because free and safe): SPU_WrEventAck without the global lock (every
  event_status producer now ORs atomically, the ack ANDs atomically); a (address, size) -> fingerprint cache with a
  byte-for-byte copy compare in front of the serial FNV of the whole SPU image that every Havok task dispatch
  re-hashed (SPU_FP_CACHE=0 disables). cpuab: -0.5 % CPU each, loaded bench: same 35.5 ms.
- Tried, measured, dropped: spin threshold of the lock 4096 -> 256 pauses (same frame time, one slow-mode run);
  sub-millisecond guest usleep spinning without SwitchToThread (loaded: 35.2 vs 34.9 ms, slightly worse).
- Also under load (6 burners, 3 runs each, interleaved, ambient load higher than before so the absolute numbers are
  worse): fewer host SPURS lanes is worse, not better -- default (SecondSpurs:1,MainSpurs:2) 38.6 ms mean, > 40 ms
  29 %; SPURS_EXTRA_SPUS=SecondSpurs:1  40.1 ms / 48 %; =none  43.0 ms / 45 %. The extra lanes stay.
- Looked at, not done (each < 1 % of the process CPU in the profile, below what the benches can resolve):
  * SPU runtime overhead is ~18 % of the running CPU (0.36 of ~2 cores in the profile): spu_run_with_halt (the
    inlined SPU_DRAIN hop loop; `spu_tailret_enabled()` is an out-of-line call per hop), spu_wrch 2.4 %,
    spu_take_interrupt 1.5 %, mfc_submit/mfc_do_transfer 1.3/1.2 %, spu_rchcnt 1.0 %, indirect branch slow path
    0.9 % (its memo only covers WWS policy-module jobs, not taskset tasks), mfc_for (s_mfc_gen is bumped by every
    spu_mfc_release, which also runs twice per lifted job -- a no-op lookup under the exclusive lock the 2nd time).
    Lifted SPU code is 51 % of the running CPU, led by the native j203 loops (l10900 5.2 %, l10660 3.2 %).
  * Main thread waits (sc130@0x52450C, usleep@0x523954 / 0x1086A0): the sub-ms usleeps are precise (QPC spin), they
    are real waits for the SPU batches. mfc slot churn is per Havok task only (~25 / frame), job-203 lanes run in
    persistent policy-module contexts.
  * func_005A8E68 (the 07.60 handle check) is 3.8 % of the main thread, the rest of its profile is flat.
- Tools: work\ab_summary.py, work\prof_classes.py, work\prof_global.py, cpuab760.ps1 EXE=.

## Known-defect pass (27 Nov, night): Museum FreePlay3, first-frame textures, train streak
### 1. Museum FreePlay3 (Kenneth), 50-60 ms frames: game side, NOT fixed
- Tools: `work\musprof.ps1 -Name x [-Trace] [-Secs n] [-Env @{}]` (Museum FreePlay3 / Kenneth, aimed throws during the
  window, PAIN_PROF or PS3_FTRACE `L2:` + per-thread CPU), `work\musab.ps1 -Configs @{a=@{};b=@{VAR='v'}}` (interleaved A/B,
  frames > 34 ms from the FLIP_REQ instants), `work\prof_incl.py` (inclusive share per function on PAIN_PROF_DEPTH
  chains), `work\prof_leaf_under.py` (leaf symbols under one guest function).
- The scene: 3,300-4,000 draws, 6-7 M verts, process CPU ~450 %. PERF: render_frame 1-4 %, guest 96-99 %, tex/srv/pso
  ~0. So the renderer / backend is not the cost.
- Timeline (`ft_heavy_sites.py`, `ft_frame.py`, 93 frames >= 44 ms of 344): a heavy frame is 57 ms = the main thread
  RUNNING 35 ms (guest PPU code, normal heavy frames of Downtown: 10 ms) + 15 ms on the Havok event queue
  (sc130@0x52450C) + 5 ms of usleep polls. The frame is two serial phases: a Havok SPU batch (job-203 lanes and the Havok
  pool 70-100 % busy for ~15 ms, the main thread waiting) and then ~29 ms of main-thread PPU code with the SPUs idle.
- Main-thread profile (PAIN_PROF_DEPTH): flat, 36 % inclusive under the recursive Havok dispatcher func_00530F60 /
  func_0052E5C0 (hkp world step, 0x52xxxx-0x56xxxx), hottest leaf func_0054B7C0 7 % of the busy samples, then
  func_0015C184 / func_0050C504 3 % each; runtime helpers (vm_write32, ps3_indirect_call_impl, vmx_*) < 6 % in all. No
  hot spot to fix: it is Havok with a lot of rigid bodies on both the PPU and the SPUs.
- Knobs tried (4 interleaved runs of 20 s, mean frame / frames > 34 ms of ~500): base 40.7 / 37.8 ms, 205 / 204;
  PAIN_MAIN_PRIO=1 38.2 / 39.9 ms, 198 / 234; PAIN_PLACE_NEW=1 38.0 / 38.3 ms, 194 / 208. All inside the noise; nothing
  kept. Remaining lever = the PPU lift's generated code / the SPU lift (structural, see "Two more MainSpurs host lanes").

### 2. First frame of a level: texture creation 157-249 ms -> 33-35 ms (placed resources)
- Every new guest texture was a committed resource (a video-memory heap of its own, ~0.4-0.7 ms). Now `tex_pool_alloc`
  (rsx_d3d12_backend.c, after `s_d3d`): first-fit free lists over default heaps of TEX_HEAP_MB (64, created on demand,
  ALLOW_ONLY_NON_RT_DS_TEXTURES | CREATE_NOT_ZEROED), textures are `CreatePlacedResource`d in them (4 KB placement for
  textures <= 256x256 when the runtime accepts it). A block freed by a replaced texture is reused FRAME_COUNT + 2
  presents later and the new texture gets an aliasing barrier. Bigger than a heap / any failure: the old committed path.
  TEX_HEAP_MB=0 disables. Log: "[D3D12] texture heap n: 64 MB (pool .., .. in use)".
- Measured with `work\firstframe.ps1` (Museum FreePlay3, the FI-LATE line of the level's first frame, 3 runs each):
  before: create 199 / 249 / 157 ms for 364 textures, frame 1558 / 890 / 751 ms (second frame, 149 textures: 255 / 62 / 58 ms
  of creation); after: create 34 / 35 / 33 ms, frame 626 / 627 / 626 ms (second frame: 2.3 ms of creation, 100 ms).
  What is left in the first frame: 45 PSOs, the game's own loading, and ~19 ms of per-texture upload buffers once the
  48 MB-per-frame upload ring is full (kept: a bigger ring costs 4x the upload memory).
- Checks: boot_stress 4/4 healthy, menu capture identical (only the FPS counter differs), Downtown level capture: the
  only differences are animated props (police car, dog: the faster load shifts the animation phase; old vs old is
  bit-identical), 40 s of aimed throws in Museum FreePlay3 without a problem.

### 3. 60 FPS: the stripes beyond the train's tail (FIXED)
- Repro: `work\fitrain.ps1 -Name x -Count 12` (Downtown FreePlay start view, interpolation on, no launch: the elevated train
  passes on the right; PAIN_FI_SEQ dumps), `work\fi_pairdiff.py <dir> <i> x y w h [zoom]` (a mid | the next real | |diff| x4),
  `work\fi_strip.py` (the same region over consecutive presents). The mid is held at N on the train (OBJHOLD), so mid vs the
  next real must be identical there: it was not -- a 3-5 px band right beyond the tail (the train moves ~7 px a real frame
  there) showed N-1's white/black stripes, ~550-650 differing px around the train, 4 of 4 pairs.
- Cause (fi_camv, the "Held objects" test): a background pixel whose N-1 sample (4x4 footprint) touches a moving object of
  N-1 and N's does not shows N alone (u 60512), and the reverse N-1 alone (60864). Within ~2 px of the held object's edge
  BOTH footprints touch an object, no rule applied, and the pixel blended N-1's train in. Now, when both touch, the CENTRE
  pixels decide (N-1 has the object under the pixel, N does not -> N alone; the reverse -> N-1 alone).
- Result: differing px around the train 652 / 547 / 577 / 577 -> 176 / 187 / 196 / 211 (the rest is the interpolated
  background itself); at the tail 210 -> 3 px. fieval760 (interp/blend, lower is better; run-to-run noise ~0.1): Downtown old
  0.421 / 0.401 vs new 0.389 / 0.397, Gym 0.430 / 0.559 vs 0.590 (one run lost: noise). Jarvis' limbs in mid-flight
  (fiseq Downtown) intact, no torn arms or legs. `fieval760.ps1` takes `-Exe` now; `work\fiab_train.ps1` is the A/B.

## Havok / CPU pass 2 (28 Nov): PGO is the lever; -O3, function order, thread priority are not
- Question: where does the game's Havok time go on the main thread (Museum FreePlay3: 50-60 ms frames; PAINball turn
  stops)? The profile is flat (func_0054B7C0 5.8 %, then < 4 % each; ps3_hle_call 3.2 %, ps3_indirect_call_impl 3.1 %,
  vm_write32 1 %, the already-native handle check 3.8 %). Nothing to fix by hand, so the whole-program levers were tried one
  by one, each against the same bench: `work\musab.ps1 -Configs @{x=@{}} -Rounds 4 -Exe <exe>` (Museum FreePlay3, Kenneth, aimed
  throws, 20 s per run; exes kept in the git-ignored `port\build760_exes\`). Idle machine, 4 runs each:
  | exe | mean frame | main thread running / frame | frames > 34 ms |
  | base (ThinLTO, AVX2, -O2) | 36.6-36.8 ms (one odd run 35.2) | 13.1-13.4 ms | 167-173 of ~545 (31 %) |
  | LTO backend -O3 (`/opt:lldlto=3`) | 36.4-36.6 | 13.1-13.5 | 166-172 |
  | hot functions first (`/order:@list`, 3178 sampled symbols of Museum + Downtown PAIN_PROF runs, applied: hot code at
    0x140001000 instead of spread over 370 MB) | 36.6-37.0 | 13.1-13.4 | 165-177 |
  | PGO, lifted EBOOT PPU code only | 35.3-35.5 | 11.3-11.7 | 146-153 of ~557 (27 %) |
  | **PGO, EBOOT PPU code + runtime + lifted SPU code (kept)** | **34.7-34.9** | **10.9-11.2** | **115-124 of ~570 (21 %)** |
  The mean frame noise of the bench is ~0.1 ms, the missed count +-4 (the first run after a fresh link can be an outlier:
  page cache). -O3 and the function order changed nothing: the heavy PPU code is neither short of optimisation level nor of
  i-cache/iTLB locality. PGO cuts the main thread's running time 13.2 -> 11.0 ms (-17 %), which is what removes missed frames.
- How (port\CMakeLists.txt, clang IR PGO, three-step cycle; ~10 min per build, `work\pgo_train.ps1` for step 2):
  1. `cmake -S port -B port/build760_pgogen ... -DPAIN_PGO=GEN` (instrumented exe + clang_rt.profile; a watcher thread in
     port\pain_prof.cpp writes the .profraw when the file named by PAIN_PGO_DUMP appears, the game is normally killed by its
     scripts so the atexit write never runs). The instrumented exe still runs Museum at ~26 FPS.
  2. `work\pgo_train.ps1 -Exe <that exe>`: Museum FreePlay3 with aimed throws 45 s + Downtown FreePlay start view 45 s (boot and
     front end are in both) -> `llvm-profdata merge` -> work\pgo\merged.profdata. Copy it to `port\pgo\pain760.profdata`.
  3. `-DPAIN_PGO=USE -DPAIN_PGO_PROFILE=...` (this is now the default whenever `port\pgo\pain760.profdata` exists, so a plain
     configure + build gives the PGO exe). `PAIN_PGO_ALL=OFF` limits it to the lifted EBOOT PPU sources. The per-level PRX modules
     (port\prx760) are never instrumented nor profile-built.
  The exe is 371 MB instead of 387 (cold code is built for size). The profile is tied to the lifted sources: after a re-lift (or a
  change of work\recompiled760) functions whose hash changed silently lose their data (warnings are off) -> retrain.
  Risk accepted: code never executed during training (modes not played, e.g. Darts) is treated as cold -> size-optimised. It still
  works the same, only a few % slower there; retrain with more scenes (pgo_train.ps1 scenes) if one of those modes becomes heavy.
- Checks on the PGO exe: boot_stress 4/4 healthy (front end up, 136 draws, 30 FPS); main-menu RSX capture vs the base exe:
  0 pixels differ; Downtown FreePlay level capture (RSX frame_01 backbuffer): only the FPS counter differs (375 px).
- LOADED machine (6 busy-loop processes, `work\burn760.ps1`, Downtown standing view, `work\ab760.ps1`, ~238 frames per run):
  frames > 34 ms: base 77 / 78 / 100 (34-45 %); PGO 19 / 45 / 2 and, repeated, 2 / 6 / 21 / 13 / 40 (mean 7-8 %, run-to-run spread is
  large). Thread levers on top of PGO, all inside the noise or worse: PAIN_PRIORITY=above 4 / 6 / 26 first, then 5 / 1 / 31 / 92 / 38
  (mean 14.7 % vs 6.9 % for the same exe without it, 5 interleaved runs each); PAIN_PRIORITY=high 19 / 17 / 32; PAIN_MAIN_CORE=2
  35 / 18 / 38 (PGO without: 19 / 45 / 2). Not made default. (PAIN_MAIN_PRIO of the Museum note no longer exists in the source.)
  The main thread's waits under load are the same as idle ones (Havok queue sc130@0x52450C 6-9 ms, usleep polls 2.5-5 ms, handle
  check already native): nothing separate to fix there.
- Not done / looked at: ps3_hle_call walks a 256-entry handler table and the PRX export registry linearly per call, and
  ps3_indirect_call_impl carries ~25 diagnostic env checks per call (each a predictable branch): ~6 % of the main thread together
  before PGO; a flat table + fast path would gain at most ~1 ms of a heavy frame, below what the bench resolves reliably next to PGO's
  2 ms. PAINball's two ~360 ms stops per turn change were not profiled separately (same Havok code, same exe).
- Tools: work\pgo_train.ps1, work\burn760.ps1 (-Count n / -Stop), `-PgoDump` of musprof.ps1 / cpuprof760.ps1, `-Exe` of menu_shot.ps1.

## Replays: the cache partition had no host folder (28 Nov, evening)
- Symptom: the in-game replay could not be turned on. The log showed the one failing open of the boot:
  `[fs] open FAIL '/dev_hdd1/cache/PAINV1/REPLAY.DAT' -> '../game/disc/cache/PAINV1/REPLAY.DAT' (flags=0x241)`.
  PAIN mounts its system cache (cellSysCacheMount 'PAINV1') and creates REPLAY.DAT there, the replay buffer that the
  `pain_replay2hd` thread writes. PS3_HDD1_ROOT was never set for PAIN, so /dev_hdd1 resolved into the read-only disc
  tree (game\disc\cache, which does not exist) and the replay system stayed off.
- Fix (port\main.cpp, 07.60 defaults): `PS3_HDD1_ROOT=../work/hdd1`. cellSysCacheMount creates work\hdd1\cache\PAINV1
  on the first boot and answers RELAYED afterwards; REPLAY.DAT opens (fd 3). Gitignored (work/*), not packed in releases
  (created at run time). Checked: two autorun boots (created, then kept; level loads), menu_shot boot to the main menu.
- Not checked here: saving and watching a replay in game (autorun levels never save one: "Level was loaded through
  autostart, not saving replay"). Video export to the XMB (cellVideoExport / cellRec, PainVideo.mp4) is a separate path.
- Also fixed: menu_shot.ps1's default -Exe had a backspace character instead of `\b` (port<BS>uild760).

## Bring your own game: InstallPain.cmd (28 Nov, night)
- The releases and the repository no longer carry the base game. Each player builds `game\disc` from their own copy
  of PAIN (Europe, BCES00548) with `InstallPain.cmd` -> `installer\install_pain.ps1` (Windows PowerShell 5.1 only):
  a decrypted .iso (mounted read-only with Mount-DiskImage), a .zip holding one (the .iso is extracted next to
  `game\`, then deleted), or a folder dump. PARAM.SFO must say BCES00548; an EBOOT.BIN that does not start with
  "SCE" means an encrypted (raw Redump) image, refused with a clear message. robocopy /MIR, PS3_UPDATE skipped, then
  every file is checked (size + SHA-1) against `installer\disc_manifest.txt` (224 files). PlayPain760.cmd starts the
  installer when `game\disc\PS3_GAME\USRDIR\EBOOT.BIN` is missing.
- A clean disc image matches our old `game\disc` file for file (225 files incl. the firmware PUP). The ~8000 extra files
  that `game\disc` held were the 03.43-era install written into the disc tree: not needed.
- `game\update760_install` is not shipped either: on the first launch the game installs its data from the disc's
  CacheData.pak into it by itself ("PAIN va installer les donnees de jeu sur le disque dur", CacheFlags\CacheDone.flg,
  7772 files / 866 MB). The 275 extra files of the old shipped folder were copies of update760 overlay files, unused.
  The first boot after an install shows the 07.60 "Zoom aerien" tip once.
- Releases are now 2 assets: REPAIN-760-1-programme.zip (+ installer) and REPAIN-760-2-update.zip (game\update760,
  the 07.60 update data with the DLC licences).
- Checked: installer on the user's .zip / a folder / bad inputs (no .iso in the zip, no PS3_GAME); a from-scratch
  install (both zips into an empty folder, installer, first launch, second launch into Downtown, capture OK, default
  /dev_hdd1 = ../work/hdd1 with REPLAY.DAT open).
- Test pitfall: PS3_VFS_ROOT pointed elsewhere breaks the lifted level images (`<vfs root>/../prx760_lifted`): test a
  different disc by swapping the `game\disc` folder, not with PS3_VFS_ROOT.

## Saves: "Save Data is corrupted" loop on the second launch (29 Nov)
- Players' report: frozen on "This game saves data automatically..." on every launch after the first. Log: Pain_Auto_Load
  -> AutoLoad2 'NPUA80073PAINSAVE' (isNewData=0) -> the game's stat callback prints "SYS-DATA is not found", returns
  ERR_BROKEN (-3) -> "Save Data is corrupted. Press Yes to Retry Loading or No to Delete existing Save Data." ->
  cellMsgDialog auto-answered YES -> the same load again, forever. (The folder name NPUA80073 is the game's own choice.)
- Cause: a save folder with PARAM.SFO but no SYS-DATA. cellSaveData wrote PARAM.SFO right after the stat callback and the
  data files afterwards, in place: a game closed (or a write failing) in between left exactly that.
- Fixes (ps3recomp cellSaveData.c, cellMsgDialog.c):
  - atomic saves: built in `<savedata root>.staging/<dir>` (a copy of the current save + this operation), swapped in only
    after every file operation succeeded; on error the previous save is untouched;
  - a save the title calls broken is copied to `<savedata root>.broken/<dir>_<time>` first (once per session);
  - cellSaveDataDelete2 (the system "delete saves" list on hardware) deletes the save the title just called broken;
  - the third identical yes/no prompt in a row (each within 30 s) is answered the other way
    (`MSGDIALOG_NO_LOOP_GUARD=1` turns this off). PAIN then deletes the broken save and starts as a new profile (the
    online user agreement screen, as on a first launch).
- Checked: a PARAM.SFO-only save -> backup, YES, YES, NO, Delete2, new-profile flow; a real autosave (menus -> Downtown
  -> pause -> Quit, `PS3_GAMEDATA_ROOT` pointed at a test folder) -> "SAVE complete", staging empty, the new save loads
  on the next boot. Tool: work\freshsave.ps1 (runs the game from an empty working folder, worktest\).

## Borderless window (29 Nov)
- F1 "Borderless window" (setting `borderless`, default 0) and Alt+Enter (WM_SYSKEYDOWN VK_RETURN, bit 29) toggle it:
  WS_POPUP covering the monitor the window is on (MonitorFromWindow), off restores WS_OVERLAPPEDWINDOW at the saved
  rect (or a centred framed 1280x720 when the game started borderless). Applied at start when the setting is on.
- No swap-chain or device change: the swap chain keeps the internal resolution and DXGI stretches it to the window, as
  it already did for a resized window. Limit: on a non-16:9 monitor the image is stretched (no letterbox yet).
- Checked on the secondary (portrait 1440x2560) monitor: start borderless -> window = monitor rect, no caption; Alt+Enter
  -> framed 1296x759 at its old place; Alt+Enter -> borderless again; F1 shows the row (Display section). Test pitfall:
  toggling writes work\repain_settings.ini even under REPAIN_SET_borderless.

## Audio cuts on a 4-core / 8-thread laptop (29 Nov) -- hardening, not reproduced here
- Report: audio stutters and cuts "everywhere, especially in busy areas" on an i5-10300H (4C/8T laptop). The heavy views
  keep ~6.5-7 cores busy on this 8C/16T machine, so a 4C/8T laptop is saturated.
- Not reproduced: Downtown with a launch every 6 s, process affinity 0xFF (4C/8T) and 0x0F (2C/4T), PS3_MUTE: the device
  never ran dry (new underrun counter = 0) and the mixer stayed at 187.5 blocks/s. The "silent %" of AUDIO_RATE is NOT
  a cut measure: it follows the game state (all 0 in some runs, mostly silent in others, either config).
- Hardening anyway (cheap, standard):
  - WASAPI device buffer 20 -> 60 ms (`AUDIO_BUFFER_MS`, 10-500): the mixer may now be late 60 ms before a cut;
  - the cellAudio mixing thread is TIME_CRITICAL and registered with MMCSS "Pro Audio" (`AUDIO_NO_BOOST=1` = old);
  - guest threads with priority < 512 (was < 256) get THREAD_PRIORITY_ABOVE_NORMAL: Sony's libmixer threads (400-404)
    and PAIN's 8 stream decoders (401) now included (`PPU_BOOST_PRIO=<n>`, 0 = none);
  - the log reports device underruns every 30 s while they happen ("[cellAudio] N audio underruns (device ran dry)"),
    and AUDIO_RATE=1 adds the running total -- ask a player with cuts for that line.
- No frame cost: ab760 3+3 runs, frames > 34 ms 0.4 % (old settings) vs 0.1 % (new), mean 33.3 ms both.
- Tool: work\audiocut.ps1 -Mask <affinity> (underruns in a busy level on a limited CPU).

## Saves, take 2: the FIRST save of a new profile failed (29 Nov)
- After the atomic-save release a player had no save at all (only an empty savedata.staging). Reproduced with
  work\newprofile.ps1 (empty gamedata: agreement -> title -> tutorial -> pause -> Quit): PAIN's first AutoSave2 writes
  CONTENT_ICON0 (type 2) and CONTENT_PIC1 (type 4) with size 0 and no buffer, and process_file_op refused them
  (CELL_SAVEDATA_ERROR_PARAM) -> the save failed. THIS was the original cause of the "corrupted" saves: the old
  in-place code had already written PARAM.SFO and never got to SYS-DATA. Saves of an existing profile never write the
  icons, so they always worked (and the earlier test missed it).
- Fix: an empty write (size 0, no buffer) is a no-op for the content files and an empty file for normal/secure files.
  The swap also creates the savedata folder first (a first save failed the rename and fell back to the copy).
- Checked with newprofile.ps1: SAVE complete (icons -> 0, SYS-DATA 131072), clean swap, second launch LOAD complete.

## A 4C/8T laptop (i5-10300H + GTX 1650 Ti): what its logs say (29 Nov)
- The same player reports audio stutter (still after 2026.11.29b), a picture frozen after ~28 min, Speed Oocher
  freezing on a second load, and a black Pain Reunion (Gym) loading screen.
- Audio: with the 2026.11.29b build the log shows NO device underrun -- the cuts are the game producing its audio late
  (SCREAM / SPU side), not the device running dry.
- Speed Oocher: before the freeze, hundreds of "RemoveWorkload(wid=0|8) still BUSY" (SPURS workloads slow to shut down),
  then a FIFO recovery (the "<-- bad word" in [FIFODUMP] only marks where get stood; 0x00041680 is a valid method).
  Runs fine here (autorun PlatLabs SpeedOocherRule1Track1, 60 FPS).
- Pain Reunion loading screen (GymFreePlay): renders correctly here through the real menus (photos + sketched paper).
  Nothing failing in the player's logs (texture heaps grow normally); not reproduced.
- Tried: no extra SPU lanes below 12 logical processors. Measured with the new PAIN_AFFINITY=<hex mask> (process
  affinity, main.cpp) at FF = 8 logical processors, ab760 3+3: extra lanes 34.6 ms mean / > 40 ms 6.1 %; none 37.4 ms /
  31 %. Worse without -> reverted; the lanes stay on everywhere. 4C/8T here (a desktop CPU) already misses 26 % of the
  33.3 ms frames in the heavy view: such a laptop is below what this build needs in heavy scenes.

## Aiming reticle missing in Area 51 (29 Nov) -- reproduced, cause not found yet
- Report: the reticle "disappears pretty much all the time after a few launches" (Area 51 free play; the player's
  grab: Jarvis seated on the blue/white launcher with the "x2" badge, no reticle).
- work\crosshair.ps1 (no aiming): reticle present at every return to the aiming view, 4+ launches, 60 FPS.
  work\crosshair_move.ps1 (d-pad held up/left/right/down between launches) + work\xh_scan.ps1 (seat / ring pixel counts):
  the reticle is missing on that "x2" launcher and while Jarvis lies on the rail, present on the plain and "x5" rail
  launchers -- the SAME grabs at 30 FPS (interp 0) and 60 FPS: not the interpolation / HUD hold.
- Open: game behaviour for that launcher, or a draw we lose? Next: RSX capture (RSX_CAP) of a no-reticle aim frame vs a
  reticle one and diff the draw lists (the ring's texture / VP); ground truth would be RPCS3 on the same launcher.
- Found the reticle: fp 0x0D204801 (vs 25, 3 draws, a 186-vertex ring + 2 quads, blended, depth-tested), by bisecting
  the frame's programs with PAIN_FP_EXPR=float3(1,0,1) + FP_TEX_FP and the ring's green in a tight box
  (work\xh_bisect.ps1, cap_diff.py). In the "missing" frames the same 3 draws are there with the same state; painted
  magenta (crosshair_move.ps1 -Env), the ring FOLLOWS THE AIM: aim held up -> a thin line at the very top of the
  screen or gone above it; aim held down -> back at the lower centre. So it marks the predicted impact point and leaves
  the screen when the aim is high; PAIN keeps the aim between launches, hence "after a few launches" (stick drift up
  through a DS4 emulator would do it). Most likely the game's own behaviour, not a bug -- not compared with hardware.

## The picture frozen after 20-30 min (4C/8T laptop): a lost lock release in PUTLLC (29 Nov) -- fix NOT yet tested
- stall_prof_1.txt from the player (v29d, symbolised with port\build760_exes\v29d.map -- now archived with v29d.exe):
  ONE busy thread, an SPU task (image 8b4a39...) spinning in spu_lockline_lock / spu_wrch (a GETLLAR/PUTLLC poll that
  never gets the lock); the game's main thread waits in sys_event_queue_receive (func_005284D0 < func_00524028 <
  func_0043BD1C); everything else asleep. A deadlock on a guest lock word.
- Cause (the hole the 27 Nov CPU pass noted, "~1e-6/h" on an idle 8C/16T): PUTLLC memcmp'ed the line under the
  lock-line lock, then memcpy'd all 128 bytes; a PPU plain store on the fast path (line not reserved yet -> no lock)
  landing between the two was written over -- a lost update, here a lock release. On a saturated 4C/8T CPU the SPU host
  thread is preempted between memcmp and memcpy all the time, so the window is wide.
- Fix (spu_channels.c, PUTLLC commit): write only the 8-byte words the SPU changed, each with a CAS against the reserved
  value; a PPU store into another word survives, one into a changed word fails the CAS -> roll back the words already
  committed, PUTLLC fails, the SPU retries ("[spu] PUTLLC ... a PPU store landed in a word being committed").
- To do: boot_stress, matrix/ab760 (no regression), a long loaded run (PAIN_AFFINITY=FF + burn760) for the deadlock.
- Reproduced with the OLD exe (v29d) on this machine: work\soak.ps1 (Amusement Park, a launch every 8 s,
  PAIN_AFFINITY=FF, 6 burn760 busy loops): "renderer stuck" at t=813 s (~13 min). Same run with the fix: still to do
  (interrupted -- the user needed the machine). No regression at idle: ab760 3+3, 0.1 % vs 0.0 % frames > 34 ms;
  boot_stress 4/4.
- RESULT: the PUTLLC fix does NOT cure it. work\soak.ps1 with the fixed exe: stalled after 0.9 min and 8.9 min (t=68 s,
  t=543 s, in the level), 0 races caught. All three stalls (v29d and fixed) have the SAME signature: two SPU task
  images spin in GETLLAR loops -- 20b1b8b4... func_0000BE14 on line 0x60BE3900 (00000000 00000000 FFFFFFFF FFFFFFFF)
  and 8b4a39fe... func_0000C800 on 0x60BE3B00 (02000000 60BE3B00 00000004 00000006) -- while the main thread waits
  in sys_event_queue_receive (func_005284D0 < func_00524028 < func_0043BD1C < func_00432C50 < func_00433104) and every
  other thread sleeps. Everybody waits on everybody: a lost signal (who should write 0x60BE3900/3B00, or send the
  main thread's event?). Not a full event queue: SPU sends return EBUSY correctly, no FULL in the logs.
- The PUTLLC change stays (it closes a real hole, no cost: ab760 0.0 % > 34 ms, boot_stress 4/4).
- Next: reproduce with soak.ps1 (1-13 min, 8 logical processors + 6 burners) and SPU_EVT_STATS=1 / PS3_FTRACE on the
  main thread's queue (which SPU image feeds it, and when it stops), watch the two lines (SPU_ATOM_EA=60BE3900) to see
  who last wrote them; find what func_00524028 waits for.
- PPU_WWATCH on 0x60BE3900+0x280 (soakdbg1, 15 min, no stall -- the watch slows the game): the MAIN thread (tid 1)
  is the producer of both lines: func_00523904 / func_005239B8 store 0x60BE3944..394C (Havok job queue pushes), and
  func_0052858C stores 0x60BE3B00; the SPU tasks consume. So the lost signal is a job push or the SPU's answer.
- Tried: every PPU store to a marked line under the lock-line lock (PPU_COH_FAST=0, PUTLLC back to its full-line
  commit): still stalled (soaksafe1 at 4.6 min; soaksafe2 20 min clean). Not the cause either -> the fast path is ON
  again by default (PPU_COH_FAST=0 kept as a knob), the word-wise PUTLLC reverted.
- Open: the deadlock needs a run with the main thread's event queue traced (PS3_FTRACE / SPU_EVT_STATS without the
  heavy store watch) to see which completion event never arrives; candidates: SPURS taskset signalling, lv2 event
  queue wakeups, SPU interrupt mailbox (SPU_WrOutIntrMbox) under preemption.

## Fortress through the real menus (2 Dec): freeze, broken picture, no damage, process left running
- Freeze on "PICK YOUR DEFENSES" (picture stops, audio goes on): "FIFO resync (jump-park)" at the moment the
  popup opens, then the watchdog's "nothing presented". PAIN appends its main-memory command blocks over the
  self-JUMP park in place, with `put` left in the ring; a frame that takes more than GCM_PARK_GRACE_MS (50 ms)
  to build lost the rest of its commands -- its fence with them (the FIFODUMP already showed the park patched,
  `00041680`) -- and the game waited on that label for ever. New knob GCM_PARK_RESYNC (cellGcmSys.c, default
  on for other titles), PAIN sets it to 0 in main.cpp: the walker waits on a park, as the RSX does. Same
  signature as the "jump-park" loading-screen stalls of 23 Oct.
- Broken picture in Fortress (the 3D level never drawn, the HUD smeared over the defence popup) and freezes at
  the end of a turn: cellVideoOutGetResolutionAvailability answered 1 for res 129 (720p 3D frame packing), so
  PAIN took the TV for a 3D one and ran its "3D" modes (Fortress, Darts: the "3D" badge on the challenge card)
  in frame packing -- Configure resId=129, 1280x1470 display buffers, the second eye at y=750. The 3D modes
  (>= 0x80) are now unavailable unless PS3_VIDEO_3D=1.
- The fortress number never left 10,000: the five Fortress scripts (and only they) import libc abs()
  (NID 0x24C9E021), which had no alias -- "[hle] unresolved NID 0x24C9E021" on every hit, an unresolved NID
  returns 0, and the hit code (Area 51 func_70002518) does fortress[+0xC] -= abs(dmg), total[+0x4350] +=
  abs(dmg), player score += abs(dmg). abs() is now handled in pain_prx_libc_local.
- Closing the window (close button, Alt+F4, Escape) only set rsx_ok = 0 in frame_clock: the game ran on without
  a window until it was killed in Task Manager (several frozen copies piled up during the tests and loaded the
  CPU). frame_clock now ends the process.
- Still open: a freeze at the end of a Fortress turn, seen once more after the fixes above (2D, t=217 s, right
  after "Before Level reset"). The walker is not called any more (GCM_RATE stops) while frame_clock keeps
  looping in cellGcm_fifo_kick_wait; get stood on a JUMP (0x20314400 at 0x13068) with put wrapped to 0x10068.
  The main thread spins on ctrl->ref (lifted guest loop: while ((s32)(ref - target) < 0)).
- Tested on the 07.60 v29d release with byte patches of the same four changes (FixFortressFreeze.ps1, user
  machine: RTX 3070): Area 51 Fortress plays, the defences are picked, the level renders, hits take points
  off the fortress, the process ends with its window. This source change was not built here (no toolchain).

## The loaded-CPU freeze (30 Nov - 3 Dec): two causes found, a third form open
- Tools added for it (all off or cheap by default):
  - event history: every event-queue push / receive / SPU user event in a ring, plus the blocked receivers with
    their registers and the guest structures they point at, printed by the watchdog's stall report
    (sys_event_history_dump; EVT_HIST=0 turns it off);
  - LINEWATCH=<ea>[,<ea>...] (4 lines): every write to those 128-byte lines -- PPU plain stores, stwcx./stdcx.,
    SPU PUTLLC / PUTLLUC / PUT / GET -- with the whole line, in a ring printed by the stall report (it also turns
    the inline PPU stores off, or they would be invisible);
  - STALL_DUMP=<ea>:<len>[,...]: raw guest memory in the stall report.
- (B) the GPU: the FIFO walker gave up on a self-JUMP park after 50 ms and followed `put`, dropping the commands
  the late patch linked in (the frame's reference among them): the main thread spun in func_000F9CC4 on the
  RSX ref for ever ("[cellGcmSys] FIFO resync (jump-park)" right before the stall, 2 stalls of 5). Same bug
  as the Fortress "PICK YOUR DEFENSES" freeze above: fixed by GCM_PARK_RESYNC=0 (PR #3, dog6), which replaces
  the GCM_PARK_GRACE_MS=3000 tried here.
- (A) Havok's job queue: the main thread's critical section at 0x60BE3940 (cellSyncMutex word +0, recursion
  count +4, owner +8, lv2 mutex id +0x10) shares its 128-byte line with the SPU-side job queue, and the SPU tasks
  take tickets of that cellSyncMutex with GETLLAR/PUTLLC of the whole line. Caught by LINEWATCH (gt1): the main
  thread stored recursion=1 at 0x60BE3944 and 1 us later an SPU PUTLLC committed the line with recursion=0 --
  the PPU store had landed between the PUTLLC's memcmp and its memcpy (the PPU store fast path stores first and
  checks "held" after; preempted host threads widen that window on a saturated CPU). The count then ran -1/0,
  the main thread never released the mutex, the SPU tasks waited for their ticket for ever. The other stall
  shapes (main thread waiting on the job semaphore 0x60BE3A00 or the worker-finished one 0x60BE3A80, Havok's
  DynamicData at 0x60BE1CE0 showing a phantom active job) are the same corruption seen later.
  Fix: PUTLLC commits only the 8-byte words the SPU changed, each by CAS against the reserved value; a CAS that
  fails rolls back and fails the PUTLLC (the SPU retries) -- the 29 Nov change, reverted too early: the stalls
  that "proved" it useless were mixed with (B).
- Correction to 29 Nov: PPU_COH_FAST=0 did not lock every PPU store -- the lifted code's inline stores
  (ppu_recomp.h vm_write*_inl) never reach VM_WRITE_COH; PPU_NO_INLINE_ST=1 does.
- Validation of the PUTLLC fix (fix1-5, 5 x 20 min loaded, no diagnostics): 3 stalls of 5, and the fix caught
  0 races. (A) as caught in gt1 is real but rare; it is not the main cause. Remaining shapes:
  - fix1/fix3: the main thread loops in hkCriticalSection::enter (func_005238F4 / func_0053B3F0: lv2 mutex,
    then cellSyncMutexTryLock + usleep(1) until it succeeds) on a critical section that stays taken -- in fix3
    a different one, 0x60BE0710 -- with no SPU spinning on it: a lost unlock, or a ticket taken and never
    served. (fix3 also had a FIFO resync, a consequence: the main thread stopped feeding the ring.)
  - fix4: 0x60BE3940 free (F644/F644, recursion 0, no owner) but DynamicData numActive=2 with ppuWaiting=1,
    spuWaiting=2 and the four queues empty: a lost update of the job counters; everybody waits for nothing.
- With LINEWATCH on (inline PPU stores off): 3 x 20 min clean (lw2a-c). Not proof: the inline stores only take
  their fast path on lines no SPU ever reserved (the reservation bitmap is sticky), where the slow path is the
  same memcpy -- the watch slows the game, which hides the race (as soakdbg1 did on 29 Nov).
- Added for the next capture (no cost unless it fires): cellSyncMutexTryLock reports a mutex that has failed
  for 5 s on the same thread ("[SYNC] TRYLOCK WEDGED", with the whole line) and the last 24 atomic commits on
  that line -- every successful SPU PUTLLC (image, pc) and every PPU cellSyncMutex CAS (host tid), with words
  0-3 after the write (spu_atomic_ring_note / _dump in spu_channels.c). wd1/wd2: 2 x 20 min, no stall yet.

## 4 Dec 2026 -- loaded-CPU freeze: the extra unlock on 0x60BE3940, narrowed down

Instrumentation (all env-gated, in the build since 4 Dec):
- `SYNC_OWNCHECK=60BE3940` -- ticket bookkeeping for that cellSyncMutex (spu_channels.c `spu_owncheck_commit`, called
  from cellSync.c `sync_cas` and from the SPU PUTLLC commit): every m_order++ records the agent, every m_freed++ must
  come from the holder of the served ticket; also reports a PPU Unlock by a non-holder (cellSync.c `sync_own_*`),
  a PPU unlock while owner (+8) != -1, and any SPU PUTLLC that writes bytes of the line OUTSIDE the mutex word
  (with the last GETLLAR into the same host LS line: ctx, host tid, how long ago).
- `ATOMIC_RING_DEPTH=<n>` -- entries printed per line by the ring dump (default 120).
- `GUEST_CALL_MAIN_TLS=1` -- old behaviour of ppu_guest_call (r13 = main TLS); see below.

Findings:
1. ot4 (stall after 3 min): the extra m_freed++ is a PPU unlock by the MAIN thread itself (host tid = main,
   gtid 1, r13=0E007000), via hkCriticalSection::leave (func_005239B8 <- func_00527900 <- func_00432510), with
   the mutex free (85918591) and main not holding it. The ring (+0x40 words) shows that after main's last legit
   leave the line read owner=0E007000 (main) and recursion=0: main's next enter took the "owner == r13" recursive
   path (no ticket), its leave then unlocked a mutex nobody held.
2. ow2: `[OWNCHK] SPU PUTLLC img=302717835 pc=0BD8C ea=0x60BE3900 writes line word 8 outside the mutex:
   C577C57800000000 -> C577C57900000001` -- the 20b1b8 taskset task's ticket take (GETLLAR, halfword insert via
   lqx/shufb/stqx, PUTLLC from the SAME LS buffer) committed recursion=1 over 0: its LS copy of the line differed
   from its own GETLLAR snapshot (resv_line, whose only writer is the GETLLAR, copied from the LS). So the LS line
   changed between GETLLAR and PUTLLC -- and a stale owner (word 9) put back the same way gives exactly finding 1.
   OPEN: who writes that LS line in between (another context sharing the LS? a context switch restoring an old LS?).
   DMA is synchronous (spu_dma.h), the LS accessors are aligned, the SPU code is correct.
3. ou1: a different form -- 3940 free, main asleep in enter's usleep(1) (lr 0x523954), no extra unlock.
4. aq2: another form -- RSX parked on a self-jump at FIFO 0x38C160 (an SPU job never patched it), main at
   0x2293F0; tid 19 (func_00528800, the SPU-notify handler) waiting on q=3; 0x013DB700 = 00006001.
5. ppu_guest_call / _ct used r13 = PPU_TLS_TP (main's TLS) for every callback; now the caller's r13, or a TLS
   block of its own for a host-only thread (ppu_callback_r13). PAIN's vblank/flip handlers (0x100CC8 / 0x100D38)
   do not touch Havok, so this was not the cause here, but it is right.

ROOT CAUSE (finding 2's OPEN question): the compiler. spu_channels.c's GETLLAR did `memcpy(ls, mem); memcpy(resv_line,
ls)` -- the "one read, snapshot from the LS copy" fix of an earlier deadlock. LLVM's MemCpyOpt forwards the second
copy's source to `mem` (nothing it can see writes `mem` in between): the IR of spu_wrch read `memcpy(ls, mem);
memmove(resv_line, mem)` -- two reads of guest memory. PPU stores land on the line without the lock-line lock
("store first, check after"), so one landing between the two reads left the SPU a STALE local-store line and a FRESH
snapshot; the PUTLLC's memcmp(mem, resv_line) passed, and the word-wise commit wrote the stale words (recursion,
owner) back over the PPU's store. Fix: read the line once with volatile 8-byte loads into a local buffer and fill
both the LS and resv_line from it (checked in the IR: 16 `load atomic volatile i64`, no second read). Lesson: a
"copy from the copy" in C is not a guarantee about how many times guest memory is read -- use volatile/atomic loads
when the number of reads matters.

## 6 Dec 2026 -- grey character silhouette: job 203 lanes
- Symptom: the character (mostly in flight, more on a busy CPU) as a flat (142,119,127) silhouette = the colour pass
  failing LEQUAL against a prepass skinned with a different pose (same signature as the old "pink Jarvis").
- Detector: REPAIN_RECORD with REPAIN_MPV pointing at a stand-in that reads the raw RGBA frames and counts pixels
  within +-2 of the clear colour whose whole 5x5 neighbourhood matches (> 150 = grey frame). Normal scenes score 0.
- Whether a session shows it is largely decided per launch (bimodal), so judge on several sessions per setting.
- Not the cause (grey in every setting): RSX_VF_THREADS=0 + RSX_VF_DEDUP=0 + RSX_VF_CACHE_MB=0, RSX_ASYNC_REPLAY=0,
  PPU_COH_FAST=0; the 200 ms GCM_SEMA_ACQUIRE bound never fired.
- The cause is timing: SPURS_EXTRA_SPUS SecondSpurs:0 -> 101-237 grey frames in 4 of 4 sessions; :1 (old default)
  0-53; :2 0 in 3 of 3; MainSpurs:0 alone does not help (5-12). Under 12 threads of CPU-load bursts: :1 149, :2 2.
  Job 203 skins per pass from transforms the next Havok step rewrites; with too few lanes the later passes read the
  new step. Default now SecondSpurs:2,MainSpurs:2. A real fix would order the next Havok step after the frame's
  geometry jobs (or snapshot the transforms); not found yet.

## 6 Dec 2026 -- review fixes on top of PR #10 / #11 (pad, Move, placement)
- Pad keys for the F1 overlay now go to the window as a private message (WM_APP_PAD_KEY) that only the overlay
  handles: with WM_KEYDOWN, B + Start (two Esc in one poll) closed the overlay and then the game. At most one
  Esc per poll; F1/F2 from the pad debounced across ports (250 ms); while the overlay is open only the pad that
  opened it drives it (one pad seen twice, e.g. DS4Windows' virtual DS4, no longer doubles every key);
  pad_poll_backend lets one thread poll at a time.
- Back (Select) is held back 200 ms when pressed alone, so Back + Start / Back + Y no longer reach the game as
  Select (reset the shot) first; a tap still gives the game a 100 ms Select.
- PlayStation pads (HID): a port only after a real input (a pad charging over USB streams reports and took
  port 0, where the keyboard is read); rumble set to 0 when a pad loses its port, at cellPadEnd and before the
  port ends the process; Off in F1 stops the readers and the 2 s scan; non-pad Sony HID interfaces are not
  reopened every scan.
- Move Auto: a level's files opened from a menu no longer plug the Move in; only a loaded level script does.
- Vblank beat: switches when the window's monitor differs by > 0.01 Hz (was 0.5: a 165 Hz primary gives 59.94,
  a 60 Hz secondary then never switched -- a hitch every ~17 s).
- Thread placement indexes the CPUs of the affinity mask (a mask not starting at CPU 0 put slot 0 outside it).
- SecondSpurs:2 on 4C/8T (PAIN_AFFINITY=FF, Downtown FreePlay standing, 3 rounds): 27.8 / 28.0 / 29.2 FPS vs
  SecondSpurs:1 26.8 / 18.3 / 25.5. Kept as the default everywhere.
- Depth snapshot (ZTEX_SNAP_STATS=1 counts copies): 0 copies in Downtown standing and in 3 min of Amusement
  Park launches at x4.

## 5 Dec 2026 -- MULTIPLAYER over the internet without port forwarding, H.264

- **Join codes** (`launcher/src/p2p.cpp`, `rendezvous.cpp`): rendezvous on free public MQTT brokers over wss
  (HiveMQ 8884, EMQX 8084, Mosquitto 8081, Eclipse 443; all at once), key = PBKDF2-SHA256(code, 20000), topic =
  hash of the key, messages AES-256-GCM. Candidates: LAN IPv4, global IPv6, STUN-reflexive (Google, Cloudflare),
  UPnP-mapped (own SSDP + SOAP). Hello/ack punch packets to all candidates from both sides every 150 ms for 12 s;
  the first address that answers carries KCP (MTU 1200). Measured under Wine on one PC: join in 0.13 s, 2 bots at
  30 FPS with 0 broken frames.
- **H.264** (`video.cpp`): one Media Foundation encoder per player in its writer thread, fed only the pictures it
  sends (no broken references when a slow link skips); hardware async MFT first, then the software one, then JPEG.
  CBR, low latency, no B frames, GOP 2 s, forced key frame on start and on the player's KEY request. Wine has an
  H.264 decoder but no encoder: the player path was checked with x264 pictures; the encoder path needs Windows
  (`video_test.exe`).

## 6 Dec 2026 -- MULTIPLAYER: real session, then the review's security and single-player points

- **A real session** (host + LAN player + 2 internet players, ~1.5 h): join code and UPnP worked, NVIDIA H.264
  encoder, ~24 FPS per player (capture-limited), encode 10-21 ms. KCP's congestion window (Reno-like, from 2
  packets, halved on loss) held a 6 Mbit/s picture to ~0.5 Mbit/s on an 80 ms path (2 FPS): now `nodelay(1,5,2,1)`
  with no congestion window, send window 384, and the video writer skips a picture while ~150 ms of data is
  unacknowledged (`Stream::Backlog`), the bitrate dropping when it must skip.
- **Review (MrChamiks), fixed:**
  - *Join code mode opened a TCP port anyone could join*: with a code, no TCP port is opened at all; players come
    only through the code. By address (code off), the TCP port stays, and the dialog says that anyone who can reach
    it can join, like a LAN game. `repain_nettest online` checks that the port is closed.
  - *UDP game traffic in clear, from any address*: every session packet (hello, ack, KCP, bye) is now
    `A5 t conv seq AES-256-GCM(data) tag`, under a session key = HMAC-SHA256(code key, "REPAIN session v1" | player
    random | host random | conv). The two random numbers travel only inside the encrypted rendezvous messages, so
    an on-path observer (who sees conv and the old clear token) learns nothing. Directional nonces ('H' / 'J' +
    64-bit counter), a 1024-packet replay window, and packets only from addresses a sealed hello / ack came from.
    `p2p_test`: SessionCryptoSelfTest (tampered, replayed, wrong direction, other code's key, older than the window:
    all refused) and 4 MB each way while ~7000-22000 junk packets per run hit the host's port, also at 5 % loss /
    40 ms delay.
  - *Rendezvous replays*: a join carries its time (refused outside +-10 min) and a 16-byte random; the host
    ignores a nonce whose join ended (kept 15 min) and takes at most 16 pending joins; the answer repeats the
    join's nonce and time, and the player checks both.
  - *UPnP permanent lease*: never asked any more. 30-minute lease, renewed every 10 minutes, removed when the
    session ends and on WM_ENDSESSION; a router that refuses a limited lease means no UPnP.
  - *Unbounded handshake threads*: at most 4 at once (more connections closed at once); thread creation failures
    caught (no std::terminate).
  - *p->reader / p->writer race with ReapPeer*: the threads start under the peer's lock and the peer is marked
    `ready` only then; the service thread and StopHost reap only ready peers. A handshake that fails after taking a
    slot gives it back itself.
  - *KcpCore::rbuf unbounded*: at most 1 MB unread; the rest waits in KCP, whose receive window then holds the
    sender back. `p2p_test`: 8 MB after the player stops reading for 2 s, nothing lost.
  - *StopHost froze the window*: it now runs on its own thread; StartHost waits up to 10 s for an old session,
    the launcher waits up to 8 s at exit so the UPnP mapping goes.
  - *--join with a bad code left an invisible process*: it now exits with code 1.
  - *Join code in the log*: no longer written.
  - *Single player*: the proxy is shipped in `port\netplay` and copied next to PainRecomp.exe only when the
    launcher starts the game to host; removed when that game ends, and at the next launcher start (an older
    release's `port\build760\xinput1_4.dll` too: any file that exports RepainProxyInfo; another xinput1_4.dll is
    never touched). Test tools are no longer in the release. The PlayStation controller reader (pspad) is out of
    this branch: PR #8 / #11 read PS pads in the game; the proxy now forwards ordinal 108
    (XInputGetCapabilitiesEx) so that code sees the real pads' ids while hosting (remote players: 045E:028E).
- Checked under Wine: `repain_nettest auto` 31/31, `repain_nettest online --players 2` 9/9, `p2p_test` all, the
  proxy installed / removed around a stand-in game, a foreign xinput1_4.dll kept, the handshake cap, `--join-code`
  with a bad code exits 1. Not checked: a real pair of NATs since the change, Windows itself.

## 7 Dec 2026 -- PR #9 (MULTIPLAYER) merged, with review fixes
- Re-review of dog6's rewrite: the 10 points of the first review are fixed in the code (no TCP with a code, every
  UDP session packet AES-256-GCM with a per-session key and a replay window, finite UPnP lease, handshake cap,
  reader/writer race, rbuf cap, StopHost off the UI thread, bad code exits, code not logged).
- Our fixes on top: a PONG replaces one still queued (a peer flooding PINGs, no authentication in address mode,
  grew the host's control queue without limit); RxLoop checks the source address before Open marks the sequence
  number as seen; done join nonces kept 1300 s (a join is accepted +-600 s) and repeats keep a join pending 40 s at
  most; thread creation failures in the rendezvous constructor, the rendezvous deleter and StartOnlineHost no
  longer end in std::terminate; the test tools build with clang-cl + MSVC headers; make_release.py printed a shader
  name instead of the zip's.
- cellPad: with the MULTIPLAYER proxy loaded, Auto counts only the pads the system's XInput (System32) reports, so
  the friends' pads no longer switch the host's PlayStation pad (HID) off; the friends' pads do not drive the
  host's F1 / F2 overlay or change its button prompts.
- Checked on Windows with our build: repain_nettest auto 31/31; p2p_test's code and crypto checks pass (its online
  part needs a rendezvous, not run); the real game hosted by address on loopback with a bot: H.264 30 FPS, sound,
  pad on controller 2, the game logs the proxy, and the proxy is removed when the game ends. Not run: a join-code
  session between two networks after these changes.

## Internal resolution x1.5 (1080p) + live change (F1)
- 1080p was planned by dog6 in #7 ("HD Rendering Support") and not in #9; done here.
- rsx_d3d12_backend.c: the scale is kept in half steps (`s_rs2`: 2 = x1, 3 = x1.5, 4 = x2, 6 = x3, 8 = x4) and
  every scaled size goes through `rs_dim(v, k2) = (v*k2+1)/2`, so a colour target and its depth buffer of the same
  guest size always match. x1.5 = 1920x1080. RSX_RES_SCALE is written as %.1f; the sub-viewport copy box is
  clamped to its target (rounding can make it one pixel wider). `s_rs` (whole numbers) is only the F1 overlay's
  GDI scale (x1.5 draws it at x2).
- Settings: `res_scale=1..4` as before, plus `res_1080p=1` for x1.5 (a key of its own: an older build reads x1).
  `PAIN_RES_SCALE=1.5` also works. F1 cycles x1, x1.5, x2, x3, x4.
- Live change: F1 stores the request, `rs_apply_pending()` applies it at the start of the next frame with the GPU
  idle: ResizeBuffers (same flags), RTVs again, the shared depth buffer (max(display, 2048)) remade, the frame
  interpolation's screen-sized textures remade (fi_create keeps its root signature and PSOs), FP pipelines that
  read WPOS dropped (their code holds the scale), sub-viewport copies and the readback buffer released.
  Offscreen targets and zeta buffers carry `rsgen` and are rebuilt at their next use. No restart needed.
- Window title shows the rendered size (RS_W x RS_H) instead of the guest's 1280x720.
- Checked: x1.5 at start (log `internal resolution x1.5 (1920x1080)`), and in one session nine live changes between
  x1, x1.5 and x2 (`applied live`), no ResizeBuffers failure, the game kept running.
