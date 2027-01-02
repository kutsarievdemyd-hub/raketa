"""Builds the game's sound effects: knocks, crashes, glass, china, rubble, footsteps, horns...

Every hit is a handful of damped resonances (what the thing rings with) plus filtered noise (what
breaks off it), so a pan clangs like a pan and a brick wall crumbles like bricks. The ones you hear
all the time come in a few takes and the game picks one at random.

Run: python3 tools/make_sfx.py [name ...]   ->  godot/assets/audio/sfx/<name>_<take>.wav
"""
import os
import sys
import wave

import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot", "assets", "audio", "sfx")


# ---------------------------------------------------------------- the parts

def times(sec):
    return np.arange(int(sec * SR)) / SR


def noise(r, sec, lo, hi, tilt=0.0):
    """Noise between lo and hi Hz (soft edges), `tilt` dB per octave; rms 1."""
    n = int(sec * SR)
    spec = np.fft.rfft(r.standard_normal(n))
    f = np.maximum(np.fft.rfftfreq(n, 1.0 / SR), 1.0)
    g = 1.0 / np.sqrt(1.0 + (lo / f) ** 6) / np.sqrt(1.0 + (f / hi) ** 6)
    g *= 10.0 ** (tilt * np.log2(f / 1000.0) / 20.0)
    x = np.fft.irfft(spec * g, n)
    return x / (np.sqrt(np.mean(x ** 2)) + 1e-12)


def ring(r, sec, freqs, decays, amps, attack=0.0004):
    """Damped resonances: decay = seconds to fall to 1/e."""
    t = times(sec)
    x = np.zeros(len(t))
    for f, d, a in zip(freqs, decays, amps):
        if f < SR * 0.45:
            x += a * np.exp(-t / d) * np.sin(2 * np.pi * f * t + r.uniform(0, 2 * np.pi))
    return x * np.minimum(1.0, t / attack)


def thump(sec, f0, f1, decay, drop=0.03):
    """A body blow: a low note that falls from f0 to f1."""
    t = times(sec)
    ph = 2 * np.pi * (f1 * t + (f0 - f1) * drop * (1.0 - np.exp(-t / drop)))
    return np.sin(ph) * np.exp(-t / decay) * np.minimum(1.0, t / 0.002)


def add(x, y, at=0.0, gain=1.0):
    i = int(at * SR)
    n = min(len(y), len(x) - i)
    if n > 0:
        x[i:i + n] += y[:n] * gain
    return x


def decay(x, d, attack=0.0008):
    t = np.arange(len(x)) / SR
    return x * np.exp(-t / d) * np.minimum(1.0, t / attack)


def finish(x, loud_db, clip=1.0):
    """Glue it together, set how loud its loudest 50 ms are, no clicks at the ends."""
    x = x - np.mean(x)
    k = int(0.05 * SR)
    env = np.sqrt(np.convolve(x ** 2, np.ones(k) / k, "same") + 1e-12)
    x = x / env.max() * 10.0 ** (loud_db / 20.0)
    x = np.tanh(x * clip) / clip if clip > 0 else x
    peak = np.abs(x).max()
    if peak > 0.97:
        x *= 0.97 / peak
    n = int(0.012 * SR)
    x[-n:] *= np.linspace(1.0, 0.0, n)
    x[:12] *= np.linspace(0.0, 1.0, 12)
    return x


PRE = 0.016   # Godot fades every new sound in over its first 512 samples, which ate the knock itself


def save(name, x):
    os.makedirs(OUT, exist_ok=True)
    x = np.asarray(x)
    ch = 1 if x.ndim == 1 else x.shape[1]
    if ch == 1:
        x = np.concatenate((np.zeros(int(PRE * SR)), x))
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(ch)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(x, -1.0, 1.0) * 32000.0).astype("<i2").tobytes())


# ---------------------------------------------------------------- materials

def shards(r, x, n, t0, t1, gain, lo=2600.0, hi=11000.0, early=0.35):
    """`n` bits of glass landing between t0 and t1, most of them early."""
    for _ in range(n):
        at = t0 + (t1 - t0) * r.beta(1.0, 1.0 / early)
        f = np.exp(r.uniform(np.log(lo), np.log(hi)))
        k = r.integers(3, 6)
        fr = f * np.concatenate(([1.0], np.sort(r.uniform(1.25, 3.4, k - 1))))
        d = r.uniform(0.012, 0.055) * (4000.0 / f) ** 0.5
        a = gain * r.uniform(0.25, 1.0) * np.exp(-(at - t0) / ((t1 - t0) * 0.55))
        add(x, ring(r, 0.25, fr, d * r.uniform(0.5, 1.0, k), a * r.uniform(0.3, 1.0, k)), at)
    return x


def sheet(r, x, n, span, gain, lo=220.0, hi=3200.0):
    """Sheet metal folding: a crowd of short, dull, inharmonic rings."""
    for _ in range(n):
        at = min(r.exponential(span * 0.35), span)
        f = np.exp(r.uniform(np.log(lo), np.log(hi)))
        k = 4
        fr = f * np.array([1.0, r.uniform(1.3, 1.7), r.uniform(1.9, 2.6), r.uniform(2.9, 3.8)])
        d = r.uniform(0.02, 0.11) * (600.0 / f) ** 0.35
        a = gain * r.uniform(0.3, 1.0) * np.exp(-at / (span * 0.6)) * (f / 600.0) ** -0.35
        add(x, ring(r, 0.45, fr, [d, d * 0.8, d * 0.6, d * 0.4], [a, a * 0.7, a * 0.5, a * 0.35]), at)
    return x


def grit(r, x, n, span, gain, lo=350.0, hi=2800.0, early=0.4):
    """Splinters, plaster and stones: short bursts of band noise."""
    for _ in range(n):
        at = span * r.beta(1.0, 1.0 / early)
        f = np.exp(r.uniform(np.log(lo), np.log(hi)))
        d = r.uniform(0.003, 0.014)
        b = decay(noise(r, d * 7 + 0.01, f * 0.75, f * 1.4), d, 0.0003)
        add(x, b, at, gain * r.uniform(0.25, 1.0) * np.exp(-at / (span * 0.7)))
    return x


# ---------------------------------------------------------------- the sounds

def crash(r):
    """Something heavy with an engine meets something that isn't moving."""
    x = np.zeros(int(1.5 * SR))
    add(x, thump(0.6, 105.0, 46.0, 0.13), 0.0, 1.15)
    add(x, decay(noise(r, 0.5, 60.0, 420.0, -3.0), 0.075), 0.0, 0.8)
    sheet(r, x, 74, 0.55, 0.62)
    scrape = noise(r, 0.9, 500.0, 5200.0, -3.0) * (0.55 + 0.45 * np.abs(noise(r, 0.9, 8.0, 70.0)))
    add(x, decay(scrape, 0.12), 0.004, 0.75)
    shards(r, x, 60, 0.05, 1.25, 0.26)
    grit(r, x, 26, 0.9, 0.3, 500.0, 3500.0)
    f = r.uniform(420.0, 640.0)   # the bit that keeps ringing: a hubcap, a bonnet
    add(x, ring(r, 1.0, f * np.array([1.0, 1.51, 2.37, 3.2]), [0.24, 0.2, 0.13, 0.09], [0.16, 0.13, 0.1, 0.06]), 0.02)
    return finish(x, -6.5, 1.1)


