// netplay.cpp -- MULTIPLAYER: host and join (see netplay.h).
//
// Protocol (a reliable stream: TCP with Nagle off, or KCP over UDP for join codes; little-endian), version 3:
//   client -> host   "RPNJ" u32 version u32 capabilities (bit 0: can decode H.264)
//   host -> client   "RPNH" u32 version u32 slot+1 (0 = refused) u32 reason (0 ok, 1 full, 2 other version)
//   then messages:   u8 type, u32 length, payload
//     host -> client   FRAME  u32 number, JPEG bytes          (only the newest: a slow link gets fewer frames)
//                      VIDEO  u32 number, u8 flags (1 = key frame), u8 0, u16 width, u16 height, H.264 Annex B
//                                                             (players who can decode it; each player has its own
//                                                             encoder, which only gets the pictures that are sent)
//                      AUDIO  u32 rate, u16 channels, u16 0, s16 PCM
//                      RUMBLE u16 left, u16 right             (what the game asked for this player's controller)
//                      INFO   i32 controller number (2..4, 0 = not yet), i32 players
//                      BYE    UTF-8 reason
//                      PONG   u64 (the client's PING, echoed)
//     client -> host   PAD    XINPUT_GAMEPAD (12 bytes), on change and at least every 100 ms
//                      PING   u64 client time, every second
//                      VIDEO_FAIL                              (this player's H.264 decoder failed: send JPEG)
//                      KEY                                     (send a key frame: the decoder lost its place)
// A host that hears nothing from a player for 6 s drops them; so does a player that gets nothing for 6 s.
#ifndef NOMINMAX
#define NOMINMAX
#endif
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <winsock2.h>
#include <ws2tcpip.h>
#include <windows.h>
#include <audioclient.h>
#include <commctrl.h>
#include <mmdeviceapi.h>
#include <mmsystem.h>
#include <psapi.h>
#include <wincodec.h>
#include <xinput.h>

#include <algorithm>
#include <atomic>
#include <chrono>
#include <condition_variable>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <deque>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

#include "netplay.h"
#include "netshared.h"
#include "p2p.h"
#include "present.h"
#include "video.h"

#ifndef PW_RENDERFULLCONTENT
#define PW_RENDERFULLCONTENT 0x00000002
#endif

