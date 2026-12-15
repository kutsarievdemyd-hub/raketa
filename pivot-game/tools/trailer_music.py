"""Writes a short bouncy trailer tune (procedural, no samples) to a 44.1 kHz stereo WAV.

Usage: python3 trailer_music.py out.wav [seconds]
"""
import sys
import wave

import numpy as np

SR = 44100
BPM = 124.0
BEAT = 60.0 / BPM


def env(n, attack=0.005, decay=0.2):
    t = np.arange(n) / SR
    a = np.clip(t / attack, 0, 1)
    return a * np.exp(-t / decay)


def note_freq(semi):  # semitones from A4
    return 440.0 * 2 ** (semi / 12.0)


def square(f, n, duty=0.5):
    t = np.arange(n) / SR
    return np.where((t * f) % 1.0 < duty, 1.0, -1.0)


def tri(f, n):
    t = np.arange(n) / SR
    return 2.0 * np.abs(2.0 * ((t * f) % 1.0) - 1.0) - 1.0


def lowpass(x, k):
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += k * (x[i] - acc)
        y[i] = acc
    return y


def main():
    out = sys.argv[1]
    secs = float(sys.argv[2]) if len(sys.argv) > 2 else 56.0
    n = int(secs * SR)
    L = np.zeros(n)
    R = np.zeros(n)
    rng = np.random.default_rng(3)

    def add(sig, start, pan=0.0, gain=1.0):
        i = int(start * SR)
        if i >= n:
            return
        sig = sig[: n - i] * gain
        L[i:i + len(sig)] += sig * (1.0 - max(0.0, pan))
        R[i:i + len(sig)] += sig * (1.0 + min(0.0, pan))

    # C - A minor - F - G, two bars each chord... one bar each, 4 beats
    roots = [-21, -24, -28, -26]  # C3, A2, F2, G2 relative to A4
    chords = [[3, 7, 10], [0, 3, 7], [-4, 0, 3], [-2, 2, 5]]  # C, Am, F, G (semitones from A4)
    lead_riff = [15, 12, 10, 12, 15, 17, 15, 12, 10, 7, 10, 12, 10, 7, 5, 7]  # 8ths, pentatonic-ish
    bar = BEAT * 4
    nbars = int(secs / bar) + 1
    intro_bars = 2  # just drums + bass while the first title card is up
    for b in range(nbars):
        t0 = b * bar
        ci = b % 4
        last = t0 + bar > secs - 3.5
        # drums
        for beat in range(4):
            tb = t0 + beat * BEAT
            kn = int(0.25 * SR)
            t = np.arange(kn) / SR
            kick = np.sin(2 * np.pi * (50 + 90 * np.exp(-t * 30)) * t) * env(kn, 0.001, 0.12)
            add(kick, tb, 0.0, 0.9)
            if beat in (1, 3):
                sn = int(0.2 * SR)
                snare = (rng.uniform(-1, 1, sn) * 0.7 + np.sin(2 * np.pi * 190 * np.arange(sn) / SR) * 0.3) * env(sn, 0.001, 0.07)
                add(snare, tb, 0.0, 0.45)
            for h in range(2):
                hn = int(0.05 * SR)
                hat = np.diff(rng.uniform(-1, 1, hn + 1)) * env(hn, 0.001, 0.015)
                add(hat, tb + h * BEAT / 2, 0.3, 0.25)
        # bouncy bass: root on beats, octave on the offbeats
        for e in range(8):
            f = note_freq(roots[ci] + (12 if e % 2 else 0))
            bn = int(BEAT / 2 * SR * 0.9)
            bass = lowpass(square(f, bn, 0.3), 0.08) * env(bn, 0.003, 0.18)
            add(bass, t0 + e * BEAT / 2, 0.0, 0.55)
        if b < intro_bars:
            continue
        # chord stabs on the offbeats (that "comedy ska" feel)
        for beat in range(4):
            cn = int(0.12 * SR)
            st = sum(tri(note_freq(s), cn) for s in chords[ci]) / 3.0 * env(cn, 0.002, 0.06)
            add(st, t0 + beat * BEAT + BEAT / 2, -0.35, 0.35)
        # lead plays the riff every other bar pair
        if (b // 2) % 2 == 1 and not last:
            for k, s in enumerate(lead_riff[(b % 2) * 8:(b % 2) * 8 + 8]):
                ln = int(BEAT / 2 * SR * 0.85)
                ld = (square(note_freq(s), ln, 0.25) * 0.6 + tri(note_freq(s + 12), ln) * 0.4) * env(ln, 0.004, 0.16)
                add(ld, t0 + k * BEAT / 2, 0.35, 0.22)
    # a big final chord for the logo
    fn = int(3.2 * SR)
    final = sum(square(note_freq(s), fn, 0.4) * 0.3 + tri(note_freq(s - 12), fn) for s in [3, 7, 10, 15]) / 4.0
    final = lowpass(final, 0.15) * env(fn, 0.01, 1.2)
    add(final, secs - 3.4, 0.0, 0.6)
    mix = np.stack([L, R], axis=1)
    mix /= max(1e-6, np.abs(mix).max()) / 0.85
    data = (mix * 32767).astype(np.int16)
    with wave.open(out, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


if __name__ == "__main__":
    main()
