"""Cuts vertical 9:16 TikTok / Shorts / Reels clips out of recorded gameplay.

Each clip is a list of shots from raw Movie Maker recordings (see make_trailer.sh).
A shot shows the gameplay big in the middle (cropped to 4:3 and zoomed so the
first-person view reads on a phone), a blurred copy of the same footage fills the
rest of the 1080x1920 frame, and a short meme caption sits on top. The game audio
is kept (no voices: nobody in the game talks out loud) and a bouncy tune plays under it,
composed to fit the cut: it stops dead just before the biggest crash, says "ta-da" after
it and hits the logo, which pops in over the last shot.

Usage: python3 make_tiktok.py spec.json OUTDIR [CLIP|all] [RECORDINGS_DIR]
spec.json:
  {"clips": [{"name": "tt1_cheap_movers",
              "shots": [{"src": "/path/raw.avi", "t": 12.0, "d": 3.5,
                         "speed": 1.0, "x": 0.5, "zoom": 1.0,
                         "cap": "POV: you hired\\nthe cheapest movers"}]}]}
  Instead of "t", a shot can name a section of the trailer script: "mark": "A6", "dt": 0.4
  (seconds after the TRAILER_MARK A6 line in the recording's log), so re-recorded
  trailers keep their cuts. A plain "src" file name is looked up in RECORDINGS_DIR
  (default: trailer/, where make_trailer.sh writes).
  x    = horizontal centre of the crop (0..1), zoom >1 crops tighter.
  speed <1 is slow motion.
  A clip can set "tune": "a" or "b" and "seed" for its music.
Needs ffmpeg with drawtext, python3 + numpy, and for the music compose_music.py's
mido + fluidsynth + a GM soundfont (without them it falls back to trailer_music.py).
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
FONT = os.path.join(ROOT, "godot/assets/fonts/LilitaOne-Regular.ttf")
LOGO = os.path.join(ROOT, "godot/assets/ui/logo.png")
W, H = 1080, 1920
FG_H = 900  # height of the sharp gameplay window
FPS = 30


def run(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0:
        print(r.stderr[-3000:])
        raise SystemExit("ffmpeg failed")


def render_shot(shot, out, tmp, last=False):
    speed = float(shot.get("speed", 1.0))
    d = float(shot["d"])
    src_d = d * speed
    zoom = float(shot.get("zoom", 1.0))
    x = float(shot.get("x", 0.5))
    capfile = out + ".txt"
    with open(capfile, "w") as f:
        f.write(shot.get("cap", ""))
    # crop a 1.2:1 window of the 16:9 source (zoomed), keep it inside the frame
    cw = f"ih/{zoom}*1.2"
    ch = f"ih/{zoom}"
    cx = f"max(0\\,min(iw-{cw}\\,iw*{x}-{cw}/2))"
    cy = f"(ih-{ch})/2"
    fg_y = 560
    vf = (
        f"[0:v]setpts=(PTS-STARTPTS)/{speed},fps={FPS},split[a][b];"
        f"[a]scale=-2:{H},crop={W}:{H},gblur=sigma=28,eq=brightness=-0.12:saturation=1.2[bg];"
        f"[b]crop={cw}:{ch}:{cx}:{cy},scale={W}:{FG_H}[fg];"
        f"[bg][fg]overlay=0:{fg_y}[v0];"
        # white rounded-ish frame line under/over the gameplay window
        f"[v0]drawbox=x=0:y={fg_y - 6}:w={W}:h=6:color=white@0.9:t=fill,"
        f"drawbox=x=0:y={fg_y + FG_H}:w={W}:h=6:color=white@0.9:t=fill,"
        f"drawtext=fontfile={FONT}:textfile={capfile}:fontsize={shot.get('size', 92)}:"
        f"fontcolor=white:borderw=9:bordercolor=black:line_spacing=14:"
        f"x=(w-text_w)/2:y={shot.get('cap_y', 250)}:text_align=C"
    )
    if shot.get("sub"):
        subfile = out + ".sub.txt"
        with open(subfile, "w") as f:
            f.write(shot["sub"])
        vf += (f",drawtext=fontfile={FONT}:textfile={subfile}:fontsize=66:fontcolor=#FFD43B:"
               f"borderw=7:bordercolor=black:x=(w-text_w)/2:y={fg_y + FG_H + 70}:text_align=C")
    inputs = ["-ss", str(shot["t"]), "-t", str(src_d), "-i", shot["src"]]
    if last:
        inputs += ["-loop", "1", "-t", str(d), "-i", LOGO]
        # the logo pops in over the caption area for the last couple of seconds
        st = max(0.0, d - 2.4)
        vf += (f",drawbox=x=0:y=0:w={W}:h={fg_y - 6}:color=black@0.55:t=fill:enable='gte(t,{st})'[v1];"
               f"[1:v]scale=700:-1,format=rgba,fade=in:st={st}:d=0.3:alpha=1[lg];"
               f"[v1][lg]overlay=(W-w)/2:24:shortest=1")
    vf += "[v]"
    # audio: slow-mo pitches down (that is funny, keep it), clamp atempo range
    af = f"[0:a]asetpts=PTS-STARTPTS,atempo={max(0.5, speed)}"
    if speed < 0.5:
        af += f",atempo={speed / 0.5}"
    af += f",apad,atrim=0:{d},afade=t=in:d=0.04[a]"
    run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", *inputs,
         "-filter_complex", vf + ";" + af, "-map", "[v]", "-map", "[a]",
         "-t", str(d), "-c:v", "libx264", "-preset", "veryfast", "-crf", "17", "-pix_fmt", "yuv420p",
         "-c:a", "pcm_s16le", "-ar", "44100", "-ac", "2", out])


def make_clip(clip, outdir):
    tmp = os.path.join(outdir, "_tmp_" + clip["name"])
    os.makedirs(tmp, exist_ok=True)
    parts = []
    shots = clip["shots"]
    for i, s in enumerate(shots):
        p = os.path.join(tmp, f"s{i:02d}.mkv")
        render_shot(s, p, tmp, last=(i == len(shots) - 1))
        parts.append(p)
    lst = os.path.join(tmp, "list.txt")
    with open(lst, "w") as f:
        for p in parts:
            f.write(f"file '{p}'\n")
    joined = os.path.join(tmp, "joined.mkv")
    run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-f", "concat", "-safe", "0",
         "-i", lst, "-c", "copy", joined])
    dur = sum(float(s["d"]) for s in shots)
    music = os.path.join(tmp, "music.wav")
    make_music(clip, joined, dur, music, tmp)
    out = os.path.join(outdir, clip["name"] + ".mp4")
    # the music up front, ducking a little under the loud game moments; TikTok-loud overall
    run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-i", joined, "-i", music,
         "-filter_complex",
         f"[0:a]volume=1.0,asplit=2[g][gk];[1:a]volume=0.85,apad,atrim=0:{dur}[m0];"
         f"[m0][gk]sidechaincompress=threshold=0.08:ratio=3:attack=6:release=260[m];"
         f"[g][m]amix=inputs=2:duration=first:normalize=0,loudnorm=I=-14:TP=-1.5:LRA=11,"
         f"afade=t=out:st={dur - 0.6}:d=0.6[a]",
         "-map", "0:v", "-map", "[a]", "-c:v", "libx264", "-preset", "slow", "-crf", "19",
         "-pix_fmt", "yuv420p", "-movflags", "+faststart", "-c:a", "aac", "-b:a", "192k", "-ar", "48000", out])
    print("wrote", out, f"{dur:.1f}s")


def biggest_bang(path, lo, hi):
    """Time (s) of the loudest moment of a file's audio between lo and hi seconds."""
    import numpy as np
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-vn", "-ac", "1", "-ar", "8000",
                          "-f", "s16le", "-"], capture_output=True, check=True).stdout
    a = np.frombuffer(raw, dtype=np.int16).astype(np.float32) / 32768.0
    win = 400  # 50 ms
    n = len(a) // win
    env = np.sqrt((a[: n * win].reshape(n, win) ** 2).mean(axis=1))
    i0, i1 = int(lo / 0.05), max(int(lo / 0.05) + 1, min(n, int(hi / 0.05)))
    k = i0 + int(np.argmax(env[i0:i1]))
    # the start of that bang: walk back while it's still rising
    while k > i0 and env[k - 1] > env[k] * 0.35 and env[k - 1] < env[k]:
        k -= 1
    return k * 0.05


