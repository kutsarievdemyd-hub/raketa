#!/usr/bin/env bash
# Records the scripted trailer with Godot's Movie Maker and turns it into trailer.mp4.
#   GODOT=/path/to/godot tools/make_trailer.sh [out_dir]
# Needs: Godot 4.x, ffmpeg, python3 + numpy, and a display (on a server: xvfb-run).
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-$HERE/trailer}"
GODOT="${GODOT:-godot}"
FPS=30
mkdir -p "$OUT"
RUN=()
if [ -z "${DISPLAY:-}" ] && command -v xvfb-run >/dev/null; then
	RUN=(xvfb-run -a -s "-screen 0 1280x720x24")
fi
cd "$HERE/godot"
"${RUN[@]}" "$GODOT" --resolution 1280x720 --write-movie "$OUT/raw.avi" --fixed-fps $FPS -- --trailer | tee "$OUT/record.log"
START=$(grep -o "TRAILER_START frame [0-9]*" "$OUT/record.log" | grep -o "[0-9]*$")
END=$(grep -o "TRAILER_END frame [0-9]*" "$OUT/record.log" | grep -o "[0-9]*$")
SS=$(python3 -c "print(round($START / $FPS, 3))")
DUR=$(python3 -c "print(round(($END - $START) / $FPS, 3))")
python3 "$HERE/tools/trailer_music.py" "$OUT/music.wav" "$DUR"
FO=$(python3 -c "print(round($DUR - 0.8, 3))")
ffmpeg -y -hide_banner -loglevel warning -ss "$SS" -t "$DUR" -i "$OUT/raw.avi" -i "$OUT/music.wav" \
	-filter_complex "[0:a]volume=1.1[g];[1:a]volume=0.55[m];[g][m]amix=inputs=2:duration=longest:normalize=0,afade=t=out:st=$FO:d=0.8[a];[0:v]fade=t=in:st=0:d=0.4,fade=t=out:st=$FO:d=0.8[v]" \
	-map "[v]" -map "[a]" -c:v libx264 -preset slow -crf 20 -pix_fmt yuv420p -c:a aac -b:a 160k -movflags +faststart \
	-t "$DUR" "$OUT/trailer.mp4"
echo "wrote $OUT/trailer.mp4 ($DUR s)"
