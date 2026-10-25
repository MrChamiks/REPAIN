# WWS job manager (PAIN policy module, image 2): native HLE feasibility

Sources: the PM image `port/spu_pm/_pm.elf` (one PT_LOAD, 0x2F80 bytes at LS 0xA00, entry 0xA00), disassembled
with `ps3recomp/tools/spu_disasm.py`. Its lift is `port/spu_pm/spu_recomp.c` (written `PM:0xADDR (c:LINE)` below).
Code runs from LS 0x1670 to 0x3904. 0xA00-0xAEF is the entry and the interrupt shim; 0xAF0-0x166F is data plus
`stopd` assert pads. The code is hand-written SPU assembly: register conventions are explicit and there is no C ABI
inside the PM. Job 203 = `port/spu_jobs2/jobmod_3b6e4ed16a69_e11b00/spu_recomp.c` (written `J203 c:LINE`).
"(guess)" marks an inference that the code does not show directly.

## 1. Data structures

### 1.1 LS layout of the PM (PAIN build)
| LS | content | evidence |
|---|---|---|
| 0x0000 | interrupt vector `bra 0xA2C`, written at start-up, cleared on exit | PM:0x2CD0-0x2D04, 0x2E3C |
| 0x0080-0x00FF | 128 B atomic line buffer: job-list header (GETLLAR/PUTLLC) | PM:0x2548-0x2640, 0x3688-0x36DC |
| 0x0100-0x017F | 128 B atomic line buffer: CellSpurs line 0 (wklReadyCount bytes) | PM:0x37C8, 0x3868 |
| 0x01C0-0x01E7 | SPURS kernel context: 0x1C0 spurs EA, 0x1C8 spuNum, 0x1DC wklCurrentId, 0x1E0 exit, 0x1E4 selectWorkload | spurs_policy.c:15-18, 258-267; PM:0x3740/0x3758/0x3770/0x3788 |
| 0x0A2C | interrupt handler entry (shim, see 2.4) | PM:0xA2C-0xAEC |
| 0x0B00-0x0BFF | start-up: 256 B GET from EA r4 (workload info). Later: 128 B audit ring (0xD80 = write pointer) (guess) | PM:0x2800 (c:1760) |
| 0x0C00-0x0CFF | **loadCommands** of the job being loaded (GET tag 0, 16 < size <= 256 B, asserted) | PM:0x32D8-0x32F8 |
| 0x0D00-0x0D7F | cached 128 B line of job headers (its EA cached at 0x1490) | PM:0x25D8-0x25F4 |
| 0x0D80-0x0DEF | audit state: ptr, EA cursor/base/end, enable flags 0xDC0/0xDD0 | PM:0x2740-0x27FC, 0x2800-0x28D4 |
| 0x0DF0-0x0EAF | **bufferSetArray[3 job slots][16]**, 4 B each (byte0 bit7 = reserved, byte1&127, byte2, byte3 = first page) | PM:0x1840-0x1878, 0x2F20, 0x3478 |
| 0x0EB0-0x11AF | **buffer descriptors [3 slots][32] x 8 B** (bit31 = valid; 0x40000000 / 0x08000000 / 0x10000000 flags; bits 22-26 = DMA tag; word1 = EA) | PM:0x1DB4-0x1E34, 0x3560-0x35FC |
| 0x11B0-0x120F | per-slot 32 B logical-to-physical buffer map, reset to 0xFF | PM:0x2F44, 0x32B8, 0x3364 |
| 0x1210-0x126F | 1 KB-page bitmaps (256 pages = 256 KB LS): 0x1210/0x1220 initial, 0x1230/0x1240 allocated, 0x1250/0x1260 shareable/dirty (guess), 0x1270/0x1280 reserved by buffer sets | PM:0x2E54-0x2E8C, 0x2FDC-0x3000, 0x22F0-0x235C |
| 0x1290 | DMA tag bitmap (tags 0-7 owned by the manager, init 0xFF) | PM:0x1670 free, 0x29C0 alloc |
| 0x12A0 | **loadJobState**: 0 none, 1 readCommands, 2 executeCommands, 3 commandsExecuted | PM:0x3254, 0x24C8, 0x2F14, 0x33B4 |
| 0x12B0 | runJobState: 0 none, 1 running, 2 LoadNextJob called | PM:0x339C, 0x1814, 0x342C, 0x345C |
| 0x12C0 | next job slot 0..2; negative = stop claiming (yield) | PM:0x32B4, 0x1A7C, 0x2DC4 |
| 0x12D0/0x12E0/0x12F0 | load / run / store job slot (-1 = none) | PM:0x3284, 0x33AC, 0x3460, 0x365C |
| 0x1300 | previous run slot, for writeAllShareableBuffers (init 2) | PM:0x2CFC, 0x3454, 0x2C04 |
| 0x1310-0x1330, 0x13D0 | RunJob staging: 0x1320 code buffer descriptor ptr, 0x1330 code LSA, 0x13D0 header flags (word0>>28) | PM:0x23F0-0x240C |
| **0x1340-0x1393** | **JobApi context handed to jobs in r3**: +0x00 spuNum, +0x10 job id ((wid<<16) or job index), +0x20 ptr to params, +0x30.. function table | PM:0x2D14, 0x33FC, 0x2404, data 0x1370 |
| 0x13A0-0x1420 | audit copy, descriptor cursor/count (0x13B0/0x13C0), job counter 0x13E0, job-list EA 0x13F0, wid 0x1400, job index 0x1410, job header 0x1420 | PM:0x31D0-0x3264 |
| 0x1430-0x148F | per-slot job info [3] x 32 B: index, descriptor count, up to 4 dependency EAs at +0x10 | PM:0x2368-0x23B4, 0x363C |
| 0x14A0/0x14B0 | barrier counter fetch buffer / cached barrier EA | PM:0x2658-0x269C |
| 0x14C0-0x1580 | saved links and scratch for the non-reentrant routines | various |
| 0x14F0 | the null DMA list `{0x80000000,0},{0,0}` (S bit, size 0) | data; PM:0x2994 |
| 0x1500, 0x1510, 0x1520 | handler r78 save; kernel-poll countdown (4); initial SP 0x3F990 | PM:0xA34, 0x2E98, 0xA10 |
| 0x1590-0x15AF | command dispatch table (see 1.3) | data |
| 0x3E000 | canary 0x71077345, checked at every handler return and at exit | PM:0x2D0C, 0x2528, 0x2E40 |
| 0x3F9C0-0x3FEBF | interrupt register save area (r0-r75, then r76-r79 at 0x3FE80) | derived from 0xA40 template |
| 0x3FEC0-0x3FFF3 | **generated** save/restore shim (76 stqa/lqa + `bi $79`) | PM:0xA60-0xA80, 0xAAC-0xACC |
| 0x4000-0x3DFFF | job page pool. A job module's code buffer is staged at 0x4000 | spu_channels.c:2529-2554 |