def make_music(clip, joined, dur, out, tmp):
    """The clip's tune: in, groove, a snare build into the biggest crash, silence for the crash
    itself, a sarcastic "ta-da", and the logo sting. Falls back to the old procedural tune."""
    logo = max(0.0, float(clip["shots"][-1]["d"]) - 2.4)
    sting = dur - float(clip["shots"][-1]["d"]) + logo
    try:
        bang = biggest_bang(joined, 3.0, sting - 1.0)
        cues = [{"t": 0.0, "part": "intro"}, {"t": 1.9, "part": "groove"}]
        if bang - 9.5 > 5.0:
            cues.append({"t": bang - 9.5, "part": "groove2"})
        cues.append({"t": max(4.0, bang - 3.4), "part": "build"})
        cues.append({"t": bang - 0.25, "part": "stop"})
        if sting - bang > 2.8:
            cues.append({"t": bang + 1.3, "part": "tada"})
            if sting - bang > 4.6:
                cues.append({"t": bang + 2.6, "part": "lite"})
        cues.append({"t": sting, "part": "sting"})
        plan = {"bpm": float(clip.get("bpm", 121.08)), "key": clip.get("key", "F"), "length": dur + 0.5,
                "seed": int(clip.get("seed", 7)), "tune": clip.get("tune", "a"), "cues": cues}
        pf = os.path.join(tmp, "music_plan.json")
        with open(pf, "w") as f:
            json.dump(plan, f, indent=1)
        subprocess.run([sys.executable, os.path.join(HERE, "compose_music.py"), pf, out], check=True,
                       capture_output=True)
        print(f"  music: crash at {bang:.2f}s, logo at {sting:.2f}s")
    except Exception as e:  # no fluidsynth / soundfont / mido here
        print("  (composed music unavailable: %s; using trailer_music.py)" % e)
        subprocess.run([sys.executable, os.path.join(HERE, "trailer_music.py"), out, str(dur + 1)], check=True,
                       capture_output=True)