namespace netplay {

// ---------------------------------------------------------------------------------------------------------------
// Small helpers
// ---------------------------------------------------------------------------------------------------------------
static const uint32_t kVersion = 3;
static const uint32_t kCapH264 = 1;
enum : uint8_t {
    MSG_FRAME = 1, MSG_AUDIO = 2, MSG_RUMBLE = 3, MSG_INFO = 4, MSG_BYE = 5, MSG_PONG = 6, MSG_VIDEO = 7,
    MSG_PAD = 0x10, MSG_PING = 0x11, MSG_VIDEO_FAIL = 0x12, MSG_KEY = 0x13,
};
static const uint32_t kMaxMsg = 8u << 20;
static const int kSocketTimeoutMs = 6000;
static const int kAudioRate = 48000, kAudioChannels = 2;

static LogFn gLog = nullptr;
void SetLog(LogFn fn) { gLog = fn; p2p::SetLog(fn); }
static void Log(const wchar_t* fmt, ...) {
    if (!gLog) return;
    wchar_t buf[1024];
    va_list ap;
    va_start(ap, fmt);
    _vsnwprintf(buf, 1023, fmt, ap);
    va_end(ap);
    buf[1023] = 0;
    gLog(buf);
}

static std::wstring W(const std::string& s) {
    if (s.empty()) return std::wstring();
    int n = MultiByteToWideChar(CP_UTF8, 0, s.data(), (int)s.size(), nullptr, 0);
    std::wstring w(n, L'\0');
    MultiByteToWideChar(CP_UTF8, 0, s.data(), (int)s.size(), &w[0], n);
    return w;
}
static std::string U8(const std::wstring& w) {
    if (w.empty()) return std::string();
    int n = WideCharToMultiByte(CP_UTF8, 0, w.data(), (int)w.size(), nullptr, 0, nullptr, nullptr);
    std::string s(n, '\0');
    WideCharToMultiByte(CP_UTF8, 0, w.data(), (int)w.size(), &s[0], n, nullptr, nullptr);
    return s;
}

// Writes `text` to `path` through a temporary file, so a reader never sees half a file.
static void WriteFileAtomic(const std::wstring& path, const std::string& text) {
    if (path.empty()) return;
    std::wstring tmp = path + L".tmp";
    HANDLE f = CreateFileW(tmp.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, nullptr);
    if (f == INVALID_HANDLE_VALUE) return;
    DWORD w = 0;
    WriteFile(f, text.data(), (DWORD)text.size(), &w, nullptr);
    CloseHandle(f);
    MoveFileExW(tmp.c_str(), path.c_str(), MOVEFILE_REPLACE_EXISTING);
}
static std::string JsonStr(const std::string& s) {
    std::string o = "\"";
    for (char c : s) {
        if (c == '"' || c == '\\') { o += '\\'; o += c; }
        else if ((unsigned char)c < 0x20) o += ' ';
        else o += c;
    }
    return o + "\"";
}

static double NowS() {
    using namespace std::chrono;
    return duration<double>(steady_clock::now().time_since_epoch()).count();
}

static bool WsaInit() {
    static std::once_flag once;
    static bool ok = false;
    std::call_once(once, [] { WSADATA w; ok = WSAStartup(MAKEWORD(2, 2), &w) == 0; });
    return ok;
}

// The protocol runs on a p2p::Stream: a TCP socket (join by address) or KCP over UDP (join by code, p2p.h).
static bool SendAll(p2p::Stream* s, const void* p, size_t n) { return s && s->Send(p, n); }
static bool RecvAll(p2p::Stream* s, void* p, size_t n) { return s && s->Recv(p, n); }
static std::vector<uint8_t> MakeMsg(uint8_t type, const void* a, uint32_t na, const void* b = nullptr, uint32_t nb = 0) {
    std::vector<uint8_t> m(5 + (size_t)na + nb);
    m[0] = type;
    uint32_t len = na + nb;
    memcpy(&m[1], &len, 4);
    if (na) memcpy(&m[5], a, na);
    if (nb) memcpy(&m[5 + na], b, nb);
    return m;
}
static bool SendMsg(p2p::Stream* s, uint8_t type, const void* a, uint32_t na) {
    std::vector<uint8_t> m = MakeMsg(type, a, na);
    return SendAll(s, m.data(), m.size());
}
static bool RecvMsg(p2p::Stream* s, uint8_t* type, std::vector<uint8_t>& body) {
    uint8_t h[5];
    if (!RecvAll(s, h, 5)) return false;
    uint32_t len;
    memcpy(&len, h + 1, 4);
    if (len > kMaxMsg) return false;
    *type = h[0];
    body.resize(len);
    return !len || RecvAll(s, body.data(), len);
}
static void TuneSocket(SOCKET s) {
    BOOL one = TRUE;
    setsockopt(s, IPPROTO_TCP, TCP_NODELAY, (const char*)&one, sizeof one);
    DWORD to = kSocketTimeoutMs;
    setsockopt(s, SOL_SOCKET, SO_RCVTIMEO, (const char*)&to, sizeof to);
    setsockopt(s, SOL_SOCKET, SO_SNDTIMEO, (const char*)&to, sizeof to);
    int buf = 512 * 1024;
    setsockopt(s, SOL_SOCKET, SO_SNDBUF, (const char*)&buf, sizeof buf);
    setsockopt(s, SOL_SOCKET, SO_RCVBUF, (const char*)&buf, sizeof buf);
}

// This PC's IPv4 addresses on the local network (no loopback, no link-local).
static std::wstring LocalAddresses() {
    if (!WsaInit()) return std::wstring();
    char name[256] = {0};
    if (gethostname(name, sizeof name) != 0) return std::wstring();
    addrinfo hints = {};
    hints.ai_family = AF_INET;
    addrinfo* res = nullptr;
    if (getaddrinfo(name, nullptr, &hints, &res) != 0) return std::wstring();
    std::wstring out;
    for (addrinfo* a = res; a; a = a->ai_next) {
        const uint8_t* b = (const uint8_t*)&((sockaddr_in*)a->ai_addr)->sin_addr;
        if (b[0] == 127 || (b[0] == 169 && b[1] == 254)) continue;
        char ip[64];
        inet_ntop(AF_INET, &((sockaddr_in*)a->ai_addr)->sin_addr, ip, sizeof ip);
        std::wstring w = W(ip);
        if (out.find(w) != std::wstring::npos) continue;
        if (!out.empty()) out += L", ";
        out += w;
    }
    freeaddrinfo(res);
    return out;
}

// XInput from System32: never the proxy in port\build760, whatever the DLL search order.
struct XInputDll {
    typedef DWORD(WINAPI* GetStateFn)(DWORD, XINPUT_STATE*);
    typedef DWORD(WINAPI* SetStateFn)(DWORD, XINPUT_VIBRATION*);
    GetStateFn getState = nullptr;
    SetStateFn setState = nullptr;
    XInputDll() {
        wchar_t sys[MAX_PATH];
        UINT n = GetSystemDirectoryW(sys, MAX_PATH - 24);
        if (!n || n >= MAX_PATH - 24) return;
        for (const wchar_t* name : {L"\\xinput1_4.dll", L"\\xinput9_1_0.dll"}) {
            std::wstring p = std::wstring(sys) + name;
            if (HMODULE m = LoadLibraryW(p.c_str())) {
                getState = (GetStateFn)(void*)GetProcAddress(m, "XInputGetState");
                setState = (SetStateFn)(void*)GetProcAddress(m, "XInputSetState");
                if (getState) return;
            }
        }
    }
};
static XInputDll& XI() {
    static XInputDll x;
    return x;
}

// ---------------------------------------------------------------------------------------------------------------
// JPEG through WIC
// ---------------------------------------------------------------------------------------------------------------
template <class T> static void Rel(T*& p) {
    if (p) { p->Release(); p = nullptr; }
}

static IWICImagingFactory* NewWic() {
    IWICImagingFactory* f = nullptr;
    CoCreateInstance(CLSID_WICImagingFactory, nullptr, CLSCTX_INPROC_SERVER, IID_IWICImagingFactory, (void**)&f);
    return f;
}

// BGRX top-down -> JPEG of ow x oh.
static bool JpegEncode(IWICImagingFactory* f, const uint8_t* px, int w, int h, int stride, int ow, int oh, float q,
                       std::vector<uint8_t>& out) {
    IWICBitmap* bmp = nullptr;
    IWICBitmapScaler* sc = nullptr;
    IWICFormatConverter* cv = nullptr;
    IStream* st = nullptr;
    IWICBitmapEncoder* enc = nullptr;
    IWICBitmapFrameEncode* fr = nullptr;
    IPropertyBag2* props = nullptr;
    bool ok = false;
    do {
        if (FAILED(f->CreateBitmapFromMemory(w, h, GUID_WICPixelFormat32bppBGR, stride, (UINT)(stride * h), (BYTE*)px, &bmp)))
            break;
        IWICBitmapSource* src = bmp;
        if (ow != w || oh != h) {
            if (FAILED(f->CreateBitmapScaler(&sc))) break;
            if (FAILED(sc->Initialize(bmp, ow, oh, WICBitmapInterpolationModeLinear))) break;
            src = sc;
        }
        if (FAILED(f->CreateFormatConverter(&cv))) break;
        if (FAILED(cv->Initialize(src, GUID_WICPixelFormat24bppBGR, WICBitmapDitherTypeNone, nullptr, 0.0,
                                  WICBitmapPaletteTypeCustom)))
            break;
        if (FAILED(CreateStreamOnHGlobal(nullptr, TRUE, &st))) break;
        if (FAILED(f->CreateEncoder(GUID_ContainerFormatJpeg, nullptr, &enc))) break;
        if (FAILED(enc->Initialize(st, WICBitmapEncoderNoCache))) break;
        if (FAILED(enc->CreateNewFrame(&fr, &props))) break;
        {
            PROPBAG2 opt = {};
            opt.pstrName = (LPOLESTR)L"ImageQuality";
            VARIANT v;
            VariantInit(&v);
            v.vt = VT_R4;
            v.fltVal = q;
            props->Write(1, &opt, &v);
        }
        if (FAILED(fr->Initialize(props))) break;
        if (FAILED(fr->SetSize(ow, oh))) break;
        WICPixelFormatGUID pf = GUID_WICPixelFormat24bppBGR;
        if (FAILED(fr->SetPixelFormat(&pf))) break;
        if (FAILED(fr->WriteSource(cv, nullptr))) break;
        if (FAILED(fr->Commit()) || FAILED(enc->Commit())) break;
        STATSTG ss = {};
        if (FAILED(st->Stat(&ss, STATFLAG_NONAME))) break;
        HGLOBAL hg = nullptr;
        if (FAILED(GetHGlobalFromStream(st, &hg))) break;
        const void* p = GlobalLock(hg);
        if (!p) break;
        out.assign((const uint8_t*)p, (const uint8_t*)p + (size_t)ss.cbSize.QuadPart);
        GlobalUnlock(hg);
        ok = true;
    } while (0);
    Rel(props); Rel(fr); Rel(enc); Rel(st); Rel(cv); Rel(sc); Rel(bmp);
    return ok;
}

// BGRX -> BGRX of ow x oh (WIC Fant scaling: good for shrinking).
static bool ScaleBgrx(IWICImagingFactory* f, const uint8_t* px, int w, int h, int stride, int ow, int oh,
                      std::vector<uint8_t>& out) {
    out.resize((size_t)ow * oh * 4);
    if (ow == w && oh == h) {
        for (int y = 0; y < h; y++) memcpy(&out[(size_t)y * ow * 4], px + (size_t)y * stride, (size_t)ow * 4);
        return true;
    }
    IWICBitmap* bmp = nullptr;
    IWICBitmapScaler* sc = nullptr;
    bool ok = false;
    if (SUCCEEDED(f->CreateBitmapFromMemory(w, h, GUID_WICPixelFormat32bppBGR, stride, (UINT)(stride * h), (BYTE*)px, &bmp)) &&
        SUCCEEDED(f->CreateBitmapScaler(&sc)) && SUCCEEDED(sc->Initialize(bmp, ow, oh, WICBitmapInterpolationModeFant)))
        ok = SUCCEEDED(sc->CopyPixels(nullptr, (UINT)ow * 4, (UINT)out.size(), out.data()));
    Rel(sc);
    Rel(bmp);
    return ok;
}

static bool JpegDecode(IWICImagingFactory* f, const uint8_t* data, size_t n, std::vector<uint8_t>& bgra, int* w, int* h) {
    IWICStream* st = nullptr;
    IWICBitmapDecoder* dec = nullptr;
    IWICBitmapFrameDecode* fr = nullptr;
    IWICFormatConverter* cv = nullptr;
    bool ok = false;
    do {
        if (FAILED(f->CreateStream(&st))) break;
        if (FAILED(st->InitializeFromMemory((BYTE*)data, (DWORD)n))) break;
        if (FAILED(f->CreateDecoderFromStream(st, nullptr, WICDecodeMetadataCacheOnDemand, &dec))) break;
        if (FAILED(dec->GetFrame(0, &fr))) break;
        UINT fw = 0, fh = 0;
        if (FAILED(fr->GetSize(&fw, &fh)) || !fw || !fh || fw > 4096 || fh > 4096) break;
        if (FAILED(f->CreateFormatConverter(&cv))) break;
        if (FAILED(cv->Initialize(fr, GUID_WICPixelFormat32bppBGR, WICBitmapDitherTypeNone, nullptr, 0.0,
                                  WICBitmapPaletteTypeCustom)))
            break;
        bgra.resize((size_t)fw * fh * 4);
        if (FAILED(cv->CopyPixels(nullptr, fw * 4, (UINT)bgra.size(), bgra.data()))) break;
        *w = (int)fw;
        *h = (int)fh;
        ok = true;
    } while (0);
    Rel(cv); Rel(fr); Rel(dec); Rel(st);
    return ok;
}

// ---------------------------------------------------------------------------------------------------------------
// The test picture (HostOptions::testSource): 640x360, the frame number in 32 black/white blocks along the top and,
// inverted, along the bottom. A bot player reads both rows back after JPEG and checks them against the number in
// the message: a wrong or torn picture shows up as a frame error.
// ---------------------------------------------------------------------------------------------------------------
static const int kTestW = 640, kTestH = 360, kTestBlock = kTestW / 32;

static void TestPicture(uint32_t number, std::vector<uint8_t>& px) {
    px.assign((size_t)kTestW * kTestH * 4, 0);
    uint8_t r = (uint8_t)(60 + (number * 7) % 120), g = (uint8_t)(60 + (number * 13) % 120), b = (uint8_t)(60 + (number * 3) % 120);
    for (int y = 0; y < kTestH; ++y)
        for (int x = 0; x < kTestW; ++x) {
            uint8_t* p = &px[((size_t)y * kTestW + x) * 4];
            bool top = y < 40, bottom = y >= kTestH - 40;
            if (top || bottom) {
                bool bit = ((number >> (x / kTestBlock)) & 1) != 0;
                if (bottom) bit = !bit;
                uint8_t v = bit ? 255 : 0;
                p[0] = p[1] = p[2] = v;
            } else {
                p[0] = b; p[1] = g; p[2] = r;
                if (((x + (int)number * 4) / 40 + y / 40) % 2 == 0) { p[0] /= 2; p[1] /= 2; p[2] /= 2; }  // moving checks
            }
        }
}

// The frame number back from a decoded test picture, or false if the rows do not agree.
static bool TestPictureNumber(const std::vector<uint8_t>& bgra, int w, int h, uint32_t* number) {
    if (w <= 0 || h <= 0) return false;
    uint32_t top = 0, bottom = 0;
    for (int i = 0; i < 32; ++i) {
        int x = (i * kTestBlock + kTestBlock / 2) * w / kTestW;
        int yt = 20 * h / kTestH, yb = (kTestH - 20) * h / kTestH;
        const uint8_t* pt = &bgra[((size_t)yt * w + x) * 4];
        const uint8_t* pb = &bgra[((size_t)yb * w + x) * 4];
        if ((pt[0] + pt[1] + pt[2]) / 3 > 128) top |= 1u << i;
        if ((pb[0] + pb[1] + pb[2]) / 3 <= 128) bottom |= 1u << i;
    }
    *number = top;
    return top == bottom;
}

// ---------------------------------------------------------------------------------------------------------------
// Settings
// ---------------------------------------------------------------------------------------------------------------
void LoadSettings(const std::wstring& f, Settings& s) {
    const wchar_t* sec = L"netplay";
    UINT p = GetPrivateProfileIntW(sec, L"port", 47400, f.c_str());
    s.port = (uint16_t)(p >= 1024 && p <= 65535 ? p : 47400);
    s.quality = std::min(2, std::max(0, (int)GetPrivateProfileIntW(sec, L"quality", QUALITY_NORMAL, f.c_str())));
    s.sound = GetPrivateProfileIntW(sec, L"sound", 1, f.c_str()) != 0;
    wchar_t buf[256] = {};
    GetPrivateProfileStringW(sec, L"join_address", L"", buf, 256, f.c_str());
    s.joinAddress = buf;
    p = GetPrivateProfileIntW(sec, L"join_port", 47400, f.c_str());
    s.joinPort = (uint16_t)(p >= 1 && p <= 65535 ? p : 47400);
    s.shaders = GetPrivateProfileIntW(sec, L"shaders", 1, f.c_str()) != 0;
    s.online = GetPrivateProfileIntW(sec, L"online", 1, f.c_str()) != 0;
    GetPrivateProfileStringW(sec, L"join_code", L"", buf, 256, f.c_str());
    s.joinCode = buf;
}
void SaveSettings(const std::wstring& f, const Settings& s) {
    const wchar_t* sec = L"netplay";
    WritePrivateProfileStringW(sec, L"port", std::to_wstring(s.port).c_str(), f.c_str());
    WritePrivateProfileStringW(sec, L"quality", std::to_wstring(s.quality).c_str(), f.c_str());
    WritePrivateProfileStringW(sec, L"sound", s.sound ? L"1" : L"0", f.c_str());
    WritePrivateProfileStringW(sec, L"join_address", s.joinAddress.c_str(), f.c_str());
    WritePrivateProfileStringW(sec, L"join_port", std::to_wstring(s.joinPort).c_str(), f.c_str());
    WritePrivateProfileStringW(sec, L"shaders", s.shaders ? L"1" : L"0", f.c_str());
    WritePrivateProfileStringW(sec, L"online", s.online ? L"1" : L"0", f.c_str());
    WritePrivateProfileStringW(sec, L"join_code", s.joinCode.c_str(), f.c_str());
}

// H.264 (players who can decode it): picture height, frame rate and bitrate per setting.
struct VideoParams { int height, fps, kbps; };
static VideoParams H264Params(int q) {
    switch (q) {
    case QUALITY_LOW: return {720, 30, 3000};
    case QUALITY_HIGH: return {1080, 60, 12000};
    default: return {1080, 30, 6000};
    }
}

// JPEG (players without H.264): picture height and quality per setting. At 30 FPS: about 4, 6 and 10 Mbit/s.
static void QualityParams(int q, int* height, float* jpegQ) {
    switch (q) {
    case QUALITY_LOW: *height = 480; *jpegQ = 0.50f; break;
    case QUALITY_HIGH: *height = 720; *jpegQ = 0.70f; break;
    default: *height = 540; *jpegQ = 0.60f; break;
    }
}

// ---------------------------------------------------------------------------------------------------------------
// Host
// ---------------------------------------------------------------------------------------------------------------
typedef std::shared_ptr<const std::vector<uint8_t>> MsgPtr;

// A captured picture for the H.264 players: NV12 at the size to send.
struct RawFrame {
    int w = 0, h = 0, fps = 30;
    uint32_t number = 0;
    double time = 0;
    std::vector<uint8_t> nv12;
};

struct Peer {
    std::unique_ptr<p2p::Stream> s;
    int slot = -1;
    std::string addr;
    std::mutex mu;
    std::condition_variable cv;
    std::deque<std::vector<uint8_t>> ctrl;   // small control messages, always sent
    std::deque<MsgPtr> audio;                // sound, dropped from the front past ~250 ms
    MsgPtr frame;                            // the newest picture (JPEG)
    uint32_t frameNum = 0, sentNum = 0;
    // H.264: the newest raw picture; the writer thread encodes only the pictures it sends
    std::atomic<bool> h264{false};
    std::shared_ptr<const struct RawFrame> raw;
    uint32_t rawNum = 0, rawSent = 0;
    std::atomic<bool> keyWanted{true};
    std::wstring codec = L"JPEG";            // for the status (under mu)
    int kbps = 0;
    // what the player reports with each PING (under mu): ping, FPS, Mbit/s as the player sees them
    float rPing = -1, rFps = 0, rMbps = 0;
    double rTime = 0;
    std::atomic<bool> dead{false};
    // set by Handshake once reader / writer run (or could not start): until then the handshake thread owns the
    // peer, and the service thread neither reaps it nor joins its threads
    std::atomic<bool> ready{false};
    long lastIndex = -2, lastRumbleSeq = 0;
    std::thread reader, writer;
};

struct HostState {
    std::mutex mu;  // peers, status fields
    std::vector<std::shared_ptr<Peer>> peers;
    SOCKET listener = INVALID_SOCKET;
    std::unique_ptr<p2p::OnlineHost> online;   // join code (Settings::online), null when not used
    std::thread onlineT;
    std::wstring onlineCode, onlineError;
    bool h264Allowed = true;
    std::atomic<HWND> gameWnd{nullptr};   // for the network panel
    HWND panel = nullptr;                 // the host's network panel (over the game, Ctrl+Shift+N)
    std::thread panelT;
    std::atomic<bool> panelOn{true};   // REPAIN_NET_JPEG=1: JPEG for everyone (tests, a PC whose encoder misbehaves)
    std::atomic<bool> stop{false};
    bool stopping = false;   // StopHost was called: the session closes on its own thread (under gHostMx)
    HWND notify = nullptr;
    Settings set;
    bool proxyOk = false;
    HANDLE map = nullptr;
    RepainNetShared* sh = nullptr;
    std::thread acceptT, captureT, serviceT, audioT;
    std::atomic<DWORD> gamePid{0};
    std::atomic<bool> haveWindow{false};
    std::atomic<int> audioState{0};  // 0 waiting, 1 running, 2 not possible, 3 off
    std::wstring audioError, addresses;
    std::atomic<double> mbps{0};
    std::atomic<int> handshakes{0};  // Handshake threads still running
    std::atomic<bool> captureDone{false}, audioDone{false};
    HostOptions opt;
    std::atomic<uint32_t> framesSent{0}, audioSent{0};
    std::atomic<int> joinsEver{0}, refusals{0};
};

// Joins a thread that sets `done` at its end; after `ms` it is detached instead (a hung game window can block
// PrintWindow). Returns false when detached.
static bool JoinFor(std::thread& t, const std::atomic<bool>& done, int ms) {
    if (!t.joinable()) return true;
    for (int i = 0; i < ms / 10 && !done; ++i) Sleep(10);
    if (done) { t.join(); return true; }
    t.detach();
    return false;
}
static HostState* gHost = nullptr;
static void PanelThread(HostState* h);
static void StopHostWork(HostState* h);
static std::mutex gHostMx;  // StartHost / StopHost / HostStatus

static void Notify(HostState* h) {
    if (h && h->notify) PostMessageW(h->notify, WM_NET_CHANGED, 0, 0);
}

static void PushCtrl(Peer& p, std::vector<uint8_t> m) {
    {
        std::lock_guard<std::mutex> lk(p.mu);
        // A PONG replaces one still waiting: the reader parses PINGs from the socket buffer far faster than the
        // writer sends one message per SendAll, so a peer flooding PINGs (no authentication is needed in address
        // mode) grew this queue without limit. Only the latest answer matters for the ping time.
        if (!m.empty() && m[0] == MSG_PONG)
            for (auto& q : p.ctrl)
                if (!q.empty() && q[0] == MSG_PONG) { q = std::move(m); return; }
        p.ctrl.push_back(std::move(m));
    }
    p.cv.notify_one();
}

static void SlotWritePad(RepainNetSlot& sl, const RepainNetPad& pad) {
    InterlockedIncrement(&sl.seq);  // odd: being written
    MemoryBarrier();
    sl.pad = pad;
    MemoryBarrier();
    InterlockedIncrement(&sl.seq);  // even again
}

static void PeerReader(std::shared_ptr<Peer> p) {
    HostState* h = gHost;
    std::vector<uint8_t> body;
    uint8_t type;
    while (!p->dead && !h->stop && RecvMsg(p->s.get(), &type, body)) {
        if (type == MSG_PAD && body.size() == sizeof(RepainNetPad)) {
            RepainNetPad pad;
            memcpy(&pad, body.data(), sizeof pad);
            SlotWritePad(h->sh->slot[p->slot], pad);
        } else if (type == MSG_PING && body.size() >= 8) {
            PushCtrl(*p, MakeMsg(MSG_PONG, body.data(), 8));
            if (body.size() >= 20) {   // the player's view: ping ms, FPS, Mbit/s (floats)
                float v[3];
                memcpy(v, body.data() + 8, 12);
                std::lock_guard<std::mutex> lk(p->mu);
                p->rPing = v[0]; p->rFps = v[1]; p->rMbps = v[2];
                p->rTime = NowS();
            }
        } else if (type == MSG_VIDEO_FAIL) {
            if (p->h264.exchange(false)) Log(L"netplay: %s cannot decode the H.264 picture: JPEG for them", W(p->addr).c_str());
            p->cv.notify_one();
        } else if (type == MSG_KEY) {
            p->keyWanted = true;
        }
    }
    p->dead = true;
    p->cv.notify_all();
}

// Encodes and sends one H.264 picture. Creates the encoder on the first picture (and again when the size
// changes); adapts the bitrate to the link: many pictures skipped (the link or this PC cannot keep up) -> lower,
// none skipped for a while -> back up towards the setting. False when the stream broke.
struct PeerVideo {
    std::unique_ptr<video::Encoder> enc;
    int w = 0, h = 0, fps = 0, target = 0, kbps = 0;
    bool triedSoftware = false;
    uint32_t lastNum = 0;
    int sent = 0, skipped = 0;
    double windowT = 0;
    std::vector<uint8_t> out;
    // for the log every 10 s: where the time goes (encoding or sending: a slow link makes sending wait)
    int logFrames = 0, logSkipped = 0;
    double logT = 0, logEnc = 0, logSend = 0, logBytes = 0;
};
static bool SendVideo(HostState* h, Peer& p, PeerVideo& v, const RawFrame& f, bool& ok) {
    if (!v.enc || f.w != v.w || f.h != v.h || f.fps != v.fps) {
        VideoParams vp = H264Params(h->set.quality);
        v.target = vp.kbps;
        if (!v.kbps || f.w != v.w || f.h != v.h) v.kbps = vp.kbps;
        std::wstring err;
        v.enc = video::CreateEncoder(f.w, f.h, f.fps, v.kbps, !v.triedSoftware, &err);
        v.w = f.w; v.h = f.h; v.fps = f.fps;
        if (!v.enc) {
            Log(L"netplay: no H.264 encoder (%s): JPEG for %s", err.c_str(), W(p.addr).c_str());
            p.h264 = false;
            return false;
        }
        Log(L"netplay: H.264 for %s: %s, %dx%d %d FPS %d kbit/s", W(p.addr).c_str(), v.enc->Name().c_str(), f.w, f.h,
            f.fps, v.kbps);
        { std::lock_guard<std::mutex> lk(p.mu); p.codec = L"H.264 " + v.enc->Name(); p.kbps = v.kbps; }
        p.keyWanted = true;
        v.windowT = NowS();
    }
    // more than ~150 ms of video still on its way (KCP: not yet acknowledged): skip this picture. The link is
    // slower than the bitrate; skipping keeps the delay (and the ping) low, and the skips lower the bitrate below.
    long long backlog = p.s ? p.s->Backlog() : -1;
    long long limit = std::max<long long>(48 * 1024, (long long)v.kbps * 1000 / 8 * 150 / 1000);
    if (backlog > limit) return false;
    if (v.lastNum && f.number > v.lastNum + 1) v.skipped += (int)(f.number - v.lastNum - 1);
    v.lastNum = f.number;
    bool key = false;
    bool force = p.keyWanted.exchange(false);
    double te = NowS();
    bool encoded = v.enc->Encode(f.nv12.data(), (int64_t)(f.time * 1e7), force, v.out, &key);
    v.logEnc += NowS() - te;
    if (!encoded) {
        // a hardware encoder that fails: once more with the software one, then JPEG
        Log(L"netplay: the H.264 encoder failed (%s)%s", v.enc->Name().c_str(),
            v.triedSoftware ? L": JPEG from now on" : L": trying the software encoder");
        v.enc.reset();
        if (v.triedSoftware) p.h264 = false;
        v.triedSoftware = true;
        p.keyWanted = true;
        return false;
    }
    if (v.out.empty()) return false;   // the encoder keeps it for later (should not happen at low latency)
    uint8_t hdr[10];
    memcpy(hdr, &f.number, 4);
    hdr[4] = key ? 1 : 0;
    hdr[5] = 0;
    uint16_t w16 = (uint16_t)f.w, h16 = (uint16_t)f.h;
    memcpy(hdr + 6, &w16, 2);
    memcpy(hdr + 8, &h16, 2);
    std::vector<uint8_t> m = MakeMsg(MSG_VIDEO, hdr, 10, v.out.data(), (uint32_t)v.out.size());
    double ts = NowS();
    ok = SendAll(p.s.get(), m.data(), m.size());
    double t = NowS();
    v.logSend += t - ts;
    v.logBytes += (double)m.size();
    v.logFrames++;
    v.sent++;
    if (!v.logT) v.logT = t;
    if (t - v.logT >= 10.0) {
        double span = t - v.logT;
        Log(L"netplay: %s picture %.1f FPS, %.2f Mbit/s (target %d kbit/s); per picture: encode %.1f ms, send %.1f ms; %s",
            W(p.addr).c_str(), v.logFrames / span, v.logBytes * 8 / span / 1e6, v.kbps,
            v.logFrames ? v.logEnc * 1000 / v.logFrames : 0.0, v.logFrames ? v.logSend * 1000 / v.logFrames : 0.0,
            W(p.s ? p.s->Stats() : std::string()).c_str());
        v.logT = t;
        v.logFrames = 0;
        v.logEnc = v.logSend = v.logBytes = 0;
    }
    if (t - v.windowT >= 2.0) {
        int total = v.sent + v.skipped;
        int old = v.kbps;
        if (total > 0 && v.skipped * 100 > total * 15) v.kbps = std::max(800, v.kbps * 3 / 4);
        else if (v.skipped == 0 && v.kbps < v.target) v.kbps = std::min(v.target, v.kbps * 11 / 10 + 100);
        if (v.kbps != old) {
            v.enc->SetBitrate(v.kbps);
            std::lock_guard<std::mutex> lk(p.mu);
            p.kbps = v.kbps;
        }
        v.sent = v.skipped = 0;
        v.windowT = t;
    }
    return true;
}

static void PeerWriter(std::shared_ptr<Peer> p) {
    HostState* h = gHost;
    CoInitializeEx(nullptr, COINIT_MULTITHREADED);   // Media Foundation (the H.264 encoder)
    PeerVideo vid;
    for (;;) {
        std::vector<std::vector<uint8_t>> ctrl;
        std::vector<MsgPtr> audio;
        MsgPtr frame;
        std::shared_ptr<const RawFrame> raw;
        uint32_t num = 0;
        {
            std::unique_lock<std::mutex> lk(p->mu);
            p->cv.wait_for(lk, std::chrono::milliseconds(250), [&] {
                return p->dead || !p->ctrl.empty() || !p->audio.empty() ||
                       (p->h264 ? p->rawNum != p->rawSent : p->frameNum != p->sentNum);
            });
            if (p->dead) break;
            while (!p->ctrl.empty()) { ctrl.push_back(std::move(p->ctrl.front())); p->ctrl.pop_front(); }
            while (!p->audio.empty()) { audio.push_back(p->audio.front()); p->audio.pop_front(); }
            if (p->h264) {
                if (p->rawNum != p->rawSent) { raw = p->raw; p->rawSent = p->rawNum; }
            } else if (p->frameNum != p->sentNum) {
                frame = p->frame;
                num = p->frameNum;
            }
        }
        bool ok = true;
        for (auto& m : ctrl) ok = ok && SendAll(p->s.get(), m.data(), m.size());
        for (auto& m : audio) ok = ok && SendAll(p->s.get(), m->data(), m->size());
        if (ok && raw) {
            SendVideo(h, *p, vid, *raw, ok);
            if (!p->h264) { std::lock_guard<std::mutex> lk(p->mu); p->codec = L"JPEG"; }
        }
        if (ok && frame) {
            // JPEG too: skip a picture while ~150 ms of pictures are still on their way (online streams)
            long long backlog = p->s ? p->s->Backlog() : -1;
            if (backlog < 0 || backlog <= std::max<long long>(64 * 1024, (long long)frame->size() * 4))
                ok = SendAll(p->s.get(), frame->data(), frame->size());
            p->sentNum = num;
        }
        if (!ok) break;
        if (h->stop) {
            std::lock_guard<std::mutex> lk(p->mu);
            if (p->ctrl.empty()) break;  // the BYE went out
        }
    }
    vid.enc.reset();
    CoUninitialize();
    p->dead = true;
    p->cv.notify_all();
}

// A Stream shared between the handshake thread and the peer (the handshake may still hold it briefly).
class SharedStream final : public p2p::Stream {
public:
    explicit SharedStream(std::shared_ptr<p2p::Stream> s) : s_(std::move(s)) {}
    bool Send(const void* p, size_t n) override { return s_->Send(p, n); }
    bool Recv(void* p, size_t n) override { return s_->Recv(p, n); }
    void Shutdown() override { s_->Shutdown(); }
    std::string PeerName() const override { return s_->PeerName(); }
    bool Online() const override { return s_->Online(); }
    std::string Stats() const override { return s_->Stats(); }
    long long Backlog() const override { return s_->Backlog(); }

private:
    std::shared_ptr<p2p::Stream> s_;
};

// Takes a slot for a new player; null (and `reason`) when the game is full, stopping or another version.
static std::shared_ptr<Peer> TakeSlot(HostState* h, uint32_t ver, uint32_t caps, const std::string& addr, uint32_t* reason) {
    std::lock_guard<std::mutex> lk(h->mu);
    if (h->stop) { *reason = 3; return nullptr; }
    if (ver != kVersion) { *reason = 2; return nullptr; }
    bool used[REPAIN_NET_SLOTS] = {};
    for (auto& q : h->peers) if (q->slot >= 0) used[q->slot] = true;
    int slot = -1;
    for (int k = 0; k < REPAIN_NET_SLOTS; ++k) if (!used[k]) { slot = k; break; }
    if (slot < 0) { *reason = 1; return nullptr; }
    auto p = std::make_shared<Peer>();
    p->slot = slot;
    p->h264 = (caps & kCapH264) && h->h264Allowed;
    p->addr = addr;
    RepainNetSlot& sl = h->sh->slot[slot];
    SlotWritePad(sl, RepainNetPad{});
    sl.xinputIndex = -1;
    sl.rumbleSeq = 0;
    p->lastRumbleSeq = 0;
    InterlockedExchange(&sl.active, 1);
    h->peers.push_back(p);
    return p;
}

// Gives the slot back (a player whose handshake failed after TakeSlot).
static void DropSlot(HostState* h, const std::shared_ptr<Peer>& p) {
    std::lock_guard<std::mutex> lk(h->mu);
    h->peers.erase(std::remove(h->peers.begin(), h->peers.end(), p), h->peers.end());
    RepainNetSlot& sl = h->sh->slot[p->slot];
    InterlockedExchange(&sl.active, 0);
    SlotWritePad(sl, RepainNetPad{});
}

static void Handshake(HostState* h, std::shared_ptr<p2p::Stream> sp, std::string addr) {
    struct Done { HostState* h; ~Done() { h->handshakes--; } } done{h};
    p2p::Stream* s = sp.get();
    char hello[8];
    if (!RecvAll(s, hello, 8) || memcmp(hello, "RPNJ", 4) != 0) {
        Log(L"netplay: %s is not a REPAIN player, closed", W(addr).c_str());
        return;
    }
    uint32_t ver;
    memcpy(&ver, hello + 4, 4);
    uint32_t caps = 0;
    if (ver >= 3 && !RecvAll(s, &caps, 4)) return;
    uint32_t reason = 0;
    std::shared_ptr<Peer> p = TakeSlot(h, ver, caps, addr, &reason);
    char reply[16];
    memcpy(reply, "RPNH", 4);
    memcpy(reply + 4, &kVersion, 4);
    uint32_t sl1 = p ? (uint32_t)(p->slot + 1) : 0;
    memcpy(reply + 8, &sl1, 4);
    memcpy(reply + 12, &reason, 4);
    if (!p) h->refusals++;
    bool sent = SendAll(s, reply, 16);
    if (!sent || !p) {
        Log(L"netplay: %s refused (%s)", W(addr).c_str(),
            reason == 2 ? L"other netplay version" : reason == 1 ? L"game full" : reason == 3 ? L"stopping" : L"send failed");
        if (p) DropSlot(h, p);
        else Sleep(200);   // let the refusal reach them before the stream closes
        return;
    }
    // the peer owns the stream from now on; its threads start under its lock, and only then may the service
    // thread reap it (ready)
    bool started = true;
    {
        std::lock_guard<std::mutex> lk(p->mu);
        p->s.reset(new SharedStream(sp));
        try {
            p->reader = std::thread(PeerReader, p);
            p->writer = std::thread(PeerWriter, p);
        } catch (const std::exception&) {
            started = false;
        }
    }
    if (!started) {
        Log(L"netplay: %s refused (Windows could not start a thread)", W(addr).c_str());
        p->dead = true;
        p->cv.notify_all();
    } else {
        h->joinsEver++;
        Log(L"netplay: %s joined (slot %d), picture %s", W(addr).c_str(), p->slot + 1, p->h264 ? L"H.264" : L"JPEG");
    }
    p->ready = true;
    Notify(h);
}

// At most this many players in the middle of joining at once; more connections are closed at once (each
// handshake may wait up to kSocketTimeoutMs for a slow or silent other side).
static const int kMaxHandshakes = 4;

// Starts a Handshake thread for a new stream, if there is room for one.
static void StartHandshake(HostState* h, std::shared_ptr<p2p::Stream> st, const std::string& name) {
    if (h->handshakes >= kMaxHandshakes) {
        Log(L"netplay: %s closed: %d players are joining already", W(name).c_str(), kMaxHandshakes);
        st->Shutdown();
        return;
    }
    h->handshakes++;
    try {
        std::thread(Handshake, h, st, name).detach();
    } catch (const std::exception&) {
        h->handshakes--;
        Log(L"netplay: %s closed: Windows could not start a thread", W(name).c_str());
        st->Shutdown();
    }
}

// Players who join by address (TCP). Not running while hosting with a join code: the code would protect nothing
// on a port anyone can reach.
static void AcceptLoop() {
    HostState* h = gHost;
    while (!h->stop) {
        sockaddr_in a = {};
        int al = sizeof a;
        SOCKET s = accept(h->listener, (sockaddr*)&a, &al);
        if (s == INVALID_SOCKET) {
            if (h->stop) break;
            Sleep(50);
            continue;
        }
        char ip[64];
        inet_ntop(AF_INET, &a.sin_addr, ip, sizeof ip);
        TuneSocket(s);
        std::shared_ptr<p2p::Stream> st(p2p::TcpStream(s, ip).release());
        StartHandshake(h, st, ip);
    }
}

// Players who joined with the code (p2p.h): their streams arrive here once the path is open.
static void OnlineAcceptLoop() {
    HostState* h = gHost;
    while (!h->stop) {
        std::unique_ptr<p2p::Stream> s = h->online->Accept(250);
        if (!s) continue;
        std::string name = s->PeerName();
        std::shared_ptr<p2p::Stream> st(s.release());
        StartHandshake(h, st, name);
    }
}

// The game window: a visible top-level window of a process named PainRecomp.exe (the biggest one).
static HWND FindGameWindow(DWORD* pid) {
    struct Ctx { HWND best; int area; DWORD pid; } c = {nullptr, 0, 0};
    EnumWindows(
        [](HWND w, LPARAM lp) -> BOOL {
            Ctx* c = (Ctx*)lp;
            if (!IsWindowVisible(w) || GetWindow(w, GW_OWNER)) return TRUE;
            DWORD pid = 0;
            GetWindowThreadProcessId(w, &pid);
            HANDLE ph = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid);
            if (!ph) return TRUE;
            wchar_t path[MAX_PATH * 2];
            DWORD n = ARRAYSIZE(path);
            bool match = false;
            if (QueryFullProcessImageNameW(ph, 0, path, &n)) {
                const wchar_t* b = wcsrchr(path, L'\\');
                match = _wcsicmp(b ? b + 1 : path, L"PainRecomp.exe") == 0;
            }
            CloseHandle(ph);
            RECT r;
            if (match && GetClientRect(w, &r) && r.right * r.bottom > c->area) {
                c->best = w;
                c->area = r.right * r.bottom;
                c->pid = pid;
            }
            return TRUE;
        },
        (LPARAM)&c);
    if (pid) *pid = c.pid;
    return c.best;
}