### 1.2 Main memory
- **Job list header**: one 128 B line, claimed lock-free (GETLLAR 0xD0 / PUTLLC 0xB4 at PM:0x255C-0x2640). Bytes
  +0x10..0x1F hold a 16-bit "next job index" and **per-SPU 16-bit progress counters** indexed by `2*spuNum`
  (PM:0x2558 `a r54,r4,r4`, 0x258C `chd`). The store stage rewrites them at PM:0x363C-0x36DC with the minimum
  index still in flight across the 3 slots. This matches the PPU wait in NOTES.md:214
  (`func_004F2B04` = min of five 16-bit counters vs a target). The exact field offsets are a guess.
- **Job headers**: 8 B each, at `list + 0x20 + 8*index`, fetched by 128 B lines (PM:0x2580-0x25F8). Halfword 0 is
  the type: 0 = end (no job, PM:0x2620 -> 0x26A4), 1 = job, 3 = nop/skip, otherwise a barrier (guess "sync"). A
  barrier GETs 16 B at the EA in word1 and proceeds only when the halfword at +14 is 0 (PM:0x2658-0x269C). For a
  job: `size = (word0>>16)&0x1FF` (loadCommands bytes), `flags = word0>>28` (handed to the job in r4), and
  word1 = loadCommands EA (PM:0x3248-0x32F8).
