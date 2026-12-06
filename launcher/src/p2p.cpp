// p2p.cpp -- MULTIPLAYER connections (see p2p.h): TCP streams, and online sessions with a join code over UDP
// (rendezvous on public MQTT brokers, STUN, UPnP, hole punching, KCP).
//
// UDP packets on the session socket:
//   STUN       a STUN binding response (first byte 0x01, magic cookie 0x2112A442 at offset 4)
//   A5 t conv seq data tag   a session packet: t = 'H' hello ("I can reach you", sent to every address of the
//                            other side), 'A' ack (answer to a hello), 'K' KCP segment (the netplay stream), 'X' bye
//                            (the stream closed). conv: 4 bytes, the session's number; seq: 8 bytes, a counter per
//                            sender; data: AES-256-GCM ciphertext (empty for H / A / X); tag: 16 bytes.
// Session packets are sealed with the session key (SessCrypto below): HMAC-SHA256 of the code's key, a random
// number from each side and conv. The random numbers travel only inside the encrypted rendezvous messages, so
// nobody without the code -- not even someone who sees every packet -- can read the picture or send input. Each
// side drops a packet that does not open, that it saw before (replay window) or that comes from an address no
// sealed hello / ack came from.
#include "p2p.h"

#include <iphlpapi.h>
#include <mstcpip.h>
#include <winhttp.h>

#include <algorithm>
#include <chrono>
#include <condition_variable>
#include <cstdio>
#include <cstring>
#include <ctime>
#include <deque>
#include <map>
#include <mutex>
#include <set>
#include <thread>

#include "rendezvous.h"

extern "C" {
#include "../third_party/kcp/ikcp.h"
}

#ifndef SIO_UDP_CONNRESET
#define SIO_UDP_CONNRESET _WSAIOW(IOC_VENDOR, 12)
#endif

namespace p2p {

static LogFn gLog = nullptr;
void SetLog(LogFn fn) { gLog = fn; }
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
static double NowS() {
    using namespace std::chrono;
    return duration<double>(steady_clock::now().time_since_epoch()).count();
}
static uint32_t NowMs() { return (uint32_t)(NowS() * 1000.0); }
static std::string Env(const char* name) {
    char v[1024];
    DWORD n = GetEnvironmentVariableA(name, v, sizeof v);
    return n && n < sizeof v ? std::string(v, n) : std::string();
}
static bool WsaReady() {
    static std::once_flag once;
    static bool ok = false;
    std::call_once(once, [] { WSADATA w; ok = WSAStartup(MAKEWORD(2, 2), &w) == 0; });
    return ok;
}

// ---------------------------------------------------------------------------------------------------------------
// TCP
// ---------------------------------------------------------------------------------------------------------------
class Tcp final : public Stream {
public:
    Tcp(SOCKET s, std::string name) : s_(s), name_(std::move(name)) {}
    ~Tcp() override { closesocket(s_); }
    bool Send(const void* p, size_t n) override {
        const char* c = (const char*)p;
        while (n) {
            int k = send(s_, c, (int)std::min<size_t>(n, 1 << 20), 0);
            if (k <= 0) return false;
            c += k;
            n -= (size_t)k;
        }
        return true;
    }
    bool Recv(void* p, size_t n) override {
        char* c = (char*)p;
        while (n) {
            int k = recv(s_, c, (int)std::min<size_t>(n, 1 << 20), 0);
            if (k <= 0) return false;
            c += k;
            n -= (size_t)k;
        }
        return true;
    }
    void Shutdown() override { shutdown(s_, SD_BOTH); }
    std::string PeerName() const override { return name_; }
    bool Online() const override { return false; }

private:
    SOCKET s_;
    std::string name_;
};
std::unique_ptr<Stream> TcpStream(SOCKET s, const std::string& name) { return std::make_unique<Tcp>(s, name); }

// ---------------------------------------------------------------------------------------------------------------
// Codes
// ---------------------------------------------------------------------------------------------------------------
static const char kAlphabet[] = "23456789ABCDEFGHJKMNPQRSTVWXYZ01";   // 0 and 1 stand for O and I/L when typed
static const char kShown[] = "0123456789ABCDEFGHJKMNPQRSTVWXYZ";      // the 32 symbols a code uses

std::string NewCode() {
    uint8_t r[12];
    rdv::Random(r, sizeof r);
    std::string c;
    for (int i = 0; i < 12; i++) {
        if (i == 4 || i == 8) c += '-';
        c += kShown[r[i] & 31];
    }
    return c;
}

bool NormalizeCode(const std::wstring& typed, std::string* code) {
    std::string raw;
    for (wchar_t w : typed) {
        if (w == L'-' || w == L' ' || w == L'\t' || w == L'.' || w == L'_') continue;
        if (w > 127) return false;
        char c = (char)toupper((int)w);
        if (c == 'O') c = '0';
        else if (c == 'I' || c == 'L') c = '1';
        else if (c == 'U') c = 'V';
        if (!strchr(kShown, c)) return false;
        raw += c;
    }
    if (raw.size() != 12) return false;
    *code = raw.substr(0, 4) + "-" + raw.substr(4, 4) + "-" + raw.substr(8, 4);
    (void)kAlphabet;
    return true;
}

// ---------------------------------------------------------------------------------------------------------------
// Addresses
// ---------------------------------------------------------------------------------------------------------------
struct Addr {
    sockaddr_storage ss = {};
    int len = 0;
    bool operator<(const Addr& o) const {
        if (len != o.len) return len < o.len;
        return memcmp(&ss, &o.ss, (size_t)len) < 0;
    }
    bool operator==(const Addr& o) const { return len == o.len && memcmp(&ss, &o.ss, (size_t)len) == 0; }
};

// "1.2.3.4:5" / "[2001:db8::1]:5" (IPv4 shown plainly even when it came as ::ffff:1.2.3.4)
static std::string AddrText(const Addr& a) {
    char ip[INET6_ADDRSTRLEN] = "?";
    int port = 0;
    if (a.ss.ss_family == AF_INET) {
        auto* s = (const sockaddr_in*)&a.ss;
        inet_ntop(AF_INET, &s->sin_addr, ip, sizeof ip);
        port = ntohs(s->sin_port);
        return std::string(ip) + ":" + std::to_string(port);
    }
    auto* s6 = (const sockaddr_in6*)&a.ss;
    port = ntohs(s6->sin6_port);
    if (IN6_IS_ADDR_V4MAPPED(&s6->sin6_addr)) {
        inet_ntop(AF_INET, &s6->sin6_addr.s6_addr[12], ip, sizeof ip);
        return std::string(ip) + ":" + std::to_string(port);
    }
    inet_ntop(AF_INET6, &s6->sin6_addr, ip, sizeof ip);
    return "[" + std::string(ip) + "]:" + std::to_string(port);
}

static bool ParseAddr(const std::string& t, Addr* a) {
    std::string host, port;
    if (!t.empty() && t[0] == '[') {
        size_t e = t.find("]:");
        if (e == std::string::npos) return false;
        host = t.substr(1, e - 1);
        port = t.substr(e + 2);
    } else {
        size_t c = t.rfind(':');
        if (c == std::string::npos) return false;
        host = t.substr(0, c);
        port = t.substr(c + 1);
    }
    addrinfo hints = {}, *res = nullptr;
    hints.ai_flags = AI_NUMERICHOST | AI_NUMERICSERV;
    hints.ai_socktype = SOCK_DGRAM;
    if (getaddrinfo(host.c_str(), port.c_str(), &hints, &res) != 0 || !res) return false;
    memcpy(&a->ss, res->ai_addr, res->ai_addrlen);
    a->len = (int)res->ai_addrlen;
    freeaddrinfo(res);
    return true;
}

// An address in the form the socket needs: IPv4 as ::ffff:a.b.c.d on a dual-stack IPv6 socket.
static Addr ForSocket(const Addr& a, bool v6sock) {
    if (!v6sock || a.ss.ss_family != AF_INET) return a;
    Addr o;
    auto* s4 = (const sockaddr_in*)&a.ss;
    auto* s6 = (sockaddr_in6*)&o.ss;
    s6->sin6_family = AF_INET6;
    s6->sin6_port = s4->sin_port;
    s6->sin6_addr.s6_addr[10] = 0xFF;
    s6->sin6_addr.s6_addr[11] = 0xFF;
    memcpy(&s6->sin6_addr.s6_addr[12], &s4->sin_addr, 4);
    o.len = sizeof(sockaddr_in6);
    return o;
}
// The other way: ::ffff:a.b.c.d -> a.b.c.d, so the same peer always compares equal.
static Addr Canon(const sockaddr_storage& ss, int len) {
    Addr a;
    if (ss.ss_family == AF_INET6) {
        auto* s6 = (const sockaddr_in6*)&ss;
        if (IN6_IS_ADDR_V4MAPPED(&s6->sin6_addr)) {
            auto* s4 = (sockaddr_in*)&a.ss;
            s4->sin_family = AF_INET;
            s4->sin_port = s6->sin6_port;
            memcpy(&s4->sin_addr, &s6->sin6_addr.s6_addr[12], 4);
            a.len = sizeof(sockaddr_in);
            return a;
        }
        sockaddr_in6 c = *s6;
        c.sin6_flowinfo = 0;
        memcpy(&a.ss, &c, sizeof c);
        a.len = sizeof c;
        return a;
    }
    memcpy(&a.ss, &ss, (size_t)len);
    a.len = len;
    if (ss.ss_family == AF_INET) memset(((sockaddr_in*)&a.ss)->sin_zero, 0, 8);
    return a;
}

// This PC's addresses: LAN IPv4 (no loopback, no 169.254) and IPv6 that is not link-local or loopback.
static std::vector<std::string> LocalAddrs(uint16_t port, bool* haveV6Global) {
    std::vector<std::string> out;
    if (haveV6Global) *haveV6Global = false;
    ULONG sz = 32 * 1024;
    std::vector<uint8_t> buf(sz);
    ULONG flags = GAA_FLAG_SKIP_ANYCAST | GAA_FLAG_SKIP_MULTICAST | GAA_FLAG_SKIP_DNS_SERVER;
    ULONG r = GetAdaptersAddresses(AF_UNSPEC, flags, nullptr, (IP_ADAPTER_ADDRESSES*)buf.data(), &sz);
    if (r == ERROR_BUFFER_OVERFLOW) {
        buf.resize(sz);
        r = GetAdaptersAddresses(AF_UNSPEC, flags, nullptr, (IP_ADAPTER_ADDRESSES*)buf.data(), &sz);
    }
    if (r != NO_ERROR) return out;
    for (auto* a = (IP_ADAPTER_ADDRESSES*)buf.data(); a; a = a->Next) {
        if (a->OperStatus != IfOperStatusUp || a->IfType == IF_TYPE_SOFTWARE_LOOPBACK) continue;
        for (auto* u = a->FirstUnicastAddress; u; u = u->Next) {
            Addr ad = Canon(*(sockaddr_storage*)u->Address.lpSockaddr, u->Address.iSockaddrLength);
            if (ad.ss.ss_family == AF_INET) {
                auto* s = (sockaddr_in*)&ad.ss;
                const uint8_t* b = (const uint8_t*)&s->sin_addr;
                if (b[0] == 127 || (b[0] == 169 && b[1] == 254) || b[0] == 0) continue;
                s->sin_port = htons(port);
            } else if (ad.ss.ss_family == AF_INET6) {
                auto* s6 = (sockaddr_in6*)&ad.ss;
                if (IN6_IS_ADDR_LINKLOCAL(&s6->sin6_addr) || IN6_IS_ADDR_LOOPBACK(&s6->sin6_addr)) continue;
                if (u->DadState != IpDadStatePreferred) continue;
                s6->sin6_port = htons(port);
                s6->sin6_scope_id = 0;
                if ((s6->sin6_addr.s6_addr[0] & 0xE0) == 0x20 && haveV6Global) *haveV6Global = true;
            } else {
                continue;
            }
            std::string t = AddrText(ad);
            if (std::find(out.begin(), out.end(), t) == out.end()) out.push_back(t);
            if (out.size() >= 8) return out;
        }
    }
    return out;
}

// ---------------------------------------------------------------------------------------------------------------
// The UDP socket, its receive thread, KCP sessions
// ---------------------------------------------------------------------------------------------------------------
static const uint8_t kMagic = 0xA5;

class Mux;

// The session key and the packet counters of one session (see the top of the file). Shared by the punch phase
// (Pending / JoinShared) and the KCP session.
static const int kSessHead = 14;   // A5 t conv(4) seq(8)
static const int kSessOver = kSessHead + 16;
struct SessCrypto {
    uint32_t conv = 0;
    uint8_t sendDir = 0, recvDir = 0;   // 'H' host -> player, 'J' player -> host (in the nonce)
    std::string hostRandHex;            // host: its random number, for the (sealed) rendezvous answer

