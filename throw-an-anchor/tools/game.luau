-- Імітація Roblox: сервер + клієнт в одному процесі, віртуальний час. Властивості й типи звіряються зі справжньою базою класів.
local fs=require("@lune/fs") local luau=require("@lune/luau") local serde=require("@lune/serde") local rb=require("@lune/roblox") local process=require("@lune/process")
local SRC="/home/user/raketa/throw-an-anchor/src/"
local G_LOW=true local V3=rb.Vector3.new
local problems,pcount={},0
local function problem(s) s=tostring(s) pcount+=1 if not problems[s] then problems[s]=0 print("!! "..s:sub(1,600)) end problems[s]+=1 end
---- час
local T={now=1000} local queue={}
local function run(co,...) local ok,e=coroutine.resume(co,...) if not ok then problem(tostring(e).."\n"..debug.traceback(co)) end end
local task={}
function task.spawn(f,...) local co=type(f)=="thread" and f or coroutine.create(f) run(co,...) return co end
function task.defer(f,...) local co=coroutine.create(f) table.insert(queue,{t=T.now,co=co,a=table.pack(...)}) return co end
function task.delay(d,f,...) local co=coroutine.create(f) table.insert(queue,{t=T.now+d,co=co,a=table.pack(...)}) return co end
function task.wait(d) local s=T.now table.insert(queue,{t=T.now+math.max(d or 0,1/60),co=coroutine.running(),a={n=0},w=s}) return coroutine.yield() end
---- сигнали
local Sig={} Sig.__index=Sig
local function signal() return setmetatable({l={}},Sig) end
function Sig:Connect(f) assert(type(f)=="function","Connect без функції") local c={f=f,on=true} table.insert(self.l,c) c.Disconnect=function() c.on=false end return c end
function Sig:Fire(...) for i=#self.l,1,-1 do if not self.l[i].on then table.remove(self.l,i) end end for _,c in table.clone(self.l) do if c.on then run(coroutine.create(c.f),...) end end end
---- інстанси
local META,D={},setmetatable({},{__mode="k"})
local protos,valid,clean={},{},{} local tags,tagSig={}, {}
local methods={}
local SIGNALS={Activated=1,MouseEnter=1,MouseLeave=1,InputBegan=1,InputEnded=1,InputChanged=1,RenderStepped=1,Heartbeat=1,PlayerAdded=1,PlayerRemoving=1,CharacterAdded=1,OnClientEvent=1,OnServerEvent=1,PromptTriggered=1,PromptGamePassPurchaseFinished=1}
local EXTRA={ -- властивості, яких немає у файловій базі lune, але вони є в Roblox
 ["Camera.ViewportSize"]="Vector2",["ViewportFrame.CurrentCamera"]="Instance",["Part.Position"]="Vector3",["MeshPart.Position"]="Vector3",["SpawnLocation.Position"]="Vector3",["Workspace.CurrentCamera"]="Instance",["Player.Character"]="Instance",["Part.AssemblyLinearVelocity"]="Vector3",
 ["MeshPart.TextureID"]="string",["WeldConstraint.Part0"]="Instance",["WeldConstraint.Part1"]="Instance",["RemoteFunction.OnServerInvoke"]="function",["Players.LocalPlayer"]="Instance",["Player.LocaleId"]="string",["Player.UserId"]="number",["Player.DisplayName"]="string",["Workspace.FallenPartsDestroyHeight"]="number",["TextBox.Text"]="string"}