- **Dependency counters**: 16 B records. The counter is the halfword at +14, and bytes +1/+2 = (wid, readyCount)
  (guess). They are decremented atomically by PM:0x26B0. When a counter reaches 0, PM:0x3868 sets
  `CellSpurs.wklReadyCount[wid]` (spurs line 0, byte = wid). This wakes the dependent workload.
- **SPURS**: readyCount byte set at PM:0x3868 and CAS at PM:0x37C8 (when the list is empty, PM:0x31F8-0x3234).
  The kernel select-workload poll runs every 4th LoadNextJob (PM:0x2E98 -> 0x3788 -> `bisl [0x1E4]`), and the
  kernel is left through `[0x1E0]` (PM:0x3770).
- **Completion to the PPU**: the PM has **no** `sys_spu_thread_send_event` (no `WrOutIntrMbox` in the PM, and none in
  job 203). Completion travels through the per-SPU progress counters, the dependency counters and the SPURS
  readyCount. The queue-4 events (lv2_register.c:1680-1707, source 0xFFFFFFFF53505501) must come from another
  sender. Job modules 201/204/206/207/209/210 contain `WrOutIntrMbox`, and the SPURS kernel emulation is another
  candidate. Not identified here.

### 1.3 Command list (loadCommands at 0xC00, or a job's own list)
8-byte commands `{u32 flags, u32 data}`. `cmd = (flags>>9)&7`, `logBufSet = (flags>>5)&15`, `logBuf = flags&31`, and
bits 12/13 = writeIfDiscarded/outputShareable (decoder PM:0x1BF0-0x1C1C; field names from spu_dma.h:1513-1530).
Dispatch goes through table 0x1590: 1 ReserveBufSet = PM:0x1C20 (c:810), 2 UseBuffer = PM:0x1D20 (c:877),
3 UnreserveBufSets = PM:0x22B0, 4 ReqDepDec = PM:0x2368, 5 RunJob = PM:0x23BC (c:1363). 0 (non-zero word)
and 6 EndCommand go to PM:0x2418, which returns from the interpreter. 7 also goes to 0x2418 (assert pad 0x1604
unused). An all-zero word is skipped (0x1BF4). The interpreter is PM:0x1BB0 (c:774), and each handler returns to
the loop at 0x1BDC.
- **ReserveBufSet**: allocates `byte1*byte2` 1 KB pages from 0x1230/0x1240 via the page-mask builder PM:0x2A10
  and marks them reserved (0x1270/0x1280). It writes the 4-byte bufferSetArray entry and 32 buffer descriptors
  (0x1C20-0x1D1C).
- **UseBuffer**: first searches the **previous slot's** same logical set for a shareable buffer with the same EA
  (PM:0x1D38-0x1E34, inferred: buffer reuse, e.g. a job module that stays resident). Otherwise it allocates pages
  (0x1E58-0x1F30). It may evict a dirty shareable buffer (PUT via PM:0x2B08, tag 3 for the load job / 4 for the run
  job). It then issues the input DMA on tag 1 (load job) or 2 (run job): either plain GETs in <= 16 KB chunks
  (0x2114-0x215C), or a "gather" (flag 0x4000) that GETs the DMA list to the end of the destination buffer and runs
  `GETLB 0x45` over it in place (0x20E8-0x210C).
