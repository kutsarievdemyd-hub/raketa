"""Writes the trailer / TikTok music: a bouncy cartoon "moving day" tune (tuba, pizzicato,
xylophone, clarinet, piano, brass, drums), composed here note by note as MIDI and played
through a General MIDI soundfont with FluidSynth.

    python3 compose_music.py PLAN.json OUT.wav [--mid OUT.mid]

PLAN.json describes one piece:
    {"bpm": 121, "key": "F", "length": 51.3, "seed": 7, "tune": "a",
     "cues": [{"t": 0, "part": "intro"}, {"t": 10.6, "part": "groove"}, ...]}
"band" (optional) swaps voices for other GM programs, e.g. {"clar": 114, "xylo": 12}: steel
drums and marimba for the islands.
Each cue starts a part at a time in seconds (snapped to the nearest beat). Parts:
    intro    pizzicato + xylophone, light shaker
    verse    bass and drums come in, melody on xylophone
    groove   the full band, main tune on clarinet + xylophone
    groove2  the same with brass stabs and a busier beat
    build    a snare roll and rising strings
    stop     silence (let the crash speak)
    tada     a sarcastic "ta-da!" from the brass
    lite     a quiet bouncy bit (pizzicato, glockenspiel)
    sting    the logo hit: the whole band on one big chord, ringing out
Needs: python3, mido (pip), fluidsynth + a GM soundfont (apt: fluidsynth fluid-soundfont-gm).
"""
import json
import os
import random
import subprocess
import sys

import mido

SF2 = os.environ.get("SF2", "/usr/share/sounds/sf2/FluidR3_GM.sf2")
TPB = 480  # ticks per beat
STEP = TPB // 4  # one 16th

KEYS = {"F": 53, "G": 55, "Bb": 58, "C": 48, "D": 50, "Eb": 51}
# channels / GM programs
CH = {"pizz": (0, 45), "xylo": (1, 13), "clar": (2, 71), "bass": (3, 32), "tuba": (4, 58),
      "piano": (5, 0), "brass": (6, 61), "strings": (7, 48), "glock": (8, 9), "drums": (9, 0),
      "gtr": (10, 25), "timp": (11, 47), "bone": (12, 57)}
VOL = {"pizz": 92, "xylo": 100, "clar": 86, "bass": 104, "tuba": 70, "piano": 70, "brass": 96,
       "strings": 74, "glock": 78, "drums": 108, "gtr": 66, "timp": 96, "bone": 92}
PAN = {"pizz": 44, "xylo": 76, "clar": 52, "bass": 64, "tuba": 60, "piano": 84, "brass": 64,
       "strings": 56, "glock": 88, "drums": 64, "gtr": 36, "timp": 64, "bone": 70}

# drums (GM)
KICK, SNARE, CLAP, HAT, OHAT, CRASH, RIDE, SHAKER, TAMB, TOM_L, TOM_M, TOM_H = 36, 38, 39, 42, 46, 49, 51, 70, 54, 45, 47, 50

# degrees of the major scale, in semitones
SCALE = [0, 2, 4, 5, 7, 9, 11]
# I vi IV V | I vi ii V  (root degree, quality)
PROG_A = [(0, "M"), (5, "m"), (3, "M"), (4, "M")]
PROG_B = [(3, "M"), (4, "M"), (2, "m"), (5, "m"), (1, "m"), (4, "M"), (0, "M"), (4, "M")]


