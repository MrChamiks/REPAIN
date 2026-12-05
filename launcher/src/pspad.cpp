// pspad.cpp -- PlayStation controllers over HID (see pspad.h).
//
// Report layouts (Sony's HID reports; the same as Linux hid-playstation / hid-sony and SDL use):
//   "A" (DualShock 4 USB 0x01, DualShock 4 BT 0x11, and the short BT 0x01 report of both controllers before they
//       are switched to full reports):  LX LY RX RY  b0 b1 b2  L2 R2
//   "B" (DualSense USB 0x01, DualSense BT 0x31):  LX LY RX RY  L2 R2  counter  b0 b1 b2
//   b0: low 4 bits the d-pad (0 = up, clockwise to 7 = up-left, 8 = none), 0x10 square, 0x20 cross, 0x40 circle,
//       0x80 triangle;  b1: 0x01 L1, 0x02 R1, 0x10 share/create, 0x20 options, 0x40 L3, 0x80 R3;
//   b2: 0x01 PS, 0x02 touchpad click.
// Sticks are 0..255 with 128 at the centre and y = 0 at the top.
// On Bluetooth the controllers send the short 0x01 report until the host reads a feature report (DualSense 0x05,
// DualShock 4 0x02, the calibration); then the full report, which the rumble needs too. Bluetooth output reports
// end with a CRC-32 of 0xA2 + the report.
#include "pspad.h"

// MinGW's hidsdi.h has no extern "C" of its own
extern "C" {
#include <hidsdi.h>
}
#include <setupapi.h>

#include <cstring>
#include <string>

