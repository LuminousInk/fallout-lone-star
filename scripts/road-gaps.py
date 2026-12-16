"""Measure intervals on each straight county segment between nearby named stops."""
import json
from math import hypot
from pathlib import Path

data = json.loads(Path("build/phase-routes.json").read_bytes())
landmarks = [(s["x"], s["z"]) for s in data["slots"]]
landmarks += [(448,-4440), (-2880,4032), (1084,3904), (2752,1242),
              (1088,64), (3392,294), (-1430,760)]

def gaps(stops):
    for i, r in enumerate(data["roads"], 1):
        x, z = r["ax"], r["az"]
        dx, dz = r["bx"] - x, r["bz"] - z
        length = hypot(dx,dz)
        cuts = [0, length]
        for a,b in stops:
            t = ((a-x)*dx+(b-z)*dz)/length
            if 0 < t < length and abs((a-x)*dz-(b-z)*dx) <= 175*length:
                cuts.append(t)
        cuts.sort()
        for left, right in zip(cuts, cuts[1:]):
            mid = (left+right)/2/length
            yield round(right-left), i, round(x+dx*mid), round(z+dz*mid)

for label, places in (("Original", landmarks), ("Current", landmarks+[(-1088,4785),(2848,-3240),(-1994,-854),(-4170,-3256)])):
    print(label, "longest intervals (studs, road, midpoint X and Z)")
    for gap in sorted(gaps(places), reverse=True)[:4]:
        print(gap)
