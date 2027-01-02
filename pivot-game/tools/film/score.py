"""What the pianist plays to "The Couch": an upright that nobody's tuned since the talkies came in. 118 beats of 0.4 s,
one stretch for each scene of make_film.py's PLAN. No samples: strings are added up out of their overtones.

    python3 score.py out.wav; ffmpeg -i out.wav -c:a libvorbis -q:a 3 -ar 32000 ../../godot/assets/audio/film.ogg
"""
import sys
import wave

import numpy as np

SR = 32000
BEAT = 0.4
BEATS = 118
N = int(SR * BEAT * BEATS)
out = np.zeros(N)
rng = np.random.default_rng(1895)
NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def note(s):
    """"F#5" -> its number."""
    k = NAMES[s[0]] + (1 if "#" in s else -1 if "b" in s[1:] else 0)
    return k + 12 * (int(s[-1]) + 1)


def string(m, dur, loud):
    f = 440.0 * 2 ** ((m - 69) / 12.0)
    n = int(SR * min(dur + 0.25, 4.0))
    t = np.arange(n) / SR
    v = np.zeros(n)
    wrong = rng.normal(0, 4.0)
    for cents in (-7.0 + wrong, 6.0 + wrong):       # (two strings to a note, not quite agreed)
        g = f * 2 ** (cents / 1200.0)
        for k in range(1, 15):
            p = g * k * np.sqrt(1 + 0.0006 * k * k)
            if p > SR * 0.42:
                break
            a = (1.0 / k ** 1.15) * (0.55 + 0.45 * abs(np.sin(k * 0.9))) * loud ** (0.25 * k ** 0.5)
            v += a * np.sin(2 * np.pi * p * t + rng.uniform(0, 6.28)) * np.exp(-t * (1.1 + 0.55 * k + f / 900.0))
    hit = rng.normal(0, 1, n) * np.exp(-t * 90.0)
    hit = np.convolve(hit, np.ones(9) / 9, "same")
    v = v * 0.32 + hit * 0.10
    v *= np.clip(t / 0.002, 0, 1) * np.clip((dur - t) / 0.12 + 1.0, 0, 1)
    return v * loud


def play(beat, m, dur=0.9, loud=0.7):
    """`m`: a number, a name, or several of them."""
    if isinstance(m, (list, tuple)):
        for x in m:
            play(beat, x, dur, loud)
        return
    if isinstance(m, str):
        m = note(m)
    v = string(m, dur * BEAT, loud * rng.uniform(0.9, 1.06))
    i = int((beat * BEAT + rng.uniform(0, 0.006)) * SR)
    for a in range(0, len(v), N):          # (what rings on past the end is heard at the beginning)
        j = np.arange(len(v)) + i
    np.add.at(out, j % N, v)


def tune(beat, s, up=0, loud=0.8):
    """"E5:1 r:.5 [C4 E4]:2": one after another."""
    for w in s.replace("[", " [").split(" "):
        if not w:
            continue
        n, d = w.split(":")
        d = float(d)
        if n != "r":
            play(beat, [note(x) + up for x in n.split("+")], d * 0.95, loud)
        beat += d
    return beat


CH = {"C": ("C2", "G2", "E3+G3+C4"), "G7": ("G2", "D2", "F3+G3+B3"), "F": ("F2", "C2", "F3+A3+C4"), "Am": ("A2", "E2", "E3+A3+C4"), "D7": ("D2", "A2", "F#3+A3+C4"), "E7": ("E2", "B2", "E3+G#3+D4"), "Dm": ("D2", "A2", "F3+A3+D4"), "C#o": ("C#2", "G2", "E3+G3+Bb3")}


def stride(beat, chords, up=0, loud=0.62):
    """Left hand: down there on one, up here on two; each chord two beats."""
    for i, c in enumerate(chords.split()):
        a, b, h = CH[c]
        lo = note(a if i % 2 == 0 or chords.split()[i - 1] != c else b) + up
        play(beat, [lo, lo - 12 if lo > 40 else lo], 0.8, loud)
        play(beat + 1, [note(x) + up for x in h.split("+")], 0.45, loud * 0.72)
        beat += 2


def shake(beat, m, beats, loud=0.4, grow=0.0, step=0.125):
    """Tremolo between two hands' worth of notes."""
    k = int(beats / step)
    for i in range(k):
        play(beat + i * step, m[i % len(m)], step * 1.6, loud * (1 + grow * i / k))