def crunch(r):
    """Wood, plaster and a bit of bodywork giving way."""
    x = np.zeros(int(0.95 * SR))
    add(x, thump(0.4, 135.0, 62.0, 0.075), 0.0, 1.25)
    add(x, decay(noise(r, 0.3, 90.0, 700.0, -2.0), 0.04), 0.0, 0.7)
    grit(r, x, 58, 0.6, 0.75, 320.0, 2600.0)
    for _ in range(7):   # it splinters
        at = r.beta(1.0, 2.6) * 0.42
        f = r.uniform(420.0, 1500.0)
        add(x, ring(r, 0.12, [f, f * 1.62, f * 2.45, f * 3.6], [0.014, 0.011, 0.008, 0.005], [0.8, 0.6, 0.45, 0.3]), at, r.uniform(0.4, 1.0))
    sheet(r, x, 12, 0.3, 0.22, 260.0, 1500.0)
    return finish(x, -7.0, 1.1)


def shatter(r):
    """A pane goes: the crack, the sheet coming down, the last bits settling."""
    x = np.zeros(int(1.6 * SR))
    add(x, decay(noise(r, 0.12, 1800.0, 14000.0), 0.006, 0.0002), 0.0, 1.0)
    add(x, thump(0.2, 210.0, 120.0, 0.025), 0.0, 0.35)
    f = r.uniform(1500.0, 2100.0)
    add(x, ring(r, 0.4, f * np.array([1.0, 1.43, 2.1, 2.9, 4.1]), [0.05, 0.04, 0.03, 0.022, 0.015], [0.4, 0.4, 0.35, 0.3, 0.2]), 0.0)
    add(x, decay(noise(r, 0.7, 3000.0, 12000.0, -2.0), 0.09), 0.012, 0.3)
    shards(r, x, 95, 0.01, 0.8, 0.42)
    shards(r, x, 34, 0.35, 1.45, 0.2, 3000.0, 10000.0, 0.8)
    return finish(x, -10.5, 1.0)


def clang(r):
    """A steel tube or a pan on concrete, and its second bounce."""
    x = np.zeros(int(1.5 * SR))
    f = r.uniform(395.0, 540.0)
    ratio = np.array([1.0, 2.0, 2.756, 3.92, 5.404, 7.3, 8.93])
    d = np.array([0.42, 0.26, 0.36, 0.19, 0.17, 0.1, 0.08])
    a = np.array([0.7, 0.35, 0.75, 0.35, 0.5, 0.3, 0.25])
    for at, g in ((0.0, 1.0), (r.uniform(0.1, 0.16), 0.38), (r.uniform(0.2, 0.25), 0.17)):
        jig = a * r.uniform(0.6, 1.2, len(a))
        add(x, ring(r, 1.3, f * ratio, d, jig), at, g)
        add(x, ring(r, 1.3, f * ratio * 1.004, d * 0.9, jig * 0.6), at, g)   # (never quite round: it beats)
        add(x, decay(noise(r, 0.06, 1500.0, 9000.0), 0.004, 0.0002), at, 0.8 * g)
    return finish(x, -11.0, 1.0)


def clink(r):
    """China or a bottle, tapped but not broken."""
    x = np.zeros(int(0.7 * SR))
    f = r.uniform(1750.0, 2600.0)
    ratio = np.array([1.0, 1.52, 2.34, 3.12, 4.23])
    d = np.array([0.1, 0.075, 0.05, 0.035, 0.022])
    for at, g in ((0.0, 1.0), (r.uniform(0.055, 0.095), 0.42), (r.uniform(0.13, 0.17), 0.16)):
        add(x, ring(r, 0.5, f * ratio, d, np.array([0.9, 0.6, 0.5, 0.35, 0.2]) * r.uniform(0.6, 1.1, 5)), at, g)
        add(x, decay(noise(r, 0.03, 2500.0, 12000.0), 0.0018, 0.0002), at, 0.5 * g)
    return finish(x, -14.0, 1.0)


def thud(r):
    """A box, a sofa, a shoulder."""
    x = np.zeros(int(0.45 * SR))
    add(x, thump(0.4, r.uniform(120.0, 150.0), r.uniform(56.0, 68.0), 0.062), 0.0, 1.3)
    add(x, decay(noise(r, 0.25, 160.0, 2600.0, -3.0), 0.02), 0.0, 0.8)   # (what a laptop speaker lets you hear)
    f = r.uniform(165.0, 215.0)
    add(x, ring(r, 0.3, f * np.array([1.0, 1.6, 2.3, 3.4]), [0.045, 0.034, 0.024, 0.014], [0.6, 0.55, 0.45, 0.3]), 0.0)
    return finish(x, -8.0, 1.1)


def bonk(r):
    """A head on a door frame, a table leg on a banister: hollow wood."""
    x = np.zeros(int(0.45 * SR))
    f = r.uniform(225.0, 290.0)
    add(x, ring(r, 0.4, f * np.array([1.0, 2.08, 3.35, 4.9, 6.6]), [0.052, 0.036, 0.024, 0.015, 0.01], [1.0, 0.65, 0.42, 0.25, 0.14]), 0.0)
    add(x, thump(0.3, 130.0, 74.0, 0.05), 0.0, 0.9)
    add(x, decay(noise(r, 0.04, 900.0, 6000.0), 0.0022, 0.0002), 0.0, 0.4)
    return finish(x, -8.0, 1.1)


def step(r):
    """A work boot on a hard floor: heel, then the sole rolling down."""
    x = np.zeros(int(0.2 * SR))
    add(x, ring(r, 0.12, [r.uniform(120, 150), r.uniform(205, 260), r.uniform(380, 470)], [0.018, 0.013, 0.008], [1.0, 0.7, 0.4]), 0.0)
    add(x, decay(noise(r, 0.05, 900.0, 4200.0, -3.0), 0.005, 0.0004), 0.0, 0.85)
    at = r.uniform(0.045, 0.062)
    add(x, decay(noise(r, 0.12, 700.0, 6500.0, -4.0), 0.016, 0.004), at, 0.3)
    add(x, ring(r, 0.08, [r.uniform(150, 190)], [0.012], [0.4]), at)
    return finish(x, -18.5, 1.0)


def land(r):
    x = np.zeros(int(0.35 * SR))
    add(x, thump(0.3, 125.0, 66.0, 0.045), 0.0, 1.1)
    for at in (0.0, r.uniform(0.012, 0.024)):
        add(x, step(r) * 5.0, at, r.uniform(0.6, 0.9))
    add(x, decay(noise(r, 0.25, 300.0, 2600.0, -4.0), 0.05, 0.006), 0.015, 0.22)   # clothes, tools, dignity
    return finish(x, -13.0, 1.1)


def door(r):
    """A car door: the latch, the seal, the panel."""
    x = np.zeros(int(0.5 * SR))
    add(x, thump(0.35, 118.0, 72.0, 0.048), 0.004, 1.1)
    add(x, ring(r, 0.3, [172.0, 243.0, 356.0, 508.0], [0.04, 0.034, 0.025, 0.016], [0.5, 0.42, 0.3, 0.2]), 0.004)
    add(x, decay(noise(r, 0.2, 180.0, 2600.0, -3.5), 0.02), 0.002, 0.55)
    for at, g in ((0.0, 0.5), (0.026, 0.32)):
        add(x, ring(r, 0.06, [1870.0, 3120.0, 4760.0], [0.006, 0.005, 0.003], [0.7, 0.6, 0.4]), at, g)
    return finish(x, -11.0, 1.1)


def rattle(r):
    """The wall that was just there, still coming down."""
    x = np.zeros(int(1.7 * SR))
    for _ in range(62):
        at = 1.45 * r.beta(1.1, 2.0)
        f = np.exp(r.uniform(np.log(420.0), np.log(3000.0)))
        g = r.uniform(0.15, 1.0) * np.exp(-at / 0.9)
        add(x, ring(r, 0.1, [f, f * 1.7, f * 2.6], [0.011, 0.008, 0.005], [1.0, 0.7, 0.45]), at, g)
        add(x, decay(noise(r, 0.05, f * 0.6, f * 2.0), 0.005, 0.0003), at, g * 0.6)
        if r.random() < 0.3:
            add(x, thump(0.12, 190.0, 110.0, 0.02), at, g * 0.8)
    dust = noise(r, 1.6, 700.0, 5000.0, -5.0) * np.exp(-times(1.6) / 0.6) * np.minimum(1.0, times(1.6) / 0.06)
    add(x, dust, 0.0, 0.12)
    return finish(x, -15.0, 1.1)


