"""Engine sounds for Fragile Movers, made from scratch (numpy only): seamless loops at a few
engine speeds per vehicle, which the game cross-fades by rpm (scripts/engine_sound.gd).

    python3 make_engine_sounds.py [kind ...]  -> godot/assets/audio/engine/<kind>_<rpm>.wav

How it's built: an engine is a train of combustion pulses, one per cylinder firing (a
four-stroke fires each cylinder once every two turns of the crank). Each firing is
  - an exhaust pulse: a soft, low-heavy push of gas, rung through the exhaust pipe's
    resonances (that's the drone you hear and feel),
  - a combustion knock: a tiny crack of high noise (the diesel "clatter"),
and the cylinders are never quite alike, so the pattern repeats once per engine cycle
(the lope). On top: a mechanical whir, and at speed the turbo's whistle and hiss.
A loop holds a whole number of engine cycles and everything is filtered in the frequency
domain over the whole loop, so it repeats without a seam.
"""
import os
import struct
import sys
import wave

import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot", "assets", "audio", "engine")


def peak(f, f0, q, g):
    """A resonance bump of height g at f0 (q: how narrow)."""
    return g / (1.0 + ((f - f0) / (f0 / q)) ** 2)


def shape(x, gain):
    """Filter a loop through gain(f), circularly (no seam)."""
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1.0 / SR)
    return np.fft.irfft(spec * gain(f), len(x))


def stamp(buf, t0, length, pulse):
    """Add pulse(t) (t: seconds since the event, `length` of it) at t0, wrapping round the loop."""
    n = len(buf)
    i0 = int(np.floor(t0 * SR))
    m = int(length * SR)
    t = (np.arange(m) + i0 - t0 * SR) / SR
    buf[(i0 + np.arange(m)) % n] += pulse(np.maximum(t, 0.0))


def unit(x):
    return x / (np.sqrt(np.mean(x ** 2)) + 1e-12)


BANDS = np.array([31.25, 62.5, 125.0, 250.0, 500.0, 1000.0, 2000.0, 4000.0, 8000.0])


def tone_match(x, target_db):
    """EQ a loop so its octave-band balance follows target_db (power in each octave round
    BANDS, in dB, any offset): the pulses keep their harmonics and their bite, the balance
    between rumble, bark and clatter is set by ear-like numbers. Circular, so no seam."""
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1.0 / SR)
    pw = np.abs(spec) ** 2
    lf = np.log2(np.maximum(f, 1.0))
    grid = np.arange(np.log2(22.0), np.log2(SR / 2.0) - 0.1, 1.0 / 12.0)
    env = np.empty(len(grid))
    for i, g in enumerate(grid):
        m = (lf > g - 1.0 / 6.0) & (lf <= g + 1.0 / 6.0)
        env[i] = pw[m].mean() if np.any(m) else 1e-20
    # the target as a density per bin: an octave higher up holds twice the bins
    tgt = np.interp(grid, np.log2(BANDS), target_db) - 10.0 * np.log10(2.0 ** grid)
    gain_db = tgt - 10.0 * np.log10(env + 1e-20)
    gain_db -= np.max(gain_db)
    gain_db = np.clip(gain_db, np.max(gain_db) - 45.0, None)
    g = 10.0 ** (np.interp(lf, grid, gain_db) / 20.0)
    g[f < 22.0] = 0.0
    return np.fft.irfft(spec * g, len(x))


