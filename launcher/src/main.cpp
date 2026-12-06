// REPAIN.exe -- the REPAIN launcher: PLAY, update check / UPDATE from the GitHub releases, INSTALL GAME FILES.
//
// It lives at the root of the game folder, next to PlayPain760.cmd and InstallPain.cmd, and only drives them:
//   PLAY                runs PlayPain760.cmd without a console window, minimises itself while the game runs
//   DOWNLOAD GAME DATA  when game\update760\USRDIR is missing: downloads REPAIN-760-2-update.zip of the latest
//                       release and extracts it (the same code path as UPDATE)
//   INSTALL GAME        when game\disc is missing: asks for the player's PAIN disc image, then runs
//                       installer\install_pain.ps1 hidden and shows its output lines as the status
//   UPDATE              downloads the latest release's zips and extracts them over the folder with Windows' tar.exe
//   MULTIPLAYER         host (the game + a TCP server for up to 3 players) or join a host: see netplay.h
// So a player only needs REPAIN-760-1-programme.zip: the launcher does the rest.
// Saves (work\gamedata), settings (work\repain_settings.ini) and the cache (work\hdd1) are never touched.
//
// One window, drawn by hand with GDI+ over the embedded background; no child controls. Network and extraction run
// on worker threads that report to the window with WM_APP_* messages. See launcher\README.md for the ini keys,
// the command-line flags and the REPAIN_UPDATE_URL test override.
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#include <algorithm>
namespace Gdiplus { using std::max; using std::min; }  // gdiplus.h wants min/max, NOMINMAX removed the macros
#include <objidl.h>
#include <gdiplus.h>
#include <commdlg.h>
#include <shellapi.h>
#include <shlwapi.h>

#include <atomic>
#include <cstdarg>
#include <cstdint>
#include <cstdio>
#include <functional>
#include <mutex>
#include <string>
#include <vector>

#include "../res/resource.h"
#include "http.h"
#include "json.h"
#include "netplay.h"

using namespace Gdiplus;

// ---------------------------------------------------------------------------------------------------------------
// Constants
// ---------------------------------------------------------------------------------------------------------------
static const wchar_t* kClassName = L"REPAINLauncher";
static const char* kProgrammeZip = "REPAIN-760-1-programme.zip";
static const char* kUpdateZip = "REPAIN-760-2-update.zip";
static const float kBaseW = 1280.f, kBaseH = 720.f;  // the layout is designed for this client size, then scaled

enum : UINT {
    WM_APP_CHECK_DONE = WM_APP + 1,  // the update check finished (result in g.check*)
    WM_APP_UPDATE_DONE,              // wParam: 1 = success; message in g.resultMsg
    WM_APP_PROCESS_EXIT,             // wParam: Busy kind, lParam: exit code
};
enum { TIMER_PROGRESS = 1 };

// ---------------------------------------------------------------------------------------------------------------
// Small helpers: strings, files, log
// ---------------------------------------------------------------------------------------------------------------
static std::wstring Widen(const std::string& s) {
    if (s.empty()) return {};
    int n = MultiByteToWideChar(CP_UTF8, 0, s.data(), (int)s.size(), nullptr, 0);
    std::wstring w(n, L'\0');
    MultiByteToWideChar(CP_UTF8, 0, s.data(), (int)s.size(), &w[0], n);
    return w;
}
static std::string Narrow(const std::wstring& w) {
    if (w.empty()) return {};
    int n = WideCharToMultiByte(CP_UTF8, 0, w.data(), (int)w.size(), nullptr, 0, nullptr, nullptr);
    std::string s(n, '\0');
    WideCharToMultiByte(CP_UTF8, 0, w.data(), (int)w.size(), &s[0], n, nullptr, nullptr);
    return s;
}
static std::wstring Fmt(const wchar_t* fmt, ...) {
    wchar_t buf[2048];
    va_list ap; va_start(ap, fmt);
    _vsnwprintf_s(buf, _TRUNCATE, fmt, ap);
    va_end(ap);
    return buf;
}
static bool FileExists(const std::wstring& p) {
    DWORD a = GetFileAttributesW(p.c_str());
    return a != INVALID_FILE_ATTRIBUTES && !(a & FILE_ATTRIBUTE_DIRECTORY);
}
static bool DirExists(const std::wstring& p) {
    DWORD a = GetFileAttributesW(p.c_str());
    return a != INVALID_FILE_ATTRIBUTES && (a & FILE_ATTRIBUTE_DIRECTORY);
}
static int64_t FileSize(const std::wstring& p) {
    WIN32_FILE_ATTRIBUTE_DATA d;
    if (!GetFileAttributesExW(p.c_str(), GetFileExInfoStandard, &d)) return -1;
    return ((int64_t)d.nFileSizeHigh << 32) | d.nFileSizeLow;
}
static std::string ReadSmallFile(const std::wstring& p) {
    std::string s;
    HANDLE f = CreateFileW(p.c_str(), GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE, nullptr, OPEN_EXISTING, 0, nullptr);
    if (f == INVALID_HANDLE_VALUE) return s;
    char buf[4096]; DWORD got;
    while (s.size() < (1 << 16) && ReadFile(f, buf, sizeof(buf), &got, nullptr) && got) s.append(buf, got);
    CloseHandle(f);
    return s;
}
static bool WriteSmallFile(const std::wstring& p, const std::string& s) {
    HANDLE f = CreateFileW(p.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, nullptr);
    if (f == INVALID_HANDLE_VALUE) return false;
    DWORD wrote = 0;
    bool ok = WriteFile(f, s.data(), (DWORD)s.size(), &wrote, nullptr) && wrote == s.size();
    CloseHandle(f);
    return ok;
}
static std::wstring FormatBytes(int64_t b) {
    if (b >= 1000000000) return Fmt(L"%.2f GB", b / 1e9);
    if (b >= 10000000) return Fmt(L"%.0f MB", b / 1e6);
    return Fmt(L"%.1f MB", b / 1e6);
}

// Every path the launcher uses, from the game folder ("root").
struct Paths {
    std::wstring root, exe, work, versionFile, stateFile, logFile, iniFile;
    std::wstring discEboot, update760, update760Usrdir, playCmd, installerPs1, proxyDll, proxySrc, gameExe;
};
static Paths P;

static std::mutex gLogMx;
// Appends one line to work\launcher.log (kept under ~1 MB: it restarts when bigger).
static void Log(const wchar_t* fmt, ...) {
    wchar_t buf[2048];
    va_list ap; va_start(ap, fmt);
    _vsnwprintf_s(buf, _TRUNCATE, fmt, ap);
    va_end(ap);
    SYSTEMTIME t; GetLocalTime(&t);
    std::string line = Narrow(Fmt(L"%04d-%02d-%02d %02d:%02d:%02d  %s\r\n", t.wYear, t.wMonth, t.wDay, t.wHour,
                                  t.wMinute, t.wSecond, buf));
    std::lock_guard<std::mutex> lock(gLogMx);
    if (P.logFile.empty()) return;
    if (FileSize(P.logFile) > (1 << 20)) DeleteFileW(P.logFile.c_str());
    HANDLE f = CreateFileW(P.logFile.c_str(), FILE_APPEND_DATA, FILE_SHARE_READ, nullptr, OPEN_ALWAYS, 0, nullptr);
    if (f == INVALID_HANDLE_VALUE) return;
    DWORD wrote; WriteFile(f, line.data(), (DWORD)line.size(), &wrote, nullptr);
    CloseHandle(f);
}

// Starts `fn` on a new thread; returns its handle (to close or wait on).
static HANDLE RunThread(std::function<void()> fn) {
    auto* heap = new std::function<void()>(std::move(fn));
    HANDLE h = CreateThread(nullptr, 0, [](void* p) -> DWORD {
        auto* f = static_cast<std::function<void()>*>(p);
        (*f)();
        delete f;
        return 0;
    }, heap, 0, nullptr);
    if (!h) delete heap;
    return h;
}

// ---------------------------------------------------------------------------------------------------------------
// Application state
// ---------------------------------------------------------------------------------------------------------------
struct Asset { std::string name, url; int64_t size = -1; bool found = false; };
struct Release { std::string tag, htmlUrl; Asset programme, update; };

enum class Check { Checking, UpToDate, Available, Failed };
enum class Busy { None, Game, Installer, Updating, Joined };
enum class Phase { Idle, Downloading, Extracting };

struct App {
    HWND hwnd = nullptr;
    // config (launcher.ini)
    std::wstring repo = L"MrChamiks/REPAIN", discord;
    // command line
    bool autoUpdate = false, quitWhenDone = false;
    std::wstring installFrom;  // --install-from <image>: INSTALL GAME without the file dialog (tests)

    // local install
    std::wstring installed;  // version.txt, empty when missing
    bool discOk = false;   // game\disc\PS3_GAME\USRDIR\EBOOT.BIN
    bool dataOk = false;   // game\update760\USRDIR with the data (not only edats\, which the source tree has)
    bool exeOk = false;    // port\build760\PainRecomp.exe (missing in a source checkout that is not built)

    // update check / update -- written by workers under mx, read by the UI thread
    std::mutex mx;
    Check check = Check::Checking;
    std::wstring checkError;
    Release latest;
    int64_t downloadBytes = 0;  // what UPDATE will download
    std::wstring resultMsg;     // last action's result (update, data download, install), shown in the status line
    bool resultOk = false;
    bool dataMode = false;      // the running download is DOWNLOAD GAME DATA, not UPDATE
    std::wstring installerLine; // INSTALL GAME: the installer's latest output line
    std::wstring installerError;  // ... and its "ERROR: ..." line

    Busy busy = Busy::None;
    bool hosting = false;      // MULTIPLAYER: this PC hosts the running game
    int exitCode = 0;          // the process's exit code when the window closes
    netplay::Settings net;     // MULTIPLAYER dialog values (launcher_state.ini [netplay])
    std::wstring joinArg;      // --join <address[:port]>
    bool hostArg = false;      // --host
    netplay::HostOptions hostOpt;  // --test-source, --hide-host-pads, --net-status (tests, several players on one PC)
    netplay::JoinOptions joinOpt;  // --bot, --pad, --report, --no-sound, --place
    double exitAfter = 0;      // --exit-after <seconds>: close the launcher (tests)
    bool offline = false;      // --offline: no update check (tests)
    bool multiInstance = false;  // join windows and test hosts may run next to the normal launcher
    bool noShaders = false;    // --no-shaders: the join window draws with GDI
    HANDLE updateThread = nullptr;
    std::atomic<bool> cancel{false};
    std::atomic<int> phase{(int)Phase::Idle};
    std::atomic<uint64_t> done{0}, total{0};
    std::atomic<int> fileIndex{0}, fileCount{0};
    std::atomic<DWORD> fileStartTick{0};
    std::wstring fileName;  // under mx

    // drawing
    Bitmap* background = nullptr;
    IStream* backgroundStream = nullptr;
    HBITMAP bgCache = nullptr, backBuffer = nullptr;
    int cacheW = 0, cacheH = 0;
    FontFamily* uiFamily = nullptr;     // Segoe UI
    FontFamily* semiFamily = nullptr;   // Segoe UI Semibold
    int hover = 0, pressed = 0;
    bool tracking = false;
};
static App g;

// ---------------------------------------------------------------------------------------------------------------
// Local install: version.txt, launcher_state.ini, launcher.ini
// ---------------------------------------------------------------------------------------------------------------
static std::wstring ReadInstalledVersion() {
    std::string s = ReadSmallFile(P.versionFile);
    if (s.size() >= 3 && (unsigned char)s[0] == 0xEF && (unsigned char)s[1] == 0xBB && (unsigned char)s[2] == 0xBF) s.erase(0, 3);
    size_t e = s.find_first_of("\r\n");
    if (e != std::string::npos) s.resize(e);
    while (!s.empty() && (s.back() == ' ' || s.back() == '\t')) s.pop_back();
    while (!s.empty() && (s.front() == ' ' || s.front() == '\t')) s.erase(0, 1);
    return Widen(s);
}