- **ReqDepDec**: records up to 4 dependency EAs in the slot's job info (assert > 3 -> stopd 0x164C).
- **RunJob**: records the code descriptor (0x1320), the code LSA (0x1330), the params pointer (0x1360 = the next
  16 B boundary after the command) and the header flags (0x13D0). If a shareable writeback happened (r10), it arms
  the tag-3 null list (PM:0x23C8-0x23CC).

## 2. One job through Load / Run / Store

### 2.1 Load (PM:0x31D0, c:2603 "TryChangeFreeToLoadJob")
1. PM:0x2548 claims the next header atomically (job-list line into LS 0x80) and walks nop/barrier entries.
2. Sets `loadJobState = 1`, slot = 0x12C0, advances 0x12C0 = (slot+1) mod 3, and clears the slot's bufferSetArray
   row, descriptors and map (PM:0x3248-0x3368).
3. Issues `GET loadCommands -> 0xC00, tag 0` (0x32F8), then **PM:0x2994 (c:1877): `GETLB` of the null list at
   0x14F0 on tag 0**. Its first element has the S bit, so the MFC raises **SN (event 0x2)** once the GET ahead of
   it on tag 0 is done. In our runtime the list runs inside `wrch MFC_Cmd`, parks, and sets `event_status |= 2`
   at once (spu_dma.h:789-821).
- Callers: the main loop (PM:0x2DCC), and JobApi LoadNextJob (PM:0x1A70) while the previous job still runs.
  The second is the pipelining.

### 2.2 Interrupt -> executeCommands
- The interrupt is taken only in **windows**. The PM runs with interrupts disabled except at PM:0x2E10->0x2E18
  (`bie` then `bid` at once, c:2286-2294) and PM:0x2428->0x2430 (c:1404-1411). A job runs with interrupts
  **enabled** (entered by `bisl`+E at PM:0x341C). The job disables them around its atomics and JobApi calls with
  the idiom `ila rX,next; bid rX` (J203 c:96-127, 50 sites in J203).
- Delivery: the drain hook calls spu_take_interrupt (spu_drain.c:326-387). That saves 2 KB of GPRs host-side
  (spu_drain.c:267), sets srr0 and jumps to 0xA2C.
- Shim 0xA2C-0xA8C: saves r76-r79 to 0x3FE80, **generates 19 quadwords of `stqa r0..r75` code at 0x3FEC0**
  (template 0xA40 minus 0x804 per step), and calls it. The lifted 0x3FEC0 is only a stub that bounces to
  spu_indirect_branch (c:3182). With no lift for it, **spu_smc_microstep interprets the 77 instructions**
  (spu_channels.c:1979-2080). The shim then switches to a stack 2032 B lower and calls the body PM:0x2468.
- Body PM:0x2468 (c:1434): reads and acks events, then `RdListStallStat` and `WrListStallAck` for each stalled tag
  (0x248C-0x24BC). Then, per tag:
  - **tag 0** with state 1: state becomes 2.
  - **tag 3**: waits for tag 3 (in our synchronous MFC this does nothing).
  - **tag 5**: waits for tag 5, then re-runs PM:0x2C00 writeAllShareableBuffers (c:2089), which may re-arm tag 5.
  - **tag 6**: drives the store PM:0x3518 to completion. No static arming site for tag 6 (or for the
    barrier variant PM:0x2988) was found in this build.
  - Then **if state == 2, the load commands run inside the handler**: PM:0x2EE0 (c:2369) waits for tag 3 and
    runs `0x1BB0(cmds=0xC00, job=loadSlot)`; a RunJob sets state 3.
- Return: `br 0xA90` generates the restore shim (`lqa`, interpreted again), reloads r76-r79, and returns with
  `irete` (c:66). `binz r78` at 0xAE0 is dead: 0x3FEA0 is only ever written with 0 (0xA38/0xA48). The runtime
  restores its 2 KB copy at the iret (spu_drain.c:285-324, longjmp to the frame that took the interrupt).
- So per job there is **at least one** SN interrupt (tag 0). Tags 3 and 5 add one each when a shareable buffer
  is written back. Measured ~52k interrupts/s peak, all 0x2 (work/bench_irq1/run.err).

