"""The opening's music and noises (scripts/opening.gd): a brass band that rehearsed once (op_march), somebody tiptoeing about
with a rubber stamp (op_cuts: its thumps come where the stamp does), the title (op_title); a telephone, a snore, the power
going off.

    python3 pivot-game/tools/make_opening_sounds.py [march cuts title ring snore plug]
"""
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot", "assets", "audio")
rng = np.random.default_rng(11)


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


def tt(sec):
    return np.arange(int(sec * SR)) / SR


def env(t, sec, a=0.02, r=0.06):
    return np.minimum(1.0, t / a) * np.clip((sec - t) / r, 0.0, 1.0)


def brass(m, sec, bright=1.0, wobble=0.0, sour=0.0, a=0.022):
    """A horn: the harder it's blown the more there is above the note."""
    t = tt(sec)
    f = hz(m + sour) * (1.0 - 0.03 * np.exp(-t / 0.03)) * (1.0 + wobble * np.sin(2 * np.pi * 5.3 * t) * np.minimum(1.0, t / 0.25))
    ph = 2 * np.pi * np.cumsum(f) / SR
    blow = np.exp(-t / 0.5) * 0.5 + 0.6
    y = np.zeros(len(t))
    for k in range(1, 14):
        y += np.sin(k * ph + k * 0.2) * np.exp(-k / (4.2 * bright * blow)) / k ** 0.25
    return y * env(t, sec, a, 0.05)


def tuba(m, sec):
    t = tt(sec)
    f = hz(m) * (1.0 - 0.06 * np.exp(-t / 0.03))
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = np.sin(ph) + 0.6 * np.sin(2 * ph) + 0.32 * np.sin(3 * ph) + 0.16 * np.sin(4 * ph) + 0.08 * np.sin(5 * ph)
    return y * np.exp(-t * 2.2) * env(t, sec, 0.018, 0.05)


def clarinet(m, sec, sour=0.0):
    t = tt(sec)
    ph = 2 * np.pi * np.cumsum(hz(m + sour) * (1.0 + 0.006 * np.sin(2 * np.pi * 5.8 * t) * np.minimum(1.0, t / 0.2))) / SR
    y = np.sin(ph) + 0.45 * np.sin(3 * ph) + 0.25 * np.sin(5 * ph) + 0.10 * np.sin(7 * ph) + 0.08 * np.sin(2 * ph)
    return y * env(t, sec, 0.02, 0.04)


def pizz(m, sec=0.5):
    t = tt(sec)
    f = hz(m)
    y = np.zeros(len(t))
    for k in range(1, 12):
        y += np.sin(2 * np.pi * f * k * t * (1 + 0.0004 * k * k)) * np.exp(-t * (6.5 + 3.4 * k)) / k
    return y * np.minimum(1.0, t / 0.002)


def bassoon(m, sec):
    t = tt(sec)
    ph = 2 * np.pi * hz(m) * t
    y = sum(np.sin(k * ph) * a for k, a in ((1, 0.5), (2, 0.9), (3, 1.0), (4, 0.55), (5, 0.35), (6, 0.18), (7, 0.1)))
    return y * np.exp(-t * 3.0) * env(t, sec, 0.014, 0.04)


def drum(sec=0.35, f0=95.0, f1=52.0, d=11.0):
    t = tt(sec)
    f = f1 + (f0 - f1) * np.exp(-t * 26)
    return (np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.25 * low(rng.uniform(-1, 1, len(t)), 30)) * np.exp(-t * d)


def low(x, k):
    c = np.ones(k) / k
    return np.convolve(x, c, "same")


def snare(sec=0.16, d=28.0):
    t = tt(sec)
    n = rng.uniform(-1, 1, len(t))
    n = n - low(n, 9)
    return (n * 0.8 + 0.5 * np.sin(2 * np.pi * 190 * t) * np.exp(-t * 20)) * np.exp(-t * d)


def cymbal(sec=1.2, d=3.5):
    t = tt(sec)
    n = rng.uniform(-1, 1, len(t))
    n = n - low(n, 4)
    return n * np.exp(-t * d)