namespace pspad {

Kind KindOf(uint16_t vid, uint16_t pid) {
    if (vid != 0x054C) return KIND_NONE;
    switch (pid) {
    case 0x0CE6:  // DualSense
    case 0x0DF2:  // DualSense Edge
        return KIND_DUALSENSE;
    case 0x05C4:  // DualShock 4 (first model)
    case 0x09CC:  // DualShock 4 (second model)
    case 0x0BA0:  // DualShock 4 USB wireless adapter
        return KIND_DUALSHOCK4;
    }
    return KIND_NONE;
}

uint32_t Crc32(uint8_t seed, const uint8_t* p, size_t n) {
    static uint32_t table[256];
    static bool ready = false;
    if (!ready) {
        for (uint32_t i = 0; i < 256; i++) {
            uint32_t c = i;
            for (int k = 0; k < 8; k++) c = (c & 1) ? 0xEDB88320u ^ (c >> 1) : c >> 1;
            table[i] = c;
        }
        ready = true;
    }
    uint32_t c = 0xFFFFFFFFu;
    c = table[(c ^ seed) & 0xFF] ^ (c >> 8);
    for (size_t i = 0; i < n; i++) c = table[(c ^ p[i]) & 0xFF] ^ (c >> 8);
    return c ^ 0xFFFFFFFFu;
}

static SHORT StickX(uint8_t v) { return (SHORT)((int)v * 257 - 32768); }   // 0 -> -32768, 255 -> 32767
static SHORT StickY(uint8_t v) { return (SHORT)(32767 - (int)v * 257); }   // 0 (top) -> 32767

static void Fill(const uint8_t* sticks, uint8_t b0, uint8_t b1, uint8_t b2, uint8_t l2, uint8_t r2,
                 XINPUT_GAMEPAD* g) {
    static const WORD hat[9] = {
        XINPUT_GAMEPAD_DPAD_UP,
        XINPUT_GAMEPAD_DPAD_UP | XINPUT_GAMEPAD_DPAD_RIGHT,
        XINPUT_GAMEPAD_DPAD_RIGHT,
        XINPUT_GAMEPAD_DPAD_DOWN | XINPUT_GAMEPAD_DPAD_RIGHT,
        XINPUT_GAMEPAD_DPAD_DOWN,
        XINPUT_GAMEPAD_DPAD_DOWN | XINPUT_GAMEPAD_DPAD_LEFT,
        XINPUT_GAMEPAD_DPAD_LEFT,
        XINPUT_GAMEPAD_DPAD_UP | XINPUT_GAMEPAD_DPAD_LEFT,
        0,
    };
    WORD w = hat[(b0 & 0x0F) < 8 ? (b0 & 0x0F) : 8];
    if (b0 & 0x10) w |= XINPUT_GAMEPAD_X;               // square
    if (b0 & 0x20) w |= XINPUT_GAMEPAD_A;               // cross
    if (b0 & 0x40) w |= XINPUT_GAMEPAD_B;               // circle
    if (b0 & 0x80) w |= XINPUT_GAMEPAD_Y;               // triangle
    if (b1 & 0x01) w |= XINPUT_GAMEPAD_LEFT_SHOULDER;   // L1
    if (b1 & 0x02) w |= XINPUT_GAMEPAD_RIGHT_SHOULDER;  // R1
    if (b1 & 0x10) w |= XINPUT_GAMEPAD_BACK;            // share / create = SELECT
    if (b1 & 0x20) w |= XINPUT_GAMEPAD_START;           // options = START
    if (b1 & 0x40) w |= XINPUT_GAMEPAD_LEFT_THUMB;      // L3
    if (b1 & 0x80) w |= XINPUT_GAMEPAD_RIGHT_THUMB;     // R3
    if (b2 & 0x01) w |= 0x0400;                         // PS = the guide button (XInputGetStateEx)
    if (b2 & 0x02) w |= XINPUT_GAMEPAD_BACK;            // touchpad click = SELECT too (the PS3 pad has none)
    g->wButtons = w;
    g->bLeftTrigger = l2;
    g->bRightTrigger = r2;
    g->sThumbLX = StickX(sticks[0]);
    g->sThumbLY = StickY(sticks[1]);
    g->sThumbRX = StickX(sticks[2]);
    g->sThumbRY = StickY(sticks[3]);
}

static bool LayoutA(const uint8_t* p, XINPUT_GAMEPAD* g) { Fill(p, p[4], p[5], p[6], p[7], p[8], g); return true; }
static bool LayoutB(const uint8_t* p, XINPUT_GAMEPAD* g) { Fill(p, p[7], p[8], p[9], p[4], p[5], g); return true; }

bool ParseInput(Kind k, bool bluetooth, const uint8_t* buf, size_t n, XINPUT_GAMEPAD* g) {
    if (!buf || !g || n < 10) return false;
    if (k == KIND_DUALSENSE) {
        if (!bluetooth && buf[0] == 0x01 && n >= 11) return LayoutB(buf + 1, g);
        if (bluetooth && buf[0] == 0x31 && n >= 12) return LayoutB(buf + 2, g);
        if (bluetooth && buf[0] == 0x01) return LayoutA(buf + 1, g);
        return false;
    }
    if (k == KIND_DUALSHOCK4) {
        if (buf[0] == 0x01) return LayoutA(buf + 1, g);
        if (bluetooth && buf[0] == 0x11 && n >= 12) return LayoutA(buf + 3, g);
        return false;
    }
    return false;
}

size_t BuildRumble(Kind k, bool bluetooth, uint8_t seq, WORD left, WORD right, uint8_t* out, size_t cap) {
    uint8_t big = (uint8_t)(left >> 8), small = (uint8_t)(right >> 8);
    if (k == KIND_DUALSENSE) {
        if (!bluetooth) {
            if (cap < 48) return 0;
            memset(out, 0, 48);
            out[0] = 0x02;
            out[1] = 0x03;    // valid flags: compatible vibration, haptics select (rumble emulation)
            out[3] = small;   // right motor (high frequency)
            out[4] = big;     // left motor (low frequency)
            return 48;
        }
        if (cap < 78) return 0;
        memset(out, 0, 78);
        out[0] = 0x31;
        out[1] = (uint8_t)((seq & 0x0F) << 4);
        out[2] = 0x10;        // tag
        out[3] = 0x03;
        out[5] = small;
        out[6] = big;
        uint32_t c = Crc32(0xA2, out, 74);
        out[74] = (uint8_t)c; out[75] = (uint8_t)(c >> 8); out[76] = (uint8_t)(c >> 16); out[77] = (uint8_t)(c >> 24);
        return 78;
    }
    if (k == KIND_DUALSHOCK4) {
        if (!bluetooth) {
            if (cap < 32) return 0;
            memset(out, 0, 32);
            out[0] = 0x05;
            out[1] = 0x03;    // rumble + light bar
            out[4] = small;
            out[5] = big;
            out[6] = 0x00; out[7] = 0x10; out[8] = 0x40;   // light bar: dim blue
            return 32;
        }
        if (cap < 78) return 0;
        memset(out, 0, 78);
        out[0] = 0x11;
        out[1] = 0xC0;        // HID report + CRC
        out[3] = 0x03;
        out[6] = small;
        out[7] = big;
        out[8] = 0x00; out[9] = 0x10; out[10] = 0x40;
        uint32_t c = Crc32(0xA2, out, 74);
        out[74] = (uint8_t)c; out[75] = (uint8_t)(c >> 8); out[76] = (uint8_t)(c >> 16); out[77] = (uint8_t)(c >> 24);
        return 78;
    }
    return 0;
}

// ---------------------------------------------------------------------------------------------------------------
// Devices
// ---------------------------------------------------------------------------------------------------------------
struct Place {
    volatile LONG used;       // a reader thread owns this place
    Kind kind;
    bool bt;
    std::wstring path;
    SRWLOCK lock;
    XINPUT_GAMEPAD pad;
    bool valid;               // at least one report parsed
    WORD wantL, wantR;        // rumble asked for
    HANDLE rumbleEvent;
};
static Place gPlace[kPlaces];
static INIT_ONCE gOnce = INIT_ONCE_STATIC_INIT;
static bool gOn = false;

static void Reader(int i, HANDLE h, USHORT inLen, USHORT outLen) {
    Place& pl = gPlace[i];
    std::string in(inLen ? inLen : 64, '\0');
    std::string out(outLen > 78 ? outLen : 78, '\0');
    OVERLAPPED ov = {};
    ov.hEvent = CreateEventW(nullptr, TRUE, FALSE, nullptr);
    WORD sentL = 0, sentR = 0;
    uint8_t seq = 0;
    int fails = 0;
    for (;;) {
        ResetEvent(ov.hEvent);
        DWORD got = 0;
        BOOL ok = ReadFile(h, &in[0], (DWORD)in.size(), &got, &ov);
        if (!ok && GetLastError() != ERROR_IO_PENDING) break;
        HANDLE w[2] = {ov.hEvent, pl.rumbleEvent};
        bool done = false;
        while (!done) {
            DWORD r = WaitForMultipleObjects(2, w, FALSE, 1000);
            if (r == WAIT_OBJECT_0) {
                done = true;
            } else if (r == WAIT_OBJECT_0 + 1) {
                AcquireSRWLockShared(&pl.lock);
                WORD l = pl.wantL, rr = pl.wantR;
                ReleaseSRWLockShared(&pl.lock);
                if (l != sentL || rr != sentR) {
                    size_t n = BuildRumble(pl.kind, pl.bt, seq++, l, rr, (uint8_t*)&out[0], out.size());
                    if (n) {
                        // on USB the report must be exactly the device's output length
                        size_t len = (!pl.bt && outLen) ? outLen : n;
                        OVERLAPPED wo = {};
                        wo.hEvent = CreateEventW(nullptr, TRUE, FALSE, nullptr);
                        DWORD wr = 0;
                        if (WriteFile(h, out.data(), (DWORD)len, &wr, &wo) || GetLastError() == ERROR_IO_PENDING)
                            if (WaitForSingleObject(wo.hEvent, 100) != WAIT_OBJECT_0) CancelIoEx(h, &wo);
                        GetOverlappedResult(h, &wo, &wr, TRUE);
                        CloseHandle(wo.hEvent);
                    }
                    sentL = l; sentR = rr;
                }
            } else if (r == WAIT_TIMEOUT) {
                // a Bluetooth controller that went to sleep sends nothing: keep waiting, the read stays pending
            } else {
                break;
            }
        }
        if (!GetOverlappedResult(h, &ov, &got, FALSE)) {
            if (++fails > 3) break;   // unplugged, or switched off
            continue;
        }
        fails = 0;
        XINPUT_GAMEPAD g;
        if (ParseInput(pl.kind, pl.bt, (const uint8_t*)in.data(), got, &g)) {
            AcquireSRWLockExclusive(&pl.lock);
            pl.pad = g;
            pl.valid = true;
            ReleaseSRWLockExclusive(&pl.lock);
        }
    }
    CancelIoEx(h, &ov);
    CloseHandle(ov.hEvent);
    CloseHandle(h);
    AcquireSRWLockExclusive(&pl.lock);
    pl.valid = false;
    pl.kind = KIND_NONE;
    pl.path.clear();
    ReleaseSRWLockExclusive(&pl.lock);
    InterlockedExchange(&pl.used, 0);
}

static bool PathOpen(const std::wstring& p) {
    for (auto& pl : gPlace) {
        AcquireSRWLockShared(&pl.lock);
        bool same = pl.used && pl.path == p;
        ReleaseSRWLockShared(&pl.lock);
        if (same) return true;
    }
    return false;
}

static void TryOpen(const std::wstring& path) {
    if (PathOpen(path)) return;
    HANDLE q = CreateFileW(path.c_str(), 0, FILE_SHARE_READ | FILE_SHARE_WRITE, nullptr, OPEN_EXISTING, 0, nullptr);
    if (q == INVALID_HANDLE_VALUE) return;
    HIDD_ATTRIBUTES a = {};
    a.Size = sizeof a;
    BOOL got = HidD_GetAttributes(q, &a);
    CloseHandle(q);
    if (!got) return;
    Kind k = KindOf(a.VendorID, a.ProductID);
    if (k == KIND_NONE) return;
    // shared read/write: a program that holds the controller for itself makes this fail, and it keeps it
    HANDLE h = CreateFileW(path.c_str(), GENERIC_READ | GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE, nullptr,
                           OPEN_EXISTING, FILE_FLAG_OVERLAPPED, nullptr);
    if (h == INVALID_HANDLE_VALUE) return;
    PHIDP_PREPARSED_DATA pp = nullptr;
    HIDP_CAPS caps = {};
    if (!HidD_GetPreparsedData(h, &pp)) { CloseHandle(h); return; }
    HidP_GetCaps(pp, &caps);
    HidD_FreePreparsedData(pp);
    if (caps.UsagePage != 0x01 || (caps.Usage != 0x05 && caps.Usage != 0x04)) { CloseHandle(h); return; }
    // USB reports are 64 bytes; Bluetooth ones longer (78 and up)
    bool bt = caps.InputReportByteLength > 64;
    if (bt) {
        // read the calibration: the controller then sends full reports
        uint8_t f[128] = {0};
        f[0] = k == KIND_DUALSENSE ? 0x05 : 0x02;
        ULONG fl = caps.FeatureReportByteLength;
        if (fl < 2 || fl > sizeof f) fl = k == KIND_DUALSENSE ? 41 : 37;
        HidD_GetFeature(h, f, fl);
    }
    int slot = -1;
    for (int i = 0; i < kPlaces; i++)
        if (InterlockedCompareExchange(&gPlace[i].used, 1, 0) == 0) { slot = i; break; }
    if (slot < 0) { CloseHandle(h); return; }
    Place& pl = gPlace[slot];
    AcquireSRWLockExclusive(&pl.lock);
    pl.kind = k;
    pl.bt = bt;
    pl.path = path;
    pl.valid = false;
    pl.wantL = pl.wantR = 0;
    ReleaseSRWLockExclusive(&pl.lock);
    USHORT inLen = caps.InputReportByteLength, outLen = caps.OutputReportByteLength;
    HANDLE t = CreateThread(nullptr, 0, [](LPVOID p) -> DWORD {
        auto* a = (uintptr_t*)p;
        Reader((int)a[0], (HANDLE)a[1], (USHORT)a[2], (USHORT)a[3]);
        delete[] a;
        return 0;
    }, new uintptr_t[4]{(uintptr_t)slot, (uintptr_t)h, inLen, outLen}, 0, nullptr);
    if (t) CloseHandle(t);
}

static void Scan() {
    GUID hid;
    HidD_GetHidGuid(&hid);
    HDEVINFO set = SetupDiGetClassDevsW(&hid, nullptr, nullptr, DIGCF_PRESENT | DIGCF_DEVICEINTERFACE);
    if (set == INVALID_HANDLE_VALUE) return;
    SP_DEVICE_INTERFACE_DATA d = {};
    d.cbSize = sizeof d;
    for (DWORD i = 0; SetupDiEnumDeviceInterfaces(set, nullptr, &hid, i, &d); i++) {
        DWORD need = 0;
        SetupDiGetDeviceInterfaceDetailW(set, &d, nullptr, 0, &need, nullptr);
        if (!need) continue;
        std::string buf(need, '\0');
        auto* det = (SP_DEVICE_INTERFACE_DETAIL_DATA_W*)&buf[0];
        det->cbSize = sizeof(SP_DEVICE_INTERFACE_DETAIL_DATA_W);
        if (!SetupDiGetDeviceInterfaceDetailW(set, &d, det, need, nullptr, nullptr)) continue;
        std::wstring path = det->DevicePath;
        // only Sony's vendor id: opening every HID device is slow
        std::wstring low = path;
        for (auto& c : low) c = (wchar_t)towlower(c);
        if (low.find(L"vid_054c") == std::wstring::npos && low.find(L"0000054c") == std::wstring::npos) continue;
        TryOpen(path);
    }
    SetupDiDestroyDeviceInfoList(set);
}

static BOOL CALLBACK StartOnce(PINIT_ONCE, PVOID, PVOID*) {
    char v[8];
    if (GetEnvironmentVariableA("REPAIN_NO_PSPAD", v, sizeof v) && v[0] && v[0] != '0') return TRUE;
    for (auto& pl : gPlace) {
        InitializeSRWLock(&pl.lock);
        pl.rumbleEvent = CreateEventW(nullptr, FALSE, FALSE, nullptr);
    }
    gOn = true;
    HANDLE t = CreateThread(nullptr, 0, [](LPVOID) -> DWORD {
        for (;;) {
            Scan();
            Sleep(2000);
        }
    }, nullptr, 0, nullptr);
    if (t) CloseHandle(t);
    return TRUE;
}

bool Start() {
    InitOnceExecuteOnce(&gOnce, StartOnce, nullptr, nullptr);
    return gOn;
}

bool Get(int place, XINPUT_GAMEPAD* g) {
    if (!gOn || place < 0 || place >= kPlaces || !g) return false;
    Place& pl = gPlace[place];
    AcquireSRWLockShared(&pl.lock);
    bool ok = pl.used && pl.valid;
    if (ok) *g = pl.pad;
    ReleaseSRWLockShared(&pl.lock);
    return ok;
}

Kind PlaceKind(int place, bool* bluetooth) {
    if (!gOn || place < 0 || place >= kPlaces) return KIND_NONE;
    Place& pl = gPlace[place];
    AcquireSRWLockShared(&pl.lock);
    Kind k = pl.used && pl.valid ? pl.kind : KIND_NONE;
    if (bluetooth) *bluetooth = pl.bt;
    ReleaseSRWLockShared(&pl.lock);
    return k;
}

void SetRumble(int place, WORD left, WORD right) {
    if (!gOn || place < 0 || place >= kPlaces) return;
    Place& pl = gPlace[place];
    AcquireSRWLockExclusive(&pl.lock);
    bool change = pl.wantL != left || pl.wantR != right;
    pl.wantL = left;
    pl.wantR = right;
    ReleaseSRWLockExclusive(&pl.lock);
    if (change) SetEvent(pl.rumbleEvent);
}

}  // namespace pspad
