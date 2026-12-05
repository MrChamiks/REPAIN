// xinput_proxy.cpp -- xinput1_4.dll for port\build760, next to PainRecomp.exe: the remote players of a REPAIN
// netplay session show up in the game as extra controllers.
//
// PainRecomp.exe imports XInputGetState / XInputSetState from XINPUT1_4.dll, and Windows looks in the exe's
// folder first. This DLL forwards every call to the real System32\xinput1_4.dll. Only when the launcher hosts a
// netplay session (the shared block of src/netshared.h exists and its heartbeat is fresh) does it answer for
// indexes the real XInput reports as empty:
//   - index 0 is never taken: with no pad there, the game's keyboard fallback drives player 1 (the host);
//   - each active remote slot takes the lowest free index from 1 to 3 and keeps it while it stays (a player leaving
//     does not renumber the others); the proxy writes the index back so the launcher can tell each player which
//     controller they are;
//   - with "hide the host's pads" (several players on one PC) the real controllers 1..3 are not shown to the game;
//   - XInputSetState on such an index stores the rumble for the launcher to send to that player.
// So nothing changes for a single player, and the game itself needs no change.
//
// PlayStation controllers (DualSense, DualShock 4; src/pspad.h) are read over HID and shown as XInput controllers
// too, in single player as well: each takes the lowest index no real XInput controller uses (only index 0 while
// "hide the host's pads" is on) and keeps it while it stays connected. Rumble reaches them.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <xinput.h>

#include "../src/netshared.h"
#include "../src/pspad.h"

typedef DWORD(WINAPI* GetStateFn)(DWORD, XINPUT_STATE*);
typedef DWORD(WINAPI* SetStateFn)(DWORD, XINPUT_VIBRATION*);
typedef DWORD(WINAPI* GetCapsFn)(DWORD, DWORD, XINPUT_CAPABILITIES*);
typedef void(WINAPI* EnableFn)(BOOL);
typedef DWORD(WINAPI* GetBatteryFn)(DWORD, BYTE, XINPUT_BATTERY_INFORMATION*);
typedef DWORD(WINAPI* GetKeystrokeFn)(DWORD, DWORD, PXINPUT_KEYSTROKE);
typedef DWORD(WINAPI* GetAudioIdsFn)(DWORD, LPWSTR, UINT*, LPWSTR, UINT*);
typedef DWORD(WINAPI* GenericIdxFn)(DWORD);
typedef DWORD(WINAPI* WaitGuideFn)(DWORD, DWORD, void*);

static struct Real {
    HMODULE dll;
    GetStateFn getState, getStateEx;
    SetStateFn setState;
    GetCapsFn getCaps;
    EnableFn enable;
    GetBatteryFn getBattery;
    GetKeystrokeFn getKeystroke;
    GetAudioIdsFn getAudioIds;
    WaitGuideFn waitGuide;
    GenericIdxFn cancelGuide, powerOff;
} R;
static INIT_ONCE gOnce = INIT_ONCE_STATIC_INIT;

static BOOL CALLBACK LoadReal(PINIT_ONCE, PVOID, PVOID*) {
    wchar_t path[MAX_PATH];
    UINT n = GetSystemDirectoryW(path, MAX_PATH - 20);
    if (n == 0 || n >= MAX_PATH - 20) return TRUE;
    lstrcatW(path, L"\\xinput1_4.dll");
    R.dll = LoadLibraryW(path);  // a full path: Windows loads the System32 one, not this DLL again
    if (!R.dll) return TRUE;
    R.getState = (GetStateFn)GetProcAddress(R.dll, "XInputGetState");
    R.getStateEx = (GetStateFn)GetProcAddress(R.dll, MAKEINTRESOURCEA(100));
    R.setState = (SetStateFn)GetProcAddress(R.dll, "XInputSetState");
    R.getCaps = (GetCapsFn)GetProcAddress(R.dll, "XInputGetCapabilities");
    R.enable = (EnableFn)GetProcAddress(R.dll, "XInputEnable");
    R.getBattery = (GetBatteryFn)GetProcAddress(R.dll, "XInputGetBatteryInformation");
    R.getKeystroke = (GetKeystrokeFn)GetProcAddress(R.dll, "XInputGetKeystroke");
    R.getAudioIds = (GetAudioIdsFn)GetProcAddress(R.dll, "XInputGetAudioDeviceIds");
    R.waitGuide = (WaitGuideFn)GetProcAddress(R.dll, MAKEINTRESOURCEA(101));
    R.cancelGuide = (GenericIdxFn)GetProcAddress(R.dll, MAKEINTRESOURCEA(102));
    R.powerOff = (GenericIdxFn)GetProcAddress(R.dll, MAKEINTRESOURCEA(103));
    return TRUE;
}
static void Init() {
    InitOnceExecuteOnce(&gOnce, LoadReal, nullptr, nullptr);
    pspad::Start();
}