static size_t PeerCount(HostState* h) {
    std::lock_guard<std::mutex> lk(h->mu);
    return h->peers.size();
}

// What the players need now: JPEG pictures, raw pictures for H.264, or both.
static void PeerNeeds(HostState* h, bool* jpeg, bool* h264) {
    std::lock_guard<std::mutex> lk(h->mu);
    *jpeg = *h264 = false;
    for (auto& p : h->peers) (p->h264 ? *h264 : *jpeg) = true;
}
static void GiveRaw(HostState* h, std::shared_ptr<const RawFrame> f) {
    std::lock_guard<std::mutex> lk(h->mu);
    for (auto& p : h->peers) {
        if (!p->h264) continue;
        { std::lock_guard<std::mutex> pl(p->mu); p->raw = f; p->rawNum = f->number; }
        p->cv.notify_one();
    }
}
static void GiveJpeg(HostState* h, MsgPtr m, uint32_t number) {
    std::lock_guard<std::mutex> lk(h->mu);
    for (auto& p : h->peers) {
        if (p->h264) continue;
        { std::lock_guard<std::mutex> pl(p->mu); p->frame = m; p->frameNum = number; }
        p->cv.notify_one();
    }
}

static void CaptureLoop() {
    HostState* h = gHost;
    CoInitializeEx(nullptr, COINIT_MULTITHREADED);
    IWICImagingFactory* wic = NewWic();
    int targetH;
    float q;
    QualityParams(h->set.quality, &targetH, &q);
    const double fps = 30.0;
    HDC screen = GetDC(nullptr);
    HDC mem = CreateCompatibleDC(screen);
    HBITMAP dib = nullptr;
    HGDIOBJ oldBmp = nullptr;
    void* bits = nullptr;
    int dw = 0, dh = 0;
    HWND game = nullptr;
    double nextFind = 0, next = NowS(), statT = NowS(), bytes = 0, nextMem = NowS() + 60.0;
    uint32_t number = 0;
    std::vector<uint8_t> jpeg;
    std::vector<uint8_t> testPx;
    if (h->opt.testSource) h->haveWindow = true;
    VideoParams vp = H264Params(h->set.quality);
    double lastJpeg = 0;
    std::vector<uint8_t> scaled;
    bool testPanel = GetEnvironmentVariableW(L"REPAIN_TEST_PANEL", nullptr, 0) != 0;
    while (!h->stop && h->opt.testSource) {  // tests: no game, a numbered picture at 30 FPS
        double t = NowS();
        if (testPanel && t >= nextFind) {  // tests of the network panel: a window of a program named PainRecomp.exe
            DWORD pid = 0;
            h->gameWnd = FindGameWindow(&pid);
            nextFind = t + 1.0;
        }
        if (!wic || PeerCount(h) == 0) { Sleep(20); next = NowS(); continue; }
        if (t < next) { Sleep((DWORD)std::max(1.0, (next - t) * 1000.0)); continue; }
        next = std::max(next + 1.0 / fps, t - 0.1);
        bool wantJpeg, wantRaw;
        PeerNeeds(h, &wantJpeg, &wantRaw);
        uint32_t n = number + 1;
        TestPicture(n, testPx);
        if (wantJpeg) {
            if (!JpegEncode(wic, testPx.data(), kTestW, kTestH, kTestW * 4, kTestW, kTestH, q, jpeg)) { Sleep(100); continue; }
            GiveJpeg(h, std::make_shared<const std::vector<uint8_t>>(MakeMsg(MSG_FRAME, &n, 4, jpeg.data(), (uint32_t)jpeg.size())), n);
        }
        if (wantRaw) {
            auto f = std::make_shared<RawFrame>();
            f->w = kTestW; f->h = kTestH; f->fps = 30; f->number = n; f->time = t;
            video::BgrxToNv12(testPx.data(), kTestW, kTestH, kTestW * 4, f->nv12);
            GiveRaw(h, f);
        }
        number = n;
        h->framesSent++;
    }
    while (!h->stop && !h->opt.testSource) {
        double t = NowS();
        if (t >= nextFind || (game && !IsWindow(game))) {
            DWORD pid = 0;
            HWND w = FindGameWindow(&pid);
            if (w != game) Log(L"netplay: game window %s", w ? L"found" : L"not found");
            game = w;
            h->gamePid = pid;
            h->gameWnd = w;
            if (h->haveWindow != (game != nullptr)) { h->haveWindow = game != nullptr; Notify(h); }
            nextFind = t + (game ? 2.0 : 0.5);
        }
        if (t >= nextMem && h->gamePid) {
            // every minute: the game's and the launcher's memory, for long sessions that get slow
            nextMem = t + 60.0;
            HANDLE ph = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, h->gamePid);
            PROCESS_MEMORY_COUNTERS_EX gm = {}, lm = {};
            DWORD gh = 0, lh = 0;
            if (ph) {
                GetProcessMemoryInfo(ph, (PROCESS_MEMORY_COUNTERS*)&gm, sizeof gm);
                GetProcessHandleCount(ph, &gh);
                CloseHandle(ph);
            }
            GetProcessMemoryInfo(GetCurrentProcess(), (PROCESS_MEMORY_COUNTERS*)&lm, sizeof lm);
            GetProcessHandleCount(GetCurrentProcess(), &lh);
            Log(L"netplay: memory: game %u MB (private %u MB, %u handles), launcher %u MB (private %u MB, %u handles)",
                (unsigned)(gm.WorkingSetSize >> 20), (unsigned)(gm.PrivateUsage >> 20), (unsigned)gh,
                (unsigned)(lm.WorkingSetSize >> 20), (unsigned)(lm.PrivateUsage >> 20), (unsigned)lh);
        }
        if (!game || !wic || PeerCount(h) == 0) { Sleep(50); next = NowS(); continue; }
        if (t < next) { Sleep((DWORD)std::max(1.0, (next - t) * 1000.0)); continue; }
        bool wantJpeg, wantRaw;
        PeerNeeds(h, &wantJpeg, &wantRaw);
        double fpsNow = wantRaw ? (double)vp.fps : fps;   // H.264 players may get 60 FPS; JPEG stays at 30
        next = std::max(next + 1.0 / fpsNow, t - 0.1);

        RECT r;
        if (IsIconic(game) || !GetClientRect(game, &r) || r.right < 16 || r.bottom < 16) { Sleep(50); continue; }
        if (!dib || r.right != dw || r.bottom != dh) {
            if (dib) { SelectObject(mem, oldBmp); DeleteObject(dib); }
            BITMAPINFO bi = {};
            bi.bmiHeader.biSize = sizeof bi.bmiHeader;
            bi.bmiHeader.biWidth = r.right;
            bi.bmiHeader.biHeight = -r.bottom;  // top-down
            bi.bmiHeader.biPlanes = 1;
            bi.bmiHeader.biBitCount = 32;
            bi.bmiHeader.biCompression = BI_RGB;
            dib = CreateDIBSection(screen, &bi, DIB_RGB_COLORS, &bits, nullptr, 0);
            if (!dib) { dw = dh = 0; Sleep(200); continue; }
            oldBmp = SelectObject(mem, dib);
            dw = r.right;
            dh = r.bottom;
        }
        if (!PrintWindow(game, mem, PW_CLIENTONLY | PW_RENDERFULLCONTENT)) continue;
        GdiFlush();
        uint32_t n = number + 1;
        bool any = false;
        if (wantJpeg && t - lastJpeg >= 1.0 / fps - 0.004) {
            int oh = std::min(targetH, dh) & ~1;
            int ow = (int)((long long)dw * oh / dh) & ~1;
            if (ow >= 16 && oh >= 16 && JpegEncode(wic, (const uint8_t*)bits, dw, dh, dw * 4, ow, oh, q, jpeg)) {
                MsgPtr m = std::make_shared<const std::vector<uint8_t>>(MakeMsg(MSG_FRAME, &n, 4, jpeg.data(), (uint32_t)jpeg.size()));
                bytes += (double)m->size();
                GiveJpeg(h, m, n);
                lastJpeg = t;
                any = true;
            }
        }
        if (wantRaw) {
            // the size to send: the setting's height (never larger than the window), width by the aspect, both
            // multiples of 8 (what every encoder takes)
            int oh = std::min(vp.height, dh) & ~7;
            int ow = (int)((long long)dw * oh / dh) & ~7;
            if (ow >= 64 && oh >= 64 && ScaleBgrx(wic, (const uint8_t*)bits, dw, dh, dw * 4, ow, oh, scaled)) {
                auto f = std::make_shared<RawFrame>();
                f->w = ow; f->h = oh; f->fps = vp.fps; f->number = n; f->time = t;
                video::BgrxToNv12(scaled.data(), ow, oh, ow * 4, f->nv12);
                GiveRaw(h, f);
                any = true;
            }
        }
        if (!any) continue;
        number = n;
        h->framesSent++;
        if (t - statT >= 5.0) {
            h->mbps = bytes * 8.0 / (t - statT) / 1e6;
            statT = t;
            bytes = 0;
            Notify(h);
        }
    }
    if (dib) { SelectObject(mem, oldBmp); DeleteObject(dib); }
    DeleteDC(mem);
    ReleaseDC(nullptr, screen);
    Rel(wic);
    CoUninitialize();
    h->captureDone = true;
}

