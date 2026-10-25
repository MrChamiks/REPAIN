# REPAIN

Static recompilation of PAIN (PS3, BCES00548) to Windows/x64 with ps3recomp.

Not in this repository (you need your own copies):
- `game/` — the game's disc files (`game/disc/PS3_GAME/...`, decrypted `EBOOT.elf`);
- `tools/` — the portable toolchain (cmake, ninja, llvm, python, MSVC SDK);
- `ps3recomp/` — upstream https://github.com/sp00nznet/ps3recomp at commit
  `a6d76c895f77eb30b90a806c830544e61821b77f`, with `patches/ps3recomp-pain.patch` applied
  (`git apply ../patches/ps3recomp-pain.patch` from inside the checkout);
- `work/recompiled/` — the lifted PPU code, regenerated from the EBOOT (see `HANDOFF.md`).

Start with `HANDOFF.md` (state, build, measurement), then `NOTES.md` (the full log).