static void RefreshLocal() {
    g.installed = ReadInstalledVersion();
    g.discOk = FileExists(P.discEboot);
    // the source tree (git) has USRDIR\edats only: the downloaded data adds UI\, Configurations\ ...
    g.dataOk = DirExists(P.update760Usrdir) && DirExists(P.update760Usrdir + L"\\UI");
    g.exeOk = FileExists(P.gameExe);
}

// PLAY / Host game in a folder without the game program (a source checkout that is not built): say why.
static bool CheckGameExe() {
    if (g.exeOk) return true;
    MessageBoxW(g.hwnd,
                (L"The game program is missing:\n" + P.gameExe +
                 L"\n\nThis folder has no built game (it looks like the source code from git). To play, use the folder "
                 L"you extracted REPAIN-760-1-programme.zip to, or build the game first (README.md, Building).").c_str(),
                L"REPAIN", MB_OK | MB_ICONERROR);
    return false;
}

static int64_t StateUpdateZipSize() {
    wchar_t buf[64] = {};
    GetPrivateProfileStringW(L"update", L"update_zip_size", L"", buf, 64, P.stateFile.c_str());
    return buf[0] ? _wcstoi64(buf, nullptr, 10) : -1;
}
// Records the installed tag (unless empty) and the data zip's size (unless negative).
static void SaveState(const std::wstring& tag, int64_t updateZipSize) {
    CreateDirectoryW(P.work.c_str(), nullptr);
    if (!tag.empty()) WritePrivateProfileStringW(L"update", L"installed_tag", tag.c_str(), P.stateFile.c_str());
    if (updateZipSize >= 0)
        WritePrivateProfileStringW(L"update", L"update_zip_size", std::to_wstring(updateZipSize).c_str(), P.stateFile.c_str());
}

// The 1.3 GB update zip is downloaded again only when it changed (another size than last time) or is missing.
static bool NeedUpdateZip(const Release& r) {
    if (!r.update.found) return false;
    if (!DirExists(P.update760Usrdir)) return true;
    return StateUpdateZipSize() != r.update.size;
}

static void LoadConfig() {
    wchar_t buf[1024];
    GetPrivateProfileStringW(L"launcher", L"repo", L"MrChamiks/REPAIN", buf, 1024, P.iniFile.c_str());
    g.repo = buf;
    GetPrivateProfileStringW(L"launcher", L"discord", L"", buf, 1024, P.iniFile.c_str());
    g.discord = buf;
}

// The game folder: the exe's folder, or the first parent holding PlayPain760.cmd (so launcher\build\REPAIN.exe
// also works from the source tree); --root overrides.
static std::wstring FindRoot(const std::wstring& exeDir) {
    std::wstring d = exeDir;
    for (int up = 0; up < 3; ++up) {
        if (FileExists(d + L"\\PlayPain760.cmd")) return d;
        size_t s = d.find_last_of(L'\\');
        if (s == std::wstring::npos || s < 3) break;
        d.resize(s);
    }
    return exeDir;
}

static void InitPaths(const std::wstring& rootOverride) {
    wchar_t exe[MAX_PATH * 2];
    GetModuleFileNameW(nullptr, exe, ARRAYSIZE(exe));
    P.exe = exe;
    std::wstring exeDir = P.exe.substr(0, P.exe.find_last_of(L'\\'));
    if (!rootOverride.empty()) {
        wchar_t full[MAX_PATH * 2];
        GetFullPathNameW(rootOverride.c_str(), ARRAYSIZE(full), full, nullptr);
        P.root = full;
        while (P.root.size() > 3 && (P.root.back() == L'\\' || P.root.back() == L'/')) P.root.pop_back();
    } else {
        P.root = FindRoot(exeDir);
    }
    P.work = P.root + L"\\work";
    P.versionFile = P.root + L"\\version.txt";
    P.stateFile = P.work + L"\\launcher_state.ini";
    P.logFile = P.work + L"\\launcher.log";
    // launcher.ini sits next to the exe (in a release: the game folder)
    P.iniFile = FileExists(exeDir + L"\\launcher.ini") ? exeDir + L"\\launcher.ini" : P.root + L"\\launcher.ini";
    P.discEboot = P.root + L"\\game\\disc\\PS3_GAME\\USRDIR\\EBOOT.BIN";
    P.update760 = P.root + L"\\game\\update760";
    P.update760Usrdir = P.update760 + L"\\USRDIR";
    P.installerPs1 = P.root + L"\\installer\\install_pain.ps1";
    P.playCmd = P.root + L"\\PlayPain760.cmd";
    // MULTIPLAYER: the friends' controllers. The proxy is kept in port\netplay (the game never loads it from there)
    // and copied next to PainRecomp.exe only while hosting (NetProxyInstall / NetProxyRemove).
    P.proxyDll = P.root + L"\\port\\build760\\xinput1_4.dll";
    P.proxySrc = P.root + L"\\port\\netplay\\xinput1_4.dll";
    if (!FileExists(P.proxySrc) && FileExists(P.root + L"\\launcher\\build\\xinput1_4.dll"))   // built from source
        P.proxySrc = P.root + L"\\launcher\\build\\xinput1_4.dll";
    P.gameExe = P.root + L"\\port\\build760\\PainRecomp.exe";
}

// ---- the MULTIPLAYER controller proxy (launcher\xinput_proxy) -------------------------------------------------
// Single player must not load it: it is copied next to PainRecomp.exe when the game starts to host, and removed
// when that game ends (or at the next start, if the launcher was closed or killed meanwhile).

// A REPAIN proxy (not some other xinput1_4.dll the player put there): its export table names RepainProxyInfo.
static bool IsRepainProxy(const std::wstring& path) {
    HANDLE f = CreateFileW(path.c_str(), GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_DELETE, nullptr, OPEN_EXISTING, 0, nullptr);
    if (f == INVALID_HANDLE_VALUE) return false;
    LARGE_INTEGER sz = {};
    std::string d;
    if (GetFileSizeEx(f, &sz) && sz.QuadPart > 0 && sz.QuadPart < (8 << 20)) {
        d.resize((size_t)sz.QuadPart);
        DWORD got = 0;
        if (!ReadFile(f, &d[0], (DWORD)d.size(), &got, nullptr)) got = 0;
        d.resize(got);
    }
    CloseHandle(f);
    return d.size() > 2 && d[0] == 'M' && d[1] == 'Z' && d.find("RepainProxyInfo") != std::string::npos;
}

// Copies the proxy next to the game. False with a message if it cannot (missing, or another xinput1_4.dll there).
static bool NetProxyInstall(std::wstring* why) {
    if (!FileExists(P.proxySrc)) {
        *why = L"port\\netplay\\xinput1_4.dll is missing";
        return false;
    }
    if (FileExists(P.proxyDll) && !IsRepainProxy(P.proxyDll)) {
        *why = L"port\\build760 already has an xinput1_4.dll that is not REPAIN's: remove it to host";
        return false;
    }
    if (!CopyFileW(P.proxySrc.c_str(), P.proxyDll.c_str(), FALSE)) {
        *why = Fmt(L"cannot copy it next to the game (error %lu)", GetLastError());
        return false;
    }
    Log(L"netplay: controller proxy installed for this game");
    return true;
}

// Removes the proxy from next to the game (only REPAIN's). Fails quietly while the game still has it loaded.
static void NetProxyRemove() {
    if (!FileExists(P.proxyDll) || !IsRepainProxy(P.proxyDll)) return;
    if (DeleteFileW(P.proxyDll.c_str())) Log(L"netplay: controller proxy removed (single player does not load it)");
}

// Leftovers of the last update: the renamed launcher and any interrupted download.
static void CleanupLeftovers() {
    WIN32_FIND_DATAW fd;
    for (const wchar_t* pat : {L"\\*.old", L"\\*.part"}) {
        HANDLE h = FindFirstFileW((P.root + pat).c_str(), &fd);
        if (h == INVALID_HANDLE_VALUE) continue;
        do {
            if (fd.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) continue;
            std::wstring f = P.root + L"\\" + fd.cFileName;
            if (DeleteFileW(f.c_str())) Log(L"removed leftover %s", fd.cFileName);
        } while (FindNextFileW(h, &fd));
        FindClose(h);
    }
}

// ---------------------------------------------------------------------------------------------------------------
// Update check (worker thread)
// ---------------------------------------------------------------------------------------------------------------
static std::wstring ApiUrl() {
    wchar_t env[2048];
    DWORD n = GetEnvironmentVariableW(L"REPAIN_UPDATE_URL", env, ARRAYSIZE(env));
    if (n > 0 && n < ARRAYSIZE(env)) return env;  // test override: a local server's fake latest.json
    return L"https://api.github.com/repos/" + g.repo + L"/releases/latest";
}

static bool ParseRelease(const std::string& body, Release& r) {
    JValue root;
    bool bom = body.size() >= 3 && body.compare(0, 3, "\xEF\xBB\xBF") == 0;  // tolerate a UTF-8 BOM
    if (!JParser::parse(bom ? body.substr(3) : body, root) || root.type != JValue::Object) return false;
    r.tag = root.str("tag_name");
    r.htmlUrl = root.str("html_url");
    if (r.tag.empty()) return false;
    if (const JValue* assets = root.get("assets"); assets && assets->type == JValue::Array) {
        for (const JValue& a : assets->items) {
            Asset x;
            x.name = a.str("name");
            x.url = a.str("browser_download_url");
            x.size = a.num("size");
            x.found = !x.url.empty();
            if (x.name == kProgrammeZip) r.programme = x;
            else if (x.name == kUpdateZip) r.update = x;
        }
    }
    return true;
}

// GET the latest release. Returns false with a short reason in `err`.
static bool FetchRelease(Release& rel, std::wstring& err) {
    std::wstring url = ApiUrl();
    Log(L"release: GET %s", url.c_str());
    HttpResult r = HttpGet(url, L"application/vnd.github+json");
    if (r.status != 200) { err = HttpDescribe(r); return false; }
    if (!ParseRelease(r.body, rel)) { err = L"unexpected answer"; return false; }
    if (!rel.programme.found) { err = Widen("the release has no " + std::string(kProgrammeZip)); return false; }
    return true;
}

static void StartCheck() {
    {
        std::lock_guard<std::mutex> lock(g.mx);
        g.check = Check::Checking;
        g.checkError.clear();
    }
    InvalidateRect(g.hwnd, nullptr, FALSE);
    std::wstring installed = g.installed;
    HANDLE h = RunThread([installed] {
        Release rel;
        Check result = Check::Failed;
        std::wstring err;
        if (FetchRelease(rel, err)) result = (Widen(rel.tag) == installed) ? Check::UpToDate : Check::Available;
        std::lock_guard<std::mutex> lock(g.mx);
        g.check = result;
        g.checkError = err;
        if (result != Check::Failed) {
            g.latest = rel;
            g.downloadBytes = std::max<int64_t>(0, rel.programme.size) +
                              (NeedUpdateZip(rel) ? std::max<int64_t>(0, rel.update.size) : 0);
        }
        if (result == Check::Failed) Log(L"update check failed: %s", err.c_str());
        else Log(L"update check: latest %s, installed %s -> %s", Widen(rel.tag).c_str(),
                 installed.empty() ? L"(none)" : installed.c_str(),
                 result == Check::UpToDate ? L"up to date" : L"update available");
        PostMessageW(g.hwnd, WM_APP_CHECK_DONE, 0, 0);
    });
    if (h) CloseHandle(h);
}

// ---------------------------------------------------------------------------------------------------------------
// Update (worker thread): download, then extract over the game folder with tar.exe
// ---------------------------------------------------------------------------------------------------------------

