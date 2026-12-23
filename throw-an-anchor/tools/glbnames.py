import json,struct,glob,os
r={}
for f in sorted(glob.glob('/home/user/raketa/throw-an-anchor/models/*.glb')):
  b=open(f,'rb').read();l=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+l]);L=[]
  for n in j['nodes']:
    if 'mesh' not in n: continue
    m=n.get('matrix',[0]*16);t=n.get('translation',m[12:15]);a=j['accessors'][j['meshes'][n['mesh']]['primitives'][0]['attributes']['POSITION']]
    s=[a['max'][i]-a['min'][i] for i in range(3)];c=[(a['max'][i]+a['min'][i])/2+t[i] for i in range(3)]
    L.append([n['name'],c,s])
  r[os.path.basename(f)[:-4]]=L
json.dump(r,open('glb.json','w'))