    // key = HMAC-SHA256(code key, "REPAIN session v1" | player random | host random | conv)
    bool Init(const rdv::Key& code, const uint8_t playerRand[16], const uint8_t hostRand[16], uint32_t c, bool host) {
        uint8_t m[17 + 16 + 16 + 4], k[32];
        memcpy(m, "REPAIN session v1", 17);
        memcpy(m + 17, playerRand, 16);
        memcpy(m + 33, hostRand, 16);
        memcpy(m + 49, &c, 4);
        if (!rdv::Hmac256(code.k, 32, m, sizeof m, k) || !aead_.Init(k)) return false;
        SecureZeroMemory(k, sizeof k);
        conv = c;
        sendDir = host ? 'H' : 'J';
        recvDir = host ? 'J' : 'H';
        return true;
    }
    // A sealed packet of type t around `plain` (n bytes) into out (n + kSessOver bytes). Returns its length or -1.
    int Seal(char t, const void* plain, int n, uint8_t* out) {
        std::lock_guard<std::mutex> lk(mu_);
        uint64_t seq = ++sendSeq_;
        out[0] = 0xA5;
        out[1] = (uint8_t)t;
        memcpy(out + 2, &conv, 4);
        memcpy(out + 6, &seq, 8);
        uint8_t nonce[12] = {'R', 'P', sendDir, 0};
        memcpy(nonce + 4, &seq, 8);
        if (!aead_.Seal(nonce, out, kSessHead, (const uint8_t*)plain, (size_t)n, out + kSessHead)) return -1;
        return n + kSessOver;
    }
    // Opens a packet of this session: the plaintext into out (n - kSessOver bytes). Returns its length, or -1 if
    // it does not open (wrong key, changed, other direction) or was seen before.
    int Open(const uint8_t* p, int n, uint8_t* out) {
        if (n < kSessOver || p[0] != 0xA5) return -1;
        uint32_t c;
        uint64_t seq;
        memcpy(&c, p + 2, 4);
        memcpy(&seq, p + 6, 8);
        if (c != conv || seq == 0) return -1;
        std::lock_guard<std::mutex> lk(mu_);
        if (Seen(seq)) return -1;
        uint8_t nonce[12] = {'R', 'P', recvDir, 0};
        memcpy(nonce + 4, &seq, 8);
        int len = n - kSessOver;
        if (!aead_.Open(nonce, p, kSessHead, p + kSessHead, (size_t)len, out)) return -1;
        Mark(seq);
        return len;
    }
    // Addresses a sealed hello / ack came from: the only ones the session takes packets from.
    void Prove(const Addr& a) { std::lock_guard<std::mutex> lk(mu_); proven_.insert(a); }
    bool Proven(const Addr& a) { std::lock_guard<std::mutex> lk(mu_); return proven_.count(a) != 0; }

private:
    std::mutex mu_;
    rdv::Aead aead_;
    uint64_t sendSeq_ = 0;
    // replay window: the highest counter seen and the 1024 below it
    static const int kWin = 1024;
    uint64_t top_ = 0;
    uint64_t bits_[kWin / 64] = {};
    std::set<Addr> proven_;
    bool Seen(uint64_t seq) const {
        if (seq > top_) return false;
        if (top_ - seq >= kWin) return true;   // too old: treated as seen
        return (bits_[(seq % kWin) / 64] >> (seq % 64)) & 1;
    }
    void Mark(uint64_t seq) {
        if (seq > top_) {
            uint64_t shift = seq - top_;
            if (shift >= kWin) memset(bits_, 0, sizeof bits_);
            else for (uint64_t s = top_ + 1; s <= seq; s++) bits_[(s % kWin) / 64] &= ~(1ull << (s % 64));
            top_ = seq;
        }
        bits_[(seq % kWin) / 64] |= 1ull << (seq % 64);
    }
};

class KcpStream;
// The received bytes KcpCore keeps for the reader: at most this much; the rest waits in KCP, whose window then
// tells the sender to slow down (a slow reader -- a busy decoder -- must not make memory and delay grow).
static const size_t kMaxRbuf = 1 << 20;
struct KcpCore {
    std::mutex mu;
    std::condition_variable cv;
    ikcpcb* kcp = nullptr;
    Mux* mux = nullptr;
    std::shared_ptr<SessCrypto> crypto;
    Addr peer;
    uint32_t conv = 0;
    std::string rbuf;   // received bytes from rpos on are not read yet
    size_t rpos = 0;
    bool dead = false;
    double lastIn = 0;
    std::string name;
    ~KcpCore() { if (kcp) ikcp_release(kcp); }
    // KCP -> rbuf while there is room (c->mu held)
    size_t Avail() const { return rbuf.size() - rpos; }
    void Drain() {
        if (rpos > 0 && (rpos >= 65536 || rpos == rbuf.size())) { rbuf.erase(0, rpos); rpos = 0; }
        while (Avail() < kMaxRbuf) {
            int sz = ikcp_peeksize(kcp);
            if (sz <= 0) break;
            size_t old = rbuf.size();
            rbuf.resize(old + (size_t)sz);
            int got = ikcp_recv(kcp, &rbuf[old], sz);
            if (got < 0) { rbuf.resize(old); break; }
            rbuf.resize(old + (size_t)got);
        }
    }
};

class Mux {
public:
    using PacketFn = std::function<void(const Addr& from, const uint8_t* p, int n)>;
    ~Mux() { Close(); }

