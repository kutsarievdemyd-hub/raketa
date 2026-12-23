import json,math
d=json.load(open('export.json'));OUT='/home/user/raketa/throw-an-anchor/src/'
A=[chr(c) for c in range(35,127) if chr(c) not in '\\]'];B=90;assert len(A)>=B
def e2(v): v=int(round(v));assert 0<=v<B*B,v;return A[v//B]+A[v%B]
K=sorted(d['K']);ix={k:i for i,k in enumerate(K)}
rows=[]
for o in d['isl']:
    s=''
    for k,x,y,z,r,_,sc in o['p']:
        s+=e2(ix[k])+e2((x+60)/.02)+e2((y+50)/.02)+e2((z+60)/.02)+A[int(round((r%(2*math.pi))/(2*math.pi)*90))%90]+e2(math.log(sc/.1)*1000)
    rows.append(A[o['s']//B]+A[o['s']%B]+A[o['pal']]+s)
q=lambda s:'"'+s+'"'
open(OUT+'IslandData.lua','w').write('--!nocheck\n-- THROW AN ANCHOR! • IslandData — розстановка 360 островів (зроблено генератором, руками не міняти)\nreturn {\n'+',\n'.join(q(r) for r in rows)+'\n}\n')
def f(x): return ('%.2f'%x).rstrip('0').rstrip('.').replace('-0.','-.') if abs(x)>=.005 else '0'
kits='\n'.join('{%s,%d,%s},'%(q(k.replace('/','_')),d['K'][k]['g'],','.join('%.3f'%v for v in d['K'][k]['s'])) for k in K)
sh=[]
for i in range(120):
    b=d['box'][str(i)];sh.append('{'+','.join('{'+','.join(f(v) for v in g)+'}' if g else 'false' for g in b)+'}')
fl=[]
for i,v in d['fl'].items():
    fl.append('[%s]={%s%sw=%s}'%(i,'disc={'+','.join(f(x) for x in v['disc'])+'},' if 'disc' in v else '','fall={'+','.join('{'+','.join(f(x) for x in p)+'}' for p in v['fall'])+'},' if 'fall' in v else '',v.get('w',2.2)))
W=[]
for w in d['worlds']:
    W.append('{id=%s,en=%s,uk=%s,sky={%s},fluid=%s,glow=%s,night=%s,pal={%s},rows={\n%s}},'%(q(w['id']),q(w['en']),q(w['uk']),','.join(q(c) for c in w['sky']),q(w['fluid']),str(bool(w.get('glow'))).lower(),str(bool(w.get('night'))).lower(),','.join('{'+','.join(q(c) for c in p)+'}' for p in w['pal']),'\n'.join('{%s,%s,%s,%d},'%(q(r['en']),q(r['uk']),q(r['l']),len(r['h'])) for r in w['rows'])))
src='''--!nocheck
-- THROW AN ANCHOR! • Islands — 18 світів, 360 островів, 120 форм землі
local Data = require(script.Parent:WaitForChild("IslandData"))
local Islands = {}
Islands.Count = 360
-- рідкість за місцем острова у світі (1..20)
Islands.Rarity = { 1, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 4, 4, 5, 5, 6, 6, 7, 8 }
Islands.RarityInfo = {
	{ en = "COMMON", uk = "ЗВИЧАЙНИЙ", color = Color3.fromHex("dfe8f2") }, { en = "UNCOMMON", uk = "НЕЗВИЧАЙНИЙ", color = Color3.fromHex("5fe07a") },
	{ en = "RARE", uk = "РІДКІСНИЙ", color = Color3.fromHex("3fa8ff") }, { en = "EPIC", uk = "ЕПІЧНИЙ", color = Color3.fromHex("b45cff") },
	{ en = "LEGENDARY", uk = "ЛЕГЕНДАРНИЙ", color = Color3.fromHex("ffb52e") }, { en = "MYTHIC", uk = "МІФІЧНИЙ", color = Color3.fromHex("ff3f6e") },
	{ en = "DIVINE", uk = "БОЖЕСТВЕННИЙ", color = Color3.fromHex("fff08a") }, { en = "SECRET", uk = "СЕКРЕТНИЙ", color = Color3.fromHex("38ffe0") },
}
-- { назва моделі, номер файлу kit, розмір X, Y, Z }
Islands.Kit = {
%s
}
-- форми: 4 частини (верх, скеля 1, скеля 2, плями): { центр XYZ, розмір XYZ }
Islands.Shapes = {
%s
}
-- озера й водоспади
Islands.Fluid = { %s }
Islands.Worlds = {
%s
}
local V = {}
do local n = 0 for c = 35, 126 do if c ~= 92 and c ~= 93 then V[c] = n n += 1 end end end
local byte = string.byte
-- острів id (1..360) → таблиця з усім, що треба, щоб його збудувати
function Islands.get(id)
	local world = math.floor((id - 1) / 20) + 1
	local index = (id - 1) %% 20 + 1
	local w, s = Islands.Worlds[world], Data[id]
	local row = w.rows[index]
	local info = { id = id, world = world, index = index, en = row[1], uk = row[2], layout = row[3], rarity = Islands.Rarity[index], shape = V[byte(s, 1)] * 90 + V[byte(s, 2)], palette = w.pal[V[byte(s, 3)] + 1], w = w, parts = {} }
	local function two(i) return V[byte(s, i)] * 90 + V[byte(s, i + 1)] end
	for i = 4, #s, 11 do
		table.insert(info.parts, { kit = Islands.Kit[two(i) + 1], pos = Vector3.new(two(i + 2) * 0.02 - 60, two(i + 4) * 0.02 - 50, two(i + 6) * 0.02 - 60), rot = V[byte(s, i + 8)] / 90 * math.pi * 2, scale = 0.1 * math.exp(two(i + 9) / 1000) })
	end
	info.heroes = (row[3] == "S" or row[3] == "T" or row[3] == "D") and math.min(row[4], row[3] == "D" and 2 or 4) or 1
	return info
end
return Islands
'''%(kits,',\n'.join(sh),', '.join(fl),'\n'.join(W))
open(OUT+'Islands.lua','w').write(src)
import os
for n in('Islands','IslandData'):print(n,os.path.getsize(OUT+n+'.lua'),len(open(OUT+n+'.lua').read()))