def slide(beat, a, b, beats, loud=0.5):
    """A thumb down the keys: the white ones."""
    white = [m for m in range(min(a, b), max(a, b) + 1) if m % 12 in (0, 2, 4, 5, 7, 9, 11)]
    if a > b:
        white.reverse()
    for i, m in enumerate(white):
        play(beat + beats * i / len(white), m, 0.4, loud)


def bang(beat, loud=1.0):
    """An elbow."""
    for m in (24, 25, 27, 30, 31, 36, 37, 42):
        play(beat, m, 2.2, loud * 0.75)


b = 0
# BODGE BROS. PRESENT
shake(b, [note("G2"), note("G3")], 2, 0.45, 0.6)
play(b + 2, ["C3", "G3", "C4", "E4", "G4", "C5"], 1.6, 0.9)
tune(b + 4, "G4:.5 A4:.5 B4:.5 C5:.5", loud=0.6)
b += 6
# THE COUCH, a drama
play(b, ["A1", "A2", "C4", "E4", "A4"], 2.8, 0.85)
tune(b, "A5:1.5 G#5:.5 A5:1", loud=0.7)
play(b + 3, ["E2", "E3", "D4", "G#4"], 1.8, 0.8)
tune(b + 3, "B5:1.5 G#5:.5", loud=0.7)
play(b + 5, ["A1", "A2", "C4", "E4", "A4"], 2.5, 0.9)
tune(b + 5, "A5:1 r:1 E5:.5 G5:.5", loud=0.6)
b += 8
# in they come with it
stride(b, "C G7 C")
tune(b, "E5:.5 C5:.25 D5:.25 E5:.5 G5:.5 F5:.5 D5:.25 E5:.25 F5:.5 A5:.5 G5:.5 E5:.5 C5:.5 G4:.5")
b += 6
# IT WAS SMALLER in the shop
play(b, ["D2", "A2", "F#3", "C4"], 1.8, 0.6)
tune(b, "F#5:.75 G5:.25 F#5:1", loud=0.7)
play(b + 2, ["G2", "D3", "F3", "B3"], 1.8, 0.6)
tune(b + 2, "F5:.75 E5:.25 D5:1 r:1 D5:.33 D#5:.33 E5:.34", loud=0.65)
b += 6
# bump, bump
slide(b, 60, 79, 0.9, 0.5)
bang(b + 1)
slide(b + 2, 62, 81, 0.9, 0.55)
bang(b + 3, 1.1)
b += 4
# PIVOT!
for i, u in enumerate((0, 1, 2)):
    play(b + i * 0.75, [note(x) + u for x in ("C3", "F#3", "A3", "C4", "F#4", "A4")], 0.4, 0.85)
play(b + 2.5, ["G2", "G3", "B3", "F4", "B4", "D5"], 1.3, 0.95)
b += 4
# this way, that way: half a note higher each time it doesn't fit
for u in range(4):
    stride(b, "C C#o", u, 0.6)
    if u % 2 == 0:
        tune(b, "G5:.25 E5:.25 C5:.25 E5:.25 G5:.5 A5:.5 G5:.25 E5:.25 C#5:.25 E5:.25 Bb5:1", u)
    else:
        tune(b, "C6:.25 G5:.25 E5:.25 G5:.25 C6:.5 G5:.5 Bb5:.25 G5:.25 E5:.25 C#5:.25 E5:.5 r:.5", u)
    b += 4
# MEANWHILE, upstairs
shake(b, [note("A2"), note("C3"), note("D#3"), note("F#3")], 4, 0.38, 0.4)
tune(b, "F#5:2 A5:2", loud=0.55)
shake(b + 4, [note("G#2"), note("B2"), note("D3"), note("F3")], 2, 0.45, 0.6)
tune(b + 4, "G#5:1 B5:1", loud=0.6)
b += 6
# down it comes
shake(b, [note("B4"), note("C5"), note("D#5"), note("F#5")], 2.1, 0.42, 0.5)
slide(b + 2.2, 88, 40, 1.55, 0.6)
bang(b + 3.82, 1.25)
play(b + 5.4, "C7", 0.5, 0.5)
b += 6
# SHE MEANT WELL
for i, (l, r) in enumerate((("C2+Eb3+G3", "Eb5"), ("G1+D3+F3", "D5"), ("C2+C3+Eb3", "C5"))):
    play(b + i * 2, l.split("+"), 1.9, 0.55)
    play(b + i * 2, [r, r[:-1] + "4"], 1.4, 0.7)
    play(b + i * 2 + 1.5, note(r) - 1, 0.45, 0.45)