local function isInst(o) return type(o)=="table" and D[o]~=nil end
local function vtypeof(v) if isInst(v) then return "Instance" end return typeof(v) end
local function proto(c) if protos[c]==nil then local ok,o=pcall(rb.Instance.new,c) protos[c]=ok and o or false if not ok then problem("немає класу "..c) end end return protos[c] end
local children=function(o) return D[o].ch end
local function create(c) local o=setmetatable({},META) D[o]={class=c,p={Name=c},ch={},at={},sig={},tags={},atsig={}} proto(c) return o end
local function detach(o) local d=D[o] if d.parent then local l=D[d.parent].ch local i=table.find(l,o) if i then table.remove(l,i) end end d.parent=nil end
local root
local function inTree(o) while o do if o==root then return true end o=D[o].parent end return false end
local function eachDesc(o,f) for _,c in D[o].ch do f(c) eachDesc(c,f) end end
local function tagEvent(o,kind) local function one(x) for t in D[x].tags do local s=tagSig[t] if s then s[kind]:Fire(x) end end end one(o) eachDesc(o,one) end
local count=0
META.__index=function(o,k)
 local d=D[o]
 if k=="Parent" then return d.parent end if k=="ClassName" then return d.class end
 if methods[k] then return methods[k] end
 local v=d.p[k] if v~=nil then return v end
 if k=="Position" and d.p.CFrame then return d.p.CFrame.Position end
 if SIGNALS[k] or k=="Changed" then d.sig[k]=d.sig[k] or signal() return d.sig[k] end
 for _,c in d.ch do if D[c].p.Name==k then return c end end
 if EXTRA[d.class.."."..k] then return nil end
 if clean[d.class]==nil then local g,x=pcall(rb.Instance.new,d.class) clean[d.class]=g and x or protos[d.class] end local ok,r=pcall(function() return clean[d.class][k] end) if ok then if r~=nil and typeof(r)~="function" then return r end return nil end
 error(k.." is not a valid member of "..d.class.." \""..tostring(d.p.Name).."\"",2)
end
META.__newindex=function(o,k,v)
 local d=D[o]
 if d.dead and k=="Parent" and v~=nil then error("Parent property is locked ("..d.class..")",2) end
 if k=="Parent" then assert(v==nil or isInst(v),"Parent не Instance") local was=inTree(o) detach(o) d.parent=v if v then table.insert(D[v].ch,o) end local is=inTree(o) if is and not was then tagEvent(o,"add") elseif was and not is then tagEvent(o,"rem") end return end
 local t=vtypeof(v) if t=="userdata" or t=="table" then error("дивний тип "..d.class.."."..k,2) end
 local key=d.class.."."..k
 local id=key..":"..t
 if not valid[id] or t=="EnumItem" then
  local want=EXTRA[key]
  if want then if want~=t and v~=nil then error(key.." хоче "..want..", дали "..t,2) end
  else local pv=t=="Instance" and proto(D[v].class) or v local ok,e=pcall(function() protos[d.class][k]=pv end) if not ok and v~=nil then error(key.." = "..tostring(v).." ("..t.."): "..tostring(e),2) end end
  valid[id]=true end
 if t=="number" and v~=v then error("NaN у "..key,2) end
 if t=="CFrame" then local p=v.Position if G_LOW and p.Y<-450 and (d.class=="Part" or d.class=="MeshPart") and d.parent and inTree(o) then problem("деталь нижче -450: "..tostring(d.p.Name)) end if p.X~=p.X or p.Magnitude>1e6 then error("NaN/далеко у "..key,2) end end
 d.p[k]=v
 if d.prsig and d.prsig[k] then d.prsig[k]:Fire() end
