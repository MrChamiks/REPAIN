#!/usr/bin/env python3
"""fake_h264_host.py -- TEST ONLY: a stand-in host that sends H.264 test pictures (made with ffmpeg/libx264) over
the netplay protocol v3, to test a player's H.264 path where the host PC has no H.264 encoder (Wine):

    python fake_h264_host.py [--port 47591] [--frames 150]
    REPAIN.exe --join 127.0.0.1:47591 --bot 1 --report bot1.json --no-sound

The pictures are the host's numbered test pictures (netplay.cpp TestPicture); the bot checks every number after
decoding. Needs numpy and ffmpeg with libx264.
"""
import argparse, socket, struct, subprocess, time
import numpy as np

W, H, BLOCK = 640, 360, 640 // 32


def test_picture(n):
    r, g, b = 60 + (n * 7) % 120, 60 + (n * 13) % 120, 60 + (n * 3) % 120
    px = np.zeros((H, W, 4), np.uint8)
    xs = np.arange(W)
    ys = np.arange(H)[:, None]
    checks = ((xs[None, :] + n * 4) // 40 + ys // 40) % 2 == 0
    px[..., 0] = np.where(checks, b // 2, b)
    px[..., 1] = np.where(checks, g // 2, g)
    px[..., 2] = np.where(checks, r // 2, r)
    bits = ((n >> (xs // BLOCK)) & 1).astype(bool)
    top = np.where(bits, 255, 0).astype(np.uint8)
    bottom = np.where(bits, 0, 255).astype(np.uint8)
    for c in range(3):
        px[:40, :, c] = top
        px[H - 40:, :, c] = bottom
    px[..., 3] = 255
    return px


def split_aus(s):
    starts = []
    i = 0
    while True:
        i = s.find(b"\x00\x00\x01\x09", i)
        if i < 0:
            break
        starts.append(i - 1 if i > 0 and s[i - 1] == 0 else i)
        i += 4
    return [s[a:b] for a, b in zip(starts, starts[1:] + [len(s)])]


def msg(t, payload):
    return struct.pack("<BI", t, len(payload)) + payload


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--port", type=int, default=47591)
    ap.add_argument("--frames", type=int, default=150)
    a = ap.parse_args()
    raw = b"".join(test_picture(n).tobytes() for n in range(1, a.frames + 1))
    h264 = subprocess.run(["ffmpeg", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "bgra", "-s", f"{W}x{H}",
                           "-r", "30", "-i", "-", "-c:v", "libx264", "-preset", "veryfast", "-tune", "zerolatency",
                           "-bf", "0", "-g", "60", "-pix_fmt", "yuv420p", "-x264-params", "aud=1", "-b:v", "3M",
                           "-f", "h264", "-"], input=raw, capture_output=True, check=True).stdout
    aus = split_aus(h264)
    print(f"{len(aus)} H.264 pictures ready, listening on {a.port}", flush=True)
    ls = socket.socket()
    ls.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    ls.bind(("0.0.0.0", a.port))
    ls.listen(1)
    c, addr = ls.accept()
    c.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
    hello = c.recv(12, socket.MSG_WAITALL)
    magic, ver, caps = hello[:4], *struct.unpack("<II", hello[4:12])
    print(f"player {addr}: {magic} version {ver} caps {caps}", flush=True)
    c.sendall(b"RPNH" + struct.pack("<III", 3, 1, 0))
    c.sendall(msg(4, struct.pack("<ii", 2, 2)))   # INFO: controller 2, 2 players
    t0 = time.time()
    for i, au in enumerate(aus):
        n = i + 1
        key = 1 if i % 60 == 0 else 0
        c.sendall(msg(7, struct.pack("<IBBHH", n, key, 0, W, H) + au))
        time.sleep(max(0, t0 + n / 30 - time.time()))
    c.sendall(msg(5, b"fake host done"))
    time.sleep(1)
    c.close()
    print("sent all", flush=True)


main()