// ---- the shared block ----------------------------------------------------------------------------------------
static RepainNetShared* gShared = nullptr;
static volatile LONG gLastOpenTry = 0;
static volatile LONG gRealConnected[XUSER_MAX_COUNT];  // the real XInput's answer for each index, last call

static RepainNetShared* Shared() {
    if (!gShared) {
        // try to open it at most every 500 ms: the game polls the pads very often
        LONG now = (LONG)GetTickCount();
        if (gLastOpenTry && (LONG)(now - gLastOpenTry) < 500) return nullptr;
        gLastOpenTry = now ? now : 1;
        HANDLE m = OpenFileMappingW(FILE_MAP_READ | FILE_MAP_WRITE, FALSE, REPAIN_NET_SHARED_NAME);
        if (!m) return nullptr;
        void* v = MapViewOfFile(m, FILE_MAP_READ | FILE_MAP_WRITE, 0, 0, sizeof(RepainNetShared));
        CloseHandle(m);  // the view keeps the mapping alive
        if (!v) return nullptr;
        RepainNetShared* s = (RepainNetShared*)v;
        if (s->magic != REPAIN_NET_SHARED_MAGIC || s->version != REPAIN_NET_SHARED_VERSION) {
            UnmapViewOfFile(v);
            return nullptr;
        }
        if (InterlockedCompareExchangePointer((PVOID*)&gShared, s, nullptr) != nullptr) UnmapViewOfFile(v);
    }
    RepainNetShared* s = gShared;
    // a launcher that stopped hosting (or crashed) leaves the block behind: no remote pads then
    if ((DWORD)(GetTickCount() - (DWORD)s->heartbeat) > REPAIN_NET_HEARTBEAT_MS) return nullptr;
    return s;
}

// The slot shown at XInput index `idx`, or -1. Each active slot keeps the index it was given while it stays active
// (a player leaving must not renumber the others in the middle of a game); a new slot takes the lowest free index
// from 1 to 3 that no real controller uses. Writes every slot's index back to the block for the launcher.
static int PsPlaceAt(DWORD idx);
static int SlotForIndex(RepainNetShared* s, DWORD idx) {
    LONG given[REPAIN_NET_SLOTS];
    bool taken[XUSER_MAX_COUNT] = {true, false, false, false};  // index 0 is the host's
    for (DWORD i = 1; i < XUSER_MAX_COUNT; ++i) taken[i] = gRealConnected[i] != 0 || PsPlaceAt(i) >= 0;
    for (int k = 0; k < REPAIN_NET_SLOTS; ++k) {  // keep what each player already has
        LONG cur = s->slot[k].xinputIndex;
        given[k] = -1;
        if (s->slot[k].active && cur >= 1 && cur < XUSER_MAX_COUNT && !taken[cur]) {
            given[k] = cur;
            taken[cur] = true;
        }
    }
    for (int k = 0; k < REPAIN_NET_SLOTS; ++k) {  // newcomers: the lowest free index
        if (!s->slot[k].active || given[k] >= 0) continue;
        for (DWORD i = 1; i < XUSER_MAX_COUNT; ++i)
            if (!taken[i]) { given[k] = (LONG)i; taken[i] = true; break; }
    }
    int result = -1;
    for (int k = 0; k < REPAIN_NET_SLOTS; ++k) {
        if (s->slot[k].xinputIndex != given[k]) InterlockedExchange(&s->slot[k].xinputIndex, given[k]);
        if (given[k] == (LONG)idx) result = k;
    }
    return result;
}

static bool ReadSlot(RepainNetSlot& sl, XINPUT_STATE* st) {
    for (int tries = 0; tries < 64; ++tries) {
        LONG a = sl.seq;
        if (a & 1) { YieldProcessor(); continue; }
        MemoryBarrier();
        RepainNetPad p = sl.pad;
        MemoryBarrier();
        if (sl.seq != a) continue;
        st->dwPacketNumber = (DWORD)a;
        st->Gamepad.wButtons = p.buttons;
        st->Gamepad.bLeftTrigger = p.lt;
        st->Gamepad.bRightTrigger = p.rt;
        st->Gamepad.sThumbLX = p.lx;
        st->Gamepad.sThumbLY = p.ly;
        st->Gamepad.sThumbRX = p.rx;
        st->Gamepad.sThumbRY = p.ry;
        return true;
    }
    return false;
}

