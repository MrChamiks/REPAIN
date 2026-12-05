// pspad_test.cpp -- tests for src/pspad.cpp (PlayStation controllers over HID). Not shipped.
//   pspad_test          the report parser and the rumble reports, with no controller (CI, Wine)
//   pspad_test --live   shows each connected PS5 / PS4 controller for 30 s, as the game will see it; holding
//                       L2 / R2 rumbles the left / right motor (on a real PC with a controller)
#include "../src/pspad.h"

#include <cstdio>
#include <cstring>
#include <string>

static int gFail = 0;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); gFail++; } } while (0)

static void TestKinds() {
    CHECK(pspad::KindOf(0x054C, 0x0CE6) == pspad::KIND_DUALSENSE);
    CHECK(pspad::KindOf(0x054C, 0x0DF2) == pspad::KIND_DUALSENSE);
    CHECK(pspad::KindOf(0x054C, 0x05C4) == pspad::KIND_DUALSHOCK4);
    CHECK(pspad::KindOf(0x054C, 0x09CC) == pspad::KIND_DUALSHOCK4);
    CHECK(pspad::KindOf(0x054C, 0x0268) == pspad::KIND_NONE);  // DualShock 3: not supported
    CHECK(pspad::KindOf(0x045E, 0x0CE6) == pspad::KIND_NONE);
}

// A DualSense USB report: sticks lx ly rx ry, triggers, buttons.
static void DsUsb(uint8_t* r, uint8_t lx, uint8_t ly, uint8_t rx, uint8_t ry, uint8_t l2, uint8_t r2, uint8_t b0,
                  uint8_t b1, uint8_t b2) {
    memset(r, 0, 64);
    r[0] = 0x01; r[1] = lx; r[2] = ly; r[3] = rx; r[4] = ry; r[5] = l2; r[6] = r2; r[7] = 0x55;
    r[8] = b0; r[9] = b1; r[10] = b2;
}

