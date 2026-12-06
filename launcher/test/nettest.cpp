// nettest.cpp -- repain_nettest.exe: MULTIPLAYER on one PC, for development and tests.
//
//   repain_nettest auto  [--players 3] [--port 47511] [--launcher REPAIN.exe] [--proxy xinput1_4.dll] [--keep]
//       Automated test, no game needed. Starts a test host (REPAIN.exe --host --test-source) and bot players
//       (REPAIN.exe --join --bot), each in its own process, and plays the game's part itself: it loads the
//       controller proxy (xinput1_4.dll) and polls it as PainRecomp.exe does. Then it checks the connection, the
//       controller numbers, the bots' pads as the "game" sees them, the input delay, the picture (numbered test
//       frames, checked after JPEG), the sound, the rumble, a full game, a player who drops out and comes back,
//       and the end of the session. Prints PASS/FAIL per check; exit code 0 = all passed.
//
//   repain_nettest pads [--players 3] [--port 47541] [...]
//       Automated, with controllers: the host hides its controllers 2-4 from the game (--hide-host-pads) and one
//       join window per controller (--pad 2..4) sends it back through the network path. Checks that the game sees
//       controller 1 directly, the other controllers only through the join windows, the rumble on the right
//       physical controller, and the controllers back as normal after the session. Needs controllers 1..N+1; where
//       there are none (CI, Wine), install test\fake_xinput.cpp as the system xinput1_4.dll: this mode sets
//       REPAIN_FAKE_PADS=4 for it.
//
//   repain_nettest local [--players 1..3] [--port 47400] [--launcher REPAIN.exe] [--test-source]
//       Several players on one PC with real controllers: starts the host with the real game, controller 1 only
//       (REPAIN.exe --host --hide-host-pads), then one join window per extra controller (--pad 2, 3, 4), side by
//       side. Controllers 2 to 4 reach the game through the network path, as a friend's would.
//       --test-source: the test picture instead of the game (no game files needed).
//
//   repain_nettest online [--players 2] [--port 47561]
//       Automated, the join code (no port forwarding, src/p2p.h): a test host gives a code through the public
//       meeting points (or REPAIN_RENDEZVOUS / REPAIN_STUN, e.g. test/local_rendezvous.py), bot players join with
//       it. Checks the code, the meeting points, the players' pictures and sound over the UDP path, a wrong code,
//       and the end of the session. Needs the internet (not the game). The bots are on this PC, so the path is the
//       LAN one: across routers, use p2p_test --host / --join on two PCs.
//
// Defaults: REPAIN.exe and xinput1_4.dll next to this exe, else ..\REPAIN.exe and ..\port\build760\xinput1_4.dll.
#ifndef NOMINMAX
#define NOMINMAX
#endif
#define WIN32_LEAN_AND_MEAN
#include <winsock2.h>
#include <ws2tcpip.h>
#include <windows.h>
#include <xinput.h>

#include <algorithm>
#include <atomic>
#include <cstdio>
#include <map>
#include <string>
#include <thread>
#include <vector>

// ---------------------------------------------------------------------------------------------------------------
static std::wstring ExeDir() {
    wchar_t p[MAX_PATH];
    GetModuleFileNameW(nullptr, p, MAX_PATH);
    std::wstring s = p;
    return s.substr(0, s.find_last_of(L"\\/"));
}
static bool Exists(const std::wstring& p) { return GetFileAttributesW(p.c_str()) != INVALID_FILE_ATTRIBUTES; }
static std::wstring Full(const std::wstring& p) {
    wchar_t b[MAX_PATH * 2];
    DWORD n = GetFullPathNameW(p.c_str(), MAX_PATH * 2, b, nullptr);
    return n ? std::wstring(b) : p;
}
static std::string ReadText(const std::wstring& p) {
    HANDLE f = CreateFileW(p.c_str(), GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, nullptr,
                           OPEN_EXISTING, 0, nullptr);
    if (f == INVALID_HANDLE_VALUE) return std::string();
    std::string s;
    char buf[8192];
    DWORD n = 0;
    while (ReadFile(f, buf, sizeof buf, &n, nullptr) && n) s.append(buf, n);
    CloseHandle(f);
    return s;
}
// The value of "key" in a flat JSON object (first match): a number, true/false, or a string.
static std::string JVal(const std::string& j, const char* key) {
    std::string k = std::string("\"") + key + "\":";
    size_t p = j.find(k);
    if (p == std::string::npos) return std::string();
    p += k.size();
    if (p < j.size() && j[p] == '"') {
        size_t e = j.find('"', p + 1);
        return e == std::string::npos ? std::string() : j.substr(p + 1, e - p - 1);
    }
    size_t e = j.find_first_of(",}]", p);
    return j.substr(p, e - p);
}
static double JNum(const std::string& j, const char* key, double def = -1) {
    std::string v = JVal(j, key);
    return v.empty() ? def : atof(v.c_str());
}
static int CountOf(const std::string& j, const char* needle) {
    int n = 0;
    for (size_t p = j.find(needle); p != std::string::npos; p = j.find(needle, p + 1)) ++n;
    return n;
}

static double Now() { return GetTickCount64() / 1000.0; }

// ---------------------------------------------------------------------------------------------------------------
static int gFails = 0, gPasses = 0;
static void Check(bool ok, const char* name, const std::string& detail = std::string()) {
    printf("  %s  %-44s %s\n", ok ? "PASS" : "FAIL", name, detail.c_str());
    fflush(stdout);
    (ok ? gPasses : gFails)++;
}
static std::string Fmt(const char* f, ...) {
    char b[512];
    va_list ap;
    va_start(ap, f);
    vsnprintf(b, sizeof b, f, ap);
    va_end(ap);
    return b;
}