// True when the game's exe is in use (the game runs): tar could not replace it.
static bool GameRunning() {
    std::wstring exe = P.root + L"\\port\\build760\\PainRecomp.exe";
    if (!FileExists(exe)) return false;
    HANDLE f = CreateFileW(exe.c_str(), GENERIC_WRITE, 0, nullptr, OPEN_EXISTING, 0, nullptr);
    if (f == INVALID_HANDLE_VALUE) return GetLastError() == ERROR_SHARING_VIOLATION;
    CloseHandle(f);
    return false;
}

// Extracts `zip` (a file in the game folder) over the game folder with Windows' tar.exe (bsdtar, Windows 10 1803+),
// without a console window. Paths are passed relative to the game folder (tar runs there), so a non-ASCII folder
// name never reaches tar's command line. Returns tar's exit code, or -1 if it could not start.
static int RunTar(const std::wstring& zipName) {
    wchar_t sys[MAX_PATH];
    GetSystemDirectoryW(sys, MAX_PATH);
    std::wstring tar = std::wstring(sys) + L"\\tar.exe";
    if (!FileExists(tar)) { Log(L"tar.exe not found in %s", sys); return -1; }
    // the excludes are belt and braces: the release zips never contain the player's saves, settings or cache
    std::wstring cmd = L"\"" + tar + L"\" -xf \"" + zipName + L"\" -C ." +
                       L" --exclude work/gamedata --exclude work/hdd1 --exclude work/repain_settings.ini"
                       L" --exclude work/launcher_state.ini";
    // tar's own messages go to work\launcher_tar.log
    SECURITY_ATTRIBUTES sa = {sizeof(sa), nullptr, TRUE};
    std::wstring tarLog = P.work + L"\\launcher_tar.log";
    HANDLE out = CreateFileW(tarLog.c_str(), GENERIC_WRITE, FILE_SHARE_READ, &sa, CREATE_ALWAYS, 0, nullptr);
    STARTUPINFOW si = {sizeof(si)};
    si.dwFlags = STARTF_USESTDHANDLES;
    si.hStdInput = nullptr; si.hStdOutput = out; si.hStdError = out;
    PROCESS_INFORMATION pi = {};
    Log(L"extract: %s", cmd.c_str());
    BOOL ok = CreateProcessW(tar.c_str(), &cmd[0], nullptr, nullptr, TRUE, CREATE_NO_WINDOW, nullptr, P.root.c_str(), &si, &pi);
    if (out != INVALID_HANDLE_VALUE) CloseHandle(out);
    if (!ok) { Log(L"tar.exe did not start (error %lu)", GetLastError()); return -1; }
    WaitForSingleObject(pi.hProcess, INFINITE);
    DWORD code = 0;
    GetExitCodeProcess(pi.hProcess, &code);
    CloseHandle(pi.hThread); CloseHandle(pi.hProcess);
    if (code != 0) {
        std::string msg = ReadSmallFile(tarLog);
        if (msg.size() > 1500) msg = msg.substr(msg.size() - 1500);
        Log(L"tar.exe exit code %lu: %s", code, Widen(msg).c_str());
    }
    return (int)code;
}

// UPDATE (dataOnly = false): the programme zip, plus the data zip when it changed.
// DOWNLOAD GAME DATA (dataOnly = true): the data zip alone; the launcher and version.txt stay as they are.
// Posts WM_APP_UPDATE_DONE: wParam 1 = updated, 2 = game data installed, 0 = failed (reason in g.resultMsg).
static void UpdateWorker(Release rel, bool dataOnly) {
    auto fail = [](const std::wstring& why) {
        Log(L"%s failed: %s", g.dataMode ? L"game data download" : L"update", why.c_str());
        std::lock_guard<std::mutex> lock(g.mx);
        g.resultMsg = why; g.resultOk = false;
        PostMessageW(g.hwnd, WM_APP_UPDATE_DONE, 0, 0);
    };
    if (rel.tag.empty()) {  // DOWNLOAD GAME DATA after a failed check: ask again
        std::wstring err;
        if (!FetchRelease(rel, err)) return fail(L"could not reach the release (" + err + L")");
    }
    Log(L"%s %s started", dataOnly ? L"game data download from" : L"update to", Widen(rel.tag).c_str());
    if (GameRunning()) return fail(L"close the game first");

    // what to download: UPDATE takes the programme zip always, the big data zip only when it changed
    std::vector<Asset> list;
    if (dataOnly) {
        if (!rel.update.found) return fail(Widen("the release has no " + std::string(kUpdateZip)));
        list.push_back(rel.update);
    } else {
        if (NeedUpdateZip(rel)) list.push_back(rel.update);
        list.push_back(rel.programme);  // extracted last: it carries version.txt, the "update complete" marker
    }
    int64_t need = 0;
    for (auto& a : list) need += std::max<int64_t>(0, a.size);
    ULARGE_INTEGER freeBytes = {};
    // the zip and its extracted content side by side, plus a margin
    if (GetDiskFreeSpaceExW(P.root.c_str(), &freeBytes, nullptr, nullptr) &&
        (int64_t)freeBytes.QuadPart < need * 2 + (200ll << 20))
        return fail(L"not enough free disk space (" + FormatBytes(need * 2) + L" needed)");

    // 1. download each zip next to the game, as <name>.part
    std::vector<std::wstring> zips;
    auto removeZips = [&] { for (auto& z : zips) DeleteFileW((P.root + L"\\" + z).c_str()); };
    g.phase = (int)Phase::Downloading;
    g.fileCount = (int)list.size();
    for (size_t i = 0; i < list.size(); ++i) {
        const Asset& a = list[i];
        std::wstring part = Widen(a.name) + L".part";
        {
            std::lock_guard<std::mutex> lock(g.mx);
            g.fileName = Widen(a.name);
        }
        g.fileIndex = (int)i + 1;
        g.done = 0; g.total = a.size > 0 ? (uint64_t)a.size : 0;
        g.fileStartTick = GetTickCount();
        Log(L"download %s (%lld bytes) from %s", Widen(a.name).c_str(), a.size, Widen(a.url).c_str());
        zips.push_back(part);
        HttpResult r = HttpDownload(Widen(a.url), P.root + L"\\" + part, [](uint64_t d, uint64_t t) {
            g.done = d;
            if (t) g.total = t;
            return !g.cancel.load();
        });
        if (r.cancelled) { removeZips(); return fail(L"cancelled"); }
        if (r.status != 200 || r.error) { removeZips(); return fail(L"download failed (" + (r.status > 0 && r.status != 200 ? L"HTTP " + std::to_wstring(r.status) : HttpDescribe(r)) + L")"); }
        if (a.size > 0 && FileSize(P.root + L"\\" + part) != a.size) { removeZips(); return fail(L"download incomplete"); }
    }

    // 2. extract. The running REPAIN.exe cannot be overwritten but can be renamed: REPAIN.exe.old, removed at the
    //    next start. version.txt is put back if anything fails, so the update is offered again.
    g.phase = (int)Phase::Extracting;
    std::string oldVersion = ReadSmallFile(P.versionFile);
    bool hadVersion = FileExists(P.versionFile);
    std::wstring selfInRoot = P.root + L"\\REPAIN.exe", oldSelf = selfInRoot + L".old";
    bool renamed = false;
    if (!dataOnly && lstrcmpiW(P.exe.c_str(), selfInRoot.c_str()) == 0) {
        DeleteFileW(oldSelf.c_str());
        if (!MoveFileExW(selfInRoot.c_str(), oldSelf.c_str(), MOVEFILE_REPLACE_EXISTING)) {
            removeZips();
            return fail(Fmt(L"could not rename REPAIN.exe (error %lu)", GetLastError()));
        }
        renamed = true;
    }
    for (size_t i = 0; i < zips.size(); ++i) {
        {
            std::lock_guard<std::mutex> lock(g.mx);
            g.fileName = Widen(list[i].name);
        }
        g.fileIndex = (int)i + 1;
        int code = RunTar(zips[i]);
        if (code != 0) {
            if (renamed && !FileExists(selfInRoot)) MoveFileExW(oldSelf.c_str(), selfInRoot.c_str(), 0);
            if (hadVersion) WriteSmallFile(P.versionFile, oldVersion); else DeleteFileW(P.versionFile.c_str());
            removeZips();
            return fail(code < 0 ? L"tar.exe is missing (Windows 10 1803 or later is needed)"
                                 : L"extraction failed (is the game still running? see work\\launcher.log)");
        }
    }
    if (renamed && !FileExists(selfInRoot)) MoveFileExW(oldSelf.c_str(), selfInRoot.c_str(), 0);  // zip had none
    removeZips();

    // 3. record what is installed now
    if (dataOnly) {
        SaveState(L"", rel.update.size);
        Log(L"game data from %s installed", Widen(rel.tag).c_str());
        std::lock_guard<std::mutex> lock(g.mx);
        g.resultMsg = L"Game data installed";
        g.resultOk = true;
        PostMessageW(g.hwnd, WM_APP_UPDATE_DONE, 2, 0);
        return;
    }
    WriteSmallFile(P.versionFile, rel.tag + "\r\n");
    bool gotUpdateZip = list.size() > 1;
    SaveState(Widen(rel.tag), gotUpdateZip ? rel.update.size : -1);
    Log(L"update to %s complete", Widen(rel.tag).c_str());
    std::lock_guard<std::mutex> lock(g.mx);
    g.resultMsg = L"Updated to " + Widen(rel.tag);
    g.resultOk = true;
    PostMessageW(g.hwnd, WM_APP_UPDATE_DONE, 1, 0);
}

static void StartUpdate(bool dataOnly = false) {
    if (g.busy != Busy::None) return;
    Release rel;
    {
        std::lock_guard<std::mutex> lock(g.mx);
        if (!dataOnly && g.check != Check::Available) return;
        // the data download reuses the checked release, or fetches it itself when the check failed
        if (g.check == Check::Available || g.check == Check::UpToDate) rel = g.latest;
        g.resultMsg.clear();
        g.dataMode = dataOnly;
        g.fileName.clear();
        g.fileIndex = 0; g.fileCount = 0;
    }
    g.busy = Busy::Updating;
    g.cancel = false;
    g.done = 0; g.total = 0;
    g.phase = (int)Phase::Downloading;
    SetTimer(g.hwnd, TIMER_PROGRESS, 100, nullptr);
    g.updateThread = RunThread([rel, dataOnly] { UpdateWorker(rel, dataOnly); });
    InvalidateRect(g.hwnd, nullptr, FALSE);
}

// ---------------------------------------------------------------------------------------------------------------
// PLAY / INSTALL: run the project's .cmd files and watch them
// ---------------------------------------------------------------------------------------------------------------
static bool RunCmdAndWatch(const std::wstring& script, Busy kind, bool showConsole) {
    wchar_t comspec[MAX_PATH] = L"cmd.exe";
    GetEnvironmentVariableW(L"ComSpec", comspec, MAX_PATH);
    // cmd /c ""path"": cmd strips the outer quotes, the inner ones keep spaces in the path
    std::wstring cmd = L"\"" + std::wstring(comspec) + L"\" /d /c \"\"" + script + L"\"\"";
    STARTUPINFOW si = {sizeof(si)};
    PROCESS_INFORMATION pi = {};
    DWORD flags = showConsole ? CREATE_NEW_CONSOLE : CREATE_NO_WINDOW;
    if (!CreateProcessW(nullptr, &cmd[0], nullptr, nullptr, FALSE, flags, nullptr, P.root.c_str(), &si, &pi)) {
        DWORD e = GetLastError();
        Log(L"could not start %s (error %lu)", script.c_str(), e);
        MessageBoxW(g.hwnd, Fmt(L"Could not start %s (error %lu).", script.c_str(), e).c_str(), L"REPAIN",
                    MB_OK | MB_ICONERROR);
        return false;
    }
    CloseHandle(pi.hThread);
    Log(L"started %s", script.c_str());
    g.busy = kind;
    HANDLE proc = pi.hProcess;
    HANDLE h = RunThread([proc, kind] {
        WaitForSingleObject(proc, INFINITE);
        DWORD code = 0;
        GetExitCodeProcess(proc, &code);
        CloseHandle(proc);
        PostMessageW(g.hwnd, WM_APP_PROCESS_EXIT, (WPARAM)kind, (LPARAM)code);
    });
    if (h) CloseHandle(h);
    return true;
}