def engine(rpm, cyl, seconds, seed, *, tau, res, lowpass, knock, knock_band, whir, turbo=0.0,
           rough=0.08, jitter=0.006, twin=0.0, prop=None, thump=None):
    """One loop of an engine at `rpm` with `cyl` cylinders (four-stroke).
    tau: exhaust pulse time constant (s); res: [(f0, q, gain)] exhaust/body resonances;
    lowpass: corner (Hz) of the muffled top end; knock: clatter level; knock_band: (lo, hi) Hz;
    whir: mechanical noise level; turbo: turbo whistle/hiss level; rough: how unalike the
    cylinders are; twin: a second engine a hair faster (a plane's two engines beating);
    prop: (blades, level) for a propeller's buzz; thump: (Hz, level) a low body thump per firing."""
    rng = np.random.default_rng(seed)
    cycle = 120.0 / rpm
    n_cyc = max(1, int(round(seconds / cycle)))
    length = n_cyc * cycle
    n = int(round(length * SR))
    length = n / SR
    out = np.zeros(n)
    engines = [(rpm, 1.0)]
    if twin > 0.0:
        engines.append(((n_cyc + 1) * 120.0 / length, twin))
    for e_rpm, e_gain in engines:
        cyc_n = int(round(length / (120.0 / e_rpm)))
        period = length / cyc_n
        per_cyl = 1.0 + rough * rng.standard_normal(cyl)
        exhaust = np.zeros(n)
        clatter = np.zeros(n)
        body = np.zeros(n)
        for c in range(cyc_n):
            for k in range(cyl):
                t0 = ((c + k / cyl) * period + jitter * period / cyl * rng.standard_normal()) % length
                a = per_cyl[k] * (1.0 + 0.04 * rng.standard_normal())
                # the exhaust push: an alpha function, steep rise, slower fall
                stamp(exhaust, t0, tau * 9, lambda t, a=a: a * (t / tau) * np.exp(1.0 - t / tau))
                # the knock: a short crack of noise just after
                kn = rng.standard_normal(int(0.012 * SR))
                kk = 0.7 + 0.6 * rng.random()
                stamp(clatter, t0 + 0.0015, 0.012, lambda t, kn=kn, kk=kk: kk * kn * np.exp(-t * 650.0))
                if thump is not None:
                    stamp(body, t0, 0.15, lambda t, a=a: a * np.sin(2 * np.pi * thump[0] * t) * np.exp(-t * 30.0))
        exhaust -= exhaust.mean()
        ex = shape(exhaust, lambda f: (sum(peak(f, f0, q, g) for f0, q, g in res) + 0.25)
                   / np.sqrt(1.0 + (f / lowpass) ** 4) * (f > 18.0))
        lo, hi = knock_band
        centre = np.log(np.sqrt(lo * hi))
        width = 0.5 * np.log(hi / lo)
        cl = shape(clatter, lambda f: np.exp(-0.5 * ((np.log(np.maximum(f, 1.0)) - centre) / width) ** 2))
        mix = unit(ex) + knock * unit(cl)
        if thump is not None:
            mix += thump[1] * unit(shape(body, lambda f: (f > 15.0) * (f < 400.0)))
        out += e_gain * mix
    # mechanical whir: band noise, nudged by the firings
    t = np.arange(n) / SR
    fire = rpm / 60.0 * cyl / 2.0
    wn = shape(rng.standard_normal(n), lambda f: np.exp(-0.5 * ((f - 700.0) / 300.0) ** 2))
    out += whir * unit(wn) * (1.0 + 0.3 * np.sin(2 * np.pi * fire * t))
    if turbo > 0.0:
        # the whistle sits on a whole number of cycles of the loop
        ft = round((1500.0 + rpm * 0.75) * length) / length
        out += turbo * 0.35 * np.sin(2 * np.pi * ft * t)
        hiss = shape(rng.standard_normal(n), lambda f: np.exp(-0.5 * ((f - 3200.0) / 1400.0) ** 2))
        out += turbo * unit(hiss) * 0.5
    if prop is not None:
        blades, lvl = prop
        bp = round(rpm / 60.0 * 0.62 * blades * length) / length  # geared down prop
        buzz = shape(rng.standard_normal(n), lambda f: np.exp(-0.5 * ((np.log(np.maximum(f, 1.0)) - np.log(900.0)) / 0.9) ** 2))
        env = 0.55 + 0.45 * np.cos(2 * np.pi * bp * t) ** 8
        tone = np.sin(2 * np.pi * bp * t) + 0.5 * np.sin(4 * np.pi * bp * t + 0.7)
        out += lvl * (unit(buzz) * env + tone * 0.8)
    return out