def triangle(sec=1.1, f=2950.0):
    t = tt(sec)
    return sum(np.sin(2 * np.pi * f * r * t) * a * np.exp(-t * q) for r, a, q in ((1, 1, 3.5), (2.74, 0.5, 5), (5.1, 0.25, 8)))


class Mix:
    def __init__(s, sec):
        s.x = np.zeros((int(sec * SR), 2))

    def add(s, y, at, gain=1.0, pan=0.0):
        i = int(at * SR)
        y = y[:max(0, len(s.x) - i)]
        s.x[i:i + len(y), 0] += y * gain * np.sqrt(0.5 - pan * 0.5)
        s.x[i:i + len(y), 1] += y * gain * np.sqrt(0.5 + pan * 0.5)

    def room(s, secs=0.5, wet=0.16):
        n = int(secs * SR)
        from numpy.fft import irfft, rfft
        t = np.arange(n) / SR
        out = s.x.copy()
        for c in (0, 1):
            ir = low(np.random.default_rng(5 + c).normal(0, 1, n), 5) * np.exp(-t * 9.0)
            ir /= np.sqrt((ir ** 2).sum())
            m = len(s.x) + n
            out[:, c] += wet * irfft(rfft(s.x[:, c], m) * rfft(ir, m), m)[:len(s.x)]
        s.x = out

    def ogg(s, name, peak=0.8):
        x = np.tanh(s.x / np.abs(s.x).max() * 1.25) * peak
        with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as f:
            tmp = f.name
        with wave.open(tmp, "wb") as w:
            w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
            w.writeframes((x * 32000).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "4", os.path.join(OUT, name)], check=True)
        os.remove(tmp)
        print(name, round(len(x) / SR, 2), "s")


