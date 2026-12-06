// netplay.h -- MULTIPLAYER in the launcher: play PAIN's local multiplayer over the network.
//
// HOST  The game runs on the host PC only. The launcher listens on a TCP port and gives a join code (p2p.h: no
//       port forwarding: friends type the code), sends each joined player the game
//       window's picture (JPEG) and the game's sound (PCM), and puts their controllers into the game through the
//       xinput1_4.dll proxy next to PainRecomp.exe (see netshared.h): player 1 is the host, the friends are
//       controllers 2 to 4.
// JOIN  A window that shows the host's picture, plays the sound and sends this PC's controller (or keyboard).
//       It needs no game files.
#pragma once
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>

#include <cstdint>
#include <string>

namespace netplay {

enum : UINT {
    WM_NET_CHANGED = WM_APP + 40,      // a player joined or left, or the host status changed: repaint
    WM_NET_JOIN_CLOSED = WM_APP + 41,  // the join window closed
};

enum Quality { QUALITY_LOW = 0, QUALITY_NORMAL = 1, QUALITY_HIGH = 2 };

struct Settings {
    uint16_t port = 47400;
    int quality = QUALITY_NORMAL;
    bool sound = true;
    std::wstring joinAddress;  // the last host joined
    uint16_t joinPort = 47400;
    bool shaders = true;       // join window: improve the picture with the shader chain (present.h)
    bool online = true;        // host: also give a join code (p2p.h: no port forwarding needed)
    std::wstring joinCode;     // the last code joined
};

void LoadSettings(const std::wstring& stateFile, Settings& s);
void SaveSettings(const std::wstring& stateFile, const Settings& s);

// The MULTIPLAYER dialog. Returns 1 = host, 2 = join by address, 3 = join with a code (s.joinCode), 0 = cancelled;
// `s` holds what the player entered.
// `hostBlocked`: why hosting is not possible here (empty = possible), shown in the dialog.
int ShowDialog(HWND owner, Settings& s, const std::wstring& hostBlocked);

// Options for tests and for several players on one PC (launcher\test\nettest.cpp uses them).
struct HostOptions {
    bool testSource = false;   // no game: send a numbered test picture and a 440 Hz tone
    bool hideHostPads = false; // the game sees only the host's controller 1; 2 to 4 are for joined players, so
                               // join windows on the same PC (--pad) can use the other controllers
    std::wstring statusFile;   // write the host state as JSON every 500 ms
};
struct JoinOptions {
    int bot = 0;               // 1..9: send a scripted pad (id, counter, time) instead of a controller
    int pad = -1;              // use only this XInput controller (0..3); -1 = the first one found
    bool sound = true;         // play the host's sound
    std::wstring reportFile;   // write what this player received as JSON every 500 ms and at the end
    double exitAfter = 0;      // close the window after this many seconds (0 = never)
    int slowMs = 0;            // tests: wait this long after each picture (a slow PC or link)
    bool shaders = true;       // the shader chain (F2 switches it in the window); false = GDI drawing as before
    std::wstring shaderDir;    // chain.txt and .hlsl files (present.h); empty = the built-in default chain
    RECT place = {0, 0, 0, 0}; // window position and size (all 0 = default)
    std::wstring code;         // join with this code (p2p.h) instead of the address
};

// Host. `proxyDll`: port\build760\xinput1_4.dll -- without it the friends' controllers do not reach the game.
// With Settings::online (join code) only players with the code can join (UDP, sealed); no TCP port is opened.
// Without it, a TCP port: anyone who can reach it can join (LAN, VPN, port forward).
bool StartHost(HWND notify, const Settings& s, const std::wstring& proxyDll, const HostOptions& o, std::wstring& err);
// Starts closing the session on its own thread and returns at once (the joins, the goodbyes and the router's
// answer can take seconds). Hosting() is false from now on; StartHost waits for the old session if needed.
void StopHost();
// Waits until the last session has closed (the UPnP mapping removed); false after `ms`. For the launcher's exit
// and Windows' log-off / shut down.
bool WaitHostStopped(int ms);
bool Hosting();
std::wstring HostStatus();  // one line for the launcher's status
std::wstring HostCode();    // the join code while hosting online, else empty

// Join. Opens the join window on its own thread; WM_NET_JOIN_CLOSED when it closes.
bool StartJoin(HWND notify, const std::wstring& address, uint16_t port, const JoinOptions& o, std::wstring& err);
bool Joined();
void CloseJoin();

using LogFn = void (*)(const wchar_t* line);
void SetLog(LogFn fn);

}  // namespace netplay