struct Proc {
    PROCESS_INFORMATION pi = {};
    bool running() const { return pi.hProcess && WaitForSingleObject(pi.hProcess, 0) == WAIT_TIMEOUT; }
    void kill() {
        if (running()) TerminateProcess(pi.hProcess, 9);
        if (pi.hProcess) { WaitForSingleObject(pi.hProcess, 5000); CloseHandle(pi.hProcess); CloseHandle(pi.hThread); }
        pi = {};
    }
};
static bool Spawn(const std::wstring& exe, const std::wstring& args, Proc& p) {
    std::wstring cl = L"\"" + exe + L"\" " + args;
    std::vector<wchar_t> buf(cl.begin(), cl.end());
    buf.push_back(0);
    STARTUPINFOW si = {sizeof si};
    if (!CreateProcessW(exe.c_str(), buf.data(), nullptr, nullptr, FALSE, 0, nullptr, nullptr, &si, &p.pi)) {
        wprintf(L"cannot start %ls (error %lu)\n", exe.c_str(), GetLastError());
        return false;
    }
    return true;
}
// Posts WM_CLOSE to the process's top-level windows (the launcher closes cleanly).
static void CloseWindows(DWORD pid) {
    EnumWindows(
        [](HWND w, LPARAM lp) -> BOOL {
            DWORD p = 0;
            GetWindowThreadProcessId(w, &p);
            if (p == (DWORD)lp && !GetWindow(w, GW_OWNER)) PostMessageW(w, WM_CLOSE, 0, 0);
            return TRUE;
        },
        (LPARAM)pid);
}

static bool PortOpen(uint16_t port) {
    SOCKET s = socket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
    sockaddr_in a = {};
    a.sin_family = AF_INET;
    a.sin_port = htons(port);
    a.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    bool ok = connect(s, (sockaddr*)&a, sizeof a) == 0;
    closesocket(s);  // the host sees a non-player and closes it
    return ok;
}

// ---------------------------------------------------------------------------------------------------------------
// The proxy, loaded as the game loads it, and polled as the game does (all four indexes, 60 times a second).
typedef DWORD(WINAPI* GetStateFn)(DWORD, XINPUT_STATE*);
typedef DWORD(WINAPI* SetStateFn)(DWORD, XINPUT_VIBRATION*);
typedef DWORD(WINAPI* InfoFn)();
struct Game {
    GetStateFn getState = nullptr;
    SetStateFn setState = nullptr;
    InfoFn info = nullptr;
    std::atomic<bool> stop{false};
    std::thread poller;
    CRITICAL_SECTION cs;
    XINPUT_STATE last[4] = {};
    bool connected[4] = {};
    std::vector<int> delaysMs;  // bot pad RX (sender's GetTickCount) vs. now
    Game() { InitializeCriticalSection(&cs); }
    void start() {
        poller = std::thread([this] {
            while (!stop) {
                for (DWORD i = 0; i < 4; ++i) {
                    XINPUT_STATE st = {};
                    bool ok = getState(i, &st) == ERROR_SUCCESS;
                    EnterCriticalSection(&cs);
                    connected[i] = ok;
                    if (ok) {
                        bool sig = st.Gamepad.sThumbRY == 0x5A5A || (i > 0 && st.Gamepad.sThumbRY == 0x6B6B);
                        if (sig && st.dwPacketNumber != last[i].dwPacketNumber) {
                            int d = (int)((GetTickCount() & 0x7FFF) - (DWORD)(uint16_t)st.Gamepad.sThumbRX) & 0x7FFF;
                            if (delaysMs.size() < 100000) delaysMs.push_back(d);
                        }
                        last[i] = st;
                    }
                    LeaveCriticalSection(&cs);
                }
                Sleep(16);
            }
        });
    }
    void end() { stop = true; if (poller.joinable()) poller.join(); }
    bool get(int i, XINPUT_STATE* st) {
        EnterCriticalSection(&cs);
        bool c = connected[i];
        *st = last[i];
        LeaveCriticalSection(&cs);
        return c;
    }
    // index -> fake controller number (LX / 1000 with the fake XInput's signature), 0 = other, -1 = not connected
    std::map<int, int> pads() {
        std::map<int, int> m;
        for (int i = 0; i < 4; ++i) {
            XINPUT_STATE st;
            if (!get(i, &st)) m[i] = -1;
            else m[i] = st.Gamepad.sThumbRY == 0x6B6B ? st.Gamepad.sThumbLX / 1000 : 0;
        }
        return m;
    }
    // index -> bot id (0 = connected but no bot signature, -1 = not connected)
    std::map<int, int> bots() {
        std::map<int, int> m;
        for (int i = 0; i < 4; ++i) {
            XINPUT_STATE st;
            if (!get(i, &st)) m[i] = -1;
            else m[i] = st.Gamepad.sThumbRY == 0x5A5A ? st.Gamepad.sThumbLX / 1000 : 0;
        }
        return m;
    }
};

// ---------------------------------------------------------------------------------------------------------------
static std::wstring gLauncher, gProxy, gWork;
static uint16_t gPort = 47511;

static std::wstring ReportPath(int bot) { return gWork + L"\\bot" + std::to_wstring(bot) + L".json"; }
static std::string Report(int bot) { return ReadText(ReportPath(bot)); }

static bool StartBot(int bot, Proc& p, int col, int slowMs = 0, const std::wstring& extra = std::wstring()) {
    DeleteFileW(ReportPath(bot).c_str());
    std::wstring args = L"--root \"" + gWork + L"\" --join 127.0.0.1:" + std::to_wstring(gPort) + L" --bot " +
                        std::to_wstring(bot) + L" --report \"" + ReportPath(bot) + L"\" --no-sound --exit-after 300" +
                        L" --place " + std::to_wstring(20 + col * 330) + L",40,320,200";
    if (slowMs) args += L" --bot-slow " + std::to_wstring(slowMs);
    if (!extra.empty()) args += L" " + extra;
    return Spawn(gLauncher, args, p);
}

template <class F> static bool WaitFor(double seconds, F cond) {
    double end = Now() + seconds;
    while (Now() < end) {
        if (cond()) return true;
        Sleep(100);
    }
    return cond();
}

