// fake_xinput.cpp -- TEST ONLY: a stand-in for System32\xinput1_4.dll with scripted controllers, for running
// `repain_nettest pads` where no real controller exists (CI, Wine). Never ship it.
//
// With REPAIN_FAKE_PADS=N in the environment, controllers 0..N-1 are connected: LX = (index + 1) x 1000,
// LY = a counter (10 per second), RX = GetTickCount() & 0x7FFF, RY = 0x6B6B. Without it, no controller.
// The rumble set on each controller is kept in the shared block "Local\REPAIN_FAKE_XINPUT" (see FakeShared), so the
// test can check that the game's rumble reached the right physical controller.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <xinput.h>
#include <stdlib.h>   // atoi (MSVC headers do not bring it in through windows.h)

struct FakeShared {
    volatile long rumbleL[4], rumbleR[4], count[4];
};
static FakeShared* gShared = nullptr;
static int gPads = -1;

static void Init() {
    if (gPads >= 0) return;
    char v[16] = {0};
    gPads = GetEnvironmentVariableA("REPAIN_FAKE_PADS", v, sizeof v) ? atoi(v) : 0;
    if (gPads < 0 || gPads > 4) gPads = 0;
    HANDLE m = CreateFileMappingW(INVALID_HANDLE_VALUE, nullptr, PAGE_READWRITE, 0, sizeof(FakeShared), L"Local\\REPAIN_FAKE_XINPUT");
    if (m) gShared = (FakeShared*)MapViewOfFile(m, FILE_MAP_ALL_ACCESS, 0, 0, sizeof(FakeShared));
}

extern "C" {
DWORD WINAPI XInputGetState(DWORD i, XINPUT_STATE* st) {
    Init();
    if (!st) return ERROR_BAD_ARGUMENTS;
    if ((int)i >= gPads) return ERROR_DEVICE_NOT_CONNECTED;
    ZeroMemory(st, sizeof *st);
    DWORD t = GetTickCount();
    st->dwPacketNumber = t;
    st->Gamepad.sThumbLX = (SHORT)((i + 1) * 1000);
    st->Gamepad.sThumbLY = (SHORT)((t / 100) & 0x7FFF);
    st->Gamepad.sThumbRX = (SHORT)(t & 0x7FFF);
    st->Gamepad.sThumbRY = 0x6B6B;
    st->Gamepad.wButtons = ((t / 500) & 1) ? XINPUT_GAMEPAD_A : 0;
    return ERROR_SUCCESS;
}
DWORD WINAPI XInputGetStateEx(DWORD i, XINPUT_STATE* st) { return XInputGetState(i, st); }
DWORD WINAPI XInputSetState(DWORD i, XINPUT_VIBRATION* v) {
    Init();
    if ((int)i >= gPads || !v) return ERROR_DEVICE_NOT_CONNECTED;
    if (gShared) {
        gShared->rumbleL[i] = v->wLeftMotorSpeed;
        gShared->rumbleR[i] = v->wRightMotorSpeed;
        InterlockedIncrement(&gShared->count[i]);
    }
    return ERROR_SUCCESS;
}
DWORD WINAPI XInputGetCapabilities(DWORD i, DWORD, XINPUT_CAPABILITIES* c) {
    Init();
    if ((int)i >= gPads || !c) return ERROR_DEVICE_NOT_CONNECTED;
    ZeroMemory(c, sizeof *c);
    c->Type = XINPUT_DEVTYPE_GAMEPAD;
    c->SubType = XINPUT_DEVSUBTYPE_GAMEPAD;
    return ERROR_SUCCESS;
}
void WINAPI XInputEnable(BOOL) {}
DWORD WINAPI XInputGetBatteryInformation(DWORD i, BYTE, XINPUT_BATTERY_INFORMATION* b) {
    Init();
    if ((int)i >= gPads || !b) return ERROR_DEVICE_NOT_CONNECTED;
    b->BatteryType = BATTERY_TYPE_WIRED;
    b->BatteryLevel = BATTERY_LEVEL_FULL;
    return ERROR_SUCCESS;
}
DWORD WINAPI XInputGetKeystroke(DWORD, DWORD, PXINPUT_KEYSTROKE) { return ERROR_EMPTY; }
DWORD WINAPI XInputGetAudioDeviceIds(DWORD, LPWSTR, UINT*, LPWSTR, UINT*) { return ERROR_DEVICE_NOT_CONNECTED; }
}
