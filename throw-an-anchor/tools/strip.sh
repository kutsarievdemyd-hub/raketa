# strip.sh name W H a b step cols  → t_name.png
rm -rf f_$1; node vid.js $1 $2 $3 $4 $5 $6 f_$1; ffmpeg -v error -y -pattern_type glob -i "f_$1/*.jpg" -vf "tile=$7x$8" -frames:v 1 t_$1.png