    bool Open(uint16_t port, std::wstring& err) {
        if (!WsaReady()) { err = L"network not available"; return false; }
        s_ = socket(AF_INET6, SOCK_DGRAM, IPPROTO_UDP);
        if (s_ != INVALID_SOCKET) {
            DWORD off = 0;
            setsockopt(s_, IPPROTO_IPV6, IPV6_V6ONLY, (const char*)&off, sizeof off);
            sockaddr_in6 a = {};
            a.sin6_family = AF_INET6;
            a.sin6_port = htons(port);
            a.sin6_addr = in6addr_any;
            if (bind(s_, (sockaddr*)&a, sizeof a) == 0) v6_ = true;
            else { closesocket(s_); s_ = INVALID_SOCKET; }
        }
        if (s_ == INVALID_SOCKET) {   // no IPv6 stack: IPv4 only
            s_ = socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP);
            sockaddr_in a = {};
            a.sin_family = AF_INET;
            a.sin_port = htons(port);
            if (s_ == INVALID_SOCKET || bind(s_, (sockaddr*)&a, sizeof a) != 0) {
                wchar_t m[128];
                swprintf(m, 128, L"cannot open UDP port %u (in use by another program?)", (unsigned)port);
                err = m;
                if (s_ != INVALID_SOCKET) closesocket(s_);
                s_ = INVALID_SOCKET;
                return false;
            }
            v6_ = false;
        }
        // Windows reports an ICMP "port unreachable" as an error on the next recvfrom: ignore those
        BOOL no = FALSE;
        DWORD ret = 0;
        WSAIoctl(s_, SIO_UDP_CONNRESET, &no, sizeof no, nullptr, 0, &ret, nullptr, nullptr);
        int big = 4 << 20;
        setsockopt(s_, SOL_SOCKET, SO_RCVBUF, (const char*)&big, sizeof big);
        setsockopt(s_, SOL_SOCKET, SO_SNDBUF, (const char*)&big, sizeof big);
        sockaddr_storage me = {};
        int ml = sizeof me;
        getsockname(s_, (sockaddr*)&me, &ml);
        port_ = ntohs(me.ss_family == AF_INET6 ? ((sockaddr_in6*)&me)->sin6_port : ((sockaddr_in*)&me)->sin_port);
        rx_ = std::thread([this] { RxLoop(); });
        tick_ = std::thread([this] { TickLoop(); });
        TestSetup();
        return true;
    }
    void Close() {
        if (stop_.exchange(true)) return;
        {
            std::lock_guard<std::mutex> lk(mu_);
            for (auto& kv : sessions_) {
                auto& c = kv.second;
                std::lock_guard<std::mutex> lc(c->mu);
                c->dead = true;
                c->cv.notify_all();
            }
        }
        testCv_.notify_all();
        if (testT_.joinable()) testT_.join();
        if (s_ != INVALID_SOCKET) closesocket(s_);
        if (rx_.joinable()) rx_.join();
        if (tick_.joinable()) tick_.join();
        s_ = INVALID_SOCKET;
    }
    uint16_t Port() const { return port_; }
    bool V6() const { return v6_; }
    // After SetHandler returns, the old handler is not running any more (calls hold hmu_).
    void SetHandler(PacketFn fn) { std::lock_guard<std::mutex> lk(hmu_); handler_ = std::move(fn); }

    void SendTo(const Addr& to, const void* p, int n) {
        if (s_ == INVALID_SOCKET) return;
        Addr a = ForSocket(to, v6_);
        if (!v6_ && to.ss.ss_family != AF_INET) return;   // IPv6 address on an IPv4-only socket
        if (testLoss_ > 0 || testDelayMs_ > 0) { TestSend(a, p, n); return; }
        sendto(s_, (const char*)p, n, 0, (const sockaddr*)&a.ss, a.len);
    }
    // A hello / ack / bye of a session (no data)
    void SendSealed(const Addr& to, SessCrypto& sc, char type) {
        uint8_t b[kSessOver];
        int n = sc.Seal(type, nullptr, 0, b);
        if (n > 0) SendTo(to, b, n);
    }

    // ---- STUN ----
    // Asks each STUN server for this socket's public address; waits up to `ms`. Returns "ip:port" (IPv4 only).
    std::vector<std::string> Stun(const std::vector<std::string>& servers, int ms) {
        std::vector<std::pair<Addr, std::string>> targets;
        for (auto& sv : servers) {
            size_t c = sv.rfind(':');
            std::string host = c == std::string::npos ? sv : sv.substr(0, c);
            std::string port = c == std::string::npos ? "3478" : sv.substr(c + 1);
            addrinfo hints = {}, *res = nullptr;
            hints.ai_family = AF_INET;
            hints.ai_socktype = SOCK_DGRAM;
            if (getaddrinfo(host.c_str(), port.c_str(), &hints, &res) != 0 || !res) continue;
            Addr a;
            memcpy(&a.ss, res->ai_addr, res->ai_addrlen);
            a.len = (int)res->ai_addrlen;
            freeaddrinfo(res);
            uint8_t tx[12];
            rdv::Random(tx, 12);
            targets.push_back({a, std::string((char*)tx, 12)});
        }
        {
            std::lock_guard<std::mutex> lk(stunMu_);
            stunTx_.clear();
            stunResult_.clear();
            for (auto& t : targets) stunTx_.insert(t.second);
        }
        double end = NowS() + ms / 1000.0;
        for (int round = 0; NowS() < end; round++) {
            if (round % 5 == 0)
                for (auto& t : targets) {
                    uint8_t req[20] = {0x00, 0x01, 0x00, 0x00, 0x21, 0x12, 0xA4, 0x42};
                    memcpy(req + 8, t.second.data(), 12);
                    SendTo(t.first, req, 20);
                }
            Sleep(100);
            std::lock_guard<std::mutex> lk(stunMu_);
            if (stunResult_.size() >= targets.size() && !targets.empty()) break;
        }
        std::lock_guard<std::mutex> lk(stunMu_);
        std::vector<std::string> out(stunResult_.begin(), stunResult_.end());
        return out;
    }

    // ---- KCP sessions ----
    std::shared_ptr<KcpCore> AddSession(std::shared_ptr<SessCrypto> sc, const Addr& peer) {
        uint32_t conv = sc->conv;
        auto c = std::make_shared<KcpCore>();
        c->crypto = std::move(sc);
        c->conv = conv;
        c->peer = peer;
        c->mux = this;
        c->lastIn = NowS();
        c->name = AddrText(peer) + " (online)";
        c->kcp = ikcp_create(conv, c.get());
        c->kcp->output = [](const char* buf, int len, ikcpcb*, void* user) -> int {
            auto* core = (KcpCore*)user;
            uint8_t b[1600];
            if (len > (int)sizeof b - kSessOver) return -1;
            int n = core->crypto->Seal('K', buf, len, b);
            if (n < 0) return -1;
            core->mux->SendTo(core->peer, b, n);
            return 0;
        };
        ikcp_setmtu(c->kcp, 1200);           // fits tunnels and IPv6 without fragments
        // Low delay: no delayed ACKs, update every 5 ms, fast resend after 2 skips, and no congestion window.
        // KCP's congestion window (like old TCP Reno, starting at 2 packets and halved on each loss) held a
        // 6 Mbit/s picture to ~0.5 Mbit/s over a real internet path (2 FPS for the friend, 6 Dec). The rate is
        // kept in check above it instead: the send window, the ~450 KB queue limit in KcpStream::Send, and the
        // video bitrate that drops when pictures must be skipped.
        ikcp_nodelay(c->kcp, 1, 5, 2, 1);
        ikcp_wndsize(c->kcp, 384, 384);      // ~450 KB in flight: 18 Mbit/s at 200 ms, 36 at 100 ms
        c->kcp->stream = 1;
        c->kcp->rx_minrto = 30;
        std::lock_guard<std::mutex> lk(mu_);
        sessions_[conv] = c;
        return c;
    }
    void RemoveSession(uint32_t conv) {
        std::lock_guard<std::mutex> lk(mu_);
        sessions_.erase(conv);
    }

private:
    // ---- tests: an internet path on one PC. REPAIN_P2P_TEST_LOSS=<percent of packets lost>,
    // REPAIN_P2P_TEST_DELAY=<ms one way>, REPAIN_P2P_TEST_RATE=<kbit/s, a bottleneck with a 100 ms queue> ----
    double testLoss_ = 0;
    int testDelayMs_ = 0, testRateKbps_ = 0;
    std::mutex testMu_;
    std::condition_variable testCv_;
    std::deque<std::pair<double, std::pair<Addr, std::string>>> testQ_;
    double testFree_ = 0;   // when the bottleneck is free again
    std::thread testT_;
    uint32_t testRng_ = 12345;
    void TestSetup() {
        std::string l = Env("REPAIN_P2P_TEST_LOSS"), d = Env("REPAIN_P2P_TEST_DELAY"), r = Env("REPAIN_P2P_TEST_RATE");
        testLoss_ = l.empty() ? 0 : atof(l.c_str());
        testDelayMs_ = d.empty() ? 0 : atoi(d.c_str());
        testRateKbps_ = r.empty() ? 0 : atoi(r.c_str());
        if (testLoss_ <= 0 && testDelayMs_ <= 0) return;
        Log(L"netplay online: TEST path: %.1f %% loss, %d ms delay, %d kbit/s", testLoss_, testDelayMs_, testRateKbps_);
        testT_ = std::thread([this] {
            std::unique_lock<std::mutex> lk(testMu_);
            while (!stop_) {
                if (testQ_.empty()) { testCv_.wait_for(lk, std::chrono::milliseconds(20)); continue; }
                double now = NowS(), due = testQ_.front().first;
                if (due > now) { testCv_.wait_for(lk, std::chrono::microseconds((int)((due - now) * 1e6))); continue; }
                auto item = std::move(testQ_.front());
                testQ_.pop_front();
                lk.unlock();
                sendto(s_, item.second.second.data(), (int)item.second.second.size(), 0,
                       (const sockaddr*)&item.second.first.ss, item.second.first.len);
                lk.lock();
            }
        });
    }
    void TestSend(const Addr& a, const void* p, int n) {
        std::lock_guard<std::mutex> lk(testMu_);
        testRng_ = testRng_ * 1103515245u + 12345u;
        if ((testRng_ >> 8) % 100000 < (uint32_t)(testLoss_ * 1000)) return;   // lost
        double now = NowS(), leave = now;
        if (testRateKbps_ > 0) {
            leave = std::max(now, testFree_) + n * 8.0 / (testRateKbps_ * 1000.0);
            if (leave - now > 0.1) return;   // the bottleneck's queue is full: dropped
            testFree_ = leave;
        }
        testQ_.push_back({leave + testDelayMs_ / 1000.0, {a, std::string((const char*)p, (size_t)n)}});
        testCv_.notify_one();
    }

