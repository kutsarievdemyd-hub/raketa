# name W H cols frames...
n=$1;W=$2;H=$3;c=$4;shift 4;rm -rf p_$n;mkdir p_$n;i=0
for f in $@;do node vid.js $n $W $H $f $((f+1)) 1 p_$n & i=$((i+1)); [ $((i%4)) = 0 ] && wait;done;wait
ffmpeg -v error -y -pattern_type glob -i "p_$n/*.jpg" -vf "tile=${c}x$(( ($#+c-1)/c ))" -frames:v 1 t_p_$n.png
