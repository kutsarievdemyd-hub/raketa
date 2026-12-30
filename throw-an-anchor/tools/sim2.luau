local fs=require("@lune/fs") local luau=require("@lune/luau") local serde=require("@lune/serde") local rb=require("@lune/roblox") local process=require("@lune/process")
local CFW={new=rb.CFrame.new,Angles=rb.CFrame.Angles,identity=rb.CFrame.new(),lookAt=function(a,b,u) local z=(a-b).Unit local up=u or rb.Vector3.new(0,1,0) if math.abs(z:Dot(up))>.9999 then up=rb.Vector3.new(1,0,0) end local x=up:Cross(z).Unit local y=z:Cross(x) return rb.CFrame.new(a.X,a.Y,a.Z,x.X,y.X,z.X,x.Y,y.Y,z.Y,x.Z,y.Z,z.Z) end}
local S="/home/user/raketa/throw-an-anchor/src/" local mods={}
local function load(n) if mods[n] then return mods[n] end local f=luau.load(fs.readFile(S..n..".lua"),{debugName=n,environment={Color3=rb.Color3,Vector3=rb.Vector3,CFrame=CFW,typeof=rb and function(x) return typeof(x) end,require=load,script={Parent={WaitForChild=function(_,k) return k end}}}}) mods[n]=f() return mods[n] end
local I,R=load("Islands"),load("Reveal")
local native={} for _,k in I.Kit do native[k[1]]=rb.Vector3.new(k[3],k[4],k[5]) end
local H=load("Harbor") for k,v in H.size do native[k]=v end local mode=process.args[1] local fps=tonumber(process.args[2]) or 30
local parts={}
local function mk(key,color,neon) local p={Transparency=0,Color=color,key=key,neon=neon,} p.Destroy=function() p.dead=true end table.insert(parts,p) return p end
local env={native=function(n) return native[n] end}
function env.mesh(n,color,neon) local fx=n:sub(1,2)=="fx" local key=fx and "p_"..n or n assert(native[key],key) local p=mk(key,color,neon) p.n=native[key] p.fx=fx return p end
function env.set(p,cf,size) if type(size)=="number" then size=p.n*size elseif p.fx then size=p.n*size end p.cf=cf p.size=size end
local snd={} env.sound=function(...) table.insert(snd,{...}) end
function env.island(info) local l={}
 for j,b in I.Shapes[info.shape+1] do if b then local p=mk("S_"..info.shape.."_"..(j-1),rb.Color3.fromHex(info.palette[j]),j==4 and info.w.id=="inferno") table.insert(l,{part=p,cf=rb.CFrame.new(b[1],b[2],b[3]),size=rb.Vector3.new(b[4],b[5],b[6]),role="land"}) end end
 local f=I.Fluid[info.shape] if f then local p=mk("F_"..info.shape,rb.Color3.fromHex(info.w.fluid),info.w.glow) table.insert(l,{part=p,cf=rb.CFrame.new(),size=rb.Vector3.new(1,1,1),role="fluid",tr=info.w.glow and 0 or .15}) end
 for _,q in info.parts do table.insert(l,{part=mk(q.kit[1]),cf=rb.CFrame.new(q.pos)*rb.CFrame.Angles(0,q.rot,0),size=rb.Vector3.new(q.kit[3],q.kit[4],q.kit[5])*q.scale,role="prop"}) end return l end