// ---- game sound: WASAPI process loopback (Windows 10 2004 and later) ----
// The structures of audioclientactivationparams.h, under our own names (older SDKs do not have the header).
struct LoopbackParams { DWORD TargetProcessId; int ProcessLoopbackMode; };  // 0 = include the process tree
struct ActivationParams { int ActivationType; LoopbackParams loopback; };    // 1 = process loopback

class ActivateHandler final : public IActivateAudioInterfaceCompletionHandler {
public:
    HANDLE done = CreateEventW(nullptr, TRUE, FALSE, nullptr);
    ~ActivateHandler() { CloseHandle(done); }
    STDMETHODIMP QueryInterface(REFIID iid, void** out) override {
        static const GUID kAgile = {0x94ea2b94, 0xe9cc, 0x49e0, {0xc0, 0xff, 0xee, 0x64, 0xca, 0x8f, 0x5b, 0x90}};
        if (iid == __uuidof(IUnknown) || iid == __uuidof(IActivateAudioInterfaceCompletionHandler) || iid == kAgile) {
            *out = this;
            AddRef();
            return S_OK;
        }
        *out = nullptr;
        return E_NOINTERFACE;
    }
    STDMETHODIMP_(ULONG) AddRef() override { return (ULONG)InterlockedIncrement(&refs); }
    STDMETHODIMP_(ULONG) Release() override {
        LONG r = InterlockedDecrement(&refs);
        if (!r) delete this;
        return (ULONG)r;
    }
    STDMETHODIMP ActivateCompleted(IActivateAudioInterfaceAsyncOperation*) override {
        SetEvent(done);
        return S_OK;
    }
private:
    LONG refs = 1;
};

typedef HRESULT(WINAPI* ActivateAsyncFn)(LPCWSTR, REFIID, PROPVARIANT*, IActivateAudioInterfaceCompletionHandler*,
                                          IActivateAudioInterfaceAsyncOperation**);

static IAudioClient* ActivateProcessLoopback(DWORD pid, std::wstring& err) {
    static ActivateAsyncFn fn = nullptr;
    if (!fn) {
        HMODULE m = LoadLibraryW(L"mmdevapi.dll");
        fn = m ? (ActivateAsyncFn)(void*)GetProcAddress(m, "ActivateAudioInterfaceAsync") : nullptr;
        if (!fn) { err = L"no ActivateAudioInterfaceAsync"; return nullptr; }
    }
    ActivationParams ap = {};
    ap.ActivationType = 1;
    ap.loopback.TargetProcessId = pid;
    ap.loopback.ProcessLoopbackMode = 0;
    PROPVARIANT pv;
    PropVariantInit(&pv);
    pv.vt = VT_BLOB;
    pv.blob.cbSize = sizeof ap;
    pv.blob.pBlobData = (BYTE*)&ap;
    ActivateHandler* hnd = new ActivateHandler();
    IActivateAudioInterfaceAsyncOperation* op = nullptr;
    IAudioClient* client = nullptr;
    HRESULT hr = fn(L"VAD\\Process_Loopback", __uuidof(IAudioClient), &pv, hnd, &op);
    if (SUCCEEDED(hr) && WaitForSingleObject(hnd->done, 5000) == WAIT_OBJECT_0) {
        HRESULT ahr = E_FAIL;
        IUnknown* unk = nullptr;
        hr = op->GetActivateResult(&ahr, &unk);
        if (SUCCEEDED(hr) && SUCCEEDED(ahr) && unk) unk->QueryInterface(__uuidof(IAudioClient), (void**)&client);
        else hr = FAILED(hr) ? hr : ahr;
        Rel(unk);
    } else if (SUCCEEDED(hr)) hr = HRESULT_FROM_WIN32(ERROR_TIMEOUT);
    Rel(op);
    hnd->Release();
    if (!client) {
        wchar_t b[64];
        swprintf(b, 64, L"activation failed (0x%08lX)", (unsigned long)hr);
        err = b;
    }
    return client;
}

static void PushAudio(HostState* h, const std::vector<int16_t>& pcm) {
    uint8_t head[8];
    uint32_t rate = kAudioRate;
    uint16_t ch = kAudioChannels, z = 0;
    memcpy(head, &rate, 4);
    memcpy(head + 4, &ch, 2);
    memcpy(head + 6, &z, 2);
    MsgPtr m = std::make_shared<const std::vector<uint8_t>>(
        MakeMsg(MSG_AUDIO, head, 8, pcm.data(), (uint32_t)(pcm.size() * sizeof(int16_t))));
    std::lock_guard<std::mutex> lk(h->mu);
    for (auto& p : h->peers) {
        {
            std::lock_guard<std::mutex> pl(p->mu);
            p->audio.push_back(m);
            while (p->audio.size() > 12) p->audio.pop_front();  // 12 x 20 ms: a slow link drops old sound
        }
        p->cv.notify_one();
    }
}

// tests: a 440 Hz tone in 20 ms pieces, paced by the clock
static void TestToneLoop(HostState* h) {
    const int n = kAudioRate / 50;
    std::vector<int16_t> c((size_t)n * kAudioChannels);
    double phase = 0, next = NowS();
    h->audioState = 1;
    while (!h->stop) {
        double t = NowS();
        if (t < next) { Sleep((DWORD)std::max(1.0, (next - t) * 1000.0)); continue; }
        next = std::max(next + 0.02, t - 0.1);
        for (int i = 0; i < n; ++i) {
            int16_t v = (int16_t)(8000.0 * sin(phase));
            phase += 2.0 * 3.14159265358979 * 440.0 / kAudioRate;
            for (int k = 0; k < kAudioChannels; ++k) c[(size_t)i * kAudioChannels + k] = v;
        }
        if (phase > 6.283185307179586) phase -= 6.283185307179586 * floor(phase / 6.283185307179586);
        if (PeerCount(h)) { PushAudio(h, c); h->audioSent++; }
    }
}

static void AudioLoop() {
    HostState* h = gHost;
    if (h->opt.testSource) { TestToneLoop(h); h->audioDone = true; return; }
    CoInitializeEx(nullptr, COINIT_MULTITHREADED);
    std::vector<int16_t> chunk;
    const size_t chunkSamples = kAudioRate / 50 * kAudioChannels;  // 20 ms
    while (!h->stop) {
        DWORD pid = h->gamePid;
        if (!pid || PeerCount(h) == 0) { Sleep(200); continue; }
        std::wstring err;
        IAudioClient* ac = ActivateProcessLoopback(pid, err);
        IAudioCaptureClient* cap = nullptr;
        HANDLE ev = CreateEventW(nullptr, FALSE, FALSE, nullptr);
        bool ok = false;
        if (ac) {
            WAVEFORMATEX wf = {};
            wf.wFormatTag = WAVE_FORMAT_PCM;
            wf.nChannels = kAudioChannels;
            wf.nSamplesPerSec = kAudioRate;
            wf.wBitsPerSample = 16;
            wf.nBlockAlign = wf.nChannels * wf.wBitsPerSample / 8;
            wf.nAvgBytesPerSec = wf.nSamplesPerSec * wf.nBlockAlign;
            HRESULT hr = ac->Initialize(AUDCLNT_SHAREMODE_SHARED,
                                        AUDCLNT_STREAMFLAGS_LOOPBACK | AUDCLNT_STREAMFLAGS_EVENTCALLBACK, 2000000, 0, &wf,
                                        nullptr);
            if (SUCCEEDED(hr)) hr = ac->SetEventHandle(ev);
            if (SUCCEEDED(hr)) hr = ac->GetService(__uuidof(IAudioCaptureClient), (void**)&cap);
            if (SUCCEEDED(hr)) hr = ac->Start();
            ok = SUCCEEDED(hr);
            if (!ok) {
                wchar_t b[64];
                swprintf(b, 64, L"start failed (0x%08lX)", (unsigned long)hr);
                err = b;
            }
        }
        if (!ok) {
            {
                std::lock_guard<std::mutex> lk(h->mu);
                h->audioError = err;
            }
            h->audioState = 2;
            Log(L"netplay: no game sound for the players: %s", err.c_str());
            Notify(h);
            Rel(cap);
            Rel(ac);
            CloseHandle(ev);
            break;  // not possible on this PC: do not try again every second
        }
        if (h->audioState != 1) { h->audioState = 1; Log(L"netplay: game sound captured"); Notify(h); }
        chunk.clear();
        while (!h->stop && h->gamePid == pid) {
            WaitForSingleObject(ev, 100);
            UINT32 pkt = 0;
            bool fail = false;
            while (SUCCEEDED(cap->GetNextPacketSize(&pkt)) && pkt) {
                BYTE* data = nullptr;
                UINT32 frames = 0;
                DWORD flags = 0;
                if (FAILED(cap->GetBuffer(&data, &frames, &flags, nullptr, nullptr))) { fail = true; break; }
                size_t n = (size_t)frames * kAudioChannels;
                if (flags & AUDCLNT_BUFFERFLAGS_SILENT) chunk.insert(chunk.end(), n, 0);
                else chunk.insert(chunk.end(), (const int16_t*)data, (const int16_t*)data + n);
                cap->ReleaseBuffer(frames);
                while (chunk.size() >= chunkSamples) {
                    std::vector<int16_t> c(chunk.begin(), chunk.begin() + chunkSamples);
                    chunk.erase(chunk.begin(), chunk.begin() + chunkSamples);
                    if (PeerCount(h)) { PushAudio(h, c); h->audioSent++; }
                }
            }
            if (fail) break;
        }
        ac->Stop();
        Rel(cap);
        Rel(ac);
        CloseHandle(ev);
    }
    CoUninitialize();
    h->audioDone = true;
}

static void ReapPeer(HostState* h, const std::shared_ptr<Peer>& p) {
    p->dead = true;
    p->cv.notify_all();
    p2p::Stream* st;
    { std::lock_guard<std::mutex> lk(p->mu); st = p->s.get(); }
    if (st) st->Shutdown();
    if (p->reader.joinable()) p->reader.join();
    if (p->writer.joinable()) p->writer.join();
    { std::lock_guard<std::mutex> lk(p->mu); p->s.reset(); }
    if (p->slot >= 0) {
        RepainNetSlot& sl = h->sh->slot[p->slot];
        InterlockedExchange(&sl.active, 0);
        SlotWritePad(sl, RepainNetPad{});
    }
    Log(L"netplay: %s left", W(p->addr).c_str());
}

static void WriteHostStatus(HostState* h) {
    std::string j = "{\"port\":" + std::to_string(h->set.port) + ",\"players\":[";
    {
        std::lock_guard<std::mutex> lk(h->mu);
        bool first = true;
        for (auto& p : h->peers) {
            if (!first) j += ",";
            first = false;
            j += "{\"slot\":" + std::to_string(p->slot + 1) + ",\"address\":" + JsonStr(p->addr) +
                 ",\"controller\":" + std::to_string(p->lastIndex >= 0 ? p->lastIndex + 1 : 0) +
                 ",\"codec\":" + JsonStr(p->h264 ? "h264" : "jpeg") + ",\"kbps\":" + std::to_string(p->kbps) +
                 ",\"dead\":" + (p->dead ? "true" : "false") + "}";
        }
    }
    j += "],\"framesSent\":" + std::to_string(h->framesSent.load()) + ",\"audioSent\":" + std::to_string(h->audioSent.load()) +
         ",\"audioState\":" + std::to_string(h->audioState.load()) + ",\"joinsEver\":" + std::to_string(h->joinsEver.load()) +
         ",\"refusals\":" + std::to_string(h->refusals.load()) + ",\"proxySeenMsAgo\":" +
         std::to_string(h->sh->proxySeen ? (long)(GetTickCount() - (DWORD)h->sh->proxySeen) : -1L) +
         ",\"stopping\":" + (h->stop ? "true" : "false");
    if (h->online) {
        p2p::HostInfo oi = h->online->Info();
        j += ",\"code\":" + JsonStr(oi.code) + ",\"rendezvous\":" + JsonStr(U8(oi.rendezvous)) + ",\"upnp\":" +
             JsonStr(U8(oi.upnp)) + ",\"public\":" + JsonStr(U8(oi.publicAddr)) + ",\"onlineJoins\":" + std::to_string(oi.joins);
    }
    j += "}\n";
    WriteFileAtomic(h->opt.statusFile, j);
}

static void ServiceLoop() {
    HostState* h = gHost;
    double nextStatus = 0;
    while (!h->stop) {
        if (!h->opt.statusFile.empty() && NowS() >= nextStatus) { WriteHostStatus(h); nextStatus = NowS() + 0.5; }
        InterlockedExchange(&h->sh->heartbeat, (LONG)GetTickCount());
        std::vector<std::shared_ptr<Peer>> gone;
        bool changed = false;
        {
            std::lock_guard<std::mutex> lk(h->mu);
            int players = 1 + (int)h->peers.size();
            for (auto it = h->peers.begin(); it != h->peers.end();) {
                std::shared_ptr<Peer> p = *it;
                if (!p->ready) { ++it; continue; }   // still joining: the handshake owns it
                if (p->dead) { gone.push_back(p); it = h->peers.erase(it); changed = true; continue; }
                RepainNetSlot& sl = h->sh->slot[p->slot];
                long idx = sl.xinputIndex;
                if (idx != p->lastIndex) {
                    p->lastIndex = idx;
                    int32_t info[2] = {idx >= 0 ? (int32_t)idx + 1 : 0, players};
                    PushCtrl(*p, MakeMsg(MSG_INFO, info, 8));
                    changed = true;
                }
                long rs = sl.rumbleSeq;
                if (rs != p->lastRumbleSeq) {
                    p->lastRumbleSeq = rs;
                    uint32_t v = (uint32_t)sl.rumble;
                    uint16_t mot[2] = {(uint16_t)(v >> 16), (uint16_t)(v & 0xFFFF)};
                    PushCtrl(*p, MakeMsg(MSG_RUMBLE, mot, 4));
                }
                ++it;
            }
            if (changed) {  // tell everyone how many play now
                int32_t n = 1 + (int)h->peers.size();
                for (auto& p : h->peers) {
                    int32_t info[2] = {p->lastIndex >= 0 ? (int32_t)p->lastIndex + 1 : 0, n};
                    PushCtrl(*p, MakeMsg(MSG_INFO, info, 8));
                }
            }
        }
        for (auto& p : gone) ReapPeer(h, p);
        if (changed) Notify(h);
        Sleep(15);
    }
}

static std::condition_variable gHostCv;   // gHost became null (a session finished closing)

