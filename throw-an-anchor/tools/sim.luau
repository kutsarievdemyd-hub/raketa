local fs=require("@lune/fs") local luau=require("@lune/luau") local serde=require("@lune/serde") local rb=require("@lune/roblox") local process=require("@lune/process")
local CFW={new=rb.CFrame.new,Angles=rb.CFrame.Angles,identity=rb.CFrame.new(),lookAt=function(a,b,u) local z=(a-b).Unit local up=u or rb.Vector3.new(0,1,0) if math.abs(z:Dot(up))>.9999 then up=rb.Vector3.new(1,0,0) end local x=up:Cross(z).Unit local y=z:Cross(x) return rb.CFrame.new(a.X,a.Y,a.Z,x.X,y.X,z.X,x.Y,y.Y,z.Y,x.Z,y.Z,z.Z) end}
local S="/home/user/raketa/throw-an-anchor/src/" local mods={}
local function load(n) if mods[n] then return mods[n] end local f=luau.load(fs.readFile(S..n..".lua"),{debugName=n,environment={Color3=rb.Color3,Vector3=rb.Vector3,CFrame=CFW,typeof=rb and function(x) return typeof(x) end,require=load,script={Parent={WaitForChild=function(_,k) return k end}}}}) mods[n]=f() return mods[n] end
local I,R=load("Islands"),load("Reveal")
local native={} for _,k in I.Kit do native[k[1]]=rb.Vector3.new(k[3],k[4],k[5]) end
local id=tonumber(process.args[1]) or 138 local fps=tonumber(process.args[2]) or 30
local parts={}
local function mk(key,color,neon) local p={Transparency=0,Color=color,key=key,neon=neon,Destroy=function() end} table.insert(parts,p) return p end
local env={native=function(n) return native[n] end}
function env.mesh(n,color,neon) local fx=n:sub(1,2)=="fx" local key=fx and "p_"..n or n assert(native[key],key) local p=mk(key,color,neon) p.n=native[key] p.fx=fx return p end
function env.set(p,cf,size) if type(size)=="number" then size=p.n*size elseif p.fx then size=p.n*size end p.cf=cf p.size=size end
local snd={} env.sound=function(...) table.insert(snd,{...}) end
function env.island(info) local l={}
 for j,b in I.Shapes[info.shape+1] do if b then local p=mk("S_"..info.shape.."_"..(j-1),rb.Color3.fromHex(info.palette[j]),j==4 and info.w.id=="inferno") table.insert(l,{part=p,cf=rb.CFrame.new(b[1],b[2],b[3]),size=rb.Vector3.new(b[4],b[5],b[6]),role="land"}) end end
 local f=I.Fluid[info.shape] if f then local p=mk("F_"..info.shape,rb.Color3.fromHex(info.w.fluid),info.w.glow) table.insert(l,{part=p,cf=rb.CFrame.new(),size=rb.Vector3.new(1,1,1),role="fluid",tr=info.w.glow and 0 or .15}) end
 for _,q in info.parts do table.insert(l,{part=mk(q.kit[1]),cf=rb.CFrame.new(q.pos)*rb.CFrame.Angles(0,q.rot,0),size=rb.Vector3.new(q.kit[3],q.kit[4],q.kit[5])*q.scale,role="prop"}) end return l end
if process.args[3]=="all" then -- перевірка всіх островів без запису
 local worst,mx=0,0 local t0=os.clock() for i=1,360 do parts={} local v=R.new(i,env,{}) local n=0 repeat n+=1 local d=v:step(1/12) for _,p in parts do if p.cf and p.Transparency<1 then local q=p.cf.Position assert(q.X==q.X and q.Y==q.Y and p.size.X==p.size.X,"NaN "..i.." "..p.key) end end until d or n>600 assert(n<600) mx=math.max(mx,#parts) worst=math.max(worst,v.duration) end print("360 ok, max parts",mx,"longest",worst,"time",os.clock()-t0,"sounds",#snd) return end
local rv=R.new(id,env,{mult=9.46}) local out={frames={},id=id,info={en=rv.info.en,uk=rv.info.uk,w=rv.info.w.uk,sky=rv.info.w.sky,r=rv.r,rar=I.RarityInfo[rv.r].uk,col=rv.color:ToHex(),night=rv.info.w.night,mult=rv.mult},marks={TA=rv.TA,TF=rv.TF,TC=rv.TC,T0=rv.T0,TS=rv.TS,TL=rv.TL,dur=rv.duration}}
local function f3(x) return math.round(x*1000)/1000 end
local n=0 repeat n+=1 local done=rv:step(1/fps) local fr={} for _,p in parts do if p.cf and p.Transparency<0.985 then local c={p.cf:GetComponents()} local e={p.key,p.Color and p.Color:ToHex() or 0,p.neon and 1 or 0,f3(p.Transparency)} for _,v in c do table.insert(e,f3(v)) end table.insert(e,f3(p.size.X)) table.insert(e,f3(p.size.Y)) table.insert(e,f3(p.size.Z)) table.insert(fr,e) end end
 local o=rv.out local c={o.cam:GetComponents()} for i,v in c do c[i]=f3(v) end table.insert(out.frames,{p=fr,cam=c,fov=f3(o.fov),sky=f3(o.sky),flash=f3(o.flash),inv=f3(o.invert),bloom=f3(o.bloom),dark=f3(o.dark),title=f3(o.title),mult=f3(o.mult),bars=f3(o.bars),tier=o.tier,tint=o.tint:ToHex()}) until done or n>900
fs.writeFile("rv_"..id..".json",serde.encode("json",out)) local m=0 for _,f in out.frames do m=math.max(m,#f.p) end print(id,rv.info.uk,"frames",#out.frames,"max visible",m,"parts",#parts)