def save(name, x, gain):
    x = unit(x) * 0.13 * gain  # about -18 dBFS RMS, times gain
    x = np.tanh(x * 1.4) / 1.4
    pcm = np.clip(np.round(x * 32767), -32768, 32767).astype("<i2")
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    # a sampler chunk with the loop, so the importer loops it on its own
    n = len(pcm)
    smpl = struct.pack("<9I", 0, 0, int(1e9 / SR), 60, 0, 0, 0, 1, 0) + struct.pack("<6I", 0, 0, 0, n - 1, 0, 0)
    with open(path, "r+b") as f:
        data = f.read()
        data += b"smpl" + struct.pack("<I", len(smpl)) + smpl
        data = data[:4] + struct.pack("<I", len(data) - 8) + data[8:]
        f.seek(0)
        f.write(data)
        f.truncate()
    print("wrote %s  %.2f s  peak %.2f" % (name, n / SR, np.max(np.abs(x))))


# how each engine is built (see engine()); the pulses are sharp, the balance comes from tone_match
DIESEL6 = dict(cyl=6, tau=0.0008, res=[(78, 2.2, 1.0), (165, 3.0, 0.8), (320, 3.5, 0.55), (640, 4.0, 0.3)],
               lowpass=2500.0, knock=0.35, knock_band=(1200, 4200), whir=0.05, rough=0.10, thump=(48, 0.3))
LOCO12 = dict(cyl=12, tau=0.0011, res=[(55, 2.0, 1.0), (118, 2.8, 0.8), (240, 3.2, 0.5), (470, 3.5, 0.25)],
              lowpass=2000.0, knock=0.2, knock_band=(900, 3200), whir=0.05, rough=0.07, thump=(36, 0.35))
MARINE6 = dict(cyl=6, tau=0.0016, res=[(42, 1.8, 1.0), (90, 2.5, 0.8), (185, 3.0, 0.45), (370, 3.0, 0.2)],
               lowpass=1500.0, knock=0.12, knock_band=(700, 2500), whir=0.05, rough=0.12, thump=(28, 0.45))
RADIAL9 = dict(cyl=9, tau=0.0007, res=[(140, 2.0, 1.0), (290, 2.6, 0.8), (560, 3.0, 0.5), (1100, 3.0, 0.25)],
               lowpass=3500.0, knock=0.08, knock_band=(1500, 5000), whir=0.08, rough=0.05, twin=0.85)
PUTT2 = dict(cyl=2, tau=0.0013, res=[(150, 2.4, 1.0), (340, 3.0, 0.8), (690, 3.2, 0.4)],
             lowpass=1900.0, knock=0.06, knock_band=(1500, 5000), whir=0.07, rough=0.16)
PETROL4 = dict(cyl=4, tau=0.0009, res=[(95, 2.2, 1.0), (230, 3.0, 0.7), (480, 3.2, 0.4), (950, 3.5, 0.2)],
               lowpass=2500.0, knock=0.04, knock_band=(2000, 6000), whir=0.05, rough=0.05)