local V3,CF=rb.Vector3.new,rb.CFrame.new
local function f3(x) return math.round(x*1000)/1000 end
local function ser(list) local fr={} for _,p in list do if p.cf and p.Transparency<0.985 and not p.dead then local e={p.key,p.Color and p.Color:ToHex() or 0,p.neon=="h" and 3 or p.sil and 2 or p.neon and 1 or 0,f3(p.Transparency)} for _,v in {p.cf:GetComponents()} do assert(v==v,"NaN "..p.key) table.insert(e,f3(v)) end table.insert(e,f3(p.size.X)) table.insert(e,f3(p.size.Y)) table.insert(e,f3(p.size.Z)) table.insert(fr,e) end end return fr end
local function purge() local n={} for _,p in parts do if not p.dead then table.insert(n,p) end end parts=n end
local MOV,MT={},0
-- гавань
local GAR={ 18,34,75,96,118,137,157,160,180,200,217,235,259,280,318,360 }
local function harbor(count) for _,q in H.Parts do local p=mk(q.kit,q.color,q.neon) p.cf=q.cf p.size=q.size if q.move then parts[#parts]=nil table.insert(MOV,{part=p,q=q}) end end
 for i=1,count do local s=H.Slots[i] local base=CF(s.pos)*rb.CFrame.Angles(0,0.5*s.side*-1,0) for _,it in env.island(I.get(GAR[i])) do it.part.cf=base*CF(it.cf.Position*H.IslandScale)*it.cf.Rotation it.part.size=it.size*H.IslandScale if it.tr then it.part.Transparency=it.tr end end
  local pad=mk("b_pad") pad.cf=CF(s.pad+V3(0,.4,0)) pad.size=native.b_pad
  local pts=H.chain(i,s.near and 9 or 17) for k=1,#pts-1 do local a,b=pts[k],pts[k+1] local p=mk("p_fxlink",rb.Color3.fromHex("8a96a8"),false) p.cf=CFW.lookAt((a+b)/2,b)*rb.CFrame.Angles(math.pi/2,(k%2)*math.pi/2,0) p.size=native.p_fxlink*V3(3,(b-a).Magnitude*.62,3) end end end
local function camT(e,l) return CFW.lookAt(e,l) end
local LF local out={frames={}}
local LOFF=V3(0,0,0) local function lamps(l) local r={} for i=1,math.min(6,l and #l or 0) do local q=l[i] local p=q[1]+LOFF table.insert(r,{f3(p.X),f3(p.Y),f3(p.Z),q[2]:ToHex(),q[3],f3(q[4])}) end return r end
local add add=function(cam,fov,x) MT+=1/fps local c={cam:GetComponents()} for i,v in c do c[i]=f3(v) end local f={p=ser(parts),mv=0,cam=c,fov=f3(fov),sky=1,flash=f3(x.flash or 0),inv=f3(x.invert or 0),bloom=f3(x.bloom or .55),dark=f3(x.dark or 0),title=0,mult=0,bars=f3(x.bars or 0),tint=(x.tint or rb.Color3.new(1,1,1)):ToHex(),sk={},hud=x.hud,night=x.night,mg=x.manga and x.manga>.02 and f3(x.manga) or nil,L=lamps(x.lights),ec=x.ec} for i=1,3 do f.sk[i]="#"..x.sky[i]:ToHex() end if #MOV>0 then local l={} for _,m in MOV do local dz=cam.Position.Z-m.q.cf.Position.Z if (dz>-60 or m.q.cf.Position.Z>-165) and dz<900 then m.part.cf=load("Map").pose(m.q,MT) table.insert(l,m.part) end end for _,e in ser(l) do table.insert(f.p,e) end end f.mv=nil table.insert(out.frames,f) end
local hex=rb.Color3.fromHex
local DAY={hex"0f62f0",hex"35a8ff",hex"bfe8ff"}
local LOW={} local function mapStatic(a,b,keep) local M=load("Map") for i=a,b do for _,q in M.zone(i) do local p if q.floor then p=mk("BOX",q.color,q.neon) elseif q.shape then p=mk("S_"..q.shape.."_"..q.layer,q.color) else p=mk(q.kit,q.color,q.neon) end p.cf=q.cf p.size=q.size if q.move then parts[#parts]=nil table.insert(MOV,{part=p,q=q}) end if q.low and keep then parts[#parts]=nil table.insert(LOW,{part=p,cf=q.cf,size=q.size,alive=q.alive}) end end end return M end
if mode=="map" then
 local list=string.split(process.args[3],",") local M=mapStatic(1,18) out.static=ser(parts) parts={}
 for _,z in list do z=tonumber(z) local W=I.Worlds[z] local z0=M.START-(z-1)*400-40 local c=camT(V3(6,17,z0),V3(-2,14,z0-60)) add(c,72,{sky={hex(W.sky[1]),hex(W.sky[2]),hex(W.sky[3])},night=W.night}) out.frames[#out.frames].fog={250,2300} out.frames[#out.frames].map=1 end
elseif mode=="tour" then
 local M=mapStatic(1,18) out.static=ser(parts) parts={}
 for z=1,18 do local W=I.Worlds[z] local z0=M.START-(z-1)*400-3 for k=0,31 do local u=k/31 local e=V3(-14+u*22,30+u*4,z0+128-u*150-(u>.62 and (u-.62)*90 or 0)) add(camT(e,V3(2-u*4,46-u*2,e.Z-70)),74,{sky={hex(W.sky[1]),hex(W.sky[2]),hex(W.sky[3])},night=W.night}) end end
elseif mode=="walk" then
 harbor(16) mapStatic(1,3) out.static=ser(parts) parts={}
 for _,q in {{0,7,-34,0,3,-90},{0,8,-20,-14,5,-62},{0,7,10,0,8,60},{-6,8,40,10,4,0},{0,9,-96,0,8,-190},{34,30,20,0,2,-40}} do add(camT(V3(q[1],q[2],q[3]),V3(q[4],q[5],q[6])),70,{sky=DAY}) end
elseif mode=="stroll" then
 harbor(16) mapStatic(1,2) out.static=ser(parts) parts={}
 local W={{V3(0,9,46),V3(0,6,-20)},{V3(-7,8,22),V3(6,5,-30)},{V3(6,7,-14),V3(-14,5,-32)},{V3(-6,7,-38),V3(16,6,-34)},{V3(6,7,-52),V3(-16,7,-68)},{V3(-5,8,-62),V3(16,6,-70)},{V3(0,9,-86),V3(0,14,-170)},{V3(0,13,-118),V3(0,16,-240)}}
 local T=tonumber(process.args[3]) or 14
 for i=0,T*fps-1 do local u=i/(T*fps-1)*(#W-1) local a=math.min(#W-1,math.floor(u)+1) local k=u-a+1 k=k*k*(3-2*k) local e=W[a][1]:Lerp(W[a+1][1],k) local l=W[a][2]:Lerp(W[a+1][2],k)
 LF=LF or load('Epic').life(env) purge() LF:step(1/fps,'base',e) add(camT(e,l),66,{sky=DAY}) end
elseif mode=="base" then

 harbor(16) out.static=ser(parts) parts={}
 local T=tonumber(process.args[3]) or 8
 for i=0,T*fps-1 do local u=i/(T*fps) local a=.5+u*1.9 local r=330-u*60 LF=LF or load('Epic').life(env) purge() LF:step(1/fps,'base',V3(math.sin(a)*r,150-u*70,math.cos(a)*r-10)) add(camT(V3(math.sin(a)*r,150-u*70,math.cos(a)*r-10),V3(0,-6,-10)),46,{sky=DAY}) end
elseif mode=="storm" then
 local St=load("Storm") local kinds=string.split(process.args[3],",") harbor(16) out.static=ser(parts) parts={}
 local D=tonumber(process.args[4]) or 6 local W=load("Fx") local t=0
 for _,k in kinds do parts={} local s=St.new(k,env,V3(0,0,0)) for i=0,D*fps-1 do local u=i/(D*fps) local a=-.35+u*.7 local eye=V3(math.sin(a)*120,46+u*14,150-u*30) s:step(1/fps*(i<fps and 1.8 or 1),eye) local o=s.out local sk={} for j=1,3 do sk[j]=DAY[j]:Lerp(o.sky[j],o.k) end local cam=s.fx:shaken(camT(eye,V3(0,62,-150)),i/fps) add(cam,66,{sky=sk,flash=o.flash,dark=o.dark*o.k,tint=rb.Color3.new(1,1,1):Lerp(o.tint,o.k),hud={storm=k}}) end s:destroy() end
elseif mode=="throw" then
 local Th,Rv,M=load("Throw"),load("Reveal"),load("Map") local an=tonumber(process.args[3]) or 14 local isl=tonumber(process.args[5]) or 138 local dist=(tonumber(process.args[4]) or 3.4)*400
 local zz=math.floor(dist/400)+1 mapStatic(1,math.min(18,zz+5),true) harbor(4) out.static=ser(parts) parts={}
 local info=I.get(isl) 
 local Cf=load("Config") local SP=tonumber(process.args[7] and process.args[6]) or 0 local v=Th.new(env,{anchor=an,model=Cf.Anchors[an].model,glow=Cf.Anchors[an].glow,launch=H.Launch,luck=135.12}) local me=mk("n_pirate") me.size=native.n_pirate*(6/native.n_pirate.Y)
 local t,go,n,wt=0,nil,0,nil local mult=9.46
 local function sky(z) local W=I.Worlds[z] return {hex(W.sky[1]),hex(W.sky[2]),hex(W.sky[3])},W.night end
 local cs={DAY[1],DAY[2],DAY[3]}
 local function shot(o,hud,rate) local want,ngt=sky(math.max(1,o.zone or 1)) if not o.zone then want=DAY end for j=1,3 do cs[j]=cs[j]:Lerp(want[j],rate or .12) end
  local cs=cs if o.skyC and o.skyK>0 then local nn=load("Fx").night(o.skyC) cs={cs[1]:Lerp(nn[1],o.skyK),cs[2]:Lerp(nn[2],o.skyK),cs[3]:Lerp(nn[3],o.skyK)} end add(o.cam,o.fov,{sky=cs,night=ngt and o.zone,flash=o.flash,invert=o.invert,dark=o.dark,bars=o.bars,bloom=o.bloom,tint=o.tint,hud=hud,manga=o.manga,lights=o.lights,ec=o.skyC and o.skyK>.02 and {o.skyC:ToHex(),f3(o.skyK)} or nil}) local f=out.frames[#out.frames] f.fog={300,2500} f.map=1 end
 repeat n+=1 t+=1/fps
  if v.st=="aim" and t>2.2 and v.out.power>.95 then v:release() go=t+.38 end
  if v.st=="ready" and t>go then local sp for q=1,SP do sp=sp or {} sp[q]=Cf.Specials[q] end v:go({dist=dist,rounds=3,green=.2,orbs=Cf.Orbs(dist),special=sp}) end if v.st=="fly" and v.orbs then v.steer=0 for _,b in v.orbs do if not b.done then v.steer=b.x/22 break end end end
  if v.st=="hook" and not v.pressed and v.needle and v.t>v.needleT+.55 then local off=math.abs((v.needle-v.gm+.5)%1-.5) if off<(v.round==2 and .07 or .03) then v:press() end end
  if v.st=="wait" then wt=wt or t if t-wt>.55 then v:bite({id=isl,m=mult}) end end
  local d=v:step(1/fps) do local lst={} for _,q in LOW do local dz=v.pos.Z-q.cf.Position.Z if dz>-40 and dz<430 then table.insert(lst,q) if not q.on then q.on=true table.insert(parts,q.part) end elseif q.on then q.on=nil local i=table.find(parts,q.part) if i then table.remove(parts,i) end end end load('Epic').props(v,lst) end LF=LF or load('Epic').life(env) do local ey=v.out.cam and v.out.cam.Position if ey then local z=math.clamp(math.floor((M.START-ey.Z)/400)+1,0,18) LF.mid=M.START-(z-.5)*400 LF:step(1/fps,z<1 and 'base' or I.Worlds[z].id,ey) end end me.cf=CF(H.Launch+V3(0,3.2,0))*rb.CFrame.Angles(0,math.pi+(v.out.spin or 0),0) purge()
  local o=v.out shot(o,{st=o.state,power=f3(o.power),zone=o.zone and I.Worlds[o.zone].en,zi=o.zone,luck=o.luck,dist=o.dist and math.floor(o.dist),hook=o.hook and {a=f3(o.hook.a%1),m=f3(o.hook.m),s=f3(o.hook.s),i=o.hook.i,n=o.hook.n,r=o.hook.r},word=o.word and {t=(o.word.r==2 and "PERFECT! " or "")..(o.word.r==0 and "MISS" or o.word.r==2 and "+20% " or "+10% ").. (o.word.r==0 and "" or ""..Th.Names[math.max(1,o.word.n)]),r=o.word.r,age=f3(o.word.age)},mult=o.mult and o.mult>0 and f3(o.mult),mh=o.multHit and f3(v.real-o.multHit),cl=v.st=="fly" and o.gotAt and v.real-o.gotAt<.6 and f3(v.real-o.gotAt) or nil,om=o.omen and o.omen.def and {odds=o.omen.def.odds,c="#"..o.omen.color:ToHex(),en=o.omen.def.en,luck=o.omen.def.luck,b=f3(o.omenT-(o.omen.at or 0)),nm=o.omen.nameAt and f3(o.omenT-o.omen.nameAt)} or nil})
 until d or n>1600 print("throw",n/fps,"s",d,"hits",v.hits,"perfect",v.perfects)
 local G=v.G v:leave()
 local lift=95 local at=V3(0,lift,G.Z) local e2=table.clone(env) e2.set=function(p,cf,s) env.set(p,CF(at)*cf,s) end
 local Sh=load("Show") local odN=Cf.Odds(isl,nil,mult) local basep=parts parts={} local add0=add add=function(...) local k=parts parts=table.clone(parts) for _,p in basep do table.insert(parts,p) end add0(...) parts=k end
 e2.black=function(p) p.neon=true p.sil=true end local od=Sh.Odds(isl,e2,{final=odN,odds=function(i) return Cf.Odds(i) end}) local dn
 repeat n+=1 dn=od:step(1/fps) purge() local o=od.out local hull={} for _,p in parts do if p.sil and p.cf then local h=table.clone(p) h.neon="h" h.size=p.size+V3(1.3,1.3,1.3) h.Color=o.color:Lerp(rb.Color3.new(1,1,1),.6) table.insert(hull,h) end end local keep=parts parts=table.clone(parts) for _,h in hull do table.insert(parts,h) end
  o.zone=zz o.cam=CF(at)*o.cam shot(o,{st="odds",od=o.black<.9 and {w=o.word,n=o.odds,c="#"..o.color:ToHex(),r=o.rar,b=f3(od.real-o.hitAt)} or nil,black=o.black>0 and f3(o.black) or nil,pin=o.pin and f3(o.pin)},1) parts=keep until dn or n>1900 od:destroy() purge() print("odds",n/fps)
 LOFF=at local rv=Rv.new(isl,e2,{mult=mult,lift=lift}) local done
 -- crater stays under the island
 repeat n+=1 done=rv:step(1/fps) purge() local o=rv.out o.zone=zz o.cam=CF(at)*o.cam shot(o,{st="open",title=f3(math.max(0,o.title)),name=info.en,rar=I.RarityInfo[info.rarity].en,rc="#"..I.RarityInfo[info.rarity].color:ToHex(),mk=o.mult>0 and 1 or 0,m=mult,odds=odN,inc=Cf.Short(Cf.Income({id=isl,m=mult,s=1}))},1) until done or n>1900 print("total",n/fps)
end
fs.writeFile("rv_"..process.args[#process.args]..".json",serde.encode("json",out)) local m=0 for _,f in out.frames do m=math.max(m,#f.p) end print(mode,"frames",#out.frames,"max moving",m,"static",out.static and #out.static or 0)