static void Play() {
    if (g.busy != Busy::None || !g.discOk) return;
    if (!FileExists(P.playCmd)) {
        MessageBoxW(g.hwnd, L"PlayPain760.cmd is missing: extract REPAIN-760-1-programme.zip again.", L"REPAIN", MB_OK | MB_ICONERROR);
        return;
    }
    RefreshLocal();
    if (!CheckGameExe()) return;
    if (RunCmdAndWatch(P.playCmd, Busy::Game, false)) ShowWindow(g.hwnd, SW_MINIMIZE);
    InvalidateRect(g.hwnd, nullptr, FALSE);
}

// INSTALL GAME: runs installer\install_pain.ps1 -Source <image> -NoPause without a window. Its output (Write-Host
// lines: "Extracting...", "Mounting...", "Copying...", "Checking the files...", "ERROR: ...") comes through a pipe;
// the latest line is the status, the ERROR line the result when it fails. Exit code 0 = installed.
static void StartInstall(const std::wstring& image) {
    if (g.busy != Busy::None) return;
    if (!FileExists(P.installerPs1)) {
        MessageBoxW(g.hwnd, L"installer\\install_pain.ps1 is missing: extract REPAIN-760-1-programme.zip again.",
                    L"REPAIN", MB_OK | MB_ICONERROR);
        return;
    }
    wchar_t sys[MAX_PATH];
    GetSystemDirectoryW(sys, MAX_PATH);
    std::wstring ps = std::wstring(sys) + L"\\WindowsPowerShell\\v1.0\\powershell.exe";
    std::wstring cmd = L"\"" + ps + L"\" -NoProfile -ExecutionPolicy Bypass -File \"" + P.installerPs1 +
                       L"\" -Source \"" + image + L"\" -Root \"" + P.root + L"\" -NoPause";
    // stdout and stderr into one pipe; only the write end is inherited
    SECURITY_ATTRIBUTES sa = {sizeof(sa), nullptr, TRUE};
    HANDLE rd = nullptr, wr = nullptr;
    if (!CreatePipe(&rd, &wr, &sa, 0)) return;
    SetHandleInformation(rd, HANDLE_FLAG_INHERIT, 0);
    STARTUPINFOW si = {sizeof(si)};
    si.dwFlags = STARTF_USESTDHANDLES;
    si.hStdInput = nullptr; si.hStdOutput = wr; si.hStdError = wr;
    PROCESS_INFORMATION pi = {};
    Log(L"install: %s", cmd.c_str());
    BOOL ok = CreateProcessW(ps.c_str(), &cmd[0], nullptr, nullptr, TRUE, CREATE_NO_WINDOW, nullptr, P.root.c_str(), &si, &pi);
    CloseHandle(wr);  // the child holds its copy: ReadFile ends when it exits
    if (!ok) {
        DWORD e = GetLastError();
        CloseHandle(rd);
        Log(L"powershell.exe did not start (error %lu)", e);
        MessageBoxW(g.hwnd, Fmt(L"Could not start the installer (error %lu).", e).c_str(), L"REPAIN", MB_OK | MB_ICONERROR);
        return;
    }
    CloseHandle(pi.hThread);
    {
        std::lock_guard<std::mutex> lock(g.mx);
        g.installerLine = L"Starting the installer...";
        g.installerError.clear();
        g.resultMsg.clear();
    }
    g.busy = Busy::Installer;
    SetTimer(g.hwnd, TIMER_PROGRESS, 100, nullptr);
    HANDLE proc = pi.hProcess;
    HANDLE h = RunThread([rd, proc] {
        // split the output into lines (PowerShell writes in the console's OEM code page)
        std::string pending;
        char buf[4096]; DWORD got;
        auto line = [](std::string l) {
            while (!l.empty() && (l.back() == ' ' || l.back() == '\t')) l.pop_back();
            size_t b = l.find_first_not_of(" \t");
            if (b == std::string::npos) return;
            l.erase(0, b);
            int n = MultiByteToWideChar(CP_OEMCP, 0, l.data(), (int)l.size(), nullptr, 0);
            std::wstring w(n, L'\0');
            MultiByteToWideChar(CP_OEMCP, 0, l.data(), (int)l.size(), &w[0], n);
            Log(L"installer: %s", w.c_str());
            std::lock_guard<std::mutex> lock(g.mx);
            g.installerLine = w;
            if (w.rfind(L"ERROR:", 0) == 0) g.installerError = w;
        };
        while (ReadFile(rd, buf, sizeof(buf), &got, nullptr) && got) {
            pending.append(buf, got);
            size_t e;
            while ((e = pending.find_first_of("\r\n")) != std::string::npos) {
                line(pending.substr(0, e));
                pending.erase(0, e + 1);
            }
        }
        line(pending);
        CloseHandle(rd);
        WaitForSingleObject(proc, INFINITE);
        DWORD code = 0;
        GetExitCodeProcess(proc, &code);
        CloseHandle(proc);
        PostMessageW(g.hwnd, WM_APP_PROCESS_EXIT, (WPARAM)Busy::Installer, (LPARAM)code);
    });
    if (h) CloseHandle(h);
    InvalidateRect(g.hwnd, nullptr, FALSE);
}

// INSTALL GAME button: pick the disc image, then install it.
static void InstallGame() {
    if (g.busy != Busy::None) return;
    wchar_t file[MAX_PATH * 2] = {};
    OPENFILENAMEW of = {sizeof(of)};
    of.hwndOwner = g.hwnd;
    of.lpstrFilter = L"PAIN disc image (*.iso;*.zip)\0*.iso;*.zip\0All files (*.*)\0*.*\0";
    of.lpstrFile = file;
    of.nMaxFile = ARRAYSIZE(file);
    of.lpstrTitle = L"Select your PAIN (Europe, BCES00548) disc image";
    of.Flags = OFN_FILEMUSTEXIST | OFN_PATHMUSTEXIST | OFN_HIDEREADONLY | OFN_NOCHANGEDIR;
    if (GetOpenFileNameW(&of)) StartInstall(file);
}

static void OpenUrl(const std::wstring& url) {
    // only web links: launcher.ini and the release JSON must not be able to start programs
    if (url.rfind(L"https://", 0) != 0 && url.rfind(L"http://", 0) != 0) return;
    ShellExecuteW(g.hwnd, L"open", url.c_str(), nullptr, nullptr, SW_SHOWNORMAL);
}

// ---------------------------------------------------------------------------------------------------------------
// Layout (matches launcher\mockup.png): a column on the left over a blue gradient, in 1280x720 design units
// scaled to the client area. Top to bottom: INSTALLED VERSION, the version, a status line (dot + text), the
// progress while updating, the main pill button, smaller pills for the other actions, a row of chips.
// ---------------------------------------------------------------------------------------------------------------
enum ItemId { ID_NONE, ID_PLAY, ID_UPDATE, ID_CANCEL, ID_INSTALL, ID_DATA, ID_LOGS, ID_DISCORD, ID_NOTES, ID_RETRY, ID_MULTI };
enum ItemKind { PILL, PILL_SMALL, CHIP };
enum Icon { ICON_NONE, ICON_PLAY, ICON_DOWNLOAD, ICON_DISC, ICON_FOLDER, ICON_DISCORD, ICON_REFRESH, ICON_NOTES, ICON_CANCEL, ICON_NET };

struct Item { int id; ItemKind kind; Icon icon; RectF r; std::wstring text; bool enabled; };

struct Layout {
    float s = 1, oy = 0;  // scale, and vertical offset of the design space (centred when the aspect differs)
    float dy = 0;         // the column moves up when it holds more than the usual buttons
    std::wstring status;
    Color dot;
    Color text;           // the status text's colour: light, or red for an error
    int statusLines = 1;  // a long status (an installer error) wraps on two lines
    bool progress = false;
    float progressY = 0;  // design units
    std::vector<Item> items;
    RectF map(float x, float y, float w, float h) const { return RectF(x * s, oy + (y + dy) * s, w * s, h * s); }
};

// Design metrics (mockup.png is 1643 px wide: x 0.779)
static const float kX = 56;                  // left margin of the column
static const float kPillW = 478, kPillH = 74, kSmallH = 54, kChipH = 50;
static const Color kWhite(255, 255, 255, 255), kLabel(255, 0xBB, 0xDE, 0xFB) /* #BBDEFB */,
    kText(240, 255, 255, 255), kDotGrey(255, 0xCF, 0xD8, 0xDC), kDotGreen(255, 0x66, 0xBB, 0x6A),
    kDotOrange(255, 0xFF, 0xA7, 0x26), kDotRed(255, 0xEF, 0x53, 0x50), kErrText(255, 0xFF, 0x8A, 0x80) /* #FF8A80 */, kDotBlue(255, 0x4F, 0xC3, 0xF7);

// Width of a chip's text at the design size, in design units.
static float TextWidth(const wchar_t* t, float px) {
    Bitmap bmp(1, 1);
    Graphics gr(&bmp);
    gr.SetTextRenderingHint(TextRenderingHintAntiAlias);
    Font f(g.uiFamily, px, FontStyleRegular, UnitPixel);
    RectF out;
    gr.MeasureString(t, -1, &f, PointF(0, 0), StringFormat::GenericTypographic(), &out);
    return out.Width;
}