# vehicle -> engine, three anchor sounds (rpm, loudness, turbo, octave balance 31 Hz .. 8 kHz
# in dB), and the rpm of each loop made (in between the anchors are blended): loops close
# together, so the game never has to pitch one far
SETS = {
    "truck": (DIESEL6, [
        (650, 0.75, 0.0, [-8, -4, 0, -3, -9, -15, -20, -27, -38]),
        (1250, 0.9, 0.2, [-14, -4, 0, -2, -7, -13, -18, -24, -35]),
        (1900, 1.0, 0.45, [-20, -9, -1, 0, -5, -11, -16, -21, -32])],
        [650, 850, 1100, 1400, 1700, 2000]),
    "train": (LOCO12, [
        (400, 0.8, 0.1, [-4, -1, 0, -5, -11, -17, -24, -30, -40]),
        (650, 0.92, 0.35, [-8, -2, 0, -4, -10, -16, -22, -27, -38]),
        (900, 1.0, 0.7, [-12, -4, 0, -3, -8, -14, -19, -23, -34])],
        [400, 520, 650, 780, 900]),
    "ship": (MARINE6, [
        (320, 0.85, 0.0, [-2, 0, -3, -9, -15, -20, -26, -33, -45]),
        (560, 0.95, 0.1, [-3, 0, -2, -7, -13, -18, -24, -31, -43]),
        (800, 1.0, 0.2, [-5, -1, 0, -5, -11, -16, -22, -29, -41])],
        [320, 420, 540, 660, 800]),
    "plane": (RADIAL9, [
        (1100, 0.85, 0.0, [-16, -6, 0, -2, -5, -9, -14, -20, -30]),
        (1900, 0.95, 0.0, [-20, -10, -3, 0, -3, -7, -12, -18, -28]),
        (2500, 1.0, 0.0, [-24, -14, -5, 0, -2, -6, -11, -17, -27])],
        [1100, 1450, 1850, 2250, 2600]),
    "car": (PETROL4, [
        (850, 0.7, 0.0, [-12, -3, 0, -5, -12, -18, -25, -32, -42]),
        (2500, 0.88, 0.0, [-20, -8, 0, -2, -8, -14, -21, -28, -38]),
        (4500, 1.0, 0.1, [-26, -14, -4, 0, -4, -10, -17, -24, -34])],
        [850, 1300, 2000, 2900, 4000, 5200]),
    # (two strokes' worth of outboard: half of it comes out under water)
    "putt": (PUTT2, [
        (750, 0.75, 0.0, [-14, -6, -1, 0, -6, -13, -19, -27, -38]),
        (2000, 0.9, 0.0, [-22, -10, -3, 0, -3, -9, -15, -23, -34]),
        (3600, 1.0, 0.0, [-28, -15, -6, 0, -1, -6, -12, -20, -31])],
        [750, 1250, 2000, 2900, 3600]),
}


def band(rng, n, f0, wide):
    """Noise round f0 Hz (`wide`: octaves either way), one loop of it."""
    return unit(shape(rng.standard_normal(n), lambda f: np.exp(-0.5 * ((np.log2(np.maximum(f, 1.0)) - np.log2(f0)) / wide) ** 2)))


def jet(k, seed):
    """A turbofan at k (0..1) of all it has: the rush of air out of the back, the crackle of it when
    it's flat out, and the whine of the fan and of the turbine behind it."""
    rng = np.random.default_rng(seed)
    n = int(4.0 * SR)
    t = np.arange(n) / SR
    whole = lambda f: round(f * 4.0) / 4.0
    slow = lambda f: 1.0 + 0.1 * np.sin(2 * np.pi * whole(f) * t + rng.random() * 6.28)
    rush = band(rng, n, 90 + 90 * k, 1.1) * slow(0.5) * (0.7 + 0.9 * k) + band(rng, n, 330 + 280 * k, 1.0) * slow(0.75) * (0.35 + 0.65 * k)
    hiss = band(rng, n, 2600 + 1200 * k, 0.8) * (0.28 - 0.1 * k)
    # (the fan's blades: a tone and its neighbours, a little unsteady)
    f1 = 620 + 1500 * k
    wob = 0.004 * np.sin(2 * np.pi * 1.25 * t) + 0.003 * np.sin(2 * np.pi * 2.75 * t + 1.0)
    whine = np.zeros(n)
    for m, a in ((1.0, 1.0), (1.93, 0.45), (2.87, 0.25), (0.31, 0.5)):
        fw = whole(f1 * m)
        whine += a * np.sin(2 * np.pi * fw * t + fw * wob * 0.6 + m)
    tear = np.maximum(band(rng, n, 160, 0.9), 0.0) ** 2 * band(rng, n, 900, 0.9) * k ** 3 * 0.9
    return rush + hiss + unit(whine) * (0.34 - 0.17 * k) + tear