def rustle(r):
    """Somebody (or something) going through a bush."""
    x = np.zeros(int(0.62 * SR))
    for _ in range(46):
        at = 0.46 * r.beta(1.3, 1.9)
        f = np.exp(r.uniform(np.log(2200.0), np.log(7600.0)))
        n = r.uniform(0.018, 0.07)
        add(x, noise(r, n, f * 0.55, f * 1.7) * np.sin(np.pi * times(n) / n) ** 0.7, at, r.uniform(0.2, 1.0))
    for _ in range(5):                                            # (a twig or two)
        f = r.uniform(900.0, 2300.0)
        add(x, ring(r, 0.05, [f, f * 1.8], [0.004, 0.003], [1.0, 0.5]), r.uniform(0.03, 0.42), r.uniform(0.3, 0.8))
    add(x, noise(r, 0.6, 1200.0, 6000.0, -3.0) * np.sin(np.pi * times(0.6) / 0.6), 0.0, 0.35)
    return finish(x, -17.0, 1.1)


def whoosh(r):
    """A sofa, briefly airborne."""
    n = 0.42
    t = times(n)
    x = np.zeros(len(t))
    for c, at in ((260.0, 0.1), (480.0, 0.15), (850.0, 0.2), (1400.0, 0.225), (800.0, 0.27), (420.0, 0.32)):
        x += noise(r, n, c * 0.7, c * 1.4) * np.exp(-((t - at) / 0.055) ** 2) * (400.0 / c) ** 0.2
    return finish(x * np.sin(np.pi * t / n) ** 0.5, -14.0, 1.0)


def _reed(t, f, bright, formant):
    """One horn: a buzzing diaphragm (all harmonics) behind a flared pipe."""
    x = np.zeros(len(t))
    ph = 2 * np.pi * f * (t - 0.012 * 0.02 * (1.0 - np.exp(-t / 0.02)))
    k = 1
    while f * k < 9000.0:
        g = k ** -bright * (1.0 + 2.2 / (1.0 + ((f * k - formant) / (formant * 0.35)) ** 2)) / (1.0 + (f * k / 5200.0) ** 4)
        x += g * np.sin(k * ph + 0.7 * k * k * 0.13)
        k += 1
    return x


def _horn(sec, notes, bright, formant, attack, release, loud):
    t = times(sec)
    x = sum(_reed(t, f, bright, formant) for f in notes)
    on = sec - release * 4.0
    env = np.minimum(1.0, t / attack) * np.where(t > on, np.exp(-(t - on) / release), 1.0)
    x = x * env
    for d, g in ((0.031, 0.16), (0.052, 0.12), (0.083, 0.09), (0.127, 0.06)):   # the street answers
        add(x, x.copy(), d, g)
    return finish(x, loud, 1.1)


def honk(r):
    return _horn(0.72, (415.0, 503.0), 0.75, 2300.0, 0.012, 0.022, -11.0)


def airhorn(r):
    """The truck's: three trumpets on the roof."""
    return _horn(1.05, (233.0, 293.5, 349.5), 0.62, 1500.0, 0.03, 0.045, -10.0)


def drill(r):
    """The neighbour's hammer drill, heard through a wall."""
    sec = 2.4
    x = np.zeros(int(sec * SR))
    t = times(sec)
    press = np.minimum(1.0, t / 0.12) * np.minimum(1.0, (sec - t) / 0.18)
    at = 0.1
    while at < sec - 0.2:
        g = r.uniform(0.75, 1.0)
        add(x, ring(r, 0.07, [118.0, 262.0, 610.0, 1130.0], [0.014, 0.01, 0.006, 0.004], [1.0, 0.7, 0.5, 0.3]), at, g)
        add(x, decay(noise(r, 0.03, 300.0, 2200.0, -3.0), 0.004), at, 0.35 * g)
        at += 1.0 / 46.0 * r.uniform(0.97, 1.03)
    wob = 372.0 * (1.0 + 0.012 * np.sin(2 * np.pi * 5.3 * t)) * (0.7 + 0.3 * np.minimum(1.0, t / 0.35))
    ph = 2 * np.pi * np.cumsum(wob) / SR
    x += (np.sin(ph) * 0.13 + np.sin(2 * ph) * 0.08 + np.sin(3 * ph) * 0.05 + np.sin(5 * ph) * 0.025) * 1.4
    return finish(x * press, -13.0, 1.2)


def cash(r):
    """Ka-ching."""
    x = np.zeros(int(1.25 * SR))
    add(x, thud(r) * 1.1, 0.0, 0.7)
    add(x, ring(r, 0.1, [1500.0, 2700.0, 4100.0], [0.006, 0.005, 0.004], [0.5, 0.4, 0.3]), 0.02)
    for at, g in ((0.11, 1.0), (0.2, 0.8)):
        add(x, ring(r, 1.0, [2093.0, 2105.0, 4230.0, 5560.0, 7900.0], [0.26, 0.24, 0.16, 0.1, 0.05], [0.5, 0.35, 0.4, 0.22, 0.12]), at, g)
        add(x, decay(noise(r, 0.02, 3000.0, 12000.0), 0.0015, 0.0002), at, 0.4)
    shards(r, x, 12, 0.3, 0.8, 0.12, 3500.0, 7500.0, 0.9)   # coins
    return finish(x, -14.0, 1.0)


def win(r):
    """Five bars of a glockenspiel over a soft chord: paid, and nobody sued."""
    x = np.zeros(int(1.9 * SR))
    notes = (523.25, 659.25, 783.99, 1046.5, 1318.5)
    for i, f in enumerate(notes):
        long = 0.5 if i < 4 else 0.75
        add(x, ring(r, 1.2, [f, f * 1.002, f * 3.0, f * 5.4], [long, long, 0.12, 0.05], [0.7, 0.4, 0.25, 0.14]), i * 0.125, 0.9)
    t = times(1.5)
    pad = sum(np.sin(2 * np.pi * f * k * t) / k ** 1.6 for f in (261.63, 329.63, 392.0, 523.25) for k in (1, 2, 3))
    add(x, pad * np.minimum(1.0, t / 0.05) * np.exp(-t / 0.55), 0.46, 0.16)
    return finish(x, -15.0, 1.0)


def lose(r):
    """A trombone that has seen the invoice."""
    x = np.zeros(int(2.5 * SR))
    at = 0.0
    for f, sec in ((293.66, 0.36), (277.18, 0.36), (261.63, 0.36), (246.94, 1.15)):
        t = times(sec)
        last = sec > 1.0
        vib = 1.0 + (0.018 * np.sin(2 * np.pi * 5.4 * t) * np.minimum(1.0, t / 0.4) if last else 0.0)
        fall = 1.0 - (0.05 * np.maximum(0.0, t - 0.75) / 0.4 if last else 0.0)
        glide = 1.0 - 0.02 * np.exp(-t / 0.03)
        ph = 2 * np.pi * np.cumsum(f * vib * fall * glide) / SR
        wah = np.sin(np.pi * np.minimum(1.0, t / sec)) if not last else 0.55 + 0.45 * np.sin(2 * np.pi * 2.7 * t - 1.2)
        cut = 520.0 + 900.0 * wah
        y = np.zeros(len(t))
        for k in range(1, 16):
            y += np.sin(k * ph) / k ** 0.9 / (1.0 + (f * k / cut) ** 3)
        env = np.minimum(1.0, t / 0.025) * np.minimum(1.0, (sec - t) / (0.05 if not last else 0.35))
        add(x, y * env, at)
        at += sec + 0.03
    return finish(x, -15.0, 1.1)