### 2.3 Run (PM:0x3378, c:2728 "ChangeLoadToRunJob + call")
- Main loop PM:0x2D6C: with state 3, waits for **tag 1** (readBuffers, PM:0x2D78), then PM:0x3378. That routine
  sets runJobState=1, run slot = load slot, load slot = -1 and state = 0.
- Checks the module magic **0xC0DEC0DE at code+0x20** (stopd 0x15B0 if it is missing) and computes the entry as
  **code + word[code+0x10]**.
- Writes 0x1350 = job id, then calls the job with **`bisl $0` + E** (PM:0x341C).
- Back at 0x3420 it asserts **runJobState == 2** (stopd 0x15B4). The job **must** have called LoadNextJob.

### 2.4 JobApi (table at 0x1370, reached as `[r3+0x30+4*i]`)
| i | PM entry | role (inferred from code) |
|---|---|---|
| 0 | 0x16A8 (c:352) | ExecuteCommands(r3=cmds): waits tag 3 (window 0x2428), runs 0x1BB0 for the run slot |
| 1 | 0x3090 (c:2512) | GetBufferTag(r4=logBufSet, r5=logBuf, r6=type) -> 16 B BufferTag in r3; may assign a DMA tag (0x29C0) |
| 2 | 0x1728 | GetBufferTags(array, n): loops over 0x3090 |
| 3 | 0x1790 | GetDmaTag (0x29C0; if none free, runs the store 0x3518) |
| 4 | 0x17A8 | FreeDmaTag (0x1670), then 0x1B88 |
| 5 | 0x17D8 (c:458) | **LoadNextJob**: runJobState 1->2, unreserves the run job's sets, 0x2C00, yield poll 0x2E98, then **0x31D0** (or 0x12C0 < 0 on yield) |
| 6/7 | 0x1B00 / 0x1B30 | FreeLogicalBuffer(s) via 0x3008/0x2FA0 |
| 8 | 0x1A90 | add audit (no-op unless 0xDC0 is set) |

Each entry asserts that interrupts are **disabled** (`rdch SPU_RdMachStat & 1 -> stopd 0x15E4`; the runtime
returns int_enable, spu_channels.c:1163). Entries 0, 4, 6 and 7 end at **0x1B88**, which **runs pending load commands
(state 2 -> 0x2EE0)**. This is a second, interrupt-free path to executeCommands. J203 uses +0x30 (i=0), +0x34 (1),
+0x44 (5) and +0x48 (6) (J203 c:1067-1214, 5068-5086).

### 2.5 Store (PM:0x3440 c:2781, then PM:0x3518 c:2852)
- run slot -> store slot (0x12F0), and the slot's reserved pages are freed (assert at 0x34E4).
- PM:0x3518, per buffer descriptor: wait for its DMA tag (0x2FA0 -> 0x2438), free the tag and the pages. Shareable
  buffers keep their pages. Returns 0 if a tag is still busy.
- When everything is done: atomic update of the per-SPU progress counter (0x3688-0x36DC), then up to 4 dependency
  decrements through 0x26B0, then readyCount via 0x3868. Store slot = -1.
- The main loop re-tries the store (PM:0x2D8C), waits for tag 5 (window), and loops. The exit path at PM:0x2E20
  checks the canary, that all pages are free and that the tag map is 0xFF, then leaves through `[0x1E0]`.

## 3. What a native HLE must reproduce exactly
1. **Entry contract of the job** (all 11 modules share it):
   - Entered at `0x4000 + word[0x4010]` with interrupts enabled and the event mask = SN.
   - r3 = 0x1340, r4 = header flags (J203 stops with code 0x3FFF if r4 != 0, J203 func 0x15B64).
   - r0 = return link, r1 = PM stack (top 0x3F990, area 0x3E000-0x3F9BF).
   - The job reads `[r3+0x20]` -> 32 B of params (8 words into r3-r10, J203 0x15B64) and calls `[r3+0x30+4i]`.
   - It returns with `bid; bi $0` (J203 0x15BD0) after calling LoadNextJob.
   - No job module touches LS < 0x4000 by absolute address: a grep for constant LS addresses
     `spu_ls_(read|write)128(ctx, 0x0..0x3FFF)` over `port/spu_jobs2/*` finds none. The interface is the 0x1340
     context, the JobApi results and DMA tags.
