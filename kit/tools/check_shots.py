"""Checks the world shot list of 13-QUALITY-BAR.md against the layout: no camera inside a building or under the ground,
and no sight line that runs through a building or a hill before it reaches its target. Reference only."""
import math
import os
import re
import sys

sys.path.insert(0, os.path.dirname(__file__))
import check_world as CW  # noqa: E402

KIT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W=CW.W
FH=W.WORLD["FloorHeight"]
def inside(l,x,z):
    lx,lz=x-l["Position"][0], z-l["Position"][1]
    t=math.radians(l["RotationDeg"])
    u= lx*math.cos(t)+lz*math.sin(t); v=-lx*math.sin(t)+lz*math.cos(t)
    return abs(u)<=l["Size"][0]/2 and abs(v)<=l["Size"][1]/2
def box_top(l): return l["Y"]+l["Floors"]*FH
shots=[]
for line in open(os.path.join(KIT, "13-QUALITY-BAR.md"), encoding="utf-8"):
    m=re.match(r"\| (W\d\d \w+) \| ([-\d., ]+) \| ([-\d., ]+) \|",line)
    if m:
        cam=[float(v) for v in m.group(2).split(',')]; tgt=[float(v) for v in m.group(3).split(',')]
        shots.append((m.group(1),cam,tgt))
bad=0
for name,cam,tgt in shots:
    msgs=[]
    for l in W.LANDMARKS:
        if l["Floors"]>0 and inside(l,cam[0],cam[2]) and l["Y"]-1<=cam[1]<=box_top(l)+1:
            msgs.append(f"camera inside {l['Id']}")
    g=CW.ground(cam[0],cam[2])
    if g is not None and cam[1] < g+3 and CW.floating(cam[0],cam[2]) is None: msgs.append(f"camera below ground+3 (ground {g:.1f})")
    d=math.dist(cam,tgt); n=int(d//2)
    for k in range(1,n):
        f=k/n; p=[cam[i]+(tgt[i]-cam[i])*f for i in range(3)]
        if math.dist(p,tgt)<25: break
        for l in W.LANDMARKS:
            if l["Floors"]>0 and inside(l,p[0],p[2]) and l["Y"]<=p[1]<=box_top(l) and not inside(l,tgt[0],tgt[2]):
                msgs.append(f"sight line through {l['Id']} at ({p[0]:.0f},{p[1]:.0f},{p[2]:.0f})"); break
        else:
            g=CW.ground(p[0],p[2])
            if g is not None and p[1] < g-1: msgs.append(f"sight line under ground at ({p[0]:.0f},{p[1]:.0f},{p[2]:.0f}) ground {g:.1f}")
            else: continue
        break
    if msgs: bad+=1; print(name,cam,tgt,msgs)
print("world shots checked:", len(shots), "| with findings:", bad)
sys.exit(1 if bad else 0)