def sfx(name, x, peak=0.8, rate=22050):
    x = x / np.abs(x).max() * peak
    x = low(x, 2)[::SR // rate]
    with wave.open(os.path.join(OUT, "sfx", name + "_0.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(rate)
        w.writeframes((x * 32000).astype("<i2").tobytes())
    print(name, round(len(x) / rate, 2), "s")


def march():
    b = 60.0 / 104.0
    m = Mix(21.6)
    Bb, Eb, F7 = (46, (62, 65, 70)), (51, (63, 67, 70)), (41, (63, 65, 69))
    bars = [Bb, Bb, F7, F7, F7, F7, Bb, Bb, Bb, Bb, Eb, Eb, F7, F7, Bb, Bb]
    # the tune: (beat, note, beats)
    tune = [(0, 70, 1), (1, 74, .5), (1.5, 70, .5), (2, 77, 1.5), (3.5, 74, .5), (4, 75, 1), (5, 72, .5), (5.5, 69, .5), (6, 65, 2),
            (8, 72, 1), (9, 75, .5), (9.5, 72, .5), (10, 79, 1.5), (11.5, 77, .5), (12, 77, .75), (12.75, 76, .25), (13, 77, .5), (13.5, 74, .5), (14, 70, 2),
            (16, 70, 1), (17, 74, .5), (17.5, 70, .5), (18, 82, 1.5), (19.5, 80, .5), (20, 79, 1), (21, 75, .5), (21.5, 79, .5), (22, 82, 2),
            (24, 81, 1), (25, 79, .5), (25.5, 77, .5), (26, 75, .5), (26.5, 72, .5), (27, 69, .5), (27.5, 72, .5), (28, 70, .5), (28.5, 74, .5), (29, 77, .5), (29.5, 74, .5), (30, 70, 1)]
    for i, (root, ch) in enumerate(bars):
        for k in range(2):
            t = (i * 2 + k) * b
            m.add(tuba(root - 12 if k == 0 else root - 17 if root > 45 else root - 5, b * 0.8), t, 0.42, -0.35)
            late = rng.uniform(0.0, 0.016)
            for n in ch:
                m.add(brass(n, b * 0.30, 0.55, sour=rng.uniform(-0.12, 0.06)), t + b * 0.5 + late, 0.085, 0.35)
            m.add(drum(), t, 0.42)
            m.add(snare(), t + b * 0.5, 0.13, 0.1)
            if i % 4 == 3 and k == 1:
                for q in range(4):
                    m.add(snare(0.09, 40), t + b * q / 4, 0.12, 0.1)
        if i % 2 == 0:
            m.add(cymbal(0.5, 9), i * 2 * b, 0.07, 0.2)
    for at, n, ln in tune:
        late = rng.uniform(-0.010, 0.022)
        # (the cornet means well; the clarinet's a shade flat, and comes in when it's ready)
        m.add(brass(n, ln * b * 0.92, 0.95, 0.006, rng.uniform(-0.05, 0.12)), at * b + max(0.0, late), 0.20, -0.1)
        m.add(clarinet(n + 12, ln * b * 0.86, -0.22 + rng.uniform(-0.06, 0.06)), at * b + 0.03, 0.055, 0.25)
    # the end, and the trombone that goes on without the others: all the air out of it
    for n in (46, 58, 62, 65, 70):
        m.add(brass(n, 1.1, 0.9, sour=rng.uniform(-0.08, 0.08)), 32 * b, 0.13)
    m.add(cymbal(1.2), 32 * b, 0.10)
    m.add(drum(0.5), 32 * b, 0.5)
    sec = 1.7
    t = tt(sec)
    f = hz(65) * np.interp(t, [0, .25, sec], [1.0, 0.97, 0.36]) * (1 + 0.03 * np.sin(2 * np.pi * 9 * t) * t)
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = sum(np.sin(k * ph) * np.exp(-k / 4.0) for k in range(1, 12)) * np.interp(t, [0, .05, 1.0, sec], [0, 1, 0.7, 0]) * (1 - 0.35 * (np.sin(2 * np.pi * 17 * t) > 0) * np.clip(t - 0.6, 0, 1))
    m.add(y, 32 * b + 1.05, 0.20, 0.1)
    m.room(0.6, 0.20)
    m.ogg("op_march.ogg")


THUMPS = (2.5, 6.5, 10.5, 14.5, 20.5)     # s: where "CUT" comes down (opening.gd), and the golden one
GOLD = 24.5
DARK = (17.6, 20.5)                       # s: nothing at all


def cuts():
    b = 0.5
    m = Mix(28.0)
    bass = [(0, 45), (1, 52), (2, 48), (3, 52), (4, 44), (5, 51), (6, 47), (7, 51), (8, 43), (9, 50), (10, 46), (11, 50), (12, 40), (13, 47), (14, 44), (15, 47)]
    tip = [(0.5, 69), (1.5, 72), (2.5, 76), (3, 75), (3.5, 76), (4.5, 68), (5.5, 71), (6.5, 75), (7, 74), (7.5, 75), (8.5, 67), (9.5, 70), (10.5, 74), (11, 73), (11.5, 74), (12.5, 64), (13, 68), (13.5, 71), (14, 76), (14.5, 74), (15, 71), (15.5, 68)]
    quiet = lambda t: DARK[0] <= t < DARK[1] or any(h - 0.02 < t < h + 0.42 for h in THUMPS + (GOLD,)) or t > 26.2
    for turn in range(4):
        for at, n in bass:
            t = (turn * 16 + at) * b
            if not quiet(t):
                m.add(pizz(n - 12, 0.7), t, 0.62, -0.2)
                m.add(bassoon(n - 12 if n > 46 else n, 0.22), t, 0.10, -0.3)
        for at, n in tip:
            t = (turn * 16 + at) * b
            if not quiet(t):
                m.add(pizz(n, 0.5), t, 0.34, 0.25)
                if turn % 2 == 1:
                    m.add(clarinet(n + 12, 0.13), t, 0.05, 0.1)
        for k in range(16):
            t = (turn * 16 + k) * b + b * 0.5
            if not quiet(t):
                m.add(snare(0.05, 90), t, 0.05, 0.4)
    for h in THUMPS:
        m.add(drum(0.7, 120, 41, 6.5), h, 1.0)
        for n in (33, 45, 51, 57):
            m.add(brass(n, 0.42, 0.8, a=0.008), h, 0.14)
        m.add(triangle(), h + 0.75, 0.05, 0.4)
    # approved: the whole band, for three quarters of a second
    for n in (48, 55, 60, 64, 67, 72, 76):
        m.add(brass(n, 1.5, 1.0, 0.004), GOLD, 0.10)
    m.add(cymbal(2.0, 2.4), GOLD, 0.16)
    m.add(drum(0.8, 120, 45, 5), GOLD, 0.9)
    for k in range(9):
        m.add(triangle(0.9, 2400 + 330 * k), GOLD + 0.25 + k * 0.07, 0.035, -0.4 + k * 0.1)
    m.room(0.5, 0.14)
    m.ogg("op_cuts.ogg")


def title():
    m = Mix(5.0)
    for k in range(14):
        m.add(snare(0.08, 45), k * 0.055, 0.06 + 0.014 * k, 0.1)
    for at, ns, ln in ((0.8, (46, 58, 62, 65, 70), 0.16), (1.0, (46, 58, 62, 65, 70), 0.16), (1.2, (46, 58, 62, 65, 70), 0.16), (1.45, (51, 58, 63, 67, 75), 0.34), (1.9, (41, 57, 63, 65, 74), 0.34), (2.35, (34, 46, 58, 62, 65, 70, 77), 1.6)):
        for n in ns:
            m.add(brass(n, ln, 1.1, 0.004 if ln > 1 else 0.0), at, 0.12)
        m.add(drum(0.5), at, 0.7)
    m.add(cymbal(2.2, 2.0), 2.35, 0.16)
    m.add(tuba(34, 0.5), 4.15, 0.5)
    m.add(tuba(34, 0.3) * 0 + tuba(41, 0.3), 4.15, 0.0)
    m.room(0.6, 0.18)
    m.ogg("op_title.ogg")


def ring():
    """Two little bells and a hammer between them."""
    sec = 2.4
    t = tt(sec)
    x = np.zeros(len(t))
    hit = np.arange(0.0, 1.25, 0.046)
    for i, h in enumerate(hit):
        k = int(h * SR)
        u = t[:len(t) - k]
        for r, a, q in ((1.0, 1.0, 5.0), (2.76, 0.55, 9.0), (5.40, 0.3, 15.0)):
            x[k:] += a * np.sin(2 * np.pi * (1310.0 if i % 2 else 1555.0) * r * u) * np.exp(-u * q * 1.4) * 0.3
        n = min(len(u), 300)
        x[k:k + n] += rng.uniform(-1, 1, n) * np.exp(-np.arange(n) / 50.0) * 0.25
    sfx("ring", x * np.clip((sec - t) / 0.4, 0, 1), 0.7)


def snore():
    sec = 3.0
    t = tt(sec)
    n = rng.uniform(-1, 1, len(t))
    inn = np.interp(t, [0, 0.15, 1.05, 1.25], [0, 0.6, 1.0, 0])
    flap = np.maximum(0.0, np.sin(2 * np.pi * np.cumsum(np.interp(t, [0, 1.2], [24, 33])) / SR)) ** 2
    y = low(n, 24) * 4.0 * flap * inn + low(n, 7) * 0.25 * inn
    out = np.interp(t, [1.5, 1.6, 2.5, 2.9], [0, 0.5, 0.35, 0])
    wh = np.sin(2 * np.pi * np.cumsum(np.interp(t, [1.5, 2.9], [1500, 820])) / SR)
    y += (low(n, 5) * 0.5 + 0.28 * wh) * out
    sfx("snore", y, 0.65)


def plug():
    """A tug, a pop, and everything that hums running down."""
    sec = 2.3
    t = tt(sec)
    x = np.zeros(len(t))
    k = int(0.06 * SR)
    u = t[:len(t) - k]
    x[k:] += rng.uniform(-1, 1, len(u)) * np.exp(-u * 60) * 0.8 + np.sin(2 * np.pi * 110 * u) * np.exp(-u * 18)
    f = 420.0 * np.exp(-u * 1.5) + 24.0
    ph = 2 * np.pi * np.cumsum(f) / SR
    x[k:] += (np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.3 * np.sin(3.01 * ph)) * np.interp(u, [0, 0.04, 1.3, 2.2], [0, 0.5, 0.4, 0])
    sfx("plug", x, 0.75)


ALL = {"march": march, "cuts": cuts, "title": title, "ring": ring, "snore": snore, "plug": plug}

if __name__ == "__main__":
    for k, f in ALL.items():
        if not sys.argv[1:] or k in sys.argv[1:]:
            f()