def meow(r):
    """The cat has notes."""
    sec = 0.62
    t = times(sec)
    k = t / sec
    f0 = 520.0 + 330.0 * np.sin(np.pi * np.minimum(1.0, k * 1.15)) ** 1.2 - 90.0 * k + 6.0 * np.sin(2 * np.pi * 27.0 * t)
    ph = 2 * np.pi * np.cumsum(f0) / SR
    f1 = 750.0 + 900.0 * np.sin(np.pi * k) ** 1.5     # mee-ow: the mouth opens and shuts
    f2 = 2500.0 - 900.0 * k
    x = np.zeros(len(t))
    for h in range(1, 13):
        f = f0 * h
        g = 1.0 / (1.0 + ((f - f1) / 260.0) ** 2) + 0.55 / (1.0 + ((f - f2) / 420.0) ** 2) + 0.03
        x += g * np.sin(h * ph) / h ** 0.35
    x += noise(r, sec, 2000.0, 7000.0) * 0.03
    env = np.minimum(1.0, t / 0.05) * np.minimum(1.0, (sec - t) / 0.16)
    return finish(x * env, -15.5, 1.0)


def ambience(r):
    """A block away from it all: traffic, a breeze, birds with opinions. A loop, in stereo."""
    sec = 16.0
    n = int(sec * SR)
    f = np.maximum(np.fft.rfftfreq(n, 1.0 / SR), 1.0)
    t = np.arange(n) / SR
    out = np.zeros((n, 2))

    def hum(lo, hi, tilt):
        spec = np.fft.rfft(r.standard_normal(n))
        g = 1.0 / np.sqrt(1.0 + (lo / f) ** 4) / np.sqrt(1.0 + (f / hi) ** 4) * 10.0 ** (tilt * np.log2(f / 200.0) / 20.0)
        x = np.fft.irfft(spec * g, n)
        return x / np.sqrt(np.mean(x ** 2))

    def swell(at, w):   # wraps round the seam
        d = np.abs(t - at)
        d = np.minimum(d, sec - d)
        return np.exp(-(d / w) ** 2)

    far = hum(45.0, 260.0, -4.0)
    for c in (0, 1):
        out[:, c] += 0.62 * far + 0.45 * hum(45.0, 330.0, -4.0)
        out[:, c] += 0.09 * hum(500.0, 2600.0, -4.0) * (0.75 + 0.25 * np.sin(2 * np.pi * t * 2 / sec + c * 1.3))   # leaves
    for at, w, g, side in ((2.1, 1.0, 0.5, -1), (5.6, 1.3, 0.4, 1), (9.4, 0.9, 0.55, 1), (13.2, 1.2, 0.45, -1)):   # cars going by
        car = hum(90.0, 900.0, -5.0) * swell(at, w) * g
        slide = np.clip((t - at) / w, -1.0, 1.0) * side
        out[:, 0] += car * np.sqrt(0.5 - 0.45 * slide)
        out[:, 1] += car * np.sqrt(0.5 + 0.45 * slide)
    birds = np.zeros((n, 2))
    for at, base, calls, kind, pan in ((0.9, 3300, 3, 0, 0.3), (3.7, 4200, 5, 1, 0.75), (6.9, 2900, 2, 2, 0.2), (8.3, 4300, 6, 1, 0.55),
                                       (11.3, 3500, 3, 0, 0.85), (14.3, 3000, 2, 2, 0.4)):
        for i in range(calls):
            d = {0: 0.13, 1: 0.055, 2: 0.24}[kind]
            tt = times(d)
            u = tt / d
            if kind == 0:
                fr = base * (1.0 + 0.22 * np.sin(np.pi * u) - 0.1 * u)
            elif kind == 1:
                fr = base * (1.12 - 0.3 * u)
            else:
                fr = base * (1.0 + 0.05 * np.sin(2 * np.pi * 22.0 * tt)) * (1.0 - 0.12 * u + 0.1 * (u > 0.5))
            ph = 2 * np.pi * np.cumsum(fr) / SR
            y = (np.sin(ph) + 0.12 * np.sin(2 * ph)) * np.sin(np.pi * u) ** 0.8
            s = at + i * {0: 0.21, 1: 0.085, 2: 0.36}[kind] * r.uniform(0.95, 1.05)
            for dl, g in ((0.0, 1.0), (0.043, 0.25), (0.071, 0.2), (0.11, 0.13), (0.17, 0.08)):
                j = (int((s + dl) * SR) + np.arange(len(y))) % n
                birds[j, 0] += y * g * np.sqrt(1.0 - pan)
                birds[j, 1] += y * g * np.sqrt(pan)
    out += birds * 0.34
    # (seen as a circle, so the loop has no seam: only its level is set here)
    out /= np.sqrt(np.mean(out ** 2))
    return np.tanh(out * 0.115 * 1.2) / 1.2


def boom(r):
    """A tank goes up: the crack, the blow you feel, the roar rolling away, and the bits coming down."""
    n = int(3.4 * SR)
    x = np.zeros(n)
    add(x, decay(noise(r, 0.12, 900.0, 9000.0, -2.0), 0.012, 0.0002), 0.0, 1.0)            # the crack
    add(x, thump(1.4, 128.0, 31.0, 0.34, 0.07), 0.004, 2.1)                                 # the blow
    add(x, thump(0.7, 72.0, 44.0, 0.16, 0.05), 0.03, 1.1)
    roar = noise(r, 3.3, 34.0, 900.0, -5.0)
    swell = np.abs(noise(r, 3.3, 1.5, 9.0)) * 0.55 + 0.5
    add(x, decay(roar * swell, 0.62, 0.02), 0.01, 1.25)
    hiss = noise(r, 2.6, 700.0, 5200.0, -4.0) * (0.4 + 0.6 * np.abs(noise(r, 2.6, 3.0, 24.0)))
    add(x, decay(hiss, 0.34, 0.01), 0.02, 0.5)
    for at, g in ((0.19, 0.30), (0.33, 0.20), (0.52, 0.13)):                                # off the houses
        add(x, decay(noise(r, 0.9, 50.0, 620.0, -4.0), 0.16, 0.012), at * r.uniform(0.9, 1.1), g)
    sheet(r, x, 30, 1.9, 0.26, 240.0, 2200.0)
    shards(r, x, 34, 0.35, 2.7, 0.10)
    grit(r, x, 44, 2.6, 0.2, 260.0, 2400.0)
    return finish(x, -3.5, 1.5)


def fire(r):
    """A blaze, going round and round: a low flutter, and it spits."""
    n = int(4.0 * SR)
    f = np.maximum(np.fft.rfftfreq(n, 1.0 / SR), 1.0)

    def loop(lo, hi, tilt):
        s = np.fft.rfft(r.standard_normal(n))
        g = 1.0 / np.sqrt(1.0 + (lo / f) ** 6) / np.sqrt(1.0 + (f / hi) ** 6) * 10.0 ** (tilt * np.log2(f / 1000.0) / 20.0)
        y = np.fft.irfft(s * g, n)
        return y / np.sqrt(np.mean(y ** 2))
    x = loop(45.0, 420.0, -4.0) * (0.55 + 0.45 * np.abs(loop(2.0, 11.0, 0.0))) * 0.8
    x += loop(500.0, 4200.0, -5.0) * (0.25 + 0.4 * np.abs(loop(3.0, 17.0, 0.0))) * 0.32
    for _ in range(150):
        at = int(r.uniform(0, n))
        d = r.uniform(0.0012, 0.006)
        b = decay(noise(r, d * 8 + 0.005, r.uniform(900, 2500), r.uniform(3000, 9000)), d, 0.0002) * r.uniform(0.2, 1.0) ** 2 * 1.5
        i = (at + np.arange(len(b))) % n
        x[i] += b
    x /= np.sqrt(np.mean(x ** 2))
    return np.tanh(x * 0.17 * 1.3) / 1.3


