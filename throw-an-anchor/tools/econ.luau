local process=require("@lune/process")
local G=require("./game") G.start("en-us") G.go(1)
local A=G.game:GetService("ReplicatedStorage").AnchorModules local C,I=G.ENV.require(A.Config),G.ENV.require(A.Islands)
math.randomseed(5) local P=string.split(process.args[1],",") for i,v in P do P[i]=tonumber(v) end
C.Upgrades.strength.base,C.Upgrades.strength.grow=P[1],P[2] C.Upgrades.luck.base,C.Upgrades.luck.grow=P[3],P[4] C.Upgrades.chain.base,C.Upgrades.chain.grow=P[5],P[6]
for i=2,15 do C.Anchors[i].cost=P[7]*P[8]^(i-2) end local st=C.StartSlots C.SlotCost=function(n) return P[9]*P[10]^(n-st) end C.RebirthCost=function(n) return P[11]*P[12]^n end
for i,v in {1,2,4,8,18,45,120,400} do C.Rarities[i].income=v end
local d={cash=0,anchor=1,up={strength=0,luck=0,chain=0,winch=0},rebirths=0,setCount=0,index={},stats={}} local slots=C.StartSlots local items={} local t=0 local bz=0 local wins,thr=0,0 local rare={}
local function rate() table.sort(items,function(a,b) return C.Income(a)>C.Income(b) end) local s=0 for i=1,math.min(slots,#items) do s+=C.Income(items[i]) end return s*1.15*C.RebirthCash(d.rebirths) end
while t<3600*30 do local dist=C.ThrowDistance(d.up.strength,d.anchor,.93) local z=C.ZoneAt(dist) thr+=1
 local luck=C.BaseLuck(d)*(1+.2*2.4+.15*.8)*(1+.04*C.Rings(dist)*.6)*1.3
 local tot,w=0,{} for i=1,#C.Rarities do w[i]=C.RarityWeight(i,luck) tot+=w[i] end local r=math.random()*tot local ra=1 for i=1,#w do r-=w[i] if r<=0 then ra=i break end end
 local ch={} for i,q in I.Rarity do if q==ra then table.insert(ch,i) end end local id=(z-1)*20+ch[math.random(#ch)]
 local tug=C.TugRatio(d,id,z,2.4) local dt=(24+z*.9)/C.WinchSpeed(d.up.winch)^.6+8 t+=dt d.cash+=rate()*dt
 if thr==1 or tug<2.2 or math.random()<.25 then wins+=1 table.insert(items,{id=id,m=math.min(math.random()^-.52,100),s=1}) rare[ra]=(rare[ra] or 0)+1 if #items>50 then rate() items[#items]=nil end end
 d.cash+=C.Zones[z].income*9*C.RebirthCash(d.rebirths)
 if z>bz then bz=z print(("%6.2f год  світ %2d  кидок %4d  якір %2d сила %3d удача %2d ланцюг %2d місць %2d  $%s/с перероджень %d"):format(t/3600,z,thr,d.anchor,d.up.strength,d.up.luck,d.up.chain,slots,C.Short(rate()),d.rebirths)) end
 for _=1,60 do local best,bc,f=nil,math.huge,nil for k,u in C.Upgrades do local c=C.UpgradeCost(k,d.up[k]) if d.up[k]<u.max and c*(k=="strength" and .6 or k=="winch" and 2.5 or 1)<bc then bc=c*(k=="strength" and .6 or k=="winch" and 2.5 or 1) best=c f=function() d.up[k]+=1 end end end
  if slots<C.MaxSlots and C.SlotCost(slots)*.5<bc then bc=C.SlotCost(slots)*.5 best=C.SlotCost(slots) f=function() slots+=1 end end
  if C.Anchors[d.anchor+1] and C.Anchors[d.anchor+1].cost*.4<bc then best=C.Anchors[d.anchor+1].cost f=function() d.anchor+=1 end end
  if best and best<=d.cash then d.cash-=best f() else break end end
 if d.cash>=C.RebirthCost(d.rebirths) and d.rebirths<bz-2 then d.rebirths+=1 d.cash=0 d.up.strength=0 d.up.luck=0 end end
print("кидків",thr,"перемог",wins,"перероджень",d.rebirths,"якір",d.anchor,"місць",slots) for i=1,8 do print(i,rare[i]) end
