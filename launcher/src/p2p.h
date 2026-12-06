// p2p.h -- MULTIPLAYER connections: the byte stream the netplay protocol runs on, and online games with a join
// code, which need no port forwarding.
//
// Stream   A reliable, ordered byte stream: a TCP socket (join by address, as before), or KCP over UDP (join by
//          code). The netplay protocol (netplay.cpp) is the same on both.
//
// Online games, as the players see them: the host presses Host and gets a code ("K7QM-4XHT-9CRA"); a friend
//          types the code. Behind that:
//   1. Rendezvous: both sides meet on free public MQTT brokers (over secure WebSockets, rendezvous.h). The code is
//      never sent: the topic is a hash of a key derived from it, and the messages are encrypted with that key
//      (AES-GCM), so only someone with the code can read them or answer.
//   2. Each side lists the addresses it can be reached at: its LAN addresses, its global IPv6 addresses, its public
//      IPv4 address and port as a STUN server sees them, and (host) a port the router opened by UPnP.
//   3. Both sides send small "punch" packets to all the other side's addresses at the same time. Most home
//      routers then let the packets through both ways (UDP hole punching). The first address that answers is used.
//   4. The netplay stream runs over that UDP path with KCP (reliable, low delay).
// No server of ours carries the game: the brokers and STUN servers only see a few small packets at the start.
// It fails only when neither side can be reached: both behind a strict (symmetric) NAT or a provider's CGNAT, no
// UPnP and no IPv6. The join window says so then, and the guide (README) has the way out (a virtual LAN like
// Tailscale, or a port forward).
#pragma once
#ifndef NOMINMAX
#define NOMINMAX
#endif
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <winsock2.h>
#include <ws2tcpip.h>
#include <windows.h>

#include <atomic>
#include <cstdint>
#include <functional>
#include <memory>
#include <string>
#include <vector>

namespace p2p {

using LogFn = void (*)(const wchar_t* line);
void SetLog(LogFn fn);

class Stream {
public:
    virtual ~Stream() {}
    // Sends all n bytes; false on a broken link or after `timeoutMs` without progress (the other side stopped
    // reading).
    virtual bool Send(const void* p, size_t n) = 0;
    // Receives exactly n bytes; false on a broken link or after `timeoutMs` with nothing received.
    virtual bool Recv(void* p, size_t n) = 0;
    // Makes Send / Recv on other threads return false soon; the other side sees the stream end.
    virtual void Shutdown() = 0;
    virtual std::string PeerName() const = 0;  // "1.2.3.4" (TCP) or "1.2.3.4:5678 (online)"
    virtual bool Online() const = 0;            // KCP over UDP
    virtual std::string Stats() const { return std::string(); }   // for the log: round trip, data in flight...
    // Bytes sent but not yet acknowledged by the other side (-1: not known, TCP). The video writer skips a picture
    // while this is high, so the ping and the rumble never wait behind seconds of pictures.
    virtual long long Backlog() const { return -1; }
};
static const int kStreamTimeoutMs = 6000;

// A connected TCP socket as a Stream (the Stream closes it).
std::unique_ptr<Stream> TcpStream(SOCKET s, const std::string& peerName);

// ---- join codes ----
// A new random code, "XXXX-XXXX-XXXX" from 32 letters and digits that cannot be mixed up (no 0/O, 1/I/L, U).
std::string NewCode();
// What the player typed (any case, spaces or dashes anywhere, O for 0 and so on) -> the code, or false.
bool NormalizeCode(const std::wstring& typed, std::string* code);

// ---- the online host ----
struct HostInfo {
    std::string code;
    std::wstring rendezvous;   // e.g. "2 of 3 meeting points" or why none works
    std::wstring upnp;         // "port 47400 opened on the router" / "no UPnP router"
    std::wstring publicAddr;   // public IPv4:port seen by STUN, or empty
    int joins = 0;             // players that came in through the code
};
class OnlineHost {
public:
    virtual ~OnlineHost() {}
    // The next player who joined with the code and whose path is open (the netplay handshake follows on the
    // stream); null after `ms` without one, or when stopped.
    virtual std::unique_ptr<Stream> Accept(int ms) = 0;
    virtual HostInfo Info() = 0;
    virtual void Stop() = 0;   // closes the UDP port, removes the UPnP mapping, leaves the brokers
};
// Starts hosting on UDP `port` (the same number as the TCP port): opens the port by UPnP if possible, learns the
// public address, joins the meeting points with a new code (or `code` if given). Returns null with `err` when the
// UDP port cannot be opened. Rendezvous problems do not stop it: Info() tells.
std::unique_ptr<OnlineHost> StartOnlineHost(uint16_t port, const std::string& code, std::wstring& err);

// ---- joining with a code ----
// Finds the host for `code`, opens the path and returns the stream. `status` gets short progress lines for the
// join window ("looking for the host", "opening the path", ...). Returns null with `err` (shown to the player)
// on failure, or when `quit` turns true.
std::unique_ptr<Stream> JoinWithCode(const std::string& code, const std::atomic<bool>& quit,
                                     const std::function<void(const std::wstring&)>& status, std::wstring& err);

// ---- for tests ----
// Checks the session packet sealing (src/p2p.cpp, SessCrypto): a round trip each way, and that a changed packet, a
// packet sent again, a packet of the other direction and one sealed with another key are refused. Returns false
// with the first failure in `why`.
bool SessionCryptoSelfTest(std::string* why);
// REPAIN_RENDEZVOUS=<url>[;<url>...] (ws:// or wss://) and REPAIN_STUN=<host:port>[;...] in the environment
// replace the public servers; REPAIN_NO_UPNP=1 skips UPnP; REPAIN_P2P_ONLY=lan|stun|upnp keeps only those
// addresses (tests of each path).

}  // namespace p2p