    SOCKET s_ = INVALID_SOCKET;
    bool v6_ = false;
    uint16_t port_ = 0;
    std::atomic<bool> stop_{false};
    std::thread rx_, tick_;
    std::mutex mu_;
    std::mutex hmu_;   // handler_ and its calls
    PacketFn handler_;
    std::map<uint32_t, std::shared_ptr<KcpCore>> sessions_;
    std::mutex stunMu_;
    std::set<std::string> stunTx_;
    std::set<std::string> stunResult_;

    void OnStun(const uint8_t* p, int n) {
        if (n < 20 || p[0] != 0x01 || p[1] != 0x01) return;   // binding success response
        std::string tx((const char*)p + 8, 12);
        {
            std::lock_guard<std::mutex> lk(stunMu_);
            if (!stunTx_.count(tx)) return;
        }
        int len = (p[2] << 8) | p[3];
        if (20 + len > n) return;
        const uint8_t* a = p + 20;
        for (int off = 0; off + 4 <= len;) {
            int type = (a[off] << 8) | a[off + 1];
            int al = (a[off + 2] << 8) | a[off + 3];
            const uint8_t* v = a + off + 4;
            if (off + 4 + al > len) break;
            if ((type == 0x0020 || type == 0x0001) && al >= 8 && v[1] == 0x01) {   // (XOR-)MAPPED-ADDRESS, IPv4
                uint16_t port = (uint16_t)((v[2] << 8) | v[3]);
                uint8_t ip[4] = {v[4], v[5], v[6], v[7]};
                if (type == 0x0020) {
                    port ^= 0x2112;
                    ip[0] ^= 0x21; ip[1] ^= 0x12; ip[2] ^= 0xA4; ip[3] ^= 0x42;
                }
                char t[32];
                snprintf(t, sizeof t, "%u.%u.%u.%u:%u", ip[0], ip[1], ip[2], ip[3], port);
                std::lock_guard<std::mutex> lk(stunMu_);
                stunResult_.insert(t);
                stunTx_.erase(tx);
                return;
            }
            off += 4 + ((al + 3) & ~3);
        }
    }

    void RxLoop() {
        std::vector<uint8_t> buf(2048), plain(2048);
        while (!stop_) {
            sockaddr_storage from = {};
            int fl = sizeof from;
            int n = recvfrom(s_, (char*)buf.data(), (int)buf.size(), 0, (sockaddr*)&from, &fl);
            if (n <= 0) {
                if (stop_) break;
                int e = WSAGetLastError();
                if (e == WSAENOTSOCK || e == WSAEINTR || e == WSAEINVAL) break;
                continue;
            }
            const uint8_t* p = buf.data();
            if (n >= 20 && p[4] == 0x21 && p[5] == 0x12 && p[6] == 0xA4 && p[7] == 0x42) { OnStun(p, n); continue; }
            if (n < 2 || p[0] != kMagic) continue;
            Addr a = Canon(from, fl);
            if ((p[1] == 'K' || p[1] == 'X') && n >= kSessOver) {
                uint32_t conv;
                memcpy(&conv, p + 2, 4);
                std::shared_ptr<KcpCore> c;
                {
                    std::lock_guard<std::mutex> lk(mu_);
                    auto it = sessions_.find(conv);
                    if (it != sessions_.end()) c = it->second;
                }
                if (!c) continue;
                // from the address the session uses, or one a sealed hello / ack came from (the peer's NAT moved
                // it): else dropped. Checked before Open, which marks the sequence number as seen: a copy of a
                // real packet sent first from another address would otherwise burn its number and the real one
                // would then be dropped as a replay.
                {
                    std::lock_guard<std::mutex> lk(c->mu);
                    if (c->dead) continue;
                    if (!(a == c->peer) && !c->crypto->Proven(a)) continue;
                }
                // sealed with this session's key, not seen before: else dropped
                int len = c->crypto->Open(p, n, plain.data());
                if (len < 0) continue;
                std::lock_guard<std::mutex> lk(c->mu);
                if (c->dead) continue;
                if (!(a == c->peer)) c->peer = a;   // proven above: the session follows the peer's NAT
                if (p[1] == 'X') {
                    c->dead = true;
                    c->cv.notify_all();
                    continue;
                }
                ikcp_input(c->kcp, (const char*)plain.data(), len);
                c->lastIn = NowS();
                c->Drain();
                c->cv.notify_all();
                continue;
            }
            std::lock_guard<std::mutex> lk(hmu_);
            if (handler_) handler_(a, p, n);
        }
    }

    void TickLoop() {
        while (!stop_) {
            std::vector<std::shared_ptr<KcpCore>> all;
            {
                std::lock_guard<std::mutex> lk(mu_);
                for (auto& kv : sessions_) all.push_back(kv.second);
            }
            uint32_t now = NowMs();
            for (auto& c : all) {
                std::lock_guard<std::mutex> lk(c->mu);
                if (c->dead) continue;
                ikcp_update(c->kcp, now);
                if (c->kcp->state == (IUINT32)-1) c->dead = true;   // the link is gone (too many resends)
                c->cv.notify_all();
            }
            Sleep(2);
        }
    }
};

// The stream over a KCP session. Keeps the Mux alive while it lives.
class KcpStream final : public Stream {
public:
    KcpStream(std::shared_ptr<Mux> mux, std::shared_ptr<KcpCore> c) : mux_(std::move(mux)), c_(std::move(c)) {}
    ~KcpStream() override {
        Shutdown();
        // let the last bytes (e.g. a BYE) go out before the session is dropped
        for (int i = 0; i < 50; i++) {
            {
                std::lock_guard<std::mutex> lk(c_->mu);
                if (ikcp_waitsnd(c_->kcp) == 0) break;
            }
            Sleep(10);
        }
        Addr peer;
        { std::lock_guard<std::mutex> lk(c_->mu); peer = c_->peer; }
        for (int i = 0; i < 3; i++) mux_->SendSealed(peer, *c_->crypto, 'X');
        mux_->RemoveSession(c_->conv);
    }
    bool Send(const void* p, size_t n) override {
        const char* c = (const char*)p;
        std::unique_lock<std::mutex> lk(c_->mu);
        double t0 = NowS();
        while (n) {
            if (c_->dead || shut_) return false;
            // ~450 KB queued or in flight: wait (like a full TCP send buffer), so a slow link gets fewer pictures
            // instead of old ones late; give up after the timeout
            if (ikcp_waitsnd(c_->kcp) > 384) {
                c_->cv.wait_for(lk, std::chrono::milliseconds(20));
                if (NowS() - t0 > kStreamTimeoutMs / 1000.0) return false;
                continue;
            }
            int k = (int)std::min<size_t>(n, 64 * 1024);
            int r = ikcp_send(c_->kcp, c, k);
            if (r <= 0) return false;
            c += r;
            n -= (size_t)r;
            t0 = NowS();
        }
        ikcp_flush(c_->kcp);
        return true;
    }
    bool Recv(void* p, size_t n) override {
        std::unique_lock<std::mutex> lk(c_->mu);
        char* o = (char*)p;
        double t0 = NowS();
        while (n) {
            if (c_->Avail() < n) c_->Drain();   // what waited in KCP while rbuf was full
            if (c_->Avail()) {
                size_t k = std::min(n, c_->Avail());
                memcpy(o, c_->rbuf.data() + c_->rpos, k);
                c_->rpos += k;
                o += k;
                n -= k;
                t0 = NowS();
                continue;
            }
            if (c_->dead || shut_) return false;
            c_->cv.wait_for(lk, std::chrono::milliseconds(50));
            if (NowS() - t0 > kStreamTimeoutMs / 1000.0) return false;
        }
        return true;
    }
    void Shutdown() override {
        std::lock_guard<std::mutex> lk(c_->mu);
        shut_ = true;
        c_->cv.notify_all();
    }
    std::string PeerName() const override { return c_->name; }
    bool Online() const override { return true; }
    long long Backlog() const override {
        std::lock_guard<std::mutex> lk(c_->mu);
        return (long long)ikcp_waitsnd(c_->kcp) * (long long)c_->kcp->mss;
    }
    std::string Stats() const override {
        std::lock_guard<std::mutex> lk(c_->mu);
        char b[128];
        snprintf(b, sizeof b, "round trip %d ms, %d packets waiting, %u resent after a timeout", (int)c_->kcp->rx_srtt,
                 ikcp_waitsnd(c_->kcp), (unsigned)c_->kcp->xmit);
        return b;
    }

private:
    std::shared_ptr<Mux> mux_;
    std::shared_ptr<KcpCore> c_;
    bool shut_ = false;
};