static Layout BuildLayout(int cw, int ch) {
    Layout L;
    L.s = std::min(cw / kBaseW, ch / kBaseH);
    L.oy = (ch - kBaseH * L.s) / 2;
    L.text = kText;

    std::lock_guard<std::mutex> lock(g.mx);
    // one status line, the most relevant first
    if (g.hosting) { L.status = netplay::HostStatus(); L.dot = kDotBlue; }
    else if (g.busy == Busy::Game) { L.status = L"PAIN is running..."; L.dot = kDotBlue; }
    else if (g.busy == Busy::Joined) {
        L.status = (g.joinOpt.code.empty() ? L"Playing on " + g.net.joinAddress : L"Playing with code " + g.joinOpt.code) +
                   L" (close the multiplayer window to stop)";
        L.dot = kDotBlue;
    }
    else if (g.busy == Busy::Installer) { L.status = g.installerLine; L.dot = kDotBlue; }
    else if (g.busy == Busy::Updating && g.dataMode) { L.status = L"Downloading the game data..."; L.dot = kDotBlue; }
    else if (g.busy == Busy::Updating) { L.status = L"Updating to " + Widen(g.latest.tag) + L"..."; L.dot = kDotOrange; }
    else if (!g.resultMsg.empty() && g.resultOk) { L.status = g.resultMsg; L.dot = kDotGreen; }
    else if (!g.resultMsg.empty()) { L.status = g.resultMsg; L.dot = kDotRed; L.text = kErrText; }
    else switch (g.check) {
    case Check::Checking: L.status = L"Checking for updates..."; L.dot = kDotGrey; break;
    case Check::UpToDate: L.status = L"Up to date"; L.dot = kDotGreen; break;
    case Check::Available:
        L.status = L"Update available: " + Widen(g.latest.tag) +
                   (g.downloadBytes > 0 ? L"  (" + FormatBytes(g.downloadBytes) + L")" : L"");
        L.dot = kDotOrange;
        break;
    case Check::Failed: L.status = L"Could not check for updates (" + g.checkError + L")"; L.dot = kDotGrey; break;
    }

    if (TextWidth(L.status.c_str(), 16.7f) > 600) L.statusLines = 2;
    float extra = 22.f * (L.statusLines - 1);

    std::vector<Item> items;
    float y = 465 + extra;  // top of the main pill
    if (g.busy == Busy::Updating || g.busy == Busy::Installer) { L.progress = true; L.progressY = 448 + extra; y += 44; }

    // pills, in this order; the first one is the big one:
    // DOWNLOAD GAME DATA -> INSTALL GAME -> UPDATE -> PLAY (PLAY only once the game data and files are there)
    struct Action { int id; Icon icon; const wchar_t* text; bool enabled; };
    std::vector<Action> actions;
    bool idle = g.busy == Busy::None;
    bool downloadingData = g.busy == Busy::Updating && g.dataMode;
    if (!g.dataOk)
        actions.push_back({ID_DATA, ICON_DOWNLOAD, downloadingData ? L"DOWNLOADING..." : L"DOWNLOAD GAME DATA", idle});
    if (!g.discOk)
        actions.push_back({ID_INSTALL, ICON_DISC, g.busy == Busy::Installer ? L"INSTALLING..." : L"INSTALL GAME", idle});
    if (g.busy == Busy::Updating && !g.dataMode) actions.push_back({ID_UPDATE, ICON_DOWNLOAD, L"UPDATING...", false});
    else if (g.check == Check::Available) actions.push_back({ID_UPDATE, ICON_DOWNLOAD, L"UPDATE", idle});
    if (g.discOk && g.dataOk)
        actions.push_back({ID_PLAY, ICON_PLAY, g.busy == Busy::Game ? L"PLAYING..." : L"PLAY", idle});
    // MULTIPLAYER: hosting needs the game, joining does not, so the pill is always there
    actions.push_back({ID_MULTI, ICON_NET,
                       g.busy == Busy::Joined ? L"JOINED..." : g.hosting ? L"HOSTING..." : L"MULTIPLAYER",
                       idle && !g.hosting});
    for (size_t i = 0; i < actions.size(); ++i) {
        float h = i == 0 ? kPillH : kSmallH;
        items.push_back({actions[i].id, i == 0 ? PILL : PILL_SMALL, actions[i].icon, RectF(kX, y, kPillW, h),
                         actions[i].text, actions[i].enabled});
        y += h + 14;
    }

    // chips
    y += 15;  // 29 between the last pill and the chips, as in the mockup
    float cx = kX - 1;
    auto chip = [&](int id, Icon icon, const wchar_t* t, bool en) {
        float w = 19 + 24 + 13 + TextWidth(t, 14) + 21;
        items.push_back({id, CHIP, icon, RectF(cx, y, w, kChipH), t, en});
        cx += w + 12;
    };
    chip(ID_LOGS, ICON_FOLDER, L"Open logs folder", true);
    if (!g.discord.empty()) chip(ID_DISCORD, ICON_DISCORD, L"Discord", true);
    if (g.busy == Busy::Updating) chip(ID_CANCEL, ICON_CANCEL, L"Cancel", g.phase == (int)Phase::Downloading);
    else if (g.check == Check::Available && !g.latest.htmlUrl.empty()) chip(ID_NOTES, ICON_NOTES, L"Release notes", true);
    else chip(ID_RETRY, ICON_REFRESH, L"Check again", idle && g.check != Check::Checking);
    float bottom = y + kChipH;

    // keep the column inside the window: move it up when it is taller than usual
    if (bottom > kBaseH - 28) L.dy = (kBaseH - 28) - bottom;
    for (auto& it : items) {
        it.r = L.map(it.r.X, it.r.Y, it.r.Width, it.r.Height);
        L.items.push_back(it);
    }
    return L;
}

static int HitTest(const Layout& L, int mx, int my) {
    for (auto& it : L.items)
        if (it.enabled && it.r.Contains((REAL)mx, (REAL)my)) return it.id;
    return ID_NONE;
}

// ---------------------------------------------------------------------------------------------------------------
// Drawing
// ---------------------------------------------------------------------------------------------------------------
static void RoundRect(GraphicsPath& p, const RectF& r, float rad) {
    float d = std::min(rad * 2, std::min(r.Width, r.Height));
    p.AddArc(r.X, r.Y, d, d, 180, 90);
    p.AddArc(r.X + r.Width - d, r.Y, d, d, 270, 90);
    p.AddArc(r.X + r.Width - d, r.Y + r.Height - d, d, d, 0, 90);
    p.AddArc(r.X, r.Y + r.Height - d, d, d, 90, 90);
    p.CloseFigure();
}

static void Text(Graphics& gr, const std::wstring& t, FontFamily* fam, int style, float px, const RectF& r, Color c,
                 StringAlignment align = StringAlignmentNear) {
    Font font(fam, px, style, UnitPixel);
    StringFormat fmt;
    fmt.SetAlignment(align);
    fmt.SetLineAlignment(StringAlignmentCenter);
    fmt.SetTrimming(StringTrimmingEllipsisCharacter);
    fmt.SetFormatFlags(StringFormatFlagsNoWrap);
    SolidBrush b(c);
    gr.DrawString(t.c_str(), -1, &font, r, &fmt, &b);
}

// White line icons, drawn in a 24x24 box at (x, y) of `size` client pixels.
static void DrawIcon(Graphics& gr, Icon icon, float x, float y, float size, Color c, float stroke = 1.9f) {
    GraphicsState st = gr.Save();
    gr.TranslateTransform(x, y);
    gr.ScaleTransform(size / 24.f, size / 24.f);
    Pen pen(c, stroke);
    pen.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
    pen.SetLineJoin(LineJoinRound);
    SolidBrush fill(c);
    switch (icon) {
    case ICON_PLAY: {
        PointF tri[] = {{4, 2}, {22, 12}, {4, 22}};
        GraphicsPath p; p.AddPolygon(tri, 3);
        gr.FillPath(&fill, &p);
        break;
    }
    case ICON_DOWNLOAD:
        gr.DrawLine(&pen, 12.f, 3.f, 12.f, 15.f);
        { PointF a[] = {{7, 10}, {12, 15}, {17, 10}}; gr.DrawLines(&pen, a, 3); }
        { PointF t[] = {{4, 16}, {4, 20}, {20, 20}, {20, 16}}; gr.DrawLines(&pen, t, 4); }
        break;
    case ICON_DISC:
        gr.DrawEllipse(&pen, 3.f, 3.f, 18.f, 18.f);
        gr.DrawEllipse(&pen, 9.5f, 9.5f, 5.f, 5.f);
        break;
    case ICON_FOLDER: {  // an open folder
        PointF back[] = {{3, 19}, {3, 5}, {9, 5}, {11, 7.5f}, {19, 7.5f}, {19, 10}};
        gr.DrawLines(&pen, back, 6);
        PointF front[] = {{3, 19}, {6.5f, 10}, {22, 10}, {18.5f, 19}, {3, 19}};
        gr.DrawLines(&pen, front, 5);
        break;
    }
    case ICON_DISCORD: {  // the Discord "controller": a rounded body, two feet, two eyes cut out
        GraphicsPath body;
        RoundRect(body, RectF(1.5f, 4, 21, 14), 6);
        gr.FillPath(&fill, &body);
        PointF l[] = {{2.5f, 13}, {8, 16}, {5, 20.5f}}, r[] = {{21.5f, 13}, {16, 16}, {19, 20.5f}};
        gr.FillPolygon(&fill, l, 3);
        gr.FillPolygon(&fill, r, 3);
        PointF top[] = {{5, 5}, {9, 3}, {10, 5}};
        PointF top2[] = {{19, 5}, {15, 3}, {14, 5}};
        gr.FillPolygon(&fill, top, 3);
        gr.FillPolygon(&fill, top2, 3);
        SolidBrush eye(Color(255, 0x18, 0x4F, 0x9E));
        gr.FillEllipse(&eye, 6.8f, 9.2f, 3.6f, 4.2f);
        gr.FillEllipse(&eye, 13.6f, 9.2f, 3.6f, 4.2f);
        break;
    }
    case ICON_REFRESH: {  // a circle open at the top right, arrow head at its end
        gr.DrawArc(&pen, 3.5f, 3.5f, 17.f, 17.f, -30.f, 300.f);  // clockwise from 330 deg to the top
        PointF head[] = {{11.5f, -0.2f}, {16.5f, 3.5f}, {11.5f, 7.2f}};
        gr.FillPolygon(&fill, head, 3);
        break;
    }
    case ICON_NOTES:
        { GraphicsPath p; RoundRect(p, RectF(5, 2.5f, 14, 19), 2); gr.DrawPath(&pen, &p); }
        gr.DrawLine(&pen, 8.5f, 8.f, 15.5f, 8.f);
        gr.DrawLine(&pen, 8.5f, 12.f, 15.5f, 12.f);
        gr.DrawLine(&pen, 8.5f, 16.f, 13.f, 16.f);
        break;
    case ICON_NET:  // two players
        gr.DrawEllipse(&pen, 4.f, 4.f, 6.f, 6.f);
        gr.DrawArc(&pen, 1.5f, 12.5f, 11.f, 14.f, 180.f, 180.f);
        gr.DrawEllipse(&pen, 14.f, 4.f, 6.f, 6.f);
        gr.DrawArc(&pen, 11.5f, 12.5f, 11.f, 14.f, 180.f, 180.f);
        break;
    case ICON_CANCEL:
        gr.DrawLine(&pen, 6.f, 6.f, 18.f, 18.f);
        gr.DrawLine(&pen, 18.f, 6.f, 6.f, 18.f);
        break;
    default: break;
    }
    gr.Restore(st);
}

static void DrawItem(Graphics& gr, const Item& it, float s, bool hover, bool down) {
    const RectF& r = it.r;
    Color fg = it.enabled ? kWhite : Color(150, 255, 255, 255);
    if (it.kind == PILL) {
        // pill, horizontal gradient #29B6F6 -> #2196F3; hover lighter, pressed darker
        GraphicsPath p; RoundRect(p, r, r.Height / 2);
        Color a(255, 0x29, 0xB6, 0xF6), b(255, 0x21, 0x96, 0xF3);
        if (!it.enabled)    { a = Color(130, 0x29, 0xB6, 0xF6); b = Color(130, 0x21, 0x96, 0xF3); }
        else if (down)      { a = Color(255, 0x03, 0x9B, 0xE5); b = Color(255, 0x1E, 0x88, 0xE5); }
        else if (hover)     { a = Color(255, 0x4F, 0xC3, 0xF7); b = Color(255, 0x42, 0xA5, 0xF5); }
        LinearGradientBrush br(PointF(r.X - 1, 0), PointF(r.X + r.Width + 1, 0), a, b);
        gr.FillPath(&br, &p);
        // icon + label, centred together
        float px = 37 * s, icon = 30 * s, gap = 22 * s;
        RectF tb;
        for (;;) {  // the largest size that leaves a margin of 40 on each side
            Font f(g.uiFamily, px, FontStyleBold, UnitPixel);
            gr.MeasureString(it.text.c_str(), -1, &f, PointF(0, 0), &tb);
            if (icon + gap + tb.Width <= r.Width - 80 * s || px <= 20 * s) break;
            px -= 1 * s;
        }
        float w = icon + gap + tb.Width, x = r.X + (r.Width - w) / 2;
        DrawIcon(gr, it.icon, x, r.Y + (r.Height - icon) / 2, icon, fg, 2.6f);
        Text(gr, it.text, g.uiFamily, FontStyleBold, px, RectF(x + icon + gap, r.Y, tb.Width + 4 * s, r.Height), fg);
        return;
    }
    // smaller pill and chips: dark blue at ~45%, thin lighter border
    GraphicsPath p; RoundRect(p, r, it.kind == PILL_SMALL ? r.Height / 2 : 11 * s);
    BYTE alpha = !it.enabled ? 70 : down ? 175 : hover ? 150 : 115;
    SolidBrush br(Color(alpha, 0x0D, 0x47, 0xA1));
    gr.FillPath(&br, &p);
    Pen border(Color(it.enabled ? (hover ? 150 : 90) : 50, 0xBB, 0xDE, 0xFB), 1.2f * s);
    gr.DrawPath(&border, &p);
    if (it.kind == PILL_SMALL) {
        float px = 22 * s, icon = 20 * s, gap = 16 * s;
        Font f(g.uiFamily, px, FontStyleBold, UnitPixel);
        RectF tb; gr.MeasureString(it.text.c_str(), -1, &f, PointF(0, 0), &tb);
        float w = icon + gap + tb.Width, x = r.X + (r.Width - w) / 2;
        DrawIcon(gr, it.icon, x, r.Y + (r.Height - icon) / 2, icon, fg, 2.4f);
        Text(gr, it.text, g.uiFamily, FontStyleBold, px, RectF(x + icon + gap, r.Y, tb.Width + 4 * s, r.Height), fg);
    } else {
        DrawIcon(gr, it.icon, r.X + 19 * s, r.Y + (r.Height - 24 * s) / 2, 24 * s, fg);
        Text(gr, it.text, g.uiFamily, FontStyleRegular, 14 * s, RectF(r.X + 56 * s, r.Y, r.Width - 56 * s, r.Height), fg);
    }
}