2. **JobApi semantics bit-exact**:
   - the BufferTag qword returned by 0x3090 (packed lsa/size/EA/tag fields, PM:0x3108-0x31C4);
   - the DMA tag numbers handed out (jobs issue their own PUTs on them, and the store stage waits on them);
   - the page placement (jobs get LS addresses).
   - Page placement does not need to match the hardware, but must be self-consistent.
3. **The shared-memory protocol with the PPU and the other SPUs**:
   - job-list claim through a reservation (GETLLAR/PUTLLC);
   - per-SPU progress halfwords (the PPU spins on their min);
   - barrier entries;
   - dependency counters plus `wklReadyCount`;
   - list-empty readyCount CAS;
   - kernel poll cadence and exit.
   An HLE PM on one SPU and the lifted PM on another must interoperate. Both MainSpurs and SecondSpurs run this PM.
4. **Shareable buffer cache** across the 3 slots: it decides when job code or data is re-fetched, and when it is
   written back (tags 3/4/5). Getting it wrong corrupts geometry silently instead of crashing.
5. **Interrupt semantics, kept or replaced consistently**: jobs toggle interrupts themselves. An HLE that keeps
   SN must still deliver it at job `bie` points. One that drops it must run executeCommands at the polling points
   (2.4).
6. **Audits**: only if 0xDC0/0xDD0 are set by the 256 B start-up block (whether PAIN enables them was not checked).

## 4. Risks
- **Deadlock class.** Every past WWS bug in this repo was a pipeline that stopped: a lost SN (spu_context.h:357-370),
  a wrong state at the SN (spu_drain.c:218-239), LBP freezes (spu_channels.c:2685), ring stalls (spu_drain.c:43-50).
  An HLE re-opens all of them, for every WWS workload (jobs 200-210, MainSpurs batch included), not only job 203.
- **Silent data errors**: page or shareable bookkeeping that differs from the lift gives wrong LS addresses or stale
  buffers, so geometry is wrong and nothing crashes. An A/B harness is required: run the lifted PM and the HLE on
  cloned contexts and compare LS[0xA00-0x1600], tags and the DMA trace per job.
- **Bit-field details still unconfirmed**: buffer descriptor flags (0x40000000, 0x10000000, 0x08000000), the
  BufferTag packing, header +0x10 field offsets, barrier semantics, the 0x11B0 map. Roughly half of section 1 is
  inferred.
- **Interop with the PPU's job-list builder**: header flags not seen in this run (types 2/3, flags in word0>>28)
  would be untested paths.
- Builds: the PM fingerprint is fixed (pain_pm_register.c, FP 0xAB4C8373E9204A03), so a different PM image
  would bypass the HLE. That is a small risk.

## 5. Effort and expected gain
- **Cost now** (bench_ph3, job-203 thread 8864, 1412 samples, attributed with port/build/PainRecomp.map, which
  may be slightly off for static functions):
  - 78% busy; job code ~43% (NOTES.md:568);
  - lifted PM code **10.1%**, flat (top functions 0x2F20 0.8%, 0x2A10 0.8%, 0x1C20 0.6%, 0x1E58 0.6%);
  - spu_take_interrupt 3.2%; spu_indirect_branch(+_slow) 5.7%; spu_drain_call 3.0%; spu_depth_guard 1.3%;
  - shim interpretation and SMC write probes partly inside these.
  The PM-related share (PM code + its share of dispatch + interrupts) is **~18-22%** of the thread (estimate).
