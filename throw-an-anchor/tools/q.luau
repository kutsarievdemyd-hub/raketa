local rb=require("@lune/roblox") local C,V=rb.CFrame,rb.Vector3
local c=C.lookAt(V.new(10,5,3),V.new(0,0,0)) print("want",(-V.new(10,5,3)).Unit,"LV",c.LookVector, "mul",c*V.new(0,0,-1)-c.Position) print(c:GetComponents())
local a=C.Angles(.3,.5,.7) print(a:GetComponents()) print(a*V.new(1,0,0), a.RightVector) print((a*C.Angles(0,.2,0)):GetComponents()) print(a:VectorToObjectSpace(V.new(1,0,0)))
