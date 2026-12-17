"""Works out the cut of a scripted trailer from its recording's log: which stretches of the raw
recording are kept, where the logo comes in, and where each shot lands in the cut.

    python3 trailer_cuts.py LOG RAW.avi CUT.mkv FPS [--drop shot,shot] [--marks MARKS.txt]
                            [--retake LOG2 RAW2.avi ...]

The game prints "TRAILER_<WHAT> frame N" lines as it plays the trailer:
    START, END   the first and last frame of the trailer
    LOGO         the end shot starts here (the logo goes over it)
    KEEP, SKIP   a shot starts / ends (trailer 3: what's between shots, while the next one is
                 set up, is left out); each KEEP comes with "TRAILER_MARK <shot> frame N"
A MARK whose name starts with "@" is a moment inside a shot (say "@hit", the crash), for the
music to land on: it goes to the marks file as "@name TIME 0".
With no KEEP/SKIP lines (trailers 1 and 2) nothing is cut: the trailer is START..END of RAW.
Otherwise the kept stretches are written back to back to CUT.mkv (each one's sound eased in and
out so the joins don't click); --drop leaves out the named shots. --retake takes the shots a
second recording has (some parts of the trailer shot again) from it, in place of the first ones.

Prints one line for make_trailer.sh: SOURCE START_SECONDS DURATION LOGO_SECONDS
(the logo fades in 0.3 s after its shot starts). Where each shot starts in the cut goes to
stderr and, with --marks, to a file (to line the music's cues up with the cuts).
"""
import os
import re
import shutil
import subprocess
import sys
import tempfile


def shots(log):
    """The first frame of each kind of line, and the shots: [first frame, end frame, name,
    [(frame, @mark)]], from KEEP to the next SKIP (or KEEP, or END)."""
    events = []
    for line in open(log, errors="replace"):
        m = re.match(r"\s*TRAILER_(START|END|LOGO|KEEP|SKIP) frame (\d+)", line)
        if m:
            events.append((m.group(1), int(m.group(2)), ""))
            continue
        m = re.match(r"\s*TRAILER_MARK (\S+) frame (\d+)", line)
        if m:
            events.append(("MARK", int(m.group(2)), m.group(1)))
    first = {}
    for kind, frame, _ in events:
        first.setdefault(kind, frame)
    # (a frame's margin is taken off each end later, so no frame of the setting-up gets in)
    segs = []
    open_seg = None
    for kind, frame, name in events:
        if kind == "KEEP":
            if open_seg is not None:
                segs.append([open_seg[0], frame, open_seg[1], open_seg[2]])
            open_seg = [frame, "", []]
        elif kind == "MARK" and open_seg is not None and name.startswith("@"):
            open_seg[2].append((frame, name))
        elif kind == "MARK" and open_seg is not None and open_seg[1] == "":
            open_seg[1] = name
        elif kind in ("SKIP", "END") and open_seg is not None:
            segs.append([open_seg[0], frame, open_seg[1], open_seg[2]])
            open_seg = None
    return first, segs


def main() -> None:
    args = sys.argv[1:]
    drop = set()
    marks_out = None
    if "--drop" in args:
        i = args.index("--drop")
        drop = {s for s in args[i + 1].split(",") if s}
        del args[i:i + 2]
    if "--marks" in args:
        i = args.index("--marks")
        marks_out = args[i + 1]
        del args[i:i + 2]
    retakes = []
    while "--retake" in args:
        i = args.index("--retake")
        retakes.append((args[i + 1], args[i + 2]))
        del args[i:i + 3]
    log, raw, cut, fps = args[0], args[1], args[2], float(args[3])
    first, segs = shots(log)
    for need in ("START", "END", "LOGO"):
        if need not in first:
            sys.exit("trailer_cuts: no TRAILER_%s in %s" % (need, log))
    if "KEEP" not in first:
        start, end, logo = first["START"], first["END"], first["LOGO"]
        print(raw, round(start / fps, 3), round((end - start) / fps, 3), round((logo - start) / fps + 0.3, 3))
        return
    # shots taken again: [first frame, end frame, inner marks, raw, its logo frame] by name
    again = {}
    for log2, raw2 in retakes:
        first2, segs2 = shots(log2)
        for a0, b0, name, inner in segs2:
            again[name] = (a0, b0, inner, raw2, first2.get("LOGO", -1))
        print("  retakes from %s: %s" % (raw2, ", ".join(n for _, _, n, _ in segs2)), file=sys.stderr)

    kept = []
    t = 0.0
    logo_t = None
    marks = []
    for a0, b0, name, inner in segs:
        src, logo = raw, first["LOGO"]
        if name in again:
            a0, b0, inner, src, logo = again[name]
        a, b = a0 + 1, b0 - 1
        if b - a < 3 or name in drop:
            continue
        if a0 <= logo < b0:
            logo_t = t + max(0, logo - a) / fps + 0.3
        marks.append((name, round(t, 3), round((b - a) / fps, 3)))
        for f, at in inner:
            if a <= f < b:
                marks.append((at, round(t + (f - a) / fps, 3), 0.0))
        kept.append((src, a, b))
        t += (b - a) / fps
    if logo_t is None:
        sys.exit("trailer_cuts: the logo's shot was dropped")
    for name, at, dur in marks:
        print("  %-16s at %6.2f s  (%.2f s)" % (name, at, dur), file=sys.stderr)
    if marks_out:
        with open(marks_out, "w") as f:
            for name, at, dur in marks:
                f.write("%s %.3f %.3f\n" % (name, at, dur))

    # each stretch on its own (a filter graph that splits the whole recording would hold most
    # of it in memory), then the pieces joined end to end
    tmp = tempfile.mkdtemp(prefix="cuts_", dir=os.path.dirname(os.path.abspath(cut)))
    pieces = []
    for i, (src, a, b) in enumerate(kept):
        d = (b - a) / fps
        piece = os.path.join(tmp, "%03d.mkv" % i)
        subprocess.run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-ss", "%.5f" % (a / fps), "-i", src,
                        "-frames:v", str(b - a), "-vf", "setpts=PTS-STARTPTS",
                        "-af", "asetpts=PTS-STARTPTS,apad,atrim=0:%.5f,afade=t=in:st=0:d=0.02,afade=t=out:st=%.5f:d=0.02"
                        % (d, max(0.0, d - 0.02)),
                        "-c:v", "libx264", "-preset", "veryfast", "-crf", "10", "-pix_fmt", "yuv420p", "-r", "%g" % fps,
                        "-c:a", "pcm_s16le", "-ar", "48000", "-ac", "2", piece], check=True)
        pieces.append(piece)
    listing = os.path.join(tmp, "list.txt")
    with open(listing, "w") as f:
        for piece in pieces:
            f.write("file '%s'\n" % piece)
    subprocess.run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", listing,
                    "-c", "copy", cut], check=True)
    shutil.rmtree(tmp, ignore_errors=True)
    print(cut, 0, round(t, 3), round(logo_t, 3))


if __name__ == "__main__":
    main()