end
META.__tostring=function(o) return D[o].p.Name end
function methods:Destroy() if D[self].dead then return end self.Parent=nil local function kill(x) D[x].dead=true for _,c in table.clone(D[x].ch) do kill(c) D[c].parent=nil end D[x].ch={} end kill(self) end
function methods:ClearAllChildren() for _,c in table.clone(D[self].ch) do c:Destroy() end end
function methods:GetChildren() return table.clone(D[self].ch) end
function methods:GetDescendants() local l={} eachDesc(self,function(c) table.insert(l,c) end) return l end
function methods:FindFirstChild(n) for _,c in D[self].ch do if D[c].p.Name==n then return c end end return nil end
function methods:FindFirstChildOfClass(n) for _,c in D[self].ch do if D[c].class==n then return c end end return nil end
function methods:WaitForChild(n,t) local s=T.now while true do local c=methods.FindFirstChild(self,n) if c then return c end if T.now-s>(t or 20) then if t then return nil end error("вічне очікування "..n) end task.wait() end end
function methods:IsA(c) local k=D[self].class if k==c then return true end local pr=protos[k] return pr and pr:IsA(c) end
function methods:Clone() local d=D[self] local o=create(d.class) D[o].p=table.clone(d.p) D[o].at=table.clone(d.at) for _,c in d.ch do c:Clone().Parent=o end return o end
local OKAT={string=1,number=1,boolean=1,Vector3=1,CFrame=1,Color3=1,["nil"]=1}
function methods:SetAttribute(k,v) assert(OKAT[typeof(v)],"атрибут "..k.." типу "..typeof(v)) local d=D[self] if d.at[k]==v then return end d.at[k]=v if d.atsig[k] then d.atsig[k]:Fire() end end
function methods:GetAttribute(k) return D[self].at[k] end
function methods:GetAttributeChangedSignal(k) local d=D[self] d.atsig[k]=d.atsig[k] or signal() return d.atsig[k] end
function methods:GetPropertyChangedSignal(k) local d=D[self] d.prsig=d.prsig or {} d.prsig[k]=d.prsig[k] or signal() return d.prsig[k] end
function methods:AddTag(t) D[self].tags[t]=true if inTree(self) and tagSig[t] then tagSig[t].add:Fire(self) end end
function methods:PivotTo(cf) if D[self].class=="Model" then for _,c in D[self].ch do if c:IsA("BasePart") then c.CFrame=cf end end else self.CFrame=cf end end
function methods:Play() end
---- сервіси
local services={}
root=create("Folder") D[root].p.Name="game"
local SVC={}
local function svc(n) if services[n] then return services[n] end local cls=n local o=setmetatable({},META) D[o]={class=cls,p={Name=n},ch={},at={},sig={},tags={},atsig={}} local g=rb.Instance.new("DataModel") local ok,p=pcall(function() return g:GetService(n) end) protos[cls]=ok and p or false services[n]=o o.Parent=root return o end
SVC.CollectionService={GetTagged=function(_,t) local l={} eachDesc(root,function(c) if D[c].tags[t] then table.insert(l,c) end end) return l end,GetInstanceAddedSignal=function(_,t) tagSig[t]=tagSig[t] or {add=signal(),rem=signal()} return tagSig[t].add end,GetInstanceRemovedSignal=function(_,t) tagSig[t]=tagSig[t] or {add=signal(),rem=signal()} return tagSig[t].rem end}
SVC.TweenService={Create=function(_,o,info,goal) for k,v in goal do assert(vtypeof(o[k])==vtypeof(v),"Tween "..k) end return {Play=function() task.delay(info.time,function() for k,v in goal do if not D[o].dead then o[k]=v end end end) end} end}
SVC.Debris={AddItem=function(_,o,t) task.delay(t,function() o:Destroy() end) end}
SVC.HttpService={GenerateGUID=function() return "job1" end}
SVC.RunService={RenderStepped=signal(),IsStudio=function() return true end}
SVC.StarterGui={SetCoreGuiEnabled=function(_,a,b) assert(typeof(a)=="EnumItem" and type(b)=="boolean") end}
SVC.UserInputService={InputBegan=signal(),InputEnded=signal(),InputChanged=signal(),IsKeyDown=function() return false end}
SVC.ProximityPromptService={PromptTriggered=signal()}
SVC.MarketplaceService={PromptGamePassPurchaseFinished=signal()}
local function plain(v,path) local t=type(v) if t=="table" then if isInst(v) then error("Instance у збереженні "..path) end local n=0 for k,x in v do n+=1 plain(x,path.."."..tostring(k)) end if #v>0 and #v~=n then error("змішана таблиця у збереженні "..path) end elseif t=="number" then assert(v==v and math.abs(v)<math.huge,"inf у збереженні "..path) elseif t~="string" and t~="boolean" then error("тип "..t.." у "..path) end end
local function deep(v) if type(v)~="table" or isInst(v) then return v end local r={} for k,x in v do r[k]=deep(x) end return r end
local STORES={}
local function ds(n) STORES[n]=STORES[n] or {} local s=STORES[n] return {UpdateAsync=function(_,k,f) task.wait(.1) local r=f(deep(s[k])) if r~=nil then plain(r,k) s[k]=deep(r) end return r end,SetAsync=function(_,k,v) assert(v%1==0) s[k]=v end,GetSortedAsync=function() return {GetCurrentPage=function() local l={} for k,v in s do table.insert(l,{key=k,value=v}) end table.sort(l,function(a,b) return a.value>b.value end) return l end} end} end
SVC.DataStoreService={GetDataStore=function(_,n) return ds(n) end,GetOrderedDataStore=function(_,n) return ds(n) end}
local Players=svc("Players") local plist={}
methods.GetPlayers=function() return table.clone(plist) end methods.GetNameFromUserIdAsync=function(_,id) return "Name"..id end
methods.RequestStreamAroundAsync=function() end
local ws=svc("Workspace") methods.GetServerTimeNow=function() return T.now end
local cam=create("Camera") cam.ViewportSize=rb.Vector2.new(1280,720) cam.CFrame=rb.CFrame.new(0,30,60) cam.Parent=ws ws.CurrentCamera=cam
local closers={}
local game=setmetatable({GetService=function(_,n) return SVC[n] or svc(n) end,JobId="",CreatorType=rb.Enum.CreatorType.User,CreatorId=1,BindToClose=function(_,f) table.insert(closers,f) end},{})
---- мережа
local LAG=.05
local function netcheck(v,p) if type(v)=="table" and not isInst(v) then assert(getmetatable(v)==nil,"метатаблиця через мережу") local n,arr=0,#v for k,x in v do n+=1 if type(k)~="string" and arr==0 then error("діри/числові ключі через мережу "..p) end netcheck(x,p.."."..tostring(k)) end if arr>0 and n~=arr then error("змішана таблиця через мережу "..p) end elseif type(v)=="function" then error("функція через мережу") end end
local function wire(...) local a=table.pack(...) for i=1,a.n do netcheck(a[i],"арг"..i) a[i]=deep(a[i]) end return a end
methods.FireClient=function(self,pl,...) assert(isInst(pl) and D[pl].class=="Player") local a=wire(...) if pl~=Players.LocalPlayer then return end task.delay(LAG,function() D[self].sig.OnClientEvent:Fire(table.unpack(a,1,a.n)) end) end
methods.FireAllClients=function(self,...) local a=wire(...) task.delay(LAG,function() D[self].sig.OnClientEvent:Fire(table.unpack(a,1,a.n)) end) end
methods.FireServer=function(self,...) local a=wire(...) task.delay(LAG,function() D[self].sig.OnServerEvent:Fire(Players.LocalPlayer,table.unpack(a,1,a.n)) end) end
methods.InvokeServer=function(self,...) local a=wire(...) task.wait(LAG) local r=wire(self.OnServerInvoke(Players.LocalPlayer,table.unpack(a,1,a.n))) task.wait(LAG) return table.unpack(r,1,r.n) end
---- середовище скриптів
local CFW=setmetatable({lookAt=function(a,b,u) local z=(a-b).Unit local up=u or V3(0,1,0) if math.abs(z:Dot(up))>.9999 then up=V3(1,0,0) end local x=up:Cross(z).Unit local y=z:Cross(x) return rb.CFrame.new(a.X,a.Y,a.Z,x.X,y.X,z.X,x.Y,y.Y,z.Y,x.Z,y.Z,z.Z) end},{__index=rb.CFrame})
local Rng={} Rng.__index=Rng function Rng:NextNumber(a,b) local r=math.random() return a and a+(b-a)*r or r end function Rng:NextInteger(a,b) return math.random(a,b) end
local warns={}
local ENV
local modcache={} local SOURCES={} for _,n in {"Server","Client","Config","Islands","IslandData","Harbor","Kit","Fx","Reveal","Throw","Storm","Map","Show","Epic"} do SOURCES[n]=fs.readFile(SRC..n..".lua") end
local function runScript(name,obj) local en=table.clone(ENV) en.script=obj return luau.load(SOURCES[name],{debugName=name,environment=en}) end
ENV={game=game,workspace=ws,task=task,typeof=vtypeof,Vector3=rb.Vector3,Vector2=rb.Vector2,CFrame=CFW,Color3=rb.Color3,Font=rb.Font,UDim=rb.UDim,UDim2=rb.UDim2,ColorSequence=rb.ColorSequence,ColorSequenceKeypoint=rb.ColorSequenceKeypoint,NumberSequence=rb.NumberSequence,NumberSequenceKeypoint=rb.NumberSequenceKeypoint,NumberRange=rb.NumberRange,Enum=rb.Enum,
 Random={new=function() return setmetatable({},Rng) end},TweenInfo={new=function(t) return {time=t} end},Instance={new=function(c,p) local o=create(c) if p then o.Parent=p end return o end},
 os=setmetatable({clock=function() return T.now end,time=function() return 1.78e9//1+math.floor(T.now) end},{__index=os}),
 warn=function(...) problem("warn "..table.concat({...}," ")) end,print=function(...) print("[гра]",...) end,
 coroutine=coroutine,math=math,string=string,table=table,pairs=pairs,ipairs=ipairs,next=next,pcall=pcall,xpcall=xpcall,error=error,assert=assert,select=select,tostring=tostring,tonumber=tonumber,type=type,unpack=table.unpack,setmetatable=setmetatable,getmetatable=getmetatable,debug=debug,
 require=function(o) if modcache[o] then return modcache[o] end local n=o.Name local r=runScript(n,o)() modcache[o]=r return r end}
---- будова світу
local RS=svc("ReplicatedStorage") local AM=create("Folder") AM.Name="AnchorModules" AM.Parent=RS
for _,n in {"Config","Islands","IslandData","Harbor","Kit","Fx","Reveal","Throw","Storm","Map","Show","Epic"} do local m=create("ModuleScript") m.Name=n m.Parent=AM end
local IM=create("Folder") IM.Name="IslandModels" IM.Parent=RS
for f,l in serde.decode("json",fs.readFile("glb.json")) do local m=create("Model") m.Name=f m.Parent=IM for _,e in l do local p=create("MeshPart") p.Name=e[1] p.CFrame=rb.CFrame.new(e[2][1],e[2][2],e[2][3]) p.Size=V3(e[3][1],e[3][2],e[3][3]) p.Parent=m end end
local function human(pl) local c=create("Model") c.Name=pl.Name for _,n in {"HumanoidRootPart","UpperTorso"} do local p=create("Part") p.Name=n p.CFrame=rb.CFrame.new(0,302,700) p.Parent=c end create("Humanoid").Parent=c c.Parent=ws pl.Character=c pl.CharacterAdded:Fire(c) end
local function addPlayer(id,name,loc) local pl=create("Player") pl.Name=name pl.DisplayName=name pl.UserId=id pl.LocaleId=loc create("PlayerGui").Parent=pl local ps=create("Folder") ps.Name="PlayerScripts" ps.Parent=pl local pm=create("ModuleScript") pm.Name="PlayerModule" pm.Parent=ps modcache[pm]={GetControls=function() return {Enable=function() end,Disable=function() end} end} pl.Parent=Players table.insert(plist,pl) return pl end
local G={T=T,game=game,D=D,V3=V3,ws=ws,Players=Players,SVC=SVC,rb=rb,ENV=ENV,task=task,problems=problems,problem=problem,STORES=STORES,closers=closers,create=create,eachDesc=eachDesc}
function G.start(locale) local me=addPlayer(1,"Tester",locale) Players.LocalPlayer=me local s=create("Script") s.Name="Server" task.spawn(runScript("Server",s)) task.spawn(function() Players.PlayerAdded:Fire(me) end) human(me) local ls=create("LocalScript") ls.Name="Client" task.spawn(runScript("Client",ls)) G.me=me return me end
function G.second() local p=addPlayer(2,"Friend","en-us") Players.PlayerAdded:Fire(p) human(p) return p end
function G.leave(p) table.remove(plist,table.find(plist,p)) p.Parent=nil Players.PlayerRemoving:Fire(p) end
-- один кадр
function G.frame(dt) T.now+=dt local due={} for i=#queue,1,-1 do if queue[i].t<=T.now+1e-9 then table.insert(due,table.remove(queue,i)) end end table.sort(due,function(a,b) return a.t<b.t end) for _,q in due do if q.w then run(q.co,T.now-q.w) else run(q.co,table.unpack(q.a,1,q.a.n)) end end SVC.RunService.RenderStepped:Fire(dt) end
function G.go(sec,dt,each) dt=dt or 1/20 for _=1,math.ceil(sec/dt) do G.frame(dt) if each then each() end end end
function G.find(txt) local r eachDesc(G.me.PlayerGui,function(o) if D[o].class=="TextLabel" and o.Text and string.find(o.Text,txt,1,true) then r=o end end) return r end
return G