def burner(r):
    """A balloon's gas burner, going round and round: a hard roar with a flutter in it."""
    n = int(3.0 * SR)
    f = np.maximum(np.fft.rfftfreq(n, 1.0 / SR), 1.0)

    def loop(lo, hi, tilt):
        s = np.fft.rfft(r.standard_normal(n))
        g = 1.0 / np.sqrt(1.0 + (lo / f) ** 6) / np.sqrt(1.0 + (f / hi) ** 6) * 10.0 ** (tilt * np.log2(f / 1000.0) / 20.0)
        y = np.fft.irfft(s * g, n)
        return y / np.sqrt(np.mean(y ** 2))
    x = loop(70.0, 900.0, -3.0) * (0.8 + 0.2 * np.abs(loop(9.0, 34.0, 0.0)))
    x += loop(900.0, 7000.0, -2.0) * (0.45 + 0.2 * np.abs(loop(12.0, 48.0, 0.0))) * 0.6
    x /= np.sqrt(np.mean(x ** 2))
    return np.tanh(x * 0.24 * 1.4) / 1.4


def punch(r):
    """A glove on a jacket, with somebody in it."""
    x = np.zeros(int(0.34 * SR))
    add(x, thump(0.25, 190.0, 82.0, 0.045, 0.018), 0.0, 1.2)
    add(x, decay(noise(r, 0.12, 260.0, 2400.0, -3.0), 0.016, 0.0004), 0.0, 0.85)
    add(x, decay(noise(r, 0.2, 120.0, 900.0, -3.0), 0.05, 0.002), 0.006, 0.45)
    return finish(x, -8.0, 1.2)


def woof(r):
    """A dog with an opinion."""
    sec = r.uniform(0.17, 0.22)
    t = times(sec + 0.05)
    u = np.clip(t / sec, 0.0, 1.0)
    f0 = r.uniform(300.0, 360.0) * (0.72 + 0.55 * np.sin(np.pi * np.minimum(u * 1.25, 1.0)) ** 0.8)
    ph = 2 * np.pi * np.cumsum(f0) / SR
    src = np.zeros(len(t))
    for k in range(1, 26):
        src += np.sin(k * ph) / k ** 0.9
    src += noise(r, sec + 0.05, 300.0, 5000.0, -3.0)[:len(t)] * 0.55
    spec = np.fft.rfft(src)
    fr = np.fft.rfftfreq(len(src), 1.0 / SR)
    g = 0.05 + 1.0 / (1.0 + ((fr - 720.0) / 210.0) ** 2) + 0.7 / (1.0 + ((fr - 1350.0) / 260.0) ** 2) + 0.22 / (1.0 + ((fr - 2700.0) / 420.0) ** 2)
    x = np.fft.irfft(spec * g, len(src))
    env = np.minimum(1.0, t / 0.012) * np.exp(-np.maximum(t - 0.05, 0.0) / 0.05)
    return finish(np.concatenate((x * env, np.zeros(int(0.03 * SR)))), -9.0, 1.4)


def siren(r):
    """Up and down it goes: a loop, so the last sample has to run into the first."""
    sec = 4.2
    t = times(sec)
    u = 0.5 - 0.5 * np.cos(2 * np.pi * t / sec)
    f = 560.0 * (1290.0 / 560.0) ** (u ** 0.8)
    turns = np.cumsum(f) / SR
    turns *= round(turns[-1]) / turns[-1]
    ph = 2 * np.pi * turns
    x = np.zeros(len(t))
    for k in range(1, 9):
        fk = f * k
        x += k ** -0.8 * (0.5 + 1.8 / (1.0 + ((fk - 1700.0) / 700.0) ** 2)) / (1.0 + (fk / 4200.0) ** 4) * np.sin(k * ph + 0.5 * k * k)
    y = x.copy()       # the street answers (round the seam as well)
    for d, g in ((0.037, 0.2), (0.071, 0.15), (0.123, 0.1)):
        y += np.roll(x, int(d * SR)) * g
    y = np.tanh(y / np.sqrt(np.mean(y ** 2)) * 0.8)
    return y / np.sqrt(np.mean(y ** 2)) * 10.0 ** (-14.0 / 20.0)


def chimes(r):
    """An ice-cream van's music box through a tin horn on its roof."""
    beat = 0.19
    tune = [(0, 76), (1, 79), (2, 84), (3, 79), (4, 81), (5, 84), (6, 79), (8, 77), (9, 81), (10, 86), (11, 81), (12, 83), (13, 79), (14, 74),
            (16, 76), (17, 79), (18, 84), (19, 88), (20, 86), (21, 84), (22, 81), (23, 77), (24, 79), (25, 83), (26, 86), (28, 84)]
    bass = [(0, 60), (4, 65), (8, 62), (12, 67), (16, 60), (20, 65), (24, 67), (28, 60)]
    x = np.zeros(int((30 * beat + 1.6) * SR))
    for at, n in tune:
        f = 440.0 * 2.0 ** ((n - 69 + r.normal(0.0, 0.05)) / 12.0)
        add(x, ring(r, 1.5, [f, f * 2.76, f * 5.4], [0.42, 0.13, 0.05], [1.0, 0.45, 0.25], 0.001), at * beat + r.uniform(0.0, 0.012), r.uniform(0.85, 1.0))
    for at, n in bass:
        f = 440.0 * 2.0 ** ((n - 69) / 12.0)
        add(x, ring(r, 1.2, [f, f * 2.0, f * 2.76], [0.5, 0.3, 0.12], [0.6, 0.35, 0.2], 0.002), at * beat, 0.8)
    spec = np.fft.rfft(x)
    fr = np.maximum(np.fft.rfftfreq(len(x), 1.0 / SR), 1.0)
    horn = 1.0 / (1.0 + (420.0 / fr) ** 4) / (1.0 + (fr / 5200.0) ** 4) * (1.0 + 0.9 / (1.0 + ((fr - 1450.0) / 380.0) ** 2))
    x = np.fft.irfft(spec * horn, len(x))
    return finish(x, -13.0, 1.6)


def hydraulic(r):
    """Oil being pushed through hoses: a pump's whine with a hiss over it, going round and round."""
    sec = 2.0
    t = times(sec)
    x = np.zeros(len(t))
    for f, g in ((186.0, 0.8), (372.0, 1.0), (558.0, 0.55), (744.0, 0.6), (1116.0, 0.32), (1488.0, 0.2), (2232.0, 0.1)):
        x += g * np.sin(2 * np.pi * f * t + r.uniform(0, 6.28) + 0.5 * np.sin(2 * np.pi * 3.0 * t))
    x *= 1.0 + 0.16 * np.sin(2 * np.pi * 9.0 * t) + 0.08 * np.sin(2 * np.pi * 23.0 * t)
    h = noise(r, sec, 900.0, 5200.0, -4.0)[:len(t)]
    h = h / np.sqrt(np.mean(h ** 2))
    k = int(0.15 * SR)                              # (the hiss runs into its own beginning)
    w = np.linspace(0.0, 1.0, k)
    h[:k] = h[:k] * np.sqrt(w) + np.roll(h, k)[:k] * np.sqrt(1.0 - w)
    x = x / np.sqrt(np.mean(x ** 2)) + h * 0.5
    x = np.tanh(x * 0.7)
    return x / np.sqrt(np.mean(x ** 2)) * 10.0 ** (-17.0 / 20.0)