// ---------------------------------------------------------------------------------------------------------------
// UPnP (Internet Gateway Device): open the UDP port on the router
// ---------------------------------------------------------------------------------------------------------------
struct HttpResult { int status = 0; std::string body; };
static HttpResult HttpLan(const std::string& url, const char* method, const std::string& soapAction,
                          const std::string& body) {
    HttpResult r;
    std::wstring wu = W(url);
    URL_COMPONENTS uc = {};
    uc.dwStructSize = sizeof uc;
    wchar_t host[256], path[1024];
    uc.lpszHostName = host; uc.dwHostNameLength = 256;
    uc.lpszUrlPath = path; uc.dwUrlPathLength = 1024;
    if (!WinHttpCrackUrl(wu.c_str(), 0, 0, &uc)) return r;
    HINTERNET s = WinHttpOpen(L"REPAIN UPnP", WINHTTP_ACCESS_TYPE_NO_PROXY, WINHTTP_NO_PROXY_NAME, WINHTTP_NO_PROXY_BYPASS, 0);
    if (!s) return r;
    WinHttpSetTimeouts(s, 2000, 2000, 3000, 3000);
    HINTERNET c = WinHttpConnect(s, host, uc.nPort, 0);
    HINTERNET q = c ? WinHttpOpenRequest(c, W(method).c_str(), path, nullptr, WINHTTP_NO_REFERER, WINHTTP_DEFAULT_ACCEPT_TYPES, 0) : nullptr;
    if (q) {
        std::wstring hdr;
        if (!soapAction.empty())
            hdr = L"Content-Type: text/xml; charset=\"utf-8\"\r\nSOAPAction: \"" + W(soapAction) + L"\"\r\n";
        if (WinHttpSendRequest(q, hdr.empty() ? WINHTTP_NO_ADDITIONAL_HEADERS : hdr.c_str(), (DWORD)-1,
                               (LPVOID)body.data(), (DWORD)body.size(), (DWORD)body.size(), 0) &&
            WinHttpReceiveResponse(q, nullptr)) {
            DWORD st = 0, sl = sizeof st;
            WinHttpQueryHeaders(q, WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER, WINHTTP_HEADER_NAME_BY_INDEX, &st, &sl, WINHTTP_NO_HEADER_INDEX);
            r.status = (int)st;
            for (;;) {
                DWORD avail = 0;
                if (!WinHttpQueryDataAvailable(q, &avail) || !avail) break;
                std::string chunk(avail, '\0');
                DWORD got = 0;
                if (!WinHttpReadData(q, &chunk[0], avail, &got) || !got) break;
                r.body.append(chunk.data(), got);
                if (r.body.size() > 256 * 1024) break;
            }
        }
        WinHttpCloseHandle(q);
    }
    if (c) WinHttpCloseHandle(c);
    WinHttpCloseHandle(s);
    return r;
}
static std::string XmlTag(const std::string& x, const std::string& tag, size_t from = 0, size_t* end = nullptr) {
    // matches <tag> and <ns:tag>
    size_t p = from;
    for (;;) {
        p = x.find(tag + ">", p);
        if (p == std::string::npos) return std::string();
        size_t lt = x.rfind('<', p);
        if (lt != std::string::npos && x[lt + 1] != '/' && (lt + 1 == p || x.substr(lt + 1, p - lt - 1).find(':') != std::string::npos)) {
            size_t vs = p + tag.size() + 1;
            size_t ve = x.find("</", vs);
            if (ve == std::string::npos) return std::string();
            if (end) *end = ve;
            return x.substr(vs, ve - vs);
        }
        p += tag.size();
    }
}

class Upnp {
public:
    // Finds the router and maps UDP `port` -> this PC. Returns true with the router's external IP.
    bool Map(uint16_t port, std::string* externalIp, std::wstring* why) {
        if (!Discover(why)) return false;
        port_ = port;
        std::string args =
            "<NewRemoteHost></NewRemoteHost><NewExternalPort>" + std::to_string(port) +
            "</NewExternalPort><NewProtocol>UDP</NewProtocol><NewInternalPort>" + std::to_string(port) +
            "</NewInternalPort><NewInternalClient>" + localIp_ +
            "</NewInternalClient><NewEnabled>1</NewEnabled><NewPortMappingDescription>REPAIN</NewPortMappingDescription>"
            "<NewLeaseDuration>1800</NewLeaseDuration>";
        // Only a mapping that ends by itself (30 min, renewed every 10 while hosting): if the launcher is killed,
        // the port closes soon. A router that takes only permanent mappings (lease 0) is not used: no UPnP then.
        HttpResult r = Soap("AddPortMapping", args);
        if (r.status != 200) {
            wchar_t m[128];
            swprintf(m, 128, L"the router refused to open the port for a limited time (UPnP error %d)", r.status);
            *why = m;
            return false;
        }
        mapped_ = true;
        HttpResult e = Soap("GetExternalIPAddress", "");
        *externalIp = XmlTag(e.body, "NewExternalIPAddress");
        return true;
    }
    void Unmap() {
        if (!mapped_) return;
        Soap("DeletePortMapping", "<NewRemoteHost></NewRemoteHost><NewExternalPort>" + std::to_string(port_) +
                                      "</NewExternalPort><NewProtocol>UDP</NewProtocol>");
        mapped_ = false;
    }

private:
    std::string control_, service_, localIp_;
    uint16_t port_ = 0;
    bool mapped_ = false;

