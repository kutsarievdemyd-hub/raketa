local process=require("@lune/process") local fs=require("@lune/fs") local serde=require("@lune/serde")
local G=require("./game") local D=G.D local me=G.start(process.args[1] or "uk-ua")
local W,H=tonumber(process.args[2]),tonumber(process.args[3]) G.ws.CurrentCamera.ViewportSize=G.rb.Vector2.new(W,H) G.go(6)
local Act=G.game:GetService("ReplicatedStorage").Net.Action
local function act(...) local r local a=table.pack(...) G.task.spawn(function() r=table.pack(Act:InvokeServer(table.unpack(a,1,a.n))) end) G.go(.3) r=r or {} return r[1],r[2] end
act("dev","cash") act("dev","max")
local g=me.PlayerGui.AnchorCinema
local function u(v) return {v.X.Scale,v.X.Offset,v.Y.Scale,v.Y.Offset} end
local function hx(c) return "#"..c:ToHex() end
local function ser(o) local d=D[o] local c=d.class local e={c=c,n=o.Name,k={}}
 if o:IsA("GuiObject") then e.pos,e.size=u(o.Position),u(o.Size) e.a={o.AnchorPoint.X,o.AnchorPoint.Y} e.bg=hx(o.BackgroundColor3) e.bt=o.BackgroundTransparency e.v=o.Visible~=false
  e.rot=o.Rotation if c=="TextLabel" or c=="TextButton" or c=="TextBox" then e.t=o.Text if c=="TextBox" and o.Text=="" then e.t=o.PlaceholderText end e.tc=hx(o.TextColor3) e.al=o.TextXAlignment.Name end end
 if c=="UIGradient" then e.g={} for _,k in o.Color.Keypoints do table.insert(e.g,hx(k.Value)) end elseif c=="UICorner" then e.r=o.CornerRadius.Offset elseif c=="UIStroke" then e.th=o.Thickness e.sc=hx(o.Color) elseif c=="UIScale" then e.s=o.Scale elseif c=="UIGridLayout" then e.cs,e.cp=u(o.CellSize),u(o.CellPadding) elseif c=="UIListLayout" then e.pad=o.Padding.Offset end
 e.lo=(o:IsA("GuiObject") and o.LayoutOrder) or 0 for _,x in d.ch do if c~="ViewportFrame" then table.insert(e.k,(ser(x))) end end do return e end end
local out={}
local function buttons(o) local l={} G.eachDesc(o,function(b) if b.ClassName=="TextButton" and #b:GetChildren()>0 then table.insert(l,b) end end) return l end

local UIS=G.SVC.UserInputService local E=G.rb.Enum
local function key() UIS.InputBegan:Fire({UserInputType=E.UserInputType.Keyboard,KeyCode=E.KeyCode.Space,Position=G.V3(600,400,0)},false) end
local pr for _,p in G.SVC.CollectionService:GetTagged("LocPrompt") do if p.Name=="Open_Throw" then pr=p end end
G.SVC.ProximityPromptService.PromptTriggered:Fire(pr) G.go(1.3) table.insert(out,ser(g)) key() G.go(3.2) table.insert(out,ser(g))
local n=0 local got=0 repeat n+=1 G.frame(1/20) if G.find("PRESS ON GREEN") then got+=1 if got==14 or got==60 then table.insert(out,ser(g)) end if got%9==0 then key() end end until G.find("x2.") or n>1500
table.insert(out,ser(g)) G.go(3.6) table.insert(out,ser(g)) print("n",n)
fs.writeFile("ui_"..W..".json",serde.encode("json",out)) local c=0 for _ in G.problems do c+=1 end print("problems",c)
