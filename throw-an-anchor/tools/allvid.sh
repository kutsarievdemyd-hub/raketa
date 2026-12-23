job(){ id=$1; n=$(python3 -c "import json;print(len(json.load(open('rv_$id.json'))['frames']))"); h=$((n/2)); node vid.js $id 540 960 0 $h 1 v/$id; }
job2(){ id=$1; n=$(python3 -c "import json;print(len(json.load(open('rv_$id.json'))['frames']))"); node vid.js $id 540 960 $((n/2)) $n 1 v/$id; }
(job thr; job base) & (job2 thr; job2 base) & job st & job2 st & wait; echo DONE > v/done