    HttpResult Soap(const std::string& action, const std::string& args) {
        std::string body =
            "<?xml version=\"1.0\"?><s:Envelope xmlns:s=\"http://schemas.xmlsoap.org/soap/envelope/\" "
            "s:encodingStyle=\"http://schemas.xmlsoap.org/soap/encoding/\"><s:Body><u:" + action + " xmlns:u=\"" +
            service_ + "\">" + args + "</u:" + action + "></s:Body></s:Envelope>";
        return HttpLan(control_, "POST", service_ + "#" + action, body);
    }
    bool Discover(std::wstring* why) {
        SOCKET s = socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP);
        if (s == INVALID_SOCKET) { *why = L"no network"; return false; }
        DWORD to = 300;
        setsockopt(s, SOL_SOCKET, SO_RCVTIMEO, (const char*)&to, sizeof to);
        sockaddr_in mc = {};
        mc.sin_family = AF_INET;
        mc.sin_port = htons(1900);
        inet_pton(AF_INET, "239.255.255.250", &mc.sin_addr);
        const char* types[] = {"urn:schemas-upnp-org:device:InternetGatewayDevice:1",
                               "urn:schemas-upnp-org:device:InternetGatewayDevice:2",
                               "urn:schemas-upnp-org:service:WANIPConnection:1"};
        std::vector<std::string> locations;
        double end = NowS() + 2.5;
        int sends = 0;
        while (NowS() < end) {
            if (sends < 3) {
                for (auto t : types) {
                    std::string m = std::string("M-SEARCH * HTTP/1.1\r\nHOST: 239.255.255.250:1900\r\n"
                                                "MAN: \"ssdp:discover\"\r\nMX: 2\r\nST: ") + t + "\r\n\r\n";
                    sendto(s, m.data(), (int)m.size(), 0, (sockaddr*)&mc, sizeof mc);
                }
                sends++;
            }
            char buf[2048];
            sockaddr_in from = {};
            int fl = sizeof from;
            int n = recvfrom(s, buf, sizeof buf - 1, 0, (sockaddr*)&from, &fl);
            if (n <= 0) continue;
            buf[n] = 0;
            std::string r(buf);
            std::string low = r;
            for (auto& c : low) c = (char)tolower(c);
            size_t p = low.find("\nlocation:");
            if (p == std::string::npos) continue;
            size_t vs = p + 10, ve = r.find("\r\n", vs);
            std::string loc = r.substr(vs, ve - vs);
            while (!loc.empty() && loc[0] == ' ') loc.erase(0, 1);
            if (std::find(locations.begin(), locations.end(), loc) == locations.end()) locations.push_back(loc);
            if (locations.size() >= 1 && sends >= 1 && NowS() > end - 1.5) break;
        }
        closesocket(s);
        if (locations.empty()) { *why = L"no UPnP router answered"; return false; }
        for (auto& loc : locations) {
            HttpResult d = HttpLan(loc, "GET", "", "");
            if (d.status != 200) continue;
            static const char* svcs[] = {"urn:schemas-upnp-org:service:WANIPConnection:2",
                                         "urn:schemas-upnp-org:service:WANIPConnection:1",
                                         "urn:schemas-upnp-org:service:WANPPPConnection:1"};
            for (auto sv : svcs) {
                size_t p = d.body.find(std::string(">") + sv + "<");
                if (p == std::string::npos) continue;
                size_t cend = 0;
                std::string ctl = XmlTag(d.body, "controlURL", p, &cend);
                if (ctl.empty()) continue;
                // the control URL is relative to URLBase or to the description's address
                std::string base = XmlTag(d.body, "URLBase");
                if (base.empty()) {
                    size_t sch = loc.find("://");
                    size_t sl = loc.find('/', sch == std::string::npos ? 0 : sch + 3);
                    base = sl == std::string::npos ? loc : loc.substr(0, sl);
                }
                while (!base.empty() && base.back() == '/') base.pop_back();
                control_ = ctl.find("://") != std::string::npos ? ctl : base + (ctl[0] == '/' ? "" : "/") + ctl;
                service_ = sv;
                // our address on the way to the router
                std::string hostPort = control_.substr(control_.find("://") + 3);
                std::string ghost = hostPort.substr(0, hostPort.find_first_of(":/"));
                SOCKET u = socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP);
                sockaddr_in g = {};
                g.sin_family = AF_INET;
                g.sin_port = htons(1900);
                inet_pton(AF_INET, ghost.c_str(), &g.sin_addr);
                if (connect(u, (sockaddr*)&g, sizeof g) == 0) {
                    sockaddr_in me = {};
                    int ml = sizeof me;
                    getsockname(u, (sockaddr*)&me, &ml);
                    char ip[32];
                    inet_ntop(AF_INET, &me.sin_addr, ip, sizeof ip);
                    localIp_ = ip;
                }
                closesocket(u);
                if (!localIp_.empty()) return true;
            }
        }
        *why = L"the router has no UPnP port service";
        return false;
    }
};

// ---------------------------------------------------------------------------------------------------------------
// Candidates (the addresses a side can be reached at)
// ---------------------------------------------------------------------------------------------------------------
static std::vector<std::string> StunServers() {
    std::string e = Env("REPAIN_STUN");
    std::vector<std::string> out;
    if (!e.empty()) {
        std::string cur;
        for (char c : e + ";") {
            if (c == ';' || c == ',') { if (!cur.empty()) out.push_back(cur); cur.clear(); }
            else cur += c;
        }
        return out;
    }
    return {"stun.l.google.com:19302", "stun.cloudflare.com:3478", "stun1.l.google.com:19302"};
}
static bool Keep(const char* kind) {
    std::string only = Env("REPAIN_P2P_ONLY");
    return only.empty() || only.find(kind) != std::string::npos;
}

// Deletes a Rendezvous on another thread: closing its WebSocket connections can take seconds (a receive that
// must time out), and nobody should wait for that.
struct DetachDelete {
    // (in a deleter, which runs in noexcept code: a thread that cannot be created deletes it here instead)
    void operator()(rdv::Rendezvous* r) const {
        if (!r) return;
        try { std::thread([r] { delete r; }).detach(); } catch (...) { delete r; }
    }
};
using RdvPtr = std::unique_ptr<rdv::Rendezvous, DetachDelete>;

// Calls from the brokers' threads into an object that may be gone: they pass through the gate, which Close()
// shuts (waiting for a call in progress).
struct Gate {
    std::mutex mu;
    bool open = true;
    void Close() { std::lock_guard<std::mutex> lk(mu); open = false; }
};

// key=value lines (values may repeat: c=)
static std::string Field(const std::string& msg, const std::string& key) {
    size_t p = 0;
    while (p < msg.size()) {
        size_t e = msg.find('\n', p);
        if (e == std::string::npos) e = msg.size();
        std::string line = msg.substr(p, e - p);
        if (line.compare(0, key.size() + 1, key + "=") == 0) return line.substr(key.size() + 1);
        p = e + 1;
    }
    return std::string();
}
static std::vector<std::string> Fields(const std::string& msg, const std::string& key) {
    std::vector<std::string> out;
    size_t p = 0;
    while (p < msg.size()) {
        size_t e = msg.find('\n', p);
        if (e == std::string::npos) e = msg.size();
        std::string line = msg.substr(p, e - p);
        if (line.compare(0, key.size() + 1, key + "=") == 0) out.push_back(line.substr(key.size() + 1));
        p = e + 1;
    }
    return out;
}
static bool FromHex(const std::string& h, uint8_t* out, size_t n) {
    if (h.size() != n * 2) return false;
    for (size_t i = 0; i < n; i++) {
        unsigned v;
        if (sscanf(h.c_str() + 2 * i, "%2x", &v) != 1) return false;
        out[i] = (uint8_t)v;
    }
    return true;
}

bool SessionCryptoSelfTest(std::string* why) {
    rdv::Key code, other;
    if (!rdv::DeriveKey("K7QM-4XHT-9CRA", &code) || !rdv::DeriveKey("K7QM-4XHT-9CRB", &other)) { *why = "key"; return false; }
    uint8_t pr[16], hr[16];
    rdv::Random(pr, 16);
    rdv::Random(hr, 16);
    SessCrypto host, player, stranger;
    if (!host.Init(code, pr, hr, 1234, true) || !player.Init(code, pr, hr, 1234, false) ||
        !stranger.Init(other, pr, hr, 1234, false)) { *why = "init"; return false; }
    const char msg[] = "a KCP segment";
    uint8_t pkt[64], back[64], pkt2[64];
    int n = player.Seal('K', msg, (int)sizeof msg, pkt);
    if (n != (int)sizeof msg + kSessOver) { *why = "seal size"; return false; }
    memcpy(pkt2, pkt, (size_t)n);
    if (host.Open(pkt, n, back) != (int)sizeof msg || memcmp(back, msg, sizeof msg) != 0) { *why = "round trip"; return false; }
    if (host.Open(pkt2, n, back) >= 0) { *why = "replayed packet accepted"; return false; }
    n = player.Seal('K', msg, (int)sizeof msg, pkt);
    pkt[kSessHead + 2] ^= 1;
    if (host.Open(pkt, n, back) >= 0) { *why = "changed data accepted"; return false; }
    n = player.Seal('K', msg, (int)sizeof msg, pkt);
    pkt[1] = 'X';
    if (host.Open(pkt, n, back) >= 0) { *why = "changed type accepted"; return false; }
    n = player.Seal('K', msg, (int)sizeof msg, pkt);
    if (player.Open(pkt, n, back) >= 0) { *why = "own direction accepted"; return false; }
    n = stranger.Seal('K', msg, (int)sizeof msg, pkt);
    if (host.Open(pkt, n, back) >= 0) { *why = "other code's key accepted"; return false; }
    n = host.Seal('A', nullptr, 0, pkt);
    if (n != kSessOver || player.Open(pkt, n, back) != 0) { *why = "empty packet"; return false; }
    // out of order within the window: accepted once each; far older than the window: refused
    uint8_t p1[64], p2[64];
    int n1 = host.Seal('K', msg, (int)sizeof msg, p1), n2 = host.Seal('K', msg, (int)sizeof msg, p2);
    if (player.Open(p2, n2, back) < 0 || player.Open(p1, n1, back) < 0 || player.Open(p1, n1, back) >= 0) {
        *why = "out-of-order window";
        return false;
    }
    uint8_t old[64];
    int no = host.Seal('K', msg, (int)sizeof msg, old);
    for (int i = 0; i < 1100; i++) { n = host.Seal('K', msg, (int)sizeof msg, pkt); player.Open(pkt, n, back); }
    if (player.Open(old, no, back) >= 0) { *why = "packet older than the window accepted"; return false; }
    return true;
}