static void TailLog() {
    std::string log = ReadText(gWork + L"\\work\\launcher.log");
    size_t p = log.size() > 3000 ? log.size() - 3000 : 0;
    printf("\n--- launcher.log (end) ---\n%s\n", log.substr(p).c_str());
}

static int RunAuto(int players) {
    wprintf(L"REPAIN multiplayer test: %d players, port %u\n  launcher %ls\n  proxy    %ls\n  work     %ls\n\n", players,
            (unsigned)gPort, gLauncher.c_str(), gProxy.c_str(), gWork.c_str());
    // --- the "game": the proxy, loaded and polled like PainRecomp.exe does
    HMODULE px = LoadLibraryW(gProxy.c_str());
    Game game;
    if (px) {
        game.getState = (GetStateFn)(void*)GetProcAddress(px, "XInputGetState");
        game.setState = (SetStateFn)(void*)GetProcAddress(px, "XInputSetState");
        game.info = (InfoFn)(void*)GetProcAddress(px, "RepainProxyInfo");
        if (!game.getState) game.getState = (GetStateFn)(void*)GetProcAddress(px, MAKEINTRESOURCEA(2));
        if (!game.setState) game.setState = (SetStateFn)(void*)GetProcAddress(px, MAKEINTRESOURCEA(3));
    }
    Check(px && game.info && game.getState && game.setState, "proxy loads (REPAIN xinput1_4.dll)",
          px ? (game.info ? Fmt("shared-memory version %lu", game.info()) : "a different xinput1_4.dll was loaded")
             : Fmt("LoadLibrary error %lu", GetLastError()));
    if (!px || !game.info) return 2;
    // PainRecomp.exe imports XInputGetState / XInputSetState by ordinal (2, 3)
    Check(GetProcAddress(px, MAKEINTRESOURCEA(2)) == GetProcAddress(px, "XInputGetState") &&
              GetProcAddress(px, MAKEINTRESOURCEA(3)) == GetProcAddress(px, "XInputSetState"),
          "proxy ordinals 2 and 3 as the game imports them");

    // single player, before any session: the proxy must answer exactly as the system XInput
    HMODULE sys = nullptr;
    {
        wchar_t d[MAX_PATH];
        GetSystemDirectoryW(d, MAX_PATH);
        sys = LoadLibraryW((std::wstring(d) + L"\\xinput1_4.dll").c_str());
    }
    GetStateFn sysGet = sys ? (GetStateFn)(void*)GetProcAddress(sys, "XInputGetState") : nullptr;
    auto passThrough = [&]() {
        if (!sysGet) return false;
        for (DWORD i = 0; i < 4; ++i) {
            XINPUT_STATE a = {}, b = {};
            DWORD ra = game.getState(i, &a), rb = sysGet(i, &b);
            if (ra != rb) return false;
            if (ra == ERROR_SUCCESS && memcmp(&a.Gamepad, &b.Gamepad, sizeof a.Gamepad) != 0 && b.Gamepad.wButtons == 0) return false;
        }
        return true;
    };
    Check(passThrough(), "no session: proxy = system XInput", "single player unchanged");

    // --- host
    std::wstring status = gWork + L"\\host.json";
    DeleteFileW(status.c_str());
    Proc host;
    if (!Spawn(gLauncher, L"--root \"" + gWork + L"\" --host --no-online --test-source --port " + std::to_wstring(gPort) +
                              L" --net-status \"" + status + L"\" --exit-after 600",
               host))
        return 2;
    bool up = WaitFor(20, [&] { return PortOpen(gPort); });
    Check(up, "host listens", Fmt("TCP %u", (unsigned)gPort));
    if (!up) { host.kill(); TailLog(); return 1; }
    game.start();

    // --- players
    // picture shaders: bot 1 the default chain, bot 2 its own folder (a custom pass, a broken one, a missing one),
    // bot 3 none (GDI)
    std::wstring sh2 = gWork + L"\\shaders2";
    CreateDirectoryW(sh2.c_str(), nullptr);
    auto put = [](const std::wstring& f, const char* t) {
        HANDLE h = CreateFileW(f.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS, 0, nullptr);
        DWORD w;
        WriteFile(h, t, (DWORD)strlen(t), &w, nullptr);
        CloseHandle(h);
    };
    put(sh2 + L"\\chain.txt", "# test chain\r\nfxaa\r\nmine.hlsl   # custom\r\nbroken.hlsl\r\nmissing.hlsl\r\nlight\r\n");
    put(sh2 + L"\\mine.hlsl", "float4 main(float4 pos : SV_POSITION, float2 uv : TEXCOORD0) : SV_TARGET {\n"
                              "  float3 c = src.Sample(linearClamp, uv).rgb; return float4(c.bgr * (0.9 + 0.1 * sin(params.x)), 1); }\n");
    put(sh2 + L"\\broken.hlsl", "float4 main() : SV_TARGET { return undefined_thing; }\n");
    std::vector<Proc> bots(players);
    std::vector<int> ids;
    for (int i = 0; i < players; ++i) {
        ids.push_back(i + 1);
        std::wstring extra = i == 1 ? L"--shaders-dir \"" + sh2 + L"\"" : i == 2 ? L"--no-shaders" : L"";
        StartBot(i + 1, bots[i], i, 0, extra);
    }
    bool allIn = WaitFor(25, [&] {
        for (int id : ids) if (JVal(Report(id), "state") != "connected") return false;
        return true;
    });
    std::string states;
    for (int id : ids) states += Fmt("bot%d=%s ", id, JVal(Report(id), "state").c_str());
    Check(allIn, "players connect", states);
    {
        std::string r1 = Report(1), r2 = players > 1 ? Report(2) : "", r3 = players > 2 ? Report(3) : "";
        Check(JVal(r1, "presenter") == "d3d11" && JNum(r1, "passes", 0) == 2, "picture shaders: default chain",
              JVal(r1, "presenter") + " " + JVal(r1, "chain"));
        if (players > 2) {
            Check(JVal(r2, "presenter") == "d3d11" && JVal(r2, "chain") == "fxaa, mine.hlsl, light",
                  "picture shaders: own chain, bad passes left out", JVal(r2, "chain"));
            Check(JVal(r3, "presenter") == "gdi", "picture shaders off: GDI", JVal(r3, "presenter"));
        }
    }

    // controller numbers: the game must poll before the proxy gives out indexes; the players hear it via INFO
    bool numbered = WaitFor(10, [&] {
        std::vector<int> c;
        for (int id : ids) c.push_back((int)JNum(Report(id), "controller", 0));
        std::sort(c.begin(), c.end());
        for (int i = 0; i < (int)c.size(); ++i) if (c[i] != i + 2) return false;
        return true;
    });
    std::string ctl;
    for (int id : ids) ctl += Fmt("bot%d->%d ", id, (int)JNum(Report(id), "controller", 0));
    Check(numbered, "controller numbers 2..N+1, all different", ctl);
    std::string hs = ReadText(status);
    Check(CountOf(hs, "\"slot\":") == players, "host lists the players", Fmt("%d in host.json", CountOf(hs, "\"slot\":")));

    // what the game sees: each index 1..N carries the pad of the bot that was told that controller number
    Sleep(1500);
    auto seen = game.bots();
    bool match = true;
    std::string map;
    for (int id : ids) {
        int c = (int)JNum(Report(id), "controller", 0);
        int idx = c - 1;
        map += Fmt("idx%d=bot%d ", idx, idx >= 0 && idx < 4 ? seen[idx] : -9);
        if (idx < 1 || idx > 3 || seen[idx] != id) match = false;
    }
    Check(match, "game sees each player's pad on its index", map);
    Check(seen[0] <= 0, "index 0 stays the host's", seen[0] == -1 ? "not connected (no real pad here)" : "real pad");

    // the pads move: LY counts up 10 per second
    XINPUT_STATE a1[4], a2[4];
    for (int i = 0; i < 4; ++i) game.get(i, &a1[i]);
    Sleep(1200);
    bool moving = true;
    for (int id : ids) {
        int idx = (int)JNum(Report(id), "controller", 0) - 1;
        if (idx < 1) { moving = false; continue; }
        game.get(idx, &a2[idx]);
        if (a2[idx].Gamepad.sThumbLY == a1[idx].Gamepad.sThumbLY) moving = false;
    }
    Check(moving, "pads update live", "LY counter advances");
    {
        EnterCriticalSection(&game.cs);
        std::vector<int> d = game.delaysMs;
        LeaveCriticalSection(&game.cs);
        std::sort(d.begin(), d.end());
        int med = d.empty() ? -1 : d[d.size() / 2], p95 = d.empty() ? -1 : d[d.size() * 95 / 100];
        Check(!d.empty() && med < 100, "input delay (bot -> game)", Fmt("median %d ms, 95%% %d ms, %zu samples", med, p95, d.size()));
    }

    // picture and sound
    Sleep(2000);
    bool pics = true, snd = true;
    std::string pinfo, sinfo;
    for (int id : ids) {
        std::string r = Report(id);
        double f = JNum(r, "frames", 0), fe = JNum(r, "frameErrors", 0), ac = JNum(r, "audioChunks", 0), rms = JNum(r, "audioRms", 0);
        pinfo += Fmt("bot%d %.0f frames %.0f bad %.0f fps; ", id, f, fe, JNum(r, "fps", 0));
        sinfo += Fmt("bot%d %.0f chunks rms %.0f; ", id, ac, rms);
        if (f < 15 || fe > 0) pics = false;
        if (ac < 50 || rms < 1000) snd = false;
    }
    Check(pics, "pictures arrive whole and in order", pinfo);
    Check(snd, "sound arrives", sinfo);
    {
        std::string r = Report(ids[0]);
        Check(JNum(r, "pingMs", -1) >= 0 && JNum(r, "pingMs", -1) < 200, "ping", Fmt("%.1f ms", JNum(r, "pingMs", -1)));
    }

    // rumble: the game sets it on a player's index, the player gets it
    bool rumble = true;
    std::string rinfo;
    for (int id : ids) {
        int idx = (int)JNum(Report(id), "controller", 0) - 1;
        if (idx < 1) { rumble = false; continue; }
        XINPUT_VIBRATION v = {(WORD)(idx * 1111), (WORD)(idx * 2222)};
        game.setState((DWORD)idx, &v);
    }
    bool got = WaitFor(5, [&] {
        for (int id : ids) {
            std::string r = Report(id);
            int idx = (int)JNum(r, "controller", 0) - 1;
            if ((int)JNum(r, "rumbleL", -1) != idx * 1111 || (int)JNum(r, "rumbleR", -1) != idx * 2222) return false;
        }
        return true;
    });
    for (int id : ids) rinfo += Fmt("bot%d %d/%d ", id, (int)JNum(Report(id), "rumbleL", -1), (int)JNum(Report(id), "rumbleR", -1));
    Check(rumble && got, "rumble reaches the right player", rinfo);

    // a 4th player when 3 play: refused, "full"
    if (players == 3) {
        Proc extra;
        StartBot(9, extra, 3);
        bool refused = WaitFor(15, [&] { return JVal(Report(9), "state") == "refused"; });
        Check(refused && JVal(Report(9), "reason") == "full", "4th player refused (game full)",
              JVal(Report(9), "state") + " " + JVal(Report(9), "reason"));
        extra.kill();
    }

    // a player drops out (process killed): the host frees the slot, the game sees the controller go. Drop the one
    // on controller 2: the others must keep their numbers (no shifting in the middle of a game)
    size_t dropAt = 0;
    for (size_t i = 0; i < ids.size(); ++i) if ((int)JNum(Report(ids[i]), "controller", 0) == 2) dropAt = i;
    int dropId = ids[dropAt];
    int dropIdx = (int)JNum(Report(dropId), "controller", 0) - 1;
    std::map<int, int> before;  // bot -> controller
    for (int id : ids) before[id] = (int)JNum(Report(id), "controller", 0);
    bots[dropAt].kill();
    bool gone = WaitFor(10, [&] { return CountOf(ReadText(status), "\"slot\":") == players - 1 && game.bots()[dropIdx] != dropId; });
    Check(gone, "dropped player removed", Fmt("bot%d, index %d now %d", dropId, dropIdx, game.bots()[dropIdx]));
    Sleep(1000);
    bool othersOk = true;
    std::string keepInfo;
    for (size_t i = 0; i < ids.size(); ++i) {
        if (i == dropAt) continue;
        int c = (int)JNum(Report(ids[i]), "controller", 0);
        keepInfo += Fmt("bot%d %d->%d ", ids[i], before[ids[i]], c);
        if (c != before[ids[i]] || game.bots()[c - 1] != ids[i] || JVal(Report(ids[i]), "state") != "connected") othersOk = false;
    }
    Check(othersOk, "other players keep their controller numbers", keepInfo);

    // and comes back (new process): gets a slot and a controller again (the free one: 2)
    StartBot(7, bots[dropAt], (int)dropAt);
    ids[dropAt] = 7;
    bool back = WaitFor(20, [&] {
        int c = (int)JNum(Report(7), "controller", 0);
        return JVal(Report(7), "state") == "connected" && c >= 2 && game.bots()[c - 1] == 7;
    });
    Check(back, "rejoin gets a controller", Fmt("bot7 -> controller %d", (int)JNum(Report(7), "controller", 0)));

    // the host ends the session: players are told, the game's extra controllers go away
    CloseWindows(host.pi.dwProcessId);
    bool byes = WaitFor(15, [&] {
        for (int id : ids) if (JVal(Report(id), "state") != "bye") return false;
        return true;
    });
    std::string bs;
    for (int id : ids) bs += Fmt("bot%d=%s ", id, JVal(Report(id), "state").c_str());
    Check(byes, "players told when the host stops", bs);
    bool hostExit = WaitFor(15, [&] { return !host.running(); });
    Check(hostExit, "host launcher exits");
    bool cleared = WaitFor(6, [&] {
        auto b = game.bots();
        return b[1] <= 0 && b[2] <= 0 && b[3] <= 0;
    });
    Check(cleared, "game's remote controllers gone after the session");
    for (auto& b : bots) b.kill();
    host.kill();

    // --- part 2: a slow player must not slow the others down; then the host crashes
    printf("\n  part 2: a slow player, then a host crash\n");
    gPort++;
    DeleteFileW(status.c_str());
    Proc host2;
    Spawn(gLauncher, L"--root \"" + gWork + L"\" --host --no-online --test-source --port " + std::to_wstring(gPort) + L" --net-status \"" +
                         status + L"\" --exit-after 600",
          host2);
    bool up2 = WaitFor(20, [&] { return PortOpen(gPort); });
    Proc fast, slow;
    if (up2) { StartBot(11, fast, 0); StartBot(12, slow, 1, 250); }
    bool in2 = up2 && WaitFor(25, [&] { return JVal(Report(11), "state") == "connected" && JVal(Report(12), "state") == "connected"; });
    Check(in2, "host 2 up, normal + slow player connect");
    Sleep(7000);
    std::string rf = Report(11), rs = Report(12);
    double ffps = JNum(rf, "fps", 0), sfps = JNum(rs, "fps", 0);
    Check(ffps >= 25 && JNum(rf, "frameErrors", 1) == 0, "normal player keeps full speed", Fmt("%.1f fps, %.0f bad", ffps, JNum(rf, "frameErrors", -1)));
    Check(sfps > 0 && sfps <= 8 && JNum(rs, "frameErrors", 1) == 0 && JVal(rs, "state") == "connected",
          "slow player: fewer pictures, none broken", Fmt("%.1f fps, %.0f bad, sound %.0f chunks", sfps, JNum(rs, "frameErrors", -1), JNum(rs, "audioChunks", 0)));
    host2.kill();  // crash: no goodbye
    bool lost = WaitFor(12, [&] { return JVal(Report(11), "state") == "lost" && JVal(Report(12), "state") == "lost"; });
    Check(lost, "players notice a crashed host", JVal(Report(11), "state") + " / " + JVal(Report(12), "state"));
    bool cleared2 = WaitFor(8, [&] {
        auto b = game.bots();
        return b[1] <= 0 && b[2] <= 0 && b[3] <= 0;
    });
    Check(cleared2, "game's remote controllers gone after a host crash", "heartbeat timeout");
    fast.kill();
    slow.kill();

    game.end();
    Check(passThrough(), "after the session: proxy = system XInput");
    printf("\n%d passed, %d failed\n", gPasses, gFails);
    if (gFails) TailLog();
    return gFails ? 1 : 0;
}

