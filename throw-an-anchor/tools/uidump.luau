local process=require("@lune/process") local fs=require("@lune/fs") local serde=require("@lune/serde")
local G=require("./game") local D=G.D local me=G.start("en-us")
local W,H=tonumber(process.args[1]),tonumber(process.args[2]) G.ws.CurrentCamera.ViewportSize=G.rb.Vector2.new(W,H) G.go(6)
local Act=G.game:GetService("ReplicatedStorage").Net.Action
local function act(...) local r local a=table.pack(...) G.task.spawn(function() r=table.pack(Act:InvokeServer(table.unpack(a,1,a.n))) end) G.go(.3) r=r or {} return r[1],r[2] end
act("dev","cash") act("dev","max") act("dev","cash") act("dev","cash") for i=1,4 do act("buySlot") end
for _,i in {20,19,137,220,75,280,300,300,300,159,360} do act("dev","island",i) end
local g=me.PlayerGui.AnchorGui
local function u(v) return {v.X.Scale,v.X.Offset,v.Y.Scale,v.Y.Offset} end
local function hx(c) return "#"..c:ToHex() end
local function ser(o) local d=D[o] local c=d.class local e={c=c,n=o.Name,k={}}
 if o:IsA("GuiObject") then e.pos,e.size=u(o.Position),u(o.Size) e.a={o.AnchorPoint.X,o.AnchorPoint.Y} e.bg=hx(o.BackgroundColor3) e.bt=o.BackgroundTransparency e.v=o.Visible~=false
  if c=="TextLabel" or c=="TextButton" or c=="TextBox" then e.t=o.Text if c=="TextBox" and o.Text=="" then e.t=o.PlaceholderText end e.tc=hx(o.TextColor3) e.tt=o.TextTransparency e.al=o.TextXAlignment.Name end end
 if c=="UIGradient" then e.g={} e.gt={} for _,k in o.Color.Keypoints do table.insert(e.g,hx(k.Value)) table.insert(e.gt,k.Time) end elseif c=="UICorner" then e.r=o.CornerRadius.Offset elseif c=="UIStroke" then e.th=o.Thickness e.sc=hx(o.Color) elseif c=="UIScale" then e.s=o.Scale elseif c=="UIGridLayout" then e.cs,e.cp=u(o.CellSize),u(o.CellPadding) elseif c=="UIListLayout" then e.pad=o.Padding.Offset end
 e.lo=(o:IsA("GuiObject") and o.LayoutOrder) or 0 for _,x in d.ch do if c~="ViewportFrame" then table.insert(e.k,(ser(x))) end end do return e end end
local out={}
local function buttons(o) local l={} G.eachDesc(o,function(b) if b.ClassName=="TextButton" and #b:GetChildren()>0 then table.insert(l,b) end end) return l end
G.go(4) table.insert(out,ser(g)) 
for i=1,8 do local b=buttons(g.Hud)[i] b.Activated:Fire() G.go(5) table.insert(out,ser(g)) local w for _,c in g:GetChildren() do if c.Active==true and c.ClassName=="Frame" and c.Name~="Hud" then w=c end end if w then buttons(w)[1].Activated:Fire() end G.go(.3) end
print("merge",act("merge",300,1))
fs.writeFile("ui_"..W..".json",serde.encode("json",out)) local n=0 for _ in G.problems do n+=1 end print("problems",n)
