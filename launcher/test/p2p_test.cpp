// p2p_test.cpp -- tests for the join-code connection (src/p2p.cpp, src/rendezvous.cpp). Not shipped.
//
//   p2p_test                      codes, crypto, then a host and a player in this process over the meeting points
//                                 named by REPAIN_RENDEZVOUS / REPAIN_STUN (test/local_rendezvous.py), or the
//                                 public ones if not set: 4 MB each way, checked, and the time it takes
//   p2p_test --host [port]        host only: prints the code, echoes what players send (test across two PCs)
//   p2p_test --join <code>        player only: sends 4 MB to the host and checks the echo
#include "../src/p2p.h"
#include "../src/rendezvous.h"

#include <atomic>
#include <chrono>
#include <cstdio>
#include <cstring>
#include <string>
#include <thread>
#include <vector>

static int gFail = 0;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); gFail++; } } while (0)

static double Now() {
    using namespace std::chrono;
    return duration<double>(steady_clock::now().time_since_epoch()).count();
}
static void LogLine(const wchar_t* l) { wprintf(L"  log: %ls\n", l); fflush(stdout); }

static void TestCodes() {
    std::string c = p2p::NewCode(), n;
    CHECK(c.size() == 14 && c[4] == '-' && c[9] == '-');
    CHECK(p2p::NormalizeCode(std::wstring(c.begin(), c.end()), &n) && n == c);
    CHECK(p2p::NormalizeCode(L" k7qm 4xht-9cra ", &n) && n == "K7QM-4XHT-9CRA");
    CHECK(p2p::NormalizeCode(L"K7QM-4XHT-9CRO", &n) && n == "K7QM-4XHT-9CR0");   // O typed for 0
    CHECK(p2p::NormalizeCode(L"i7qm-4xht-9cra", &n) && n == "17QM-4XHT-9CRA");  // I typed for 1
    CHECK(!p2p::NormalizeCode(L"K7QM-4XHT-9CR", &n));                         // too short
    CHECK(!p2p::NormalizeCode(L"192.168.1.20", &n));
    CHECK(!p2p::NormalizeCode(L"K7QM-4XHT-9CR!", &n));
}

static void TestCrypto() {
    rdv::Key a, b, c;
    CHECK(rdv::DeriveKey("K7QM-4XHT-9CRA", &a));
    CHECK(rdv::DeriveKey("K7QM-4XHT-9CRA", &b));
    CHECK(rdv::DeriveKey("K7QM-4XHT-9CRB", &c));
    CHECK(memcmp(a.k, b.k, 32) == 0 && a.topic == b.topic);
    CHECK(memcmp(a.k, c.k, 32) != 0 && a.topic != c.topic);
    CHECK(a.topic.size() == 10 + 32);
    std::string m, back;
    CHECK(rdv::Seal(a, "t=join\nn=0123456789abcdef\n", &m));
    CHECK(rdv::Open(b, m, &back) && back == "t=join\nn=0123456789abcdef\n");
    CHECK(!rdv::Open(c, m, &back));      // another code cannot read it
    m[20] ^= 1;
    CHECK(!rdv::Open(a, m, &back));      // a changed message is refused
}

static bool Pump(p2p::Stream* s, size_t total, bool echo) {
    std::vector<uint8_t> buf(64 * 1024);
    size_t done = 0;
    while (done < total) {
        size_t n = std::min(buf.size(), total - done);
        if (echo) {
            if (!s->Recv(buf.data(), n) || !s->Send(buf.data(), n)) return false;
        } else {
            for (size_t i = 0; i < n; i++) buf[i] = (uint8_t)((done + i) * 131 + 7);
            if (!s->Send(buf.data(), n)) return false;
        }
        done += n;
    }
    return true;
}

static bool CheckEcho(p2p::Stream* s, size_t total, double* seconds) {
    double t0 = Now();
    std::atomic<bool> sendOk{false};
    std::thread tx([&] { sendOk = Pump(s, total, false); });
    std::vector<uint8_t> buf(64 * 1024);
    size_t done = 0;
    bool ok = true;
    while (done < total && ok) {
        size_t n = std::min(buf.size(), total - done);
        if (!s->Recv(buf.data(), n)) { ok = false; break; }
        for (size_t i = 0; i < n; i++)
            if (buf[i] != (uint8_t)((done + i) * 131 + 7)) { ok = false; break; }
        done += n;
    }
    tx.join();
    *seconds = Now() - t0;
    return ok && sendOk;
}