static void TestDualSense() {
    uint8_t r[78];
    XINPUT_GAMEPAD g;
    // centred sticks, nothing pressed (d-pad 8 = none)
    DsUsb(r, 128, 128, 128, 128, 0, 0, 0x08, 0, 0);
    CHECK(pspad::ParseInput(pspad::KIND_DUALSENSE, false, r, 64, &g));
    CHECK(g.wButtons == 0);
    CHECK(g.sThumbLX >= -300 && g.sThumbLX <= 300 && g.sThumbLY >= -300 && g.sThumbLY <= 300);
    // full left / full up / full right / full down, triggers
    DsUsb(r, 0, 0, 255, 255, 255, 10, 0x08, 0, 0);
    CHECK(pspad::ParseInput(pspad::KIND_DUALSENSE, false, r, 64, &g));
    CHECK(g.sThumbLX == -32768 && g.sThumbLY == 32767);   // up is + in XInput
    CHECK(g.sThumbRX == 32767 && g.sThumbRY == -32768);
    CHECK(g.bLeftTrigger == 255 && g.bRightTrigger == 10);
    // face buttons: square 0x10 cross 0x20 circle 0x40 triangle 0x80 ; d-pad 2 = right
    DsUsb(r, 128, 128, 128, 128, 0, 0, 0x20 | 0x02, 0, 0);
    pspad::ParseInput(pspad::KIND_DUALSENSE, false, r, 64, &g);
    CHECK(g.wButtons == (XINPUT_GAMEPAD_A | XINPUT_GAMEPAD_DPAD_RIGHT));
    DsUsb(r, 128, 128, 128, 128, 0, 0, 0x10 | 0x40 | 0x80 | 0x07, 0, 0);   // 7 = up-left
    pspad::ParseInput(pspad::KIND_DUALSENSE, false, r, 64, &g);
    CHECK(g.wButtons == (XINPUT_GAMEPAD_X | XINPUT_GAMEPAD_B | XINPUT_GAMEPAD_Y | XINPUT_GAMEPAD_DPAD_UP |
                         XINPUT_GAMEPAD_DPAD_LEFT));
    // L1 R1 create options L3 R3, PS
    DsUsb(r, 128, 128, 128, 128, 0, 0, 0x08, 0x01 | 0x02 | 0x10 | 0x20 | 0x40 | 0x80, 0x01);
    pspad::ParseInput(pspad::KIND_DUALSENSE, false, r, 64, &g);
    CHECK(g.wButtons == (XINPUT_GAMEPAD_LEFT_SHOULDER | XINPUT_GAMEPAD_RIGHT_SHOULDER | XINPUT_GAMEPAD_BACK |
                         XINPUT_GAMEPAD_START | XINPUT_GAMEPAD_LEFT_THUMB | XINPUT_GAMEPAD_RIGHT_THUMB | 0x0400));
    // Bluetooth full report 0x31: the same data one byte later
    uint8_t u[64];
    DsUsb(u, 10, 20, 30, 40, 50, 60, 0x20 | 0x04, 0x20, 0);
    memset(r, 0, 78);
    r[0] = 0x31; r[1] = 0x10;
    memcpy(r + 2, u + 1, 63);
    XINPUT_GAMEPAD a, b;
    CHECK(pspad::ParseInput(pspad::KIND_DUALSENSE, false, u, 64, &a));
    CHECK(pspad::ParseInput(pspad::KIND_DUALSENSE, true, r, 78, &b));
    CHECK(memcmp(&a, &b, sizeof a) == 0);
    CHECK(b.wButtons == (XINPUT_GAMEPAD_A | XINPUT_GAMEPAD_DPAD_DOWN | XINPUT_GAMEPAD_START));
    // Bluetooth short report 0x01 (before the switch to full reports): DualShock 4 layout
    memset(r, 0, 78);
    r[0] = 0x01; r[1] = 0; r[2] = 255; r[3] = 128; r[4] = 128; r[5] = 0x80 | 0x08; r[6] = 0x01; r[7] = 0; r[8] = 77;
    r[9] = 88;
    CHECK(pspad::ParseInput(pspad::KIND_DUALSENSE, true, r, 78, &g));
    CHECK(g.sThumbLX == -32768 && g.sThumbLY == -32768);
    CHECK(g.wButtons == (XINPUT_GAMEPAD_Y | XINPUT_GAMEPAD_LEFT_SHOULDER));
    CHECK(g.bLeftTrigger == 77 && g.bRightTrigger == 88);
    // unknown report ids are refused
    r[0] = 0x05;
    CHECK(!pspad::ParseInput(pspad::KIND_DUALSENSE, false, r, 64, &g));
}

static void TestDualShock4() {
    uint8_t r[78];
    XINPUT_GAMEPAD g, h;
    memset(r, 0, sizeof r);
    r[0] = 0x01; r[1] = 255; r[2] = 128; r[3] = 0; r[4] = 128; r[5] = 0x40 | 0x00; r[6] = 0x02 | 0x10; r[7] = 0x02;
    r[8] = 200; r[9] = 0;
    CHECK(pspad::ParseInput(pspad::KIND_DUALSHOCK4, false, r, 64, &g));
    CHECK(g.sThumbLX == 32767 && g.sThumbRX == -32768);
    CHECK(g.wButtons == (XINPUT_GAMEPAD_B | XINPUT_GAMEPAD_DPAD_UP | XINPUT_GAMEPAD_RIGHT_SHOULDER |
                         XINPUT_GAMEPAD_BACK));
    CHECK(g.bLeftTrigger == 200);
    // Bluetooth 0x11: the same data two bytes later
    uint8_t b[78] = {0};
    b[0] = 0x11; b[1] = 0xC0; b[2] = 0x00;
    memcpy(b + 3, r + 1, 60);
    CHECK(pspad::ParseInput(pspad::KIND_DUALSHOCK4, true, b, 78, &h));
    CHECK(memcmp(&g, &h, sizeof g) == 0);
}

