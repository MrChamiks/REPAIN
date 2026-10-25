# Job 203 (jobmod_3b6e4ed16a69_e11b00): the SPU geometry job

Sources:
- The job image `work/jobmods3/jobmod_3b6e4ed16a69_e11b00.bin` (0x12CC0 bytes, loaded at LS 0x4000). It was
  disassembled with `ps3recomp/tools/spu_disasm.py --base 0x4000` (run it with `tools/python/python.exe`).
- The lift `port/spu_jobs2/jobmod_3b6e4ed16a69_e11b00/spu_recomp.c`. A lifted block at LS X is
  `jobmod_3b6e4ed16a69_e11b00_spu_func_000X`. The lifter cuts functions at branch targets, so most "hot
  functions" in the profile are **loop bodies inside a larger routine**, not routines of their own (see 4.).
- PM/JobApi conventions: `work/WWS_HLE_ANALYSIS.md`.

All addresses are LS addresses. "(guess)" marks an inference that the code does not show directly. Field
offsets of the job's state block are written `S+0xNN`.

## 0. Summary
- The image has two halves:
  - **0x4000-0xBBFF: GCC-compiled C.** A command-list interpreter with 45 opcodes, plus the WWS, DMA and
    RSX-command glue.
  - **0xBC00-0x15AFF: hand-scheduled SPU assembly leaf kernels.** These have no stack frame and no channel
    ops. They use computed loop exits (`binz rX, rExit`), Duff's-device entry tables and shufb constant pools.
