-- перевірка Kit.lua: «імпортовані» файли повернуті й збільшені, острів має зібратися так само
local fs=require("@lune/fs") local luau=require("@lune/luau") local rb=require("@lune/roblox")
local S="/home/user/raketa/throw-an-anchor/src/" local mods={} local RS=rb.Instance.new("Folder") local ws=rb.Instance.new("Folder")
local function load(n) if mods[n] then return mods[n] end local f=luau.load(fs.readFile(S..n..".lua"),{debugName=n,environment={Color3=rb.Color3,Vector3=rb.Vector3,CFrame=rb.CFrame,Instance=rb.Instance,Enum=rb.Enum,workspace=ws,warn=print,typeof=typeof,game={GetService=function() return {WaitForChild=function(_,k) return RS:FindFirstChild(k) end} end},require=load,script={Parent={WaitForChild=function(_,k) return k end}}}}) mods[n]=f() return mods[n] end
local I=load("Islands") local im=rb.Instance.new("Folder") im.Name="IslandModels" im.Parent=RS
local V=rb.Vector3.new
local function file(names,world,unit,swap) local m=rb.Instance.new("Model") m.Name="kit" m.Parent=im local function add(n,pos,size) local p=rb.Instance.new("Part") p.Name=n p.CFrame=world*rb.CFrame.new(pos*unit)*swap local s=swap:VectorToObjectSpace(size*unit) p.Size=V(math.abs(s.X),math.abs(s.Y),math.abs(s.Z)) p.Parent=m end
 add("REF_O",V(0,0,0),V(2,2,2)) add("REF_X",V(40,0,0),V(2,2,2)) add("REF_Z",V(0,0,40),V(2,2,2)) for i,n in names do add(n[1],V(i*12,0,60),n[2]) end end
local a,b={},{} for _,k in I.Kit do table.insert(a,{"K_"..k[1],V(k[3],k[4],k[5])}) end for i,s in I.Shapes do for j,q in s do if q then table.insert(b,{("S_%d_%d"):format(i-1,j-1),V(q[4],q[5],q[6])}) end end end
file(a,rb.CFrame.new(100,5,-30)*rb.CFrame.Angles(0,math.pi,0),3.571,rb.CFrame.Angles(0,math.pi/2,0)) file(b,rb.CFrame.new(-70,9,3),1,rb.CFrame.Angles(math.pi/2,0,0))
local K=load("Kit") print("missing",#K.missing()) local worst=0 local n=0
for id=1,360,7 do local at=rb.CFrame.new(10,20,30)*rb.CFrame.Angles(0,.6,0) local inf=I.get(id) local m=rb.Instance.new("Folder") for _,it in K.island(inf,m) do K.set(it.part,at*it.cf,it.size) n+=1 if it.role~="fluid" then
 -- кут габаритного куба має збігтися
 local L=it.part.CFrame:Inverse()*(at*it.cf) local hs=it.size/2 local c=L*hs local e=(V(math.abs(c.X),math.abs(c.Y),math.abs(c.Z))-it.part.Size/2).Magnitude worst=math.max(worst,e) end end end print("parts",n,"max error",worst)
