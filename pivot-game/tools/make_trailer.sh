#!/usr/bin/env bash
# Records one of the scripted gameplay trailers with Godot's Movie Maker and edits it:
# trims to the TRAILER_START/END markers, lays the logo over the last shot, adds music.
#   GODOT=/path/to/godot tools/make_trailer.sh [1|2] [out_dir]
# RERECORD=0 re-edits an existing recording (new music, new mix) without recording again.
# The music is composed for each trailer from trailer/<name>.music.json (tools/compose_music.py:
# it stops dead for the big crash and hits the logo); the game sound is kept under it.
# Needs: Godot 4.x, ffmpeg, python3 + numpy, and a display (on a server: xvfb-run);
# for the music also mido + fluidsynth + a GM soundfont (else: tools/trailer_music.py).
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
WHICH="${1:-1}"
OUT="${2:-$HERE/trailer}"
GODOT="${GODOT:-godot}"
FPS=30
ARG="--trailer"
NAME="trailer_moving_day"
if [ "$WHICH" = "2" ]; then
	ARG="--trailer2"
	NAME="trailer_career"
fi
mkdir -p "$OUT"
RUN=()
if [ -z "${DISPLAY:-}" ] && command -v xvfb-run >/dev/null; then
	RUN=(xvfb-run -a -s "-screen 0 1600x900x24")
fi
cd "$HERE/godot"
if [ ! -f "$OUT/$NAME.raw.avi" ] || [ "${RERECORD:-1}" = "1" ]; then
	"${RUN[@]}" "$GODOT" --write-movie "$OUT/$NAME.raw.avi" --fixed-fps $FPS -- $ARG > "$OUT/$NAME.log" 2>&1 || true
fi
frame() { grep -o "$1 frame [0-9]*" "$OUT/$NAME.log" | head -1 | grep -o "[0-9]*$"; }
START=$(frame TRAILER_START)
LOGO=$(frame TRAILER_LOGO)
END=$(frame TRAILER_END)
SS=$(python3 -c "print(round($START / $FPS, 3))")
DUR=$(python3 -c "print(round(($END - $START) / $FPS, 3))")
LT=$(python3 -c "print(round(($LOGO - $START) / $FPS + 0.3, 3))")
PLAN="$HERE/trailer/$NAME.music.json"
if ! { [ -f "$PLAN" ] && python3 "$HERE/tools/compose_music.py" "$PLAN" "$OUT/$NAME.music.wav" >/dev/null 2>&1; }; then
	python3 "$HERE/tools/trailer_music.py" "$OUT/$NAME.music.wav" "$DUR"
fi
FO=$(python3 -c "print(round($DUR - 0.8, 3))")
ffmpeg -y -hide_banner -loglevel warning -ss "$SS" -t "$DUR" -i "$OUT/$NAME.raw.avi" -i "$OUT/$NAME.music.wav" \
	-loop 1 -t "$DUR" -i "$HERE/godot/assets/ui/logo.png" \
	-filter_complex "\
[0:v]scale=1920:1080:flags=lanczos,setsar=1,fade=t=in:st=0:d=0.4,fade=t=out:st=$FO:d=0.8[bg];\
[2:v]format=rgba,scale=860:-1,fade=t=in:st=$LT:d=0.45:alpha=1[lg];\
[bg][lg]overlay=x=(W-w)/2:y=(H-h)/2-40:enable='gte(t,$LT)'[v];\
[0:a]volume=1.0,asplit=2[g][gk];[1:a]volume=0.85,apad,atrim=0:$DUR[m0];\
[m0][gk]sidechaincompress=threshold=0.08:ratio=3:attack=6:release=260[m];\
[g][m]amix=inputs=2:duration=first:normalize=0,loudnorm=I=-14:TP=-1.5:LRA=11,afade=t=out:st=$FO:d=0.8[a]" \
	-map "[v]" -map "[a]" -c:v libx264 -preset slow -crf 19 -pix_fmt yuv420p -r $FPS -c:a aac -b:a 192k -ar 48000 -movflags +faststart \
	-t "$DUR" "$OUT/$NAME.mp4"
echo "wrote $OUT/$NAME.mp4 ($DUR s)"