- **Full HLE**: ~2200 SPU instructions of dense assembly.
  - Finish the RE of the formats: 3-5 days.
  - Native claim/load/commands/JobApi/store/kernel glue: 1.5-3 weeks.
  - A/B harness plus soak on boot, tutorial and flight: ~1 week.
  - **Total ~3-5 weeks.**
  - Gain (estimate): job-203 thread busy -15 to -20 points, i.e. **+20-30% job-203 throughput**. The main thread
    waits ~8-10 ms per heavy frame on job 203 (q4 waits plus counter spin, NOTES.md:571-587). Gives **~2-3 ms per
    frame, about +5-8% FPS** in heavy views (22-24 -> ~24-26), plus a little on the MainSpurs batch.
  - **Not enough for the 1.35x still needed**, and the highest-risk item on the list.
- **Verdict**: feasible, the interface to the jobs is narrow and clean. Not worth it as the next step. Take the cheap
  options first. Reconsider a full HLE only if, after them, the PM is still >10% of the critical thread.

## 6. Cheaper intermediate options (in order)
1. **Direct transfers in the PM** (~1-2 h): run `work/spu_directxfer.py` on `port/spu_pm/spu_recomp.c`.
   - The PM still has **280** `g_spu_trampoline_fn = pain_pm_...; return;` bounces and 0 `SPU_XFER`. Only the job
     modules were converted (NOTES.md:514).
   - The macro keeps the pending-interrupt fallback, so windows and the iret path (through spu_indirect_branch)
     are unchanged.
   - Expected: a sizeable part of the PM's 10% and of its drain overhead.
2. **Native register shim** (~0.5-1 day): register a native function for LS 0x3FEC0 (image 2).
   - It checks that the LS bytes are the generated `stqa` or `lqa` chain (or compares them with the template at
     0xA40/0xAD0) and does the 76 quadword stores or loads in C, else falls back to spu_smc_microstep.
   - Optionally also skip the 19-step generation loops (0xA60/0xAAC): the generated code is the same every time.
   - Saves ~150 interpreted instructions plus LS-SMC probes per interrupt. At ~25k interrupts/s per job-203 thread
     that is an estimated 2-4% of the thread.
3. **No SN for a synchronous MFC** (~1-2 days, medium risk). In mfc_submit, recognise the PM's null list
   (image 2, list EA 0x14F0, size 16, cmd 0x45) and do the handler's own effect instead of parking and raising 0x2:
   - **tag 0**: if `LS[0x12A0]` halfword == 1, set it to 2 (exactly PM:0x24C0-0x24CC). The PM already runs pending
     executeCommands at 0x1B88 (end of JobApi 0/4/6/7), 0x2D58 (main loop) and 0x3504. That is a legal hardware
     interleaving (a late interrupt).
   - **tag 3**: drop it (the handler only waits for a tag that is already complete).
   - **tag 5**: keep the interrupt, or call 0x2C00 at the next window.
   - Removes ~1 interrupt per job: take_interrupt, 2x2 KB copies, both shims, longjmp unwind, handler prologue.
     Estimated 4-8% of the thread.
   - Verify with SPU_TAGPROBE/SPU_IRQ_RATE and capture diffs. Watch the tutorial loading screens (LBP-style stalls).
4. **Lifter peephole for `ila rX,next ; bie/bid rX`** in the job modules (50 sites in J203): inline
   `int_enable = E` plus the SPU_XFER pending check instead of a trampoline into spu_indirect_branch. Small, safe.
5. **Native JobApi leaves** (2-4 days each, with the A/B check): GetBufferTag 0x3090/0x2F20 and the page-mask
   builder 0x2A10, which are called several times per job. LS state stays identical, so the rest of the lifted PM
   is untouched.

Options 1-3 together are ~3 days and should cut about half of the PM-related ~20% on the job-203 threads
(estimate). Measure them (bench `-Prof`, `work/ft_main.py` per-frame q4 wait) before deciding on 5 or a full HLE.