// ---------------------------------------------------------------------------------------------------------------
// The online host
// ---------------------------------------------------------------------------------------------------------------
class Host final : public OnlineHost {
public:
    bool Start(uint16_t port, const std::string& code, std::wstring& err) {
        code_ = code.empty() ? NewCode() : code;
        if (!rdv::DeriveKey(code_, &key_)) { err = L"the system crypto (bcrypt) failed"; return false; }
        mux_ = std::make_shared<Mux>();
        if (!mux_->Open(port, err)) return false;
        mux_->SetHandler([this](const Addr& a, const uint8_t* p, int n) { OnPacket(a, p, n); });
        auto gate = gate_;
        rdv_.reset(rdv::Start(rdv::DefaultUrls(), [this, gate](const std::string& t, const std::string& m) {
            std::lock_guard<std::mutex> lk(gate->mu);
            if (gate->open) OnMessage(t, m);
        }).release());
        rdv_->Subscribe(key_.topic + "/h");
        gather_ = std::thread([this] { Gather(); });
        punch_ = std::thread([this] { PunchLoop(); });
        Log(L"netplay online: hosting with a code on UDP %u", (unsigned)mux_->Port());
        return true;
    }
    ~Host() override { Stop(); }

    std::unique_ptr<Stream> Accept(int ms) override {
        std::unique_lock<std::mutex> lk(mu_);
        cv_.wait_for(lk, std::chrono::milliseconds(ms), [&] { return stop_ || !ready_.empty(); });
        if (stop_ || ready_.empty()) return nullptr;
        auto c = ready_.front();
        ready_.pop_front();
        joins_++;
        return std::make_unique<KcpStream>(mux_, c);
    }
    HostInfo Info() override {
        HostInfo i;
        i.code = code_;
        int c = rdv_ ? rdv_->Connected() : 0, t = rdv_ ? rdv_->Total() : 0;
        wchar_t m[128];
        if (c > 0) swprintf(m, 128, L"online (%d of %d meeting points)", c, t);
        else if (rdv_ && !rdv_->LastError().empty()) swprintf(m, 128, L"no meeting point reached yet");
        else swprintf(m, 128, L"connecting to the meeting points");
        i.rendezvous = m;
        std::lock_guard<std::mutex> lk(mu_);
        i.upnp = upnp_;
        i.publicAddr = W(publicAddr_);
        i.joins = joins_;
        return i;
    }
    void Stop() override {
        {
            std::lock_guard<std::mutex> lk(mu_);
            if (stop_) return;
            stop_ = true;
        }
        cv_.notify_all();
        if (gather_.joinable()) gather_.join();
        if (punch_.joinable()) punch_.join();
        gate_->Close();
        rdv_.reset();
        if (upnpObj_) upnpObj_->Unmap();
        // streams already accepted keep the Mux alive; it closes with the last of them
        if (mux_) {
            mux_->SetHandler(nullptr);
            std::lock_guard<std::mutex> lk(mu_);
            ready_.clear();
        }
        mux_.reset();
    }

private:
    struct Pending {
        std::shared_ptr<SessCrypto> crypto;   // the session key (hellos, acks and the stream are sealed with it)
        std::vector<Addr> cands;
        double until;
        double first;   // when the join was first seen: repeats can keep it pending for 40 s at most
        std::shared_ptr<KcpCore> core;
    };
    std::string code_;
    rdv::Key key_;
    std::shared_ptr<Mux> mux_;
    std::shared_ptr<Gate> gate_ = std::make_shared<Gate>();
    RdvPtr rdv_;
    std::unique_ptr<Upnp> upnpObj_;
    std::thread gather_, punch_;
    std::mutex mu_;
    std::condition_variable cv_;
    bool stop_ = false;
    std::vector<std::string> cands_;
    std::wstring upnp_ = L"looking for a UPnP router";
    std::string publicAddr_;
    std::map<std::string, Pending> pending_;   // by client nonce
    std::map<std::string, double> doneNonces_; // nonces of joins that ended, kept 1300 s: a replayed join is ignored
    std::deque<std::shared_ptr<KcpCore>> ready_;
    int joins_ = 0;

    void Gather() {
        uint16_t port = mux_->Port();
        bool v6g = false;
        std::vector<std::string> local = LocalAddrs(port, &v6g);
        {
            std::lock_guard<std::mutex> lk(mu_);
            for (auto& a : local) {
                bool v6 = a[0] == '[';
                if ((v6 && Keep("v6")) || (!v6 && Keep("lan"))) cands_.push_back(a);
            }
        }
        std::vector<std::string> pub = Keep("stun") ? mux_->Stun(StunServers(), 2500) : std::vector<std::string>();
        {
            std::lock_guard<std::mutex> lk(mu_);
            for (auto& a : pub) if (std::find(cands_.begin(), cands_.end(), a) == cands_.end()) cands_.push_back(a);
            if (!pub.empty()) publicAddr_ = pub[0];
        }
        if (stop_) return;
        if (Env("REPAIN_NO_UPNP").empty() && Keep("upnp")) {
            upnpObj_ = std::make_unique<Upnp>();
            std::string ext;
            std::wstring why;
            bool ok = upnpObj_->Map(port, &ext, &why);
            std::lock_guard<std::mutex> lk(mu_);
            if (ok) {
                wchar_t m[96];
                swprintf(m, 96, L"UDP port %u opened on the router", (unsigned)port);
                upnp_ = m;
                if (!ext.empty()) {
                    std::string a = ext + ":" + std::to_string(port);
                    if (std::find(cands_.begin(), cands_.end(), a) == cands_.end()) cands_.push_back(a);
                }
            } else {
                upnp_ = why;
                upnpObj_.reset();
            }
        } else {
            std::lock_guard<std::mutex> lk(mu_);
            upnp_ = L"UPnP not used";
        }
        std::wstring all;
        { std::lock_guard<std::mutex> lk(mu_); for (auto& c : cands_) all += W(c) + L" "; }
        Log(L"netplay online: host addresses %s; %s", all.c_str(), upnp_.c_str());
    }

    void OnMessage(const std::string& topic, const std::string& payload) {
        if (topic != key_.topic + "/h") return;
        std::string m;
        if (!rdv::Open(key_, payload, &m)) return;   // not for this code
        if (Field(m, "t") != "join") return;
        std::string nonce = Field(m, "n");
        uint8_t playerRand[16];
        if (nonce.size() != 16 || !FromHex(Field(m, "r"), playerRand, 16)) return;   // an older player build
        // a join message seen on a broker can be sent again by anyone: too old ones (10 min, for clocks that
        // differ), and ones whose join already ended, are ignored
        long long ts = _atoi64(Field(m, "ts").c_str());
        long long now = (long long)time(nullptr);
        if (ts <= 0 || ts < now - 600 || ts > now + 600) return;
        std::string reply;
        {
            std::lock_guard<std::mutex> lk(mu_);
            if (stop_ || doneNonces_.count(nonce)) return;
            auto it = pending_.find(nonce);
            if (it == pending_.end()) {
                if (pending_.size() >= 16) return;   // many joins at once: not a few friends
                Pending p;
                uint8_t hostRand[16];
                uint32_t conv = 0;
                rdv::Random(hostRand, 16);
                while (!conv) rdv::Random(&conv, 4);
                p.crypto = std::make_shared<SessCrypto>();
                if (!p.crypto->Init(key_, playerRand, hostRand, conv, true)) return;
                for (auto& c : Fields(m, "c")) {
                    Addr a;
                    if (ParseAddr(c, &a) && p.cands.size() < 12) p.cands.push_back(a);
                }
                p.until = NowS() + 20;
                p.first = NowS();
                it = pending_.emplace(nonce, std::move(p)).first;
                it->second.crypto->hostRandHex = rdv::Hex(hostRand, 16);
                Log(L"netplay online: a player with the code asks to join (%d addresses)", (int)it->second.cands.size());
            } else if (it->second.core) {
                return;   // that player is in already
            } else {
                // the same player asking again (from another broker), or someone replaying it: never past 40 s
                it->second.until = (std::min)(NowS() + 20, it->second.first + 40);
            }
            reply = "t=ok\nn=" + nonce + "\nts=" + std::to_string(now) + "\nr=" + it->second.crypto->hostRandHex +
                    "\nconv=" + std::to_string(it->second.crypto->conv) + "\n";
            for (auto& c : cands_) reply += "c=" + c + "\n";
        }
        std::string sealed;
        if (rdv::Seal(key_, reply, &sealed)) rdv_->Publish(key_.topic + "/c/" + nonce, sealed);
    }

    // A sealed hello / ack from a player's address: proves the path; the first one makes the session. Anything
    // else that reaches here (not a packet of a running session) is dropped.
    void OnPacket(const Addr& a, const uint8_t* p, int n) {
        if (n != kSessOver || (p[1] != 'H' && p[1] != 'A')) return;
        uint32_t conv;
        memcpy(&conv, p + 2, 4);
        std::lock_guard<std::mutex> lk(mu_);
        for (auto& kv : pending_) {
            Pending& pd = kv.second;
            if (pd.crypto->conv != conv) continue;
            uint8_t none[1];
            if (pd.crypto->Open(p, n, none) != 0) return;   // not sealed with this session's key, or seen before
            pd.crypto->Prove(a);
            if (p[1] == 'H') mux_->SendSealed(a, *pd.crypto, 'A');
            if (!pd.core) {
                pd.core = mux_->AddSession(pd.crypto, a);
                pd.until = NowS() + 60;
                ready_.push_back(pd.core);
                cv_.notify_all();
                Log(L"netplay online: path open to %s", W(AddrText(a)).c_str());
            }
            return;
        }
    }

