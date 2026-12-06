// rendezvous.cpp -- MQTT 3.1.1 over WebSockets (WinHTTP), and the join-code crypto (see rendezvous.h).
#include "rendezvous.h"

#include <bcrypt.h>
#include <winhttp.h>

#include <atomic>
#include <chrono>
#include <cstring>
#include <mutex>
#include <set>
#include <thread>

#ifndef STATUS_SUCCESS
#define STATUS_SUCCESS ((NTSTATUS)0x00000000L)
#endif
#ifndef WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY
#define WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY 4
#endif

namespace rdv {

static std::wstring Wide(const std::string& s) {
    if (s.empty()) return std::wstring();
    int n = MultiByteToWideChar(CP_UTF8, 0, s.data(), (int)s.size(), nullptr, 0);
    std::wstring w(n, L'\0');
    MultiByteToWideChar(CP_UTF8, 0, s.data(), (int)s.size(), &w[0], n);
    return w;
}

// ---------------------------------------------------------------------------------------------------------------
// Crypto
// ---------------------------------------------------------------------------------------------------------------
void Random(void* p, size_t n) {
    if (BCryptGenRandom(nullptr, (PUCHAR)p, (ULONG)n, BCRYPT_USE_SYSTEM_PREFERRED_RNG) != STATUS_SUCCESS) {
        // never expected; still not all zeros
        LARGE_INTEGER c;
        for (size_t i = 0; i < n; i++) { QueryPerformanceCounter(&c); ((uint8_t*)p)[i] = (uint8_t)(c.QuadPart * 2654435761u >> 13); }
    }
}

std::string Hex(const void* p, size_t n) {
    static const char* d = "0123456789abcdef";
    std::string s;
    for (size_t i = 0; i < n; i++) { s += d[((const uint8_t*)p)[i] >> 4]; s += d[((const uint8_t*)p)[i] & 15]; }
    return s;
}

static bool Sha256(const void* p, size_t n, uint8_t out[32]) {
    BCRYPT_ALG_HANDLE a = nullptr;
    if (BCryptOpenAlgorithmProvider(&a, BCRYPT_SHA256_ALGORITHM, nullptr, 0) != STATUS_SUCCESS) return false;
    bool ok = BCryptHash(a, nullptr, 0, (PUCHAR)p, (ULONG)n, out, 32) == STATUS_SUCCESS;
    BCryptCloseAlgorithmProvider(a, 0);
    return ok;
}

bool DeriveKey(const std::string& code, Key* key) {
    static const char salt[] = "REPAIN join code v1";
    BCRYPT_ALG_HANDLE a = nullptr;
    if (BCryptOpenAlgorithmProvider(&a, BCRYPT_SHA256_ALGORITHM, nullptr, BCRYPT_ALG_HANDLE_HMAC_FLAG) != STATUS_SUCCESS)
        return false;
    NTSTATUS st = BCryptDeriveKeyPBKDF2(a, (PUCHAR)code.data(), (ULONG)code.size(), (PUCHAR)salt,
                                        (ULONG)(sizeof salt - 1), 20000, key->k, 32, 0);
    BCryptCloseAlgorithmProvider(a, 0);
    if (st != STATUS_SUCCESS) return false;
    uint8_t t[64], h[32];
    memcpy(t, "REPAIN topic", 12);
    memcpy(t + 12, key->k, 32);
    if (!Sha256(t, 44, h)) return false;
    key->topic = "repain/j1/" + Hex(h, 16);
    return true;
}

static bool Gcm(const Key& key, bool enc, const uint8_t* nonce, const uint8_t* in, size_t n, uint8_t* out,
                uint8_t* tag) {
    BCRYPT_ALG_HANDLE a = nullptr;
    BCRYPT_KEY_HANDLE k = nullptr;
    bool ok = false;
    if (BCryptOpenAlgorithmProvider(&a, BCRYPT_AES_ALGORITHM, nullptr, 0) != STATUS_SUCCESS) return false;
    do {
        if (BCryptSetProperty(a, BCRYPT_CHAINING_MODE, (PUCHAR)BCRYPT_CHAIN_MODE_GCM,
                              (ULONG)sizeof(BCRYPT_CHAIN_MODE_GCM), 0) != STATUS_SUCCESS)
            break;
        if (BCryptGenerateSymmetricKey(a, &k, nullptr, 0, (PUCHAR)key.k, 32, 0) != STATUS_SUCCESS) break;
        BCRYPT_AUTHENTICATED_CIPHER_MODE_INFO info;
        BCRYPT_INIT_AUTH_MODE_INFO(info);
        info.pbNonce = (PUCHAR)nonce;
        info.cbNonce = 12;
        info.pbTag = tag;
        info.cbTag = 16;
        ULONG got = 0;
        NTSTATUS st = enc ? BCryptEncrypt(k, (PUCHAR)in, (ULONG)n, &info, nullptr, 0, out, (ULONG)n, &got, 0)
                          : BCryptDecrypt(k, (PUCHAR)in, (ULONG)n, &info, nullptr, 0, out, (ULONG)n, &got, 0);
        ok = st == STATUS_SUCCESS && got == n;
    } while (false);
    if (k) BCryptDestroyKey(k);
    BCryptCloseAlgorithmProvider(a, 0);
    return ok;
}

bool Hmac256(const void* key, size_t keyLen, const void* p, size_t n, uint8_t out[32]) {
    BCRYPT_ALG_HANDLE a = nullptr;
    if (BCryptOpenAlgorithmProvider(&a, BCRYPT_SHA256_ALGORITHM, nullptr, BCRYPT_ALG_HANDLE_HMAC_FLAG) != STATUS_SUCCESS)
        return false;
    bool ok = BCryptHash(a, (PUCHAR)key, (ULONG)keyLen, (PUCHAR)p, (ULONG)n, out, 32) == STATUS_SUCCESS;
    BCryptCloseAlgorithmProvider(a, 0);
    return ok;
}

Aead::~Aead() {
    if (key_) BCryptDestroyKey((BCRYPT_KEY_HANDLE)key_);
    if (alg_) BCryptCloseAlgorithmProvider((BCRYPT_ALG_HANDLE)alg_, 0);
}
bool Aead::Init(const uint8_t key[32]) {
    BCRYPT_ALG_HANDLE a = nullptr;
    BCRYPT_KEY_HANDLE k = nullptr;
    if (BCryptOpenAlgorithmProvider(&a, BCRYPT_AES_ALGORITHM, nullptr, 0) != STATUS_SUCCESS) return false;
    if (BCryptSetProperty(a, BCRYPT_CHAINING_MODE, (PUCHAR)BCRYPT_CHAIN_MODE_GCM, (ULONG)sizeof(BCRYPT_CHAIN_MODE_GCM),
                          0) != STATUS_SUCCESS ||
        BCryptGenerateSymmetricKey(a, &k, nullptr, 0, (PUCHAR)key, 32, 0) != STATUS_SUCCESS) {
        BCryptCloseAlgorithmProvider(a, 0);
        return false;
    }
    alg_ = a;
    key_ = k;
    return true;
}
static bool AeadRun(void* key, bool enc, const uint8_t nonce[12], const uint8_t* aad, size_t aadLen,
                    const uint8_t* in, size_t n, uint8_t* out, uint8_t* tag) {
    if (!key) return false;
    BCRYPT_AUTHENTICATED_CIPHER_MODE_INFO info;
    BCRYPT_INIT_AUTH_MODE_INFO(info);
    info.pbNonce = (PUCHAR)nonce;
    info.cbNonce = 12;
    info.pbAuthData = (PUCHAR)aad;
    info.cbAuthData = (ULONG)aadLen;
    info.pbTag = tag;
    info.cbTag = 16;
    ULONG got = 0;
    uint8_t dummy;
    PUCHAR o = n ? out : &dummy;
    NTSTATUS st = enc ? BCryptEncrypt((BCRYPT_KEY_HANDLE)key, (PUCHAR)in, (ULONG)n, &info, nullptr, 0, o, (ULONG)n, &got, 0)
                      : BCryptDecrypt((BCRYPT_KEY_HANDLE)key, (PUCHAR)in, (ULONG)n, &info, nullptr, 0, o, (ULONG)n, &got, 0);
    return st == STATUS_SUCCESS && got == n;
}
bool Aead::Seal(const uint8_t nonce[12], const uint8_t* aad, size_t aadLen, const uint8_t* in, size_t n, uint8_t* out) {
    return AeadRun(key_, true, nonce, aad, aadLen, in, n, out, out + n);
}
bool Aead::Open(const uint8_t nonce[12], const uint8_t* aad, size_t aadLen, const uint8_t* in, size_t n, uint8_t* out) {
    uint8_t tag[16];
    memcpy(tag, in + n, 16);
    return AeadRun(key_, false, nonce, aad, aadLen, in, n, out, tag);
}

bool Seal(const Key& key, const std::string& plain, std::string* out) {
    std::string o(12 + plain.size() + 16, '\0');
    uint8_t* b = (uint8_t*)&o[0];
    Random(b, 12);
    if (!Gcm(key, true, b, (const uint8_t*)plain.data(), plain.size(), b + 12, b + 12 + plain.size())) return false;
    *out = o;
    return true;
}

bool Open(const Key& key, const std::string& msg, std::string* plain) {
    if (msg.size() < 28 || msg.size() > 65536) return false;
    size_t n = msg.size() - 28;
    std::string p(n, '\0');
    uint8_t tag[16];
    memcpy(tag, msg.data() + 12 + n, 16);
    if (!Gcm(key, false, (const uint8_t*)msg.data(), (const uint8_t*)msg.data() + 12, n, (uint8_t*)&p[0], tag))
        return false;
    *plain = p;
    return true;
}

std::vector<std::string> DefaultUrls() {
    char v[2048];
    DWORD n = GetEnvironmentVariableA("REPAIN_RENDEZVOUS", v, sizeof v);
    std::vector<std::string> out;
    if (n && n < sizeof v) {
        std::string s(v, n), cur;
        for (char c : s + ";") {
            if (c == ';' || c == ',' || c == ' ') { if (!cur.empty()) out.push_back(cur); cur.clear(); }
            else cur += c;
        }
        if (!out.empty()) return out;
    }
    // Free public brokers, MQTT over secure WebSockets (port 443-like TLS on their WebSocket ports).
    return {
        "wss://broker.hivemq.com:8884/mqtt",
        "wss://broker.emqx.io:8084/mqtt",
        "wss://test.mosquitto.org:8081/",
        "wss://mqtt.eclipseprojects.io:443/mqtt",   // port 443: passes firewalls that allow only web traffic
    };
}

// ---------------------------------------------------------------------------------------------------------------
// MQTT over WebSocket
// ---------------------------------------------------------------------------------------------------------------
static void PutLen(std::string& o, size_t n) {
    do {
        uint8_t b = (uint8_t)(n & 0x7F);
        n >>= 7;
        if (n) b |= 0x80;
        o += (char)b;
    } while (n);
}
static void PutStr(std::string& o, const std::string& s) {
    o += (char)(s.size() >> 8);
    o += (char)(s.size() & 0xFF);
    o += s;
}
static std::string Packet(uint8_t head, const std::string& body) {
    std::string o(1, (char)head);
    PutLen(o, body.size());
    return o + body;
}

struct Url {
    bool secure = true;
    std::wstring host, path;
    INTERNET_PORT port = 443;
};
static bool ParseUrl(const std::string& u, Url* out) {
    size_t p = u.find("://");
    if (p == std::string::npos) return false;
    std::string scheme = u.substr(0, p), rest = u.substr(p + 3);
    if (scheme == "wss") out->secure = true;
    else if (scheme == "ws") out->secure = false;
    else return false;
    size_t slash = rest.find('/');
    std::string hp = slash == std::string::npos ? rest : rest.substr(0, slash);
    std::string path = slash == std::string::npos ? "/" : rest.substr(slash);
    size_t colon = hp.rfind(':');
    int port = out->secure ? 443 : 80;
    if (colon != std::string::npos && hp.find(']') == std::string::npos) {
        port = atoi(hp.c_str() + colon + 1);
        hp = hp.substr(0, colon);
    }
    if (hp.empty() || port <= 0 || port > 65535) return false;
    out->host = Wide(hp);
    out->path = Wide(path);
    out->port = (INTERNET_PORT)port;
    return true;
}

struct Broker {
    std::string url;
    std::mutex mu;             // ws handle and sending
    HINTERNET session = nullptr, connect = nullptr, ws = nullptr;
    std::atomic<bool> ready{false};
    std::wstring err;
    uint16_t nextId = 1;
    std::thread t;
};

class Impl final : public Rendezvous {
public:
    Impl(const std::vector<std::string>& urls, MessageFn fn) : onMessage_(std::move(fn)) {
        for (auto& u : urls) {
            auto b = std::make_unique<Broker>();
            b->url = u;
            brokers_.push_back(std::move(b));
        }
        // A thread that cannot be created (Windows out of resources) must not leave the others joinable when the
        // constructor unwinds (std::terminate): stop and join what started, then rethrow.
        try {
            for (auto& b : brokers_) {
                Broker* bp = b.get();
                b->t = std::thread([this, bp] { Run(bp); });
            }
        } catch (...) {
            stop_ = true;
            for (auto& b : brokers_) Close(b.get());
            for (auto& b : brokers_) if (b->t.joinable()) b->t.join();
            throw;
        }
        try { pinger_ = std::thread([this] {
            int ticks = 0;
            while (!stop_) {
                Sleep(100);
                if (++ticks < 200) continue;   // every 20 s
                ticks = 0;
                for (auto& b : brokers_) Send(b.get(), std::string("\xC0\x00", 2));
            }
        }); } catch (...) {
            stop_ = true;
            for (auto& b : brokers_) Close(b.get());
            for (auto& b : brokers_) if (b->t.joinable()) b->t.join();
            throw;
        }
    }
    ~Impl() override {
        stop_ = true;
        for (auto& b : brokers_) Close(b.get());
        for (auto& b : brokers_) if (b->t.joinable()) b->t.join();
        if (pinger_.joinable()) pinger_.join();
    }
    void Subscribe(const std::string& topic) override {
        { std::lock_guard<std::mutex> lk(mu_); topics_.insert(topic); }
        for (auto& b : brokers_) if (b->ready) SendSubscribe(b.get(), topic);
    }
    void Publish(const std::string& topic, const std::string& payload) override {
        std::string body;
        PutStr(body, topic);
        body += payload;
        std::string pk = Packet(0x30, body);
        for (auto& b : brokers_) if (b->ready) Send(b.get(), pk);
    }
    int Connected() const override {
        int n = 0;
        for (auto& b : brokers_) n += b->ready ? 1 : 0;
        return n;
    }
    int Total() const override { return (int)brokers_.size(); }
    std::wstring LastError() const override {
        std::lock_guard<std::mutex> lk(mu_);
        return lastErr_;
    }

private:
    MessageFn onMessage_;
    std::vector<std::unique_ptr<Broker>> brokers_;
    std::thread pinger_;
    std::atomic<bool> stop_{false};
    mutable std::mutex mu_;
    std::set<std::string> topics_;
    std::wstring lastErr_;

