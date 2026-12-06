# REPAIN fixes: PlayStation Move modes, F1/F2 on the pad, 165 Hz speed, PlayStation pads, FPS limit, per-controller prompts, depth-read fix, vibration setting, grey character fix

Built on top of REPAIN `v0.760-2026.12.04` (ps3recomp `a6d76c8` + `patches/ps3recomp-pain.patch`).

All the ps3recomp changes are in `patches/ps3recomp-pain.patch` (apply it to a clean ps3recomp `a6d76c8` checkout,
as before); the port changes are in `port/main.cpp`, `port/pain_mods.cpp`, `port/pain_prx.cpp` and `README.md`.

New files: `work/mods/xbox/`, `xbox360/`, `ps4/`, `ps5/` (PNGs + `textures.txt` each), `work/pad_prompts/` (the
generator, plus `photos/` of the four pads, which are product photos), `drivers/DsHidMini (DualShock 3)/` (the signed
DsHidMini 3.28.0 installer, BSD-3), and `.gitignore` whitelist lines for `drivers/`, `work/pad_prompts/` and this file.

The patch was checked by applying it to a clean checkout and comparing every file. The build is a full Release build
with `port/CMakeLists.txt` (ThinLTO + `pain760.profdata` PGO), clang-cl 23.1.7.

## 1. PlayStation Move modes are playable (README known issue)

There were three bugs between PAIN and the Move, and with all three fixed an emulated Move works.

**a. Camera error codes were wrong (`libs/hardware/cellCamera.h`).** The header had `NOT_STARTED = 0x80140807`,
which is `DEVICE_NOT_FOUND` in the SDK; the other codes were shifted too. PAIN's per-frame Move update
(`func_00106190` -> `func_00146A00`, `cellCameraReadEx`) branches on the real codes (0x80140803 not init,
0x80140806 not open, 0x80140807 device not found, 0x80140809 not started). So every "not started yet" read as
"camera gone": it printed `SYSTEM CAMERA ERROR - Device not found` every frame (about 1,300 lines in a normal
session log) and closed the camera again. Codes are now the SDK values.

**b. `cellCameraReadEx` used the wrong struct layout, and `cellCameraGetBufferInfoEx` was missing.** ReadEx wrote
frame/bytesread at +0/+4, over the caller's `version`. The real `CellCameraReadEx` is version @0, frame @4,
bytesread @8, timestamp @0x10, pbuf @0x18, and PAIN reads the timestamp at +0x10. `GetBufferInfoEx`
(NID 0x0E63C444) was unresolved, so it faked CELL_OK with an unfilled struct; it now returns the open camera's info.
ReadEx/Start also check init / open / attached / started in the library's order.

**c. libgem was a "no Move" stub (`libs/hardware/cellGem.c`).** It is now an emulated Move on the mouse, following
the SDK contract (RPCS3's layouts and codes):
- every gem import PAIN uses: GetInfo, GetState, GetInertialState, GetImageState, Calibrate (+ status flags /
  `SPHERE_CALIBRATING`), ClearStatusFlags, InvalidateCalibration, PrepareCamera, TrackHues, GetHue, FilterState,
  ForceRGB, SetRumble, UpdateStart/Finish, Reset;
- the cursor over the window is where the Move points, with image u/v, camera-space position (mm) and orientation
  quaternion all consistent; velocity, acceleration and angular velocity come from cursor motion; the
  accelerometer reads gravity in sensor space;
- buttons: left = T, right = MOVE, middle = CROSS, mouse X1/X2 = CIRCLE/SQUARE, Enter = START, Tab = SELECT,
  Z/X/A/S = CROSS/CIRCLE/SQUARE/TRIANGLE;
- the header's gem error codes were also shifted (`UNINITIALIZED` is 0x80121803, `INVALID_PARAMETER`
  0x80121804); "not connected" / "not calibrated" are positive return values, not errors.

**When the Move is connected (important).** 07.60 uses a connected Move *everywhere*: with one plugged in,
Downtown FreePlay opens the Move calibration screen instead of playing on the pad (verified: 133 draws on the
calibration screen vs 5,111 in the level). So by default (**Auto**) the emulated Move is connected only while a
Move level is loaded. The level is taken from the files the game opens: `ppu_fs.cpp`'s `cellFsOpen` passes each
path to `ps3_gem_note_open`, and a level is a Move level if its theme is `MoveModes`, or its challenge name
contains `MOVE` (FreePlayMOVE, HORSEMOVE, FWExplosives...MOVE, MOVEDarts), or it is CrateShoot, SuckMode or
Bombshell.

