# name W H a b step cols rows : 4 процеси
rm -rf f_$1; n=$(( ($5-$4)/$6 )); q=$(( (n+3)/4*$6 )); for i in 0 1 2 3; do a=$(($4+q*i)); node vid.js $1 $2 $3 $a $((a+q)) $6 f_$1 & done; wait; ffmpeg -v error -y -pattern_type glob -i "f_$1/*.jpg" -vf "tile=$7x$8" -frames:v 1 t_$1.png