static int Both() {
    std::wstring err;
    auto host = p2p::StartOnlineHost(47621, std::string(), err);
    CHECK(host != nullptr);
    if (!host) { wprintf(L"host: %ls\n", err.c_str()); return 1; }
    std::string code = host->Info().code;
    printf("code %s\n", code.c_str());
    for (int i = 0; i < 100 && host->Info().rendezvous.find(L"online") == std::wstring::npos; i++)
        std::this_thread::sleep_for(std::chrono::milliseconds(100));
    wprintf(L"host: %ls; %ls; public %ls\n", host->Info().rendezvous.c_str(), host->Info().upnp.c_str(),
            host->Info().publicAddr.c_str());
    std::atomic<bool> quit{false};
    std::unique_ptr<p2p::Stream> hs;
    std::thread acc([&] {
        for (int i = 0; i < 120 && !hs; i++) hs = host->Accept(250);
        if (hs) Pump(hs.get(), 4 << 20, true);
    });
    double t0 = Now();
    auto js = p2p::JoinWithCode(code, quit, [](const std::wstring& s) { wprintf(L"  join: %ls\n", s.c_str()); }, err);
    CHECK(js != nullptr);
    if (!js) { wprintf(L"join: %ls\n", err.c_str()); quit = true; acc.join(); return 1; }
    printf("joined in %.2f s via %s\n", Now() - t0, js->PeerName().c_str());
    double sec = 0;
    bool ok = CheckEcho(js.get(), 4 << 20, &sec);
    CHECK(ok);
    printf("4 MB each way %s in %.2f s (%.1f Mbit/s)\n", ok ? "ok" : "BROKEN", sec, 4 * 8.0 * 2 / sec);
    // wrong code: no host answers
    std::string wrong = p2p::NewCode();
    t0 = Now();
    auto bad = p2p::JoinWithCode(wrong, quit, [](const std::wstring&) {}, err);
    CHECK(bad == nullptr);
    wprintf(L"wrong code refused after %.1f s: %ls\n", Now() - t0, err.c_str());
    acc.join();
    js.reset();
    hs.reset();
    host->Stop();
    return 0;
}

int main(int argc, char** argv) {
    p2p::SetLog(LogLine);
    setvbuf(stdout, nullptr, _IONBF, 0);
    if (argc > 1 && !strcmp(argv[1], "--host")) {
        std::wstring err;
        auto host = p2p::StartOnlineHost(argc > 2 ? (uint16_t)atoi(argv[2]) : 47400, std::string(), err);
        if (!host) { wprintf(L"%ls\n", err.c_str()); return 1; }
        printf("code: %s   (Ctrl+C to stop)\n", host->Info().code.c_str());
        for (;;) {
            auto s = host->Accept(1000);
            p2p::HostInfo i = host->Info();
            wprintf(L"\r%ls | %ls | public %ls   ", i.rendezvous.c_str(), i.upnp.c_str(), i.publicAddr.c_str());
            if (!s) continue;
            printf("\nplayer %s: echoing\n", s->PeerName().c_str());
            std::thread([st = std::shared_ptr<p2p::Stream>(s.release())] { Pump(st.get(), 4 << 20, true); }).detach();
        }
    }
    if (argc > 2 && !strcmp(argv[1], "--join")) {
        std::wstring err;
        std::atomic<bool> quit{false};
        std::string code;
        std::string a = argv[2];
        if (!p2p::NormalizeCode(std::wstring(a.begin(), a.end()), &code)) { printf("not a code\n"); return 1; }
        auto s = p2p::JoinWithCode(code, quit, [](const std::wstring& st) { wprintf(L"  %ls\n", st.c_str()); }, err);
        if (!s) { wprintf(L"failed: %ls\n", err.c_str()); return 1; }
        double sec = 0;
        bool ok = CheckEcho(s.get(), 4 << 20, &sec);
        printf("via %s: 4 MB each way %s in %.2f s (%.1f Mbit/s)\n", s->PeerName().c_str(), ok ? "ok" : "BROKEN", sec,
               4 * 8.0 * 2 / sec);
        return ok ? 0 : 1;
    }
    TestCodes();
    TestCrypto();
    Both();
    if (gFail) { printf("%d CHECK(S) FAILED\n", gFail); return 1; }
    printf("p2p: ALL CHECKS PASS\n");
    return 0;
}
