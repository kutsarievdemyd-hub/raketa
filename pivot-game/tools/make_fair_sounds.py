"""What a fair sounds like: rubber hitting rubber (boing), the bell on top of the striker (bell), and the motor of a
bumper car at a handful of speeds (engine/hum_<n>.wav, loops).

    python3 pivot-game/tools/make_fair_sounds.py
"""
import os
import wave

import numpy as np

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot", "assets", "audio")


def save(name, x, rate):
    x = np.clip(x, -1, 1)
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes((x * 32000).astype("<i2").tobytes())


def low(x, k):
    """A soft low-pass: the mean of the last few (done twice)."""
    c = np.ones(k) / k
    return np.convolve(np.convolve(x, c, "same"), c, "same")


def boing(seed):
    r = np.random.default_rng(seed)
    n, rate = int(44100 * 0.62), 44100
    t = np.arange(n) / rate
    f0 = r.uniform(92, 118)
    # the push itself: deep and short
    f = f0 * (0.55 + 0.75 * np.exp(-t * 26))
    x = 0.85 * np.sin(2 * np.pi * np.cumsum(f) / rate) * np.exp(-t * 13)
    # what it's bolted to goes on wobbling
    wob = 1 + 0.16 * np.sin(2 * np.pi * r.uniform(15, 19) * t) * np.exp(-t * 4)
    f = f0 * r.uniform(2.3, 2.8) * wob * (1 - 0.18 * t / t[-1])
    ph = 2 * np.pi * np.cumsum(f) / rate
    x += 0.34 * (np.sin(ph) + 0.35 * np.sin(2.01 * ph) + 0.18 * np.sin(3.02 * ph)) * np.exp(-t * 7.5) * (1 - np.exp(-t * 90))
    # rubber
    x += 0.5 * low(r.normal(0, 1, n), 24) * 3 * np.exp(-t * 55)
    x *= np.minimum(1, (t[-1] - t) / 0.05)
    save("sfx/boing_%d.wav" % seed, x / np.abs(x).max() * 0.9, rate)


def bell():
    n, rate = int(44100 * 2.2), 44100
    t = np.arange(n) / rate
    x = np.zeros(n)
    for k, a, d in ((1, 1.0, 1.7), (2.004, 0.6, 2.2), (2.42, 0.5, 2.9), (3.01, 0.42, 3.6), (4.17, 0.3, 5.0), (5.43, 0.25, 6.5), (6.8, 0.18, 9.0)):
        x += a * np.sin(2 * np.pi * 742 * k * t + k) * np.exp(-t * d)
    x += 0.5 * low(np.random.default_rng(3).normal(0, 1, n), 3) * np.exp(-t * 160)
    x *= np.minimum(1, (t[-1] - t) / 0.2)
    save("sfx/bell_0.wav", x / np.abs(x).max() * 0.85, rate)


def glug():
    """Going under: a rush of bubbles, big ones first, then fewer and smaller."""
    r = np.random.default_rng(11)
    n, rate = int(44100 * 2.6), 44100
    t = np.arange(n) / rate
    x = low(r.normal(0, 1, n), 60) * 5.0 * np.exp(-t * 3.2) * (1 - np.exp(-t * 60))
    at = 0.02
    while at < 2.35:
        m = int(rate * r.uniform(0.05, 0.16))
        k = np.arange(m) / rate
        f0 = r.uniform(150, 420) * (1 + 0.5 * at)
        f = f0 * (1 + r.uniform(0.5, 1.6) * k / k[-1])          # (a bubble's note goes up as it comes off)
        b = np.sin(2 * np.pi * np.cumsum(f) / rate) * np.exp(-k * r.uniform(18, 40)) * np.minimum(1, k / 0.004)
        i = int(at * rate)
        b = b[:n - i]
        x[i:i + len(b)] += b * r.uniform(0.3, 1.0) * np.exp(-at * 0.75)
        at += r.exponential(0.022 + 0.05 * at)
    x *= np.minimum(1, (t[-1] - t) / 0.3)
    save("sfx/glug_0.wav", x / np.abs(x).max() * 0.85, rate)


def hum(rpm):
    """An electric motor that's seen a lot of children: a whole number of turns, so that it loops."""
    rate = 22050
    base = rpm * 0.62                      # Hz
    turns = round(base * 1.6)
    n = int(round(turns / base * rate))
    t = np.arange(n) / n * turns           # in turns
    r = np.random.default_rng(rpm)
    x = np.zeros(n)
    for k, a in ((1, 0.8), (2, 0.55), (3, 0.30), (4, 0.18), (6, 0.24), (9, 0.10), (12, 0.12), (18, 0.05)):
        if k * base < rate * 0.42:
            x += a * np.sin(2 * np.pi * k * t + r.uniform(0, 6.28)) * (1 + 0.25 * np.sin(2 * np.pi * np.round(turns / 14) * np.arange(n) / n + k))
    # the brush along the ceiling
    f = np.fft.rfft(r.normal(0, 1, n))
    fr = np.fft.rfftfreq(n, 1 / rate)
    f *= np.exp(-((fr - 3600) / 1500.0) ** 2)
    fizz = np.fft.irfft(f, n)
    fizz *= 0.10 / np.abs(fizz).std() * (0.6 + 0.4 * np.sin(2 * np.pi * np.round(turns / 5) * np.arange(n) / n))
    x = x / np.abs(x).max() * 0.55 + fizz
    save("engine/hum_%d.wav" % rpm, x / np.abs(x).max() * 0.75, rate)


def paddle(seed):
    """An arm through the water: a swish with a few small bubbles in it."""
    r = np.random.default_rng(300 + seed)
    n, rate = int(44100 * 0.62), 44100
    t = np.arange(n) / rate
    noise = r.normal(0, 1, n)
    x = (low(noise, 1900) - low(noise, 320)) * np.sin(np.pi * np.minimum(1, t / 0.50)) ** 2 * (0.7 + 0.3 * np.sin(2 * np.pi * (7 + seed) * t)) * 1.5
    at = 0.06
    while at < 0.42:
        m = int(rate * r.uniform(0.02, 0.06))
        k = np.arange(m) / rate
        f = r.uniform(420, 1100) * (1 + r.uniform(0.4, 1.1) * k / k[-1])
        b = np.sin(2 * np.pi * np.cumsum(f) / rate) * np.exp(-k * 60) * np.minimum(1, k / 0.002)
        i = int(at * rate)
        b = b[:n - i]
        x[i:i + len(b)] += b * r.uniform(0.05, 0.22)
        at += r.exponential(0.035)
    x *= np.minimum(1, (t[-1] - t) / 0.08)
    save("sfx/paddle_%d.wav" % seed, x / np.abs(x).max() * 0.7, rate)


if __name__ == "__main__" and "paddle" in __import__("sys").argv:
    for q in range(4):
        paddle(q)
    raise SystemExit

for s in range(3):
    boing(s)
bell()
glug()
for q in (60, 95, 150, 220):
    hum(q)
