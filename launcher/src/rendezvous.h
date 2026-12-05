// rendezvous.h -- where the host and a player with the code meet before the game connects (see p2p.h): free
// public MQTT brokers, reached over secure WebSockets (WinHTTP, so system proxies and TLS work as in a browser).
//
// Several brokers are used at the same time and every message goes to all of them, so one broker that is down
// or slow changes nothing. The brokers see only random-looking topics and encrypted messages of a few hundred
// bytes, once per join.
#pragma once
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>

#include <cstdint>
#include <functional>
#include <memory>
#include <string>
#include <vector>

namespace rdv {

// The key for a join code: PBKDF2-SHA256 of the code (so trying codes is slow), and the topic prefix the host
// listens on, a hash of the key.
struct Key {
    uint8_t k[32];
    std::string topic;   // "repain/j1/<32 hex>"
};
bool DeriveKey(const std::string& code, Key* key);
// AES-256-GCM: 12-byte random nonce + ciphertext + 16-byte tag. Open() fails on a wrong key or a changed message.
bool Seal(const Key& key, const std::string& plain, std::string* out);
bool Open(const Key& key, const std::string& msg, std::string* plain);
// Random bytes from the system (BCryptGenRandom).
void Random(void* p, size_t n);
std::string Hex(const void* p, size_t n);

// The default meeting points (free public brokers, MQTT over wss), or REPAIN_RENDEZVOUS from the environment.
std::vector<std::string> DefaultUrls();

using MessageFn = std::function<void(const std::string& topic, const std::string& payload)>;

class Rendezvous {
public:
    virtual ~Rendezvous() {}
    virtual void Subscribe(const std::string& topic) = 0;   // on every broker, also the ones that connect later
    virtual void Publish(const std::string& topic, const std::string& payload) = 0;  // to every connected broker
    virtual int Connected() const = 0;                       // brokers connected and subscribed now
    virtual int Total() const = 0;
    virtual std::wstring LastError() const = 0;
};
// Connects to all `urls` on background threads (reconnecting while it lives); `onMessage` runs on those threads
// for each message on a subscribed topic (the same message can come from several brokers).
std::unique_ptr<Rendezvous> Start(const std::vector<std::string>& urls, MessageFn onMessage);

}  // namespace rdv
