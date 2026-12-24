export NODE_PATH=$(npm root -g); T=$(mktemp -d ./vidrun.XXXX); echo $T > vidrun.txt
n=$(python3 -c "import json;print(len(json.load(open('rv_m5.json'))['frames']))"); q=$(((n+3)/4))
for i in 0 1 2 3; do node vid.js m5 540 960 $((q*i)) $((q*i+q)) 1 $T/m5 & done; wait
for i in 1 2 3 4; do node vid.js m$i 540 960 135 $((275+17*i)) 1 $T/m$i & done; wait
for i in 5 1 2 3 4; do ffmpeg -v error -y -framerate 30 -pattern_type glob -i "$T/m$i/*.jpg" -c:v libx264 -crf 21 -pix_fmt yuv420p $T/$i.mp4; echo "file '$i.mp4'" >> $T/list.txt; done
ffmpeg -v error -y -f concat -i $T/list.txt -c copy $T/out.mp4; echo ok > $T/done