// --- pads: controllers through join windows on the same PC (see the top of the file)
struct FakeShared { volatile long rumbleL[4], rumbleR[4], count[4]; };

static std::wstring PadReport(int pad) { return gWork + L"\\pad" + std::to_wstring(pad) + L".json"; }

static int RunPads(int players) {
    SetEnvironmentVariableW(L"REPAIN_FAKE_PADS", L"4");  // the test XInput, if it is the system one
    wprintf(L"REPAIN multiplayer controller test: %d join windows, port %u\n  launcher %ls\n  proxy    %ls\n\n", players,
            (unsigned)gPort, gLauncher.c_str(), gProxy.c_str());
    HMODULE px = LoadLibraryW(gProxy.c_str());
    Game game;
    if (px) {
        game.getState = (GetStateFn)(void*)GetProcAddress(px, MAKEINTRESOURCEA(2));
        game.setState = (SetStateFn)(void*)GetProcAddress(px, MAKEINTRESOURCEA(3));
        game.info = (InfoFn)(void*)GetProcAddress(px, "RepainProxyInfo");
    }
    Check(px && game.info && game.getState && game.setState, "proxy loads (REPAIN xinput1_4.dll)");
    if (!px || !game.info) return 2;
    XINPUT_STATE st;
    int found = 0;
    for (DWORD i = 0; i < 4; ++i) if (game.getState(i, &st) == ERROR_SUCCESS) found++;
    HANDLE fm = OpenFileMappingW(FILE_MAP_READ, FALSE, L"Local\\REPAIN_FAKE_XINPUT");
    FakeShared* fake = fm ? (FakeShared*)MapViewOfFile(fm, FILE_MAP_READ, 0, 0, sizeof(FakeShared)) : nullptr;
    Check(found >= players + 1, "controllers present", Fmt("%d connected%s", found, fake ? " (test XInput)" : ""));
    if (found < players + 1) {
        printf("  this mode needs controllers 1..%d plugged in (or test\\fake_xinput.cpp as the system XInput)\n", players + 1);
        return 2;
    }
    game.start();
    Sleep(300);
    auto before = game.pads();
    bool direct = true;
    for (int i = 0; i <= players; ++i) if (fake ? before[i] != i + 1 : before[i] == -1) direct = false;
    Check(direct, "no session: the game sees all controllers directly");

    std::wstring status = gWork + L"\\host.json";
    Proc host;
    Spawn(gLauncher, L"--root \"" + gWork + L"\" --host --no-online --test-source --hide-host-pads --port " + std::to_wstring(gPort) +
                         L" --net-status \"" + status + L"\" --exit-after 600",
          host);
    bool up = WaitFor(20, [&] { return PortOpen(gPort); });
    Check(up, "host listens (controllers 2-4 hidden from the game)");
    if (!up) { host.kill(); TailLog(); return 1; }
    bool hidden = WaitFor(5, [&] {
        auto p = game.pads();
        for (int i = 1; i < 4; ++i) if (p[i] != -1) return false;
        return p[0] != -1;
    });
    Check(hidden, "game sees controller 1 only", fake ? Fmt("index 0 = controller %d", game.pads()[0]) : std::string());

    std::vector<Proc> joins(players);
    for (int k = 0; k < players; ++k) {
        int pad = k + 2;
        DeleteFileW(PadReport(pad).c_str());
        Spawn(gLauncher, L"--root \"" + gWork + L"\" --join 127.0.0.1:" + std::to_wstring(gPort) + L" --pad " + std::to_wstring(pad) +
                             L" --report \"" + PadReport(pad) + L"\" --no-sound --exit-after 300 --place " +
                             std::to_wstring(20 + k * 330) + L",300,320,200",
              joins[k]);
    }
    auto rep = [&](int pad) { return ReadText(PadReport(pad)); };
    bool in = WaitFor(25, [&] {
        for (int k = 0; k < players; ++k) {
            std::string r = rep(k + 2);
            if (JVal(r, "state") != "connected" || JNum(r, "controller", 0) < 2) return false;
        }
        return true;
    });
    std::string ctl;
    for (int k = 0; k < players; ++k) ctl += Fmt("pad%d->%d ", k + 2, (int)JNum(rep(k + 2), "controller", 0));
    Check(in, "join windows connect and get controller numbers", ctl);
    Sleep(1500);
    // each join window's controller arrives in the game on the number it was given
    auto now = game.pads();
    bool through = true;
    std::string map;
    for (int k = 0; k < players; ++k) {
        int c = (int)JNum(rep(k + 2), "controller", 0);
        map += Fmt("idx%d=pad%d ", c - 1, c >= 1 && c <= 4 ? now[c - 1] : -9);
        if (fake ? (c < 2 || now[c - 1] != k + 2) : (c < 2 || now[c - 1] == -1)) through = false;
    }
    Check(through, "each join window's controller reaches the game", map);
    {
        EnterCriticalSection(&game.cs);
        std::vector<int> d = game.delaysMs;
        LeaveCriticalSection(&game.cs);
        std::sort(d.begin(), d.end());
        if (fake)
            Check(!d.empty() && d[d.size() / 2] < 100, "input delay (controller -> join window -> game)",
                  d.empty() ? "no samples" : Fmt("median %d ms, %zu samples", d[d.size() / 2], d.size()));
    }
    if (fake) {
        // rumble from the game on each remote index ends on the matching physical controller
        long c0[4];
        for (int i = 0; i < 4; ++i) c0[i] = fake->count[i];
        for (int k = 0; k < players; ++k) {
            int c = (int)JNum(rep(k + 2), "controller", 0);
            XINPUT_VIBRATION v = {(WORD)(500 + k * 100), (WORD)(900 + k * 100)};
            if (c >= 2) game.setState((DWORD)(c - 1), &v);
        }
        bool rum = WaitFor(5, [&] {
            for (int k = 0; k < players; ++k) {
                int pad = k + 1;  // the fake's index of controller k+2
                if (fake->count[pad] == c0[pad] || fake->rumbleL[pad] != 500 + k * 100 || fake->rumbleR[pad] != 900 + k * 100) return false;
            }
            return true;
        });
        std::string rinfo;
        for (int k = 0; k < players; ++k) rinfo += Fmt("pad%d %ld/%ld ", k + 2, fake->rumbleL[k + 1], fake->rumbleR[k + 1]);
        Check(rum, "rumble ends on the right physical controller", rinfo);
    }
    // closing one join window: its controller leaves the game (it is not shown directly while hidden)
    int c = (int)JNum(rep(players + 1), "controller", 0);
    joins[players - 1].kill();
    bool left = WaitFor(10, [&] { return c >= 2 && game.pads()[c - 1] == -1; });
    Check(left, "closed join window: its controller leaves the game", Fmt("index %d", c - 1));
    // end of the session: the controllers are the game's own again
    CloseWindows(host.pi.dwProcessId);
    bool back = WaitFor(12, [&] {
        auto p = game.pads();
        for (int i = 0; i <= players; ++i) if (fake ? p[i] != i + 1 : p[i] == -1) return false;
        return true;
    });
    Check(back, "after the session: all controllers direct again");
    game.end();
    for (auto& j : joins) j.kill();
    WaitFor(10, [&] { return !host.running(); });
    host.kill();
    printf("\n%d passed, %d failed\n", gPasses, gFails);
    if (gFails) TailLog();
    return gFails ? 1 : 0;
}

