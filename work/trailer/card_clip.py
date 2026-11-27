"""card_clip.py <card.png> <seconds> <out.mp4> [mpv] -- a still card as a 1280x720 60 FPS H.264 clip: mpv decodes the PNG
to raw RGBA once, the frame is piped <seconds> x 60 times into a second mpv (rawvideo demuxer) that encodes it."""
import subprocess, sys, os, tempfile
png, secs, out = sys.argv[1], float(sys.argv[2]), sys.argv[3]
mpv = sys.argv[4] if len(sys.argv) > 4 else r'E:\TOOLS\mpv\mpv.com'
W, H = 1280, 720
raw = os.path.join(tempfile.gettempdir(), 'repain_card.rgba')
subprocess.run([mpv, '--no-config', '--really-quiet', '--vf=scale=1280:720,format=rgba', '--frames=1', '--of=rawvideo',
                '--ovc=rawvideo', '--o=' + raw, png], check=True)
frame = open(raw, 'rb').read()[:W * H * 4]
assert len(frame) == W * H * 4, len(frame)
enc = subprocess.Popen([mpv, '--no-config', '--really-quiet', '--demuxer=rawvideo', f'--demuxer-rawvideo-w={W}',
                        f'--demuxer-rawvideo-h={H}', '--demuxer-rawvideo-mp-format=rgba', '--demuxer-rawvideo-fps=60',
                        '--vf=format=yuv420p', '--ovc=libx264', '--ovcopts=preset=medium,crf=16', '--o=' + out, '-'],
                       stdin=subprocess.PIPE)
for _ in range(int(round(secs * 60))):
    enc.stdin.write(frame)
enc.stdin.close(); enc.wait()
os.remove(raw)
print(out)