bool StartHost(HWND notify, const Settings& s, const std::wstring& proxyDll, const HostOptions& o, std::wstring& err) {
    std::unique_lock<std::mutex> g(gHostMx);
    // the last session may still be closing on its own thread (StopHost): wait a little for it
    if (gHost && gHost->stopping) gHostCv.wait_for(g, std::chrono::seconds(10), [] { return gHost == nullptr; });
    if (gHost) { err = gHost->stopping ? L"The last game is still closing: try again in a few seconds." : L"Already hosting."; return false; }
    if (!WsaInit()) { err = L"Windows networking (Winsock) is not available."; return false; }
    HostState* h = new HostState();
    h->notify = notify;
    h->set = s;
    h->opt = o;
    h->proxyOk = o.testSource || GetFileAttributesW(proxyDll.c_str()) != INVALID_FILE_ATTRIBUTES;
    h->audioState = s.sound ? 0 : 3;
    h->addresses = LocalAddresses();
    {
        char v[8];
        if (GetEnvironmentVariableA("REPAIN_NET_JPEG", v, sizeof v) && v[0] == '1') h->h264Allowed = false;
    }

    h->map = CreateFileMappingW(INVALID_HANDLE_VALUE, nullptr, PAGE_READWRITE, 0, sizeof(RepainNetShared),
                                REPAIN_NET_SHARED_NAME);
    if (!h->map) { err = L"Could not create the shared memory for the controllers."; delete h; return false; }
    h->sh = (RepainNetShared*)MapViewOfFile(h->map, FILE_MAP_ALL_ACCESS, 0, 0, sizeof(RepainNetShared));
    if (!h->sh) { CloseHandle(h->map); err = L"Could not map the shared memory."; delete h; return false; }
    memset((void*)h->sh, 0, sizeof(RepainNetShared));
    for (auto& sl : h->sh->slot) sl.xinputIndex = -1;
    h->sh->magic = REPAIN_NET_SHARED_MAGIC;
    h->sh->version = REPAIN_NET_SHARED_VERSION;
    h->sh->heartbeat = (LONG)GetTickCount();
    h->sh->hideRealPads = o.hideHostPads ? 1 : 0;
    auto fail = [&](const std::wstring& e) {
        err = e;
        if (h->listener != INVALID_SOCKET) closesocket(h->listener);
        h->online.reset();
        UnmapViewOfFile(h->sh);
        CloseHandle(h->map);
        delete h;
        return false;
    };

    if (s.online) {
        // Join code: players come only through the code (UDP, sealed with keys from the code, p2p.h). No TCP
        // port is opened: anyone who could reach it would join without the code.
        std::wstring oerr;
        // its threads (UDP mux, brokers, gather, punch) can throw when Windows is out of resources: a failed
        // start, not an exception through the window procedure
        try { h->online = p2p::StartOnlineHost(s.port, std::string(), oerr); }
        catch (...) { h->online.reset(); if (oerr.empty()) oerr = L"could not start its threads"; }
        if (!h->online)
            return fail(L"Cannot host with a join code: " + oerr + L".\n\nPick another port, or turn off \"join code\" in "
                        L"MULTIPLAYER to host by address.");
        h->onlineCode = W(h->online->Info().code);
    } else {
        // By address (LAN, VPN, port forward): a TCP port, as before. Anyone who can reach it can join, like a
        // LAN game: the MULTIPLAYER dialog says so.
        h->listener = socket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
        sockaddr_in a = {};
        a.sin_family = AF_INET;
        a.sin_port = htons(s.port);
        a.sin_addr.s_addr = INADDR_ANY;
        BOOL excl = TRUE;
        setsockopt(h->listener, SOL_SOCKET, SO_EXCLUSIVEADDRUSE, (const char*)&excl, sizeof excl);
        if (h->listener == INVALID_SOCKET || bind(h->listener, (sockaddr*)&a, sizeof a) != 0 || listen(h->listener, 8) != 0) {
            wchar_t b[200];
            swprintf(b, 200, L"Cannot use TCP port %u (error %d). Another program may use it: pick another port.",
                     (unsigned)s.port, WSAGetLastError());
            return fail(b);
        }
    }
    gHost = h;
    try {
        if (h->listener != INVALID_SOCKET) h->acceptT = std::thread(AcceptLoop);
        if (h->online) h->onlineT = std::thread(OnlineAcceptLoop);
        h->serviceT = std::thread(ServiceLoop);
        h->captureT = std::thread(CaptureLoop);
        if (!o.testSource || GetEnvironmentVariableW(L"REPAIN_TEST_PANEL", nullptr, 0)) h->panelT = std::thread(PanelThread, h);
        if (s.sound) h->audioT = std::thread(AudioLoop);
    } catch (const std::exception&) {
        // a thread could not start: stop the ones that did (rare: Windows out of resources)
        g.unlock();
        h->stopping = true;
        StopHostWork(h);
        err = L"Windows could not start the hosting threads.";
        return false;
    }
    if (h->online)
        Log(L"netplay: hosting with a join code on UDP port %u (no TCP port), quality %d, sound %d, xinput proxy %s%s%s",
            (unsigned)s.port, s.quality, (int)s.sound, h->proxyOk ? L"present" : L"MISSING",
            o.testSource ? L", TEST SOURCE" : L"", o.hideHostPads ? L", host controllers 2-4 hidden from the game" : L"");
    else
        Log(L"netplay: hosting on TCP port %u (addresses %s), quality %d, sound %d, xinput proxy %s%s%s", (unsigned)s.port,
            h->addresses.c_str(), s.quality, (int)s.sound, h->proxyOk ? L"present" : L"MISSING",
            o.testSource ? L", TEST SOURCE" : L"", o.hideHostPads ? L", host controllers 2-4 hidden from the game" : L"");
    return true;
}

// Ends a session: say goodbye, stop every thread, give the UPnP mapping back. Runs on its own thread (StopHost) so
// the launcher window never waits for it: the joins and the router's answers can take seconds.
static void StopHostWork(HostState* h) {
    // say goodbye, give the writers a moment to send it
    {
        std::lock_guard<std::mutex> lk(h->mu);
        static const char bye[] = "The host closed the game.";
        for (auto& p : h->peers) PushCtrl(*p, MakeMsg(MSG_BYE, bye, (uint32_t)strlen(bye)));
    }
    Sleep(300);
    h->stop = true;
    if (h->listener != INVALID_SOCKET) closesocket(h->listener);
    if (h->acceptT.joinable()) h->acceptT.join();
    if (h->onlineT.joinable()) h->onlineT.join();
    if (h->online) h->online->Stop();   // closes the UDP port for new players, removes the UPnP mapping
    if (h->serviceT.joinable()) h->serviceT.join();
    {
        HWND pw;
        { std::lock_guard<std::mutex> lk(h->mu); pw = h->panel; }
        if (pw) PostMessageW(pw, WM_CLOSE, 0, 0);
        if (h->panelT.joinable()) h->panelT.join();
    }
    bool clean = JoinFor(h->captureT, h->captureDone, 3000);
    clean = JoinFor(h->audioT, h->audioDone, 6000) && clean;
    if (!clean) Log(L"netplay: a capture thread did not stop in time (game window not answering), left behind");
    // a player in the middle of joining: the handshake times out within kSocketTimeoutMs
    for (int i = 0; i < kSocketTimeoutMs / 20 + 50 && h->handshakes > 0; ++i) Sleep(20);
    std::vector<std::shared_ptr<Peer>> peers;
    {
        std::lock_guard<std::mutex> lk(h->mu);
        peers.swap(h->peers);
    }
    for (auto& p : peers)
        if (p->ready) ReapPeer(h, p);   // a peer not ready belongs to a handshake that did not end: left to it
    if (!h->opt.statusFile.empty()) WriteHostStatus(h);  // "stopping": true, no players
    h->online.reset();
    // the proxy stops using the block when the heartbeat is old: make it old now
    InterlockedExchange(&h->sh->heartbeat, (LONG)(GetTickCount() - 10 * REPAIN_NET_HEARTBEAT_MS));
    UnmapViewOfFile(h->sh);
    CloseHandle(h->map);
    bool canFree = clean && h->handshakes == 0;
    {
        std::lock_guard<std::mutex> g(gHostMx);
        if (gHost == h) gHost = nullptr;
    }
    gHostCv.notify_all();
    if (canFree) delete h;  // else leak the small state rather than free it under a thread
    Log(L"netplay: hosting stopped");
}

void StopHost() {
    HostState* h;
    {
        std::lock_guard<std::mutex> g(gHostMx);
        h = gHost;
        if (!h || h->stopping) return;
        h->stopping = true;
    }
    try {
        std::thread(StopHostWork, h).detach();
    } catch (const std::exception&) {
        StopHostWork(h);   // no thread to spare: close it here
    }
}

bool WaitHostStopped(int ms) {
    std::unique_lock<std::mutex> g(gHostMx);
    return gHostCv.wait_for(g, std::chrono::milliseconds(ms), [] { return gHost == nullptr; });
}


// ---------------------------------------------------------------------------------------------------------------
// The host's network panel: a small see-through box over the game's top-left corner with each player's ping, FPS
// and bandwidth as the player sees them (sent with their PING). Not in the friends' picture (the capture takes
// the game window only). Ctrl+Shift+N (the launcher's hot key) shows / hides it.
// ---------------------------------------------------------------------------------------------------------------
static std::wstring PanelText(HostState* h) {
    std::wstring t = L"REPAIN host";
    if (!h->onlineCode.empty()) t += L"   code " + h->onlineCode;
    t += L"   (Ctrl+Shift+N hides)";
    std::vector<std::shared_ptr<Peer>> ps;
    { std::lock_guard<std::mutex> lk(h->mu); ps = h->peers; }
    std::sort(ps.begin(), ps.end(), [](const std::shared_ptr<Peer>& a, const std::shared_ptr<Peer>& b) { return a->slot < b->slot; });
    if (ps.empty()) t += L"\nno players yet";
    double now = NowS();
    for (auto& p : ps) {
        float ping, fps, mbps;
        double rt;
        std::wstring codec;
        int kbps;
        { std::lock_guard<std::mutex> lk(p->mu); ping = p->rPing; fps = p->rFps; mbps = p->rMbps; rt = p->rTime; codec = p->codec; kbps = p->kbps; }
        wchar_t b[320];
        long idx = p->lastIndex;
        std::wstring who = idx >= 0 ? L"P" + std::to_wstring(idx + 1)                     // controller the game uses
                         : L"friend " + std::to_wstring(p->slot + 1);                        // not placed yet
        std::wstring addr = W(p->addr);
        size_t paren = addr.find(L" (");
        if (paren != std::wstring::npos) addr.resize(paren);
        if (rt > 0 && now - rt < 4.0)
            swprintf(b, 320, L"\n%ls  %ls   ping %d ms   %.0f FPS   %.1f Mbit/s   %ls", who.c_str(), addr.c_str(),
                     ping >= 0 ? (int)(ping + 0.5f) : -1, fps, mbps, p->h264 ? L"H.264" : L"JPEG");
        else
            swprintf(b, 320, L"\n%ls  %ls   (no report: older player build, or the link is stalled)", who.c_str(), addr.c_str());
        t += b;
        (void)codec;
        if (kbps > 0) { swprintf(b, 320, L"  (sending %d kbit/s)", kbps); t += b; }
    }
    return t;
}

static LRESULT CALLBACK PanelProc(HWND w, UINT m, WPARAM wp, LPARAM lp) {
    HostState* h = (HostState*)GetWindowLongPtrW(w, GWLP_USERDATA);
    switch (m) {
    case WM_TIMER: {
        if (!h || h->stop) { DestroyWindow(w); return 0; }
        HWND game = h->gameWnd.load();
        static const bool anyFocus = GetEnvironmentVariableW(L"REPAIN_TEST_PANEL", nullptr, 0) != 0;  // tests
        bool show = h->panelOn && game && IsWindow(game) && !IsIconic(game) && (anyFocus || GetForegroundWindow() == game);
        if (!show) { ShowWindow(w, SW_HIDE); return 0; }
        std::wstring text = PanelText(h);
        HDC dc = GetDC(w);
        HFONT f = (HFONT)GetWindowLongPtrW(w, 0);
        HGDIOBJ old = SelectObject(dc, f);
        RECT rc = {0, 0, 2000, 2000};
        DrawTextW(dc, text.c_str(), -1, &rc, DT_CALCRECT | DT_NOPREFIX);
        SelectObject(dc, old);
        ReleaseDC(w, dc);
        POINT pt = {12, 12};
        ClientToScreen(game, &pt);
        delete (std::wstring*)RemovePropW(w, L"t");
        SetPropW(w, L"t", (HANDLE)new std::wstring(text));   // for WM_PAINT
        SetWindowPos(w, HWND_TOPMOST, pt.x, pt.y, rc.right + 20, rc.bottom + 12, SWP_NOACTIVATE | SWP_SHOWWINDOW);
        InvalidateRect(w, nullptr, TRUE);
        return 0;
    }
    case WM_PAINT: {
        PAINTSTRUCT ps;
        HDC dc = BeginPaint(w, &ps);
        RECT r;
        GetClientRect(w, &r);
        HBRUSH bg = CreateSolidBrush(RGB(16, 16, 20));
        FillRect(dc, &r, bg);
        DeleteObject(bg);
        std::wstring* t = (std::wstring*)GetPropW(w, L"t");
        if (t) {
            HGDIOBJ old = SelectObject(dc, (HFONT)GetWindowLongPtrW(w, 0));
            SetBkMode(dc, TRANSPARENT);
            SetTextColor(dc, RGB(235, 235, 235));
            RECT tr = {10, 6, r.right, r.bottom};
            DrawTextW(dc, t->c_str(), -1, &tr, DT_NOPREFIX);
            SelectObject(dc, old);
        }
        EndPaint(w, &ps);
        return 0;
    }
    case WM_ERASEBKGND: return 1;
    case WM_HOTKEY:
        if (h) {
            h->panelOn = !h->panelOn;
            Log(L"netplay: network panel %s", h->panelOn ? L"shown" : L"hidden");
            SendMessageW(w, WM_TIMER, 1, 0);
        }
        return 0;
    case WM_DESTROY: {
        UnregisterHotKey(w, 1);
        std::wstring* t = (std::wstring*)RemovePropW(w, L"t");
        delete t;
        DeleteObject((HFONT)GetWindowLongPtrW(w, 0));
        PostQuitMessage(0);
        return 0;
    }
    }
    return DefWindowProcW(w, m, wp, lp);
}

static void PanelThread(HostState* h) {
    WNDCLASSW wc = {};
    wc.lpfnWndProc = PanelProc;
    wc.hInstance = GetModuleHandleW(nullptr);
    wc.lpszClassName = L"REPAINNetPanel";
    wc.cbWndExtra = sizeof(LONG_PTR);
    wc.hCursor = LoadCursor(nullptr, IDC_ARROW);
    RegisterClassW(&wc);
    HWND w = CreateWindowExW(WS_EX_TOPMOST | WS_EX_LAYERED | WS_EX_TRANSPARENT | WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE,
                             wc.lpszClassName, L"REPAIN network", WS_POPUP, 0, 0, 10, 10, nullptr, nullptr,
                             wc.hInstance, nullptr);
    if (!w) return;
    SetLayeredWindowAttributes(w, 0, 200, LWA_ALPHA);
    HFONT f = CreateFontW(-15, 0, 0, 0, FW_SEMIBOLD, 0, 0, 0, DEFAULT_CHARSET, 0, 0, CLEARTYPE_QUALITY, FIXED_PITCH,
                          L"Consolas");
    SetWindowLongPtrW(w, 0, (LONG_PTR)f);
    SetWindowLongPtrW(w, GWLP_USERDATA, (LONG_PTR)h);
    { std::lock_guard<std::mutex> lk(h->mu); h->panel = w; }
    SetTimer(w, 1, 500, nullptr);
    if (!RegisterHotKey(w, 1, MOD_CONTROL | MOD_SHIFT | 0x4000 /*MOD_NOREPEAT*/, 'N'))
        Log(L"netplay: Ctrl+Shift+N is taken by another program; the network panel stays on");
    MSG m;
    while (GetMessageW(&m, nullptr, 0, 0) > 0) DispatchMessageW(&m);
}


bool Hosting() {
    std::lock_guard<std::mutex> g(gHostMx);
    return gHost != nullptr && !gHost->stopping;
}

std::wstring HostCode() {
    std::lock_guard<std::mutex> g(gHostMx);
    return gHost && !gHost->stopping ? gHost->onlineCode : std::wstring();
}

std::wstring HostStatus() {
    std::lock_guard<std::mutex> g(gHostMx);
    HostState* h = gHost;
    if (!h) return std::wstring();
    if (h->stopping) return L"Closing the multiplayer game...";
    std::wstring s;
    if (h->online) {
        p2p::HostInfo oi = h->online->Info();
        s = L"Join code " + W(oi.code) + L" [" + oi.rendezvous + L"]";
    } else {
        s = L"Hosting on port " + std::to_wstring(h->set.port);
    }
    std::vector<int> ctl;
    {
        std::lock_guard<std::mutex> lk(h->mu);
        for (auto& p : h->peers) ctl.push_back(p->lastIndex >= 0 ? (int)p->lastIndex + 1 : 0);
    }
    if (ctl.empty()) {
        s += L": waiting for players";
        if (!h->addresses.empty()) s += L" (this PC: " + h->addresses + L")";
    } else {
        s += L": " + std::to_wstring(ctl.size()) + (ctl.size() == 1 ? L" player joined (controller " : L" players joined (controllers ");
        for (size_t i = 0; i < ctl.size(); ++i) {
            if (i) s += L", ";
            s += ctl[i] ? std::to_wstring(ctl[i]) : std::wstring(L"?");
        }
        s += L")";
        int h264 = 0, kb = 0;
        {
            std::lock_guard<std::mutex> lk(h->mu);
            for (auto& p : h->peers) if (p->h264) { h264++; kb = std::max(kb, p->kbps); }
        }
        wchar_t b[96];
        if (h264 && kb) swprintf(b, 96, L", H.264 up to %.1f Mbit/s each", kb / 1000.0);
        else swprintf(b, 96, L", %.1f Mbit/s each", h->mbps.load());
        if (h264 || h->mbps > 0) s += b;
    }
    if (!h->proxyOk) s += L". xinput1_4.dll is missing in port\\build760: their controllers do not work";
    else if (!h->haveWindow) s += L". Waiting for the game window";
    if (h->audioState == 2) s += L". No sound for them (needs Windows 10 2004 or later)";
    return s;
}