def spray(r):
    """A fire hose: a jet under pressure, and what it hits."""
    sec = 2.4
    t = times(sec)
    out = np.zeros(len(t))
    for lo, hi, tilt, g in ((1800.0, 11000.0, -2.0, 1.0), (250.0, 1500.0, -4.0, 0.7), (60.0, 240.0, -3.0, 0.35)):
        h = noise(r, sec, lo, hi, tilt)[:len(t)]
        h = h / np.sqrt(np.mean(h ** 2))
        k = int(0.2 * SR)                           # (it runs into its own beginning)
        w = np.linspace(0.0, 1.0, k)
        h[:k] = h[:k] * np.sqrt(w) + np.roll(h, k)[:k] * np.sqrt(1.0 - w)
        out += h * g
    f = 1.0 + 0.13 * np.sin(2 * np.pi * 5.0 * t) + 0.09 * np.sin(2 * np.pi * 12.5 * t + 1.0) + 0.06 * np.sin(2 * np.pi * 31.25 * t)
    out *= f
    return out / np.sqrt(np.mean(out ** 2)) * 10.0 ** (-17.0 / 20.0)


def whistle(r):
    """A policeman's whistle: two pipes a little apart, and a pea that rattles about in front of them."""
    sec = 0.62 + 0.14 * r.random()
    t = times(sec)
    pea = 0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(33.0 + 5.0 * np.sin(2 * np.pi * 2.1 * t + r.random() * 6)) / SR)
    push = np.clip(t / 0.03, 0, 1) * (1.0 - 0.10 * np.clip((t - sec + 0.12) / 0.12, 0, 1))
    f = (2260.0 + 90.0 * r.random()) * push ** 0.2 * (1.0 + 0.012 * pea)
    a = 2 * np.pi * np.cumsum(f) / SR
    b = 2 * np.pi * np.cumsum(f * 1.095) / SR
    x = np.sin(a) + 0.12 * np.sin(2 * a) + 0.75 * np.sin(b) + 0.09 * np.sin(2 * b + 1.0)
    x *= 0.42 + 0.58 * pea ** 0.7
    x += noise(r, sec, 1800.0, 5200.0) * 0.35 * (0.5 + 0.5 * pea)
    x *= np.clip(t / 0.018, 0, 1) * np.clip((sec - t) / 0.05, 0, 1)
    y = np.concatenate([x, np.zeros(int(0.35 * SR))])
    z = y.copy()       # (the houses across the street)
    for d, g in ((0.043, 0.16), (0.097, 0.11), (0.171, 0.08), (0.263, 0.05)):
        k = int(d * SR)
        z[k:] += y[:-k] * g
    return finish(z, -9.0, 1.4)


def beeper(r):
    """What a machine says when it goes backwards."""
    t = times(0.42)
    x = np.zeros(len(t))
    for k, g in ((1, 1.0), (2, 0.12), (3, 0.42), (5, 0.16), (7, 0.05)):
        x += g * np.sin(2 * np.pi * 1180.0 * k * t)
    on = np.clip(t / 0.006, 0.0, 1.0) * np.clip((0.34 - t) / 0.02, 0.0, 1.0)
    x = np.tanh(x * 0.9) * on
    # (a tin box under the tail, and the wall it comes back from)
    y = x.copy()
    for d, g in ((0.011, 0.22), (0.027, 0.13), (0.061, 0.07)):
        k = int(d * SR)
        y[k:] += x[:-k] * g
    return finish(y, -15.0, 1.4)


def screech(r):
    """Tyres that have been asked to stop at once: a chord of rubber, out of tune with itself, sinking as it slows."""
    sec = r.uniform(0.95, 1.25)
    t = times(sec)
    n = len(t)
    base = r.uniform(760.0, 900.0)
    # (it doesn't hold a note: it slips and grabs)
    wob = np.interp(t, np.linspace(0, sec, 26), 1.0 + r.normal(0.0, 0.016, 26))
    fall = 1.0 - 0.13 * (t / sec) ** 2
    x = np.zeros(n)
    for k, g in ((1.0, 1.0), (1.27, 0.75), (2.02, 0.6), (2.6, 0.4), (3.07, 0.32), (4.1, 0.16)):
        jit = np.interp(t, np.linspace(0, sec, 90), r.normal(0.0, 0.012, 90))
        ph = np.cumsum(2 * np.pi * base * k * wob * fall * (1.0 + jit) / SR)
        x += g * np.sin(ph + r.uniform(0, 6.28))
    # rubber's rough: the tone comes in little tears
    tear = np.abs(noise(r, sec, 60.0, 320.0)[:n])
    x *= 0.45 + 0.55 * np.clip(tear, 0.0, 1.6)
    h = noise(r, sec, 700.0, 4200.0, -3.0)[:n]
    x = x / np.sqrt(np.mean(x ** 2)) + h * 0.55
    env = np.clip(t / 0.05, 0.0, 1.0) ** 0.6 * np.clip((sec - t) / 0.32, 0.0, 1.0) ** 1.3
    return finish(np.tanh(x * 0.8) * env, -13.0, 1.2)


# ---------------------------------------------------------------- horns nobody needs (BODGE & DODGE sell them)

def reed(sec, f, formants, tilt=-3.0, top=7500.0, r=None, rough=0.0):
    """Something blown, or a throat: all the harmonics of the note `f` (Hz, one per sample), as loud as the `formants` [(Hz, width, gain), ...]
    (Hz may change over time) let them through; `tilt` dB per octave on top."""
    t = times(sec)
    f = np.broadcast_to(np.asarray(f, float), t.shape).copy()
    if r is not None:
        j = np.interp(t, np.linspace(0, sec, max(4, int(sec * 45))), r.standard_normal(max(4, int(sec * 45))))
        f *= 1.0 + 0.006 * j
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.zeros(len(t))
    k = 1
    while k * f.min() < top and k < 90:
        fk = k * f
        g = sum(a * np.exp(-((fk - c) / w) ** 2) for c, w, a in formants) + 0.04
        g = g * 10.0 ** (tilt * np.log2(k) / 20.0) * (fk < top)
        x += g * np.sin(k * ph + 1.7 * k * k)
        k += 1
    if rough > 0.0 and r is not None:
        x *= 1.0 + rough * noise(r, sec, 20.0, 160.0)[:len(x)]
    return x


def swell(sec, up=0.02, down=0.05):
    t = times(sec)
    return np.minimum(1.0, t / up) * np.minimum(1.0, (sec - t) / down)


def tune(notes, tone):
    """[(note as a MIDI number or None, seconds, how much of that it sounds), ...] played with `tone(Hz, seconds)`."""
    x = np.zeros(int((sum(n[1] for n in notes) + 0.3) * SR))
    at = 0.0
    for m, sec, k in notes:
        if m is not None:
            add(x, tone(440.0 * 2.0 ** ((m - 69) / 12.0), sec * k), at)
        at += sec
    return x


def trumpet(f, sec):
    t = times(sec)
    x = reed(sec, f * (1.0 + 0.012 * np.exp(-t / 0.02)), [(1200.0, 900.0, 1.0), (2600.0, 900.0, 0.5), (f, f * 0.6, 0.6)], -2.0)
    y = reed(sec, f * 1.006, [(1200.0, 900.0, 1.0), (2600.0, 900.0, 0.5), (f, f * 0.6, 0.6)], -2.0)
    return (x + y * 0.7) * swell(sec, 0.012, 0.03)


def ahooga(r):
    t = times(1.15)
    f = np.interp(t, [0.0, 0.10, 0.22, 0.36, 0.78, 0.92, 1.15], [150.0, 290.0, 300.0, 505.0, 520.0, 300.0, 170.0])
    x = reed(1.15, f, [(900.0, 500.0, 1.0), (1900.0, 700.0, 0.8), (3200.0, 900.0, 0.4)], -1.0, 8000.0, r, 0.16)
    e = np.interp(t, [0.0, 0.03, 0.18, 0.24, 0.32, 0.80, 0.98, 1.15], [0.0, 0.7, 0.75, 0.45, 1.0, 1.0, 0.5, 0.0])
    return finish(np.tanh(x * e * 1.6), -7.0)


