#!/usr/bin/env bash
# Records one of the scripted gameplay trailers with Godot's Movie Maker and edits it:
# trims to the TRAILER_START/END markers, lays the logo over the last shot, adds music.
#   GODOT=/path/to/godot tools/make_trailer.sh [1|2|3] [out_dir]
# RERECORD=0 re-edits an existing recording (new music, new mix) without recording again.
# PARTS=smash,end (trailer 3) shoots just those parts again, into <name>.retake.*: the edit takes
# their shots from there in place of the first takes (delete the retake files to go back);
# PIVOT_T3_SMASH=fountain,house narrows the smash part down to those shots.
# Trailer 3 is shot by shot: what goes on between shots is cut out (tools/trailer_cuts.py;
# DROP=shot,shot leaves shots out of the edit), and it's recorded at 1920x1080.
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
RES="1600x900"
if [ "$WHICH" = "2" ]; then
	ARG="--trailer2"
	NAME="trailer_career"
elif [ "$WHICH" = "3" ]; then
	ARG="--trailer3"
	NAME="trailer_islands"
	RES="1920x1080"
fi
mkdir -p "$OUT"
RUN=()
if [ -z "${DISPLAY:-}" ] && command -v xvfb-run >/dev/null; then
	RUN=(xvfb-run -a -s "-screen 0 ${RES}x24")
fi
cd "$HERE/godot"
REC="$OUT/$NAME"
if [ -n "${PARTS:-}" ]; then
	REC="$OUT/$NAME.retake"
	export PIVOT_T3="$PARTS"
fi
if [ ! -f "$REC.raw.avi" ] || [ "${RERECORD:-1}" = "1" ]; then
	# Movie Maker records at the project's viewport size (not --resolution): for a size other
	# than the project's 1600x900, a temporary override.cfg (taken away again afterwards)
	MADE_OVERRIDE=0
	if [ "$RES" != "1600x900" ] && [ ! -f override.cfg ]; then
		printf '[display]\n\nwindow/size/viewport_width=%s\nwindow/size/viewport_height=%s\n' "${RES%x*}" "${RES#*x}" > override.cfg
		MADE_OVERRIDE=1
		trap 'rm -f "$HERE/godot/override.cfg"' EXIT
	fi
	"${RUN[@]}" "$GODOT" --resolution "$RES" --write-movie "$REC.raw.avi" --fixed-fps $FPS -- $ARG > "$REC.log" 2>&1 || true
	if [ "$MADE_OVERRIDE" = "1" ]; then
		rm -f override.cfg
	fi
fi
# what to use of the recording: SOURCE START DURATION LOGO (seconds)
RETAKE=()
if [ -f "$OUT/$NAME.retake.log" ] && [ -f "$OUT/$NAME.retake.raw.avi" ]; then
	RETAKE=(--retake "$OUT/$NAME.retake.log" "$OUT/$NAME.retake.raw.avi")
fi
read -r SRC SS DUR LT < <(python3 "$HERE/tools/trailer_cuts.py" "$OUT/$NAME.log" "$OUT/$NAME.raw.avi" "$OUT/$NAME.cut.mkv" $FPS \
	--drop "${DROP:-}" --marks "$OUT/$NAME.marks.txt" ${RETAKE[@]+"${RETAKE[@]}"})
PLAN="$HERE/trailer/$NAME.music.json"
if [ "$WHICH" = "3" ]; then
	# trailer 3's tune is fitted to its cut, whatever goes in it (the tempo puts the crash on a bar line)
	python3 "$HERE/tools/trailer3_music_plan.py" "$OUT/$NAME.marks.txt" "$LT" "$DUR" "$PLAN"
fi
if ! { [ -f "$PLAN" ] && python3 "$HERE/tools/compose_music.py" "$PLAN" "$OUT/$NAME.music.wav" >/dev/null 2>&1; }; then
	python3 "$HERE/tools/trailer_music.py" "$OUT/$NAME.music.wav" "$DUR"
fi
FO=$(python3 -c "print(round($DUR - 0.8, 3))")
# at most 8 Mbit/s (Steam wants 5+; grass and sea at crf 19 alone came to 14, past GitHub's 100 MB a file)
ffmpeg -y -hide_banner -loglevel warning -ss "$SS" -t "$DUR" -i "$SRC" -i "$OUT/$NAME.music.wav" \
	-loop 1 -t "$DUR" -i "$HERE/godot/assets/ui/logo.png" \
	-filter_complex "\
[0:v]scale=1920:1080:flags=lanczos,setsar=1,fade=t=in:st=0:d=0.4,fade=t=out:st=$FO:d=0.8[bg];\
[2:v]format=rgba,scale=860:-1,fade=t=in:st=$LT:d=0.45:alpha=1[lg];\
[bg][lg]overlay=x=(W-w)/2:y=(H-h)/2-40:enable='gte(t,$LT)'[v];\
[0:a]volume=1.0,asplit=2[g][gk];[1:a]volume=0.85,apad,atrim=0:$DUR[m0];\
[m0][gk]sidechaincompress=threshold=0.08:ratio=3:attack=6:release=260[m];\
[g][m]amix=inputs=2:duration=first:normalize=0,loudnorm=I=-14:TP=-1.5:LRA=11,afade=t=out:st=$FO:d=0.8[a]" \
	-map "[v]" -map "[a]" -c:v libx264 -preset slow -crf 19 -maxrate 8M -bufsize 16M -pix_fmt yuv420p -r $FPS -c:a aac -b:a 192k -ar 48000 -movflags +faststart \
	-t "$DUR" "$OUT/$NAME.mp4"
echo "wrote $OUT/$NAME.mp4 ($DUR s)"
