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
-- гавань
local GAR={ 18,34,75,96,118,137,157,160,180,200,217,235,259,280,318,360 }
local function harbor(count) for _,q in H.Parts do local p=mk(q.kit) p.cf=q.cf p.size=q.size end
 for i=1,count do local s=H.Slots[i] local base=CF(s.pos)*rb.CFrame.Angles(0,0.5*s.side*-1,0) for _,it in env.island(I.get(GAR[i])) do it.part.cf=base*CF(it.cf.Position*H.IslandScale)*it.cf.Rotation it.part.size=it.size*H.IslandScale if it.tr then it.part.Transparency=it.tr end end
  local pad=mk("b_pad") pad.cf=CF(s.pad+V3(0,.4,0)) pad.size=native.b_pad
  local pts=H.chain(i,s.near and 9 or 17) for k=1,#pts-1 do local a,b=pts[k],pts[k+1] local p=mk("p_fxlink",rb.Color3.fromHex("8a96a8"),false) p.cf=CFW.lookAt((a+b)/2,b)*rb.CFrame.Angles(math.pi/2,(k%2)*math.pi/2,0) p.size=native.p_fxlink*V3(3,(b-a).Magnitude*.62,3) end end end
local function camT(e,l) return CFW.lookAt(e,l) end

local hash=function(v) assert(v==v and math.abs(v)<1e6,"bad number") end
local Th,Rv,Sh,Cf=load("Throw"),load("Reveal"),load("Show"),load("Config")
local ran,bad,peak={},0,0
local a,b=tonumber(process.args[2]),tonumber(process.args[3])
local function chk() local m=0 for _,p in parts do if p.cf and not p.dead then if p.Transparency<.98 then m+=1 end local x,y,z=p.cf.X,p.cf.Y,p.cf.Z hash(x+y+z) hash(p.size.X+p.size.Y+p.size.Z) end end if m>peak then peak=m end parts=(function() local n={} for _,p in parts do if not p.dead then table.insert(n,p) end end return n end)() end
env.weak=process.args[5]=="weak"
if mode=="anchors" then for an=a,b do parts={} local ok,e=xpcall(function() local D=Cf.Anchors[an] local zi=(an-1)%18+1 local dist=zi*400-150 local v=Th.new(env,{anchor=an,model=D.model,glow=D.glow,launch=H.Launch,luck=100}) local t,go,n,wt,d=0,nil,0,nil,nil local F=1/20
 repeat n+=1 t+=F if v.st=="aim" and t>.4 then v:release() go=t+.2 end if v.st=="ready" and t>go then local sp if an%4==0 then sp={Cf.Specials[an//4%10+1]} end v:go({dist=dist,rounds=3,green=.2,orbs=Cf.Orbs(dist),special=sp}) end
 if v.st=="hook" and not v.pressed and v.needle and v.t>v.needleT+.4 then v:press() end if v.st=="wait" then wt=wt or t if t-wt>.4 then v:bite({id=(zi-1)*20+an%20+1,m=20}) end end d=v:step(F) if v.lastStrike then ran[v.lastStrike]=(ran[v.lastStrike] or 0)+1 end if n%3==0 then chk() end until d or n>1200 assert(d,"no end") v:leave() end,function(e) return tostring(e).."\n"..debug.traceback() end) if not ok then bad+=1 print("anchor",an,e) end end
else for id=a,b do parts={} local ok,e=xpcall(function() local rv=Rv.new(id,env,{mult=9,lift=95}) local n,d=0,nil repeat n+=1 d=rv:step(1/20) if n%3==0 then chk() end until d or n>900 assert(d,"no end") end,function(e) return tostring(e).."\n"..debug.traceback() end) if not ok then bad+=1 print("island",id,e) end end end
local r={} for k in ran do table.insert(r,k) end print(mode,a,b,"bad",bad,"peak",peak,#r,"strikes") 
