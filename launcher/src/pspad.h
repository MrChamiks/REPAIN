// pspad.h -- PlayStation controllers (DualSense, DualSense Edge, DualShock 4) read directly over HID, USB or
// Bluetooth, and shown as XInput controllers.
//
// Windows has no XInput driver for Sony controllers, and the game (cellPad) and the join window read only XInput.
// The xinput1_4.dll proxy (port\build760, next to PainRecomp.exe) and the join window use this reader, so a PS5 or
// PS4 controller works with no extra program (DS4Windows, Steam Input). Rumble works too.
//
// A background thread looks for controllers every 2 s and reads each one on its own thread. Each controller keeps
// its place (0..3) while it stays connected: a new controller takes the lowest free place. A controller that
// another program opened for itself only (DS4Windows with HidHide, for example) cannot be opened and is left to
// that program, so it does not show up twice. REPAIN_NO_PSPAD=1 in the environment turns the reader off.
#pragma once
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#include <xinput.h>

#include <cstddef>
#include <cstdint>

namespace pspad {

enum Kind { KIND_NONE = 0, KIND_DUALSENSE = 1, KIND_DUALSHOCK4 = 2 };

// Starts the reader once (later calls do nothing). Returns false if it is turned off.
bool Start();

static const int kPlaces = 4;
// The controller at place 0..3: false if there is none.
bool Get(int place, XINPUT_GAMEPAD* g);
// Kind of the controller at a place (KIND_NONE if empty), and whether it is on Bluetooth.
Kind PlaceKind(int place, bool* bluetooth = nullptr);
// Rumble in XInput units: left = the big low-frequency motor, right = the small one.
void SetRumble(int place, WORD left, WORD right);

// ---- for tests: the report parser and the output report builder, with no device ----
// The kind of a USB vendor/product id, or KIND_NONE.
Kind KindOf(uint16_t vid, uint16_t pid);
// One input report (report id in buf[0]) into an XInput pad. False if the report is not one of the known layouts.
// `bluetooth`: the report came over Bluetooth (the same report id has another layout there).
bool ParseInput(Kind k, bool bluetooth, const uint8_t* buf, size_t n, XINPUT_GAMEPAD* g);
// The output report that sets the rumble (and, on a DualShock 4, the light bar colour). Returns its length (the
// device's output report length on USB: 48 for a DualSense, 32 for a DualShock 4; 78 on Bluetooth), 0 on error.
size_t BuildRumble(Kind k, bool bluetooth, uint8_t seq, WORD left, WORD right, uint8_t* out, size_t cap);
// CRC-32 (zlib polynomial) as the Bluetooth reports use it: seeded with one byte (0xA2 output, 0xA3 feature).
uint32_t Crc32(uint8_t seed, const uint8_t* p, size_t n);

}  // namespace pspad
