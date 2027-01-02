"""Lobby music: a loopable bit of easy-listening "elevator music" (the elevator is broken,
so this is the closest anyone gets to riding it). Electric piano chords, walking bass,
brushed hats and a vibraphone tune. Procedural, no samples.

    python3 tools/lobby_music.py out.wav
"""
import sys
import wave

import numpy as np

SR = 44100
BPM = 96.0
BEAT = 60.0 / BPM
BARS = 16
N = int(SR * BEAT * 4 * BARS)
rng = np.random.default_rng(3)


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12.0)


def adsr(n, a=0.01, d=0.3, s=0.5, r=0.2):
    t = np.arange(n) / SR
    dur = n / SR
    e = np.where(t < a, t / a, s + (1 - s) * np.exp(-(t - a) / d))
    rel = np.clip((dur - t) / r, 0, 1)
    return e * rel


def epiano(f, n):
    """Rhodes-ish: sine with a bell partial that fades fast, slight tremolo."""
    t = np.arange(n) / SR
    tone = np.sin(2 * np.pi * f * t) + 0.25 * np.sin(2 * np.pi * f * 2 * t) * np.exp(-t * 3)
    tone += 0.18 * np.sin(2 * np.pi * f * 7.02 * t) * np.exp(-t * 12)
    trem = 1.0 + 0.12 * np.sin(2 * np.pi * 4.5 * t)
    return tone * trem * adsr(n, 0.004, 0.9, 0.35, 0.25)


def vibes(f, n):
    t = np.arange(n) / SR
    tone = np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * f * 4.0 * t) * np.exp(-t * 6)
    vib = 1.0 + 0.35 * np.sin(2 * np.pi * 5.5 * t)
    return tone * vib * np.exp(-t * 1.6) * np.clip(t / 0.003, 0, 1)


def bass(f, n):
    t = np.arange(n) / SR
    tone = np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * f * 2 * t)
    return np.tanh(tone * 1.4) * adsr(n, 0.005, 0.25, 0.55, 0.06)


def hat(n):
    t = np.arange(n) / SR
    noise = rng.uniform(-1, 1, n)
    noise = noise - np.concatenate([[0], noise[:-1]]) * 0.9  # crude high-pass
    return noise * np.exp(-t * 38)


def brush(n):
    t = np.arange(n) / SR
    return rng.uniform(-1, 1, n) * np.exp(-t * 9) * 0.5


L = np.zeros(N)
R = np.zeros(N)


def add(sig, start_beat, pan=0.0, gain=1.0):
    i = int(start_beat * BEAT * SR)
    if i >= N:
        return
    sig = sig[: N - i] * gain
    L[i:i + len(sig)] += sig * (1 - max(0, pan))
    R[i:i + len(sig)] += sig * (1 + min(0, pan))


# ii - V - I - vi in F, then a turnaround, as 7th / 9th chords (midi notes)
CHORDS = [
    ([55, 58, 62, 65], 43), ([53, 57, 60, 64], 48), ([53, 57, 60, 64, 67], 41), ([50, 53, 57, 60], 50),
    ([55, 58, 62, 65], 43), ([53, 57, 60, 64], 48), ([52, 55, 58, 62], 45), ([53, 57, 60, 64, 67], 41),
]
# melody per bar: (beat offset, midi, beats)
MEL = [
    [(0, 74, 1.5), (1.5, 72, 0.5), (2, 70, 1), (3, 69, 1)],
    [(0, 72, 2), (2.5, 69, 0.5), (3, 67, 1)],
    [(0, 69, 1), (1, 72, 1), (2, 77, 2)],
    [(0.5, 76, 0.5), (1, 74, 1), (2, 72, 2)],
    [(0, 70, 1.5), (1.5, 72, 0.5), (2, 74, 1), (3, 77, 1)],
    [(0, 76, 3), (3, 72, 1)],
    [(0, 74, 1), (1, 70, 1), (2, 67, 1), (3, 70, 1)],
    [(0, 69, 4)],
]

for bar in range(BARS):
    chord, root = CHORDS[bar % 8]
    b0 = bar * 4
    # comping: on 1 and the "and" of 2, swung
    for beat, length in [(0, 1.4), (1.66, 1.2), (3.0, 0.9)]:
        for k, m in enumerate(chord):
            add(epiano(hz(m), int(length * BEAT * SR)), b0 + beat + k * 0.012, pan=-0.25 + k * 0.12, gain=0.11)
    # walking bass
    walk = [root, root + 7, root + 12 if bar % 2 else root + 4, root + 5]
    for i, m in enumerate(walk):
        add(bass(hz(m), int(0.95 * BEAT * SR)), b0 + i, gain=0.32)
    # brushes + swung hats
    for i in range(4):
        add(brush(int(0.4 * SR)), b0 + i, pan=0.3, gain=0.05)
        add(hat(int(0.12 * SR)), b0 + i + 0.66, pan=0.4, gain=0.05)
    # tune comes in after the intro bars
    if bar >= 2:
        for off, m, ln in MEL[bar % 8]:
            add(vibes(hz(m), int((ln + 0.6) * BEAT * SR)), b0 + off, pan=0.2, gain=0.16)

# a little room: short stereo slapback
d = int(0.11 * SR)
L[d:] += R[:-d] * 0.18
R[d:] += L[:-d] * 0.18
mix = np.stack([L, R], 1)
mix /= max(1e-6, np.abs(mix).max()) / 0.85
out = sys.argv[1] if len(sys.argv) > 1 else "lobby.wav"
with wave.open(out, "wb") as w:
    w.setnchannels(2)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes((mix * 32767).astype(np.int16).tobytes())
print("LOBBY", out, round(N / SR, 1), "s")