// ---------------------------------------------------------------------------------------------------------------
// Join
// ---------------------------------------------------------------------------------------------------------------
// The sound: waveOut with a short queue. Underrun -> wait for 60 ms of sound before playing again; more than
// 250 ms queued -> drop the new piece (the picture and the sound stay close to the host).
class SoundOut {
public:
    ~SoundOut() { Close(); }
    void Play(const int16_t* pcm, size_t samples, uint32_t rate, uint16_t ch) {
        if (!dev && !Open(rate, ch)) return;
        if (rate != rate_ || ch != ch_) return;
        Reap();
        double queuedMs = queuedFrames_ * 1000.0 / rate_;
        if (queuedMs > 250) return;
        Buf* b = new Buf();
        b->data.assign(pcm, pcm + samples);
        b->h.lpData = (LPSTR)b->data.data();
        b->h.dwBufferLength = (DWORD)(samples * sizeof(int16_t));
        if (waveOutPrepareHeader(dev, &b->h, sizeof b->h) != MMSYSERR_NOERROR) { delete b; return; }
        if (queued_.empty() && !paused_) { waveOutPause(dev); paused_ = true; }  // underrun: build up again
        if (waveOutWrite(dev, &b->h, sizeof b->h) != MMSYSERR_NOERROR) {
            waveOutUnprepareHeader(dev, &b->h, sizeof b->h);
            delete b;
            return;
        }
        queued_.push_back(b);
        queuedFrames_ += samples / ch_;
        if (paused_ && queuedFrames_ * 1000.0 / rate_ >= 60) { waveOutRestart(dev); paused_ = false; }
    }
    void Close() {
        if (!dev) return;
        waveOutReset(dev);
        Reap();
        waveOutClose(dev);
        dev = nullptr;
    }

private:
    struct Buf { WAVEHDR h = {}; std::vector<int16_t> data; };
    HWAVEOUT dev = nullptr;
    uint32_t rate_ = 0;
    uint16_t ch_ = 0;
    std::deque<Buf*> queued_;
    size_t queuedFrames_ = 0;
    bool paused_ = false;
    bool Open(uint32_t rate, uint16_t ch) {
        WAVEFORMATEX wf = {};
        wf.wFormatTag = WAVE_FORMAT_PCM;
        wf.nChannels = ch;
        wf.nSamplesPerSec = rate;
        wf.wBitsPerSample = 16;
        wf.nBlockAlign = (WORD)(ch * 2);
        wf.nAvgBytesPerSec = rate * wf.nBlockAlign;
        if (waveOutOpen(&dev, WAVE_MAPPER, &wf, 0, 0, CALLBACK_NULL) != MMSYSERR_NOERROR) { dev = nullptr; return false; }
        rate_ = rate;
        ch_ = ch;
        return true;
    }
    void Reap() {
        while (!queued_.empty() && (queued_.front()->h.dwFlags & WHDR_DONE)) {
            Buf* b = queued_.front();
            queued_.pop_front();
            queuedFrames_ -= b->data.size() / ch_;
            waveOutUnprepareHeader(dev, &b->h, sizeof b->h);
            delete b;
        }
    }
};

struct JoinState {
    std::mutex mu;
    std::vector<uint8_t> image;
    int w = 0, h = 0;
    std::wstring status = L"Connecting...";
    int controller = 0, players = 0;
    double fps = 0, mbps = 0, pingMs = -1;
    std::atomic<bool> quit{false}, connected{false}, overlay{true};
    HWND hwnd = nullptr, notify = nullptr;
    std::wstring address;
    uint16_t port = 0;
    SOCKET sock = INVALID_SOCKET;            // while connecting by address (CloseJoin wakes it)
    std::atomic<p2p::Stream*> stream{nullptr};
    std::string code;                        // joining with a code (p2p.h) instead of an address
    std::thread ui;
    bool fullscreen = false;
    WINDOWPLACEMENT place = {sizeof(WINDOWPLACEMENT)};
    std::atomic<int> padIndex{-1};
    JoinOptions opt;
    // what this player received (the report file, for tests)
    std::string state = "connecting", reason;
    int slot = 0;
    uint32_t frames = 0, frameErrors = 0, lastFrame = 0, audioChunks = 0, rumbleCount = 0;
    double audioRms = 0;
    uint16_t rumbleL = 0, rumbleR = 0;
    // the picture: Direct3D 11 + shader chain, or GDI
    Presenter* pres = nullptr;
    bool effects = true;
    std::string presenter = "gdi", presChain;  // for the report (under mu)
    std::string codec;                          // "h264" / "jpeg": the last picture's
    int presPasses = 0;
};
static JoinState* gJoin = nullptr;

static void WriteJoinReport(JoinState* j) {
    if (j->opt.reportFile.empty()) return;
    std::string r;
    {
        std::lock_guard<std::mutex> lk(j->mu);
        char b[1024];
        snprintf(b, sizeof b,
                 "{\"bot\":%d,\"state\":%s,\"reason\":%s,\"slot\":%d,\"controller\":%d,\"players\":%d,"
                 "\"frames\":%u,\"frameErrors\":%u,\"lastFrame\":%u,\"audioChunks\":%u,\"audioRms\":%.1f,"
                 "\"rumbleCount\":%u,\"rumbleL\":%u,\"rumbleR\":%u,\"pingMs\":%.1f,\"fps\":%.1f,\"mbps\":%.2f,"
                 "\"presenter\":%s,\"passes\":%d,\"chain\":%s,\"codec\":%s}\n",
                 j->opt.bot, JsonStr(j->state).c_str(), JsonStr(j->reason).c_str(), j->slot, j->controller, j->players,
                 j->frames, j->frameErrors, j->lastFrame, j->audioChunks, j->audioRms, j->rumbleCount, (unsigned)j->rumbleL,
                 (unsigned)j->rumbleR, j->pingMs, j->fps, j->mbps, JsonStr(j->presenter).c_str(), j->presPasses,
                 JsonStr(j->presChain).c_str(), JsonStr(j->codec).c_str());
        r = b;
    }
    WriteFileAtomic(j->opt.reportFile, r);
}

static void SetJoinState(const char* state, const std::wstring& reason) {
    std::lock_guard<std::mutex> lk(gJoin->mu);
    gJoin->state = state;
    gJoin->reason = U8(reason);
}

// A bot's pad (JoinOptions::bot): LX = bot id x 1000, LY = a counter (10 per second), RX = GetTickCount() & 0x7FFF
// (the test reads the delay from it), RY = 0x5A5A, A pressed every other half second.
static RepainNetPad BotPad(int bot) {
    RepainNetPad p = {};
    double t = NowS();
    p.buttons = ((int)(t * 2) & 1) ? XINPUT_GAMEPAD_A : 0;
    p.lx = (int16_t)(bot * 1000);
    p.ly = (int16_t)((int)(t * 10) & 0x7FFF);
    p.rx = (int16_t)(GetTickCount() & 0x7FFF);
    p.ry = 0x5A5A;
    return p;
}

static void SetJoinStatus(const std::wstring& s) {
    { std::lock_guard<std::mutex> lk(gJoin->mu); gJoin->status = s; }
    if (gJoin->hwnd) InvalidateRect(gJoin->hwnd, nullptr, FALSE);
    Log(L"netplay join: %s", s.c_str());
}

// The join window's controller: padIndex 0..3 = an XInput controller, -1 = none (the keyboard).
static void SetPadRumble(int idx, WORD left, WORD right) {
    if (idx >= 0 && XI().setState) {
        XINPUT_VIBRATION v = {left, right};
        XI().setState((DWORD)idx, &v);
    }
}

static RepainNetPad ReadLocalPad(bool focused) {
    JoinState* j = gJoin;
    RepainNetPad p = {};
    if (j->opt.bot) return BotPad(j->opt.bot);
    XInputDll& xi = XI();
    if (xi.getState && j->opt.pad >= 0) {  // one fixed controller (several join windows on one PC)
        XINPUT_STATE st;
        j->padIndex = j->opt.pad;
        if (xi.getState((DWORD)j->opt.pad, &st) == ERROR_SUCCESS) {
            memcpy(&p, &st.Gamepad, sizeof p);
            return p;
        }
    } else if (xi.getState) {
        // polling empty XInput slots is slow: look for a controller only every second
        static double nextScan = 0;
        int idx = j->padIndex;
        XINPUT_STATE st;
        if (idx >= 0 && xi.getState((DWORD)idx, &st) == ERROR_SUCCESS) {
            memcpy(&p, &st.Gamepad, sizeof p);
            return p;
        }
        if (NowS() >= nextScan) {
            nextScan = NowS() + 1.0;
            j->padIndex = -1;
            for (DWORD i = 0; i < XUSER_MAX_COUNT; i++)
                if (xi.getState(i, &st) == ERROR_SUCCESS) {
                    j->padIndex = (int)i;
                    memcpy(&p, &st.Gamepad, sizeof p);
                    return p;
                }
        }
    }
    if (!focused) return p;
    // no controller: the keyboard, as REPAIN's own keyboard fallback
    auto down = [](int vk) { return (GetAsyncKeyState(vk) & 0x8000) != 0; };
    if (down(VK_UP)) p.buttons |= XINPUT_GAMEPAD_DPAD_UP;
    if (down(VK_DOWN)) p.buttons |= XINPUT_GAMEPAD_DPAD_DOWN;
    if (down(VK_LEFT)) p.buttons |= XINPUT_GAMEPAD_DPAD_LEFT;
    if (down(VK_RIGHT)) p.buttons |= XINPUT_GAMEPAD_DPAD_RIGHT;
    if (down('Z')) p.buttons |= XINPUT_GAMEPAD_A;
    if (down('X')) p.buttons |= XINPUT_GAMEPAD_B;
    if (down('A')) p.buttons |= XINPUT_GAMEPAD_X;
    if (down('S')) p.buttons |= XINPUT_GAMEPAD_Y;
    if (down('Q')) p.buttons |= XINPUT_GAMEPAD_LEFT_SHOULDER;
    if (down('W')) p.buttons |= XINPUT_GAMEPAD_RIGHT_SHOULDER;
    if (down(VK_RETURN)) p.buttons |= XINPUT_GAMEPAD_START;
    if (down(VK_TAB)) p.buttons |= XINPUT_GAMEPAD_BACK;
    if (down('1')) p.lt = 255;
    if (down('2')) p.rt = 255;
    if (p.buttons & XINPUT_GAMEPAD_DPAD_LEFT) p.lx = -32767;
    if (p.buttons & XINPUT_GAMEPAD_DPAD_RIGHT) p.lx = 32767;
    if (p.buttons & XINPUT_GAMEPAD_DPAD_UP) p.ly = 32767;
    if (p.buttons & XINPUT_GAMEPAD_DPAD_DOWN) p.ly = -32767;
    return p;
}

// connect() that gives up after timeoutMs or when `quit` turns true (closing the window while connecting).
static bool ConnectTimeout(SOCKET s, const sockaddr* a, int al, int timeoutMs, const std::atomic<bool>& quit) {
    u_long nb = 1;
    ioctlsocket(s, FIONBIO, &nb);
    bool ok = false;
    if (connect(s, a, al) == 0) ok = true;
    else if (WSAGetLastError() == WSAEWOULDBLOCK) {
        for (int waited = 0; waited < timeoutMs && !quit; waited += 200) {
            fd_set w, e;
            FD_ZERO(&w); FD_ZERO(&e);
            FD_SET(s, &w); FD_SET(s, &e);
            timeval tv = {0, 200000};
            int r = select(0, nullptr, &w, &e, &tv);
            if (r < 0 || FD_ISSET(s, &e)) break;
            if (r > 0 && FD_ISSET(s, &w)) { ok = true; break; }
        }
    }
    nb = 0;
    ioctlsocket(s, FIONBIO, &nb);
    return ok;
}

static void JoinNet() {
    JoinState* j = gJoin;
    CoInitializeEx(nullptr, COINIT_MULTITHREADED);
    IWICImagingFactory* wic = NewWic();
    SoundOut sound;
    std::unique_ptr<p2p::Stream> stream;
    if (!wic) { SetJoinStatus(L"Windows Imaging Component is not available."); SetJoinState("error", L"no WIC"); }
    else if (!j->code.empty()) {
        // online: find the host through the meeting points and open the path (no port forwarding)
        std::wstring err;
        stream = p2p::JoinWithCode(j->code, j->quit, [](const std::wstring& st) {
            SetJoinStatus(L"Join code: " + st + L"...");
        }, err);
        if (!stream && !j->quit) {
            SetJoinStatus(err);
            SetJoinState("error", err);
        }
    } else {
        std::string host = U8(j->address);
        char ps[16];
        snprintf(ps, sizeof ps, "%u", (unsigned)j->port);
        addrinfo hints = {};
        hints.ai_family = AF_INET;
        hints.ai_socktype = SOCK_STREAM;
        addrinfo* res = nullptr;
        if (getaddrinfo(host.c_str(), ps, &hints, &res) != 0 || !res) {
            SetJoinStatus(L"Cannot find the host \"" + j->address + L"\". Check the address.");
            SetJoinState("error", L"address not found");
        } else {
            SOCKET s = socket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
            j->sock = s;
            if (!ConnectTimeout(s, res->ai_addr, (int)res->ai_addrlen, 10000, j->quit)) {
                SetJoinState("error", L"cannot connect");
                if (!j->quit)
                    SetJoinStatus(L"Cannot connect to " + j->address + L":" + std::to_wstring(j->port) +
                                  L". Is the host hosting, and is the port open (router forwarding, firewall)? "
                                  L"Joining with the host's code needs no open port.");
                closesocket(s);
            } else {
                TuneSocket(s);
                stream = p2p::TcpStream(s, host);
            }
            j->sock = INVALID_SOCKET;
            freeaddrinfo(res);
        }
    }
    if (stream) {
        p2p::Stream* s = stream.get();
        j->stream = s;
        // H.264 when this PC has a decoder (REPAIN_NET_JPEG=1: JPEG, for tests)
        std::wstring derr;
        std::unique_ptr<video::Decoder> dec;
        {
            char v[8];
            if (!(GetEnvironmentVariableA("REPAIN_NET_JPEG", v, sizeof v) && v[0] == '1')) dec = video::CreateDecoder(&derr);
        }
        uint32_t caps = dec ? kCapH264 : 0;
        char hello[12];
        memcpy(hello, "RPNJ", 4);
        memcpy(hello + 4, &kVersion, 4);
        memcpy(hello + 8, &caps, 4);
        char reply[16];
        uint32_t hv = 0, slot = 0, reason = 0;
        if (!SendAll(s, hello, 12) || !RecvAll(s, reply, 16) || memcmp(reply, "RPNH", 4) != 0) {
            SetJoinStatus(L"The host did not answer as a REPAIN host (another REPAIN version?).");
            SetJoinState("error", L"bad handshake");
        } else {
            memcpy(&hv, reply + 4, 4);
            memcpy(&slot, reply + 8, 4);
            memcpy(&reason, reply + 12, 4);
            if (!slot) {
                SetJoinStatus(reason == 1 ? L"The game is full: 3 players joined already."
                                          : L"The host runs another REPAIN version: both must use the same release.");
                SetJoinState("refused", reason == 1 ? L"full" : reason == 2 ? L"version" : L"stopping");
            } else {
                { std::lock_guard<std::mutex> lk(j->mu); j->slot = (int)slot; }
                SetJoinState("connected", L"");
                j->connected = true;
                SetJoinStatus(L"Connected. Waiting for the picture...");
                std::thread input([s, j] {
                    RepainNetPad last = {};
                    double lastT = 0, lastPing = 0;
                    while (!j->quit && j->connected) {
                        bool focused = GetForegroundWindow() == j->hwnd;
                        RepainNetPad p = ReadLocalPad(focused);
                        double t = NowS();
                        if (memcmp(&p, &last, sizeof p) != 0 || t - lastT >= 0.1) {
                            if (!SendMsg(s, MSG_PAD, &p, sizeof p)) break;
                            last = p;
                            lastT = t;
                        }
                        if (t - lastPing >= 1.0) {
                            // the time, then what this player sees (for the host's network panel)
                            uint8_t pb[20];
                            float v[3];
                            {
                                std::lock_guard<std::mutex> lk(j->mu);
                                v[0] = (float)j->pingMs; v[1] = (float)j->fps; v[2] = (float)j->mbps;
                            }
                            memcpy(pb, &t, 8);
                            memcpy(pb + 8, v, 12);
                            if (!SendMsg(s, MSG_PING, pb, 20)) break;
                            lastPing = t;
                        }
                        Sleep(8);
                    }
                    j->connected = false;
                });
                std::vector<uint8_t> body, img;
                uint8_t type;
                int decodeFails = 0;
                double lastKeyAsk = 0, lastPicture = NowS();
                double statT = NowS(), bytes = 0, reportT = 0;
                int frames = 0;
                std::wstring bye;
                while (!j->quit && RecvMsg(s, &type, body)) {
                    double t = NowS();
                    bytes += (double)body.size() + 5;
                    if (t >= reportT) { WriteJoinReport(j); reportT = t + 0.5; }
                    if (type == MSG_VIDEO && body.size() > 10) {
                        uint32_t num;
                        memcpy(&num, body.data(), 4);
                        int w = 0, h = 0;
                        bool failed = false, decoded = false;
                        if (dec) decoded = dec->Decode(body.data() + 10, body.size() - 10, img, &w, &h, &failed);
                        if (failed) {
                            // a decoder that keeps failing: ask for JPEG (once); else ask for a key frame
                            if (++decodeFails >= 3 && dec) {
                                Log(L"netplay join: the H.264 decoder failed, asking for JPEG");
                                dec.reset();
                                SendMsg(s, MSG_VIDEO_FAIL, nullptr, 0);
                            } else {
                                SendMsg(s, MSG_KEY, nullptr, 0);
                            }
                        } else if (!decoded && t - lastKeyAsk > 1.0 && t - lastPicture > 1.0) {
                            SendMsg(s, MSG_KEY, nullptr, 0);   // nothing comes out: start again from a key frame
                            lastKeyAsk = t;
                        }
                        {
                            std::lock_guard<std::mutex> lk(j->mu);
                            j->frames++;
                            j->codec = "h264";
                            uint32_t seen = 0;
                            bool bad = failed || (j->lastFrame && num <= j->lastFrame) ||
                                       (decoded && j->opt.bot && (!TestPictureNumber(img, w, h, &seen) || seen != num));
                            if (bad) j->frameErrors++;
                            j->lastFrame = num;
                        }
                        if (j->opt.slowMs > 0) Sleep((DWORD)j->opt.slowMs);
                        if (!decoded) continue;
                        lastPicture = t;
                        decodeFails = 0;
                        frames++;
                        std::lock_guard<std::mutex> lk(j->mu);
                        j->image.swap(img);
                        j->w = w;
                        j->h = h;
                        InvalidateRect(j->hwnd, nullptr, FALSE);
                    } else if (type == MSG_FRAME && body.size() > 4) {
                        int w = 0, h = 0;
                        uint32_t num;
                        memcpy(&num, body.data(), 4);
                        bool decoded = JpegDecode(wic, body.data() + 4, body.size() - 4, img, &w, &h);
                        {
                            std::lock_guard<std::mutex> lk(j->mu);
                            j->frames++;
                            j->codec = "jpeg";
                            uint32_t seen = 0;
                            // frames must arrive whole and in order (a slow link skips, never goes back);
                            // a bot also checks the test picture's own number
                            bool bad = !decoded || (j->lastFrame && num <= j->lastFrame) ||
                                       (j->opt.bot && (!TestPictureNumber(img, w, h, &seen) || seen != num));
                            if (bad) j->frameErrors++;
                            j->lastFrame = num;
                        }
                        if (j->opt.slowMs > 0) Sleep((DWORD)j->opt.slowMs);
                        if (!decoded) continue;
                        frames++;
                        std::lock_guard<std::mutex> lk(j->mu);
                        j->image.swap(img);
                        j->w = w;
                        j->h = h;
                        InvalidateRect(j->hwnd, nullptr, FALSE);
                    } else if (type == MSG_AUDIO && body.size() > 8) {
                        uint32_t rate;
                        uint16_t ch;
                        memcpy(&rate, body.data(), 4);
                        memcpy(&ch, body.data() + 4, 2);
                        size_t ns = (body.size() - 8) / 2;
                        const int16_t* pcm = (const int16_t*)(body.data() + 8);
                        if (j->opt.bot) {
                            double sum = 0;
                            for (size_t i = 0; i < ns; ++i) sum += (double)pcm[i] * pcm[i];
                            std::lock_guard<std::mutex> lk(j->mu);
                            j->audioRms = ns ? sqrt(sum / (double)ns) : 0;
                        }
                        { std::lock_guard<std::mutex> lk(j->mu); j->audioChunks++; }
                        if (j->opt.sound && ch >= 1 && ch <= 2 && rate >= 8000 && rate <= 192000)
                            sound.Play(pcm, ns, rate, ch);
                    } else if (type == MSG_RUMBLE && body.size() == 4) {
                        uint16_t m[2];
                        memcpy(m, body.data(), 4);
                        {
                            std::lock_guard<std::mutex> lk(j->mu);
                            j->rumbleL = m[0];
                            j->rumbleR = m[1];
                            j->rumbleCount++;
                        }
                        SetPadRumble(j->padIndex, m[0], m[1]);
                    } else if (type == MSG_INFO && body.size() == 8) {
                        int32_t info[2];
                        memcpy(info, body.data(), 8);
                        std::lock_guard<std::mutex> lk(j->mu);
                        j->controller = info[0];
                        j->players = info[1];
                    } else if (type == MSG_PONG && body.size() == 8) {
                        double sent;
                        memcpy(&sent, body.data(), 8);
                        std::lock_guard<std::mutex> lk(j->mu);
                        j->pingMs = (t - sent) * 1000.0;
                    } else if (type == MSG_BYE) {
                        bye = W(std::string(body.begin(), body.end()));
                        break;
                    }
                    if (t - statT >= 2.0) {
                        std::lock_guard<std::mutex> lk(j->mu);
                        j->fps = frames / (t - statT);
                        j->mbps = bytes * 8 / (t - statT) / 1e6;
                        statT = t;
                        bytes = 0;
                        frames = 0;
                    }
                }
                j->connected = false;
                s->Shutdown();
                input.join();
                SetPadRumble(j->padIndex, 0, 0);  // stop any rumble the game left on
                if (!bye.empty()) SetJoinState("bye", bye);
                else if (!j->quit) SetJoinState("lost", L"connection lost");
                if (!j->quit)
                    SetJoinStatus(!bye.empty() ? bye : L"The connection to the host was lost.");
            }
        }
        { std::lock_guard<std::mutex> lk(j->mu); j->stream = nullptr; }
        stream.reset();
    }
    sound.Close();
    Rel(wic);
    WriteJoinReport(j);
    CoUninitialize();
}

