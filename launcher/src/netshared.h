// netshared.h -- the shared-memory block between the launcher's netplay host and the xinput1_4.dll proxy that
// sits next to PainRecomp.exe (launcher/xinput_proxy). The launcher writes the remote players' pads; the proxy,
// loaded by the game, shows each active slot as one more XInput controller and writes back the XInput index it
// gave the slot and the rumble the game asked for.
//
// Without the block (no netplay session) the proxy only forwards to the real XInput.
#pragma once
#include <stdint.h>

#define REPAIN_NET_SHARED_NAME L"Local\\REPAIN_NETPLAY_PADS_v2"
#define REPAIN_NET_SHARED_MAGIC 0x534E5052u  // "RPNS"
#define REPAIN_NET_SHARED_VERSION 2u
#define REPAIN_NET_SLOTS 3                    // remote players: XInput indexes 1..3 (index 0 stays the host's)
#define REPAIN_NET_HEARTBEAT_MS 3000u          // the proxy ignores the block when the launcher stops writing

#pragma pack(push, 4)
struct RepainNetPad {          // the XINPUT_GAMEPAD layout
    uint16_t buttons;
    uint8_t lt, rt;
    int16_t lx, ly, rx, ry;
};

struct RepainNetSlot {
    volatile long active;        // launcher: 1 while a remote player holds this slot
    volatile long seq;           // launcher: odd while it writes `pad` (seqlock), +2 per update
    RepainNetPad pad;            // launcher
    volatile long xinputIndex;   // proxy: the XInput index this slot shows as, -1 = none yet
    volatile long rumble;        // proxy: (left motor << 16) | right motor, from XInputSetState
    volatile long rumbleSeq;     // proxy: +1 per XInputSetState
};

struct RepainNetShared {
    uint32_t magic, version;
    volatile long heartbeat;     // launcher: GetTickCount() at least once a second
    volatile long proxySeen;     // proxy: GetTickCount() of the game's last XInputGetState (the launcher shows it)
    volatile long hideRealPads;  // launcher: 1 = the game sees only the real controller at index 0; indexes 1..3
                                 // are for joined players (several players on one PC, for tests)
    RepainNetSlot slot[REPAIN_NET_SLOTS];
};
#pragma pack(pop)
