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
local function ser(list) local fr={} for _,p in list do if p.cf and p.Transparency<0.985 and not p.dead then local e={p.key,p.Color and p.Color:ToHex() or 0,p.neon and 1 or 0,f3(p.Transparency)} for _,v in {p.cf:GetComponents()} do assert(v==v,"NaN "..p.key) table.insert(e,f3(v)) end table.insert(e,f3(p.size.X)) table.insert(e,f3(p.size.Y)) table.insert(e,f3(p.size.Z)) table.insert(fr,e) end end return fr end
local function purge() local n={} for _,p in parts do if not p.dead then table.insert(n,p) end end parts=n end
-- гавань
local GAR={ 18,34,75,96,118,137,157,160,180,200,217,235,259,280,318,360 }
local function harbor(count) for _,q in H.Parts do local p=mk(q.kit) p.cf=q.cf p.size=q.size end
 for i=1,count do local s=H.Slots[i] local base=CF(s.pos)*rb.CFrame.Angles(0,0.5*s.side*-1,0) for _,it in env.island(I.get(GAR[i])) do it.part.cf=base*CF(it.cf.Position*H.IslandScale)*it.cf.Rotation it.part.size=it.size*H.IslandScale if it.tr then it.part.Transparency=it.tr end end
  local pad=mk("b_pad") pad.cf=CF(s.pad+V3(0,.4,0)) pad.size=native.b_pad
  local pts=H.chain(i,s.near and 9 or 17) for k=1,#pts-1 do local a,b=pts[k],pts[k+1] local p=mk("p_fxlink",rb.Color3.fromHex("8a96a8"),false) p.cf=CFW.lookAt((a+b)/2,b)*rb.CFrame.Angles(math.pi/2,(k%2)*math.pi/2,0) p.size=native.p_fxlink*V3(3,(b-a).Magnitude*.62,3) end end end
local function camT(e,l) return CFW.lookAt(e,l) end
local out={frames={}}
local function add(cam,fov,x) local c={cam:GetComponents()} for i,v in c do c[i]=f3(v) end local f={p=ser(parts),cam=c,fov=f3(fov),sky=1,flash=f3(x.flash or 0),inv=f3(x.invert or 0),bloom=f3(x.bloom or .55),dark=f3(x.dark or 0),title=0,mult=0,bars=f3(x.bars or 0),tint=(x.tint or rb.Color3.new(1,1,1)):ToHex(),sk={},hud=x.hud,night=x.night} for i=1,3 do f.sk[i]="#"..x.sky[i]:ToHex() end table.insert(out.frames,f) end
local hex=rb.Color3.fromHex
local DAY={hex"1f7fe8",hex"6cc4ff",hex"d8f2ff"}
if mode=="base" then
 harbor(16) out.static=ser(parts) parts={}
 local T=tonumber(process.args[3]) or 8
 for i=0,T*fps-1 do local u=i/(T*fps) local a=.5+u*1.9 local r=330-u*60 add(camT(V3(math.sin(a)*r,150-u*70,math.cos(a)*r-10),V3(0,-6,-10)),46,{sky=DAY}) end
elseif mode=="storm" then
 local St=load("Storm") local kinds=string.split(process.args[3],",") harbor(16) out.static=ser(parts) parts={}
 local D=tonumber(process.args[4]) or 6 local W=load("Fx") local t=0
 for _,k in kinds do parts={} local s=St.new(k,env,V3(0,0,0)) for i=0,D*fps-1 do local u=i/(D*fps) local a=-.35+u*.7 local eye=V3(math.sin(a)*120,46+u*14,150-u*30) s:step(1/fps*(i<fps and 1.8 or 1),eye) local o=s.out local sk={} for j=1,3 do sk[j]=DAY[j]:Lerp(o.sky[j],o.k) end local cam=s.fx:shaken(camT(eye,V3(0,62,-150)),i/fps) add(cam,66,{sky=sk,flash=o.flash,dark=o.dark*o.k,tint=rb.Color3.new(1,1,1):Lerp(o.tint,o.k),hud={storm=k}}) end s:destroy() end
elseif mode=="throw" then
 local Th=load("Throw") harbor(8) out.static=ser(parts) parts={} local an=tonumber(process.args[3]) or 14 local isl=tonumber(process.args[5]) or 138 local dist=tonumber(process.args[4]) or 3.4
 local info=I.get(isl) local GL={"ffb27a","b7ff8a","ffffff","ffe6a8","6ff7ff","c9f6ff","ffd0e8","ff9a2e","8ff3ff","a45cff","ff2fd0","43c7b0","fff3b0","5cf2ff","ffffff"}
 local v=Th.new(env,{anchor=an,glow=hex(GL[an]),launch=H.Launch}) local me=mk("n_pirate") me.size=native.n_pirate*(6/native.n_pirate.Y)
 local t,go,n=0,nil,0 local tapn=0 local last
 repeat n+=1 t+=1/fps
  if v.st=="aim" and t>3.1 and v.out.power>.93 then v:release() go=t+.35 end
  if v.st=="ready" and t>go then v:go({dist=dist,rings=math.floor(dist*2.2),seed=7}) end
  if v.st=="fly" and v.rings then local q=v.out.prog or 0 for _,r in v.rings do if r.q>q then v.steer=r.x/28 break end end end
  if v.st=="hook" and not v.hookHit and (v.hk or 0)>=(v.hookI==2 and .72 or .79) and t>0 and v.t>=v.hookT then last=({[0]="MISS","GOOD","PERFECT!"})[v:press()] v.lab=v.t end
  if v.st=="wait" then waitT=(waitT or t) if t-waitT>.5 then v:bite({id=isl,ratio=1.1,color=I.RarityInfo[info.rarity].color}) end end
  if v.st=="tug" and n%4==0 then v:tap() end
  local d=v:step(1/fps) me.cf=CF(H.Launch+V3(0,3.2,0))*rb.CFrame.Angles(0,v.st=="aim" and -(v.out.spin or 0) or 0,0) purge()
  local o=v.out local sk={} for j=1,3 do sk[j]=o.sky and DAY[j]:Lerp(o.sky[j],o.skyK) or DAY[j] end
  add(o.cam,o.fov,{sky=sk,night=o.night and o.skyK>.5,flash=o.flash,invert=o.invert,dark=o.dark,bars=o.bars,bloom=o.bloom,tint=o.tint,hud={st=o.state,power=f3(o.power),world=o.world and I.Worlds[o.world].uk,wt=o.worldAt and f3(v.t-o.worldAt),rings=o.rings,rt=o.ringAt and f3(v.t-o.ringAt),combo=o.combo,hk=o.hook and f3(o.hook.k),hi=o.hook and o.hook.i,lab=last,lt=v.lab and f3(v.t-v.lab),p=o.p and f3(o.p),dist=o.prog and math.floor(o.prog*dist*400)}})
 until d or n>1400 print("throw",n/fps,"s",d,"rings",v.ringsGot,"/",#v.rings,"perfect",v.perfects)
end
fs.writeFile("rv_"..process.args[#process.args]..".json",serde.encode("json",out)) local m=0 for _,f in out.frames do m=math.max(m,#f.p) end print(mode,"frames",#out.frames,"max moving",m,"static",out.static and #out.static or 0)