b += 6
# a break
for i, c in enumerate((("F2", "A3+C4+F4"), ("C2", "G3+C4+E4"))):
    play(b + i * 3, c[0], 2.8, 0.5)
    for k in (1, 2):
        play(b + i * 3 + k, c[1].split("+"), 0.6, 0.34)
tune(b, "A5:1.5 G5:.5 F5:1 E5:1 G5:1 C6:1", loud=0.55)
b += 6
# the wall
for i in range(11):
    m = 74 - i * 3
    play(b + 2.6 * (i / 11.0) ** 0.85, [m, m - 12, m - 6], 0.4, 0.5 + 0.03 * i)
bang(b + 2.67, 1.4)
b += 4
# nobody says anything; then one note
play(b + 3.0, "E6", 0.3, 0.5)
play(b + 3.5, "C6", 0.3, 0.45)
play(b + 4.6, ["G2", "G3"], 0.5, 0.6)
b += 6
# IT FITS NOW
for i, c in enumerate(("F2+F3+A3+C4+F4+A4", "G2+G3+B3+D4+F4+B4", "C2+G2+E3+G3+C4+E4+C5")):
    play(b + i * 1.5, c.split("+"), 1.4 if i < 2 else 2.8, 0.75 + 0.06 * i)
tune(b, "A5:.75 C6:.75 B5:.5 D6:1 C6:2", loud=0.75)
b += 6
# and in
stride(b, "C F G7")
tune(b, "C5:.25 E5:.25 G5:.5 C6:.5 G5:.5 A5:.25 C6:.25 A5:.5 F5:.5 A5:.5 B5:.25 A5:.25 G5:.25 F5:.25 D5:.5 B4:.5")
b += 6
# THE END
stride(b, "C C#o")
tune(b, "E6:.5 D6:.25 C6:.25 G5:1 G5:.5 F#5:.5 G5:1", loud=0.8)
play(b + 4, ["D2", "D3", "F3", "A3", "D5", "F5"], 0.8, 0.75)
play(b + 5, ["G1", "G2", "F3", "B3", "D5", "G5"], 0.8, 0.8)
play(b + 6, ["C2", "C3", "G3", "C4", "E4", "G4", "C5", "E5", "C6"], 2.6, 0.95)
b += 8
# NEXT WEEK: the piano
shake(b, [note("G2"), note("B2"), note("D3"), note("F3")], 3, 0.4, 1.0)
play(b + 3, ["Ab1", "Ab2", "C4", "Eb4", "Gb4"], 0.7, 0.9)
play(b + 4, ["G1", "G2", "B3", "D4", "F4"], 1.6, 0.95)
b += 6
# KINDLY DON'T PARK in the screen: shave and a haircut
for t, n in ((0, "C5"), (1, "G4"), (1.5, "G4"), (2, "A4"), (3, "G4"), (5, "B4"), (6, "C5")):
    play(b + t, [n, note(n) + 12, note(n) - 12], 0.6, 0.8)
    if t in (0, 2, 5, 6):
        play(b + t, {0: ["C2", "E3", "G3"], 2: ["F2", "A3", "C4"], 5: ["G2", "F3", "G3"], 6: ["C2", "C3", "E3", "G3"]}[t], 0.7, 0.6)
b += 8
assert b == BEATS, b

# the room it's played in, and the tin it comes out of
room = np.zeros(N)
for d, g in ((0.023, 0.28), (0.037, 0.2), (0.059, 0.15), (0.083, 0.1)):
    room += np.roll(out, int(d * SR)) * g
x = out + room
F = np.fft.rfft(x)
f = np.fft.rfftfreq(N, 1 / SR)
F *= 1.0 / (1.0 + (110.0 / np.maximum(f, 1.0)) ** 4) / (1.0 + (f / 7200.0) ** 4) * (1.0 + 0.7 * np.exp(-((f - 1700.0) / 900.0) ** 2))
x = np.fft.irfft(F, N)
x /= np.percentile(np.abs(x), 99.7)
x = np.tanh(x * 0.9) * 0.82
with wave.open(sys.argv[1], "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())
print("%.2f s, rms %.3f" % (N / SR, np.sqrt(np.mean(x ** 2))))