static void ToggleFullscreen(HWND h) {
    JoinState* j = gJoin;
    DWORD style = GetWindowLongW(h, GWL_STYLE);
    if (!j->fullscreen) {
        MONITORINFO mi = {sizeof mi};
        if (GetWindowPlacement(h, &j->place) && GetMonitorInfoW(MonitorFromWindow(h, MONITOR_DEFAULTTOPRIMARY), &mi)) {
            SetWindowLongW(h, GWL_STYLE, style & ~WS_OVERLAPPEDWINDOW);
            SetWindowPos(h, HWND_TOP, mi.rcMonitor.left, mi.rcMonitor.top, mi.rcMonitor.right - mi.rcMonitor.left,
                         mi.rcMonitor.bottom - mi.rcMonitor.top, SWP_NOOWNERZORDER | SWP_FRAMECHANGED);
            j->fullscreen = true;
        }
    } else {
        SetWindowLongW(h, GWL_STYLE, style | WS_OVERLAPPEDWINDOW);
        SetWindowPlacement(h, &j->place);
        SetWindowPos(h, nullptr, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_NOOWNERZORDER | SWP_FRAMECHANGED);
        j->fullscreen = false;
    }
}

static LRESULT CALLBACK JoinWndProc(HWND h, UINT m, WPARAM wp, LPARAM lp) {
    JoinState* j = gJoin;
    switch (m) {
    case WM_PAINT: {
        PAINTSTRUCT ps;
        HDC dc = BeginPaint(h, &ps);
        RECT r;
        GetClientRect(h, &r);
        int cw = std::max(1L, r.right), ch = std::max(1L, r.bottom);
        std::wstring line;
        bool haveImage = false, showText;
        std::vector<uint8_t> img;
        int iw = 0, ih = 0;
        {
            std::lock_guard<std::mutex> lk(j->mu);
            haveImage = !j->image.empty() && j->w > 0;
            if (haveImage && j->pres) { img = j->image; iw = j->w; ih = j->h; }  // a copy: the network thread swaps it
            wchar_t b[320];
            if (j->connected && haveImage) {
                std::wstring fx = !j->pres ? L"" : j->effects ? L"  |  F2 shaders: " + j->pres->ChainText() : L"  |  F2 shaders: off";
                swprintf(b, 320, L" Controller %ls  |  %d players  |  ping %ls  |  %.0f FPS  |  %.1f Mbit/s%ls  |  F11 full screen, F1 hide ",
                         j->controller ? std::to_wstring(j->controller).c_str() : L"?", j->players,
                         j->pingMs >= 0 ? (std::to_wstring((int)(j->pingMs + 0.5)) + L" ms").c_str() : L"-", j->fps, j->mbps,
                         fx.c_str());
                line = b;
            } else line = L" " + j->status + L" ";
            showText = j->overlay || !haveImage || !j->connected;
        }
        HFONT f = CreateFontW(-MulDiv(15, GetDpiForWindow(h), 96), 0, 0, 0, FW_SEMIBOLD, 0, 0, 0, DEFAULT_CHARSET, 0, 0,
                              CLEARTYPE_QUALITY, 0, L"Segoe UI");
        if (j->pres) {
            // the text box: white text on a dark box, drawn by GDI into a small bitmap, blended by the presenter
            std::vector<uint8_t> ovl;
            int ow = 0, oh = 0;
            if (showText) {
                HDC mem = CreateCompatibleDC(dc);
                HGDIOBJ of = SelectObject(mem, f);
                RECT tr = {0, 0, cw - 20, 0};
                DrawTextW(mem, line.c_str(), -1, &tr, DT_LEFT | DT_TOP | DT_WORDBREAK | DT_CALCRECT);
                ow = std::min((int)tr.right, cw - 20);
                oh = std::min((int)tr.bottom, ch - 20);
                if (ow > 0 && oh > 0) {
                    BITMAPINFO bi = {};
                    bi.bmiHeader.biSize = sizeof bi.bmiHeader;
                    bi.bmiHeader.biWidth = ow;
                    bi.bmiHeader.biHeight = -oh;
                    bi.bmiHeader.biPlanes = 1;
                    bi.bmiHeader.biBitCount = 32;
                    void* bits = nullptr;
                    HBITMAP dib = CreateDIBSection(mem, &bi, DIB_RGB_COLORS, &bits, nullptr, 0);
                    if (dib) {
                        HGDIOBJ ob = SelectObject(mem, dib);
                        RECT all = {0, 0, ow, oh};
                        FillRect(mem, &all, (HBRUSH)GetStockObject(BLACK_BRUSH));
                        SetBkMode(mem, TRANSPARENT);
                        SetTextColor(mem, RGB(255, 255, 255));
                        DrawTextW(mem, line.c_str(), -1, &all, DT_LEFT | DT_TOP | DT_WORDBREAK);
                        GdiFlush();
                        ovl.resize((size_t)ow * oh * 4);
                        const uint8_t* src = (const uint8_t*)bits;
                        for (size_t i = 0; i < (size_t)ow * oh; ++i) {  // premultiplied: text opaque, box 60 %
                            uint8_t v = std::max(src[i * 4], std::max(src[i * 4 + 1], src[i * 4 + 2]));
                            ovl[i * 4] = ovl[i * 4 + 1] = ovl[i * 4 + 2] = v;
                            ovl[i * 4 + 3] = std::max<uint8_t>(v, 153);
                        }
                        SelectObject(mem, ob);
                        DeleteObject(dib);
                    } else ow = oh = 0;
                }
                SelectObject(mem, of);
                DeleteDC(mem);
            }
            if (j->pres->Draw(haveImage ? img.data() : nullptr, iw, ih, j->effects, ovl.empty() ? nullptr : ovl.data(), ow, oh)) {
                DeleteObject(f);
                EndPaint(h, &ps);
                return 0;
            }
            Log(L"netplay join: Direct3D 11 drawing failed: back to GDI");
            {
                std::lock_guard<std::mutex> lk(j->mu);
                delete j->pres;
                j->pres = nullptr;
                j->presenter = "gdi";
                j->presPasses = 0;
                j->presChain.clear();
            }
        }
        HDC mem = CreateCompatibleDC(dc);
        HBITMAP bb = CreateCompatibleBitmap(dc, cw, ch);
        HGDIOBJ old = SelectObject(mem, bb);
        FillRect(mem, &r, (HBRUSH)GetStockObject(BLACK_BRUSH));
        {
            std::lock_guard<std::mutex> lk(j->mu);
            if (!j->image.empty() && j->w > 0) {
                int dw = cw, dh = (int)((long long)cw * j->h / j->w);
                if (dh > ch) { dh = ch; dw = (int)((long long)ch * j->w / j->h); }
                BITMAPINFO bi = {};
                bi.bmiHeader.biSize = sizeof bi.bmiHeader;
                bi.bmiHeader.biWidth = j->w;
                bi.bmiHeader.biHeight = -j->h;
                bi.bmiHeader.biPlanes = 1;
                bi.bmiHeader.biBitCount = 32;
                bi.bmiHeader.biCompression = BI_RGB;
                SetStretchBltMode(mem, HALFTONE);
                SetBrushOrgEx(mem, 0, 0, nullptr);
                StretchDIBits(mem, (cw - dw) / 2, (ch - dh) / 2, dw, dh, 0, 0, j->w, j->h, j->image.data(), &bi,
                              DIB_RGB_COLORS, SRCCOPY);
            }
        }
        if (showText) {
            HGDIOBJ of = SelectObject(mem, f);
            SetBkMode(mem, OPAQUE);
            SetBkColor(mem, RGB(0, 0, 0));
            SetTextColor(mem, RGB(255, 255, 255));
            RECT tr = {10, 10, cw - 10, ch - 10};
            DrawTextW(mem, line.c_str(), -1, &tr, DT_LEFT | DT_TOP | DT_WORDBREAK);
            SelectObject(mem, of);
        }
        DeleteObject(f);
        BitBlt(dc, 0, 0, cw, ch, mem, 0, 0, SRCCOPY);
        SelectObject(mem, old);
        DeleteObject(bb);
        DeleteDC(mem);
        EndPaint(h, &ps);
        return 0;
    }
    case WM_SIZE:
        if (j->pres) j->pres->Resize();
        InvalidateRect(h, nullptr, FALSE);
        return 0;
    case WM_ERASEBKGND: return 1;
    case WM_KEYDOWN:
    case WM_SYSKEYDOWN:
        if (wp == VK_F11 || (wp == VK_RETURN && (GetKeyState(VK_MENU) & 0x8000))) { ToggleFullscreen(h); return 0; }
        if (wp == VK_ESCAPE && j->fullscreen) { ToggleFullscreen(h); return 0; }
        if (wp == VK_F1) { j->overlay = !j->overlay; InvalidateRect(h, nullptr, FALSE); return 0; }
        if (wp == VK_F2 && j->pres) {
            j->effects = !j->effects;
            Log(L"netplay join: shaders %s", j->effects ? L"on" : L"off");
            InvalidateRect(h, nullptr, FALSE);
            return 0;
        }
        if (m == WM_SYSKEYDOWN && wp == VK_F4) break;
        if (m == WM_SYSKEYDOWN) return 0;  // Alt / F10 would open the menu and swallow the next key
        return 0;
    case WM_SYSCHAR: return 0;
    case WM_TIMER:
        if (wp == 1) { KillTimer(h, 1); PostMessageW(h, WM_CLOSE, 0, 0); }
        return 0;
    case WM_CLOSE:
        DestroyWindow(h);
        return 0;
    case WM_DESTROY:
        PostQuitMessage(0);
        return 0;
    }
    return DefWindowProcW(h, m, wp, lp);
}

static void JoinUi() {
    JoinState* j = gJoin;
    HINSTANCE inst = GetModuleHandleW(nullptr);
    WNDCLASSEXW wc = {sizeof wc};
    wc.lpfnWndProc = JoinWndProc;
    wc.hInstance = inst;
    wc.hCursor = LoadCursor(nullptr, IDC_ARROW);
    wc.hIcon = LoadIconW(inst, MAKEINTRESOURCEW(101));
    wc.lpszClassName = L"REPAINNetJoin";
    RegisterClassExW(&wc);
    UINT dpi = GetDpiForSystem();
    RECT r = {0, 0, MulDiv(1280, dpi, 96), MulDiv(720, dpi, 96)};
    AdjustWindowRectExForDpi(&r, WS_OVERLAPPEDWINDOW, FALSE, 0, dpi);
    std::wstring title = L"RE:PAIN multiplayer -- " + j->address;
    if (j->opt.bot) title += L" -- bot " + std::to_wstring(j->opt.bot);
    else if (j->opt.pad >= 0) title += L" -- controller " + std::to_wstring(j->opt.pad + 1) + L" of this PC";
    int x = CW_USEDEFAULT, y = CW_USEDEFAULT, w = r.right - r.left, hh = r.bottom - r.top;
    const RECT& pl = j->opt.place;
    if (pl.right > pl.left && pl.bottom > pl.top) { x = pl.left; y = pl.top; w = pl.right - pl.left; hh = pl.bottom - pl.top; }
    j->hwnd = CreateWindowExW(0, wc.lpszClassName, title.c_str(), WS_OVERLAPPEDWINDOW | WS_VISIBLE, x, y, w, hh, nullptr,
                              nullptr, inst, nullptr);
    if (j->opt.exitAfter > 0) SetTimer(j->hwnd, 1, (UINT)(j->opt.exitAfter * 1000.0), nullptr);
    if (j->opt.shaders && j->hwnd) {
        Presenter* p = new Presenter();
        std::wstring plog;
        if (p->Init(j->hwnd, j->opt.shaderDir, plog)) {
            std::lock_guard<std::mutex> lk(j->mu);
            j->pres = p;
            j->presenter = "d3d11";
            j->presPasses = p->Passes() - 1;
            j->presChain = U8(p->ChainText());
        } else delete p;
        Log(L"netplay join: picture: %s", plog.empty() ? L"GDI" : plog.c_str());
    }
    std::thread net(JoinNet);
    MSG msg;
    while (GetMessageW(&msg, nullptr, 0, 0) > 0) {
        TranslateMessage(&msg);
        DispatchMessageW(&msg);
    }
    j->quit = true;
    j->connected = false;
    if (j->sock != INVALID_SOCKET) shutdown(j->sock, SD_BOTH);  // wakes connect
    {
        std::lock_guard<std::mutex> lk(j->mu);
        if (p2p::Stream* st = j->stream.load()) st->Shutdown();  // wakes recv
    }
    net.join();
    {
        std::lock_guard<std::mutex> lk(j->mu);
        delete j->pres;
        j->pres = nullptr;
    }
    j->hwnd = nullptr;
    if (j->notify) PostMessageW(j->notify, WM_NET_JOIN_CLOSED, 0, 0);
}