static void TestRumble() {
    uint8_t o[80];
    // CRC-32 as Linux hid-playstation computes it: crc32_le of the seed byte then the data (zlib CRC-32)
    const uint8_t abc[3] = {'a', 'b', 'c'};
    CHECK(pspad::Crc32('x', abc, 3) == 0x45aacfbfu);   // zlib.crc32(b"xabc")
    CHECK(pspad::BuildRumble(pspad::KIND_DUALSENSE, false, 0, 0xFF00, 0x8000, o, sizeof o) == 48);
    CHECK(o[0] == 0x02 && o[1] == 0x03 && o[3] == 0x80 && o[4] == 0xFF);
    CHECK(pspad::BuildRumble(pspad::KIND_DUALSENSE, true, 5, 0x1234, 0xABCD, o, sizeof o) == 78);
    CHECK(o[0] == 0x31 && o[1] == 0x50 && o[2] == 0x10 && o[3] == 0x03 && o[5] == 0xAB && o[6] == 0x12);
    uint32_t c = pspad::Crc32(0xA2, o, 74);
    CHECK(o[74] == (uint8_t)c && o[77] == (uint8_t)(c >> 24));
    CHECK(pspad::BuildRumble(pspad::KIND_DUALSHOCK4, false, 0, 0xFF00, 0x0100, o, sizeof o) == 32);
    CHECK(o[0] == 0x05 && o[4] == 0x01 && o[5] == 0xFF);
    CHECK(pspad::BuildRumble(pspad::KIND_DUALSHOCK4, true, 0, 0xFF00, 0x0100, o, sizeof o) == 78);
    CHECK(o[0] == 0x11 && o[1] == 0xC0 && o[6] == 0x01 && o[7] == 0xFF);
    CHECK(pspad::BuildRumble(pspad::KIND_DUALSENSE, true, 0, 0, 0, o, 40) == 0);   // too small a buffer
}

static int Live() {
    if (!pspad::Start()) { printf("turned off (REPAIN_NO_PSPAD)\n"); return 1; }
    printf("Looking for PS5 / PS4 controllers for 30 s. Hold L2 / R2 to test the rumble. Ctrl+C to stop.\n");
    std::string last;
    for (int t = 0; t < 300; t++) {
        std::string line;
        for (int p = 0; p < pspad::kPlaces; p++) {
            bool bt = false;
            pspad::Kind k = pspad::PlaceKind(p, &bt);
            XINPUT_GAMEPAD g;
            if (k == pspad::KIND_NONE || !pspad::Get(p, &g)) continue;
            char b[200];
            snprintf(b, sizeof b, "[%d %s %s btn %04X L %6d %6d R %6d %6d LT %3d RT %3d] ", p,
                     k == pspad::KIND_DUALSENSE ? "DualSense" : "DualShock4", bt ? "BT" : "USB", g.wButtons,
                     g.sThumbLX, g.sThumbLY, g.sThumbRX, g.sThumbRY, g.bLeftTrigger, g.bRightTrigger);
            line += b;
            pspad::SetRumble(p, (WORD)(g.bLeftTrigger * 257), (WORD)(g.bRightTrigger * 257));
        }
        if (line.empty()) line = "(no controller)";
        if (line != last) { printf("%s\n", line.c_str()); last = line; }
        Sleep(100);
    }
    for (int p = 0; p < pspad::kPlaces; p++) pspad::SetRumble(p, 0, 0);
    Sleep(200);
    return 0;
}

int main(int argc, char** argv) {
    if (argc > 1 && !strcmp(argv[1], "--live")) return Live();
    TestKinds();
    TestDualSense();
    TestDualShock4();
    TestRumble();
    if (gFail) { printf("%d CHECK(S) FAILED\n", gFail); return 1; }
    printf("pspad: ALL CHECKS PASS\n");
    return 0;
}