// Several players on one PC with real controllers (see the top of the file).
static int RunLocal(int players, bool testSource) {
    if (players < 1 || players > 3) players = 1;
    std::wstring hostArgs = L"--host --no-online --hide-host-pads --multi-instance --port " + std::to_wstring(gPort);
    if (testSource) hostArgs += L" --test-source";
    wprintf(L"Starting the host (%ls)...\n", testSource ? L"test picture" : L"the game, controller 1 only");
    Proc host;
    if (!Spawn(gLauncher, hostArgs, host)) return 2;
    if (!WaitFor(30, [&] { return PortOpen(gPort); })) {
        printf("The host does not listen on port %u. Is the launcher already hosting, or the port in use?\n", (unsigned)gPort);
        host.kill();
        return 1;
    }
    RECT wa;
    SystemParametersInfoW(SPI_GETWORKAREA, 0, &wa, 0);
    int w = (wa.right - wa.left) / 2, h = (wa.bottom - wa.top) / players;
    std::vector<Proc> joins(players);
    wchar_t tmp[MAX_PATH];
    GetTempPathW(MAX_PATH, tmp);
    for (int i = 0; i < players; ++i) {
        int pad = i + 2;
        std::wstring place = std::to_wstring(wa.left + w) + L"," + std::to_wstring(wa.top + i * h) + L"," + std::to_wstring(w) +
                             L"," + std::to_wstring(h);
        std::wstring report = std::wstring(tmp) + L"repain_local_pad" + std::to_wstring(pad) + L".json";
        DeleteFileW(report.c_str());
        Spawn(gLauncher, L"--join 127.0.0.1:" + std::to_wstring(gPort) + L" --pad " + std::to_wstring(pad) +
                             L" --no-sound --report \"" + report + L"\" --place " + place,
              joins[i]);
        // one at a time: the game gives the next free number, so controller N's window becomes controller N
        // (the number comes once the game polls the controllers: up to 60 s while the game starts)
        // (with --test-source no game polls, so there are no numbers: only wait for the connection)
        WaitFor(testSource ? 15 : 60, [&] {
            std::string r = ReadText(report);
            return testSource ? JVal(r, "state") == "connected" : JNum(r, "controller", 0) >= 2;
        });
        if (testSource) wprintf(L"  join window for controller %d: connected (test picture, no game)\n", pad);
        else wprintf(L"  join window for controller %d: in the game as controller %d\n", pad,
                     (int)JNum(ReadText(report), "controller", 0));
    }
    printf("\nPlay: controller 1 drives the game window, controllers 2..%d their join windows (on the right).\n"
           "In the game they are controllers 2..%d, through the network path. Close the game to end.\n",
           players + 1, players + 1);
    WaitForSingleObject(host.pi.hProcess, INFINITE);
    for (auto& j : joins) { if (j.running()) CloseWindows(j.pi.dwProcessId); }
    for (auto& j : joins) { if (j.pi.hProcess) WaitForSingleObject(j.pi.hProcess, 5000); j.kill(); }
    host.kill();
    return 0;
}