    void SetErr(Broker* b, const std::wstring& e) {
        std::lock_guard<std::mutex> lk(mu_);
        b->err = e;
        lastErr_ = Wide(b->url) + L": " + e;
    }
    bool Send(Broker* b, const std::string& data) {
        std::lock_guard<std::mutex> lk(b->mu);
        if (!b->ws) return false;
        return WinHttpWebSocketSend(b->ws, WINHTTP_WEB_SOCKET_BINARY_MESSAGE_BUFFER_TYPE, (PVOID)data.data(),
                                    (DWORD)data.size()) == NO_ERROR;
    }
    void SendSubscribe(Broker* b, const std::string& topic) {
        std::string body;
        uint16_t id;
        { std::lock_guard<std::mutex> lk(b->mu); id = b->nextId++; if (!b->nextId) b->nextId = 1; }
        body += (char)(id >> 8);
        body += (char)(id & 0xFF);
        PutStr(body, topic);
        body += (char)0;  // QoS 0
        Send(b, Packet(0x82, body));
    }
    void Close(Broker* b) {
        std::lock_guard<std::mutex> lk(b->mu);
        if (b->ws) { WinHttpCloseHandle(b->ws); b->ws = nullptr; }
        if (b->connect) { WinHttpCloseHandle(b->connect); b->connect = nullptr; }
        if (b->session) { WinHttpCloseHandle(b->session); b->session = nullptr; }
        b->ready = false;
    }
    bool Open(Broker* b) {
        Url u;
        if (!ParseUrl(b->url, &u)) { SetErr(b, L"bad address"); return false; }
        HINTERNET s = WinHttpOpen(L"REPAIN", WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY, WINHTTP_NO_PROXY_NAME,
                                  WINHTTP_NO_PROXY_BYPASS, 0);
        if (!s) s = WinHttpOpen(L"REPAIN", WINHTTP_ACCESS_TYPE_DEFAULT_PROXY, WINHTTP_NO_PROXY_NAME,
                                WINHTTP_NO_PROXY_BYPASS, 0);
        if (!s) { SetErr(b, L"WinHTTP not available"); return false; }
        // receive: 45 s. The WebSocket keeps the request's receive timeout, and the broker sends nothing while no
        // message comes, only the answers to our pings (every 20 s): a shorter timeout would drop the connection
        // between pings; 45 s still notices a connection that died silently
        WinHttpSetTimeouts(s, 8000, 8000, 8000, 45000);
        HINTERNET c = WinHttpConnect(s, u.host.c_str(), u.port, 0);
        HINTERNET r = c ? WinHttpOpenRequest(c, L"GET", u.path.c_str(), nullptr, WINHTTP_NO_REFERER,
                                             WINHTTP_DEFAULT_ACCEPT_TYPES, u.secure ? WINHTTP_FLAG_SECURE : 0)
                        : nullptr;
        HINTERNET ws = nullptr;
        DWORD status = 0, sl = sizeof status;
        if (r && WinHttpSetOption(r, WINHTTP_OPTION_UPGRADE_TO_WEB_SOCKET, nullptr, 0) &&
            WinHttpAddRequestHeaders(r, L"Sec-WebSocket-Protocol: mqtt", (DWORD)-1, WINHTTP_ADDREQ_FLAG_ADD) &&
            WinHttpSendRequest(r, WINHTTP_NO_ADDITIONAL_HEADERS, 0, nullptr, 0, 0, 0) &&
            WinHttpReceiveResponse(r, nullptr) &&
            WinHttpQueryHeaders(r, WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER, WINHTTP_HEADER_NAME_BY_INDEX,
                                &status, &sl, WINHTTP_NO_HEADER_INDEX) &&
            status == 101)
            ws = WinHttpWebSocketCompleteUpgrade(r, 0);
        DWORD e = GetLastError();
        if (r) WinHttpCloseHandle(r);
        if (!ws) {
            wchar_t m[96];
            if (status && status != 101) swprintf(m, 96, L"HTTP %u", (unsigned)status);
            else swprintf(m, 96, L"cannot connect (error %u)", (unsigned)e);
            SetErr(b, m);
            if (c) WinHttpCloseHandle(c);
            WinHttpCloseHandle(s);
            return false;
        }
        std::lock_guard<std::mutex> lk(b->mu);
        b->session = s;
        b->connect = c;
        b->ws = ws;
        return true;
    }
    // Receives one WebSocket message (all its fragments) into `in`. False when the socket closed.
    bool ReadMsg(Broker* b, std::string& in) {
        HINTERNET ws;
        { std::lock_guard<std::mutex> lk(b->mu); ws = b->ws; }
        if (!ws) return false;
        char buf[4096];
        for (;;) {
            DWORD got = 0;
            WINHTTP_WEB_SOCKET_BUFFER_TYPE type;
            if (WinHttpWebSocketReceive(ws, buf, sizeof buf, &got, &type) != NO_ERROR) return false;
            if (type == WINHTTP_WEB_SOCKET_CLOSE_BUFFER_TYPE) return false;
            in.append(buf, got);
            if (in.size() > (1u << 20)) return false;
            if (type == WINHTTP_WEB_SOCKET_BINARY_MESSAGE_BUFFER_TYPE || type == WINHTTP_WEB_SOCKET_UTF8_MESSAGE_BUFFER_TYPE)
                return true;
        }
    }
    // One whole MQTT packet from the front of `in`, or false if it is not complete yet.
    static bool TakePacket(std::string& in, uint8_t* head, std::string* body) {
        if (in.size() < 2) return false;
        size_t len = 0, i = 1;
        int shift = 0;
        for (;;) {
            if (i >= in.size()) return false;
            uint8_t c = (uint8_t)in[i++];
            len |= (size_t)(c & 0x7F) << shift;
            if (!(c & 0x80)) break;
            shift += 7;
            if (shift > 21) { in.clear(); return false; }
        }
        if (in.size() < i + len) return false;
        *head = (uint8_t)in[0];
        *body = in.substr(i, len);
        in.erase(0, i + len);
        return true;
    }
    void Run(Broker* b) {
        int backoff = 2000;
        while (!stop_) {
            if (Open(b)) {
                char id[24];
                uint8_t r[6];
                Random(r, sizeof r);
                snprintf(id, sizeof id, "repain-%s", Hex(r, 6).c_str());
                std::string body;
                PutStr(body, "MQTT");
                body += (char)4;      // 3.1.1
                body += (char)0x02;   // clean session
                body += (char)0;
                body += (char)60;     // keep-alive 60 s (we ping every 20)
                PutStr(body, id);
                Send(b, Packet(0x10, body));
                std::string in;
                bool connected = false;
                while (!stop_ && ReadMsg(b, in)) {
                    uint8_t head;
                    std::string pk;
                    while (TakePacket(in, &head, &pk)) {
                        uint8_t type = head >> 4;
                        if (type == 2) {   // CONNACK
                            if (pk.size() >= 2 && pk[1] == 0) {
                                connected = true;
                                backoff = 2000;
                                std::set<std::string> t;
                                { std::lock_guard<std::mutex> lk(mu_); t = topics_; }
                                for (auto& x : t) SendSubscribe(b, x);
                                b->ready = true;
                                SetErr(b, L"");
                            } else {
                                SetErr(b, L"broker refused the connection");
                            }
                        } else if (type == 3 && pk.size() >= 2) {   // PUBLISH
                            size_t tl = ((uint8_t)pk[0] << 8) | (uint8_t)pk[1];
                            if (pk.size() < 2 + tl) continue;
                            std::string topic = pk.substr(2, tl);
                            size_t off = 2 + tl;
                            if ((head >> 1) & 3) off += 2;   // QoS > 0: packet id
                            if (off <= pk.size() && onMessage_) onMessage_(topic, pk.substr(off));
                        }
                    }
                    if (!connected && in.size() > 4096) break;
                }
                if (!stop_ && connected) SetErr(b, L"connection lost");
                Close(b);
            }
            for (int i = 0; i < backoff / 100 && !stop_; i++) Sleep(100);
            backoff = backoff < 30000 ? backoff * 2 : 30000;
        }
    }
};

std::unique_ptr<Rendezvous> Start(const std::vector<std::string>& urls, MessageFn onMessage) {
    return std::make_unique<Impl>(urls, std::move(onMessage));
}

}  // namespace rdv