static void DrawProgress(Graphics& gr, const Layout& L) {
    float y = L.progressY;
    std::wstring name;
    {
        std::lock_guard<std::mutex> lock(g.mx);
        name = g.fileName;
    }
    Phase ph = (Phase)g.phase.load();
    uint64_t done = g.done, total = g.total;
    std::wstring label;
    bool sweep = ph == Phase::Extracting || total == 0;
    if (g.busy == Busy::Installer) {
        label = L"Installing the game from your disc image (a few minutes)";
        sweep = true;
    } else if (name.empty()) {
        label = L"Contacting GitHub...";
    } else if (ph == Phase::Extracting) {
        label = Fmt(L"Installing %s (%d/%d), do not close", name.c_str(), g.fileIndex.load(), g.fileCount.load());
    } else {
        DWORD ms = GetTickCount() - g.fileStartTick;
        double rate = ms > 500 ? done / (ms / 1000.0) : 0;
        label = Fmt(L"%s (%d/%d)", name.c_str(), g.fileIndex.load(), g.fileCount.load());
        if (total) label += Fmt(L"  %d%%  ", (int)(100.0 * done / total)) + FormatBytes(done) + L" / " + FormatBytes(total);
        if (rate > 0) label += Fmt(L"  %.1f MB/s", rate / 1e6);
    }
    Text(gr, label, g.uiFamily, FontStyleRegular, 13.5f * L.s, L.map(kX, y - 6, kPillW, 20), kLabel);
    // thin light-blue bar
    RectF bar = L.map(kX, y + 18, kPillW, 5);
    GraphicsPath track; RoundRect(track, bar, bar.Height / 2);
    SolidBrush tb(Color(70, 255, 255, 255));
    gr.FillPath(&tb, &track);
    Region clip(&track);
    gr.SetClip(&clip);
    SolidBrush fill(Color(255, 0x81, 0xD4, 0xFA));  // #81D4FA
    if (sweep) {
        // tar and the installer give no progress figure: a block sweeping across
        float t = (GetTickCount() % 1600) / 1600.f, w = bar.Width * 0.3f;
        gr.FillRectangle(&fill, bar.X - w + t * (bar.Width + w), bar.Y, w, bar.Height);
    } else {
        gr.FillRectangle(&fill, bar.X, bar.Y, (REAL)(bar.Width * std::min(1.0, (double)done / total)), bar.Height);
    }
    gr.ResetClip();
}

// Rebuilds the background for the client size: the image ("cover": fills, cropping if the aspect differs), a light
// blue tint, and the blue gradient over the left half that carries the column (static, so it is cached too).
static void RebuildBackground(HDC ref, int cw, int ch) {
    if (g.bgCache) DeleteObject(g.bgCache);
    if (g.backBuffer) DeleteObject(g.backBuffer);
    g.bgCache = CreateCompatibleBitmap(ref, cw, ch);
    g.backBuffer = CreateCompatibleBitmap(ref, cw, ch);
    g.cacheW = cw; g.cacheH = ch;
    HDC dc = CreateCompatibleDC(ref);
    HGDIOBJ old = SelectObject(dc, g.bgCache);
    {
        Graphics gr(dc);
        gr.Clear(Color(255, 0x15, 0x65, 0xC0));
        if (g.background) {
            float iw = (float)g.background->GetWidth(), ih = (float)g.background->GetHeight();
            float sc = std::max(cw / iw, ch / ih);
            float dw = iw * sc, dh = ih * sc;
            gr.SetInterpolationMode(InterpolationModeHighQualityBicubic);
            gr.SetPixelOffsetMode(PixelOffsetModeHighQuality);
            ImageAttributes ia;
            ia.SetWrapMode(WrapModeTileFlipXY);  // no dark seam on the edges
            gr.DrawImage(g.background, RectF((cw - dw) / 2, (ch - dh) / 2, dw, dh), 0, 0, iw, ih, UnitPixel, &ia);
        }
        SolidBrush tint(Color(56, 0x15, 0x65, 0xC0));
        gr.FillRectangle(&tint, 0, 0, cw, ch);
        // #1565C0 at ~85% on the left edge, fading out by ~58% of the width (eased: holds, then falls off)
        float end = cw * 0.58f;
        LinearGradientBrush grad(PointF(-1, 0), PointF(end, 0), Color(222, 0x15, 0x65, 0xC0), Color(0, 0x15, 0x65, 0xC0));
        REAL factors[] = {0.f, 0.06f, 0.3f, 0.72f, 1.f}, pos[] = {0.f, 0.3f, 0.6f, 0.85f, 1.f};
        grad.SetBlend(factors, pos, 5);
        gr.FillRectangle(&grad, 0.f, 0.f, end, (REAL)ch);
    }
    SelectObject(dc, old);
    DeleteDC(dc);
}

static void Paint(HWND hwnd) {
    PAINTSTRUCT ps;
    HDC hdc = BeginPaint(hwnd, &ps);
    RECT rc; GetClientRect(hwnd, &rc);
    int cw = std::max(1L, rc.right), ch = std::max(1L, rc.bottom);
    if (cw != g.cacheW || ch != g.cacheH || !g.bgCache) RebuildBackground(hdc, cw, ch);

    HDC mem = CreateCompatibleDC(hdc);
    HGDIOBJ oldBack = SelectObject(mem, g.backBuffer);
    HDC bgdc = CreateCompatibleDC(hdc);
    HGDIOBJ oldBg = SelectObject(bgdc, g.bgCache);
    BitBlt(mem, 0, 0, cw, ch, bgdc, 0, 0, SRCCOPY);
    SelectObject(bgdc, oldBg);
    DeleteDC(bgdc);
    {
        Graphics gr(mem);
        gr.SetSmoothingMode(SmoothingModeHighQuality);
        gr.SetPixelOffsetMode(PixelOffsetModeHighQuality);
        // plain antialiasing (no grid fitting): smooth, full-weight glyphs at every scale
        gr.SetTextRenderingHint(TextRenderingHintAntiAlias);
        Layout L = BuildLayout(cw, ch);
        float s = L.s;

        Text(gr, L"INSTALLED VERSION", g.semiFamily, FontStyleRegular, 17 * s, L.map(kX, 328, kPillW, 24), kLabel);
        std::wstring ver = g.installed.empty() ? L"unknown version" : g.installed;
        Text(gr, ver, g.uiFamily, FontStyleBold, 37 * s, L.map(kX - 2, 354, 700, 48), kWhite);
        SolidBrush dot(L.dot);
        gr.FillEllipse(&dot, L.map(kX + 2, 416, 12, 12));
        if (L.statusLines == 1) {
            Text(gr, L.status, g.uiFamily, FontStyleRegular, 16.7f * s, L.map(kX + 26, 410, 640, 24), L.text);
        } else {
            Font f(g.uiFamily, 16.7f * s, FontStyleRegular, UnitPixel);
            StringFormat fmt;
            fmt.SetTrimming(StringTrimmingEllipsisWord);
            SolidBrush b(L.text);
            RectF r = L.map(kX + 26, 410 + 1, 600, 44);
            gr.DrawString(L.status.c_str(), -1, &f, r, &fmt, &b);
        }

        if (L.progress) DrawProgress(gr, L);
        for (auto& it : L.items)
            DrawItem(gr, it, s, g.hover == it.id, g.pressed == it.id && g.hover == it.id);
    }
    BitBlt(hdc, 0, 0, cw, ch, mem, 0, 0, SRCCOPY);
    SelectObject(mem, oldBack);
    DeleteDC(mem);
    EndPaint(hwnd, &ps);
}

static Layout CurrentLayout() {
    RECT rc; GetClientRect(g.hwnd, &rc);
    return BuildLayout(std::max(1L, rc.right), std::max(1L, rc.bottom));
}

// MULTIPLAYER -------------------------------------------------------------------------------------------------------
static void HostGame() {
    std::wstring why;
    if (!g.hostOpt.testSource && !NetProxyInstall(&why) &&
        MessageBoxW(g.hwnd,
                    (L"The controller proxy for the friends cannot be used: " + why +
                     L". The players will see the game, but their controllers will not reach it. Extract the programme "
                     L"zip again to get the file.\n\nHost anyway?").c_str(),
                    L"REPAIN multiplayer", MB_YESNO | MB_ICONWARNING) != IDYES)
        return;
    std::wstring err;
    if (!netplay::StartHost(g.hwnd, g.net, P.proxyDll, g.hostOpt, err)) {
        Log(L"netplay: cannot host: %s", err.c_str());
        NetProxyRemove();
        if (!g.hostOpt.testSource) MessageBoxW(g.hwnd, err.c_str(), L"REPAIN multiplayer", MB_OK | MB_ICONERROR);
        else PostQuitMessage(4);
        return;
    }
    g.hosting = true;
    if (g.hostOpt.testSource) { InvalidateRect(g.hwnd, nullptr, FALSE); return; }  // tests: no game
    std::wstring code = netplay::HostCode();
    if (!code.empty()) {
        // the friends need the code before the game takes the screen: show it, and put it on the clipboard
        bool copied = false;
        if (OpenClipboard(g.hwnd)) {
            EmptyClipboard();
            size_t bytes = (code.size() + 1) * sizeof(wchar_t);
            HGLOBAL mem = GlobalAlloc(GMEM_MOVEABLE, bytes);
            if (mem) {
                memcpy(GlobalLock(mem), code.c_str(), bytes);
                GlobalUnlock(mem);
                copied = SetClipboardData(CF_UNICODETEXT, mem) != nullptr;
                if (!copied) GlobalFree(mem);
            }
            CloseClipboard();
        }
        std::wstring msg = L"Your join code:\n\n        " + code + L"\n\n" +
                           (copied ? L"It is on the clipboard: paste it to your friends (Discord, a message...).\n"
                                   : L"Send it to your friends (Discord, a message...).\n") +
                           L"They open MULTIPLAYER in their launcher, type the code and press Join with code.\n\n"
                           L"The launcher's status line shows the code while you host. Press OK to start PAIN.";
        if (!g.hostArg) MessageBoxW(g.hwnd, msg.c_str(), L"REPAIN multiplayer", MB_OK | MB_ICONINFORMATION);
        // the code is not written to the log: players post their log when they ask for help
    }
    Play();
    if (g.busy != Busy::Game) { netplay::StopHost(); g.hosting = false; NetProxyRemove(); }
}

