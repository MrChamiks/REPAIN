"""fi_queue_sim.py <PAIN_FI_LOG file> [refresh_hz=120] -- model of the 60 FPS interpolation present queue.
Each real frame k arriving at a_k is shown for 2 beats (midpoint + real, P = 2 * 2 refreshes at 120 Hz =
33.33 ms). Display start D_k = max(a_k, D_{k-1} + P); a_k > D_{k-1} + P is a HITCH (the previous image is held
too long). The producer cannot run more than `cap` ms ahead of the display (swap buffers): a_k is clamped to
D_{k-1} + P - cap. Prints the hitches per 1000 real frames for several capacities."""
import sys
rows = [l.split() for l in open(sys.argv[1]) if l.strip()]
hz = float(sys.argv[2]) if len(sys.argv) > 2 else 120.0
a = [float(r[0]) for r in rows if int(r[1]) >= 500]
P = 4 * 1000.0 / hz
gaps = [a[i + 1] - a[i] for i in range(len(a) - 1)]
print(f'{len(a)} real frames, mean gap {sum(gaps)/len(gaps):.3f} ms (display period {P:.3f})')
for cap in (P / 2, P, 1.5 * P, 2 * P, 3 * P):
    D = a[0] + cap; h = 0; prev = D; lat = 0.0
    # producer timing: arrival deltas are what the replay took; a blocked producer shifts later arrivals
    shift = 0.0
    for k in range(1, len(a)):
        ak = a[k] + shift
        due = prev + P
        if due - ak > cap:            # buffers full: the producer waits, everything after it is later
            shift += (due - cap) - ak; ak = due - cap
        if ak > due: h += 1; Dk = ak
        else: Dk = due
        lat += Dk - ak; prev = Dk
    print(f'  slack cap {cap:5.1f} ms: {1000.0 * h / len(a):6.1f} hitches / 1000 frames, mean queue latency {lat / len(a):5.1f} ms')