def cucaracha(r):
    c, f, a, e, d = 72, 77, 81, 76, 74
    s, l = 0.125, 0.29
    p = [(c, s, 0.8), (c, s, 0.8), (c, s, 0.8), (f, l, 0.88), (a, l * 0.8, 0.85)]
    return finish(tune(p + p + [(f, l * 0.8, 0.85), (f, s, 0.8), (e, s, 0.8), (e, s, 0.8), (d, s, 0.8), (d, s, 0.8), (c, 0.5, 0.95)], trumpet), -8.0)


def haircut(r):
    q, h = 0.27, 0.135
    return finish(tune([(72, q, 0.8), (67, h, 0.75), (67, h, 0.75), (69, q, 0.85), (67, q, 0.85), (None, q, 0), (71, q, 0.8), (72, 0.42, 0.95)], trumpet), -8.0)


def moo(r):
    t = times(1.5)
    f = np.interp(t, [0.0, 0.25, 0.8, 1.2, 1.5], [118.0, 150.0, 158.0, 140.0, 104.0])
    f1 = np.interp(t, [0.0, 0.35, 0.6, 1.5], [230.0, 260.0, 470.0, 400.0])
    f2 = np.interp(t, [0.0, 0.35, 0.6, 1.5], [760.0, 700.0, 880.0, 760.0])
    x = reed(1.5, f, [(f1, 150.0, 1.0), (f2, 180.0, 0.5), (2300.0, 400.0, 0.05)], -1.0, 3600.0, r, 0.05)
    x += 0.05 * noise(r, 1.5, 300.0, 1600.0) * np.interp(t, [0.0, 0.5, 1.5], [0.2, 1.0, 0.5])
    return finish(x * np.interp(t, [0.0, 0.08, 0.4, 0.62, 1.1, 1.5], [0.0, 0.45, 0.55, 1.0, 0.85, 0.0]), -8.0)


def ghost(r):
    """Woooo. (It has been practising.)"""
    n = 2.1
    t = times(n)
    f = np.interp(t, [0.0, 0.35, 0.9, 1.5, n], [290.0, 455.0, 520.0, 400.0, 235.0]) * (1.0 + 0.028 * np.sin(2 * np.pi * 5.6 * t) * np.interp(t, [0.0, 0.5, n], [0.0, 1.0, 1.0]))
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(ph) + 0.22 * np.sin(2 * ph) + 0.08 * np.sin(3 * ph)
    x += noise(r, n, 500.0, 1600.0) * 0.10
    x *= np.interp(t, [0.0, 0.25, 1.3, n], [0.0, 1.0, 0.85, 0.0]) ** 1.3
    y = np.zeros(int((n + 0.6) * SR))
    for at, k in ((0.0, 1.0), (0.17, 0.35), (0.33, 0.18), (0.5, 0.09)):
        add(y, x, at, k)
    return finish(y, -9.0, 1.0)


def goat(r):
    t = times(1.0)
    wob = np.sin(2 * np.pi * 10.5 * t + 0.4 * np.sin(2 * np.pi * 2.0 * t))
    f = np.interp(t, [0.0, 0.08, 0.7, 1.0], [300.0, 372.0, 350.0, 290.0]) * (1.0 + 0.045 * wob)
    x = reed(1.0, f, [(760.0, 260.0, 1.0), (1750.0, 380.0, 0.8), (2900.0, 500.0, 0.4)], -1.5, 7000.0, r, 0.14)
    return finish(x * (0.62 + 0.38 * wob) * np.interp(t, [0.0, 0.03, 0.7, 1.0], [0.0, 1.0, 0.8, 0.0]), -8.0)


def quack(r):
    x = np.zeros(int(0.62 * SR))
    for at, k, sec in ((0.0, 1.0, 0.2), (0.27, 0.94, 0.26)):
        t = times(sec)
        f = np.interp(t, [0.0, 0.03, sec], [250.0 * k, 300.0 * k, 185.0 * k])
        y = reed(sec, f, [(1080.0, 260.0, 1.0), (2150.0, 420.0, 0.9), (3300.0, 500.0, 0.3)], -0.5, 6500.0, r, 0.22)
        add(x, np.tanh(y * 1.5) * np.interp(t, [0.0, 0.012, sec * 0.5, sec], [0.0, 1.0, 0.7, 0.0]), at)
    return finish(x, -8.0)


def baa(r):
    """A sheep: lower than a goat, and through the nose."""
    sec = r.uniform(0.95, 1.25)
    t = times(sec)
    p = r.uniform(0.92, 1.10)
    wob = np.sin(2 * np.pi * r.uniform(6.6, 8.0) * t + 0.5 * np.sin(2 * np.pi * 1.7 * t))
    f = np.interp(t, [0.0, 0.1, sec * 0.7, sec], [205.0 * p, 246.0 * p, 232.0 * p, 182.0 * p]) * (1.0 + 0.03 * wob)
    x = reed(sec, f, [(620.0, 170.0, 1.0), (1320.0, 260.0, 0.75), (2450.0, 420.0, 0.35)], -1.5, 5200.0, r, 0.10)
    return finish(x * (0.6 + 0.4 * wob) * np.interp(t, [0.0, 0.05, sec * 0.75, sec], [0.0, 1.0, 0.75, 0.0]), -9.0)


def oink(r):
    """Two or three grunts, breathed in."""
    x = np.zeros(int(0.95 * SR))
    at = 0.0
    for i in range(int(r.integers(2, 4))):
        sec = r.uniform(0.13, 0.24)
        t = times(sec)
        f = np.interp(t, [0.0, sec * 0.4, sec], [88.0, 118.0, 76.0]) * r.uniform(0.9, 1.15)
        rough = 0.55 + 0.45 * np.sign(np.sin(2 * np.pi * r.uniform(34.0, 44.0) * t))
        y = reed(sec, f, [(420.0, 160.0, 1.0), (980.0, 260.0, 0.8), (2100.0, 500.0, 0.35)], 0.0, 4600.0, r, 0.5) * rough
        y += noise(r, sec, 400.0, 2600.0)[:len(t)] * 0.35 * rough
        add(x, y * np.interp(t, [0.0, 0.02, sec * 0.6, sec], [0.0, 1.0, 0.8, 0.0]), at, r.uniform(0.7, 1.0))
        at += sec + r.uniform(0.03, 0.09)
    return finish(x[:int((at + 0.03) * SR)], -9.0, 1.4)


def neigh(r):
    """Starts at the top and shakes its way down."""
    sec = 1.55
    t = times(sec)
    shake = np.sin(2 * np.pi * np.cumsum(np.interp(t, [0.0, 0.5, sec], [13.0, 11.0, 7.5])) / SR)
    f = np.interp(t, [0.0, 0.12, 0.45, 1.1, sec], [640.0, 1010.0, 900.0, 520.0, 330.0]) * (1.0 + shake * np.interp(t, [0.0, 0.2, 0.6, sec], [0.0, 0.04, 0.11, 0.14]))
    x = reed(sec, f, [(1100.0, 340.0, 1.0), (2100.0, 520.0, 0.7), (3300.0, 700.0, 0.3)], -1.2, 7200.0, r, 0.16)
    x = x * (0.7 + 0.3 * shake) * np.interp(t, [0.0, 0.05, 0.9, sec], [0.0, 1.0, 0.8, 0.0])
    # and the lips after it
    y = np.zeros(int(2.1 * SR))
    add(y, x, 0.0)
    q = times(0.45)
    add(y, noise(r, 0.45, 150.0, 1500.0, -3.0)[:len(q)] * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 23.0 * q))) * np.interp(q, [0.0, 0.05, 0.45], [0.0, 1.0, 0.0]), 1.6, 0.6)
    return finish(y, -9.0)