static void JoinGame() {
    std::wstring err;
    if (!g.noShaders) g.joinOpt.shaders = g.net.shaders;
    if (g.joinOpt.shaderDir.empty()) g.joinOpt.shaderDir = P.root + L"\\shaders";  // chain.txt, .hlsl (present.h)
    if (!netplay::StartJoin(g.hwnd, g.net.joinAddress, g.net.joinPort, g.joinOpt, err)) {
        g.joinOpt.code.clear();
        Log(L"netplay: cannot join: %s", err.c_str());
        if (!g.joinOpt.bot) MessageBoxW(g.hwnd, err.c_str(), L"REPAIN multiplayer", MB_OK | MB_ICONERROR);
        if (!g.joinArg.empty()) {   // a join window from the command line (REPAIN-Join.exe too): nothing else to do
            g.exitCode = 1;
            DestroyWindow(g.hwnd);
        }
        return;
    }
    g.busy = Busy::Joined;
    if (g.joinArg.empty()) ShowWindow(g.hwnd, SW_MINIMIZE);  // from the command line the launcher stays hidden
}

static void Multiplayer() {
    if (g.busy != Busy::None) return;
    std::wstring blocked;
    if (!g.discOk || !g.dataOk)
        blocked = L"To host, install the game first (INSTALL GAME and DOWNLOAD GAME DATA). To join, you do not need the game.";
    else if (!FileExists(P.playCmd))
        blocked = L"PlayPain760.cmd is missing: extract REPAIN-760-1-programme.zip again to host.";
    else if (!FileExists(P.gameExe))
        blocked = L"To host, this folder needs the built game (port\\build760\\PainRecomp.exe): use the folder you "
                  L"extracted REPAIN-760-1-programme.zip to. To join, you do not need the game.";
    netplay::Settings s = g.net;
    int r = netplay::ShowDialog(g.hwnd, s, blocked);
    if (!r) return;
    g.net = s;
    netplay::SaveSettings(P.stateFile, g.net);
    if (r == 1) HostGame();
    else {
        g.joinOpt.code = r == 3 ? g.net.joinCode : std::wstring();
        JoinGame();
    }
    InvalidateRect(g.hwnd, nullptr, FALSE);
}

static void NetLog(const wchar_t* line) { Log(L"%s", line); }

static void Activate(int id) {
    switch (id) {
    case ID_PLAY: Play(); break;
    case ID_MULTI: Multiplayer(); break;
    case ID_UPDATE: StartUpdate(); break;
    case ID_CANCEL: g.cancel = true; break;
    case ID_INSTALL: InstallGame(); break;
    case ID_DATA: StartUpdate(true); break;
    case ID_LOGS:
        CreateDirectoryW(P.work.c_str(), nullptr);
        ShellExecuteW(g.hwnd, L"open", P.work.c_str(), nullptr, nullptr, SW_SHOWNORMAL);
        break;
    case ID_DISCORD: OpenUrl(g.discord); break;
    case ID_NOTES: {
        std::wstring u;
        { std::lock_guard<std::mutex> lock(g.mx); u = Widen(g.latest.htmlUrl); }
        OpenUrl(u);
        break;
    }
    case ID_RETRY: StartCheck(); break;
    }
    InvalidateRect(g.hwnd, nullptr, FALSE);
}

// ---------------------------------------------------------------------------------------------------------------
// Window
// ---------------------------------------------------------------------------------------------------------------
// Frame size around the client area, from the current window.
static SIZE FrameExtra(HWND h) {
    RECT wr, cr;
    GetWindowRect(h, &wr); GetClientRect(h, &cr);
    return {(wr.right - wr.left) - cr.right, (wr.bottom - wr.top) - cr.bottom};
}

static LRESULT CALLBACK WndProc(HWND h, UINT msg, WPARAM wp, LPARAM lp) {
    switch (msg) {
    case WM_PAINT: Paint(h); return 0;
    case WM_ERASEBKGND: return 1;
    case WM_SIZE: InvalidateRect(h, nullptr, FALSE); return 0;

    case WM_SIZING: {  // keep 16:9 while the user drags a border
        RECT* r = (RECT*)lp;
        SIZE fx = FrameExtra(h);
        int cw = (r->right - r->left) - fx.cx, chh = (r->bottom - r->top) - fx.cy;
        switch (wp) {
        case WMSZ_TOP: case WMSZ_BOTTOM: r->right = r->left + chh * 16 / 9 + fx.cx; break;
        case WMSZ_TOPLEFT: case WMSZ_TOPRIGHT: r->top = r->bottom - cw * 9 / 16 - fx.cy; break;
        default: r->bottom = r->top + cw * 9 / 16 + fx.cy; break;  // left, right, bottom corners
        }
        return TRUE;
    }
    case WM_GETMINMAXINFO: {
        MINMAXINFO* mm = (MINMAXINFO*)lp;
        UINT dpi = GetDpiForWindow(h);
        mm->ptMinTrackSize.x = MulDiv(640, dpi ? dpi : 96, 96);
        mm->ptMinTrackSize.y = MulDiv(360, dpi ? dpi : 96, 96);
        return 0;
    }
    case WM_DPICHANGED: {
        RECT* r = (RECT*)lp;
        SetWindowPos(h, nullptr, r->left, r->top, r->right - r->left, r->bottom - r->top, SWP_NOZORDER | SWP_NOACTIVATE);
        return 0;
    }

    case WM_MOUSEMOVE: {
        if (!g.tracking) {
            TRACKMOUSEEVENT t = {sizeof(t), TME_LEAVE, h, 0};
            TrackMouseEvent(&t);
            g.tracking = true;
        }
        int id = HitTest(CurrentLayout(), (short)LOWORD(lp), (short)HIWORD(lp));
        if (id != g.hover) { g.hover = id; InvalidateRect(h, nullptr, FALSE); }
        return 0;
    }
    case WM_MOUSELEAVE:
        g.tracking = false;
        if (g.hover) { g.hover = 0; InvalidateRect(h, nullptr, FALSE); }
        return 0;
    case WM_SETCURSOR:
        if (LOWORD(lp) == HTCLIENT) {
            SetCursor(LoadCursor(nullptr, g.hover ? IDC_HAND : IDC_ARROW));
            return TRUE;
        }
        break;
    case WM_LBUTTONDOWN:
        g.pressed = HitTest(CurrentLayout(), (short)LOWORD(lp), (short)HIWORD(lp));
        if (g.pressed) { SetCapture(h); InvalidateRect(h, nullptr, FALSE); }
        return 0;
    case WM_LBUTTONUP: {
        int was = g.pressed;
        g.pressed = 0;
        if (GetCapture() == h) ReleaseCapture();
        int id = HitTest(CurrentLayout(), (short)LOWORD(lp), (short)HIWORD(lp));
        InvalidateRect(h, nullptr, FALSE);
        if (was && was == id) Activate(id);
        return 0;
    }
    case WM_KEYDOWN:
        if (wp == VK_RETURN) Activate(ID_PLAY);
        return 0;

    case WM_TIMER:
        if (wp == TIMER_PROGRESS) InvalidateRect(h, nullptr, FALSE);
        if (wp == 77) { KillTimer(h, 77); PostMessageW(h, WM_CLOSE, 0, 0); }  // --exit-after
        return 0;

    case WM_APP_CHECK_DONE: {
        Check c;
        {
            std::lock_guard<std::mutex> lock(g.mx);
            c = g.check;
            // first launcher start on an up-to-date install: remember the data zip's size, so the next UPDATE
            // does not fetch 1.3 GB that did not change
            if (c == Check::UpToDate && g.latest.update.found && StateUpdateZipSize() < 0 && DirExists(P.update760Usrdir))
                SaveState(Widen(g.latest.tag), g.latest.update.size);
        }
        InvalidateRect(h, nullptr, FALSE);
        if (g.autoUpdate && g.busy == Busy::None) {
            if (!g.dataOk) StartUpdate(true);  // first the missing game data, as the pill order says
            else if (c == Check::Available) StartUpdate();
            else if (g.quitWhenDone) PostQuitMessage(c == Check::UpToDate ? 2 : 3);
        }
        return 0;
    }
    case WM_APP_UPDATE_DONE: {
        KillTimer(h, TIMER_PROGRESS);
        if (g.updateThread) { WaitForSingleObject(g.updateThread, 5000); CloseHandle(g.updateThread); g.updateThread = nullptr; }
        g.busy = Busy::None;
        g.phase = (int)Phase::Idle;
        RefreshLocal();
        {
            std::lock_guard<std::mutex> lock(g.mx);
            if (wp == 1) { g.check = Check::UpToDate; g.downloadBytes = 0; }  // UPDATE done (2: the game data)
            if (wp == 2 && g.check == Check::Available)  // the data zip is no longer part of the update
                g.downloadBytes = std::max<int64_t>(0, g.latest.programme.size);
        }
        InvalidateRect(h, nullptr, FALSE);
        if (g.quitWhenDone) PostQuitMessage(wp ? 0 : 1);
        return 0;
    }
    case WM_APP_PROCESS_EXIT: {
        Busy kind = (Busy)wp;
        Log(L"%s exited with code %ld", kind == Busy::Game ? L"PlayPain760.cmd" : L"install_pain.ps1", (long)lp);
        g.busy = Busy::None;
        RefreshLocal();
        if (kind == Busy::Game && g.hosting) {  // the game ended: the session ends with it
            netplay::StopHost();
            g.hosting = false;
        }
        if (kind == Busy::Game) NetProxyRemove();   // single player never loads the proxy
        if (kind == Busy::Game) {
            ShowWindow(h, SW_RESTORE);
            SetForegroundWindow(h);
        } else if (kind == Busy::Installer) {
            KillTimer(h, TIMER_PROGRESS);
            bool ok = lp == 0 && g.discOk;
            {
                std::lock_guard<std::mutex> lock(g.mx);
                g.resultOk = ok;
                g.resultMsg = ok ? L"Game installed"
                                 : !g.installerError.empty() ? g.installerError
                                 : Fmt(L"ERROR: the installer failed (code %ld, see work\\launcher.log)", (long)lp);
            }
            if (g.quitWhenDone && !g.installFrom.empty()) PostQuitMessage(ok ? 0 : 1);
        }
        InvalidateRect(h, nullptr, FALSE);
        return 0;
    }

    case netplay::WM_NET_CHANGED:
        InvalidateRect(h, nullptr, FALSE);
        return 0;
    case netplay::WM_NET_JOIN_CLOSED:
        netplay::CloseJoin();
        if (g.busy == Busy::Joined) g.busy = Busy::None;
        if (!g.joinArg.empty()) {  // started as a join window (--join): it was the whole job
            DestroyWindow(h);
            return 0;
        }
        ShowWindow(h, SW_RESTORE);
        SetForegroundWindow(h);
        InvalidateRect(h, nullptr, FALSE);
        return 0;

    case WM_CLOSE:
        if (g.hosting && !g.hostOpt.testSource && MessageBoxW(h, L"You are hosting: closing the launcher disconnects the other players (PAIN keeps "
                                        L"running for you). Quit?", L"REPAIN", MB_YESNO | MB_ICONQUESTION) != IDYES)
            return 0;
        if (g.busy == Busy::Installer) {  // the hidden installer would go on alone, mounted image included
            MessageBoxW(h, L"The game is being installed: please wait until it finishes.", L"REPAIN", MB_OK | MB_ICONINFORMATION);
            return 0;
        }
        if (g.busy == Busy::Updating) {
            if (g.phase == (int)Phase::Extracting) {
                MessageBoxW(h, L"The files are being installed: please wait a moment.", L"REPAIN", MB_OK | MB_ICONINFORMATION);
                return 0;
            }
            if (MessageBoxW(h, L"A download is running. Cancel it and quit?", L"REPAIN", MB_YESNO | MB_ICONQUESTION) != IDYES)
                return 0;
            g.cancel = true;
            if (g.updateThread) WaitForSingleObject(g.updateThread, 3000);
        }
        if (g.hosting) { netplay::StopHost(); g.hosting = false; }
        if (netplay::Joined()) netplay::CloseJoin();
        DestroyWindow(h);
        return 0;
    case WM_ENDSESSION:
        // Windows logs off or shuts down: end the session now (the router's UPnP mapping is removed)
        if (wp && g.hosting) {
            netplay::StopHost();
            g.hosting = false;
            netplay::WaitHostStopped(4000);
        }
        return 0;
    case WM_DESTROY:
        PostQuitMessage(g.exitCode);
        return 0;
    }
    return DefWindowProcW(h, msg, wp, lp);
}