static int RunOnline(int players) {
    wprintf(L"REPAIN multiplayer test, join code: %d players, port %u\n  launcher %ls\n  work     %ls\n\n", players,
            (unsigned)gPort, gLauncher.c_str(), gWork.c_str());
    std::wstring status = gWork + L"\\host.json";
    DeleteFileW(status.c_str());
    Proc host;
    if (!Spawn(gLauncher, L"--root \"" + gWork + L"\" --host --test-source --port " + std::to_wstring(gPort) +
                              L" --net-status \"" + status + L"\" --exit-after 300",
               host))
        return 2;
    std::string code;
    bool gotCode = WaitFor(15, [&] { code = JVal(ReadText(status), "code"); return !code.empty(); });
    // with a code, nobody joins by address: no TCP port may be open
    Check(gotCode && !PortOpen(gPort), "join code: no TCP port open", Fmt("TCP %u closed", (unsigned)gPort));
    Check(gotCode, "host gives a join code", code);
    if (!gotCode) { TailLog(); host.kill(); return 1; }
    std::string rv;
    bool online = WaitFor(20, [&] { rv = JVal(ReadText(status), "rendezvous"); return rv.find("online") != std::string::npos; });
    Check(online, "host reaches the meeting points", rv);
    WaitFor(6, [&] { return !JVal(ReadText(status), "public").empty(); });
    std::string st = ReadText(status);
    printf("  info  public address %s; %s\n", JVal(st, "public").empty() ? "(none: STUN not reached)" : JVal(st, "public").c_str(),
           JVal(st, "upnp").c_str());
    if (!online) { TailLog(); host.kill(); return 1; }

    std::wstring wcode(code.begin(), code.end());
    std::vector<Proc> bots(players);
    for (int i = 0; i < players; ++i) {
        DeleteFileW(ReportPath(i + 1).c_str());
        Spawn(gLauncher, L"--root \"" + gWork + L"\" --join-code " + wcode + L" --bot " + std::to_wstring(i + 1) +
                             L" --report \"" + ReportPath(i + 1) + L"\" --no-sound --exit-after 120 --place " +
                             std::to_wstring(20 + i * 330) + L",40,320,200",
              bots[i]);
    }
    std::string det;
    bool all = WaitFor(40, [&] {
        det.clear();
        int n = 0;
        for (int i = 1; i <= players; ++i) {
            std::string r = Report(i);
            det += Fmt("bot%d=%s ", i, JVal(r, "state").empty() ? "-" : JVal(r, "state").c_str());
            n += JVal(r, "state") == "connected";
        }
        return n == players;
    });
    Check(all, "players join with the code", det);
    if (all) {
        Sleep(6000);
        det.clear();
        bool ok = true;
        for (int i = 1; i <= players; ++i) {
            std::string r = Report(i);
            double fps = JNum(r, "fps"), frames = JNum(r, "frames"), bad = JNum(r, "frameErrors"), ping = JNum(r, "pingMs");
            det += Fmt("bot%d %.0f frames %.0f bad %.1f fps ping %.0f ms; ", i, frames, bad, fps, ping);
            ok = ok && frames > 60 && bad == 0 && fps > 20;
        }
        Check(ok, "pictures arrive whole over the UDP path", det);
        det.clear();
        ok = true;
        for (int i = 1; i <= players; ++i) {
            double chunks = JNum(Report(i), "audioChunks");
            det += Fmt("bot%d %.0f chunks; ", i, chunks);
            ok = ok && chunks > 50;
        }
        Check(ok, "sound arrives", det);
        Check((int)JNum(ReadText(status), "onlineJoins", 0) >= players, "host counts the players who used the code",
              Fmt("%d", (int)JNum(ReadText(status), "onlineJoins", 0)));
    }
    // a wrong code: nobody answers
    Proc wrong;
    int wb = players + 1;
    DeleteFileW(ReportPath(wb).c_str());
    Spawn(gLauncher, L"--root \"" + gWork + L"\" --join-code 2222-3333-4444 --bot " + std::to_wstring(wb) +
                         L" --report \"" + ReportPath(wb) + L"\" --no-sound --exit-after 60 --place 20,300,320,200",
          wrong);
    std::string ws;
    bool refused = WaitFor(45, [&] { ws = JVal(Report(wb), "state"); return ws == "error"; });
    Check(refused, "a wrong code finds no host", JVal(Report(wb), "reason"));
    if (wrong.running()) CloseWindows(wrong.pi.dwProcessId);
    // the host stops: the players are told
    CloseWindows(host.pi.dwProcessId);
    det.clear();
    bool told = WaitFor(20, [&] {
        det.clear();
        int n = 0;
        for (int i = 1; i <= players; ++i) {
            std::string s2 = JVal(Report(i), "state");
            det += Fmt("bot%d=%s ", i, s2.c_str());
            n += s2 == "bye" || s2 == "lost";
        }
        return n == players;
    });
    Check(told, "players told when the host stops", det);
    WaitForSingleObject(host.pi.hProcess, 10000);
    for (auto& b : bots) { if (b.running()) CloseWindows(b.pi.dwProcessId); }
    for (auto& b : bots) { if (b.pi.hProcess) WaitForSingleObject(b.pi.hProcess, 5000); b.kill(); }
    wrong.kill();
    host.kill();
    if (gFails) TailLog();
    printf("\n%d passed, %d failed\n", gPasses, gFails);
    return gFails ? 1 : 0;
}

