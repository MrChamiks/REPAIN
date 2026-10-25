import sys, collections, bisect
path=sys.argv[1]
waits=[]; spans=collections.defaultdict(list)
for l in open(path):
    if l[0] in '#T': continue
    p=l.split()
    if len(p)!=6: continue
    k,who=int(p[0]),int(p[1]); a,b=int(p[2],16),int(p[3],16); t0,t1=float(p[4]),float(p[5])
    if k in (1,2) and who==1 and b==0x89AF60: waits.append((t0,t1))
    if k==4: spans[who].append((t0,t1))
W=sum(t1-t0 for t0,t1 in waits); print(f'{len(waits)} q4 waits, {W/1000:.1f} ms total, mean {W/len(waits):.0f} us')
tot=spans_total={}
T=3e6
for who,s in sorted(spans.items(), key=lambda x:-len(x[1])):
    s.sort(); st=[x[0] for x in s]
    busy=sum(t1-t0 for t0,t1 in s)
    ov=0
    for w0,w1 in waits:
        i=max(bisect.bisect_left(st,w0)-1,0)
        while i<len(s) and s[i][0]<w1:
            a=max(s[i][0],w0); b=min(s[i][1],w1)
            if b>a: ov+=b-a
            i+=1
    print(f'who {who:5d}: busy {100*busy/T:5.1f}% overall, {100*ov/W:5.1f}% during q4 waits, spans {len(s)}')
