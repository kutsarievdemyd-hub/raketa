"""Fits trailer 3's music to its cut: writes trailer/trailer_islands.music.json (for
tools/compose_music.py) from the marks file tools/trailer_cuts.py wrote. make_trailer.sh runs it.

    python3 trailer3_music_plan.py MARKS.txt LOGO_T LENGTH OUT.json

The tempo is picked so the crash (@hit) falls on a bar line and the logo on a beat; every other
change of part sits on a bar line near its cut, and the tune runs on across them.
"""
import json
import sys

marks_path, logo_t, length, out = sys.argv[1], float(sys.argv[2]), float(sys.argv[3]), sys.argv[4]
at = {}
for line in open(marks_path):
    name, t, d = line.split()
    at.setdefault(name, float(t))
hit = at.get("@hit")
land = at.get("land")
smash = sorted(v for k, v in at.items() if k.startswith("smash_"))

best = None
for i in range(0, 1201):
    bpm = 116.0 + i * 0.01
    spb = 60.0 / bpm
    errs = [abs(logo_t / spb - round(logo_t / spb)) * spb]
    if hit is not None:
        h = hit / spb
        errs.append(abs(h - 4 * round(h / 4)) * spb)
    e = max(errs)
    if best is None or e < best[0] - 1e-9:
        best = (e, bpm)
err, bpm = best
spb = 60.0 / bpm
print("bpm %.2f, the crash / logo %.3f s off" % (bpm, err), file=sys.stderr)


def bar_at(t):
    return 4 * round(t / spb / 4)


cues = [(0, "intro")]
band = [("ship_aquarium", "verse"), ("ship_depart", "groove"), ("train_bridge", "groove2"),
        ("plane_load", "groove"), ("plane_takeoff", "groove2")]
for name, part in band:
    if name in at:
        cues.append((bar_at(at[name]), part))
if smash:
    cues.append((bar_at(smash[0]), "groove"))
    if "smash_school_bus" in at:
        cues.append((bar_at(at["smash_school_bus"]), "groove2"))
L = round(logo_t / spb)
if hit is not None:
    H = 4 * round(hit / spb / 4)
    cues = [c for c in cues if c[0] < H - 4]
    cues.append((H - 4, "build"))
    cues.append((H, "stop"))
    T = round((land if land is not None else hit + 3.0) / spb)
    cues.append((T, "tada"))
    lite = L - 4
    while lite - 4 >= T + 2:
        lite -= 4
    if lite >= T + 2:
        cues.append((lite, "lite"))
cues.append((L, "sting"))
# no two cues on one beat (the later one wins), and in order
seen = {}
for b, p in cues:
    seen[b] = p
cues = sorted(seen.items())
# the tune runs on through verse / groove / groove2
first_band = next((b for b, p in cues if p in ("verse", "groove", "groove2")), 0)
rows = []
for b, p in cues:
    c = {"t": round(b * spb, 3), "part": p}
    if p in ("verse", "groove", "groove2", "build"):
        c["bar"] = (b - first_band) // 4
    rows.append(c)
plan = {"bpm": round(bpm, 2), "key": "G", "length": round(length, 2), "seed": 11, "tune": "a",
        "band": {"clar": 114, "xylo": 12}}
with open(out, "w") as f:
    f.write('{"bpm": %s, "key": "%s", "length": %s, "seed": %d, "tune": "%s", "band": %s,\n "cues": [' % (
        plan["bpm"], plan["key"], plan["length"], plan["seed"], plan["tune"], json.dumps(plan["band"])))
    js = [json.dumps(c) for c in rows]
    f.write(",\n          ".join(", ".join(js[i:i + 3]) for i in range(0, len(js), 3)))
    f.write("]}\n")