Setting `move=` (F1 row "PlayStation Move (mouse)"): 0 Off (the old behaviour, no camera), 1 Auto (default),
2 Always. `move_invert_x` / `move_invert_y` flip the pointing axes. `PS3_GEM=0` forces it off.

`port/main.cpp` now attaches the virtual camera unless `move=0`, and sets `PS3_CAMERA_PATTERN=0`, a new switch
in cellCamera.c that serves a plain dark frame instead of the test card. That test card was why the camera
was disabled for 07.60.

**Verified** (autorun, `MoveModes/CrateShoot`): the camera opens (`System Camera - device starting`), there
are no `CAMERA ERROR` lines, the game starts its `sdu_motion_cont` thread and shows its own Move calibration
screen; holding T+Move (both mouse buttons) runs `cellGemCalibrate`, the game prints `Motion Controller
calibrating`, and the shooting gallery comes up at 30 FPS. Downtown FreePlay in Auto mode plays as before. No
unresolved NIDs. **Not verified:** that aiming lands exactly where the cursor is in every Move mode (the axis
signs follow the SDK convention; the invert settings are there in case one is mirrored), and MOVEDarts' throw
feel. Those need someone to play them.

## 2. F1 / F2 from the pad (README known issue: "F1 and F2 work from the keyboard only")

`libs/input/cellPad.c` (XInput) + `rsx_d3d12_backend.c`:
- overlay closed: **Select + Start** = F1 (settings), **Select + Triangle (Y)** = F2 (trophies);
- overlay open: d-pad / left stick = arrows (held: repeat after 380 ms, then every 110 ms), A = Enter,
  B or Start = Esc, LB / RB = page up / down, Y = F2;
- while the overlay is open, and afterwards until every button is released, the pad's input does not reach the
  game (so the B that closes the panel is not a circle in game);
- the keys are posted to the window (`g_pad_overlay_key` -> `PostMessage(WM_KEYDOWN)`), so `ovl_key` still
  runs only on the window thread; cellPad has no link dependency on the backend;
- the panel has the new Move row, a second footer line with the pad hints (5 languages), and the trophy list
  footer mentions LB/RB and B.

**Verified:** the panel renders with the new row and footer (opened by a posted F1, RSX capture). **Not
verified with a physical pad:** no XInput controller was connected on the test machine.

## 3. Game ran 8 % slow on 165 Hz monitors (`port/main.cpp`, `vblank_clock`)

The beat was `display / round(display / 60)` whenever that landed in 50-65 Hz. For 165 Hz that is 165 / 3 =
**55 Hz**, and the limiter (a frame every second beat) ran the whole game at 27.5 FPS. Any panel from about 155
to 195 Hz did the same (160 -> 53.3, 170 -> 56.7, 175 -> 58.3). The DWM-derived beat is now used only when it is
within 1 Hz of 60 (60, 120, 180, 240...); other rates keep 59.94. The per-monitor follow-up check uses the same
rule. **Verified** on a 165 Hz panel: `display 165.000 Hz -> guest beat 59.940 Hz` (it was 54.999).

## 4. PlayStation pads without Steam or DS4Windows (`libs/input/cellPad.c`)

XInput only sees Xbox pads. cellPad now also reads Sony pads straight from their HID reports (hid.dll + SetupAPI, via
`#pragma comment(lib)`, so there is no CMake change):
- DualSense 054C:0CE6 and Edge 0DF2 (USB report 0x01; BT 0x31, switched to by reading feature report 0x05);
- DualShock 4 054C:05C4 / 09CC / adapter 0BA0 (USB 0x01; BT 0x11 after feature 0x02); the reduced BT 0x01 report too;
- DualShock 3 054C:0268 under DsHidMini SXS / SDF (report id 0x01 / 0x00, native layout, real button pressure). Its
  DS4Windows mode shows up as a DS4 and its XInput mode as an Xbox pad, so every mode works. Without DsHidMini (Windows'
  own HID driver) a DS3 on USB sends nothing until started: cellPad reads feature report 0xF2 (as Linux's hid-sony
  does) and 0xF5, then sends the PS3's 0xF4 42 0C, all with buffers of the device's full feature-report length (the
  old 5-byte SetFeature is refused by hidclass when the declared length is longer). It logs whether each call
  worked. Not tested: no DS3 here. Bluetooth always needs DsHidMini (pairing).

A hotplug thread rescans every 2 s; each pad has a blocking reader thread. A pad takes the first port no XInput pad
holds and keeps it. Rumble (`cellPadSetActDirect`) is stored and sent from the reader thread (USB and BT output
reports, BT ones with the 0xA2-seeded CRC-32), so the guest never blocks on HID I/O. Sticks keep the pad's own 0-255
scale with a small dead zone that snaps to 128 (never 127). The PS button = Select + Start (F1). `PAD_SONY=0` turns it
off, for setups where Steam Input / DS4Windows already expose the pad as XInput.