bool StartJoin(HWND notify, const std::wstring& address, uint16_t port, const JoinOptions& o, std::wstring& err) {
    std::string code;
    if (!o.code.empty() && !p2p::NormalizeCode(o.code, &code)) {
        err = L"This is not a join code: it has 12 letters and digits, like K7QM-4XHT-9CRA.";
        return false;
    }
    if (gJoin && !gJoin->quit) { err = L"Already joined."; return false; }
    if (!WsaInit()) { err = L"Windows networking (Winsock) is not available."; return false; }
    if (gJoin) {
        if (gJoin->ui.joinable()) gJoin->ui.join();
        delete gJoin;
        gJoin = nullptr;
    }
    gJoin = new JoinState();
    gJoin->notify = notify;
    gJoin->address = address;
    gJoin->port = port;
    gJoin->opt = o;
    gJoin->code = code;
    gJoin->ui = std::thread(JoinUi);
    if (!code.empty()) Log(L"netplay: joining with a code%s", o.bot ? L" (bot)" : L"");
    else Log(L"netplay: joining %s:%u%s", address.c_str(), (unsigned)port, o.bot ? L" (bot)" : L"");
    return true;
}

bool Joined() { return gJoin && !gJoin->quit; }

void CloseJoin() {
    if (!gJoin) return;
    if (gJoin->hwnd) PostMessageW(gJoin->hwnd, WM_CLOSE, 0, 0);
    if (gJoin->ui.joinable()) gJoin->ui.join();
}

// ---------------------------------------------------------------------------------------------------------------
// The MULTIPLAYER dialog: plain Win32 controls in a small modal window.
// ---------------------------------------------------------------------------------------------------------------
enum {
    IDC_HOST_PORT = 1001, IDC_QUALITY, IDC_SOUND, IDC_HOST_BTN, IDC_JOIN_ADDR, IDC_JOIN_PORT, IDC_JOIN_BTN,
    IDC_CANCEL_BTN, IDC_SHADERS, IDC_ONLINE, IDC_JOIN_CODE, IDC_JOIN_CODE_BTN
};

struct DlgState {
    Settings* s;
    int result = 0;
    bool done = false;
    HFONT font = nullptr, bold = nullptr;
    std::wstring hostBlocked;
};

static std::wstring GetText(HWND dlg, int id) {
    wchar_t b[256] = {};
    GetDlgItemTextW(dlg, id, b, 256);
    std::wstring s = b;
    while (!s.empty() && iswspace(s.back())) s.pop_back();
    while (!s.empty() && iswspace(s.front())) s.erase(0, 1);
    return s;
}
static int ParsePort(const std::wstring& t) {
    if (t.empty() || t.size() > 5) return -1;
    for (wchar_t c : t) if (c < L'0' || c > L'9') return -1;
    int p = _wtoi(t.c_str());
    return p >= 1 && p <= 65535 ? p : -1;
}

static LRESULT CALLBACK DlgProc(HWND h, UINT m, WPARAM wp, LPARAM lp) {
    DlgState* d = (DlgState*)GetWindowLongPtrW(h, GWLP_USERDATA);
    switch (m) {
    case WM_CREATE: {
        d = (DlgState*)((CREATESTRUCTW*)lp)->lpCreateParams;
        SetWindowLongPtrW(h, GWLP_USERDATA, (LONG_PTR)d);
        return 0;
    }
    case WM_COMMAND: {
        int id = LOWORD(wp);
        if (id == IDC_HOST_BTN || (id == IDOK && GetFocus() && GetDlgCtrlID(GetFocus()) == IDC_HOST_PORT)) {
            int p = ParsePort(GetText(h, IDC_HOST_PORT));
            if (p < 1024) {
                MessageBoxW(h, L"Enter a port number from 1024 to 65535 (for example 47400).", L"Multiplayer", MB_OK | MB_ICONWARNING);
                return 0;
            }
            d->s->port = (uint16_t)p;
            d->s->quality = (int)SendDlgItemMessageW(h, IDC_QUALITY, CB_GETCURSEL, 0, 0);
            if (d->s->quality < 0) d->s->quality = QUALITY_NORMAL;
            d->s->sound = IsDlgButtonChecked(h, IDC_SOUND) == BST_CHECKED;
            d->s->online = IsDlgButtonChecked(h, IDC_ONLINE) == BST_CHECKED;
            d->result = 1;
            d->done = true;
            return 0;
        }
        if (id == IDC_JOIN_CODE_BTN || (id == IDOK && GetFocus() && GetDlgCtrlID(GetFocus()) == IDC_JOIN_CODE)) {
            std::wstring typed = GetText(h, IDC_JOIN_CODE);
            std::string code;
            if (!p2p::NormalizeCode(typed, &code)) {
                MessageBoxW(h, L"Enter the code the host sees: 12 letters and digits, like K7QM-4XHT-9CRA.",
                            L"Multiplayer", MB_OK | MB_ICONWARNING);
                SetFocus(GetDlgItem(h, IDC_JOIN_CODE));
                return 0;
            }
            d->s->joinCode = W(code);
            d->s->shaders = IsDlgButtonChecked(h, IDC_SHADERS) == BST_CHECKED;
            d->result = 3;
            d->done = true;
            return 0;
        }
        if (id == IDC_JOIN_BTN || id == IDOK) {
            std::wstring addr = GetText(h, IDC_JOIN_ADDR);
            int p = ParsePort(GetText(h, IDC_JOIN_PORT));
            // "1.2.3.4:5000" in the address box: take the port from there
            size_t colon = addr.rfind(L':');
            if (colon != std::wstring::npos && addr.find(L':') == colon) {
                int p2 = ParsePort(addr.substr(colon + 1));
                if (p2 > 0) { p = p2; addr.resize(colon); }
            }
            if (addr.empty()) {
                MessageBoxW(h, L"Enter the host's address: the IP address (for example 192.168.1.20) or a name.",
                            L"Multiplayer", MB_OK | MB_ICONWARNING);
                SetFocus(GetDlgItem(h, IDC_JOIN_ADDR));
                return 0;
            }
            if (p < 0) {
                MessageBoxW(h, L"Enter the host's port number (1 to 65535).", L"Multiplayer", MB_OK | MB_ICONWARNING);
                return 0;
            }
            d->s->joinAddress = addr;
            d->s->joinPort = (uint16_t)p;
            d->s->shaders = IsDlgButtonChecked(h, IDC_SHADERS) == BST_CHECKED;
            d->result = 2;
            d->done = true;
            return 0;
        }
        if (id == IDC_CANCEL_BTN || id == IDCANCEL) { d->done = true; return 0; }
        break;
    }
    case WM_CTLCOLORSTATIC: {
        HDC dc = (HDC)wp;
        SetBkMode(dc, TRANSPARENT);
        return (LRESULT)GetSysColorBrush(COLOR_WINDOW);
    }
    case WM_CLOSE:
        d->done = true;
        return 0;
    }
    return DefWindowProcW(h, m, wp, lp);
}

int ShowDialog(HWND owner, Settings& s, const std::wstring& hostBlocked) {
    static bool registered = false;
    HINSTANCE inst = GetModuleHandleW(nullptr);
    if (!registered) {
        INITCOMMONCONTROLSEX icc = {sizeof icc, ICC_STANDARD_CLASSES};
        InitCommonControlsEx(&icc);
        WNDCLASSEXW wc = {sizeof wc};
        wc.lpfnWndProc = DlgProc;
        wc.hInstance = inst;
        wc.hCursor = LoadCursor(nullptr, IDC_ARROW);
        wc.hbrBackground = GetSysColorBrush(COLOR_WINDOW);
        wc.lpszClassName = L"REPAINNetDialog";
        RegisterClassExW(&wc);
        registered = true;
    }
    DlgState d;
    d.s = &s;
    d.hostBlocked = hostBlocked;
    UINT dpi = owner ? GetDpiForWindow(owner) : GetDpiForSystem();
    auto S = [dpi](int v) { return MulDiv(v, dpi, 96); };
    const int W = 520, Hh = 540;
    RECT wr = {0, 0, S(W), S(Hh)};
    DWORD style = WS_POPUP | WS_CAPTION | WS_SYSMENU;
    AdjustWindowRectExForDpi(&wr, style, FALSE, WS_EX_DLGMODALFRAME, dpi);
    RECT orc = {0, 0, 0, 0};
    if (owner && !IsIconic(owner)) GetWindowRect(owner, &orc);
    else { orc.right = GetSystemMetrics(SM_CXSCREEN); orc.bottom = GetSystemMetrics(SM_CYSCREEN); }
    int ww = wr.right - wr.left, wh = wr.bottom - wr.top;
    int x = orc.left + ((orc.right - orc.left) - ww) / 2, y = orc.top + ((orc.bottom - orc.top) - wh) / 2;
    HWND dlg = CreateWindowExW(WS_EX_DLGMODALFRAME, L"REPAINNetDialog", L"RE:PAIN multiplayer", style, x, y, ww, wh,
                               owner, nullptr, inst, &d);
    if (!dlg) return 0;
    d.font = CreateFontW(-S(15), 0, 0, 0, FW_NORMAL, 0, 0, 0, DEFAULT_CHARSET, 0, 0, CLEARTYPE_QUALITY, 0, L"Segoe UI");
    d.bold = CreateFontW(-S(17), 0, 0, 0, FW_SEMIBOLD, 0, 0, 0, DEFAULT_CHARSET, 0, 0, CLEARTYPE_QUALITY, 0, L"Segoe UI");
    auto add = [&](const wchar_t* cls, const wchar_t* text, DWORD st, int x, int y, int w, int h, int id, bool bold = false,
                   DWORD ex = 0) {
        HWND c = CreateWindowExW(ex, cls, text, WS_CHILD | WS_VISIBLE | st, S(x), S(y), S(w), S(h), dlg,
                                 (HMENU)(INT_PTR)id, inst, nullptr);
        SendMessageW(c, WM_SETFONT, (WPARAM)(bold ? d.bold : d.font), TRUE);
        return c;
    };
    const int L = 20, CW = W - 40;
    int yy = 14;
    add(L"STATIC", L"Host a game", 0, L, yy, CW, 24, -1, true);
    yy += 28;
    std::wstring hostText = hostBlocked.empty()
        ? L"PAIN starts on this PC. You get a join code: send it to up to 3 friends. They play with their "
          L"controllers: you are player 1, they are controllers 2 to 4. No router setup is needed."
        : hostBlocked;
    add(L"STATIC", hostText.c_str(), 0, L, yy, CW, 64, -1);
    yy += 68;
    add(L"STATIC", L"Port:", 0, L, yy + 3, 50, 22, -1);
    HWND port = add(L"EDIT", std::to_wstring(s.port).c_str(), WS_TABSTOP | ES_NUMBER | WS_BORDER, L + 50, yy, 70, 24, IDC_HOST_PORT);
    SendMessageW(port, EM_SETLIMITTEXT, 5, 0);
    add(L"STATIC", L"Picture:", 0, L + 140, yy + 3, 60, 22, -1);
    HWND q = add(L"COMBOBOX", L"", CBS_DROPDOWNLIST | WS_TABSTOP | WS_VSCROLL, L + 200, yy - 1, 280, 200, IDC_QUALITY);
    SendMessageW(q, CB_ADDSTRING, 0, (LPARAM)L"Low: 720p, about 3 Mbit/s per friend");
    SendMessageW(q, CB_ADDSTRING, 0, (LPARAM)L"Normal: 1080p, about 6 Mbit/s per friend");
    SendMessageW(q, CB_ADDSTRING, 0, (LPARAM)L"High: 1080p 60 FPS, about 12 Mbit/s per friend");
    SendMessageW(q, CB_SETCURSEL, (WPARAM)s.quality, 0);
    yy += 34;
    HWND snd = add(L"BUTTON", L"Send the game sound to the friends", BS_AUTOCHECKBOX | WS_TABSTOP, L, yy, 300, 24, IDC_SOUND);
    SendMessageW(snd, BM_SETCHECK, s.sound ? BST_CHECKED : BST_UNCHECKED, 0);
    HWND hb = add(L"BUTTON", L"Host game", BS_PUSHBUTTON | WS_TABSTOP, W - 20 - 130, yy - 2, 130, 30, IDC_HOST_BTN);
    yy += 28;
    HWND onl = add(L"BUTTON", L"Join code: only friends with the code can join (no port forwarding)",
                   BS_AUTOCHECKBOX | WS_TABSTOP, L, yy, CW, 24, IDC_ONLINE);
    add(L"STATIC", L"Off: anyone who can reach the port can join, like a LAN game.", 0, L + 18, yy + 22, CW - 18, 18, -1);
    SendMessageW(onl, BM_SETCHECK, s.online ? BST_CHECKED : BST_UNCHECKED, 0);
    if (!hostBlocked.empty()) {
        EnableWindow(hb, FALSE); EnableWindow(port, FALSE); EnableWindow(q, FALSE); EnableWindow(snd, FALSE);
        EnableWindow(onl, FALSE);
    }
    yy += 50;
    add(L"STATIC", L"", SS_ETCHEDHORZ, L, yy, CW, 2, -1);
    yy += 14;
    add(L"STATIC", L"Join a game", 0, L, yy, CW, 24, -1, true);
    yy += 28;
    add(L"STATIC",
        L"See the host's screen and play with your controller (or the keyboard: arrows, Z X A S, Q W, 1 2, Enter, Tab). "
        L"You do not need the game files.",
        0, L, yy, CW, 62, -1);
    yy += 66;
    add(L"STATIC", L"Join code:", 0, L, yy + 3, 100, 22, -1);
    HWND code = add(L"EDIT", s.joinCode.c_str(), WS_TABSTOP | ES_AUTOHSCROLL | ES_UPPERCASE | WS_BORDER, L + 100, yy,
                    210, 24, IDC_JOIN_CODE);
    SendMessageW(code, EM_SETLIMITTEXT, 20, 0);
    add(L"BUTTON", L"Join with code", BS_PUSHBUTTON | WS_TABSTOP, W - 20 - 150, yy - 3, 150, 30, IDC_JOIN_CODE_BTN);
    yy += 40;
    add(L"STATIC", L"Or join by address (same network, a VPN, or a forwarded port):", 0, L, yy, CW, 22, -1);
    yy += 26;
    add(L"STATIC", L"Host address:", 0, L, yy + 3, 100, 22, -1);
    HWND addr = add(L"EDIT", s.joinAddress.c_str(), WS_TABSTOP | ES_AUTOHSCROLL | WS_BORDER, L + 100, yy, 210, 24, IDC_JOIN_ADDR);
    add(L"STATIC", L"Port:", 0, L + 322, yy + 3, 40, 22, -1);
    HWND jp = add(L"EDIT", std::to_wstring(s.joinPort).c_str(), WS_TABSTOP | ES_NUMBER | WS_BORDER, L + 362, yy, 70, 24, IDC_JOIN_PORT);
    SendMessageW(jp, EM_SETLIMITTEXT, 5, 0);
    yy += 40;
    HWND shd = add(L"BUTTON", L"Picture shaders (F2)", BS_AUTOCHECKBOX | WS_TABSTOP, L, yy + 3, 190, 24, IDC_SHADERS);
    SendMessageW(shd, BM_SETCHECK, s.shaders ? BST_CHECKED : BST_UNCHECKED, 0);
    add(L"BUTTON", L"Join by address", BS_PUSHBUTTON | WS_TABSTOP, W - 20 - 130 - 160, yy, 150, 30, IDC_JOIN_BTN);
    add(L"BUTTON", L"Close", BS_PUSHBUTTON | WS_TABSTOP, W - 20 - 130, yy, 130, 30, IDC_CANCEL_BTN);

    if (owner) EnableWindow(owner, FALSE);
    ShowWindow(dlg, SW_SHOW);
    SetFocus(!hostBlocked.empty() ? code : s.joinAddress.empty() && s.joinCode.empty() ? GetDlgItem(dlg, IDC_HOST_BTN)
                                                                                         : code);
    (void)addr;
    MSG msg;
    while (!d.done && GetMessageW(&msg, nullptr, 0, 0) > 0) {
        if (msg.message == WM_KEYDOWN && msg.wParam == VK_ESCAPE) { d.done = true; continue; }
        if (!IsDialogMessageW(dlg, &msg)) {
            TranslateMessage(&msg);
            DispatchMessageW(&msg);
        }
    }
    if (msg.message == WM_QUIT) PostQuitMessage((int)msg.wParam);  // keep the app's own quit
    if (owner) EnableWindow(owner, TRUE);
    DestroyWindow(dlg);
    if (owner) SetForegroundWindow(owner);
    DeleteObject(d.font);
    DeleteObject(d.bold);
    return d.result;
}

}  // namespace netplay