int wmain(int argc, wchar_t** argv) {
    setvbuf(stdout, nullptr, _IONBF, 0);
    WSADATA wd;
    WSAStartup(MAKEWORD(2, 2), &wd);
    std::wstring mode = argc > 1 ? argv[1] : L"auto";
    int players = 3;
    bool keep = false, testSource = false;
    bool portSet = false;
    for (int i = 2; i < argc; ++i) {
        std::wstring a = argv[i];
        if (a == L"--players" && i + 1 < argc) players = _wtoi(argv[++i]);
        else if (a == L"--port" && i + 1 < argc) { gPort = (uint16_t)_wtoi(argv[++i]); portSet = true; }
        else if (a == L"--launcher" && i + 1 < argc) gLauncher = Full(argv[++i]);
        else if (a == L"--proxy" && i + 1 < argc) gProxy = Full(argv[++i]);
        else if (a == L"--keep") keep = true;
        else if (a == L"--test-source") testSource = true;
        else { wprintf(L"unknown option %ls\n", a.c_str()); return 2; }
    }
    std::wstring dir = ExeDir();
    if (gLauncher.empty()) gLauncher = Exists(dir + L"\\REPAIN.exe") ? dir + L"\\REPAIN.exe" : Full(dir + L"\\..\\REPAIN.exe");
    if (gProxy.empty())
        gProxy = Exists(dir + L"\\xinput1_4.dll") ? dir + L"\\xinput1_4.dll" : Full(dir + L"\\..\\port\\build760\\xinput1_4.dll");
    if (!Exists(gLauncher)) { wprintf(L"REPAIN.exe not found: %ls (use --launcher)\n", gLauncher.c_str()); return 2; }
    if (mode == L"local") {
        if (!portSet) gPort = 47400;
        return RunLocal(players, testSource);
    }
    if (mode != L"auto" && mode != L"pads" && mode != L"online") {
        printf("usage: repain_nettest auto|pads|local|online [options] (see the top of nettest.cpp)\n");
        return 2;
    }
    if (mode == L"online" && !portSet) gPort = 47561;
    if (mode == L"pads" && !portSet) gPort = 47541;
    if (players < 1 || players > 3) players = 3;
    if (mode == L"online" && players == 3 && argc < 4) players = 2;
    if (mode != L"online" && !Exists(gProxy)) { wprintf(L"xinput1_4.dll not found: %ls (use --proxy)\n", gProxy.c_str()); return 2; }
    wchar_t tmp[MAX_PATH];
    GetTempPathW(MAX_PATH, tmp);
    gWork = std::wstring(tmp) + L"repain_nettest_" + std::to_wstring(GetCurrentProcessId());
    CreateDirectoryW(gWork.c_str(), nullptr);
    int rc = mode == L"pads" ? RunPads(players) : mode == L"online" ? RunOnline(players) : RunAuto(players);
    if (!keep && rc == 0) {
        // the reports and logs stay when a check failed
        std::wstring cmd = L"cmd /c rmdir /s /q \"" + gWork + L"\"";
        _wsystem(cmd.c_str());
    } else wprintf(L"reports and logs: %ls\n", gWork.c_str());
    return rc;
}