**Verified:** a DualSense on USB is detected in game (`[cellPad] DualSense connected (USB, report 64 bytes)`) and its
reports parse (sticks centred, no buttons, from a standalone build of the same code). **Not verified:** button
presses in game, rumble, Bluetooth, DualShock 4, DualShock 3.

The overlay's pad hints and the Shake row's button names follow the controller last used (`g_pad_kind`: Xbox
View / Menu / A / B / LB / RB, PlayStation PS / Select / Triangle / Cross / Circle / L1 / R1).

## 5. FPS limit (`libs/video/cellGcmSys.c`, F1 row)

F1 > "FPS limit": Off (the game's own 30) / 10 / 15 / 20 / 25, setting `fps_limit=`. The wait is at the guest's flip
request (`_cellGcmSetFlipCommand` / `...WithWaitLabel`, on the guest thread, high-resolution waitable timer, no
catch-up burst after a slow frame), so the frame clock, window pump and vblank beat keep their pace. The FPS box
shows `(limit N)`.

**Measured:** PAIN steps its world once per frame, so the limit also slows the game: Downtown traffic moved ~300 px
per 0.7 s at 30 FPS and ~150 px at the 15 FPS limit. The F1 row says so (`speed 50%`), and the README too.

## 6. Button prompts and the controller picture follow the pad (`port/pain_mods.cpp`, `rsx_d3d12_backend.c`, `cellPad.c`)

With an Xbox pad as the controller in use, PAIN's own PlayStation prompts are shown as Xbox ones: the menu icons in
`UI/PS3Data/BasePackage.pix` (Cross/Circle/Square/Triangle -> A/B/X/Y, L1/R1 -> LB/RB, L2/R2 -> LT/RT, L3/R3 -> LS/RS,
Select/Start -> View/Menu), the HUD's L2/R2 badges (`HUD.pix`) and the tutorial tooltip sprite sheets (`DL/ToolTips`:
launch, triangle, R2, return, start, resetScene). `work/pad_prompts/pad_prompts.py` decodes the `.pix` files ("segs"
zlib containers around GCM texture tables; DXT1/5 and ARGB), paints the PlayStation symbol or label out and draws the
new one (text by GDI+), and writes one set per pad, keyed by the backend's FNV-1a hash of the first mip. The hashes
are computed offline; the existing logo entry `CCC00DF2` checks the method.

| Set | Pad | Contents |
|---|---|---|
| `mods/xbox` | Xbox One / Series | the Xbox prompts, View / Menu, Xbox One picture |
| `mods/xbox360` | Xbox 360 | Back / Start, 360 picture (the rest falls back to `xbox`) |
| `mods/ps4` | DualShock 4 | Share / Options, DS4 picture |
| `mods/ps5` | DualSense | Create / Options, DualSense picture |

The pictures replace the DualShock 3 photo on the pause menu's CONTROLLER page (BasePackage 23, 352x232) and the
HUD's small framed pad icon (HUD 48). `pad_photos.py` cuts the pads out of photos on white (neutral pixels joined
to the border are backdrop or shadow; the pads are never exactly neutral) and scales each one, the same both ways
(never stretched), into the area the DS3's body takes on the picture, so the labels under it stay off the pad. The
DS3 photo is tilted and these are flat, so the buttons are not where the game's callout lines end; the lines are
moved instead:
- the game draws each line as one quad (80x16 and 128x16 sprites) whose corners it writes every frame, in the same
  space as the page's photo. `upload_quads_vp` (`rsx_d3d12_backend.c`) notes the photo's quad (found by the photo's
  texture hash) and, while an Xbox / PS4 / PS5 set is shown, moves the end of each line that lies on one of the DS3
  photo's buttons to the same button on the set's picture. The label end stays and the line keeps its width. The
  game's memory is not touched (only the backend's copy of the vertices changes);
- the pairs come from each set's `textures.txt` as `callout <DS3 x> <DS3 y> <x> <y>` lines (picture pixels, written
  by `pad_prompts.py` from the button positions in `pad_photos.py`; nine buttons: d-pad, face cluster, top and bottom
  face buttons, both sticks, Select / Share / Create / View / Back, both shoulders). `pain_mods.cpp` reads them and
  hands them to the backend through the new `g_rsx_callouts` hook. A line means the same button on every pad, so on
  Xbox pads the "Aim" lines go to the real d-pad and left stick. `PAD_CALLOUTS=0` leaves the lines where they were.