    // Sends hellos to every waiting player's addresses (opens this side's NAT for their packets). Renews the UPnP
    // mapping every 10 minutes (it was asked for 30: a mapping left by a crash goes away by itself soon).
    void PunchLoop() {
        double renew = NowS() + 600;
        while (true) {
            if (NowS() > renew) {
                renew = NowS() + 600;
                if (upnpObj_) {
                    std::string ext;
                    std::wstring why;
                    upnpObj_->Map(mux_->Port(), &ext, &why);
                }
            }
            {
                std::unique_lock<std::mutex> lk(mu_);
                if (cv_.wait_for(lk, std::chrono::milliseconds(150), [&] { return stop_; })) break;
                double now = NowS();
                for (auto it = pending_.begin(); it != pending_.end();) {
                    if (now > it->second.until && (!it->second.core || it->second.core.use_count() <= 1)) {
                        // kept longer than a join's time is accepted (+-600 s around the host's clock, so a
                        // replay is valid for up to 1200 s after it was sent)
                        doneNonces_[it->first] = now + 1300;
                        it = pending_.erase(it);
                        continue;
                    }
                    if (!it->second.core)
                        for (auto& a : it->second.cands) mux_->SendSealed(a, *it->second.crypto, 'H');
                    ++it;
                }
                for (auto it = doneNonces_.begin(); it != doneNonces_.end();)
                    it = now > it->second ? doneNonces_.erase(it) : std::next(it);
            }
        }
    }
};

std::unique_ptr<OnlineHost> StartOnlineHost(uint16_t port, const std::string& code, std::wstring& err) {
    auto h = std::make_unique<Host>();
    if (!h->Start(port, code, err)) return nullptr;
    return h;
}

// ---------------------------------------------------------------------------------------------------------------
// Joining with a code
// ---------------------------------------------------------------------------------------------------------------
std::unique_ptr<Stream> JoinWithCode(const std::string& code, const std::atomic<bool>& quit,
                                     const std::function<void(const std::wstring&)>& status, std::wstring& err) {
    rdv::Key key;
    if (!rdv::DeriveKey(code, &key)) { err = L"the system crypto (bcrypt) failed"; return nullptr; }
    auto mux = std::make_shared<Mux>();
    if (!mux->Open(0, err)) return nullptr;

    uint8_t nb[8], playerRand[16];
    rdv::Random(nb, 8);
    rdv::Random(playerRand, 16);
    std::string nonce = rdv::Hex(nb, 8);
    // what the callbacks fill in; shared, so a late callback never touches this function's stack
    struct JoinShared {
        std::mutex mu;
        std::condition_variable cv;
        std::string reply;   // decrypted host answer
        std::shared_ptr<SessCrypto> crypto;
        bool have = false;
        Addr chosen;
    };
    auto js = std::make_shared<JoinShared>();
    std::mutex& mu = js->mu;
    std::condition_variable& cv = js->cv;
    std::string& reply = js->reply;
    std::string replyTopic = key.topic + "/c/" + nonce;
    RdvPtr rv(rdv::Start(rdv::DefaultUrls(), [js, key, replyTopic, nonce](const std::string& t, const std::string& m) {
        if (t != replyTopic) return;
        std::string plain;
        if (!rdv::Open(key, m, &plain) || Field(plain, "t") != "ok") return;
        // the answer to this join, not an old one sent again
        if (Field(plain, "n") != nonce) return;
        long long ts = _atoi64(Field(plain, "ts").c_str()), now = (long long)time(nullptr);
        if (ts < now - 600 || ts > now + 600) return;
        std::lock_guard<std::mutex> lk(js->mu);
        if (js->reply.empty()) js->reply = plain;
        js->cv.notify_all();
    }).release());
    rv->Subscribe(key.topic + "/c/" + nonce);

    status(L"finding this PC's addresses");
    bool v6g = false;
    std::vector<std::string> cands;
    for (auto& a : LocalAddrs(mux->Port(), &v6g)) {
        bool v6 = a[0] == '[';
        if ((v6 && Keep("v6")) || (!v6 && Keep("lan"))) cands.push_back(a);
    }
    if (Keep("stun"))
        for (auto& a : mux->Stun(StunServers(), 2000))
            if (std::find(cands.begin(), cands.end(), a) == cands.end()) cands.push_back(a);

    // wait for a meeting point
    status(L"connecting to the meeting points");
    double t0 = NowS();
    while (rv->Connected() == 0 && !quit && NowS() - t0 < 15) Sleep(100);
    if (quit) return nullptr;
    if (rv->Connected() == 0) {
        err = L"cannot reach the online meeting points: check the internet connection or the firewall (" +
              rv->LastError() + L")";
        return nullptr;
    }
    std::string msg = "t=join\nv=2\nn=" + nonce + "\nts=" + std::to_string((long long)time(nullptr)) +
                      "\nr=" + rdv::Hex(playerRand, 16) + "\n";
    for (auto& c : cands) msg += "c=" + c + "\n";
    status(L"looking for the host with this code");
    t0 = NowS();
    double lastPub = 0;
    {
        std::unique_lock<std::mutex> lk(mu);
        while (reply.empty() && !quit && NowS() - t0 < 20) {
            if (NowS() - lastPub > 2.0) {   // again every 2 s: a broker may have connected since
                lk.unlock();
                std::string sealed;
                if (rdv::Seal(key, msg, &sealed)) rv->Publish(key.topic + "/h", sealed);
                lastPub = NowS();
                lk.lock();
            }
            cv.wait_for(lk, std::chrono::milliseconds(100));
        }
    }
    if (quit) return nullptr;
    if (reply.empty()) {
        err = L"no host answered this code: check the code, and that the host is still hosting";
        return nullptr;
    }
    uint32_t conv = (uint32_t)strtoul(Field(reply, "conv").c_str(), nullptr, 10);
    uint8_t hostRand[16];
    if (!FromHex(Field(reply, "r"), hostRand, 16) || !conv) {
        err = L"the host's answer is not valid (is the host's REPAIN up to date?)";
        return nullptr;
    }
    auto sc = std::make_shared<SessCrypto>();
    if (!sc->Init(key, playerRand, hostRand, conv, false)) { err = L"the system crypto (bcrypt) failed"; return nullptr; }
    js->crypto = sc;
    std::vector<Addr> hostAddrs;
    for (auto& c : Fields(reply, "c")) {
        Addr a;
        if (ParseAddr(c, &a) && hostAddrs.size() < 12) hostAddrs.push_back(a);
    }
    if (hostAddrs.empty()) { err = L"the host has no address yet: try again in a few seconds"; return nullptr; }

    // punch: hellos to every host address; the first address that answers (hello or ack) is the path
    status(L"opening the path to the host");
    Addr& chosen = js->chosen;
    bool& have = js->have;
    Mux* mx = mux.get();
    mux->SetHandler([js, mx](const Addr& a, const uint8_t* p, int n) {
        uint8_t none[1];
        if (n != kSessOver || (p[1] != 'H' && p[1] != 'A') || js->crypto->Open(p, n, none) != 0) return;
        js->crypto->Prove(a);
        if (p[1] == 'H') mx->SendSealed(a, *js->crypto, 'A');
        std::lock_guard<std::mutex> lk(js->mu);
        if (!js->have) { js->chosen = a; js->have = true; js->cv.notify_all(); }
    });
    t0 = NowS();
    {
        std::unique_lock<std::mutex> lk(mu);
        while (!have && !quit && NowS() - t0 < 12) {
            lk.unlock();
            for (auto& a : hostAddrs) mux->SendSealed(a, *sc, 'H');
            lk.lock();
            cv.wait_for(lk, std::chrono::milliseconds(150));
        }
    }
    if (quit) return nullptr;
    if (!have) {
        err = L"found the host, but no network path opened between the two PCs (a strict router or provider NAT "
              L"on both sides). See the README, MULTIPLAYER: a virtual LAN (Tailscale) or a port forward on the host.";
        return nullptr;
    }
    // a few more acks so the host's side is open too, then the stream
    for (int i = 0; i < 3; i++) mux->SendSealed(chosen, *sc, 'H');
    auto core = mux->AddSession(sc, chosen);
    mux->SetHandler([js, mx](const Addr& a, const uint8_t* p, int n) {
        uint8_t none[1];
        if (n != kSessOver || p[1] != 'H' || js->crypto->Open(p, n, none) != 0) return;
        js->crypto->Prove(a);
        mx->SendSealed(a, *js->crypto, 'A');
    });
    Log(L"netplay online: path open to the host at %s", W(AddrText(chosen)).c_str());
    rv.reset();   // the meeting points are not needed any more (closed on another thread: the stream starts now)
    return std::make_unique<KcpStream>(mux, core);
}

}  // namespace p2p