// The remote slot for an index the real XInput reported empty, or -1.
static int RemoteSlot(DWORD idx, RepainNetShared** out) {
    if (idx == 0 || idx >= XUSER_MAX_COUNT) return -1;
    RepainNetShared* s = Shared();
    if (!s) return -1;
    *out = s;
    return SlotForIndex(s, idx);
}

// While the launcher hosts with "hide the host's other controllers" (several players on one PC), the real
// controllers at indexes 1..3 are not shown to the game: those indexes are for the joined players only.
static bool RealHidden(DWORD idx) {
    if (idx == 0 || idx >= XUSER_MAX_COUNT) return false;
    RepainNetShared* s = Shared();
    return s && s->hideRealPads;
}

// ---- PlayStation controllers --------------------------------------------------------------------------------
static LONG gPsIndex[pspad::kPlaces] = {-1, -1, -1, -1};  // the XInput index of each pspad place, -1 = none
static DWORD gPsPacket = 0;

// Gives each connected PlayStation controller an XInput index: it keeps the one it has while no real controller
// takes it; a newcomer takes the lowest index that is free.
static void AssignPs() {
    bool hidden = RealHidden(1);
    bool used[XUSER_MAX_COUNT];
    for (int i = 0; i < XUSER_MAX_COUNT; i++) used[i] = gRealConnected[i] != 0;
    bool present[pspad::kPlaces];
    for (int p = 0; p < pspad::kPlaces; p++) {
        present[p] = pspad::PlaceKind(p) != pspad::KIND_NONE;
        LONG cur = gPsIndex[p];
        if (present[p] && cur >= 0 && cur < XUSER_MAX_COUNT && !used[cur] && (!hidden || cur == 0)) used[cur] = true;
        else gPsIndex[p] = -1;
    }
    for (int p = 0; p < pspad::kPlaces; p++) {
        if (!present[p] || gPsIndex[p] >= 0) continue;
        for (int i = 0; i < (hidden ? 1 : XUSER_MAX_COUNT); i++)
            if (!used[i]) { gPsIndex[p] = i; used[i] = true; break; }
    }
}
static int PsPlaceAt(DWORD idx) {
    for (int p = 0; p < pspad::kPlaces; p++)
        if (gPsIndex[p] == (LONG)idx) return p;
    return -1;
}

static DWORD GetStateCommon(GetStateFn real, DWORD idx, XINPUT_STATE* st) {
    Init();
    if (!st) return ERROR_BAD_ARGUMENTS;
    DWORD r = RealHidden(idx) ? ERROR_DEVICE_NOT_CONNECTED : real ? real(idx, st) : ERROR_DEVICE_NOT_CONNECTED;
    if (idx < XUSER_MAX_COUNT) gRealConnected[idx] = (r == ERROR_SUCCESS);
    if (r == ERROR_SUCCESS || idx >= XUSER_MAX_COUNT) return r;
    AssignPs();
    int pp = PsPlaceAt(idx);
    if (pp >= 0) {
        XINPUT_GAMEPAD g;
        if (pspad::Get(pp, &g)) {
            ZeroMemory(st, sizeof(*st));
            st->dwPacketNumber = ++gPsPacket;
            st->Gamepad = g;
            return ERROR_SUCCESS;
        }
    }
    if (gShared) gShared->proxySeen = (LONG)GetTickCount();
    RepainNetShared* s = nullptr;
    int k = RemoteSlot(idx, &s);
    if (k < 0) return r;
    ZeroMemory(st, sizeof(*st));
    return ReadSlot(s->slot[k], st) ? ERROR_SUCCESS : r;
}

