#!/usr/bin/env python3
"""local_rendezvous.py -- TEST ONLY: a minimal MQTT-over-WebSocket broker and a STUN server on this PC, for testing
the join-code path (src/p2p.cpp, src/rendezvous.cpp) with no internet:

    python local_rendezvous.py [--ws-port 18083] [--stun-port 13478] [--drop-ws N]
    set REPAIN_RENDEZVOUS=ws://127.0.0.1:18083/mqtt   (two brokers: add ;ws://127.0.0.1:18084/mqtt)
    set REPAIN_STUN=127.0.0.1:13478

The broker knows CONNECT, SUBSCRIBE (exact topics, QoS 0), PUBLISH (QoS 0) and PINGREQ: what REPAIN uses.
Needs: pip install websockets
"""
import argparse
import asyncio
import socket
import struct

import websockets

subs = {}   # topic -> set of websockets
stats = {"connects": 0, "publishes": 0}


def enc_len(n):
    out = bytearray()
    while True:
        b = n & 0x7F
        n >>= 7
        if n:
            b |= 0x80
        out.append(b)
        if not n:
            return bytes(out)


def take_packet(buf):
    if len(buf) < 2:
        return None
    n, shift, i = 0, 0, 1
    while True:
        if i >= len(buf):
            return None
        c = buf[i]
        i += 1
        n |= (c & 0x7F) << shift
        if not c & 0x80:
            break
        shift += 7
    if len(buf) < i + n:
        return None
    return buf[0], bytes(buf[i:i + n]), i + n


async def client(ws):
    buf = bytearray()
    mine = set()
    try:
        async for msg in ws:
            if isinstance(msg, str):
                msg = msg.encode()
            buf += msg
            while True:
                p = take_packet(buf)
                if not p:
                    break
                head, body, used = p
                del buf[:used]
                t = head >> 4
                if t == 1:      # CONNECT
                    stats["connects"] += 1
                    await ws.send(b"\x20\x02\x00\x00")
                elif t == 8:    # SUBSCRIBE
                    pid = body[:2]
                    off = 2
                    rcs = bytearray()
                    while off + 2 <= len(body):
                        tl = struct.unpack(">H", body[off:off + 2])[0]
                        topic = body[off + 2:off + 2 + tl].decode()
                        off += 2 + tl + 1
                        subs.setdefault(topic, set()).add(ws)
                        mine.add(topic)
                        rcs.append(0)
                    await ws.send(bytes([0x90]) + enc_len(2 + len(rcs)) + pid + bytes(rcs))
                elif t == 3:    # PUBLISH (QoS 0)
                    stats["publishes"] += 1
                    tl = struct.unpack(">H", body[:2])[0]
                    topic = body[2:2 + tl].decode()
                    pkt = bytes([0x30]) + enc_len(len(body)) + body
                    for other in list(subs.get(topic, ())):
                        try:
                            await other.send(pkt)
                        except Exception:
                            pass
                elif t == 12:   # PINGREQ
                    await ws.send(b"\xd0\x00")
                elif t == 14:   # DISCONNECT
                    return
    finally:
        for topic in mine:
            subs.get(topic, set()).discard(ws)


class Stun(asyncio.DatagramProtocol):
    def connection_made(self, tr):
        self.tr = tr

    def datagram_received(self, data, addr):
        if len(data) < 20 or data[0:2] != b"\x00\x01" or data[4:8] != b"\x21\x12\xa4\x42":
            return
        tx = data[8:20]
        ip = socket.inet_aton(addr[0])
        port = addr[1] ^ 0x2112
        xip = bytes(a ^ b for a, b in zip(ip, b"\x21\x12\xa4\x42"))
        attr = struct.pack(">HHBBH", 0x0020, 8, 0, 1, port) + xip
        self.tr.sendto(struct.pack(">HHI", 0x0101, len(attr), 0x2112A442) + tx + attr, addr)


async def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--ws-port", type=int, default=18083)
    ap.add_argument("--ws-port2", type=int, default=0)
    ap.add_argument("--stun-port", type=int, default=13478)
    a = ap.parse_args()
    servers = [await websockets.serve(client, "127.0.0.1", a.ws_port, subprotocols=["mqtt"])]
    if a.ws_port2:
        servers.append(await websockets.serve(client, "127.0.0.1", a.ws_port2, subprotocols=["mqtt"]))
    loop = asyncio.get_running_loop()
    await loop.create_datagram_endpoint(Stun, local_addr=("0.0.0.0", a.stun_port))
    print(f"rendezvous ws://127.0.0.1:{a.ws_port}/mqtt, STUN udp {a.stun_port}", flush=True)
    while True:
        await asyncio.sleep(5)
        print(f"  connects {stats['connects']} publishes {stats['publishes']}", flush=True)


asyncio.run(main())