def resolve(shot, base):
    """A shot's source (relative to the spec file) and start time: either "t" seconds into
    the recording, or "mark" (a TRAILER_MARK section in the recording's log) plus "dt"."""
    src = shot["src"]
    if not os.path.isabs(src):
        src = os.path.join(base, os.path.basename(src))
    shot["src"] = src
    if "mark" in shot:
        log = src.replace(".raw.avi", ".log")
        frame = None
        for line in open(log, errors="replace"):
            if line.startswith("TRAILER_MARK %s frame " % shot["mark"]):
                frame = int(line.split()[-1])
                break
        if frame is None:
            raise SystemExit("no TRAILER_MARK %s in %s" % (shot["mark"], log))
        shot["t"] = round(frame / FPS + float(shot.get("dt", 0.0)), 3)


def main():
    spec = json.load(open(sys.argv[1]))
    # where the raw recordings (and their logs) are: make_trailer.sh's out_dir
    base = os.path.abspath(sys.argv[4]) if len(sys.argv) > 4 else os.path.join(ROOT, "trailer")
    outdir = sys.argv[2]
    os.makedirs(outdir, exist_ok=True)
    only = sys.argv[3] if len(sys.argv) > 3 and sys.argv[3] not in ("", "all") else None
    for c in spec["clips"]:
        if only and c["name"] != only:
            continue
        for shot in c["shots"]:
            resolve(shot, base)
        make_clip(c, outdir)


if __name__ == "__main__":
    main()
