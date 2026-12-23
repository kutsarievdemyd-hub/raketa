local G=require("./game") local me=G.start("uk-ua") G.go(6)
local E=G.rb.Enum local TH=G.ENV.require(G.game:GetService("ReplicatedStorage").AnchorModules.Throw) local cur local on=TH.new TH.new=function(...) cur=on(...) return cur end
local pr for _,p in G.SVC.CollectionService:GetTagged("LocPrompt") do if p.Name=="Open_Throw" then pr=p end end
G.SVC.ProximityPromptService.PromptTriggered:Fire(pr) local s,n,t="",0,G.T.now
for i=1,1200 do if i%4==0 then G.SVC.UserInputService.InputBegan:Fire({UserInputType=E.UserInputType.Keyboard,KeyCode=E.KeyCode.Space,Position=G.V3(1,1,0)},false) end G.frame(1/20) if cur and cur.st~=s then s=cur.st print(("%.2f"):format(G.T.now-t),s,cur.dist,cur.b and cur.b.ratio) end if cur and cur.st=="tug" and i%20==0 then print("p",cur.p) end end