def chord(root_deg, qual, key):
    r = key + SCALE[root_deg % 7] + 12 * (root_deg // 7)
    third = 3 if qual == "m" else 4
    return [r, r + third, r + 7]


# The tunes: (step, length in 16ths, scale degree from the key's tonic an octave up; None = rest)
# "a": four bars over PROG_A, cheeky and bouncy
TUNE_A = [
    [(0, 2, 4), (2, 2, 2), (4, 2, 4), (6, 4, 7), (10, 2, 6), (12, 2, 7), (14, 2, 8)],
    [(0, 3, 9), (3, 1, 8), (4, 2, 7), (6, 4, 5), (12, 2, 7), (14, 2, 6)],
    [(0, 2, 5), (2, 2, 3), (4, 2, 5), (6, 4, 7), (10, 2, 5), (12, 2, 7), (14, 2, 8)],
    [(0, 4, 6), (4, 2, 8), (6, 4, 4), (12, 2, 6), (14, 2, 8)],
]
TUNE_A_END = [(0, 4, 7), (4, 2, 4), (6, 2, 2), (8, 6, 0)]
# "b": a busier, sneakier one (for the career montage)
TUNE_B = [
    [(0, 1, 4), (2, 1, 4), (3, 1, 5), (4, 2, 6), (6, 2, 4), (8, 2, 7), (10, 2, 6), (12, 4, 4)],
    [(0, 1, 5), (2, 1, 5), (3, 1, 6), (4, 2, 7), (6, 2, 5), (8, 2, 9), (10, 2, 8), (12, 4, 7)],
    [(0, 2, 8), (2, 2, 7), (4, 2, 6), (6, 2, 5), (8, 2, 6), (10, 2, 7), (12, 4, 8)],
    [(0, 2, 6), (2, 2, 5), (4, 2, 4), (6, 2, 2), (8, 4, 4), (12, 2, 5), (14, 2, 6)],
]
TUNE_B_END = [(0, 2, 7), (2, 2, 6), (4, 2, 5), (6, 2, 4), (8, 6, 7)]


def deg_pitch(deg, key, octave=1):
    return key + 12 * octave + SCALE[deg % 7] + 12 * (deg // 7)


class Song:
    def __init__(self, bpm, key, seed):
        self.bpm = bpm
        self.key = KEYS.get(key, 53)
        self.rng = random.Random(seed)
        self.notes = []  # (tick, channel_name, pitch, vel, dur_ticks)
        self.band = {}   # voice -> another GM program (the plan's "band")
        self.ctrl = []   # (tick, channel_name, cc, value)

    def n(self, beat, name, pitch, vel, dur_beats, jitter=True):
        t = int(round(beat * TPB))
        if jitter and name != "drums":
            t += self.rng.randint(-6, 6)
        v = max(1, min(127, int(vel + (self.rng.randint(-7, 7) if jitter else 0))))
        self.notes.append((max(0, t), name, int(pitch), v, max(10, int(dur_beats * TPB))))

    def cc(self, beat, name, cc, value):
        self.ctrl.append((int(round(beat * TPB)), name, cc, int(value)))

    # ---------------------------------------------------------------- parts (one bar each)

    def bar(self, part, b, bar_no, prog, tune, tune_end, last, first, nxt):
        """Writes one bar of `part` starting at beat `b`."""
        k = self.key
        deg, qual = prog[bar_no % len(prog)]
        if part in ("tada", "sting"):
            deg, qual = 0, "M"  # always home
        ch = chord(deg, qual, k)
        root = ch[0]
        if part == "stop":
            return
        if part == "intro":
            # pizzicato arpeggio in 8ths, xylophone answering, shaker
            arp = [ch[0] + 12, ch[1] + 12, ch[2] + 12, ch[1] + 12, ch[0] + 24, ch[2] + 12, ch[1] + 12, ch[2] + 12]
            for i, p in enumerate(arp):
                self.n(b + i * 0.5, "pizz", p, 78 + (10 if i % 2 == 0 else 0), 0.4)
            if bar_no % 2 == 1:
                for s, ln, d in tune[bar_no % len(tune)][:4]:
                    self.n(b + s / 4, "glock", deg_pitch(d, k, 2), 70, ln / 4 * 0.9)
            for i in range(8):
                self.n(b + i * 0.5, "drums", SHAKER, 50 + (18 if i % 2 else 0), 0.25)
            if bar_no % 4 == 3:
                self.n(b + 3.5, "drums", SNARE, 60, 0.25)
                self.n(b + 3.75, "drums", SNARE, 72, 0.25)
            return
        if part == "lite":
            for i, p in enumerate([ch[0] + 12, ch[2] + 12, ch[1] + 12, ch[2] + 12]):
                self.n(b + i, "pizz", p, 74, 0.5)
            self.n(b, "bass", root - 12, 86, 0.9)
            self.n(b + 2, "bass", root - 5, 80, 0.9)
            for s, ln, d in tune[bar_no % len(tune)]:
                self.n(b + s / 4, "glock", deg_pitch(d, k, 2), 62, ln / 4 * 0.9)
            for i in range(4):
                self.n(b + i + 0.5, "drums", SHAKER, 58, 0.25)
            return
        if part == "tada":
            # ta... DAA! (brass, timpani, a cymbal), then a little hold
            top = [ch[0] + 12, ch[1] + 12, ch[2] + 12, ch[0] + 24]
            for p in top:
                self.n(b, "brass", p, 96, 0.3)
                self.n(b + 0.5, "brass", p, 112, 2.6)
            self.n(b + 0.5, "timp", root - 12, 110, 1.0)
            self.n(b + 0.5, "drums", CRASH, 110, 1.0)
            self.n(b + 0.5, "drums", KICK, 120, 0.5)
            self.n(b + 0.5, "bass", root - 12, 110, 2.5)
            self.n(b + 0.5, "tuba", root - 12, 100, 2.5)
            for i, d in enumerate([0, 2, 4, 7]):
                self.n(b + 0.5 + i * 0.125, "glock", deg_pitch(d, k, 2), 80, 0.5)
            return
        if part == "sting":
            # the logo: one big chord from everyone, a timpani roll into it, ringing out
            if first:
                for i in range(8):
                    self.n(b - 1 + i * 0.125, "timp", root - 12, 70 + i * 6, 0.15)
                v = 118
                big = [root - 24, root - 12, ch[0], ch[1], ch[2], ch[0] + 12, ch[1] + 12, ch[2] + 12]
                for p in big[2:]:
                    self.n(b, "brass", p, v, 3.6)
                    self.n(b, "strings", p + 12, 100, 3.8)
                self.n(b, "bass", big[0] + 12, 120, 3.5)
                self.n(b, "tuba", big[1], 110, 3.0)
                self.n(b, "drums", CRASH, 124, 2.0)
                self.n(b, "drums", KICK, 124, 0.5)
                self.n(b, "timp", root - 12, 124, 2.0)
                for i, d in enumerate([0, 2, 4, 7, 9, 11, 14]):
                    self.n(b + 0.25 + i * 0.125, "glock", deg_pitch(d, k, 2), 84 - i * 4, 0.6)
                    self.n(b + 0.25 + i * 0.125, "xylo", deg_pitch(d, k, 2), 70 - i * 4, 0.4)
                self.n(b + 3.0, "pizz", ch[0] + 12, 70, 0.3)
                self.n(b + 3.5, "pizz", ch[0] + 24, 84, 0.3)
            return
        if part == "build":
            # snare roll getting busier and louder, strings climbing, toms at the end
            for i in range(16):
                vel = 56 + int(60 * ((bar_no % 2) * 16 + i) / 32.0)
                self.n(b + i * 0.25, "drums", SNARE, vel, 0.2)
                if i >= 8:
                    self.n(b + i * 0.25 + 0.125, "drums", SNARE, vel - 10, 0.1)
            for i in range(4):
                self.n(b + i, "drums", KICK, 96, 0.5)
            step = (bar_no % 2) * 4
            for i in range(4):
                p = root + 12 + step + i
                self.n(b + i, "strings", p, 70 + i * 8 + (bar_no % 2) * 20, 1.0)
                self.n(b + i, "strings", p + 7, 60 + i * 8 + (bar_no % 2) * 20, 1.0)
            for i in range(8):
                self.n(b + i * 0.5, "bass", root - 12 + (0 if i % 2 == 0 else 12), 96, 0.4)
            if nxt in ("stop", "tada", "sting"):
                for i, tom in enumerate([TOM_H, TOM_H, TOM_M, TOM_M, TOM_L, TOM_L]):
                    self.n(b + 2.5 + i * 0.25, "drums", tom, 100 + i * 3, 0.25)
            return
        # verse / groove / groove2: the band
        full = part in ("groove", "groove2")
        # bass: oom-pah with walking pickups
        nxt_deg, nxt_q = prog[(bar_no + 1) % len(prog)]
        nxt_root = chord(nxt_deg, nxt_q, k)[0]
        self.n(b, "bass", root - 12, 108, 0.9)
        self.n(b + 1.5, "bass", root - 12 + 7, 90, 0.4)
        self.n(b + 2, "bass", root - 12 + 7, 100, 0.9)
        self.n(b + 3.5, "bass", nxt_root - 13, 92, 0.4)  # a half-step walk into the next chord
        if full:
            self.n(b, "tuba", root - 12, 88, 0.8)
            self.n(b + 2, "tuba", root - 12 + 7, 80, 0.8)
        # piano / guitar: bouncy offbeat chords
        for beat in range(4):
            for p in ch:
                self.n(b + beat + 0.5, "piano", p + 12, 62 if full else 50, 0.22)
            if full:
                for p in ch:
                    self.n(b + beat + 0.5, "gtr", p, 58, 0.2)
        # pizzicato doubles the chord on the beats
        for beat in range(4):
            self.n(b + beat, "pizz", ch[(beat + bar_no) % 3] + 12, 62, 0.3)
        # drums
        self.n(b, "drums", KICK, 110, 0.5)
        self.n(b + 2, "drums", KICK, 104, 0.5)
        if part == "groove2" or (full and bar_no % 2 == 1):
            self.n(b + 2.5, "drums", KICK, 84, 0.5)
        for beat in (1, 3):
            self.n(b + beat, "drums", SNARE, 96 if full else 80, 0.5)
            if full:
                self.n(b + beat, "drums", CLAP, 78, 0.5)
        for i in range(8):
            self.n(b + i * 0.5, "drums", HAT, 70 if i % 2 == 0 else 52, 0.25)
        if part == "groove2":
            for i in range(16):
                self.n(b + i * 0.25, "drums", TAMB, 40 + (16 if i % 4 == 2 else 0), 0.1)
        if first and full:
            self.n(b, "drums", CRASH, 100, 1.0)
        if bar_no % 4 == 3 and nxt not in ("stop",):
            # a fill into the next phrase
            for i, (tom, s) in enumerate([(SNARE, 3.0), (SNARE, 3.25), (TOM_M, 3.5), (TOM_L, 3.75)]):
                self.n(b + s, "drums", tom, 88 + i * 6, 0.25)
        # the tune
        line = tune_end if last else tune[bar_no % len(tune)]
        if part == "verse":
            for s, ln, d in line:
                self.n(b + s / 4, "xylo", deg_pitch(d, k, 1), 84, ln / 4 * 0.8)
        else:
            for s, ln, d in line:
                p = deg_pitch(d, k, 1)
                self.n(b + s / 4, "clar", p, 92, ln / 4 * 0.95)
                self.n(b + s / 4, "xylo", p + 12, 78, ln / 4 * 0.6)
        if part == "groove2":
            # brass stabs on the offbeats of 2 and 4
            for s in (1.5, 3.5):
                for p in ch:
                    self.n(b + s, "brass", p + 12, 84, 0.3)

    # ---------------------------------------------------------------- output

    def write(self, path, end_beat):
        mid = mido.MidiFile(ticks_per_beat=TPB)
        tr = mido.MidiTrack()
        mid.tracks.append(tr)
        ev = [(0, mido.MetaMessage("set_tempo", tempo=mido.bpm2tempo(self.bpm)))]
        for name, (chn, prog) in CH.items():
            prog = int(self.band.get(name, prog))
            if name == "drums":
                ev.append((0, mido.Message("program_change", channel=chn, program=0)))
            else:
                ev.append((0, mido.Message("program_change", channel=chn, program=prog)))
            ev.append((0, mido.Message("control_change", channel=chn, control=7, value=VOL[name])))
            ev.append((0, mido.Message("control_change", channel=chn, control=10, value=PAN[name])))
            ev.append((0, mido.Message("control_change", channel=chn, control=91, value=38 if name != "drums" else 24)))
        for t, name, cc, val in self.ctrl:
            ev.append((t, mido.Message("control_change", channel=CH[name][0], control=cc, value=val)))
        for t, name, p, v, d in self.notes:
            chn = CH[name][0]
            ev.append((t, mido.Message("note_on", channel=chn, note=p, velocity=v)))
            ev.append((t + d, mido.Message("note_off", channel=chn, note=p, velocity=0)))
        ev.append((int(end_beat * TPB), mido.MetaMessage("end_of_track")))
        ev.sort(key=lambda e: (e[0], 0 if e[1].type == "note_off" else 1))
        last = 0
        for t, m in ev:
            m.time = t - last
            last = t
            tr.append(m)
        mid.save(path)


def compose(plan):
    bpm = float(plan.get("bpm", 121))
    spb = 60.0 / bpm
    length = float(plan["length"])
    song = Song(bpm, plan.get("key", "F"), int(plan.get("seed", 7)))
    song.band = plan.get("band", {})
    tune, tune_end, prog = (TUNE_B, TUNE_B_END, PROG_B) if plan.get("tune") == "b" else (TUNE_A, TUNE_A_END, PROG_A)
    cues = sorted(plan["cues"], key=lambda c: c["t"])
    # snap every cue to a beat; the music runs bar by bar from each cue
    starts = [round(c["t"] / spb) for c in cues]
    total_beats = length / spb
    for ci, c in enumerate(cues):
        b0 = starts[ci]
        b1 = starts[ci + 1] if ci + 1 < len(cues) else int(total_beats + 4)
        part = c["part"]
        nxt = cues[ci + 1]["part"] if ci + 1 < len(cues) else ""
        bar_no = int(c.get("bar", 0))
        b = b0
        while b < b1:
            remaining = b1 - b
            last = part in ("groove", "groove2", "verse") and nxt in ("stop", "sting", "tada", "lite") and remaining <= 4
            song.bar(part, b, bar_no, prog, tune, tune_end, last, b == b0, nxt if remaining <= 4 else part)
            if part in ("tada", "sting"):
                break
            b += 4
            bar_no += 1
    # cut everything that would sound during a "stop"
    for ci, c in enumerate(cues):
        if c["part"] == "stop":
            s0 = starts[ci] * TPB
            s1 = (starts[ci + 1] if ci + 1 < len(cues) else int(total_beats + 4)) * TPB
            song.notes = [nn for nn in song.notes if not (s0 <= nn[0] < s1)]
            song.notes = [(t, nm, p, v, min(d, max(10, s0 - t)) if t < s0 < t + d else d) for t, nm, p, v, d in song.notes]
    return song, total_beats


def main():
    if len(sys.argv) < 3:
        print(__doc__)
        sys.exit(1)
    plan = json.load(open(sys.argv[1]))
    out = sys.argv[2]
    mid = out[:-4] + ".mid"
    if "--mid" in sys.argv:
        mid = sys.argv[sys.argv.index("--mid") + 1]
    song, total_beats = compose(plan)
    song.write(mid, total_beats + 8)
    raw = out[:-4] + ".synth.wav"
    subprocess.run(["fluidsynth", "-ni", "-q", "-g", "0.55", "-r", "44100", "-R", "1", "-C", "0",
                    "-F", raw, SF2, mid], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    length = float(plan["length"])
    # trim to length, gentle bus compression and a limiter so it sits well under the game
    subprocess.run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-i", raw, "-t", str(length),
                    "-af", "acompressor=threshold=-16dB:ratio=2.5:attack=8:release=120:makeup=2,alimiter=limit=0.9",
                    "-ar", "44100", "-ac", "2", out], check=True)
    os.remove(raw)
    print("wrote", out)


if __name__ == "__main__":
    main()
