#!/bin/bash
# Builds everybody (or the ones named: folk_all.sh a,b,c), four at a time, and bakes them for the game.
cd "$(dirname "$0")"
G=${GODOT:-godot}
ALL=${1:-$(grep -o '@folk("[a-z_0-9]*"' make_folk.py | cut -d'"' -f2 | paste -sd,)}
echo "$ALL" | tr ',' '\n' | awk '{ g[NR % 4] = g[NR % 4] (g[NR % 4] == "" ? "" : ",") $0 } END { for (i in g) print g[i] }' > /tmp/folk_lanes.$$
while read -r lane; do ONLY=$lane blender -b --python make_folk.py 2>&1 | grep "FOLK\|rror\|File\|line" & done < /tmp/folk_lanes.$$
wait
rm -f /tmp/folk_lanes.$$
cd ../godot && ONLY=$1 $G --headless --script ../tools/folk_bake.gd 2>&1 | grep "BAKED\|ERR"