extern "C" {

DWORD WINAPI XInputGetState(DWORD idx, XINPUT_STATE* st) { Init(); return GetStateCommon(R.getState, idx, st); }
DWORD WINAPI XInputGetStateEx(DWORD idx, XINPUT_STATE* st) {
    Init();
    return GetStateCommon(R.getStateEx ? R.getStateEx : R.getState, idx, st);
}

DWORD WINAPI XInputSetState(DWORD idx, XINPUT_VIBRATION* v) {
    Init();
    if (idx < XUSER_MAX_COUNT && !gRealConnected[idx] && v) {
        int pp = PsPlaceAt(idx);
        if (pp >= 0) {
            pspad::SetRumble(pp, v->wLeftMotorSpeed, v->wRightMotorSpeed);
            return ERROR_SUCCESS;
        }
        RepainNetShared* s = nullptr;
        int k = RemoteSlot(idx, &s);
        if (k >= 0) {
            InterlockedExchange(&s->slot[k].rumble, ((LONG)v->wLeftMotorSpeed << 16) | v->wRightMotorSpeed);
            InterlockedIncrement(&s->slot[k].rumbleSeq);
            return ERROR_SUCCESS;
        }
    }
    if (RealHidden(idx)) return ERROR_DEVICE_NOT_CONNECTED;
    return R.setState ? R.setState(idx, v) : ERROR_DEVICE_NOT_CONNECTED;
}

DWORD WINAPI XInputGetCapabilities(DWORD idx, DWORD flags, XINPUT_CAPABILITIES* c) {
    Init();
    DWORD r = RealHidden(idx) ? ERROR_DEVICE_NOT_CONNECTED : R.getCaps ? R.getCaps(idx, flags, c) : ERROR_DEVICE_NOT_CONNECTED;
    if (r == ERROR_SUCCESS || !c || idx >= XUSER_MAX_COUNT || gRealConnected[idx]) return r;
    RepainNetShared* s = nullptr;
    if (PsPlaceAt(idx) < 0 && RemoteSlot(idx, &s) < 0) return r;
    ZeroMemory(c, sizeof(*c));
    c->Type = XINPUT_DEVTYPE_GAMEPAD;
    c->SubType = XINPUT_DEVSUBTYPE_GAMEPAD;
    c->Gamepad.wButtons = 0xF3FF;
    c->Gamepad.bLeftTrigger = c->Gamepad.bRightTrigger = 255;
    c->Gamepad.sThumbLX = c->Gamepad.sThumbLY = c->Gamepad.sThumbRX = c->Gamepad.sThumbRY = (SHORT)0xFFC0;
    c->Vibration.wLeftMotorSpeed = c->Vibration.wRightMotorSpeed = 0xFFFF;
    return ERROR_SUCCESS;
}

void WINAPI XInputEnable(BOOL on) { Init(); if (R.enable) R.enable(on); }

DWORD WINAPI XInputGetBatteryInformation(DWORD idx, BYTE dev, XINPUT_BATTERY_INFORMATION* b) {
    Init();
    DWORD r = RealHidden(idx) ? ERROR_DEVICE_NOT_CONNECTED : R.getBattery ? R.getBattery(idx, dev, b) : ERROR_DEVICE_NOT_CONNECTED;
    if (r == ERROR_SUCCESS || !b || idx >= XUSER_MAX_COUNT || gRealConnected[idx]) return r;
    RepainNetShared* s = nullptr;
    if (PsPlaceAt(idx) < 0 && RemoteSlot(idx, &s) < 0) return r;
    b->BatteryType = BATTERY_TYPE_WIRED;
    b->BatteryLevel = BATTERY_LEVEL_FULL;
    return ERROR_SUCCESS;
}

DWORD WINAPI XInputGetKeystroke(DWORD idx, DWORD res, PXINPUT_KEYSTROKE k) {
    Init();
    return R.getKeystroke ? R.getKeystroke(idx, res, k) : ERROR_EMPTY;
}

DWORD WINAPI XInputGetAudioDeviceIds(DWORD idx, LPWSTR a, UINT* an, LPWSTR b, UINT* bn) {
    Init();
    return R.getAudioIds ? R.getAudioIds(idx, a, an, b, bn) : ERROR_DEVICE_NOT_CONNECTED;
}

DWORD WINAPI XInputWaitForGuideButton(DWORD idx, DWORD flags, void* p) {
    Init();
    return R.waitGuide ? R.waitGuide(idx, flags, p) : ERROR_DEVICE_NOT_CONNECTED;
}
DWORD WINAPI XInputCancelGuideButtonWait(DWORD idx) {
    Init();
    return R.cancelGuide ? R.cancelGuide(idx) : ERROR_DEVICE_NOT_CONNECTED;
}
DWORD WINAPI XInputPowerOffController(DWORD idx) {
    Init();
    return R.powerOff ? R.powerOff(idx) : ERROR_DEVICE_NOT_CONNECTED;
}

// Not an XInput function: tells the launcher's test harness that this is the REPAIN proxy, and which shared-memory
// version it speaks.
DWORD WINAPI RepainProxyInfo() { return REPAIN_NET_SHARED_VERSION; }

}  // extern "C"

BOOL WINAPI DllMain(HINSTANCE inst, DWORD reason, LPVOID) {
    if (reason == DLL_PROCESS_ATTACH) DisableThreadLibraryCalls(inst);
    return TRUE;
}
