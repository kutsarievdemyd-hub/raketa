local process=require("@lune/process")
local G=require("./game") local D=G.D
local me=G.start(process.args[1] or "uk-ua")
local t0=os.clock()
local function st(s) print(("%.1fs  %s"):format(os.clock()-t0,s)) end
G.go(6) st("вхід") 
local env=G.ENV local Net=G.game:GetService("ReplicatedStorage"):FindFirstChild("Net") local Act,Ev=Net:FindFirstChild("Action"),Net:FindFirstChild("Event")
local core,items Ev.OnClientEvent:Connect(function(w,a) if w=="core" then core=a elseif w=="items" then items=a end end)
local function act(...) local r local a=table.pack(...) G.task.spawn(function() r=table.pack(Act:InvokeServer(table.unpack(a,1,a.n))) end) G.go(.3) return r and r[1],r and r[2] end
local function count() local n=0 G.eachDesc(G.game:GetService("Workspace"),function(o) if o:IsA("BasePart") then n+=1 end end) return n end
print("деталей у світі",count())
-- кидок: натискання через справжній ввід
local UIS=G.SVC.UserInputService local E=G.rb.Enum
local function key() UIS.InputBegan:Fire({UserInputType=E.UserInputType.Keyboard,KeyCode=E.KeyCode.Space,Position=G.V3(600,400,0)},false) end
local function throwOnce(lose) local pr for _,p in G.SVC.CollectionService:GetTagged("LocPrompt") do if p.Name=="Open_Throw" then pr=p end end assert(pr,"нема кнопки кидка")
 G.go(.5) G.SVC.ProximityPromptService.PromptTriggered:Fire(pr) local cine=me.PlayerGui.AnchorCinema local n,f=0,0 local t=G.T.now
 local hud=me.PlayerGui.AnchorGui.Hud G.go(.2) assert(not hud.Visible,"кидок не почався")
 while not hud.Visible and n<4000 do n+=1 if n>14 and n%4==0 and not (lose and n>30) then key() end UIS.InputChanged:Fire({UserInputType=E.UserInputType.MouseMovement,KeyCode=E.KeyCode.Unknown,Position=G.V3(640+300*math.sin(n*.05),300,0)}) G.frame(1/20) end
 assert(hud.Visible,"кидок не завершився") return G.T.now-t end
print("тривалість кидка",throwOnce()) st("1-й кидок") G.go(1) print("островів",#items,"перший",items[1] and items[1].id)
act("dev","cash") act("dev","max") act("dev","cash") act("dev","cash")
for i=1,3 do act("buySlot") end
print("кидок",throwOnce(),"програш",throwOnce(true)) G.go(1) print("островів",#items) st("ще 2 кидки")
for i=1,5 do act("dev","special",i) print("рідкісний",i,throwOnce()) end st("рідкісні кидки")
for i=1,6 do act("dev","island",40+i) end act("dev","island",50) act("dev","island",50) act("dev","island",50) G.go(3) print("островів",#items,"слотів",core.slots,"дохід",core.rate,"деталей",count())
-- усі вікна й усі кнопки в них
local gui=me.PlayerGui.AnchorGui
local function buttons(o) local l={} G.eachDesc(o,function(b) if b.ClassName=="TextButton" and #b:GetChildren()>0 then table.insert(l,b) end end) return l end
local side=buttons(gui.Hud) print("кнопок на екрані",#side)
local pressed=0
for _,b in side do local lab="" for _,c in b:GetChildren() do if c.ClassName=="TextLabel" then lab=lab..c.Text.." " end end
 if not string.find(lab,"КИДАЙ") and not string.find(lab,"THROW") then
  b.Activated:Fire() G.go(.4) local win for _,c in gui:GetChildren() do if c.ClassName=="Frame" and c.Active==true and c~=gui.Hud then win=c end end
  if win then local n=#buttons(win) print("вікно",lab,"кнопок",n) for i=1,math.min(n,24) do local l=buttons(win) if l[i] and win.Parent and i~=1 then l[i].Activated:Fire() pressed+=1 G.go(.35) if not gui.Hud.Visible then local k=0 while not gui.Hud.Visible and k<1500 do k+=1 if k%4==0 then key() end G.frame(1/20) end end if not win.Parent then b.Activated:Fire() G.go(.3) for _,c in gui:GetChildren() do if c.ClassName=="Frame" and c.Active==true and c~=gui.Hud then win=c end end end end end
   local l=buttons(win) if l[1] and win.Parent then l[1].Activated:Fire() end G.go(.3) end end end
st("вікна, натиснуто "..pressed)
-- шторми
for i=1,6 do act("dev","storm",i) G.go(9) print("шторм",G.ws:GetAttribute("Storm"),"деталей",count()) end st("шторми")
-- сусід, збір грошей, код, збереження
local f=G.second() G.go(3) print("деталей із сусідом",count())
local pad for _,p in G.SVC.CollectionService:GetTagged("CollectPad") do if p:GetAttribute("Owner")==1 and p:GetAttribute("Slot")==1 then pad=p end end
local c0=me:GetAttribute("Cash") me.Character:PivotTo(G.rb.CFrame.new(pad.Position+G.V3(0,3,0))) G.go(2) print("зібрано",me:GetAttribute("Cash")>c0)
me.Character:PivotTo(G.rb.CFrame.new(0,1300,0)) G.go(1) print("порятунок із хмар",me.Character.HumanoidRootPart.Position.Y>1490)
for k in env.require(G.game:GetService("ReplicatedStorage").AnchorModules.Config).Codes do print("код",k,act("code",k),"вдруге",act("code",k)) end
print("rebirth",act("dev","cash"),act("rebirth")) G.leave(f) G.go(1) print("після виходу сусіда",count())
do local c=0 for _,root in {me.PlayerGui,G.ws} do G.eachDesc(root,function(o) if (o.ClassName=="TextLabel" or o.ClassName=="TextButton") and string.find(o.Text or "","[\208\209]") then c+=1 print("кирилиця",o.Text) end end) end print("українських написів",c) end G.leave(me) G.go(2) local n=0 for k,v in G.STORES do for a,b in v do n+=1 end end print("записів",n) 
local tot=0 for k,v in G.problems do tot+=1 end print("ПРОБЛЕМ:",tot) st("кінець")
local cyr=0 for _,root in {me.PlayerGui,G.ws} do G.eachDesc(root,function(o) if (o.ClassName=="TextLabel" or o.ClassName=="TextButton") and string.find(o.Text or "","[\208\209]") then cyr+=1 print("кирилиця:",o.Text) end end) end print("українських написів у грі",cyr)