- The kernels match **Sony Edge Geometry** stage by stage (strong guess):
  - vertex decompression by attribute format;
  - fixed-point blend-shape deltas;
  - matrix-palette skinning (3 scaling modes);
  - triangle culling with vertex compaction and index remap;
  - vertex compression;
  - output-space allocation with Edge's two schemes, a shared atomic buffer (with a failed-size counter) and a
    per-SPU ring gated by an RSX label;
  - RSX command-hole filling with jump-to-self release.

  The opcode layer on top is game-specific (guess: PAIN's own driver around the Edge library).
- **Data flow per job:**
  1. The PM loads the job's input buffer (logical set 1) with a command list plus mesh data.
  2. The job copies the list into a 64 KB scratch buffer (set 2) and interprets it.
  3. Opcodes copy parameter blocks into a heap, then decompress, skin, morph and cull.
  4. The emit opcode compresses the vertex streams and indices **per render pass**, allocates main-memory
     space for them atomically, and PUTs them from a double-buffered LS output area (set 3).
  5. Opcode 0 writes RSX commands (vertex array offsets/formats, index array, draw) into command-buffer holes,
     then releases the holes by PUTting 4-byte words over their jump-to-self.
- **Hot-spot map** (profile share → enclosing routine):

| profile | LS block | enclosing routine | what it is |
|---|---|---|---|
| 18.4% | 0x10900 | kernel 0x10440 | triangle cull loop, variant A (4 tris/iter) |
| 12.1% | 0x10660 | kernel 0x10440 | position transform + 1/w + viewport, 4 verts/iter |
| 7.0% | 0x11458 | kernel 0x11300 | F32 vertex-stream write (strided interleave), format 0 of compressor 0x5DF8 |
| 4.9% | 0x05758 | C 0x5648 | the command interpreter loop itself |
| 4.8% | 0x07D9C | C 0x7D70 | fills an identity remap table, one halfword per iteration |
| 3.9% | 0x04E4C | C main 0x4B60 | zeroes 1280 B of state, one word per iteration (lqx/cwx/shufb/stqx) |
| 3.3% | 0x0BE20 | kernel 0xBD40 | F32 attribute gather (decompress format 0) |
| 2.9% | 0x0CAD0 | kernel 0xC5C0 | fixed-point bit-unpack (blend-shape deltas), 8 verts/iter |
| 2.4% | 0x0BCD8 | kernel 0xBCC0 | triangle list 3xu16 → 4xu16 expansion |
| 2.4% | 0x15420 | kernel 0x15180 | second culling kernel (transform pass 2) |
| 2.2% | 0x12C58 | skinning 0x120B8 | skinning, non-uniform-scale variant (with frsqest renormalisation) |

  So **~46% of job time is in five pure leaf kernels**: 0x10440, 0x11300, 0xBD40, 0xC5C0 and 0xBCC0. A further
  ~14% is trivial compiled C: 0x7D70, the memset in main, and the interpreter.

## 1. Entry point and top-level flow

### 1.1 Header and crt0
- Header at 0x4000:
  - 0x4010 = 0x00011B00: entry offset, so the entry is **0x15B00**;
  - 0x4014 = 0x12CC0: image size;
  - 0x401C = 0xF10 (guess: bss or stack);
  - 0x4020 = the magic 0xC0DEC0DE.
- **crt0 0x15B00** (`func_00015B00`/`00015B38`):
  1. Saves r3 (= JobApi context 0x1340) to **0x16CA0** and clears **0x16CB0**.
  2. Computes the load bias r126 (`brsl` trick; 0 at 0x4000).
  3. Runs the constructor list at 0x16C90 (empty: -1).
  4. Loads 8 words from `[[0x1340+0x20]]` (the params pointer) into r3-r10.
  5. Calls **main 0x4B60** if r4 (the header flags) is 0. Otherwise it runs `stopd`.
  6. Runs the destructors (0x16C9C), returns r3 = elapsed decrementer ticks, and leaves with `bi $0`.
- Data tables in 0x15C40-0x16CBF hold **absolute** code addresses. The module is therefore not relocatable,
  even though crt0 computes r126.

### 1.2 main 0x4B60 (C)
1. Builds a WWS command list on its stack at sp+0x20..0x4F. The bit-fields are masked with the constants
   0x15C40-0x15CC0: cmd field 0xE00, bufset 0x1E0, buf 0x1F.
2. Calls **JobApi[0] ExecuteCommands** (`[0x1340+0x30]`, 0x4D64). Guess: this reserves set 2 = 64 x 1 KB pages
   and uses it as scratch (`il r16,64`).
3. Calls **JobApi[1] GetBufferTag**(set 1, buf 0) and (set 2, buf 0) at 0x4D9C and 0x4DDC. In the returned
   BufferTag, halfword 1 is the **DMA tag** and halfword 2 is **LSA>>2** (decoded at 0x4DF8-0x4E40).
   - `in` = LSA of set 1 = the input buffer.
   - `S` = LSA of set 2 = the job state block plus heap.
4. Clears S[0..0x500) (loop **0x4E4C**). Then sets:
   - S+0x90 = in, S+0x94 = in's DMA tag, S+0x98 = S's DMA tag;
   - S+0xA0 = S+0x500 (heap cursor), S+0xB0 = S+0x10000 (heap end).
5. `n = align16(u16 in[0])`. Then `p = heap_alloc(S, n)` (0x4040 = bump allocator on S+0xA0), and
   `memcpy(p, in, n)` (0xBC00). S+0x1C0 = p.
6. Calls **interpreter 0x5648**(S).
7. Calls JobApi[6] FreeLogicalBuffer(set 2) and returns.

### 1.3 Interpreter 0x5648 / loop 0x5758 (C)
- The command pointer `cp` = S+0xF0 starts at p+2.
- Each iteration:
  - loads 16 halfwords at cp: h0..h7 go in r4, h8..h15 in r5;
  - `op = high byte of h0`;
  - calls `handler[op]` from the **table at 0x15D80** (45 entries) with (r3=S, r4, r5);
  - then `cp += 2*len[op]`, where `len` is the byte table at **0x15E40**;
  - stops after executing op 0.
- Arguments are 16-bit offsets into the input buffer (S+0x90) or immediates.
- Ops 1/2/3 are **jump / call / return** inside the list. The return stack is S+0xF8+4*d, with depth d at S+0xF4.

| op | handler | len | role (from code; most of the small ones confirmed, the big ones partly guessed) |
|---|---|---|---|
| 0 | 0x84D8 | 1 | **end/finalize**: flush output, write RSX commands into holes, release holes (1.4) |
| 1/2/3 | 0x5510/5558/55E8 | 0 | jump / call / return in the command list |
| 4 | 0x67F0 | 2 | S+0x1D0 = copy of 144 B **output descriptor** `D`. GET 16 B per-SPU ring record → S+0x80, or GET 16 B from EA D+0x18 (0x8348) |
| 5 | 0x6960 | 2 | S+0x240 = copy 16 B (cull parameters, passed as r7 to 0x10440) |
| 6 | 0x6AC8 | 4 | S+0x100 = vertex count h1; S+0x104 = h1-h3; S+0x108 = 16*align4(max(h1,h2)+7) |
| 7 | 0x6B68 | 4 | copies a 64 B table to S+0x370 and picks entry h2 (S+0x360) → same three counts as op 6 |
| 8 / 28 | 0x6998 / 0x6A80 | 3 / 2 | S+0x2D0/0x2D4 / S+0x2D8 = copies of size-prefixed blocks (size = u16 at the block) |
| 9 | 0xB540 | 4 | **vertex decompression**: per attribute, kernel `t15E70[format]` (3.1) |
| 10 | 0x7A70 | 2 | → 0x7680, uses S+0x2D4 (index/remap processing, guess) |
| 11 | 0x6CD0 | 3 | copies a stream descriptor to one of 8 slots at S+0x320+4k |
| 12 / 21 | 0x7668 / 0x7650 | 4 / 1 | **load index list** (0x74D0): type 0 → 0xBCC0 expand, 1/2 → decoder 0x72B0. Sets S+0x110 = tri list (8 B per triangle), S+0x114 = 3*ntri, S+0x118 |
| 13, 23 | 0x6D20, 0x7168 | 7, 3 | multi-block copies (3 blocks into S+0x1A4.. / S+0x190..) |
| 14 | 0x6E00 | 2 | S+0x1E0 = copy 112 B (cull matrix block = r5 of 0x10440; guess: Edge ViewportInfo) |
| 15 | 0x6E38 | 2 | S+0x1F0 = copy 64 B (r6 of 0x10440: viewport scale/offset/clip, guess) |
| 16 / 18 / 19 / 22 | 0x6E70 / 6F98 / 6FD0 / 7130 | 2 | S+0x200 (64 B) / S+0x220 (80 B) / S+0x210 (16 B) / S+0x230 (16 B) |
| 17, 20 | 0x6EA8, 0x7008 | 3, 3 | heap allocations plus copies |
| 24 | 0xB900 | 10 | decompression helper (0xBC00, 0xC0C0, 0xE3C0) |
| 25 | 0xB4C0 | 3 | loads skinning matrices: S+0x160 = heap block of align2(h1)*48 B (3x4 float), copied (0xBC00) or converted (0xC440) |
| 26 | 0x8070 | 4 | **GETL (0x44)** into the input buffer: LSA = in+h1, list at in+h2, size h3, tag S+0x94 |
| 27 | 0x5370 | 3 | heap allocation/setup |
| 29 | 0x4F80 | 3 | **blend shape**: weight = s16/4096 (`csflt`, `fm` by 0x39800000), skip if 0. Unpacks deltas (0xC5C0), accumulates (0xE480) |
| 30 | 0x8108 | 1 | waits for the input tag S+0x94 (the end of op 26) |
| 31 | 0x8428 | 1 | frees the input buffer (JobApi[6], set 1), sets 0x16CB0 = 1, calls **JobApi[5] LoadNextJob** |
| 32 | 0xA400 | 1 | iterative stage with an fcgt-controlled loop. Calls the large gather-accumulate kernel 0xEA00 and 0xCFC0/0xD4C0/0xDAF0/0xDBB0/0xDC60 (guess: normal/tangent regeneration) |
| 33 | 0xBB40 | 1 | **skinning**: h1&7 = 1/3/7 → 0x12080/0x120A0/0x120B8; afterwards the heap is restored |
| 34 | 0xB0E0 | 1 | C helpers 0xA8C8/0xA8F8/0xAB98/0xAC88 (unidentified) |
| 35 | 0x9270 | 1 | kernels 0x138C0/0x140C0 (unrolled-entry tables 0x16BA0/0x16BE0; index or remap processing, guess) |
| 36 | 0x96A8 | 1 | **emit per pass** (1.4) |
| 37 / 38 | 0x9FB8 / 0x9FC0 | 1 | **cull** via 0x9E00 → kernel 0x10440. Flag 0 = with vertex compaction/remap, 1 = without |
| 39-42 | 0x5990, 0x6598, 0x5A50, 0x6268 | 1-2 | output-side helpers (0x4658, 0x7E00, 0x5F60) |
| 43 | 0x7268 | 2 | S+0x244 = copy of a size-prefixed block (parameters for op 44) |
| 44 | 0xA130 | 1 | **cull variant** via kernel 0x15180 (skipped if word0 of the S+0x244 block is 0) |

### 1.4 Phase order (typical list; the order is inferred, not traced)
1. Setup: ops 4, 5, 6/7, 11, 14-19, 22, 28.
2. Indices: 12/21.
3. Input: optional 26 + 30.
4. Decompress: 9/24.
5. Morph: 29.
6. Skin: 25 + 33.
7. Normals: 32.
8. Release the input early: 31.
9. Cull: 37/38/44.
10. Emit: 36.
11. Finalize: 0.

**Emit, op 36 (0x96A8).** For each pass `k < D+0x2C` (pass count):
- format decisions: 0xE700, 0xE8C0, 0xE540;
- reserve space in the LS output buffer (0x4658);
- **compress** each attribute stream (0x5DF8 → kernel by format, 3.3);
- write the indices (0x9530);
- atomically allocate main-memory space (0x40A0) and flush (0x4338 → PUT);
- record the pass's vertex-array offset/stride in S+0x3D0+4k and its index EA in S+0x3F0+4k.

**Finalize, op 0 (0x84D8).**
1. If S+0x420 != 0 (allocation failed), it only releases the holes (0x8228).
2. Otherwise it flushes (0x4338) and issues an MFC **barrier** (cmd 0xC0) on the output tag (0x86A0).
3. Per pass k, it builds RSX method words, pads to a 128 B boundary (0x7AD0), and PUTs them (0x41E8) to the
   hole EAs in D's pass records (D+0x30+24k: +0x38/+0x3C/+0x40). The methods:
   - 0x1680 SET_VERTEX_DATA_ARRAY_OFFSET and 0x1740 _FORMAT, for 16 attributes from S+0x300;
   - 0x1710/0x1714 cache invalidates;
   - 0x181C/0x1820 index array;
   - 0x1808 BEGIN_END around chunked 0x40000000-flagged (non-incrementing) draw words (0x7B38, 256 indices per
     word);
   - 0x08E4 and 0x1D6C/0x1D74 (semaphore offset/release).
4. Finally **0x8228** releases the holes.

### 1.5 Call graph of the hot code
```
crt0 15B00 -> main 4B60 -> [loop 4E4C memset] -> interp 5648 [loop 5758] -> handler[op]:
  op12/21 -> 74D0 -> BCC0 [loop BCD8] | 72B0 (recursive) -> E078/E180/E2C0, BCC0
  op9     -> B540 -> t15E70[fmt]: BD40 [loop BE20] (F32), BEC0, C0D0, C280, C0C0
  op29    -> 4F80 -> C5C0 [loop CAD0, alt entry C678/C908] ; E480
  op33    -> BB40 -> 12080 | 120A0 | 120B8 -> threaded handlers via tables 16AE0..16B9F
             (120B8 uses 16B60 = {12C58, 12458}: hot 12C58)
  op37/38 -> 9E00 -> 10440: transform [loop 10660] -> cull A [10900] | cull B [10B50] (selected via r58)
             -> 10F18 clear/mark used verts [10F48, 11008] -> 11110 remap prefix -> 111F8 rewrite indices
  op44    -> 9FC8 -> 15180 [loops 152E0, 15420, 15520, 157F8, 15978]
  op36    -> E700, E8C0, E540, 4658, 5DF8 -> {11300 [loop 11420/11458], 11580, 11800, 11B00, 11D80}, 9530,
             40A0 (atomic), 4338 -> 41E8 (PUT)
  op0     -> 7E00 -> 7D70 [loop 7D9C]; 7F40; 4658; 4338; 7FE0; 7AD0; 7B38; 41E8; 8348; 8228 -> 8160 (PUT 4B)
```
All loops above are counted loops: `brnz`/`binz` on a decremented counter or on an end pointer. **None exits on
a data value.** But culling, compaction and allocation-failure *outputs* are data-dependent (6.).

## 2. Inputs

### 2.1 Registers at entry
- r3 = 0x1340 (JobApi context), r4 = header flags (must be 0).
- The params qword at `[0x1360]` is loaded into r3-r10 by crt0, **but main ignores them**. main overwrites
  r3-r10 before using them, and its only input is the buffer from GetBufferTag(set 1).

### 2.2 Input buffer (logical set 1, loaded by the PM)
- **Layout:** u16 size, then the command stream (16-bit halfwords), then the data blocks it references by 16-bit
  offset from S+0x90.
- **Data blocks:**
  - size-prefixed parameter blocks (ops 8/28/43);
  - fixed-size blocks: 144 B output descriptor (op 4), 112/64/80/64/16 B matrices and parameters (ops 14-22);
  - index lists (op 12/21);
  - vertex streams (op 9/24);
  - skinning matrices (op 25: 48 B each);
  - blend-shape deltas (op 29);
  - DMA lists for op 26.
- The only extra input DMA the job issues itself is **GETL** (op 26). Everything else arrives through the PM's
  UseBuffer (WWS_HLE_ANALYSIS 1.3). This matches the GETL 0x45/0x44 traffic in NOTES.

### 2.3 Output descriptor D (144 B, op 4 → S+0x1D0)
| field | use |
|---|---|
| D+0x10 | EA of the shared allocator line (128 B, used by 0x40A0), or the per-SPU ring table base (op 4 adds 16*spuNum) |
| D+0x18 | if not 0: EA of a 16 B record GET by 0x8348 into S+0x480. Word 2 == 0 → output disabled (S+0x420 = -1) |
| D+0x20, D+0x24 | EA and size of the main command-hole word (op 0: 0x7FE0 reserve, 0x8160 release) |
| D+0x28 | allocation mode: 0 = shared atomic buffer, !0 = per-SPU ring with RSX label |
| D+0x2C | number of passes (op 36 loop, op 0 loop) |
| D+0x30+24k | pass k record: +0x34.. parameters; **+0x38, +0x3C, +0x40 = hole EAs** to fill or release |

### 2.4 State block S (64 KB, set 2): fields seen
| offset | meaning |
|---|---|
| 0x00-0x7F | 128 B atomic line buffer (GETLLAR/PUTLLC target); also the 4 B poll landing slot |
| 0x80-0x8C | per-SPU ring {base, end, put, EA of consumer label} (0x4338) |
| 0x90 / 0x94 / 0x98 | input LSA / input DMA tag / state DMA tag |
| 0xA0 / 0xB0 | heap cursor / heap end (S+0x500 .. S+0x10000) |
| 0xC0 | output half selector (0/4); `S+0x80+(sel)+0x44` holds the output BufferTag word (tag<<24 \| LSA) |
| 0xD0 / 0xE0 | output write pointer / start of the unflushed region (LS) |
| 0xF0, 0xF4, 0xF8.. | command pointer, call depth, return stack |
| 0x100-0x108 | vertex counts and buffer size (ops 6/7) |
| 0x110 / 0x114 / 0x118 | triangle list ptr (8 B per tri) / 3*ntri / start offset |
| 0x130, 0x140, 0x150, 0x160 | stream/skin pointers (op 25: S+0x160 matrices) |
| 0x1A0-0x1AC | attribute remap records (0x7F40) |
| 0x1C0 | copy of the command list |
| 0x1D0 | ptr to D |
| 0x1E0, 0x1F0, 0x200-0x244 | parameter block pointers (ops 14-22, 5, 43) |
| 0x2B0, 0x2D0-0x2D8 | more block pointers (0x2B0 is passed to the cull kernels) |
| 0x300.., 0x320-0x33C | per-attribute format table (op 0), stream descriptor slots (op 11) |
| 0x340 / 0x344 / 0x348 | vertex remap table ptr / count / flag (0x7D70, 0x7E00, cull) |
| 0x350, 0x360, 0x370 | op 36 scratch, op 7 index and table |
| 0x3D0+4k / 0x3F0+4k | per-pass vertex-array word / index EA (op 36 → op 0) |
| 0x400 / 0x410 / 0x420 | flags; 0x420 = -1 means "output allocation failed, emit nothing" |
| 0x430, 0x440-0x47C | number and list of LS pointer slots to relocate (+EA-LSA) before a flush (0x4338) |
| 0x480-0x48F | 16 B record GET from D+0x18 |

### 2.5 JobApi services used (table at 0x1370, called as `[0x1340+0x30+4i]`)
| i | site | call |
|---|---|---|
| 0 | 0x4D64, 0x4954, 0x4ADC | ExecuteCommands(stack-built list): main setup; UseBuffer of set 3 halves (0x4880 / 0x49F0, guess) |
| 1 | 0x4D9C, 0x4DDC, 0x498C, 0x4B18 | GetBufferTag(set 1/2/3, buf, type 1) |
| 5 | 0x84BC | LoadNextJob (op 31) |
| 6 | 0x4F54, 0x848C | FreeLogicalBuffer(set 2) at the end of main; (set 1) in op 31 |

Each call is bracketed by `ila rX,next; bid rX` / `bie` (interrupts off).

### 2.6 DMA issued by the job itself
| site | cmd | size | LS ← → EA | tag |
|---|---|---|---|---|
| 0x40A0 | GETLLAR 0xD0 / PUTLLC 0xB4 loop | 128 | S+0 ↔ D+0x10 line: {+0 cursor, +0x10 end, +0x20 failed bytes} | - |
| 0x4338→0x4550 | GET 0x40 | 4 | S+0 ← consumer label EA (S+0x8C), polled with 25 RdDec spins | S+0x98 |
| 0x67F0 | GET 0x40 | 16 | S+0x80 ← D+0x10 + 16*spuNum | S+0x98 |
| 0x8348 | GET 0x40 + wait | 16 | S+0x480 ← D+0x18 | S+0x98 |
| 0x8070 (op 26) | GETL 0x44 | h3 | in+h1 ← list at in+h2 | S+0x94 |
| 0x41E8 | **PUT 0x20**, ≤16 KB chunks | any | output region [S+0xE0, S+0xD0) → allocated EA | output BufferTag tag |
| 0x8160 | PUT 0x20 | 4 | 4 B word (written as 0) → hole EA | output tag |
| 0x86A0 | BARRIER 0xC0 | - | - | output tag |

Waits use `WrTagMask` + `WrTagUpdate 0` + `RdTagStat` at 0x44B0, 0x4578, 0x4788, 0x8138 and 0x83D8.

## 3. Outputs
- **LS output**: two halves of set 3 (UseBuffer'd on demand). 0x4658 reserves `size` with alignment and flips
  halves when the current one would pass ~30 KB (`il 30720`) or 16 relocations. Before reusing a half it waits
  for that half's tag.
- **Main memory**: everything goes to EAs taken from the descriptor's allocator:
  - shared mode: a lock-free bump of `cursor` in a 128 B line. When it does not fit it returns 0, adds `size` to
    line+0x20 and sets S+0x420 = -1;
  - ring mode: a per-SPU ring whose space is reclaimed by polling a 4-byte consumer label written by the RSX.
  
  This is the RSX-visible ring at EA 0x40F00000.. in NOTES. Per pass, the job PUTs:
  1. the compressed vertex streams (op 36);
  2. the 16-bit index buffer (op 36);
  3. RSX method words into the command holes (op 0, small PUTs of 16-128 B; likely most of the ~147k small
     transfers, guess);
  4. a 4-byte word over each hole's jump-to-self (0x8160/0x8228).
- **Relocation**: up to 16 LS words per flush (S+0x440..) get `EA - LS` added just before the PUT, so pointers
  inside the emitted data become EAs (0x43B0 loop).
- **Completion signalling**: no mailbox and no event. Completion is:
  - (a) the hole release words, which let the RSX run past the jump-to-self;
  - (b) RSX semaphore methods 0x1D6C/0x1D74 written into the holes;
  - (c) the allocator line / ring put;
  - (d) the PM's normal job completion (progress counters) after LoadNextJob and the return.

## 4. Hot routines

Register conventions: the kernels take arguments in r3-r10 and return with `bi $0`. Several of them spill
r80-r127 below r1 (0x10440 uses 320 B, 0x120xx 800 B). No kernel touches a channel. Constant pools are read with
`lqr`/`lqa`/`ila`.

### 4.1 Kernel 0x10440: transform + cull + compact (`func_00010440` .. `000112CC`)
- **Called from** 0x9E00 (ops 37/38) as `cull(r3=tris, r4=&{nverts, ntris, out...}, r5=S[0x1E0] matrix block,
  r6=S[0x1F0], r7=S[0x240] cull params, r8=screen buffer (16 B per vertex, heap), r9=S[0x340] remap table or 0,
  r10=S[0x2B0])`.
- **Returns:**
  - `[r4]` word 2 = kept triangles; word 3 = new vertex count when compacting;
  - r3 = tri list, rewritten in place;
  - the remap table.
  
  The caller then sets S+0x114 = 3*kept.
- **Setup (0x10440-0x1065C):**
  - builds the 4x4 matrix columns from r5+0x00..0x50 (the r6 fields replace columns when r6 > 0);
  - merges in a per-mode constant (0x3EA00000 = 0.3125 or 0x3F000000 = 0.5, chosen when a flag byte == 5;
    meaning unclear);
  - loads shuffle constants 0x16960, 0x167C0, 0x169C0 and 0x16730.
- **Loop 0x10660** (12.1%, 4 vertices per iteration, software-pipelined). For each vertex:
  ```
  p = in[i] (float4 at r8+16i)
  c = M * p
  rw = fi(frest(w), w), refined: rw = rw + rw*(1 - w*rw)   (fnms/fma)
  out = (x*rw*sx + ox, y*rw*sy + oy, z*rw*sz + oz, w)
  ```
  The output is written in place, with sign/w flags combined by fcgt (`ilhu 0x8000` sign mask). The exit is a
  counter in r36, driven by the 0x16960 shuffle.
- **Cull loops 0x10900 (A, 18.4%) and 0x10B50 (B).** Variant A or B is picked at 0x10740 by `selb r58,
  0x108F8, 0x10B48` on a format flag. A uses `cflts ..,172` (x2 subpixel scale), B uses `cflts ..,170` (x8):
  per-sample vs pixel snapping (guess: MSAA vs non-MSAA). The triangle list format is 4 x u16 per triangle
  (8 B, 4th = pad), and each iteration covers 2 x 16 B = 4 triangles. Per triangle:
  ```
  gather v0, v1, v2 by index*16 from the screen buffer
  cull = backface: sign of the 2D cross product (fs/fma) xor'ed with r37 (winding from params)
       | frustum: all three vertices beyond the same clip bound (fcgt vs bounds r48/r50/r30/r31)
       | no-pixel-centre: cflts of min/max, compare (the snapped bounding box contains no sample)
  out[nkept] = tri; nkept += 8 if kept   (stqx with merge shuffles from 0x16A90/0x16180; 4 stores per iteration)
  ```
  The exit is a counter (`ceqi r63, r80, 0`). The number of triangles kept is data-dependent; the control flow
  is not.
- **Tail 0x10EC0-0x112CC:**
  - stores the kept count;
  - if r9 != 0 (compaction requested): clears a "used" table (0x10F48), marks every referenced vertex -1
    (0x11008), builds a prefix-sum remap (0x11110, constants 0x165D0/0x16170), and rewrites the indices through
    it (0x111F8, shuffle 0x16920).
- **Constants:** 0x164A0, 0x164B0, 0x16530, 0x166E0, 0x167E0, 0x16A90, 0x16180 (byte-merge masks), 0x16960,
  0x167C0, 0x169C0, 0x16730.

### 4.2 Kernel 0x11300: F32 stream writer (hot block 0x11458, 7.0%)
- **Reached** by `br` from 0x5F5C, the format-0 case of compressor **0x5DF8**. 0x5DF8 takes (r7 = format 0..6,
  r8/r9 scale and bias). It reads per-format scale/bias from 0x15CF0/0x15CD0:
  - fmt2: x*32767.5 - 0.5 (I16N);
  - fmt5: x*255 + 0.5 (U8N);
  - others: 1/0.
  
  It then jumps through the 7-entry table at 0x5ED0:
  - 0 → 0x11300 (F32);
  - 1 → 0x11800 (F16);
  - 2, 3 → 0x11580 (I16N/I16);
  - 4 → 0x11D80 (X11Y11Z10N, guess);
  - 5, 6 → 0x11B00 (U8N/U8).
- **0x11300 itself:** copies `ncomp` floats per vertex from the 16 B-per-vertex work table to the interleaved
  output stream with stride `r5`. It uses 0x15ED0 (a per-format byte table, guess: log2 element size) and 0x15EE0
  (merge shuffles). The main loop 0x11420-0x11504 does 4 vertices per iteration and merges into partial quadwords with
  selb masks built by `shlqby 0xFFFF..`.
- **Exits:** the counter exit is `binz r38, r48` (r48 = 0x11458 or 0x11420). The tail **dispatches on
  `count & 3`** through `binz r61/r27/r28, r25` (0x11504-0x11544). There is no FP: bit-exact is trivial (pure
  data movement).

### 4.3 Interpreter loop 0x5758 (4.9%)
Builds r4/r5 with 16 `lqx`+`rotqby`+`shufb chd` steps, then `bisl` into the handler table. Native: a switch.
Inputs are only LS[cp..cp+31], 0x15D80 and 0x15E40.

### 4.4 0x7D70 / loop 0x7D9C (4.8%)
```
n = align8(S[0x104])
for (i = 0; i < n; i++) ((u16*)S[0x340])[i] = i*16
S[0x344] = S[0x104]; S[0x348] = -1
```
The table is the identity vertex remap in byte offsets. Called from op 0 and other helpers via 0x7E00.

### 4.5 main loop 0x4E4C (3.9%)
`for (i = 0; i < 1280; i += 4) *(u32*)(S+i) = 0;` (compiled as a qword read-modify-write per word).

### 4.6 Kernel 0xBD40: F32 attribute gather (hot 0xBE20, 3.3%)
- **Entry from** op 9 (0xB540) through `t15E70[fmt]`: 0 = 0xBD40 F32, 1 = 0xBEC0 F16, 2, 3 = 0xC0D0 I16x,
  4 = 0xC280 packed 11/11/10, 5, 6 = 0xC0C0 U8x. Edge's format order is assumed (guess, consistent with the
  scale table in 4.2).
- **Pseudo-code:** for each vertex `i`, `dst[i] = float4 from src + i*stride`. The source may be misaligned,
  so the loop combines two qwords with a shufb control (0x165D0 + misalignment), 4 vertices per iteration.
- **Exits:** loop exit `binz r23, r21` (two pipelined entries, 0xBDD8/0xBDF8, chosen by alignment), remainder
  dispatch on `count & 3` (0xBE5C-0xBE8C). No FP. The other formats use `csflt` + `fma(scale, bias)`.

### 4.7 Kernel 0xC5C0: fixed-point bit-unpack (hot 0xCAD0, 2.9%)
- **Args:**
  - r3 = bitstream, r4 = dst;
  - r5 = count (rounded up to 8);
  - r6-r9 = bits per component x, y, z, w;
  - r10 = integer offset, r11 = scale, r12 = bias (guess from use).
- **Paths:** fast path 0xC678 when all component widths are ≤ 8, general path 0xC908 otherwise.
- **Per vertex:** the 4 components are extracted with `rot`/`shufb` at bit offsets (cumulative widths, tables
  0x16710/0x16690/0x16650/0x16610/0x165F0/0x16630/0x16900/0x166B0/0x16670/0x16A00), then
  `v = fma((int)field + off, scale, bias)`. 8 vertices (8 qword stores) per iteration; exit on counter r41.
- **FP:** fma only. Exact as long as the helper fma is exact.

### 4.8 Kernel 0xBCC0: index expansion (hot 0xBCD8, 2.4%)
Each iteration takes 48 B = 8 triangles of 3 x u16 and writes 64 B = 8 x (i0, i1, i2, i0), using shufb 0x165C0
plus `ilh 0x404` increments. Count = (n+15)>>3; exit is a counter. Pure data movement.

### 4.9 Kernel 0x15180: alternate cull (hot 0x15420, 2.4%)
- **Called** from 0x9FC8 (op 44) with the same argument layout as 0x10440, plus r9 = S[0x244] block.
- **Stages:**
  - two transform passes (0x152E0 and 0x15420) of the same form as 4.1 (4 vertices per iteration, frest/fi
    plus Newton, `xor` sign flip by flag r45);
  - a bounds reduction with fcgt/selb (0x15520);
  - a triangle loop with compaction (0x15978).
- **Exits:** this kernel **has data-dependent early exits** (`brz r18/r8, 0x15AC4` after the bounds test,
  0x157F4/0x1591C/0x1593C), so the whole mesh can be accepted or rejected in one go (guess).
- **Output:** count into `[r4]` (0x15AC8).

### 4.10 Skinning 0x12080 / 0x120A0 / 0x120B8 (hot 0x12C58, 2.2%)
- **Called** from op 33 (0xBB40) with:
  - r3 = matrices (S+0x160);
  - r4-r6 from S+0x150 (positions, normals, out; guess);
  - r7, r8 = per-vertex bone-index bytes and weights (u16);
  - r9, r10 from S+0x2B0.
- **Structure:**
  - the three entries differ only in the tables they load: {0x16B70, 0x16AE0, 0x16AF0, 0x16B40},
    {0x16B80, 0x16B00, 0x16B10, 0x16B50} and {0x16B90, 0x16B20, 0x16B30, 0x16B60};
  - the body 0x120D0 saves r80-r127 (800 B frame) and runs **threaded code**: per vertex group, `rotqby` picks a
    16-bit handler address from the table quadword and `bi` jumps to it (0x1231C, 0x124C4, ...).
  - the handlers 0x123F0-0x137E0 blend 1..4 matrices (`fm`/`fma`) and transform positions and normals.
- **0x12C58:** the non-uniform-scale variant. It renormalises normals with `frsqest` + `fi` + Newton (2
  frsqest, 25 fma, 23 fm). Guess: Edge's three skinning modes (no scale / uniform / non-uniform).
- **Exits:** they come from the per-vertex skin-type stream. The **control flow depends on the data**: the
  number of bones per vertex selects the handler.

## 5. Edge Geometry vs custom
| part | Edge-like? | evidence |
|---|---|---|
| decompress kernels 0xBD40-0xC440, scale/bias tables 0x15CD0/0x15CF0 | yes (edgeGeomDecompressVertexes) | 7 formats, I16N = x*32767.5-0.5, U8N = x*255+0.5, uniform tables of 16 B per vertex |
| 0xC5C0 fixed-point bitstream + op 29 weight /4096 | yes (blend shapes) | per-component bit widths, early-out on weight 0 |
| 0x12080-0x137E0 | yes (edgeGeomSkinVertexes) | 3x4 matrices (48 B), 3 scaling modes, threaded per-vertex handlers |
| 0x10440, 0x15180 | yes (edgeGeomCullTriangles) | backface + frustum + no-pixel-centre via cflts, two sample modes, compaction + remap |
| 0x5DF8 + 0x11300-0x11FFF | yes (edgeGeomCompressVertexes) | same format set as decompress |
| 0x40A0 / 0x4338 allocator, holes + JTS release, RSX method writer | yes (output buffer info / finalize) | shared {cursor, end, failedAllocSize} line; per-SPU ring with RSX label; 4 B release PUTs |
| 0xEA00 + op 32 | probably Edge or game (normals/tangents, guess) | gather-accumulate-scatter with fm/fa, iterative fcgt loop |
| interpreter 0x5648, 45 opcodes, list jump/call/ret, op 26 GETL, op 31 early LoadNextJob, per-pass emit loop | **custom** (game driver) | compiled C, PAIN-specific layout |
| 0x7D70, the memset in main | custom C, trivially replaceable | |

## 6. Native reimplementation: boundary and risks

### 6.1 Smallest checkable boundary: the leaf kernels, one at a time
The kernels at 0xBC00-0x15AFF are ideal swap units:
- pure functions of (r3..r10, LS inputs);
- outputs are LS ranges plus `[r4]` words plus r3;
- no DMA, no channels, no JobApi;
- they return to r0, and only r1 and the r80+ registers they restore are visible afterwards.

**Suggested order, by share and risk:**
1. Pure data movement, no FP: **0x11300 (7%), 0xBD40 (3.3%), 0xBCC0 (2.4%), 0x7D70 (4.8%), the memset in main
   (3.9%), 0xBC00 memcpy, the interpreter dispatch (4.9%)**. That is ~26% of job time with zero FP risk.
   Done by registering native functions at their LS entry, the same mechanism as the 0x3FEC0 shim idea in
   WWS_HLE_ANALYSIS 6.2.
2. **0x10440 (30.5%)**: the main prize, but it needs exact SPU FP in the transform and in the cull compares.
3. 0xC5C0 (fma only), the skinning kernels, 0x15180.

**A/B check per call:**
1. Snapshot the GPRs and the full LS.
2. Run the lifted kernel on one clone and the native kernel on another.
3. Compare: LS outside `[r1-frame, r1)`, then r3, then the restored r80-r127 and r1.

The kernels write whole quadwords, merging partial ones at range ends, so the compare must include the bytes
around each output range. A per-call trace (entry, args hash, LS-diff hash) lets the comparison run in-game.

### 6.2 Whole job
Replacing the job needs bit-exact reproduction of:
- the WWS calls (buffer sets 1/2/3, tags);
- the lock-free allocator (GETLLAR/PUTLLC) shared with other SPUs and the PPU;
- the RSX-label ring polling;
- the per-pass RSX command format.

That is the same class of risk as the PM HLE. Only worth it once the kernels are native and a DMA trace
comparator exists (compare the EA, size and content of every PUT per job).

### 6.3 Risks
- **SPU float semantics:**
  - truncating rounding;
  - fma rounded once;
  - denormal inputs and outputs flushed to 0;
  - exponent 255 is a normal number, so there is no Inf/NaN (1/w for w≈0 stays finite and huge);
  - `frest`/`frsqest` are table-driven estimates and `fi` interpolates them;
  - `cflts` saturates and truncates.

  The runtime already has exact implementations (`ps3recomp/runtime/spu/spu_helpers.h`: `spu__nv_fma` fast
  path + exact fallback, `spu_fi`, `spu_frest` LUT). A native kernel should call those vector primitives
  first, then be optimised behind the same A/B check. Plain SSE `_mm_fmadd_ps`, `_mm_rcp_ps` or `cvtps` are
  **not** equivalent.
- **Data-dependent results that amplify errors.** One differing cull decision changes everything downstream:
  - the kept count;
  - the remap and therefore every vertex index;
  - the output sizes;
  - the allocated EAs, and so every later PUT address in the frame.
  
  Bit-exactness must therefore be checked on the cull *decisions*. Visual similarity is not a valid test.
- **Data-dependent control flow:**
  - threaded skinning handlers (per-vertex bone count);
  - 0x15180 early accept/reject;
  - remainder dispatch on `count & 3` in every kernel (computed `binz` into tails);
  - format switches (0x5ED0, 0x15E70, 0x16AE0..);
  - the Duff's-device entries 0x16BA0/0x16BE0 for 0x138C0/0x140C0.

  The lift routes 153 of these through `spu_indirect_branch`; a native port needs every case enumerated.
- **Out-of-range stores:** kernels round counts up (to 4 or 8) and write whole quadwords past the logical end
  (for example 0xC5C0 rounds to 8 vertices, 0x7D70 to 8 entries). The native code must write the same slack
  bytes, because later stages or flushes may read or PUT them.
- **SMC/overlays:** none seen in the job. Code is static 0x4000-0x15C3F and the job only writes 0x16CA0/0x16CB0
  inside its image. However:
  - the PM may keep the code buffer resident (shareable) or reload it;
  - the tables hold absolute addresses, so the module only works at LS 0x4000;
  - a native hook must key on the image fingerprint (3b6e4ed16a69/e11b00) plus the LS entry address.
- **Unknowns:**
  - ops 10, 13, 17, 20, 23, 24, 27, 32, 34, 35, 39-42 are only partly decoded;
  - the exact cull-parameter layout (S+0x240, S+0x1E0 112 B, S+0x1F0 64 B);
  - which pass loop actually multiplies the PUT volume. Op 36 compresses and emits per pass; whether passes
    differ beyond EAs (redundant re-emission = cheap win) was **not** established and should be measured with
    a per-pass PUT hash.