cellPad now reports the model too (`g_pad_model`: 1 One / Series, 2 360, 3 DS3, 4 DS4, 5 DualSense). 360 vs One comes
from `XInputGetCapabilitiesEx` (xinput1_4 ordinal 108) vendor / product id; anything that is not a Microsoft 360 pad
counts as One / Series. The backend keeps one replacement per set in the slot (`repl_set[4]`, via the new
`g_rsx_tex_replace_set`, which replaces `g_rsx_tex_replace_xbox`) and the draw picks by model (`TEX_SET_PICK`), so it
follows the pad with no re-upload. The overlay hints rename buttons per model too (Back / Start, Share, Create).
`PAD_PROMPTS=xbox|xbox360|ps|ps4|ps5` pins one.

**Verified** (`PAD_PROMPTS=xbox`): the main menu shows "A Select" and the theme select "A Select / Y Back"
(`[mods] texture A0E6DBB8 (64x64) replaced by mods\xbox\menu_A.png`). In game (`PAD_PROMPTS=ps4`, `ps5`, `xbox`, `xbox360`, the game's own frame capture) all three CONTROLLER
pages (In Launcher, In Air, In Aerial View) show the flat picture with every callout line on its button; with `ps` the
page is the game's own, unchanged. Not verified with
the real pads: model detection (XInputGetCapabilitiesEx, DS4 vs DualSense switching). The d-pad / stick tooltips are
unchanged (both pads have them).

## 7. Draws that sample their own depth buffer (`libs/video/rsx_d3d12_backend.c`)

Some draws (PAIN's soft particles) sample the zeta buffer they are also bound to as the depth target. The backend
read the live depth resource through an SRV while it was still in `DEPTH_WRITE`, which D3D12 leaves undefined (with
depth compression it can return stale values). Such a draw now samples a snapshot of that zeta: each `ZBuf` has a
`snap` copy plus write / snapshot generations; depth clears and depth- or stencil-writing draws bump the write
generation, and the copy is refreshed (`CopyResource`, with the transitions around it) only when a sampling draw finds
it out of date. Zetas sampled while not bound are unchanged. `ZTEX_SELF_LIVE=1` restores the old live read.

**Verified:** gameplay runs look the same as before (Downtown FreePlay, launches, landings). It is a correctness fix;
it does not change a visible bug we know of.

## 8. Vibration setting, off by default (`libs/input/cellPad.c`, `libs/video/rsx_d3d12_backend.c`)

New F1 row **Vibration** (Yes / No, saved as `rumble=` in `repain_settings.ini`, default **No**). While it is off,
`cellPadSetActDirect` sends every request as both motors stopped, for Xbox pads (XInput), PlayStation pads (the
direct reader) and SDL alike. Turning it on gives the old behaviour. The settings panel is 40 px taller for the row.

**Verified:** builds clean; the patch reproduces the SRC files.

## 9. Grey character silhouette (`port/main.cpp`)

For a few frames, mostly in flight and more when the PC is busy, the character showed as a flat grey shape (the
colour pass's clear colour, 142,119,127). The WWS geometry jobs (job 203) skin the character once per pass. With one
extra SecondSpurs lane they fell behind the next Havok step, so the depth prepass and the colour pass got two
different poses, and the colour pass failed the depth test against the prepass's. The default is now
`SPURS_EXTRA_SPUS=SecondSpurs:2,MainSpurs:2` (was `SecondSpurs:1`).

**Verified:** Downtown FreePlay, 5 launches per session, counting frames with a flat patch of the clear colour in the
game's own recorder output:

| `SPURS_EXTRA_SPUS` | Grey frames per session |
|---|---|
| `SecondSpurs:0,MainSpurs:2` | 237, 101, 213, 125 |
| `SecondSpurs:1,MainSpurs:2` (old default) | 0 to 53 |
| `SecondSpurs:2,MainSpurs:2` (new default) | 0, 0, 0 |
| `SecondSpurs:1,MainSpurs:0` | 5, 12, 5 |
| old default, with 12 threads of CPU-load bursts | 149 |
| new default, with the same load | 2 |

Fewer Havok lanes alone did not help, so the render lanes are what matters. No FPS change seen (title bar ~27.6
both ways). Under that heavy artificial load one 2-frame flash remained.
## Not changed

- PAINball's ~0.4 s stop at each turn change and Museum FreePlay3's heavy frames: your notes already trace them
  to the game's Havok work (the main thread consuming job 203's events); there was no fix I could verify.
- Online play (no servers) and real Move hardware (it would need real camera tracking).