def heli(rpm, seed):
    """A light helicopter: the slap of two blades, the tail rotor's drone, the turbine over it all."""
    rng = np.random.default_rng(seed)
    slap = rpm / 60.0 * 2.0
    turns = max(8, int(round(3.0 * slap)))
    n = int(round(turns / slap * SR))
    length = n / SR
    t = np.arange(n) / SR
    out = np.zeros(n)
    low = np.zeros(n)
    for i in range(turns):
        a = 1.0 + 0.10 * rng.standard_normal() + (0.12 if i % 2 else 0.0)
        kn = rng.standard_normal(int(0.07 * SR))
        stamp(low, i / slap, 0.11, lambda q, a=a: a * np.sin(2 * np.pi * (74 - 210 * q) * q) * np.exp(-q * 34.0))
        stamp(out, i / slap, 0.07, lambda q, a=a, kn=kn: a * kn * np.exp(-q * 62.0) * (1 - np.exp(-q * 900.0)))
    out = shape(out, lambda f: 1.0 / (1.0 + (f / 850.0) ** 2) * (f > 60.0))
    swish = band(rng, n, 640, 0.9) * (0.45 + 0.55 * np.cos(np.pi * slap * t) ** 4)
    whole = lambda f: round(f * length) / length
    tail = np.sin(2 * np.pi * whole(rpm / 60.0 * 2 * 5.4) * t) + 0.5 * np.sin(2 * np.pi * whole(rpm / 60.0 * 4 * 5.4) * t + 1.0)
    turb = np.sin(2 * np.pi * whole(2350 + rpm * 2.1) * t) * 0.6 + band(rng, n, 3100, 0.5) * 0.7
    return unit(low) * 1.0 + unit(out) * 0.8 + swish * 0.35 + unit(tail) * 0.22 + unit(turb) * 0.13


def anchor_at(anchors, rpm):
    """Loudness, turbo and balance at `rpm`, blended between the anchors."""
    rs = [a[0] for a in anchors]
    gain = float(np.interp(rpm, rs, [a[1] for a in anchors]))
    turbo = float(np.interp(rpm, rs, [a[2] for a in anchors]))
    bal = [float(np.interp(rpm, rs, [a[3][k] for a in anchors])) for k in range(len(BANDS))]
    return gain, turbo, bal


def one(kind):
    spec, anchors, loops = SETS[kind]
    for i, rpm in enumerate(loops):
        gain, turbo, balance = anchor_at(anchors, rpm)
        seconds = 5.0 if kind == "plane" else 2.0
        kw = dict(spec)
        if kind == "plane":
            kw["prop"] = (3, 0.5)
        x = engine(rpm, seconds=seconds, seed=1000 + i * 17 + len(kind), turbo=turbo, **kw)
        save("%s_%d" % (kind, rpm), tone_match(x, balance), gain)


def main():
    os.makedirs(OUT, exist_ok=True)
    if len(sys.argv) > 1:
        # (only these kinds, the rest stays as it is)
        for kind in sys.argv[1:]:
            one(kind)
        return
    for f in os.listdir(OUT):
        if f.endswith(".wav"):
            os.remove(os.path.join(OUT, f))
    for i, k in enumerate((25, 45, 70, 100)):
        save("jet_%d" % k, jet(k / 100.0, 40 + i), 0.62 + 0.42 * k / 100.0)
    for i, k in enumerate((200, 300, 400)):
        save("heli_%d" % k, heli(k, 60 + i), 0.8 + 0.2 * i / 2)
    for kind in SETS:
        one(kind)


if __name__ == "__main__":
    main()