def cluck(r):
    """Bok. Bok bok. Bu-KAWK, now and then."""
    x = np.zeros(int(1.5 * SR))
    at = 0.0
    n = int(r.integers(3, 6))
    big = r.random() < 0.5
    for i in range(n + (1 if big else 0)):
        last = big and i == n
        sec = 0.34 if last else r.uniform(0.05, 0.09)
        t = times(sec)
        top = 980.0 if last else r.uniform(430.0, 560.0)
        f = np.interp(t, [0.0, sec * 0.35, sec], [top * 0.62, top, top * (0.72 if last else 0.55)])
        y = reed(sec, f, [(900.0, 280.0, 1.0), (1900.0, 420.0, 0.8), (3100.0, 600.0, 0.4)], -0.8, 6500.0, r, 0.18)
        add(x, y * np.interp(t, [0.0, 0.008, sec * 0.5, sec], [0.0, 1.0, 0.7, 0.0]), at, 1.0 if last else r.uniform(0.5, 0.8))
        at += sec + r.uniform(0.06, 0.16)
    return finish(x[:int((at + 0.02) * SR)], -10.0)


def goose(r):
    """HONK. (It is a lovely morning.)"""
    x = np.zeros(int(0.75 * SR))
    at = 0.0
    for i in range(int(r.integers(1, 3))):
        sec = r.uniform(0.20, 0.30)
        t = times(sec)
        k = r.uniform(0.94, 1.06)
        f = np.where(t < sec * 0.42, 392.0 * k, 520.0 * k) * (1.0 - 0.10 * t / sec)
        f = np.convolve(np.concatenate((np.full(200, f[0]), f, np.full(200, f[-1]))), np.ones(401) / 401, "valid")[:len(t)]
        y = reed(sec, f, [(1150.0, 260.0, 1.0), (1900.0, 340.0, 0.8), (3000.0, 520.0, 0.35)], -0.4, 6500.0, r, 0.16)
        add(x, np.tanh(y * 1.6) * np.interp(t, [0.0, 0.015, sec * 0.7, sec], [0.0, 1.0, 0.85, 0.0]), at)
        at += sec + 0.07
    return finish(x[:int((at + 0.02) * SR)], -8.0)


def gull(r):
    """Whose chips are those?"""
    x = np.zeros(int(2.0 * SR))
    at = 0.0
    n = int(r.integers(2, 6))
    for i in range(n):
        sec = 0.42 if i == 0 else r.uniform(0.17, 0.25)
        t = times(sec)
        top = r.uniform(1350.0, 1500.0) * (1.0 - 0.05 * i)
        f = np.interp(t, [0.0, sec * 0.22, sec * 0.6, sec], [top * 0.66, top, top * 0.86, top * 0.60])
        y = reed(sec, f, [(1500.0, 420.0, 1.0), (2900.0, 600.0, 0.9), (4300.0, 800.0, 0.4)], -1.0, 9000.0, r, 0.10)
        add(x, y * np.interp(t, [0.0, 0.03, sec * 0.6, sec], [0.0, 1.0, 0.8, 0.0]), at, 1.0 - 0.1 * i)
        at += sec + r.uniform(0.03, 0.07)
    return finish(x[:int(min(2.0, at + 0.02) * SR)], -11.0)


def penguin(r):
    """A rusty hinge with feelings."""
    sec = r.uniform(0.55, 0.8)
    t = times(sec)
    beat = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * np.interp(t, [0.0, sec], [11.0, 16.0]) * t))
    f = np.interp(t, [0.0, 0.2, sec], [330.0, 420.0, 300.0]) * r.uniform(0.92, 1.1)
    x = reed(sec, f, [(900.0, 240.0, 1.0), (1700.0, 360.0, 0.9), (2700.0, 500.0, 0.4)], -0.6, 5600.0, r, 0.22)
    return finish(x * (0.35 + 0.65 * beat) * np.interp(t, [0.0, 0.03, sec * 0.8, sec], [0.0, 1.0, 0.8, 0.0]), -10.0)


def doorbell(r):
    x = np.zeros(int(1.9 * SR))
    for at, f, sec in ((0.0, 659.3, 1.0), (0.48, 523.3, 1.4)):
        add(x, ring(r, sec, [f, f * 2.01, f * 3.02, f * 4.17, f * 5.43], [0.55, 0.34, 0.2, 0.11, 0.07], [1.0, 0.42, 0.22, 0.12, 0.07], 0.0015), at)
        add(x, decay(noise(r, 0.05, 1500.0, 6000.0), 0.006), at, 0.12)
    return finish(x, -9.0)


def trombone(r):
    x = np.zeros(int(2.7 * SR))
    for i, (m, sec) in enumerate(((58, 0.40), (57, 0.40), (56, 0.40), (55, 1.30))):
        t = times(sec)
        f = 440.0 * 2.0 ** ((m - 69) / 12.0) * (1.0 - 0.035 * np.exp(-t / 0.05))
        if i == 3:
            f = f * (1.0 + 0.028 * np.sin(2 * np.pi * 5.6 * t) * np.minimum(1.0, t / 0.3)) * np.interp(t, [0.0, 0.8, 1.3], [1.0, 0.98, 0.9])
        wah = np.interp(t, [0.0, 0.09, 0.2, sec], [380.0, 1150.0, 900.0, 420.0]) if i < 3 else 700.0 + 360.0 * np.sin(2 * np.pi * 5.6 * t - 0.5)
        y = reed(sec, f, [(wah, 330.0, 1.0), (wah * 1.9, 420.0, 0.35), (260.0, 160.0, 0.5)], -1.5, 5000.0, r, 0.03)
        add(x, y * swell(sec, 0.03, 0.09 if i < 3 else 0.35), i * 0.43)
    return finish(x, -8.0)


SOUNDS = {   # name -> [maker, how many takes]
    "ahooga": [ahooga, 1], "cucaracha": [cucaracha, 1], "haircut": [haircut, 1], "moo": [moo, 1], "goat": [goat, 1], "ghost": [ghost, 1], "quack": [quack, 1], "doorbell": [doorbell, 1], "trombone": [trombone, 1],
    "baa": [baa, 3], "oink": [oink, 3], "neigh": [neigh, 2], "cluck": [cluck, 4], "goose": [goose, 3], "gull": [gull, 3], "penguin": [penguin, 3],
    "screech": [screech, 3],
    "beeper": [beeper, 1], "whistle": [whistle, 3],
    "hydraulic": [hydraulic, 1],
    "spray": [spray, 1],
    "siren": [siren, 1], "chimes": [chimes, 1], "burner": [burner, 1],
    "boom": [boom, 3], "fire": [fire, 1], "punch": [punch, 3], "woof": [woof, 3],
    "crash": [crash, 3], "crunch": [crunch, 4], "shatter": [shatter, 3], "clang": [clang, 3], "clink": [clink, 3],
    "thud": [thud, 4], "bonk": [bonk, 3], "step": [step, 5], "land": [land, 2], "door": [door, 2], "rattle": [rattle, 2], "rustle": [rustle, 3],
    "whoosh": [whoosh, 2], "honk": [honk, 1], "airhorn": [airhorn, 1], "drill": [drill, 1], "cash": [cash, 1],
    "win": [win, 1], "lose": [lose, 1], "meow": [meow, 1], "ambience": [ambience, 1],
}


if __name__ == "__main__":
    only = sys.argv[1:]
    for name, (make, takes) in SOUNDS.items():
        if only and name not in only:
            continue
        for k in range(takes):
            r = np.random.default_rng(sum(map(ord, name)) * 100 + k)
            save("%s_%d" % (name, k), make(r))
        print("made", name, takes)
