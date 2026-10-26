<p align="center"><img src="work/mods/repain_logo.png" width="640" alt="RE-PAIN"></p>

# REPAIN

Static recompilation of PAIN (PS3, BCES00548) to Windows/x64 with ps3recomp.

## Play
`PlayPain.cmd` (builds go to `port\build\PainRecomp.exe`, the game runs from `work\`).
- **F1** in game: settings overlay — internal resolution (x1–x4), 60 FPS frame interpolation, vertical sync,
  FPS counter, game language (English, Français, Deutsch, Español, Italiano). Saved in
  `work\repain_settings.ini`.
- Every main-menu mode is unlocked from the start (the tutorial is marked done in the save;
  `PAIN_NO_UNLOCK=1` keeps the game's own rule).
- Texture replacements: `work\mods\textures.txt` (`<hash> <png>`; `PAIN_TEX_LIST=1` logs the hashes).

### 07.60 build (last title update: more themes, characters, Hurt Falls)
`PlayPain760.cmd` runs `port\build760\PainRecomp.exe` on `game\EBOOT_0760.ELF` (decrypted with RPCS3, free
licence) with the merged update data in `game\update760\USRDIR`. Menus, theme select and levels play at 30 FPS
(Downtown, Gym, Amusement Park tested). Paid DLC themes still need their own licences (`.rap` from your PS3,
`work\rap2rifkey.py`). The lifted code, the 159 level scripts and the update data are regenerated, not
stored: the steps are in `NOTES.md` (sections "07.60 ...").

## Repository
This private repository holds the port's sources and scripts, the game's disc files (`game/`, large files in
Git LFS), the lifted PPU code (`work/recompiled/`) and the mods (`work/mods/`). Not included:
- `tools/` — the portable toolchain (cmake, ninja, llvm, python, MSVC SDK);
- `ps3recomp/` — upstream https://github.com/sp00nznet/ps3recomp at commit
  `a6d76c895f77eb30b90a806c830544e61821b77f`, with `patches/ps3recomp-pain.patch` applied
  (`git apply ../patches/ps3recomp-pain.patch` from inside the checkout).

Start with `HANDOFF.md` (state, build, measurement), then `NOTES.md` (the full log).
