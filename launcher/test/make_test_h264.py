#!/usr/bin/env python3
"""make_test_h264.py -- TEST ONLY: writes test.h264 for video_test (the same moving pattern as video_test.cpp,
640x360, 60 pictures, H.264 Annex B with access unit delimiters, no B frames). Needs ffmpeg with libx264."""
import subprocess, sys
w, h, n = 640, 360, 60
out = sys.argv[1] if len(sys.argv) > 1 else "test.h264"
raw = bytearray()
for f in range(n):
    for y in range(h):
        row = bytearray()
        for x in range(w):
            v = 235 if (((x + f * 4) // 40 + y // 40) & 1) else 20
            if y > h * 3 // 4:
                row += bytes((x * 255 // w, 60, 255 - x * 255 // w, 255))
            else:
                row += bytes((v, v, v, 255))
        raw += row
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "bgra", "-s", f"{w}x{h}", "-r", "30",
                "-i", "-", "-c:v", "libx264", "-preset", "veryfast", "-tune", "zerolatency", "-bf", "0", "-pix_fmt", "yuv420p",
                "-x264-params", "aud=1", "-b:v", "2M", "-f", "h264", out], input=bytes(raw), check=True)
print("wrote", out)