// Loads the embedded background PNG into a GDI+ bitmap (the stream must outlive it: GDI+ decodes lazily).
static void LoadBackground(HINSTANCE inst) {
    HRSRC res = FindResourceW(inst, MAKEINTRESOURCEW(IDR_BACKGROUND), MAKEINTRESOURCEW(10) /* RT_RCDATA */);
    if (!res) return;
    HGLOBAL data = LoadResource(inst, res);
    DWORD size = SizeofResource(inst, res);
    g.backgroundStream = SHCreateMemStream((const BYTE*)LockResource(data), size);
    if (!g.backgroundStream) return;
    g.background = Bitmap::FromStream(g.backgroundStream);
    if (g.background && g.background->GetLastStatus() != Ok) { delete g.background; g.background = nullptr; }
}

static FontFamily* PickFamily(std::initializer_list<const wchar_t*> names) {
    for (const wchar_t* n : names) {
        auto* f = new FontFamily(n);
        if (f->IsAvailable()) return f;
        delete f;
    }
    return FontFamily::GenericSansSerif()->Clone();
}

int WINAPI wWinMain(HINSTANCE inst, HINSTANCE, PWSTR, int show) {
    // command line: --root <dir>, --auto-update, --install-from <image>, --quit-when-done, MULTIPLAYER (see below)
    std::wstring rootOverride;
    int portArg = 0;
    bool noOnline = false;
    bool openDialog = false;
    int argc = 0;
    wchar_t** argv = CommandLineToArgvW(GetCommandLineW(), &argc);
    for (int i = 1; i < argc; ++i) {
        std::wstring a = argv[i];
        if (a == L"--root" && i + 1 < argc) rootOverride = argv[++i];
        else if (a == L"--auto-update") g.autoUpdate = true;
        else if (a == L"--install-from" && i + 1 < argc) g.installFrom = argv[++i];
        else if (a == L"--quit-when-done") g.quitWhenDone = true;
        else if (a == L"--host") g.hostArg = true;                         // MULTIPLAYER host with the saved settings
        else if (a == L"--join" && i + 1 < argc) g.joinArg = argv[++i];     // MULTIPLAYER join <address[:port]>
        else if (a == L"--join-code" && i + 1 < argc) { g.joinOpt.code = argv[++i]; g.joinArg = L"code"; }  // ... or a code
        else if (a == L"--no-online") noOnline = true;                       // host without a join code
        // MULTIPLAYER tests and several players on one PC (launcher\test\nettest.cpp, launcher\README.md)
        else if (a == L"--port" && i + 1 < argc) portArg = _wtoi(argv[++i]);
        else if (a == L"--test-source") g.hostOpt.testSource = true;
        else if (a == L"--hide-host-pads") g.hostOpt.hideHostPads = true;
        else if (a == L"--net-status" && i + 1 < argc) g.hostOpt.statusFile = argv[++i];
        else if (a == L"--bot" && i + 1 < argc) g.joinOpt.bot = _wtoi(argv[++i]);
        else if (a == L"--pad" && i + 1 < argc) g.joinOpt.pad = _wtoi(argv[++i]) - 1;  // controller 1..4
        else if (a == L"--report" && i + 1 < argc) g.joinOpt.reportFile = argv[++i];
        else if (a == L"--no-sound") g.joinOpt.sound = false;
        else if (a == L"--bot-slow" && i + 1 < argc) g.joinOpt.slowMs = _wtoi(argv[++i]);
        else if (a == L"--no-shaders") { g.noShaders = true; g.joinOpt.shaders = false; }
        else if (a == L"--shaders-dir" && i + 1 < argc) g.joinOpt.shaderDir = argv[++i];
        else if (a == L"--place" && i + 1 < argc) {  // x,y,width,height of the join window
            int v[4] = {0, 0, 0, 0};
            if (swscanf(argv[++i], L"%d,%d,%d,%d", &v[0], &v[1], &v[2], &v[3]) == 4)
                g.joinOpt.place = RECT{v[0], v[1], v[0] + v[2], v[1] + v[3]};
        }
        else if (a == L"--exit-after" && i + 1 < argc) g.exitAfter = _wtof(argv[++i]);
        else if (a == L"--offline") g.offline = true;
        else if (a == L"--multi-instance") g.multiInstance = true;
        else if (a == L"--multiplayer-dialog") openDialog = true;  // tests: open the MULTIPLAYER dialog
    }
    if (!g.joinArg.empty() || g.hostOpt.testSource) g.multiInstance = true;
    if (g.joinOpt.bot) g.joinOpt.exitAfter = g.exitAfter;
    LocalFree(argv);

    InitPaths(rootOverride);
    CreateDirectoryW(P.work.c_str(), nullptr);
    LoadConfig();
    RefreshLocal();
    netplay::SetLog(NetLog);
    netplay::LoadSettings(P.stateFile, g.net);
    if (portArg > 0 && portArg < 65536) g.net.port = g.net.joinPort = (uint16_t)portArg;
    if (noOnline) g.net.online = false;
#ifdef REPAIN_JOIN_APP
    // REPAIN-Join.exe: only joins a friend's game. No game files, no update check, no launcher window: the
    // MULTIPLAYER dialog (Host off), then the join window; closing the join window closes the program.
    g.offline = true;
    g.multiInstance = true;
    if (g.joinArg.empty()) {
        netplay::Settings s = g.net;
        int r = netplay::ShowDialog(nullptr, s, L"This is REPAIN-Join: it only joins a friend's game. To host, use "
                                                L"REPAIN.exe in the game folder.");
        if (r != 2 && r != 3) return 0;
        g.net = s;
        netplay::SaveSettings(P.stateFile, g.net);
        if (r == 3) {
            g.joinOpt.code = g.net.joinCode;
            g.joinArg = L"code";
        } else {
            g.joinArg = g.net.joinAddress + L":" + std::to_wstring(g.net.joinPort);
        }
    }
#endif

    // one launcher at a time: a second start brings the first one forward (join windows and test hosts excepted)
    HANDLE single = g.multiInstance ? nullptr : CreateMutexW(nullptr, TRUE, L"Local\\REPAIN-Launcher");
    if (single && GetLastError() == ERROR_ALREADY_EXISTS) {
        if (HWND other = FindWindowW(kClassName, nullptr)) {
            ShowWindow(other, SW_RESTORE);
            SetForegroundWindow(other);
        }
        return 0;
    }

    Log(L"launcher started: root %s, installed %s, repo %s", P.root.c_str(),
        g.installed.empty() ? L"(no version.txt)" : g.installed.c_str(), g.repo.c_str());
    CleanupLeftovers();
#ifndef REPAIN_JOIN_APP
    if (!g.multiInstance) NetProxyRemove();   // left by a host session the launcher did not see end (closed, killed)
#endif

    GdiplusStartupInput gsi;
    ULONG_PTR gdiToken = 0;
    GdiplusStartup(&gdiToken, &gsi, nullptr);
    LoadBackground(inst);
    g.uiFamily = PickFamily({L"Segoe UI", L"Tahoma", L"Arial"});
    g.semiFamily = PickFamily({L"Segoe UI Semibold", L"Segoe UI", L"Tahoma"});

    WNDCLASSEXW wc = {sizeof(wc)};
    wc.style = CS_HREDRAW | CS_VREDRAW;
    wc.lpfnWndProc = WndProc;
    wc.hInstance = inst;
    wc.hIcon = LoadIconW(inst, MAKEINTRESOURCEW(IDI_REPAIN));
    wc.hIconSm = (HICON)LoadImageW(inst, MAKEINTRESOURCEW(IDI_REPAIN), IMAGE_ICON, GetSystemMetrics(SM_CXSMICON),
                                   GetSystemMetrics(SM_CYSMICON), 0);
    wc.hCursor = LoadCursor(nullptr, IDC_ARROW);
    wc.lpszClassName = kClassName;
    RegisterClassExW(&wc);

    // 1280x720 client at 100% scaling, scaled with the monitor's DPI and kept inside its work area
    DWORD style = WS_OVERLAPPEDWINDOW;
    POINT origin = {0, 0};
    HMONITOR mon = MonitorFromPoint(origin, MONITOR_DEFAULTTOPRIMARY);
    MONITORINFO mi = {sizeof(mi)};
    GetMonitorInfoW(mon, &mi);
    UINT dpi = GetDpiForSystem();
    int cw = MulDiv(1280, dpi, 96), chh = MulDiv(720, dpi, 96);
    int maxW = (mi.rcWork.right - mi.rcWork.left) * 92 / 100, maxH = (mi.rcWork.bottom - mi.rcWork.top) * 88 / 100;
    if (cw > maxW) { cw = maxW; chh = cw * 9 / 16; }
    if (chh > maxH) { chh = maxH; cw = chh * 16 / 9; }
    RECT wr = {0, 0, cw, chh};
    AdjustWindowRectExForDpi(&wr, style, FALSE, 0, dpi);
    int ww = wr.right - wr.left, wh = wr.bottom - wr.top;
    int x = mi.rcWork.left + ((mi.rcWork.right - mi.rcWork.left) - ww) / 2;
    int y = mi.rcWork.top + ((mi.rcWork.bottom - mi.rcWork.top) - wh) / 2;
    g.hwnd = CreateWindowExW(0, kClassName, L"RE:PAIN", style, x, y, ww, wh, nullptr, nullptr, inst, nullptr);
    if (!g.hwnd) return 1;
    if (g.joinArg.empty()) {  // a join window from the command line has no launcher window
        ShowWindow(g.hwnd, show);
        UpdateWindow(g.hwnd);
    }
    if (g.exitAfter > 0 && !g.joinOpt.bot) SetTimer(g.hwnd, 77, (UINT)(g.exitAfter * 1000.0), nullptr);

    if (!g.offline && g.joinArg.empty() && !g.hostOpt.testSource) StartCheck();
    else {  // --offline, join windows, test hosts: no update check
        g.check = Check::Failed;
        g.checkError = L"off for this run";
        InvalidateRect(g.hwnd, nullptr, FALSE);
    }
    if (!g.installFrom.empty()) StartInstall(g.installFrom);  // tests: INSTALL GAME without the file dialog
    if (!g.joinArg.empty()) {
        std::wstring a = g.joinArg;
        size_t c = a.rfind(L':');
        if (c != std::wstring::npos && a.find(L':') == c && c + 1 < a.size()) {
            int p = _wtoi(a.c_str() + c + 1);
            if (p > 0 && p < 65536) { g.net.joinPort = (uint16_t)p; a.resize(c); }
        }
        if (g.joinOpt.code.empty()) g.net.joinAddress = a;
        JoinGame();
    } else if (g.hostArg && (g.hostOpt.testSource || (g.discOk && g.dataOk))) {
        HostGame();
    } else if (openDialog) {
        Multiplayer();
    }

    MSG m;
    while (GetMessageW(&m, nullptr, 0, 0) > 0) {
        TranslateMessage(&m);
        DispatchMessageW(&m);
    }
    int code = (int)m.wParam;
    if (g.updateThread) WaitForSingleObject(g.updateThread, 3000);
    // a session closing (StopHost runs on its own thread): let it say goodbye and remove the UPnP mapping
    if (!netplay::WaitHostStopped(8000)) Log(L"netplay: the session was still closing when the launcher quit");
    Log(L"launcher closed (%d)", code);

    if (g.bgCache) DeleteObject(g.bgCache);
    if (g.backBuffer) DeleteObject(g.backBuffer);
    delete g.background;
    if (g.backgroundStream) g.backgroundStream->Release();
    delete g.uiFamily;
    delete g.semiFamily;
    GdiplusShutdown(gdiToken);
    if (single) CloseHandle(single);
    return code;
}
