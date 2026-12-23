--!nocheck
-- ╔══════════════════════════════════════════════════════════════╗
-- ║  THROW AN ANCHOR!  •  Builder                                 ║
-- ║  ModuleScript → ReplicatedStorage → назва: Builder            ║
-- ║  Будує з блоків усі 1320 островів, 15 якорів і бази.          ║
-- ╚══════════════════════════════════════════════════════════════╝
local Config = require(script.Parent:WaitForChild("Config"))
local Builder = {}

---------------------------------------------------------------- ІНСТРУМЕНТИ
local M = Enum.Material
local SP, NE, GL, ME, WO, IC = M.SmoothPlastic, M.Neon, M.Glass, M.Metal, M.Wood, M.Ice
local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local rad, sin, cos, pi, random, floor, abs = math.rad, math.sin, math.cos, math.pi, math.random, math.floor, math.abs

local hexCache = {}
local function H(hex)
	local c = hexCache[hex]
	if not c then c = Color3.fromHex(hex) hexCache[hex] = c end
	return c
end
local function mix(a, b, t) return a:Lerp(b, t) end
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local function light(c, t) return c:Lerp(WHITE, t) end
local function dark(c, t) return c:Lerp(BLACK, t) end

-- поточний стан будівництва
local cur, T, K, rng, p, solid = nil, CF(), 1, Random.new(1), nil, true
local function R(a, b) return rng:NextNumber(a, b) end
local function RI(a, b) return rng:NextInteger(a, b) end

local function raw(size, cf, color, mat, shape)
	local o = Instance.new("Part")
	o.Anchored = true
	o.TopSurface = Enum.SurfaceType.Smooth
	o.BottomSurface = Enum.SurfaceType.Smooth
	if shape then o.Shape = shape end
	size = size * K
	o.Size = V(math.max(size.X, 0.05), math.max(size.Y, 0.05), math.max(size.Z, 0.05))
	o.CFrame = T * CF(cf.Position * K) * cf.Rotation
	o.Color = color or WHITE
	o.Material = mat or SP
	o.CanTouch = false
	o.CanQuery = false
	local big = math.max(size.X, size.Y, size.Z)
	o.CanCollide = solid and big > 2.2 and mat ~= NE
	o.CastShadow = big > 3
	o.Parent = cur
	return o
end
local function rot(r) return r and ANG(rad(r[1]), rad(r[2]), rad(r[3])) or CF() end

-- B = блок, y — це НИЗ блока; C = циліндр; S = куля (y — центр); E = еліпсоїд; W = клин
local function B(x, y, z, sx, sy, sz, color, mat, r)
	return raw(V(sx, sy, sz), CF(x, y + sy / 2, z) * rot(r), color, mat)
end
local function C(x, y, z, d, h, color, mat, r)
	return raw(V(h, d, d), CF(x, y + h / 2, z) * rot(r) * ANG(0, 0, pi / 2), color, mat, Enum.PartType.Cylinder)
end
local function S(x, y, z, d, color, mat)
	return raw(V(d, d, d), CF(x, y, z), color, mat, Enum.PartType.Ball)
end
local function E(x, y, z, sx, sy, sz, color, mat, r)
	local o = raw(V(sx, sy, sz), CF(x, y, z) * rot(r), color, mat)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = o
	return o
end
local function W(x, y, z, sx, sy, sz, color, mat, r)
	local o = Instance.new("WedgePart")
	o.Anchored = true
	o.Size = V(sx, sy, sz) * K
	local cf = CF(x, y + sy / 2, z) * rot(r)
	o.CFrame = T * CF(cf.Position * K) * cf.Rotation
	o.Color = color
	o.Material = mat or SP
	o.CanTouch, o.CanQuery = false, false
	o.CanCollide = solid
	o.Parent = cur
	return o
end
-- конус зі сходинок
local function Cone(x, y, z, d, h, color, mat, n, top)
	n = n or 5
	top = top or 0.12
	for i = 0, n - 1 do
		local t = i / (n - 1)
		C(x, y + h / n * i, z, d * (1 - t) + d * top * t, h / n + 0.02, i % 2 == 0 and color or light(color, 0.06), mat)
	end
end
-- дах-піраміда з плит
local function Roof(x, y, z, sx, sz, h, color, mat, n)
	n = n or 5
	for i = 0, n - 1 do
		local t = 1 - i / n
		B(x, y + h / n * i, z, sx * t, h / n + 0.02, sz * t, i % 2 == 0 and color or light(color, 0.08), mat)
	end
end
-- двосхилий дах
local function Gable(x, y, z, sx, h, sz, color, mat)
	W(x - sx / 4, y, z, sz, h, sx / 2, color, mat, { 0, 90, 0 })
	W(x + sx / 4, y, z, sz, h, sx / 2, color, mat, { 0, -90, 0 })
end
-- блок між двома точками
local function Line(a, b, th, color, mat, round)
	local d = (b - a).Magnitude
	if d < 0.01 then return end
	local zc = (a - b).Unit
	local xc = (abs(zc.Y) > 0.98 and V(1, 0, 0) or V(0, 1, 0)):Cross(zc).Unit
	local cf = CFrame.fromMatrix((a + b) / 2, xc, zc:Cross(xc), zc)
	if round then return raw(V(d, th, th), cf * ANG(0, pi / 2, 0), color, mat, Enum.PartType.Cylinder) end
	return raw(V(th, th, d), cf, color, mat)
end
-- кільце; axis "y" лежить, "z" стоїть
local function Ring(x, y, z, r, th, color, mat, n, axis, color2, from, to)
	n = n or 16
	from, to = from or 0, to or 1
	local len = 2 * pi * r * (to - from) / n * 1.08
	for i = 0, n - 1 do
		local a = 2 * pi * (from + (to - from) * (i + 0.5) / n)
		local col = (color2 and i % 2 == 1) and color2 or color
		if axis == "z" then
			raw(V(len, th, th), CF(x + cos(a) * r, y + sin(a) * r, z) * ANG(0, 0, a + pi / 2), col, mat)
		else
			raw(V(th, th, len), CF(x + cos(a) * r, y, z + sin(a) * r) * ANG(0, -a, 0), col, mat)
		end
	end
end
-- кристал: стовпчик з гострим верхом
local function Crystal(x, y, z, w, h, color, tilt, mat)
	mat = mat or NE
	local ry = R(0, 90)
	local base = CF(x, y, z) * ANG(rad(tilt and R(-tilt, tilt) or 0), rad(ry), rad(tilt and R(-tilt, tilt) or 0))
	raw(V(w, h * 0.7, w), base * CF(0, h * 0.35, 0), color, mat)
	raw(V(w * 0.72, h * 0.18, w * 0.72), base * CF(0, h * 0.77, 0) * ANG(0, 0.4, 0), light(color, 0.25), mat)
	raw(V(w * 0.4, h * 0.18, w * 0.4), base * CF(0, h * 0.92, 0), light(color, 0.5), mat)
end
-- тимчасово зсунути систему координат
local function At(x, y, z, ry, scale, fn)
	local oT, oK = T, K
	T = T * CF(x * K, y * K, z * K) * ANG(0, rad(ry or 0), 0)
	K = K * (scale or 1)
	fn()
	T, K = oT, oK
end
-- анімована група: kind = spin / bob / sway
local function Anim(x, y, z, kind, axis, speed, amp, fn, r)
	local oT, oC = T, cur
	local m = Instance.new("Model")
	m.Name = "Anim"
	T = T * CF(x * K, y * K, z * K) * rot(r)
	cur = m
	fn()
	m.WorldPivot = T
	m:SetAttribute("Kind", kind)
	m:SetAttribute("Axis", axis or V(0, 1, 0))
	m:SetAttribute("Speed", speed or 1)
	m:SetAttribute("Amp", (amp or 1) * (kind == "bob" and K or 1))
	m:SetAttribute("Phase", R(0, 6))
	m:AddTag("AnchorAnim")
	m.Parent = oC
	T, cur = oT, oC
end
local function Lamp(part, color, range, bright)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = color, (range or 12) * K, bright or 1.5
	l.Parent = part
end
local function seq(a, b) return ColorSequence.new(a, b or a) end
local function nseq(...)
	local t = { ... }
	local k = {}
	for i, v in ipairs(t) do k[i] = NumberSequenceKeypoint.new((i - 1) / (#t - 1), v) end
	return NumberSequence.new(k)
end
local TEX = { spark = "rbxasset://textures/particles/sparkles_main.dds", smoke = "rbxasset://textures/particles/smoke_main.dds", fire = "rbxasset://textures/particles/fire_main.dds" }
local function Emit(part, kind, color, rate, size)
	local e = Instance.new("ParticleEmitter")
	size = (size or 1) * K
	if kind == "fire" then
		e.Texture, e.Color, e.Size = TEX.fire, seq(color or H"ffb02e", H"ff3b12"), nseq(size * 1.6, size, 0)
		e.Speed, e.Lifetime, e.LightEmission = NumberRange.new(3, 6), NumberRange.new(0.5, 1), 1
		e.SpreadAngle = Vector2.new(12, 12)
	elseif kind == "smoke" then
		e.Texture, e.Color, e.Size = TEX.smoke, seq(color or H"dddddd"), nseq(size, size * 3)
		e.Speed, e.Lifetime, e.Transparency = NumberRange.new(2, 5), NumberRange.new(2, 4), nseq(0.5, 0.75, 1)
		e.RotSpeed = NumberRange.new(-40, 40)
	elseif kind == "fall" then -- пелюстки, листя, сніг
		e.Texture, e.Color, e.Size = TEX.spark, seq(color), nseq(size * 0.5, size * 0.4, 0)
		e.Speed, e.Lifetime, e.EmissionDirection = NumberRange.new(1, 3), NumberRange.new(3, 6), Enum.NormalId.Bottom
		e.SpreadAngle, e.RotSpeed = Vector2.new(40, 40), NumberRange.new(-120, 120)
		e.LightEmission = 0.3
	else
		e.Texture, e.Color, e.Size = TEX.spark, seq(color or WHITE), nseq(0, size * 0.7, 0)
		e.Speed, e.Lifetime, e.LightEmission = NumberRange.new(1, 3), NumberRange.new(1, 2), 1
		e.SpreadAngle = Vector2.new(180, 180)
	end
	e.Rate = rate or 8
	e.Parent = part
	return e
end
local function Eyes(x, y, z, gap, d, color)
	for _, s in ipairs({ -1, 1 }) do
		S(x + s * gap, y, z, d, WHITE)
		S(x + s * gap, y, z - d * 0.3, d * 0.6, color or BLACK)
	end
end

---------------------------------------------------------------- ДЕКОР (маленькі предмети)
local Prop = {}
local function foliage(y, d, color)
	S(0, y, 0, d, color)
	S(d * 0.38, y - d * 0.15, d * 0.15, d * 0.7, dark(color, 0.08))
	S(-d * 0.35, y - d * 0.1, -d * 0.2, d * 0.75, light(color, 0.1))
end
function Prop.oak() C(0, 0, 0, 0.8, 3, p.trunk) foliage(4.2, 3.6, p.leaf) end
function Prop.sakura() C(0, 0, 0, 0.7, 2.8, H"6b4438", SP, { 0, 0, 8 }) foliage(4, 3.6, p.leaf2) end
function Prop.pine()
	C(0, 0, 0, 0.7, 1.4, p.trunk)
	for i = 0, 2 do
		C(0, 1.2 + i * 1.3, 0, 3.4 - i, 0.9, p.leaf)
		C(0, 2.1 + i * 1.3, 0, 2.3 - i * 0.8, 0.5, light(p.leaf, 0.55))
	end
end
function Prop.palm()
	for i = 0, 3 do C(i * 0.25, i * 1.2, 0, 0.7 - i * 0.07, 1.35, i % 2 == 0 and p.trunk or light(p.trunk, 0.12), SP, { 0, 0, -10 }) end
	for i = 0, 5 do
		local a = i * 60
		raw(V(0.9, 0.18, 2.4), CF(1, 5, 0) * ANG(0, rad(a), 0) * ANG(rad(-14), 0, 0) * CF(0, 0, -1.2), p.leaf)
		raw(V(0.7, 0.16, 1.5), CF(1, 5, 0) * ANG(0, rad(a), 0) * CF(0, 0.05, -2.6) * ANG(rad(-48), 0, 0) * CF(0, 0, -0.4), light(p.leaf, 0.1))
	end
	S(1, 4.7, 0.4, 0.7, H"7a4a24") S(1.3, 4.7, -0.2, 0.7, H"7a4a24")
end
function Prop.cactus()
	local g = H"3da35a"
	C(0, 0, 0, 1.1, 3.6, g) S(0, 3.6, 0, 1.1, g)
	B(0.8, 1.5, 0, 1.2, 0.6, 0.6, g) C(1.3, 1.5, 0, 0.7, 1.4, light(g, 0.1)) B(-0.8, 1, 0, 1.2, 0.6, 0.6, g) C(-1.3, 1, 0, 0.7, 1.6, light(g, 0.1))
	S(0, 4.2, 0, 0.6, p.a)
end
function Prop.bush() S(0, 0.4, 0, 1.7, p.leaf) S(0.8, 0.2, 0.3, 1.2, light(p.leaf, 0.12)) S(-0.7, 0.2, -0.2, 1.1, dark(p.leaf, 0.1)) end
function Prop.flower()
	local c = ({ p.a, p.b, WHITE, p.leaf2 })[RI(1, 4)]
	C(0, 0, 0, 0.14, 0.9, H"3f9e3a")
	C(0, 0.85, 0, 0.75, 0.16, c) S(0, 1.02, 0, 0.32, H"ffd94a")
end
function Prop.tuft() for i = -1, 1 do B(i * 0.2, 0, 0, 0.16, 0.7 + abs(i) * -0.2, 0.16, dark(p.top, 0.15), SP, { 0, 30, i * -16 }) end end
function Prop.rock() local s = R(0.8, 1.8) B(0, -0.2, 0, s, s * 0.8, s * 1.1, p.rock, SP, { R(-12, 12), R(0, 90), R(-12, 12) }) B(s * 0.6, -0.2, 0.2, s * 0.5, s * 0.45, s * 0.5, light(p.rock, 0.12), SP, { 0, R(0, 90), 10 }) end
function Prop.pot() C(0, 0, 0, 0.9, 1, H"c9683c") C(0, 1, 0, 0.6, 0.3, H"a34d28") C(0, 1.3, 0, 0.85, 0.18, H"e08a55") end
function Prop.bones() Line(V(-0.8, 0.2, 0), V(0.8, 0.2, 0.3), 0.25, H"fff4da") S(-0.8, 0.25, -0.1, 0.45, H"fff4da") S(0.8, 0.25, 0.4, 0.45, H"fff4da") S(0.3, 0.5, -0.7, 0.95, H"fff4da") B(0.3, 0.05, -1, 0.5, 0.4, 0.4, H"f0e2c0") end
function Prop.fern() for i = 0, 4 do raw(V(0.5, 0.12, 1.7), CF(0, 0.2, 0) * ANG(0, rad(i * 72), 0) * ANG(rad(32), 0, 0) * CF(0, 0, -0.8), i % 2 == 0 and p.leaf or light(p.leaf, 0.14)) end end
function Prop.mushroom() local h = R(0.8, 1.8) C(0, 0, 0, 0.45, h, H"fff1dc") E(0, h, 0, 1.7, 1.1, 1.7, p.a) S(0.4, h + 0.35, 0.3, 0.3, WHITE) S(-0.4, h + 0.35, 0.2, 0.28, WHITE) S(0, h + 0.4, -0.45, 0.28, WHITE) end
function Prop.torch() C(0, 0, 0, 0.3, 2.4, H"6b4a2c") C(0, 2.3, 0, 0.6, 0.4, H"3a2a20") local f = S(0, 2.95, 0, 0.6, H"ffb02e", NE) Emit(f, "fire", nil, 14, 0.5) end
function Prop.coral()
	local c = ({ p.a, p.b, H"ffb52e", H"57e39a" })[RI(1, 4)]
	if rng:NextNumber() < 0.5 then
		for i = 0, 3 do local a, h = i * 1.6, R(1.2, 2.8) Line(V(0, 0, 0), V(cos(a) * 0.9, h, sin(a) * 0.9), 0.42, c, SP, true) S(cos(a) * 0.9, h, sin(a) * 0.9, 0.6, light(c, 0.25)) end
	else
		C(0, 0, 0, 0.5, 0.8, c) C(0, 0.8, 0, 2.2, 0.35, c) C(0, 1.15, 0, 1.5, 0.35, light(c, 0.2))
	end
end
function Prop.seaweed() for i = 0, 2 do for j = 0, 3 do B(i * 0.5 - 0.5 + sin(j + i) * 0.18, j * 0.75, 0, 0.32, 0.8, 0.14, j % 2 == 0 and H"2fbf7a" or H"45d98f", SP, { 0, i * 40, sin(j) * 14 }) end end end
function Prop.shell() for i = -2, 2 do raw(V(0.34, 0.14, 1.1), CF(0, 0.15, 0) * ANG(0, rad(i * 22), 0) * ANG(rad(25), 0, 0) * CF(0, 0, -0.5), i % 2 == 0 and p.a or light(p.a, 0.4)) end end
function Prop.bubble() Anim(0, R(1.5, 4), 0, "bob", nil, R(0.6, 1.2), 0.8, function() S(0, 0, 0, R(0.5, 1.2), H"c9fbff", GL).Transparency = 0.45 end) end
function Prop.icecrystal() local c = p.a Crystal(0, 0, 0, 0.8, R(2, 3.6), c, 8, IC) Crystal(0.7, 0, 0.2, 0.5, R(1, 2), light(c, 0.3), 16, IC) Crystal(-0.5, 0, 0.4, 0.45, R(1, 1.6), light(c, 0.15), 20, IC) end
function Prop.snowpile() E(0, 0, 0, 2.6, 1.2, 2.2, WHITE) E(0.9, 0, 0.6, 1.5, 0.8, 1.4, H"e3f4ff") end
function Prop.lamp() C(0, 0, 0, 0.7, 0.3, H"2f3142") C(0, 0.3, 0, 0.26, 2.8, H"3b3e52") B(0, 3.1, 0, 0.7, 0.8, 0.7, H"ffe29a", NE) Roof(0, 3.9, 0, 1, 1, 0.4, H"2f3142", SP, 2) end
function Prop.bamboo() for i = 0, 3 do local h = R(3, 6) C(i * 0.55 - 0.8, 0, (i % 2) * 0.5, 0.34, h, i % 2 == 0 and H"6fbf4a" or H"8ad65f") raw(V(0.3, 0.08, 1.2), CF(i * 0.55 - 0.8, h * 0.8, (i % 2) * 0.5) * ANG(0.3, i * 1.7, 0) * CF(0, 0, -0.6), H"4fa63a") end end
function Prop.stonelantern() local c = H"a9adbd" C(0, 0, 0, 1.2, 0.3, c) C(0, 0.3, 0, 0.5, 1.2, c) B(0, 1.5, 0, 1, 0.7, 1, H"ffd36b", NE) Roof(0, 2.2, 0, 1.7, 1.7, 0.6, dark(c, 0.15), SP, 3) end
function Prop.basalt() for i = 0, 4 do local a = i * 1.26 C(i == 0 and 0 or cos(a) * 0.75, 0, i == 0 and 0 or sin(a) * 0.75, 0.85, R(0.8, 3), i % 2 == 0 and H"2b2430" or H"3d3341") end end
function Prop.firecrystal() Crystal(0, 0, 0, 0.7, R(1.8, 3), p.a, 10) Crystal(0.6, 0, 0.2, 0.45, R(1, 1.7), p.b, 20) end
function Prop.deadtree()
	local c = H"4a3940"
	Line(V(0, 0, 0), V(0.3, 2.4, 0), 0.6, c) Line(V(0.3, 2.3, 0), V(-0.8, 4.2, 0.4), 0.38, c) Line(V(0.3, 2.3, 0), V(1.7, 3.8, -0.4), 0.34, c)
	Line(V(-0.3, 3.3, 0.2), V(0.3, 4.6, 0.8), 0.22, c) Line(V(1, 3, -0.2), V(1.1, 4.4, -0.9), 0.2, c)
end
function Prop.lollipop()
	local c = ({ p.a, p.b, H"ff5fb0", H"8a6bff" })[RI(1, 4)] local h = R(2.4, 4.2)
	C(0, 0, 0, 0.24, h, WHITE) C(0, h + 0.1, 0, 2, 0.5, c, SP, { 90, 0, 0 }) C(0, h + 0.05, 0, 1.4, 0.6, WHITE, SP, { 90, 0, 0 }) C(0, h, 0, 0.8, 0.7, c, SP, { 90, 0, 0 })
end
function Prop.candycane() for i = 0, 5 do C(0, i * 0.5, 0, 0.42, 0.52, i % 2 == 0 and WHITE or H"ff3f5e") end for i = 0, 4 do local a = pi - i * pi / 4 S(0.6 + cos(a) * 0.6, 3 + sin(a) * 0.6, 0, 0.46, i % 2 == 0 and WHITE or H"ff3f5e") end end
function Prop.gumdrop() local c = ({ H"ff5f7a", H"57e36a", H"ffb52e", H"8a6bff", H"4cc9ff" })[RI(1, 5)] E(0, 0.3, 0, 1.3, 1.9, 1.3, c, GL).Transparency = 0.12 end
function Prop.cupcake() C(0, 0, 0, 1.3, 1, p.b) C(0, 1, 0, 1.8, 0.4, p.a) C(0, 1.4, 0, 1.3, 0.4, light(p.a, 0.3)) S(0, 1.95, 0, 0.6, H"ff2e4d") end
function Prop.icecone() for i = 0, 3 do C(0, i * 0.5, 0, 0.5 + i * 0.3, 0.52, i % 2 == 0 and H"e0a04a" or H"c98838") end S(0, 2.5, 0, 1.7, p.top) S(0, 3.4, 0, 1.3, p.a) end
function Prop.grave() B(0, 0, 0, 1.1, 1.3, 0.35, H"8d8a9c", SP, { 0, 0, R(-9, 9) }) C(0, 1, 0, 1.1, 0.35, H"8d8a9c", SP, { 90, 0, 0 }) B(0, 0, -0.9, 1.1, 0.16, 1.5, H"5a4636") end
function Prop.pumpkin() local s = R(0.9, 1.5) E(0, s * 0.35, 0, s * 1.25, s * 0.95, s * 1.25, H"ff8a24") E(0, s * 0.35, 0, s * 0.7, s, s * 1.32, H"ff9d3f") C(0, s * 0.8, 0, 0.2, 0.4, H"4f7a2c") end
function Prop.neonpost() local c = rng:NextNumber() < 0.5 and p.a or p.b B(0, 0, 0, 0.5, 3, 0.5, H"23253d") B(0, 0.4, -0.28, 0.16, 2.4, 0.06, c, NE) B(0, 3, 0, 0.7, 0.2, 0.7, c, NE) end
function Prop.minitower() local h, c = R(2.5, 6), rng:NextNumber() < 0.5 and p.a or p.b B(0, 0, 0, 1.6, h, 1.6, H"262a48") for i = 1, floor(h) do B(0, i - 0.45, 0, 1.66, 0.22, 1.66, i % 2 == 0 and c or light(c, 0.4), NE) end B(0, h, 0, 0.12, 1.1, 0.12, c, NE) end
function Prop.holo() C(0, 0, 0, 1, 0.3, H"23253d") Anim(0, 1.7, 0, "spin", V(0, 1, 0), 1.4, 1, function() raw(V(0.9, 0.9, 0.9), ANG(0.6, 0, 0.6), p.b, NE).Transparency = 0.35 end) end
function Prop.neontree() C(0, 0, 0, 0.4, 2, H"3a3d63") for i = 0, 2 do B(0, 1.8 + i * 0.95, 0, 2.2 - i * 0.6, 0.7, 2.2 - i * 0.6, i % 2 == 0 and p.a or p.b, NE, { 0, i * 30, 0 }).Transparency = 0.15 end end
function Prop.crate() B(0, 0, 0, 1.2, 1.2, 1.2, H"b07a45", SP, { 0, R(0, 90), 0 }) B(0, 0.45, 0, 1.28, 0.28, 1.28, H"7a5230") end
function Prop.barrel() C(0, 0, 0, 1, 1.4, H"a5703f") C(0, 0.25, 0, 1.08, 0.16, H"4f5566") C(0, 1, 0, 1.08, 0.16, H"4f5566") end
local function gear(d, h, c, teeth)
	C(0, -h / 2, 0, d, h, c)
	teeth = teeth or 8
	for i = 0, teeth / 2 - 1 do raw(V(d * 1.24, h * 0.9, d * 0.18), ANG(0, i * 2 * pi / teeth, 0), c) end
	C(0, -h * 0.6, 0, d * 0.4, h * 1.2, dark(c, 0.35))
end
function Prop.gear() local d = R(1.4, 2.4) Anim(0, d * 0.5, 0, "spin", V(0, 1, 0), R(0.5, 1.5), 1, function() gear(d, 0.4, rng:NextNumber() < 0.5 and p.a or p.b) end, { 90, 0, 0 }) end
function Prop.pipe() C(0, 0, 0, 0.6, 2, p.a) S(0, 2, 0, 0.75, dark(p.a, 0.2)) Line(V(0, 2, 0), V(1.2, 2, 0), 0.55, p.a, SP, true) local e = S(1.3, 2, 0, 0.7, dark(p.a, 0.2)) Emit(e, "smoke", WHITE, 3, 0.4) end
function Prop.starcrystal() Crystal(0, 0, 0, 0.7, R(2, 4), p.a, 10) Crystal(0.6, 0, 0.3, 0.5, R(1, 2), p.b, 22) end
function Prop.alienplant() local h = R(1.5, 3) Line(V(0, 0, 0), V(0.4, h, 0), 0.3, H"3f7de0", SP, true) S(0.4, h, 0, 0.95, p.b, NE) for i = 0, 3 do raw(V(0.35, 0.1, 1.1), CF(0, 0.2, 0) * ANG(0, i * pi / 2, 0) * ANG(0.5, 0, 0) * CF(0, 0, -0.5), H"5ce0d0") end end
function Prop.asteroid() Anim(0, R(2.5, 5), 0, "bob", nil, R(0.5, 1), 0.7, function() B(0, -0.6, 0, 1.2, 1, 1.1, H"6b5a99", SP, { 20, 30, 40 }) B(0.3, -0.2, 0.1, 0.8, 0.7, 0.9, H"8573b8", SP, { 50, 10, 20 }) end) end
function Prop.flowerbush() S(0, 0.5, 0, 1.9, p.leaf) for i = 0, 5 do local a = i * 1.05 S(cos(a) * 0.8, 0.6 + (i % 2) * 0.5, sin(a) * 0.8, 0.5, i % 2 == 0 and H"ff8ac6" or H"fff3fa") end end
function Prop.maple() C(0, 0, 0, 0.7, 2.6, H"6b4438") local c = ({ H"ff7a2e", H"ffb02e", H"e0452e" })[RI(1, 3)] S(0, 3.8, 0, 3, c) S(1, 3.3, 0.4, 2, dark(c, 0.1)) S(-0.9, 3.4, -0.4, 2.1, light(c, 0.15)) end
function Prop.lily() C(0, 0, 0, 1.5, 0.12, H"3fae5a") if rng:NextNumber() < 0.5 then S(0.2, 0.3, 0, 0.6, H"ffc4e6") end end
function Prop.broken() local h, c = R(1.4, 4.5), H"cfc8b2" B(0, 0, 0, 1.6, 0.4, 1.6, c) C(0, 0.4, 0, 1.1, h, light(c, 0.15)) C(0, 0.4 + h * 0.4, 0, 1.18, 0.25, H"6f9e55") B(0, 0.4 + h, 0, 1.2, 0.3, 1.1, c, SP, { 0, 20, 14 }) end

---------------------------------------------------------------- ВЕЛИКІ СПОРУДИ
local L = {}
local function tower(x, z, d, h, wall, roof, flag)
	C(x, 0, z, d, h, wall) C(x, h, z, d * 1.22, 0.7, light(wall, 0.15))
	for i = 0, 5 do local a = i * pi / 3 B(x + cos(a) * d * 0.5, h + 0.7, z + sin(a) * d * 0.5, 0.5, 0.5, 0.5, light(wall, 0.15)) end
	Cone(x, h + 0.7, z, d * 1.1, d * 1.3, roof, SP, 5)
	B(x, h * 0.6, z - d * 0.5, 0.5, 1.1, 0.2, H"2b2a3a")
	if flag then C(x, h + d * 1.3, z, 0.14, 2, H"e9e9f2") B(x + 0.7, h + d * 1.3 + 1.1, z, 1.3, 0.8, 0.1, flag) end
end
local function castle(wall, roof, flag, trim)
	B(0, 0, 0, 9, 4.6, 9, wall) for i = -4, 4 do for _, s in ipairs({ -1, 1 }) do if i % 2 == 0 then B(i, 4.6, s * 4.3, 0.8, 0.7, 0.5, light(wall, 0.15)) B(s * 4.3, 4.6, i, 0.5, 0.7, 0.8, light(wall, 0.15)) end end end
	B(0, 0, -4.6, 2.6, 3, 0.4, H"5a3d28") C(0, 1.7, -4.6, 2.6, 0.4, H"5a3d28", SP, { 90, 0, 0 }) B(0, 0, -4.7, 0.18, 4, 0.4, trim)
	for _, s in ipairs({ -1, 1 }) do tower(s * 4.6, -4.6, 2.6, 7, wall, roof) tower(s * 4.6, 4.6, 2.6, 8.5, wall, roof, flag) B(s * 2.8, 1.6, -4.55, 1, 2.2, 0.15, flag) end
	B(0, 4.6, 0.5, 4.6, 4.4, 4.6, light(wall, 0.08)) Roof(0, 9, 0.5, 5.4, 5.4, 3, roof, SP, 5) tower(0, 1.2, 2.2, 13, light(wall, 0.12), roof, flag)
	for i = -1, 1 do B(i * 1.3, 6.4, -1.85, 0.6, 1.2, 0.12, H"ffe29a", NE) end
end
local function house(w, h, d, wall, roof, door)
	B(0, 0, 0, w, h, d, wall) for _, sx in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do B(sx * w / 2, 0, sz * d / 2, 0.45, h, 0.45, dark(wall, 0.4)) end end
	Gable(0, h, 0, w + 1.6, h * 0.8, d + 1.2, roof)
	B(0, 0, -d / 2 - 0.05, 1.4, 2.3, 0.2, door) S(0.45, 1.1, -d / 2 - 0.2, 0.2, H"ffd24a")
	for _, s in ipairs({ -1, 1 }) do B(s * w * 0.32, h * 0.4, -d / 2 - 0.05, 1.1, 1.1, 0.15, H"fff0a8", NE) B(s * w * 0.32, h * 0.4 - 0.25, -d / 2 - 0.15, 1.4, 0.25, 0.35, dark(wall, 0.4)) end
end
local function pagodaRoof(y, w, c)
	B(0, y, 0, w, 0.35, w, c) B(0, y + 0.35, 0, w * 0.8, 0.4, w * 0.8, light(c, 0.08)) B(0, y + 0.75, 0, w * 0.58, 0.4, w * 0.58, c)
	for _, sx in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do W(sx * w * 0.49, y + 0.2, sz * w * 0.49, 0.9, 0.8, 0.9, H"ffd24a", SP, { 0, sx > 0 and (sz > 0 and 45 or 135) or (sz > 0 and -45 or -135), 0 }) end end
end
local function flap(x, y, z, speed, amp, fn, mirror) Anim(x, y, z, "sway", V(0, 0, mirror and -1 or 1), speed, amp, fn) end
local function dragon(c, belly, wing, breath)
	-- тулуб, хвіст, шия
	E(0, 4, 1, 4.4, 4, 6, c) E(0, 3.6, 0.2, 3.2, 3.2, 5.4, belly)
	for i = 0, 6 do local t = i / 6 S(sin(t * 3) * 1.8, 3.4 - t * 1.6, 4 + t * 5, 2.6 - t * 2, c) end
	W(1.8 * sin(3), 1.6, 9.6, 1, 1.4, 1.6, wing)
	for i = 0, 4 do local t = i / 4 S(0, 5 + t * 4.4, -1.6 - sin(t * 2.6) * 1.6, 2.4 - t * 0.6, c) end
	for i = 0, 6 do W(0, 5.6 + (i < 3 and (3 - i) * 1.3 or 0), i * 1.3 - 1.8, 0.35, 1, 1, wing) end
	Anim(0, 10, -2.4, "sway", V(1, 0, 0), 1.2, 0.1, function()
		B(0, -0.9, -0.6, 2.2, 1.9, 2.4, c) B(0, -0.8, -2.4, 1.6, 0.9, 2, c) B(0, -1.2, -2.2, 1.5, 0.4, 1.8, belly)
		for _, s in ipairs({ -1, 1 }) do Line(V(s * 0.7, 0.9, 0), V(s * 1.4, 2.4, 1.6), 0.45, H"fff1d0", SP, true) S(s * 0.9, 0.35, -1.5, 0.7, breath, NE) S(s * 0.4, 0, -3.4, 0.35, dark(c, 0.5)) end
		for i = -1, 1 do W(i * 0.5, -1.1, -3, 0.25, 0.35, 0.25, WHITE, SP, { 180, 0, 0 }) end
		Emit(S(0, -0.6, -3.5, 0.4, breath, NE), "fire", breath, 20, 0.6)
	end)
	for _, s in ipairs({ -1, 1 }) do
		flap(s * 1.8, 5.6, 0.6, 2, 0.32, function()
			Line(V(0, 0, 0), V(s * 4, 3, 0), 0.5, dark(c, 0.15), SP, true) Line(V(s * 4, 3, 0), V(s * 8, 1.4, 0.6), 0.36, dark(c, 0.15), SP, true)
			for i = 0, 3 do local t = i / 3 raw(V(2.4, 0.16, 4.6 - t * 1.4), CF(s * (1.4 + t * 5.4), 1.4 + (t < 0.6 and t * 2.2 or 1.6 - t * 0.5), 2.2) * ANG(-0.2, 0, s * (t < 0.6 and 0.6 or -0.3)), i % 2 == 0 and wing or light(wing, 0.12)) end
		end, s < 0)
		for _, z in ipairs({ -0.8, 2.8 }) do C(s * 1.7, 0, z, 1.3, 2.6, c) B(s * 1.7, 0, z - 0.5, 1.5, 0.5, 1.8, dark(c, 0.15)) end
	end
end
local function robot(body, trim, glow, brass)
	for _, s in ipairs({ -1, 1 }) do
		B(s * 1.5, 0, -0.3, 1.9, 1, 2.8, trim) B(s * 1.5, 1, 0, 1.3, 3.4, 1.4, body) C(s * 1.5, 2.2, 0, 1.6, 0.7, glow, NE)
		Anim(s * 3.4, 9, 0, "sway", V(1, 0, 0), 1.3, 0.18 * s, function() S(0, 0, 0, 2.3, trim) B(s * 0.4, -3.4, 0, 1.2, 3, 1.2, body) B(s * 0.4, -5.6, -0.4, 1.7, 2.4, 1.8, trim) B(s * 0.4, -4.4, -1.35, 1.2, 0.3, 0.1, glow, NE) end)
	end
	B(0, 4.2, 0, 4, 1.2, 2.4, trim) B(0, 5.4, 0, 5.4, 4.4, 3.4, body) C(0, 6.6, -1.75, 2, 0.4, glow, NE, { 90, 0, 0 }) C(0, 6.6, -1.7, 2.7, 0.3, trim, SP, { 90, 0, 0 })
	Anim(0, 10, 0, "sway", V(0, 1, 0), 0.8, 0.35, function() B(0, 0, 0, 2.8, 2.2, 2.4, body) B(0, 0.8, -1.25, 2.2, 0.7, 0.15, glow, NE) C(0, 2.2, 0, 0.2, 1.4, trim) S(0, 3.7, 0, 0.6, glow, NE) if brass then C(0.9, 2, 0.4, 0.8, 1.6, trim) Emit(S(0.9, 3.7, 0.4, 0.5, trim), "smoke", WHITE, 6, 0.6) end end)
	if brass then for _, s in ipairs({ -1, 1 }) do Anim(s * 1.7, 8.6, -1.8, "spin", V(0, 1, 0), s * 1.4, 1, function() gear(1.5, 0.3, glow) end, { 90, 0, 0 }) end end
end
-- Луки
function L.giantoak()
	C(0, 0, 0, 3.4, 7, p.trunk) for i = 0, 5 do local a = i * 1.05 Line(V(cos(a) * 1.2, 1.2, sin(a) * 1.2), V(cos(a) * 4, -0.2, sin(a) * 4), 1, dark(p.trunk, 0.1)) end
	for i = 0, 4 do local a = i * 1.257 Line(V(0, 6, 0), V(cos(a) * 4, 9.5, sin(a) * 4), 1, p.trunk) S(cos(a) * 4.4, 10.6, sin(a) * 4.4, 5.4, i % 2 == 0 and p.leaf or light(p.leaf, 0.1)) end
	S(0, 13, 0, 8, light(p.leaf, 0.06)) S(1.5, 15.6, 1, 5, light(p.leaf, 0.16)) for i = 0, 7 do local a = i * 0.8 S(cos(a) * 5.6, 9 + (i % 3), sin(a) * 5.6, 0.8, p.a) end
	Anim(3.8, 8.6, -2.6, "sway", V(1, 0, 0), 1.8, 0.4, function() Line(V(-0.8, 0, 0), V(-0.8, -6, 0), 0.12, H"e8d5a8") Line(V(0.8, 0, 0), V(0.8, -6, 0), 0.12, H"e8d5a8") B(0, -6.2, 0, 2.2, 0.25, 0.9, H"d9903f") end)
end
function L.cottage()
	house(8, 4.4, 6.4, H"fff0d0", p.a, H"7a4a2c") B(2.6, 5.6, 1, 1.3, 4, 1.3, H"a9625a") Emit(B(2.6, 9.5, 1, 1.6, 0.4, 1.6, H"8d4f48"), "smoke", H"ffffff", 5, 0.8)
	for i = 0, 4 do B(0, -0.05, -4.2 - i * 1.3, 1.8 + (i % 2) * 0.3, 0.2, 1, H"b9bcc9") end
	for _, s in ipairs({ -1, 1 }) do for i = 1, 4 do B(s * (1.4 + i * 1.3), 0, -6.4, 0.35, 1.5, 0.25, WHITE) end B(s * 4.7, 0.7, -6.4, 5.4, 0.25, 0.15, WHITE) end
	for i = -2, 2 do At(i * 1.3, 0, -3.7, 0, 0.8, Prop.flower) end
end
function L.windmill()
	for i = 0, 5 do C(0, i * 1.9, 0, 6.4 - i * 0.6, 1.95, i % 2 == 0 and H"fff6e3" or H"f0dfc2") end C(0, 11.4, 0, 4, 0.6, H"8a5a3a") Cone(0, 12, 0, 4.2, 2.8, p.a, SP, 5)
	B(0, 0, -3, 1.7, 2.8, 0.5, H"7a4a2c") B(0, 6, -2.3, 1, 1.3, 0.4, H"fff0a8", NE) C(0, 4.4, 0, 7, 0.3, H"8a5a3a")
	Anim(0, 10.6, -2.9, "spin", V(0, 0, 1), 0.9, 1, function() C(0, -0.6, 0, 1.2, 1.2, H"8a5a3a", SP, { 90, 0, 0 }) for i = 0, 3 do local a = i * pi / 2 raw(V(0.35, 8, 0.3), ANG(0, 0, a) * CF(0, 4, 0), H"8a5a3a") raw(V(1.9, 6, 0.14), ANG(0, 0, a) * CF(0.95, 4.8, 0), WHITE) raw(V(1.9, 0.25, 0.2), ANG(0, 0, a) * CF(0.95, 4.8, 0), p.a) end end)
end
function L.farm()
	house(8.4, 5, 7, H"d8433f", H"f3f3f7", H"ffffff") B(0, 0, -3.6, 3, 3.4, 0.2, H"b5302f") Line(V(-1.4, 0.1, -3.8), V(1.4, 3.3, -3.8), 0.25, WHITE) Line(V(1.4, 0.1, -3.8), V(-1.4, 3.3, -3.8), 0.25, WHITE)
	C(6.6, 0, 2, 3.4, 9, H"c9d3de") E(6.6, 9, 2, 3.4, 3, 3.4, H"8fa3b8") for i = 0, 11 do local x, z = -7.4 + (i % 4) * 1.7 - 1, -7 + floor(i / 4) * 1.9 if x < 6 then C(x, 0, z, 0.24, 3, H"3f9e3a") C(x, 2.8, z - 0.2, 1.7, 0.3, H"ffc928", SP, { 60, 0, 0 }) C(x, 2.75, z - 0.35, 0.9, 0.34, H"6b4020", SP, { 60, 0, 0 }) end end
	At(6, 0, -6, 20, 1, function() C(0, 0.1, 0, 2, 2, H"e9c04a", SP, { 90, 0, 0 }) C(2, 0.1, 1, 2, 2, H"e9c04a", SP, { 90, 40, 0 }) end)
end
function L.waterfall()
	for i = 0, 6 do B(-5 + i * 1.7, 0, 3 + (i % 2) * 0.8, 2.4, 7 + sin(i * 1.4) * 3 + (3 - abs(i - 3)), 5, i % 2 == 0 and p.rock or light(p.rock, 0.1), SP, { 0, R(-10, 10), 0 }) end
	E(0, 12.6, 3, 8, 2, 5, p.top) for i = -1, 1 do local w = B(i * 1.35, 0, -0.1 - (i == 0 and 0.25 or 0), 1.4, 11.8, 0.5, i == 0 and light(p.liquid, 0.35) or p.liquid, GL) w.Transparency = 0.2 Emit(w, "spark", WHITE, 12, 0.8) end
	C(0, 0, -2.6, 8, 0.25, p.liquid, GL).Transparency = 0.1 for i = 0, 5 do local a = i * 0.7 + 3 S(cos(a) * 3, 0.3, -0.6 + sin(a) * 0.6, 1.4, WHITE).Transparency = 0.3 end
	local cols = { H"ff4d5e", H"ff9a3c", H"ffe14d", H"57e36a", H"4cc9ff", H"9a6bff" } for i, c in ipairs(cols) do Ring(0, 1, -4.6, 8 - i * 0.45, 0.46, c, NE, 14, "z", nil, 0, 0.5) end
	for i, o in ipairs(cur:GetChildren()) do if o:IsA("Part") and o.Material == NE then o.Transparency = 0.35 end end
end
function L.castle() castle(H"e6e8f2", p.a, H"4c7dff", H"ffd24a") end
local function horse(c, mane, horn)
	E(0, 4, 0.4, 2.7, 2.7, 5, c) for _, s in ipairs({ -1, 1 }) do for _, z in ipairs({ -1.2, 2 }) do C(s * 0.8, 0.5, z, 0.75, 3, c) C(s * 0.8, 0, z, 0.85, 0.6, mane) end end
	Line(V(0, 4.8, -1.6), V(0, 7.4, -2.9), 1.5, c, SP, true) Anim(0, 7.6, -3, "sway", V(1, 0, 0), 1.2, 0.1, function() E(0, 0.2, -0.6, 1.5, 1.7, 2.9, c) for _, s in ipairs({ -1, 1 }) do W(s * 0.5, 0.9, 0.2, 0.35, 0.8, 0.4, c) S(s * 0.66, 0.4, -0.9, 0.34, BLACK) end if horn then for i = 0, 4 do C(0, 1 + i * 0.5, -1.1 - i * 0.12, 0.55 - i * 0.1, 0.55, i % 2 == 0 and H"ffd24a" or H"fff3b0", NE) end end end)
	local rb = { H"ff6b8a", H"ffb52e", H"57e39a", H"4cc9ff", H"b06bff" } for i = 0, 4 do S(0, 8.2 - i * 0.7, -2 + i * 0.36, 1.2, horn and rb[i + 1] or mane) S(sin(i) * 0.3, 4.6 - i * 0.7, 3 + i * 0.45, 1.1 - i * 0.05, horn and rb[i + 1] or mane) end
end
function L.unicorn() E(0, 0, 0, 9, 1.6, 9, light(p.top, 0.15)) At(0, 0.6, 0, 25, 1.25, function() horse(WHITE, H"ff9fd0", true) end) for i = 0, 5 do local a = i * 1.05 Anim(cos(a) * 6.5, 4 + i % 3, sin(a) * 6.5, "bob", nil, 1, 0.8, function() raw(V(0.8, 0.8, 0.8), ANG(0.8, 0, 0.8), i % 2 == 0 and H"ffe14d" or H"ff9fd0", NE) end) end end
function L.worldtree()
	C(0, 0, 0, 5, 12, H"8a6a48") for i = 0, 7 do local a = i * 0.785 Line(V(cos(a) * 2, 2.6, sin(a) * 2), V(cos(a) * 6, -0.3, sin(a) * 6), 1.3, H"75573a") Line(V(cos(a) * 2.48, 1.5, sin(a) * 2.48), V(cos(a + 0.5) * 2.52, 11, sin(a + 0.5) * 2.52), 0.35, H"7dffb8", NE) end
	for i = 0, 6 do local a = i * 0.9 Line(V(0, 11, 0), V(cos(a) * 6, 15, sin(a) * 6), 1.2, H"8a6a48") S(cos(a) * 6.4, 16.4, sin(a) * 6.4, 6.6, i % 2 == 0 and p.leaf or light(p.leaf, 0.14)) end S(0, 19.6, 0, 10, light(p.leaf, 0.1)) S(1, 23, -1, 6.4, light(p.leaf, 0.24))
	for i = 0, 9 do local a = i * 0.63 Anim(cos(a) * 7, 11 + i % 4, sin(a) * 7, "bob", nil, 0.8, 0.7, function() local s = S(0, 0, 0, 1, i % 2 == 0 and H"ffe96b" or H"7dffb8", NE) if i == 0 then Lamp(s, H"d9ffb0", 24) end end) end Emit(S(0, 14, 0, 1, p.leaf), "spark", H"c9ff9a", 20, 1.2).SpreadAngle = Vector2.new(180, 180)
end
-- Пустеля
function L.giantcactus()
	local g, l = H"3da35a", H"5cc474" C(0, 0, 0, 3.6, 12, g) S(0, 12, 0, 3.6, g) for i = 0, 7 do local a = i * 0.785 B(cos(a) * 1.75, 0, sin(a) * 1.75, 0.3, 12, 0.3, l, SP, { 0, -a * 57, 0 }) end
	for _, s in ipairs({ -1, 1 }) do local y = s > 0 and 4 or 6 Line(V(0, y, 0), V(s * 4.2, y, 0), 2, g, SP, true) S(s * 4.2, y, 0, 2.2, g) C(s * 4.2, y, 0, 2.1, 4, l) S(s * 4.2, y + 4, 0, 2.1, l) At(s * 4.2, y + 4.8, 0, 0, 1.6, Prop.flower) end
	for i = 0, 4 do local a = i * 1.257 raw(V(0.9, 0.3, 1.5), CF(0, 13.9, 0) * ANG(0, a, 0) * ANG(0.5, 0, 0) * CF(0, 0, -0.8), p.a) end S(0, 14, 0, 0.9, H"ffe14d") E(-0.8, 8.8, -1.6, 0.8, 1, 0.5, BLACK) E(0.8, 8.8, -1.6, 0.8, 1, 0.5, BLACK) E(0, 7.7, -1.75, 1, 0.4, 0.3, H"1f5c33")
end
function L.oasis()
	C(0, 0, 0, 11, 0.22, p.liquid, GL).Transparency = 0.1 Ring(0, 0.1, 0, 5.7, 0.7, H"c9a06a", SP, 18) for i = 0, 5 do local a = i * 1.05 At(cos(a) * 6.4, 0, sin(a) * 6.4, i * 77, 1.5, Prop.palm) end At(0, 0, 0, 0, 1, function() C(0, 0, 0, 3, 0.7, H"ffe3a8") house(1, 1, 1, H"fff", H"fff", H"fff") end)
	At(0, 0.5, 0, 0, 0.75, function() for i = 0, 7 do local a = i * 0.785 Line(V(0, 6, 0), V(cos(a) * 3.4, 2.8, sin(a) * 3.4), 0.9, i % 2 == 0 and p.b or WHITE) end C(0, 0, 0, 5, 3, H"fff0d0") C(0, 6, 0, 0.2, 2, H"7a5230") B(0.7, 7, 0, 1.4, 0.8, 0.1, p.a) B(0, 0, -2.5, 1.4, 2.2, 0.3, H"5a3d28") end)
end
function L.ribs()
	local b = H"fff4da" for i = 0, 5 do local z = -5 + i * 2.2 local r = 4.2 - abs(i - 2) * 0.6 Ring(0, 1.4, z, r, 0.7, i % 2 == 0 and b or dark(b, 0.06), SP, 10, "z", nil, -0.08, 0.58) end for i = 0, 8 do S(0, 5.6 - abs(i - 4) * 0.35, -7 + i * 1.9, 1.3, b) end
	At(0, 0.8, -8.4, 0, 1, function() E(0, 2, 0, 4, 3.6, 4.4, b) B(0, -0.6, -2.4, 2.6, 1.6, 3, b) E(-1.1, 2.4, -1.7, 1.2, 1.3, 1, H"2b1f1c") E(1.1, 2.4, -1.7, 1.2, 1.3, 1, H"2b1f1c") for i = -2, 2 do W(i * 0.5, -1, -3.8, 0.36, 0.6, 0.36, WHITE, SP, { 180, 0, 0 }) end for _, s in ipairs({ -1, 1 }) do Line(V(s * 1.6, 3, 0.4), V(s * 3.4, 5.4, -1), 0.6, b, SP, true) end end)
end
local function columns(w, d, h, n, c) for i = 0, n - 1 do local x = -w / 2 + w * i / (n - 1) for _, s in ipairs({ -1, 1 }) do B(x, 0, s * d / 2, 1.5, 0.4, 1.5, c) C(x, 0.4, s * d / 2, 1, h - 0.8, light(c, 0.12)) B(x, h - 0.4, s * d / 2, 1.5, 0.4, 1.5, c) end end end
function L.temple() local c = H"f0d9a0" for i = 0, 2 do B(0, i * 0.6, 0, 14 - i * 1.4, 0.62, 11 - i * 1.4, i % 2 == 0 and c or dark(c, 0.08)) end At(0, 1.8, 0, 0, 1, function() columns(9.6, 6.6, 5.6, 5, c) B(0, 5.6, 0, 11.4, 0.9, 8.4, c) Gable(0, 6.5, 0, 11.8, 2.6, 8.8, p.b) B(0, 0, 0.6, 5, 4.6, 4, dark(c, 0.12)) B(0, 0, -1.5, 1.8, 3.4, 0.4, H"3a2a20") end) Anim(0, 13, 0, "spin", V(0, 1, 0), 0.8, 1, function() C(0, -1.4, 0, 2.8, 0.4, H"ffd024", NE, { 90, 0, 0 }) for i = 0, 7 do raw(V(0.35, 1, 0.3), ANG(0, 0, i * pi / 4) * CF(0, 2.1, 0), H"ffd024", NE) end end) end
function L.pyramid() local c = H"f2c868" for i = 0, 9 do local w = 14 - i * 1.4 B(0, i * 1.1, 0, w, 1.12, w, i % 2 == 0 and c or dark(c, 0.07)) end Anim(0, 12.8, 0, "bob", nil, 1, 0.5, function() Roof(0, -0.8, 0, 2.6, 2.6, 2, H"ffd024", NE, 5) Lamp(S(0, 0.2, 0, 0.4, H"ffe96b", NE), H"ffe08a", 22) end) B(0, 0, -7.1, 2.6, 3.4, 1.4, dark(c, 0.15)) B(0, 0, -7.85, 1.6, 2.6, 0.2, H"2b1f1c") for i = 0, 5 do B(0, -0.2 + i * 0.05, -8.4 - i * 0.5, 2.8, 0.3, 0.6, dark(c, 0.1)) end end
function L.sphinx()
	local c = H"f0cc7a" B(0, 0, 2, 6, 4.4, 9, c) E(0, 4.4, 5, 6, 3.6, 5, c) for _, s in ipairs({ -1, 1 }) do B(s * 2.1, 0, -5, 1.8, 1.8, 6.4, c) for i = -1, 1 do B(s * 2.1 + i * 0.5, 0, -8.3, 0.4, 0.9, 0.4, dark(c, 0.12)) end B(s * 2.3, 4, -1.7, 1.7, 5, 2.6, H"3a6fd8", SP, { 0, 0, s * 8 }) for i = 0, 4 do B(s * 2.3, 4.2 + i, -1.75, 1.8, 0.4, 2.7, H"ffd024", SP, { 0, 0, s * 8 }) end end
	B(0, 4, -1.4, 3.6, 4.8, 3, light(c, 0.1)) Roof(0, 8.8, -1.2, 4.8, 4, 1.4, H"3a6fd8", SP, 3) B(0, 8.4, -1.5, 4.4, 0.6, 3.4, H"ffd024") Eyes(0, 7.2, -2.9, 0.85, 0.75) B(0, 5.9, -3.1, 0.6, 1, 0.4, c) B(0, 5.2, -2.95, 1.5, 0.3, 0.2, H"9a5b3c") B(0, 3, -3, 0.8, 1.9, 0.7, H"ffd024") At(-6, 0, -5, 0, 1, function() B(0, 0, 0, 1.6, 8, 1.6, light(c, 0.1)) Roof(0, 8, 0, 1.6, 1.6, 1.6, H"ffd024", SP, 4) end)
end
function L.genielamp()
	C(0, 0, 0, 7, 0.8, H"a03bc9") C(0, 0.8, 0, 6, 0.4, H"ffd024") At(0, 1.2, 0, 20, 1, function() local g = H"ffc928" C(0, 0, 0, 3.4, 0.6, g, ME) C(0, 0.6, 0, 1.4, 1, g, ME) E(0, 2.9, 0, 7, 3.2, 4.6, g, ME) E(0, 4.2, 0, 3.4, 1.4, 3, dark(g, 0.1), ME) S(0, 5.1, 0, 0.8, p.a, NE) Line(V(-2.6, 3, 0), V(-5.6, 5, 0), 1.2, g, ME, true) Line(V(-5.4, 4.9, 0), V(-6.4, 5, 0), 0.9, g, ME, true) Ring(4, 3.2, 0, 1.5, 0.45, g, ME, 12, "z") end)
	Anim(-5, 9, 1.6, "bob", nil, 1, 0.8, function() local g = H"4cb8ff" for i = 0, 4 do E(sin(i) * 0.7, -2.6 + i * 0.9, 0, 0.8 + i * 0.5, 1.2, 0.8 + i * 0.4, g, NE).Transparency = 0.5 - i * 0.08 end E(0, 2.6, 0, 4.2, 3.2, 2.4, g) S(0, 5, 0, 2.4, g) Eyes(0, 5.2, -1.05, 0.5, 0.5) B(0, 5.9, 0, 2.5, 0.6, 2.5, H"ffd024") S(0, 6.8, 0, 1.2, H"a03bc9") for _, s in ipairs({ -1, 1 }) do S(s * 2.2, 3.4, 0, 1.5, g) Line(V(s * 2.3, 3.2, 0), V(s * -0.4, 2.2, -1.5), 1, light(g, 0.1), SP, true) C(s * 1.4, 2.3, -1, 1.1, 0.4, H"ffd024") end Emit(S(0, 0, 0, 0.4, g, NE), "spark", H"9be8ff", 16, 1) end)
end
function L.suneye()
	for i = 0, 3 do local a = i * pi / 2 + pi / 4 At(cos(a) * 6.6, 0, sin(a) * 6.6, 0, 1, function() B(0, 0, 0, 2, 0.8, 2, H"e0a04a") B(0, 0.8, 0, 1.3, 8, 1.3, H"ffe3a8") Roof(0, 8.8, 0, 1.3, 1.3, 1.4, H"ffd024", NE, 4) end) end for i = 0, 2 do C(0, i * 0.5, 0, 8 - i * 1.6, 0.5, i % 2 == 0 and H"e0a04a" or H"ffe3a8") end
	Anim(0, 9.5, 0, "bob", nil, 0.8, 0.7, function() local s = S(0, 0, 0, 6, H"ffb52e", NE) Lamp(s, H"ffd36b", 30, 2) Emit(s, "fire", H"ffd024", 20, 2) E(0, 0, -2.4, 3.8, 2.3, 2, WHITE) S(0, 0, -3, 1.6, H"3a6fd8") S(0, 0, -3.5, 0.9, BLACK) end)
	Anim(0, 9.5, 0, "spin", V(0, 0, 1), 0.5, 1, function() for i = 0, 11 do raw(V(0.9, i % 2 == 0 and 2.8 or 1.6, 0.5), ANG(0, 0, i * pi / 6) * CF(0, i % 2 == 0 and 5.2 or 4.6, 0), i % 2 == 0 and H"ffd024" or H"ff8a24", NE) end end)
end
-- Джунглі
function L.bananagrove() for i = 0, 4 do local a = i * 1.257 At(cos(a) * 4, 0, sin(a) * 4, i * 70, 1.9 + (i % 2) * 0.4, Prop.palm) end At(0, 0, 0, 0, 1, function() for i = 0, 6 do local a = i * 0.9 for j = 0, 3 do local t = j / 3 raw(V(0.7, 1.1, 0.7), CF(cos(a) * 0.9, 1.2, sin(a) * 0.9) * ANG(0, -a, 0) * ANG(0, 0, -t * 1.4 + 0.3) * CF(t * 0.9, t * 2.2, 0), t > 0.9 and H"6b4a2c" or H"ffe14d") end end C(0, 0, 0, 4, 0.8, H"b07a45") end) At(5, 0, -5, 0, 1.2, function() S(0, 1.4, 0, 1.8, H"7a4a24") S(0, 2.9, -0.2, 1.4, H"7a4a24") S(0, 2.8, -0.6, 1.05, H"e8b98a") Eyes(0, 3, -1, 0.25, 0.3) for _, s in ipairs({ -1, 1 }) do S(s * 0.75, 3, 0, 0.6, H"e8b98a") Line(V(s * 0.6, 1.8, 0), V(s * 1.4, 0.4, -0.6), 0.4, H"7a4a24", SP, true) end end) end
function L.treehouse()
	for i, t in ipairs({ { 0, 1, 11 }, { -5, -3, 8 }, { 5, -2, 9 } }) do At(t[1], 0, t[2], i * 40, 1, function() C(0, 0, 0, 1.9, t[3], p.trunk) S(0, t[3] + 3.4, 0, 6, p.leaf) S(2, t[3] + 2.4, 1, 4, light(p.leaf, 0.12)) S(-2, t[3] + 2.6, -1, 4, dark(p.leaf, 0.1)) C(0, t[3] - 4, 0, 5.4, 0.4, H"a5703f") At(0, t[3] - 3.6, 0, 0, 0.55, function() house(5.4, 4, 5.4, H"d9a05c", i == 1 and p.a or p.b, H"5a3d28") end) for j = 0, 6 do B(0, j * 0.6, -1.2, 1, 0.14, 0.2, H"e8d5a8") end end) end
	for i = 0, 7 do local t = i / 7 B(-4 + t * 3.4, 5.2 - sin(t * pi) * 0.8 + t * 1.6, -2.6 + t * 3, 0.5, 0.15, 1.3, H"c98b4f", SP, { 0, 45, 0 }) B(0.8 + t * 3.4, 6.9 - sin(t * pi) * 0.8 - t * 1.4, 0.6 - t * 2, 0.5, 0.15, 1.3, H"c98b4f", SP, { 0, -30, 0 }) end
end
function L.ruins() local c = H"9aa38a" columns(11, 8, 6, 5, c) for _, s in ipairs({ -1, 1 }) do B(s * 2.8, 6, 4, 6, 0.8, 1.6, c, SP, { 0, 0, s * 2 }) end Ring(0, 3, 0, 3.6, 1, light(c, 0.1), SP, 14, "z", H"6f9e55", -0.12, 0.62) B(0, 0, 0, 8.8, 0.7, 2.4, c) local q = C(0, 0.4, 0, 6, 0.2, H"57e3b0", NE, { 90, 0, 0 }) q.Transparency = 0.45 Emit(q, "spark", H"9affd0", 14, 1) for i = 0, 6 do Line(V(-5 + i * 1.6, 6.4, 4), V(-5 + i * 1.6, 6.4 - R(1, 4), 3.4), 0.25, p.leaf) end At(-4, 0, -5, 30, 1.4, Prop.rock) At(4.4, 0, -5, 80, 1.6, Prop.rock) end
function L.tiki()
	local cs = { H"8a5230", p.a, H"43c7b0", H"ffb52e" } for i = 0, 3 do local y, w = i * 3.4, 4.6 - i * 0.35 B(0, y, 0, w, 3.3, w, H"9a5f35") B(0, y + 3, 0, w + 0.5, 0.45, w + 0.5, cs[i % 4 + 1]) for _, s in ipairs({ -1, 1 }) do B(s * w * 0.24, y + 1.7, -w / 2 - 0.1, 0.9, 0.7, 0.3, i % 2 == 0 and H"fff3b0" or H"7dffb8", NE) B(s * (w / 2 + 0.5), y + 1, 0, 1, 1.2, 0.8, cs[(i + 1) % 4 + 1]) end B(0, y + 1.2, -w / 2 - 0.3, 0.7, 0.9, 0.6, cs[(i + 2) % 4 + 1]) B(0, y + 0.3, -w / 2 - 0.1, w * 0.6, 0.6, 0.3, H"3a2218") for j = -1, 1 do B(j * 0.7, y + 0.5, -w / 2 - 0.22, 0.35, 0.4, 0.2, WHITE) end end
	for i = 0, 6 do raw(V(0.8, 3, 0.2), CF(0, 13.8, 0) * ANG(0, 0, (i - 3) * 0.32) * CF(0, 1.4, 0), ({ p.a, H"ffe14d", H"43c7b0" })[i % 3 + 1]) end for _, s in ipairs({ -1, 1 }) do At(s * 5, 0, -4, 0, 1.6, Prop.torch) end
end
function L.ziggurat() local c = H"a9ab8c" for i = 0, 4 do local w = 14 - i * 2.2 B(0, i * 2, 0, w, 2, w, i % 2 == 0 and c or dark(c, 0.08)) B(0, i * 2 + 1.75, 0, w + 0.3, 0.3, w + 0.3, H"6f9e55") end for i = 0, 9 do B(0, i, -8.2 + i * 0.95, 3, 1, 1, light(c, 0.15)) end At(0, 10, 0, 0, 1, function() B(0, 0, 0, 4, 3, 3.6, light(c, 0.1)) B(0, 0, -1.8, 1.4, 2.2, 0.2, H"2b1f1c") Roof(0, 3, 0, 5, 4.6, 1.6, p.a, SP, 3) end) for _, s in ipairs({ -1, 1 }) do At(s * 2.4, 0, -8, 0, 1.4, Prop.torch) end Anim(0, 17, 0, "spin", V(0, 1, 0), 1, 1, function() Crystal(0, -1, 0, 1.3, 2.6, H"57ffb0") end) end
function L.flytrap()
	local g = H"3fbf5a" for i = 0, 7 do raw(V(2, 0.4, 5.4), CF(0, 0.6, 0) * ANG(0, i * pi / 4, 0) * ANG(0.35, 0, 0) * CF(0, 0, -2.8), i % 2 == 0 and g or p.leaf) end for i = 0, 6 do S(sin(i * 0.8) * 1.2, i * 1.15, 0, 1.9, g) end
	Anim(0.8, 8.8, 0, "sway", V(1, 0, 0), 1.4, 0.12, function() E(0, -0.6, -1.4, 5.6, 2, 6, H"5fd86a") E(0, -0.1, -1.5, 4.6, 1.2, 5, H"ff3f7a") Anim(0, 0.4, 1, "sway", V(1, 0, 0), 2, 0.22, function() E(0, 1.2, -2.4, 5.8, 2.6, 6, H"5fd86a") E(0, 0.7, -2.5, 4.8, 1.8, 5.2, H"ff3f7a") for i = 0, 6 do local a = -0.9 + i * 0.3 W(sin(a) * 2.5, -0.5, -2.4 - cos(a) * 2.7, 0.4, 1.1, 0.4, WHITE, SP, { 180, 0, 0 }) end S(-1.5, 2.6, -2.6, 1, WHITE) S(1.5, 2.6, -2.6, 1, WHITE) S(-1.5, 2.6, -3, 0.5, BLACK) S(1.5, 2.6, -3, 0.5, BLACK) end) for i = 0, 6 do local a = -0.9 + i * 0.3 W(sin(a) * 2.5, 0.2, -1.4 - cos(a) * 2.7, 0.4, 1, 0.4, WHITE) end end)
end
function L.trex()
	local c, b = H"5fae4a", H"d9e89a" E(0, 6, 1, 4.4, 5, 7, c) E(0, 5.4, 0, 3.4, 4, 5.6, b) for i = 0, 6 do S(0, 6 - i * 0.45, 4 + i * 1.2, 3.4 - i * 0.42, c) end for i = 0, 5 do W(0, 8.2 - i * 0.55, 0 + i * 1.7, 0.4, 1.1, 1.1, p.b) end
	for _, s in ipairs({ -1, 1 }) do E(s * 1.9, 4, 1.4, 1.9, 3.6, 2.8, c) C(s * 1.9, 0.6, 1.6, 1.1, 2.4, c) B(s * 1.9, 0, 0.7, 1.7, 0.8, 2.8, dark(c, 0.12)) Line(V(s * 1.6, 6.6, -2), V(s * 1.8, 5.4, -3.2), 0.5, c, SP, true) end S(0, 8.4, -1.8, 3.2, c)
	Anim(0, 10, -2.6, "sway", V(1, 0, 0), 1.6, 0.13, function() B(0, 0, -1.6, 3, 2.2, 4.6, c) B(0, -0.6, -1.4, 2.6, 0.5, 4, H"ff5f7a") Eyes(0, 2.3, -1.4, 1.1, 0.8) Anim(0, -0.4, 0.6, "sway", V(1, 0, 0), 2, 0.16, function() B(0, -1.3, -2, 2.8, 0.9, 4.2, c) for i = 0, 3 do for _, s in ipairs({ -1, 1 }) do W(s * 1.2, -0.45, -0.6 - i, 0.3, 0.5, 0.3, WHITE) end end end) for i = 0, 3 do for _, s in ipairs({ -1, 1 }) do W(s * 1.3, -0.5, -0.6 - i, 0.3, 0.55, 0.3, WHITE, SP, { 180, 0, 0 }) end end end)
end
function L.idol() local g = H"ffc928" for i = 0, 2 do B(0, i * 0.7, 0, 9 - i * 1.6, 0.72, 9 - i * 1.6, i % 2 == 0 and H"8f9a80" or H"a9b397") end At(0, 2.1, 0, 0, 1, function() B(0, 0, 0, 5.4, 7.4, 4.4, g, ME) B(0, 7.4, 0, 6.4, 1, 5.2, dark(g, 0.12), ME) for i = -2, 2 do B(i * 1.3, 8.4, 0, 0.9, 2.4 - abs(i) * 0.5, 0.9, i % 2 == 0 and p.a or H"43c7b0") end B(0, 4.6, -2.3, 5, 0.6, 0.6, dark(g, 0.15), ME) for _, s in ipairs({ -1, 1 }) do B(s * 1.4, 3.6, -2.2, 1.3, 0.8, 0.4, H"57ffb0", NE) B(s * 3.1, 2.6, 0, 0.9, 2.6, 1.6, dark(g, 0.1), ME) C(s * 3.1, 1.8, 0, 1.1, 0.7, p.a) end B(0, 2.4, -2.5, 1.2, 1.8, 0.9, dark(g, 0.08), ME) B(0, 0.8, -2.3, 3.2, 1.1, 0.4, H"5a3d10") for i = -1, 1 do B(i, 1, -2.45, 0.7, 0.7, 0.3, WHITE) end end) Emit(S(0, 13, 0, 0.5, g, NE), "spark", H"ffe96b", 16, 1.4) for i = 0, 3 do local a = i * pi / 2 + pi / 4 At(cos(a) * 6.4, 0, sin(a) * 6.4, 0, 1.5, Prop.torch) end end
-- Риф
function L.coralgarden() for i = 0, 6 do local a = i * 0.9 local r = i == 0 and 0 or 4.6 At(cos(a) * r, 0, sin(a) * r, i * 50, i == 0 and 4 or 2 + (i % 3) * 0.5, Prop.coral) end for i = 0, 5 do local a = i * 1.05 Anim(0, 5 + i, 0, "spin", V(0, 1, 0), 0.5 + (i % 3) * 0.2, 1, function() At(cos(a) * 6, 0, sin(a) * 6, -a * 57 + 90, 1, function() local c = ({ H"ffb52e", H"4cc9ff", H"ff5fb0" })[i % 3 + 1] E(0, 0, 0, 0.7, 1.3, 2, c) W(0, -0.5, 1.4, 0.2, 1, 0.9, light(c, 0.3)) S(0.32, 0.2, -0.6, 0.26, BLACK) S(-0.32, 0.2, -0.6, 0.26, BLACK) end) end) end end
function L.pearl() for _, u in ipairs({ 0, 1 }) do for i = -4, 4 do local a = i * 0.32 raw(V(1.7, 0.7, 6.4), CF(0, 1, 3) * ANG(u == 1 and 1.05 or 0, 0, 0) * ANG(0, a, 0) * CF(0, 0, -3.4), i % 2 == 0 and p.a or light(p.a, 0.45)) end end E(0, 1.7, 0.4, 7, 1.2, 5, H"ffd9e6") Anim(0, 4, -0.4, "bob", nil, 1, 0.35, function() local s = S(0, 0, 0, 3.6, H"fff6ff", NE) Lamp(s, H"ffe3ff", 22) Emit(s, "spark", H"ffffff", 14, 1.4) Ring(0, 0, 0, 3, 0.14, H"ffe14d", NE, 18) end) end
function L.shipwreck()
	At(0, 1.2, 0, 20, 1, function() local w, d = H"8a5a3a", H"6b4430" for i = 0, 6 do local t = i / 6 local wd = 4.6 * sin(0.7 + t * 2) B(0, t * 0.8, -6 + i * 2, wd, 3 + abs(t - 0.5) * 3, 2.05, i % 2 == 0 and w or d, SP, { 0, 0, 12 }) end B(0, 3.6, 6.4, 4.4, 3, 3, w, SP, { 0, 0, 12 }) B(0, 5.6, 6, 4.6, 0.4, 4, light(w, 0.15), SP, { 0, 0, 12 }) for i = -1, 1 do B(i * 1.2 + 0.4, 4.6, 7.95, 0.8, 0.9, 0.2, H"ffe29a", NE, { 0, 0, 12 }) end Line(V(0, 3, -1), V(-2.6, 14, -1), 0.7, d, SP, true) Line(V(-5.6, 10, -1), V(1.6, 11.6, -1), 0.4, d, SP, true) raw(V(6.2, 5, 0.25), CF(-1.4, 8, -1) * ANG(0, 0, 0.22), H"f3e9d2") raw(V(2.4, 1.6, 0.3), CF(-2.6, 13.6, -1) * ANG(0, 0, 0.22), H"23202e") S(-2.6, 13.8, -1.2, 0.8, WHITE) Line(V(0, 3.4, -6.5), V(0.2, 6, -10.5), 0.5, d, SP, true) end)
	At(5.4, 0, -3, -30, 1.2, function() B(0, 0, 0, 2.4, 1.2, 1.6, H"9a5f35") C(0, 0.6, 0, 1.6, 2.4, H"8a5230", SP, { 0, 0, 90 }) E(0, 1.2, -0.3, 2, 1, 1.2, H"ffd024", NE) B(0, 0.6, -0.85, 0.5, 0.6, 0.2, H"ffd024") end)
end
function L.lighthouse() for i = 0, 6 do C(0, i * 2, 0, 5 - i * 0.36, 2.02, i % 2 == 0 and WHITE or p.a) end C(0, 14, 0, 4.2, 0.5, H"2f3142") Ring(0, 15, 0, 2, 0.16, H"2f3142", SP, 12) local g = C(0, 14.5, 0, 2.2, 2.2, H"fff3b0", NE) Lamp(g, H"ffe9a0", 32, 2) Cone(0, 16.7, 0, 3.4, 2, p.a, SP, 4) B(0, 0, -2.4, 1.4, 2.4, 0.5, H"3a6fd8") for i = 0, 2 do B(0, 4.4 + i * 3, -2.2 + i * 0.4, 0.8, 1, 0.4, H"9fe8ff") end Anim(0, 15.6, 0, "spin", V(0, 1, 0), 0.9, 1, function() for _, s in ipairs({ -1, 1 }) do for i = 0, 3 do local b = B(s * (3 + i * 3), -0.6 - i * 0.2, 0, 3, 1.1 + i * 0.4, 1 + i * 0.4, H"fff3b0", NE) b.Transparency = 0.6 + i * 0.1 b.CastShadow = false end end end) At(5, 0, 1, -40, 0.7, function() house(5, 3.4, 4.4, H"fff0d0", p.b, H"3a6fd8") end) end
function L.octopus() local c = p.b E(0, 7, 0, 7, 8, 7, c) E(0, 9, 0.8, 6.2, 6, 6, light(c, 0.08)) Eyes(0, 6.6, -3.1, 1.5, 1.7) Ring(0, 4.6, -3.2, 0.8, 0.3, dark(c, 0.4), SP, 8, "z", nil, 0.5, 1) for i = 0, 7 do local a = i * pi / 4 Anim(cos(a) * 2, 3.4, sin(a) * 2, "sway", V(-sin(a), 0, cos(a)), 1 + (i % 3) * 0.2, 0.1, function() for j = 0, 5 do local t = j / 5 S(cos(a + t * 0.6) * t * 6, -t * 2.6 + sin(t * pi) * 0.4 + (j == 5 and 0.8 or 0), sin(a + t * 0.6) * t * 6, 2.3 - t * 1.4, j % 2 == 0 and c or light(c, 0.2)) end end) end C(0, 10.6, 0, 3, 0.4, H"23202e") C(0, 11, 0, 2, 2, H"23202e") C(0, 11.1, 0, 2.1, 0.5, p.a) end
function L.jellyfish() for i, t in ipairs({ { 0, 11, 0, 1.5 }, { -5, 6, -3, 0.7 }, { 5, 7.5, 2, 0.8 }, { 3, 5, -5, 0.5 } }) do Anim(t[1], t[2], t[3], "bob", nil, 0.8 + i * 0.1, 1.4, function() At(0, 0, 0, i * 40, t[4], function() local c = i % 2 == 1 and p.a or H"6ff7ff" local h = E(0, 1, 0, 7, 5, 7, c, GL) h.Transparency = 0.25 E(0, 1.4, 0, 4.4, 3, 4.4, light(c, 0.5), NE).Transparency = 0.2 Ring(0, -0.2, 0, 3.1, 0.6, light(c, 0.35), NE, 14) if i == 1 then Lamp(h, c, 26, 2) end for j = 0, 6 do local a = j * 0.9 for k = 0, 3 do B(cos(a) * (2 - k * 0.15) + sin(k * 1.4 + j) * 0.4, -1.8 - k * 1.6, sin(a) * 2, 0.3, 1.7, 0.3, light(c, 0.3 + k * 0.1), NE, { 0, 0, sin(k + j) * 14 }).Transparency = 0.15 + k * 0.17 end end end) end) end for i = 0, 5 do At(cos(i) * 4, 0, sin(i) * 4, 0, 1.4, Prop.seaweed) end end
function L.trident() for i = 0, 2 do C(0, i * 0.7, 0, 8 - i * 2, 0.72, i % 2 == 0 and H"dff6ff" or H"9fd8e8") end local g = H"ffd24a" C(0, 2, 0, 0.9, 11, g, ME) for i = 0, 4 do C(0, 3 + i * 2, 0, 1.2, 0.3, H"2ee6e6", NE) end B(0, 12.4, 0, 6.4, 0.9, 0.9, g, ME) for i = -1, 1 do C(i * 2.8, 12.8, 0, 0.8, i == 0 and 5.4 or 3.8, g, ME) Cone(i * 2.8, i == 0 and 18.2 or 16.6, 0, 1.6, 2, H"6ff7ff", NE, 4) end Lamp(S(0, 13, 0, 1.8, H"2ee6e6", NE), H"2ee6e6", 26, 2) Anim(0, 8, 0, "spin", V(0, 1, 0), 1.2, 1, function() Ring(0, 0, 0, 5, 0.6, H"4cd8ff", GL, 18) Ring(0, 3, 0, 3.8, 0.45, H"9ff1ff", GL, 16) end) for i = 0, 3 do local a = i * pi / 2 Anim(0, 4, 0, "spin", V(0, 1, 0), -0.6, 1, function() E(cos(a) * 7, sin(a * 2), sin(a) * 7, 1, 1, 1, H"9ff1ff", GL) end) end end
function L.leviathan() local c, b = H"2f7fd8", H"8ff3e0" for i = 0, 17 do local t = i / 17 local a = t * 7.5 S(cos(a) * (6.6 - t * 3), -0.6 + abs(sin(t * 9)) * 2.6 + t * 7, sin(a) * (6.6 - t * 3), 1.4 + sin(t * pi) * 1.8, i % 2 == 0 and c or light(c, 0.12)) if i % 2 == 0 then W(cos(a) * (6.6 - t * 3), 0.6 + abs(sin(t * 9)) * 2.6 + t * 7, sin(a) * (6.6 - t * 3), 0.3, 1.1, 1.3, b, NE, { 0, -a * 57, 0 }) end end Anim(1.2, 9.5, 2.6, "sway", V(0, 1, 0), 0.9, 0.35, function() B(0, 0, -1.4, 3, 2, 4, c) B(0, -0.8, -1.6, 2.6, 0.7, 3.4, b) Eyes(0, 1.7, -2.6, 1.1, 0.8, H"ff3b5c") for _, s in ipairs({ -1, 1 }) do for i = 0, 2 do raw(V(0.2, 1.4, 2.4 - i * 0.4), CF(s * 1.7, 1.2 + i * 0.5, 0.6) * ANG(0.5 + i * 0.3, s * 0.6, 0), b, NE) end end for i = -1, 1 do W(i * 0.8, -0.3, -3.2, 0.3, 0.5, 0.3, WHITE, SP, { 180, 0, 0 }) end end) end
-- Крига
function L.giantpine() C(0, 0, 0, 2.2, 3, p.trunk) for i = 0, 5 do C(0, 2.4 + i * 2, 0, 9.4 - i * 1.5, 1.3, i % 2 == 0 and p.leaf or dark(p.leaf, 0.08)) C(0, 3.6 + i * 2, 0, 7.8 - i * 1.4, 0.6, WHITE) end Cone(0, 14.6, 0, 1.6, 2, WHITE, SP, 3) for i = 0, 11 do local a, l = i * 1.1, i % 5 S(cos(a) * (4.4 - l * 0.7), 2.9 + l * 2, sin(a) * (4.4 - l * 0.7), 0.7, ({ H"ff4d5e", H"ffd24a", H"4cc9ff" })[i % 3 + 1], NE) end At(5.6, 0, -4, 0, 1, function() C(0, 0, 0, 2.2, 1.4, p.trunk) C(0, 1.4, 0, 2.2, 0.2, H"f0cf9a") end) end
function L.igloo() for i = 0, 4 do local a = i * 0.34 C(0, sin(a) * 5, 0, cos(a) * 11, 1.4, i % 2 == 0 and WHITE or H"cfeaff") end for i = 0, 2 do Ring(0, 1.1, -5.4 - i * 0.9, 1.9, 0.9, i % 2 == 0 and WHITE or H"cfeaff", SP, 9, "z", nil, -0.05, 0.55) end B(0, 0, -5, 2.4, 2.4, 0.3, H"1d3350") At(6, 0, -5, 0, 1, function() for i = 0, 3 do Line(V(cos(i * 1.57), 0.2, sin(i * 1.57)), V(0, 0.8, 0), 0.35, H"6b4430", SP, true) end Emit(S(0, 1, 0, 0.8, H"ffb02e", NE), "fire", nil, 22, 0.8) end) At(-6, 0, -4, 0, 1, function() C(0, 0, 0, 0.2, 4, H"6b4430") B(0.9, 2.8, 0, 1.8, 1.1, 0.1, p.b) end) end
function L.snowman() S(0, 3, 0, 7, WHITE) S(0, 8, 0, 5, WHITE) S(0, 11.8, 0, 3.6, WHITE) Eyes(0, 12.3, -1.6, 0.6, 0.45) Line(V(0, 11.7, -1.6), V(0, 11.5, -3.6), 0.6, H"ff8a24", SP, true) for i = -2, 2 do S(i * 0.38, 10.9 + abs(i) * 0.13, -1.55, 0.25, BLACK) end for i = 0, 2 do S(0, 9.4 - i * 1.2, -2.3 - (i == 1 and 0.2 or 0), 0.5, H"2f3142") end C(0, 10, 0, 3.7, 0.9, p.a) B(1.3, 7.4, -2.1, 0.9, 2.8, 0.4, p.a) C(0, 13.2, 0, 4.2, 0.35, H"23253d") C(0, 13.5, 0, 2.7, 2.4, H"23253d") C(0, 13.6, 0, 2.8, 0.6, H"ff4d5e") for _, s in ipairs({ -1, 1 }) do Anim(s * 2.2, 8.6, 0, "sway", V(0, 0, 1), 1.8, 0.25 * s, function() Line(V(0, 0, 0), V(s * 4, 2, 0), 0.4, H"6b4430") Line(V(s * 3, 1.5, 0), V(s * 3.4, 3, 0), 0.25, H"6b4430") end) end end
local function penguin() E(0, 1.7, 0, 2.2, 3.4, 2, H"23304a") E(0, 1.5, -0.4, 1.6, 2.6, 1.5, WHITE) S(0, 3.3, 0, 1.7, H"23304a") Eyes(0, 3.5, -0.65, 0.35, 0.45) W(0, 3, -1.1, 0.5, 0.35, 0.7, H"ffa02e") for _, s in ipairs({ -1, 1 }) do B(s * 1.1, 1, 0, 0.3, 1.7, 0.9, H"23304a", SP, { 0, 0, s * 18 }) B(s * 0.5, 0, -0.5, 0.7, 0.25, 1.1, H"ffa02e") end end
function L.penguins() C(0, -0.05, 0, 14, 0.3, H"bff4ff", GL) for i = 0, 2 do Anim(0, 0.2, 0, "spin", V(0, 1, 0), 0.6 + i * 0.2, 1, function() At(3 + i * 1.3, 0, 0, 0, 0.8 + i * 0.15, penguin) end) end At(0, 0.2, 0, 0, 1, function() C(0, 0, 0, 4, 1, H"e3f4ff") C(0, 1, 0, 3, 1, H"cfeaff") At(0, 2, 0, 0, 1.7, function() penguin() for i = 0, 4 do B(cos(i * 1.257) * 0.6, 4, sin(i * 1.257) * 0.6, 0.3, 0.8, 0.3, H"ffd024") end C(0, 3.95, 0, 1.4, 0.3, H"ffd024") end) end) for _, s in ipairs({ -1, 1 }) do B(s * 7, 0, 0, 0.3, 2, 3, WHITE) end end
function L.icespires() for i = 0, 8 do local a = i * 0.698 Crystal(cos(a) * 5, 0, sin(a) * 5, 2, R(6, 11), i % 2 == 0 and p.a or light(p.a, 0.4), 12, IC) end Crystal(0, 0, 0, 3.6, 18, H"bff4ff", 0, IC) local s = S(0, 9, 0, 3, H"58d8ff", NE) Lamp(s, H"9beeff", 28, 2) Emit(s, "spark", WHITE, 16, 1.4) Anim(0, 15, 0, "spin", V(0, 1, 0), 0.7, 1, function() for i = 0, 5 do local a = i * 1.05 raw(V(0.7, 2, 0.7), CF(cos(a) * 4, 0, sin(a) * 4), H"dffaff", IC) end end) end
function L.icecastle() castle(H"bfe6ff", H"3b7dff", H"58d8ff", WHITE) for i = 0, 5 do local a = i * 1.05 + 0.5 Crystal(cos(a) * 7.6, 0, sin(a) * 7.6, 1.2, R(3, 6), H"7de6ff", 14, IC) end end
function L.mammoth() local c = H"8a5a3a" E(0, 6, 1.4, 7, 7, 9, c) E(0, 7.6, 0, 6, 5, 6, light(c, 0.08)) for _, s in ipairs({ -1, 1 }) do for _, z in ipairs({ -1.6, 4 }) do C(s * 2, 0, z, 2, 4, dark(c, 0.08)) for i = -1, 1 do S(s * 2 + i * 0.6, 0.3, z - 0.9, 0.5, H"fff1d0") end end for i = 0, 4 do B(s * 3.2, 2.6 + (i % 2) * 0.4, -1.4 + i * 1.5, 0.6, 2.4, 1.3, dark(c, 0.15)) end end Anim(0, 8.4, -3.4, "sway", V(1, 0, 0), 1, 0.08, function() S(0, 0, -0.6, 5, c) S(0, 2.2, -0.2, 3, light(c, 0.12)) Eyes(0, 0.6, -2.7, 1.2, 0.7) for i = 0, 5 do S(0, -0.8 - i * 1.05, -3 - sin(i * 0.7) * 0.7, 1.7 - i * 0.16, dark(c, 0.05)) end for _, s in ipairs({ -1, 1 }) do for i = 0, 5 do local t = i / 5 S(s * (1.3 + sin(t * 2.4) * 1.3), -1.4 - sin(t * 3) * 2, -2.6 - t * 3.6, 0.95 - t * 0.55, H"fff4da") end E(s * 2.7, 0.2, 0.2, 0.7, 3.2, 2.6, dark(c, 0.1)) end end) E(0, 9.4, 2, 5, 1.2, 5, WHITE) end
function L.frostdragon() dragon(H"7fd4ff", H"e8fbff", H"3b7dff", H"9ff1ff") for i = 0, 4 do local a = i * 1.257 + 0.6 Crystal(cos(a) * 7.4, 0, sin(a) * 7.4, 1.2, R(3, 5), H"9beeff", 14, IC) end end
-- Сакура
function L.giantsakura() local t = H"5e3b33" Line(V(0, 0, 0), V(0.8, 4, 0), 2.8, t, SP, true) Line(V(0.8, 3.8, 0), V(-0.6, 8, 0.6), 2.2, t, SP, true) for i = 0, 5 do local a = i * 1.05 Line(V(-0.4, 7, 0.4), V(cos(a) * 5, 9.6 + i % 2, sin(a) * 5), 0.8, t, SP, true) E(cos(a) * 5.2, 10.6 + i % 2, sin(a) * 5.2, 6, 3.8, 6, i % 2 == 0 and p.leaf2 or light(p.leaf2, 0.3)) end E(-0.4, 13, 0.4, 8.6, 5, 8.6, light(p.leaf2, 0.15)) Emit(E(0, 10, 0, 9, 0.5, 9, p.leaf2), "fall", H"ffc4e0", 26, 1) At(4, 0, -4.6, -30, 1, function() B(0, 0.9, 0, 3.6, 0.3, 1.2, H"c9683c") B(-1.3, 0, 0, 0.3, 0.9, 1, H"7a4a2c") B(1.3, 0, 0, 0.3, 0.9, 1, H"7a4a2c") end) end
local function torii(c) for _, s in ipairs({ -1, 1 }) do C(s * 2.6, 0, 0, 0.8, 7, c) C(s * 2.6, 0, 0, 1.1, 0.8, H"23202e") end B(0, 5.4, 0, 6.6, 0.6, 0.6, c) B(0, 7, 0, 8, 0.6, 1, c) B(0, 7.6, 0, 9, 0.5, 1.3, H"23202e") for _, s in ipairs({ -1, 1 }) do W(s * 4.6, 7.6, 0, 1.3, 0.7, 1, H"23202e", SP, { 0, s * 90, 0 }) end B(0, 6, 0, 0.9, 1, 0.4, H"ffd24a") end
function L.torii() for i = 0, 3 do At(0, 0.1 + i * 0.7, -7 + i * 4.2, 0, 0.85 + i * 0.16, function() torii(p.b) end) for j = 0, 3 do B(0, -0.4 + i * 0.7 + j * 0.17, -8.4 + i * 4.2 + j, 3.4, 0.4 + i * 0.1, 1.05, H"b9bcc9") end end At(-4.6, 0, 0, 0, 1.5, Prop.stonelantern) At(4.6, 0, 0, 0, 1.5, Prop.stonelantern) At(0, 3, 8.6, 0, 1, function() B(0, -3, 0, 4, 3, 3, H"b9bcc9") S(0, 1.4, 0, 2.6, H"ffd24a", NE) end) end
function L.teahouse() B(0, 0, 0, 10, 0.7, 9, H"a5703f") At(0, 0.7, 0, 0, 1, function() B(0, 0, 0.6, 7, 3.8, 6, H"fff6e3") for i = -3, 3 do B(i * 1.16, 0, -2.5, 0.2, 3.8, 0.2, H"6b4430") end for i = 1, 2 do B(0, i * 1.3, -2.5, 7, 0.16, 0.2, H"6b4430") end pagodaRoof(3.8, 10.6, H"3f5f8a") B(0, 4.95, 0.4, 4, 2, 3.6, H"fff6e3") pagodaRoof(6.9, 6.6, H"3f5f8a") for _, s in ipairs({ -1, 1 }) do Anim(s * 4.2, 3.6, -4, "sway", V(0, 0, 1), 1.6, 0.18, function() C(0, -1.6, 0, 1.1, 1.3, H"ff5a4a", NE) C(0, -0.4, 0, 0.6, 0.3, H"ffd24a") end) end end) end
function L.panda() At(0, 0, 0, 0, 1.5, function() local w, b = WHITE, H"23232e" E(0, 2.6, 0, 5, 5, 4.4, w) S(0, 6, -0.3, 3.8, w) for _, s in ipairs({ -1, 1 }) do S(s * 1.4, 7.6, -0.1, 1.3, b) E(s * 0.85, 6.2, -1.9, 1, 1.2, 0.8, b, SP, { 0, 0, s * 20 }) S(s * 0.8, 6.3, -2.3, 0.4, WHITE) E(s * 2, 0.8, -2, 1.6, 1.7, 2.6, b) S(s * 2, 0.9, -3.3, 1, H"ff9fb8") end E(0, 5.4, -2.1, 1.4, 0.9, 0.8, w) S(0, 5.7, -2.5, 0.45, b) Line(V(-2.2, 3.8, -0.5), V(-1, 3.8, -2.8), 1.3, b, SP, true) Anim(2.2, 4, -0.6, "sway", V(1, 0, 0), 2, 0.25, function() Line(V(0, 0, 0), V(-1, 0.8, -2.2), 1.3, b, SP, true) Line(V(-2.4, 0.4, -2.6), V(0.8, 1.6, -2.6), 0.4, H"6fbf4a", SP, true) end) end) for i = 0, 3 do At(-5 + i * 3.3, 0, 5.6, i * 40, 1.7, Prop.bamboo) end end
function L.pagoda() B(0, 0, 0, 11, 0.8, 11, H"b9bcc9") for i = 0, 4 do local w, y = 7.4 - i * 1.05, 0.8 + i * 3 B(0, y, 0, w, 2, w, i % 2 == 0 and H"fff0dc" or H"ffe3c9") for _, s in ipairs({ -1, 1 }) do for _, q in ipairs({ -1, 1 }) do B(s * w / 2, y, q * w / 2, 0.5, 2, 0.5, p.b) end end B(0, y + 0.3, -w / 2, w * 0.4, 1.3, 0.2, H"ffe29a", NE) pagodaRoof(y + 2, w + 3, p.b) end C(0, 16.8, 0, 0.4, 3, H"ffd24a", ME) for i = 0, 3 do C(0, 17 + i * 0.6, 0, 1.4 - i * 0.25, 0.25, H"ffd24a", ME) end end
function L.koi() C(0, 0, 0, 12, 0.3, p.liquid, GL).Transparency = 0.1 Ring(0, 0.3, 0, 6.2, 0.9, H"a9adbd", SP, 18) C(0, 0, 0, 3.6, 1.6, H"a9adbd") C(0, 1.6, 0, 2, 2, H"c3c7d4") C(0, 3.6, 0, 4, 0.5, H"a9adbd") local f = E(0, 4.2, 0, 3.4, 0.6, 3.4, p.liquid, GL) Emit(f, "spark", H"dff8ff", 26, 1) for i = 0, 4 do Anim(0, 0.7, 0, "spin", V(0, 1, 0), 0.5 + i * 0.12, 1, function() At(3 + (i % 3) * 0.9, 0, 0, 0, 0.9, function() E(0, 0, 0, 0.8, 0.7, 2.2, i % 2 == 0 and H"ff7a2e" or WHITE) E(0, 0.15, -0.3, 0.6, 0.6, 0.9, i % 2 == 0 and WHITE or H"ff5a3c") W(0, -0.2, 1.4, 0.15, 0.6, 0.8, H"ffb08a") end) end) end Anim(0, 8.4, 0, "spin", V(0, 1, 0), 0.7, 1, function() for _, s in ipairs({ -1, 1 }) do At(s * 2.8, 0, 0, s > 0 and 0 or 180, 1.4, function() for i = 0, 5 do local t = i / 5 S(sin(t * 2) * 0.6, sin(t * pi) * 1.4, -2 + t * 4, 1.5 - abs(t - 0.3) * 1.4, i % 2 == 0 and (s > 0 and H"ff7a2e" or WHITE) or (s > 0 and WHITE or H"ff5a3c")) end W(0.4, -0.6, 2.4, 0.2, 1.6, 1.2, H"ffb08a") S(0.4, 0.9, -2.1, 0.35, BLACK) S(-0.6, 0.9, -2.1, 0.35, BLACK) end) end end) end
function L.kitsune() local c = H"ffa24a" C(0, 0, 0, 7, 0.8, H"b9bcc9") At(0, 0.8, 0, 0, 1.25, function() E(0, 2.6, 0.4, 3, 4.4, 3.4, c) E(0, 2.6, -0.6, 2, 3.4, 2, WHITE) for _, s in ipairs({ -1, 1 }) do C(s * 0.8, 0, -1.2, 0.8, 2.4, c) S(s * 0.8, 0.3, -1.5, 0.9, H"5e3b33") end S(0, 5.6, -0.4, 2.8, c) E(0, 5.1, -1.6, 1.4, 1, 1.8, WHITE) S(0, 5.3, -2.5, 0.35, BLACK) for _, s in ipairs({ -1, 1 }) do W(s * 0.95, 6.6, -0.2, 0.9, 1.5, 0.6, c) S(s * 0.75, 5.9, -1.55, 0.4, H"3ad0ff", NE) B(s * 0.9, 5.2, -1.4, 0.7, 0.14, 0.3, H"e0413c") end for i = -4, 4 do Anim(0, 2, 2, "sway", V(0, 0, 1), 1.1, 0.06 * (i % 2 == 0 and 1 or -1), function() for j = 1, 4 do local a = i * 0.36 S(sin(a) * j * 1.35, cos(a) * j * 1.35, 0.6 + sin(j * 0.7) * 1, 1 + sin(j / 4 * pi) * 0.9, j == 4 and WHITE or c) end end) end end) for i = 0, 5 do local a = i * 1.05 Anim(cos(a) * 6, 3 + i % 2, sin(a) * 6, "bob", nil, 1.2, 0.8, function() Emit(S(0, 0, 0, 0.8, H"58d8ff", NE), "fire", H"58d8ff", 14, 0.6) end) end end
function L.moongate() Ring(0, 6.4, 0, 6.2, 1.8, H"e6e8f2", SP, 22, "z", H"cdd1e0", -0.14, 0.64) B(0, 0, 0, 10, 1.2, 3, H"a9adbd") for i = 0, 2 do B(0, i * 0.4, -2.6 + i * 0.6, 5 - i * 0.3, 0.42, 1, H"b9bcc9") end Anim(0, 7, 0.4, "bob", nil, 0.7, 0.4, function() local m = S(0, 0, 0, 7.4, H"fff6d0", NE) Lamp(m, H"fff0b8", 30, 2) S(1.4, 1.2, -3, 1.4, H"f0dfa0") S(-1.4, -1, -3.1, 1, H"f0dfa0") S(0.4, -1.8, -2.9, 0.8, H"f0dfa0") end) for _, s in ipairs({ -1, 1 }) do At(s * 6.6, 0, 1, s * 60, 1.5, Prop.sakura) end for i = 0, 4 do E(-5 + i * 2.5, 1.4 + (i % 2), -1.8, 3, 1, 1.4, WHITE).Transparency = 0.25 end end
-- Вулкан
function L.basaltcols() for i = 0, 18 do local a, r = i * 2.4, math.sqrt(i) * 1.75 local h = 13 - r * 1.35 + R(-1.4, 1.4) C(cos(a) * r, 0, sin(a) * r, 2.3, h, i % 2 == 0 and H"3a313f" or H"4d4252") if i % 3 == 0 then C(cos(a) * r, h, sin(a) * r, 1.5, 0.2, p.a, NE) end end end
function L.lavalake() local l = C(0, 0, 0, 13, 0.3, p.liquid, NE) Lamp(l, p.a, 28, 2) for i = 0, 6 do local a = i * 0.9 C(cos(a) * (2 + i % 3 * 1.6), 0.1, sin(a) * (2 + i % 3 * 1.6), 2.2, 0.5, H"33272d") end for i = 0, 4 do local a = i * 1.257 Emit(S(cos(a) * 4, 0.3, sin(a) * 4, 1, p.b, NE), "fire", nil, 12, 1) end Anim(0, 0, 0, "bob", nil, 0.8, 1, function() E(0, 2, 0, 5, 7, 4.6, p.a, NE) Eyes(0, 3.6, -2, 1, 1.1) E(0, 2, -2.1, 1.6, 0.9, 0.6, H"4a1208") for _, s in ipairs({ -1, 1 }) do Line(V(s * 2.2, 2.4, 0), V(s * 4.4, 4.6, -0.6), 1.3, p.b, NE, true) S(s * 4.5, 4.8, -0.6, 1.8, p.b, NE) end end) end
function L.forge() At(0, 0, 1, 0, 1, function() house(9, 4.6, 7, H"6e6270", H"3a313f", H"2b2430") B(0, 0, -3.6, 3.4, 3, 0.4, H"ff7a1f", NE) C(3, 4, 1.4, 2.4, 7.4, H"4d4252") Emit(C(3, 11.4, 1.4, 2.9, 0.6, H"33272d"), "smoke", H"6b5a5a", 9, 1.4) end) At(-4.6, 0, -5.4, 20, 1.2, function() B(0, 0, 0, 1.4, 1, 1, H"5a5f70") B(0, 1, 0, 2.6, 0.8, 1.2, H"7f8698", ME) Cone(1.4, 1.1, 0, 0.8, 0.6, H"7f8698", ME, 2) B(-0.2, 1.8, 0, 1.6, 0.18, 0.3, H"ffb02e", NE) Anim(0.4, 1.9, 1.6, "sway", V(1, 0, 0), 5, 0.5, function() Line(V(0, 0, 0), V(0, 1.6, -1), 0.25, H"8a5a3a") B(0, 1.2, -1.2, 0.7, 0.7, 1.4, H"9aa3b8", ME) end) end) At(4.6, 0, -5.4, 0, 1.2, function() C(0, 0, 0, 2, 1.4, H"8a5a3a") C(0, 1.2, 0, 1.7, 0.25, H"49c4ff", GL) end) for i = 0, 2 do B(-6.6 + i * 0.4, i * 0.6, 2, 2, 0.6, 1, H"ffd024", ME) end end
function L.skull() local b = H"f3e6cc" E(0, 7.4, 0.8, 10, 9, 10, b) B(0, 1.4, -2, 6.4, 4, 5.4, b) E(-2.1, 6.6, -3.5, 3, 3.2, 2.6, H"1c1216") E(2.1, 6.6, -3.5, 3, 3.2, 2.6, H"1c1216") S(-2.1, 6.4, -4.2, 1.2, p.a, NE) S(2.1, 6.4, -4.2, 1.2, p.a, NE) W(0, 3.9, -4.6, 1.2, 1.6, 0.6, H"1c1216") for i = -2, 2 do B(i * 1.15, 1.5, -4.8, 0.95, 1.6, 0.5, WHITE) B(i * 1.15, 0, -4.4, 0.95, 1, 0.5, WHITE) end B(0, 0, -2, 6, 0.7, 5, dark(b, 0.1)) for _, s in ipairs({ -1, 1 }) do for i = 0, 4 do local t = i / 4 S(s * (4.2 + sin(t * 1.7) * 3), 9.6 + t * 4.4, 0.4 - t, 2 - t * 1.4, H"4a2f38") end end Emit(S(0, 11.6, 1, 1, p.a, NE), "fire", nil, 26, 2) end
function L.volcano() for i = 0, 7 do C(0, i * 1.7, 0, 16 - i * 1.5, 1.75, i % 2 == 0 and H"4a3b41" or H"57464d", SP) end local l = C(0, 13.3, 0, 4.4, 0.6, p.liquid, NE) Lamp(l, p.a, 34, 2) Emit(l, "fire", nil, 34, 3) Emit(S(0, 14, 0, 0.6, p.a, NE), "smoke", H"5a4648", 10, 3) for i = 0, 5 do local a = i * 1.05 + 0.3 for j = 0, 7 do if j < 5 + i % 3 then local r = 2.5 + j * 0.76 local aa = a + sin(j * 1.3) * 0.07 raw(V(1.1 + (j % 2) * 0.4, 1.8, 0.8), CF(cos(aa) * r, 12.9 - j * 1.7, sin(aa) * r) * ANG(0, -aa + pi / 2, 0), j % 2 == 0 and p.a or p.b, NE) end end end for i = 0, 4 do Anim(cos(i * 1.257) * 3.6, 17 + i % 3, sin(i * 1.257) * 3.6, "bob", nil, 2, 1.6, function() B(0, 0, 0, 1, 1, 1, H"33272d", SP, { 30, 30, 10 }) S(0, 0.5, 0, 0.9, p.b, NE) end) end end
function L.phoenix() Cone(0, 0, 0, 6, 5, H"4a3b41", SP, 5, 0.6) Anim(0, 10, 0, "bob", nil, 1, 0.8, function() local r, o, y = H"ff3b1f", H"ff8a24", H"ffd94a" E(0, 0, 0, 2.8, 3.4, 4, r, NE) E(0, 0, -0.6, 2, 2.6, 3, o, NE) S(0, 2.4, -1.6, 2, r, NE) W(0, 2.2, -2.8, 0.6, 0.6, 1, y, NE) S(-0.6, 2.8, -2.3, 0.4, WHITE) S(0.6, 2.8, -2.3, 0.4, WHITE) for i = -1, 1 do raw(V(0.35, 1.8, 0.35), CF(i * 0.35, 3.8, -1.4) * ANG(0.4, 0, i * -0.35), y, NE) end for _, s in ipairs({ -1, 1 }) do flap(s * 1.2, 0.8, 0, 2.6, 0.4, function() for i = 0, 6 do local t = i / 6 raw(V(1.5, 0.3, 4.6 - t * 1.6), CF(s * (1 + i * 1.05), t * 2.2, 0.7 + t * 0.8) * ANG(0, s * -t * 0.5, s * 0.3), i % 3 == 0 and r or i % 3 == 1 and o or y, NE) end end, s < 0) end for i = -2, 2 do for j = 0, 4 do S(i * (0.6 + j * 0.45), -0.8 - j * 0.9, 2 + j * 1.1, 1.3 - j * 0.16, j == 4 and y or (i + j) % 2 == 0 and r or o, NE) end end local c = S(0, 0, 0, 1, o, NE) Lamp(c, o, 32, 2) Emit(c, "fire", nil, 40, 2.6) end) end
function L.firedragon() dragon(H"c9302c", H"ffb52e", H"5a1a22", H"ff8a24") for i = 0, 6 do E(6 + cos(i) * 1.6, 0.3, 5 + sin(i) * 1.6, 1.8, 0.9, 1.8, H"ffd024", ME) end end
function L.magmacore() for i = 0, 5 do local a = i * 1.05 for j = 0, 5 do local t = j / 5 raw(V(1.6 - t, 2.8, 1.6 - t), CF(cos(a) * (6.4 - sin(t * 2.2) * 2 + t), 0.8 + j * 2.2, sin(a) * (6.4 - sin(t * 2.2) * 2 + t)) * ANG(0, -a, 0) * ANG(0, 0, 0.4 - t * 0.9), j % 2 == 0 and H"33272d" or H"4a3b41") end end Anim(0, 8, 0, "bob", nil, 1.2, 0.5, function() local s = S(0, 0, 0, 6, H"ff5a1f", NE) Lamp(s, p.a, 36, 2.5) Emit(s, "fire", nil, 34, 3) end) for k = 0, 1 do Anim(0, 8, 0, "spin", V(k, 1, 0), 0.8 - k * 1.9, 1, function() for i = 0, 7 do local a = i * 0.785 raw(V(1.8, 1.4, 1.3), CF(cos(a) * (4.2 + k), 0, sin(a) * (4.2 + k)) * ANG(a, a, 0), i % 2 == 0 and H"33272d" or p.b, i % 2 == 0 and SP or NE) end end, { k * 50, 0, k * 20 }) end end
-- Цукерки
function L.lollipops() for i, t in ipairs({ { 0, 1, 11, 7 }, { -5, -2, 7, 4.6 }, { 5, -2.6, 8, 5 }, { 2, 5.6, 6, 4 }, { -3.6, 5, 9, 4.4 } }) do local c = ({ H"ff5fb0", H"4cc9ff", H"8a6bff", H"57e36a", H"ffb52e" })[i] C(t[1], 0, t[2], 0.7, t[3], WHITE) Anim(t[1], t[3] + t[4] * 0.4, t[2], "spin", V(0, 0, 1), 0.6, 1, function() for j = 0, 3 do C(0, -0.4 - j * 0.06, 0, t[4] * (1 - j * 0.24), 0.9 + j * 0.14, j % 2 == 0 and c or WHITE, SP, { 90, 0, 0 }) end for j = 0, 5 do raw(V(t[4] * 0.12, t[4] * 0.4, 1.04), ANG(0, 0, j * 1.047) * CF(t[4] * 0.12, t[4] * 0.28, 0), light(c, 0.5)) end end) B(t[1], t[3] - 0.8, t[2] - 0.4, 2.2, 0.8, 0.3, c) end end
function L.gingerbread() local g = H"c47a3c" At(0, 0, 0, 0, 1, function() B(0, 0, 0, 8, 5, 7, g) Gable(0, 5, 0, 10, 4.6, 8.4, H"fff6ff") Gable(0, 5.5, 0, 8.6, 4.4, 9, p.a) B(0, 0, -3.6, 1.8, 2.8, 0.3, H"6e3826") Ring(0, 2.8, -3.7, 1.1, 0.35, WHITE, SP, 8, "z", H"ff3f5e", 0, 0.5) for _, s in ipairs({ -1, 1 }) do B(s * 2.6, 1.6, -3.55, 1.5, 1.5, 0.2, H"fff0a8", NE) B(s * 2.6, 1.3, -3.7, 1.9, 0.3, 0.4, WHITE) B(s * 4, 0, -3.5, 0.6, 5, 0.6, WHITE) for i = 0, 3 do S(s * (1.2 + i * 1), 8.6 - i * 0.98, -4.5, 0.8, ({ H"ff5f7a", H"57e36a", H"ffe14d", H"4cc9ff" })[i + 1]) end end S(0, 9.6, -4.4, 1, H"ff2e4d") At(2.4, 6, 1.6, 0, 1.5, function() B(0, 0, 0, 1, 3, 1, H"8a4b32") E(0, 3, 0, 1.6, 0.8, 1.6, WHITE) end) end) for _, s in ipairs({ -1, 1 }) do At(s * 2.6, 0, -6.4, s > 0 and 0 or 180, 1.3, Prop.candycane) end end
function L.donut() for i, y in ipairs({ 2, 6.2 }) do local c = i == 1 and H"ff8ac6" or H"7a4326" local r = 5 - (i - 1) for j = 0, 13 do local a = j * 0.4488 S(cos(a) * r, y, sin(a) * r, 4.2 - i * 0.3, H"e0a05c") S(cos(a) * r, y + 0.7, sin(a) * r, 3.8 - i * 0.3, c) end for j = 0, 17 do local a, rr = j * 2.4, r + sin(j * 3) * 0.9 raw(V(0.25, 0.25, 0.8), CF(cos(a) * rr, y + 2.62 - i * 0.12, sin(a) * rr) * ANG(0, j, 0), ({ H"ffe14d", H"4cc9ff", H"57e36a", WHITE })[j % 4 + 1]) end end S(0, 9, 0, 1.8, H"ff2e4d") Line(V(0, 9.6, 0), V(0.6, 11.4, 0), 0.2, H"4f7a2c") end
function L.icecream() for i = 0, 6 do C(0, i * 1.1, 0, 2 + i * 0.75, 1.12, i % 2 == 0 and H"e0a04a" or H"c98838") end S(0, 9.4, 0, 7.4, H"fff0d0") for i = 0, 6 do S(cos(i * 0.9) * 3, 7.8, sin(i * 0.9) * 3, 1.8, H"fff0d0") end S(0, 13.4, 0, 6, H"ff9fd0") for i = 0, 5 do S(cos(i * 1.05) * 2.4, 12, sin(i * 1.05) * 2.4, 1.6, H"ff9fd0") end S(0, 16.8, 0, 4.6, H"8ff3d0") S(0, 19.4, 0, 1.6, H"ff2e4d") Line(V(1.8, 16, 0), V(4.4, 20.6, 0), 0.9, H"c47a3c", SP, true) Line(V(1.8, 16, 0.4), V(4, 19.8, 0.8), 0.9, H"6e3826", SP, true) for i = 0, 9 do raw(V(0.25, 0.8, 0.25), CF(cos(i * 0.7) * 2.8, 14.4 + i % 2, sin(i * 0.7) * 2.8) * ANG(i, i, 0), i % 2 == 0 and H"4cc9ff" or H"ffe14d") end end
function L.cake() local cs = { H"fff0f8", H"ff9fd0", H"fff0d0" } for i = 0, 2 do local d, y = 13 - i * 3.8, i * 3.8 C(0, y, 0, d, 3.8, cs[i + 1]) C(0, y + 3.1, 0, d + 0.5, 0.9, i % 2 == 0 and p.a or WHITE) local n = 14 - i * 3 for j = 0, n - 1 do local a = j * 2 * pi / n B(cos(a) * (d / 2 + 0.05), y + 3.2 - R(0.8, 2), sin(a) * (d / 2 + 0.05), 0.7, 1.4, 0.7, i % 2 == 0 and p.a or WHITE) S(cos(a) * d / 2 * 0.9, y + 4.1, sin(a) * d / 2 * 0.9, 0.9, j % 2 == 0 and H"ff2e4d" or WHITE) end end for i = 0, 4 do local a = i * 1.257 C(cos(a) * 1.4, 11.4, sin(a) * 1.4, 0.4, 2.2, i % 2 == 0 and H"4cc9ff" or H"ffe14d") Emit(S(cos(a) * 1.4, 14, sin(a) * 1.4, 0.5, H"ffb02e", NE), "fire", nil, 8, 0.4) end end
function L.gumball() C(0, 0, 0, 7, 1, H"b5223c") for i = 0, 3 do C(0, 1 + i * 1.2, 0, 6 - i * 0.6, 1.22, i % 2 == 0 and H"ff3f5e" or H"e02f4f") end B(0, 1.8, -2.9, 1.8, 1.8, 0.6, H"c9d3de", ME) C(0, 2.2, -3.2, 1, 0.4, H"ffd24a", ME, { 90, 0, 0 }) local gl = S(0, 10.4, 0, 10, H"dff8ff", GL) gl.Transparency = 0.72 for i = 0, 34 do local a, r = i * 2.4, math.sqrt(i / 34) * 3.4 S(cos(a) * r, 7.4 + (i % 4) * 1.25, sin(a) * r, 1.5, ({ H"ff5f7a", H"57e36a", H"ffe14d", H"4cc9ff", H"b06bff", H"ff9a3c" })[i % 6 + 1]) end C(0, 14.9, 0, 4, 0.8, H"ff3f5e") S(0, 16.1, 0, 1.4, H"ffd24a", ME) end
function L.chocofountain() local c = H"6e3826" for i = 0, 3 do local d, y = 11 - i * 2.8, i * 3.4 C(0, y, 0, 1.6, 3.4, H"c9d3de", ME) C(0, y, 0, d, 0.7, H"e9e9f2", ME) C(0, y + 0.55, 0, d - 0.6, 0.3, light(c, 0.1), GL) if i > 0 then local n = 9 - i for j = 0, n - 1 do local a = j * 2 * pi / n B(cos(a) * d / 2, y - 2.7, sin(a) * d / 2, 0.9, 3.4, 0.9, j % 2 == 0 and c or light(c, 0.12), GL) end end end Emit(S(0, 13, 0, 1.8, c, GL), "spark", H"c98838", 20, 1) for i = 0, 5 do local a = i * 1.05 At(cos(a) * 6.6, 0, sin(a) * 6.6, 0, 1, function() C(0, 0, 0, 0.2, 2.4, H"f0cf9a") if i % 2 == 0 then Cone(0, 2, 0, 1.4, 1.4, H"ff2e4d", SP, 3, 0.4) else B(0, 2, 0, 1.3, 1.2, 1.3, WHITE) end end) end end
function L.gummybear() local c = p.a At(0, 0, 0, 0, 1.6, function() local function g(...) local o = E(...) o.Material = GL o.Transparency = 0.12 return o end local r = H"ff4d7a" g(0, 3, 0, 5, 5.4, 4, r) g(0, 3, -0.8, 3.4, 3.8, 3, light(r, 0.3)) g(0, 6.8, 0, 4, 3.8, 3.6, r) for _, s in ipairs({ -1, 1 }) do g(s * 1.5, 8.4, 0, 1.5, 1.5, 1.1, r) g(s * 2.5, 4, -0.8, 1.6, 2.8, 1.8, r) g(s * 1.6, 0.7, -1.4, 1.9, 1.7, 2.8, r) S(s * 0.8, 7.2, -1.55, 0.55, BLACK) end g(0, 6.3, -1.6, 1.7, 1.3, 1, light(r, 0.35)) S(0, 6.6, -2.05, 0.45, BLACK) C(0, 8.4, 0, 2.8, 0.7, H"ffd024", ME) for i = 0, 5 do local a = i * 1.05 B(cos(a) * 1.25, 9, sin(a) * 1.25, 0.5, 1.2, 0.5, H"ffd024", ME) S(cos(a) * 1.25, 10.3, sin(a) * 1.25, 0.45, i % 2 == 0 and c or H"b06bff", NE) end end) end
-- Привиди
function L.bigpumpkin() for i = 0, 7 do local a = i * 0.785 E(cos(a) * 2.2, 4.4, sin(a) * 2.2, 6, 8.4, 6, i % 2 == 0 and H"ff8a24" or H"ff9d3f") end Line(V(0, 8, 0), V(0.8, 11, 0.4), 1.4, H"4f7a2c", SP, true) for _, s in ipairs({ -1, 1 }) do W(s * 2, 5, -4.7, 1.1, 1.7, 1.8, H"fff07a", NE, { 0, 90 * s, 0 }) end for i = -3, 3 do B(i * 0.85, 2.8 + abs(i) * 0.32, -5.1 + abs(i) * 0.17, 0.9, i % 2 == 0 and 1 or 0.6, 0.5, H"fff07a", NE) end Lamp(S(0, 4, 0, 1, H"ffb02e", NE), H"ffa02e", 24, 2) for i = 0, 3 do At(cos(i * 1.6) * 7, 0, sin(i * 1.6) * 7, i * 50, 1.5, Prop.pumpkin) end end
function L.crypt() local c = H"7f7c92" for i = 0, 1 do B(0, i * 0.6, 0, 10 - i, 0.62, 9 - i, i == 0 and c or light(c, 0.1)) end At(0, 1.2, 0.6, 0, 1, function() B(0, 0, 0, 6.4, 5, 6, c) Gable(0, 5, 0, 8, 2.6, 7.4, dark(c, 0.3)) for _, s in ipairs({ -1, 1 }) do C(s * 2.4, 0, -3.6, 0.8, 5, light(c, 0.2)) end B(0, 0, -3.05, 2.2, 3.6, 0.2, H"7dff5c", NE).Transparency = 0.3 B(0, 7.4, -3.4, 0.4, 2.4, 0.4, light(c, 0.3)) B(0, 8.6, -3.4, 1.6, 0.4, 0.4, light(c, 0.3)) end) for i = 0, 5 do At(-6 + i * 2.4, 0, -6.6 + (i % 2) * 0.8, 0, 1.4, Prop.grave) end Anim(3.4, 4, -5, "bob", nil, 1.2, 0.8, function() local g = E(0, 0, 0, 1.8, 2.6, 1.8, WHITE, NE) g.Transparency = 0.35 S(-0.35, 0.4, -0.7, 0.35, BLACK) S(0.35, 0.4, -0.7, 0.35, BLACK) end) end
function L.spookytree() local c = H"3d2f3a" C(0, 0, 0, 4, 8, c) for i = 0, 6 do local a = i * 0.9 Line(V(cos(a) * 1.4, 1.4, sin(a) * 1.4), V(cos(a) * 5, -0.2, sin(a) * 5), 1, c) local e = V(cos(a) * 4.4, 11 + (i % 3), sin(a) * 4.4) Line(V(0, 7, 0), e, 1, c) Line(e, e + V(cos(a + 0.8) * 2.6, 2, sin(a + 0.8) * 2.6), 0.5, c) Line(e, e + V(cos(a - 0.7) * 2.4, 0.6, sin(a - 0.7) * 2.4), 0.45, c) if i % 2 == 0 then Anim(e.X, e.Y - 0.3, e.Z, "sway", V(1, 0, 0), 1.4, 0.2, function() Line(V(0, 0, 0), V(0, -2.4, 0), 0.1, H"d9d0e0") B(0, -3.8, 0, 1.1, 1.4, 1.1, H"7dff5c", NE) end) end end for _, s in ipairs({ -1, 1 }) do W(s * 0.9, 5, -2, 0.9, 1, 1, p.b, NE, { 0, 90 * s, 0 }) end for i = -2, 2 do B(i * 0.55, 3.2 + (i % 2) * 0.35, -2, 0.55, 0.8, 0.4, p.b, NE) end end
function L.cauldron() local c = H"2f2a3a" for i = 0, 2 do local a = i * 2.09 Line(V(cos(a) * 3, 0, sin(a) * 3), V(cos(a) * 2.4, 2.4, sin(a) * 2.4), 0.8, c) end Emit(S(0, 0.6, 0, 1.6, H"ff8a24", NE), "fire", nil, 22, 1.4) E(0, 5, 0, 9, 7.4, 9, c) C(0, 7.4, 0, 8.6, 0.8, light(c, 0.15)) local l = C(0, 7.7, 0, 7.4, 0.7, p.b, NE) Lamp(l, p.b, 26, 2) Emit(l, "smoke", H"9dff7a", 8, 1.6) for i = 0, 6 do Anim(cos(i * 0.9) * 2.3, 8.6, sin(i * 0.9) * 2.3, "bob", nil, 1.6 + i * 0.2, 0.7, function() S(0, 0, 0, 0.8 + (i % 3) * 0.5, H"b8ff9a", NE).Transparency = 0.2 end) end Anim(0, 8.4, 0, "spin", V(0, 1, 0), 1, 1, function() Line(V(1.6, -1, 0), V(3, 5.4, 0), 0.5, H"8a5a3a", SP, true) end) At(6.2, 0, -4, 20, 1.2, function() Cone(0, 0, 0, 2.4, 3.4, H"5a2f8a", SP, 5) S(0, 3.8, 0, 1.5, H"8fd06a") C(0, 4.2, 0, 2.6, 0.2, H"23202e") Cone(0, 4.4, 0, 1.4, 2, H"23202e", SP, 4) Eyes(0, 3.9, -0.6, 0.3, 0.32) end) end
function L.mansion() local c, r = H"5a4a78", H"2b2340" B(0, 0, 0.6, 10, 6, 7, c) Gable(0, 6, 0.6, 11.4, 3.6, 8, r) for _, s in ipairs({ -1, 1 }) do At(s * 4.4, 0, -2.6, 0, 1, function() B(0, 0, 0, 3.4, 9 + (s > 0 and 2.4 or 0), 3.4, dark(c, 0.1)) Roof(0, 9 + (s > 0 and 2.4 or 0), 0, 4.2, 4.2, 4.6, r, SP, 7) for i = 0, 2 do B(0, 1.4 + i * 2.8, -1.75, 1.1, 1.6, 0.15, i == 1 and p.b or H"ffb52e", NE) end end) B(s * 1.6, 3.4, -2.95, 1, 1.5, 0.15, H"ffb52e", NE) end B(0, 0, -3.2, 2, 3, 0.5, H"2b1f2c") for i = 0, 2 do B(0, 0, -4 - i * 0.6, 3.4, 0.9 - i * 0.3, 0.7, H"7f7c92") end for i = 0, 4 do Anim(0, 14 + i * 0.6, 0, "spin", V(0, 1, 0), 0.8 + i * 0.15, 1, function() At(5 + i % 2 * 1.4, 0, i, 0, 1, function() S(0, 0, 0, 0.7, H"23202e") W(0.8, -0.1, 0, 0.1, 0.5, 1.2, H"23202e", SP, { 0, 90, 90 }) W(-0.8, -0.1, 0, 0.1, 0.5, 1.2, H"23202e", SP, { 0, -90, 90 }) end) end) end end
function L.ghost() Anim(0, 8, 0, "bob", nil, 0.9, 1, function() local w = H"f0ecff" local function g(o) o.Transparency = 0.12 return o end g(E(0, 3, 0, 8, 8, 7, w)) g(C(0, -3.4, 0, 7.8, 6.4, w)) for i = 0, 7 do local a = i * 0.785 g(S(cos(a) * 2.9, -3.6, sin(a) * 2.9, 2.6, w)) end E(-1.5, 3.4, -3.1, 1.4, 2, 0.8, BLACK) E(1.5, 3.4, -3.1, 1.4, 2, 0.8, BLACK) S(-1.3, 3.8, -3.5, 0.4, WHITE) S(1.7, 3.8, -3.5, 0.4, WHITE) E(0, 1.2, -3.4, 1.8, 1.4, 0.8, H"5a2f5e") E(0, 0.8, -3.7, 1.1, 0.6, 0.4, H"ff6b8a") for _, s in ipairs({ -1, 1 }) do g(E(s * 4.2, 0.6, -1, 2, 3.6, 2, w, SP, { 0, 0, s * 40 })) S(s * 2.6, 2, -3, 0.9, H"ffb3d9") end Lamp(S(0, 0, 0, 1, w, NE), H"d9c9ff", 26, 1.6) end) for i = 0, 5 do local a = i * 1.05 At(cos(a) * 6.4, 0, sin(a) * 6.4, i * 60, 1.2, i % 2 == 0 and Prop.pumpkin or Prop.grave) end end
function L.spider() local c = H"2b2238" for i = 0, 7 do local a = i * pi / 4 + pi / 8 local k = V(cos(a) * 4.4, 8.4, sin(a) * 4.4) Line(V(cos(a) * 1.4, 4.6, sin(a) * 1.4), k, 0.8, c, SP, true) Line(k, V(cos(a) * 7.6, 0, sin(a) * 7.6), 0.55, c, SP, true) S(k.X, k.Y, k.Z, 1, p.a, NE) end Anim(0, 5, 0, "bob", nil, 1.2, 0.35, function() E(0, 1.2, 3, 6.4, 5.6, 7, c) for i = 0, 2 do E(0, 3.6 - i * 0.5, 2 + i * 1.7, 2.6 - i * 0.6, 1, 1.2, p.a, NE) end S(0, 0.2, -1.8, 4, light(c, 0.08)) for i = 0, 5 do S((i % 3 - 1) * 0.95, 0.9 - floor(i / 3) * 0.9, -3.6 + abs(i % 3 - 1) * 0.2, i % 3 == 1 and 0.9 or 0.65, H"ff3b5c", NE) end for _, s in ipairs({ -1, 1 }) do W(s * 0.7, -2, -3.4, 0.45, 1.3, 0.5, WHITE, SP, { 180, 0, 0 }) end C(0, 2, -1.8, 2.2, 0.5, H"ffd024", ME) for i = 0, 4 do B(cos(i * 1.257), 2.4, -1.8 + sin(i * 1.257), 0.4, 0.9, 0.4, H"ffd024", ME) end end) end
function L.darkeye() for i = 0, 5 do local a = i * 1.05 for j = 0, 6 do local t = j / 6 S(cos(a + t) * (7 - t * 2.6), t * 8, sin(a + t) * (7 - t * 2.6), 2.1 - t * 1.5, j % 2 == 0 and H"3a2360" or H"4f3280") end end Anim(0, 10.5, 0, "bob", nil, 0.8, 0.9, function() Anim(0, 0, 0, "sway", V(0, 1, 0), 0.7, 0.45, function() S(0, 0, 0, 8, H"f3eaff") for i = 0, 9 do local a = i * 0.63 Line(V(cos(a) * 1.9, sin(a) * 1.9, -3.5), V(cos(a) * 3.6, sin(a) * 3.6, -1.8), 0.24, H"c9305c") end S(0, 0, -1.6, 5.4, p.a, NE) E(0, 0, -4, 1, 3.4, 1, BLACK) S(0.8, 1, -4.1, 0.7, WHITE) end) Lamp(S(0, 0, 0, 1, p.a, NE), p.a, 30, 2) end) Anim(0, 10.5, 0, "spin", V(0, 1, 0), 0.8, 1, function() Ring(0, 0, 0, 6.4, 0.5, H"a45cff", NE, 18, nil, H"2b2238") end, { 25, 0, 15 }) end
-- Неон
function L.billboard() for _, s in ipairs({ -1, 1 }) do B(s * 4, 0, 0, 1, 7, 1, H"3a3d63") end B(0, 6, 0, 12, 7.4, 0.8, H"23253d") B(0, 6.4, -0.5, 11.2, 6.6, 0.2, H"1b1147", NE) At(0, 9.6, -0.8, 0, 1, function() Ring(0, 0.2, 0, 1.2, 0.35, p.b, NE, 10, "z") B(0, -2.8, 0, 0.4, 4, 0.2, p.b, NE) B(0, -0.2, 0, 2.4, 0.4, 0.2, p.b, NE) Ring(0, -0.2, 0, 2.5, 0.4, p.a, NE, 10, "z", nil, 0.5, 1) for _, s in ipairs({ -1, 1 }) do W(s * 2.6, -0.4, 0, 0.3, 0.9, 0.9, p.a, NE, { 0, 90, 0 }) S(s * 4.4, 1.8, 0, 0.7, H"ffe14d", NE) B(s * 4.4, -2.4, 0, 1.4, 0.3, 0.2, H"57e36a", NE) end end) Ring(0, 9.7, 0, 7.6, 0.4, p.a, NE, 22, "z", p.b) for i = 0, 2 do Anim(-3 + i * 3, 1.6, -4.6, "spin", V(0, 1, 0), 1 + i * 0.3, 1, function() raw(V(1.6, 1.6, 1.6), ANG(0.6, 0, 0.6), i % 2 == 0 and p.a or p.b, NE).Transparency = 0.35 end) end end
function L.arcade() At(0, 0, 0, 0, 1.15, function() local c = H"5a2fd0" B(0, 0, 0.4, 7, 5, 6, c) B(0, 5, 1.4, 7, 7, 4, c) B(0, 11.4, 0.2, 7.2, 2.4, 6, c) B(0, 11.8, -2.9, 6.4, 1.6, 0.3, p.a, NE) B(0, 6, -0.7, 5.6, 4.8, 0.3, H"0f1226") local px = { { -2, 1 }, { -1, 1 }, { 1, 1 }, { 2, 1 }, { -2, 0 }, { 0, 0 }, { 2, 0 }, { -1, -1 }, { 0, -1 }, { 1, -1 }, { -1, 2 }, { 1, 2 } } for _, q in ipairs(px) do B(q[1] * 0.7, 8 + q[2] * 0.7, -0.9, 0.62, 0.62, 0.15, H"57ff8a", NE) end for i = 0, 2 do B(-1.6 + i * 1.6, 6.3, -0.9, 0.6, 0.3, 0.15, p.a, NE) end B(0, 4.6, -2.4, 7, 0.7, 3.4, dark(c, 0.2), SP, { -10, 0, 0 }) C(-1.8, 5.2, -2.6, 0.3, 1.4, H"c9d3de", ME) S(-1.8, 6.7, -2.6, 0.9, H"ff3b5c") for i = 0, 3 do C(0.4 + (i % 2) * 1.2, 5.3, -3.2 + floor(i / 2) * 1, 0.7, 0.3, ({ H"ffe14d", H"57e36a", H"4cc9ff", H"ff5fb0" })[i + 1], NE) end for _, s in ipairs({ -1, 1 }) do B(s * 3.6, 0, 0.6, 0.25, 13.8, 0.5, p.b, NE) B(s * 1.4, 1.4, -2.65, 1, 1.4, 0.2, H"ffb52e", NE) end end) end
function L.skyscrapers() for i, t in ipairs({ { 0, 0.6, 4.4, 19 }, { -4.8, -2.4, 3.6, 12 }, { 4.8, -2, 3.4, 14.5 }, { -4.4, 4.2, 3.6, 15 }, { 4.4, 4.4, 3.6, 10 } }) do local c = i % 2 == 0 and p.a or p.b B(t[1], 0, t[2], t[3], t[4], t[3], i % 2 == 0 and H"262a48" or H"30355c") for y = 1, floor(t[4] / 1.6) - 1 do B(t[1], y * 1.6, t[2], t[3] + 0.1, 0.55, t[3] + 0.1, (y + i) % 3 == 0 and H"ffe29a" or c, NE) end B(t[1], t[4], t[2], t[3] * 0.6, 1, t[3] * 0.6, H"3a3d63") C(t[1], t[4] + 1, t[2], 0.2, 2.4, H"c9d3de") S(t[1], t[4] + 3.5, t[2], 0.5, H"ff3b5c", NE) for _, s in ipairs({ -1, 1 }) do B(t[1] + s * t[3] / 2, 0, t[2] - t[3] / 2, 0.22, t[4], 0.22, H"3a3d63") end end for i = 0, 3 do Anim(0, 5 + i * 3, 0, "spin", V(0, 1, 0), 0.7 + i * 0.12, 1, function() At(7.6, 0, 0, 0, 1, function() B(0, 0, 0, 0.9, 0.5, 2, i % 2 == 0 and p.a or H"ffe14d") B(0, 0.4, 0.1, 0.8, 0.4, 1, H"0f1226") B(0, 0, -1.05, 0.8, 0.2, 0.1, WHITE, NE) end) end) end end
function L.ferris() for _, z in ipairs({ -1.6, 1.6 }) do for _, s in ipairs({ -1, 1 }) do Line(V(s * 5, 0, z), V(0, 11, z), 0.8, H"3a3d63") end end B(0, 0, 0, 12, 0.6, 6, H"23253d") Anim(0, 11, 0, "spin", V(0, 0, 1), 0.35, 1, function() C(0, -1.6, 0, 2, 3.4, H"ffe14d", NE, { 90, 0, 0 }) for _, z in ipairs({ -1.2, 1.2 }) do Ring(0, 0, z, 8.4, 0.45, p.a, NE, 24, "z", p.b) end for i = 0, 7 do local a = i * pi / 4 for _, z in ipairs({ -1.2, 1.2 }) do Line(V(0, 0, z), V(cos(a) * 8.4, sin(a) * 8.4, z), 0.25, H"c9d3de") end S(cos(a) * 8.4, sin(a) * 8.4, 0, 2.3, ({ H"ff5f7a", H"ffe14d", H"57e36a", H"4cc9ff" })[i % 4 + 1]) C(cos(a) * 8.4, sin(a) * 8.4 - 0.3, 0, 2.42, 0.5, WHITE) end end) end
function L.djstage() B(0, 0, 1, 12, 1.4, 9, H"23253d") for i = 0, 5 do for j = 0, 1 do B(-5 + i * 2, 1.4, -2.6 + j * 2, 1.8, 0.12, 1.8, (i + j) % 2 == 0 and p.a or p.b, NE) end end for _, s in ipairs({ -1, 1 }) do for i = 0, 2 do B(s * 4.6, 1.4 + i * 2.6, 3, 2.6, 2.5, 2.4, H"15172a") C(s * 4.6, 1.8 + i * 2.6, 1.8, 1.9, 0.3, i % 2 == 0 and p.a or p.b, NE, { 90, 0, 0 }) C(s * 4.6, 2.2 + i * 2.6, 1.7, 1, 0.4, H"3a3d63", SP, { 90, 0, 0 }) end Line(V(s * 6, 1.4, 4.6), V(s * 6, 11.6, 4.6), 0.4, H"c9d3de") end Line(V(-6, 11.4, 4.6), V(6, 11.4, 4.6), 0.4, H"c9d3de") B(0, 3, 4.8, 6, 6.4, 0.4, H"1b1147", NE) for i = 0, 6 do B(-2.4 + i * 0.8, 3.4, 4.5, 0.6, 1.4 + abs(sin(i * 1.7)) * 4, 0.2, i % 2 == 0 and p.b or p.a, NE) end B(0, 1.4, 2, 4.6, 1.8, 1.6, H"3a3d63") for _, s in ipairs({ -1, 1 }) do Anim(s * 1.2, 3.3, 2, "spin", V(0, 1, 0), 3, 1, function() C(0, 0, 0, 1.4, 0.15, H"0f1226") B(0.3, 0.05, 0, 0.6, 0.12, 0.15, p.a, NE) end) end Anim(0, 10, 1, "spin", V(0, 1, 0), 1, 1, function() S(0, 0, 0, 2.6, H"e9f3ff", ME) for i = 0, 9 do local a = i * 0.63 S(cos(a) * 1.15, sin(i * 2) * 0.7, sin(a) * 1.15, 0.45, ({ p.a, p.b, H"ffe14d" })[i % 3 + 1], NE) end end) end
function L.mech() robot(H"5b6388", H"23253d", p.b, false) for i = 0, 1 do local s = i * 2 - 1 At(s * 2.2, 8.6, 2, 0, 1, function() C(0, 0, 0, 1.4, 4.4, H"3a3d63", SP, { -20, 0, s * -14 }) S(s * 0.5, 4.6, -0.8, 1.2, p.a, NE) end) end end
function L.ufo() local b = C(0, 0, 0, 7, 9, H"7dffb8", NE) b.Transparency = 0.82 b.CastShadow = false Ring(0, 0.2, 0, 4.4, 0.5, H"7dffb8", NE, 18) Anim(0, 11, 0, "bob", nil, 1, 0.9, function() E(0, 0, 0, 14, 3, 14, H"9aa3c9", ME) E(0, -0.7, 0, 10, 2.4, 10, H"5b6388", ME) local d = E(0, 1.4, 0, 6.4, 5, 6.4, H"9ff1ff", GL) d.Transparency = 0.45 S(0, 2, 0, 2, H"57e36a") Eyes(0, 2.3, -0.85, 0.45, 0.6) Lamp(C(0, -2.2, 0, 4, 0.5, H"b8ffd9", NE), H"7dffb8", 28, 2) Anim(0, 0, 0, "spin", V(0, 1, 0), 1.4, 1, function() for i = 0, 9 do local a = i * 0.628 S(cos(a) * 6, 0, sin(a) * 6, 1.1, i % 2 == 0 and p.a or H"ffe14d", NE) end end) end) Anim(0, 4, 0, "bob", nil, 1.4, 1.2, function() E(0, 0, 0, 1.6, 1.6, 2.8, WHITE) S(0, 0.7, -1.4, 1.2, H"ffd9c9") S(0.4, 0.4, 0.3, 0.8, H"23202e") for i = 0, 3 do B((i % 2) * 0.8 - 0.4, -1.4, floor(i / 2) * 1.4 - 0.7, 0.3, 0.8, 0.3, H"23202e") end end) end
function L.aicore() for i = 0, 3 do local a = i * pi / 2 + pi / 4 At(cos(a) * 6.4, 0, sin(a) * 6.4, -a * 57 + 90, 1, function() B(0, 0, 0, 2, 10, 2, H"23253d") for j = 0, 4 do B(0, 1 + j * 1.8, 0, 2.1, 0.4, 2.1, j % 2 == 0 and p.a or p.b, NE) end end) Line(V(cos(a) * 6, 9.4, sin(a) * 6), V(0, 8, 0), 0.25, p.b, NE) end Anim(0, 8, 0, "spin", V(0, 1, 0), 0.8, 1, function() local c = raw(V(4, 4, 4), ANG(0.615, 0.785, 0), p.b, NE) Lamp(c, p.b, 30, 2.4) Emit(c, "spark", p.a, 24, 1.4) end) Anim(0, 8, 0, "spin", V(1, 1, 0), -0.6, 1, function() for _, x in ipairs({ -1, 1 }) do for _, y in ipairs({ -1, 1 }) do B(x * 3.2, y * 3.2 - 0.14, 0, 0.28, 0.28, 6.6, p.a, NE) B(x * 3.2, -3.3, y * 3.2, 0.28, 6.6, 0.28, p.a, NE) B(0, x * 3.2 - 0.14, y * 3.2, 6.6, 0.28, 0.28, p.a, NE) end end end) end
-- Механіка
function L.gears() for i, t in ipairs({ { 0, 8, 1.6, 9 }, { -5.4, 5.6, 0.2, 5.4 }, { 5.2, 5.4, 0.2, 5 }, { 3.4, 13, 0.4, 4 }, { -3.4, 13, 0.6, 3.6 } }) do Anim(t[1], t[2], t[3], "spin", V(0, 1, 0), (i % 2 == 0 and -1 or 1) * 4 / t[4], 1, function() gear(t[4], 1.1, ({ p.a, H"c9703c", p.b, H"d9dfe8", H"c9703c" })[i], 12) end, { 90, 0, 0 }) end B(0, 0, 2.6, 13, 2.4, 1.4, H"5a4334") B(0, 0, 2.6, 1.6, 9, 1.2, H"5a4334") B(-5.4, 0, 1.4, 1, 6, 1, H"5a4334") B(5.2, 0, 1.4, 1, 6, 1, H"5a4334") end
function L.train() Ring(0, 0.1, 0, 7.4, 0.3, H"5a5f70", ME, 28) Ring(0, 0.1, 0, 5.8, 0.3, H"5a5f70", ME, 24) for i = 0, 15 do local a = i * 0.3927 B(cos(a) * 6.6, -0.05, sin(a) * 6.6, 2.6, 0.2, 0.5, H"6b4430", SP, { 0, -a * 57.3, 0 }) end Anim(0, 0.5, 0, "spin", V(0, 1, 0), 0.55, 1, function() for k = 0, 3 do local a = k * 0.72 At(cos(a) * 6.6, 0, sin(a) * 6.6, -a * 57.3, 1, function() for _, s in ipairs({ -1, 1 }) do for _, z in ipairs({ -1.2, 1.2 }) do C(s * 0.85, 0, z, 1.2, 0.3, p.a, SP, { 0, 0, 90 }) end end B(0, 0.7, 0, 1.9, 0.4, 4.2, H"3a2a20") if k == 3 or k == 0 and false then C(0, 1.1, 0.8, 2, 2.6, H"c9302c", SP, { 90, 0, 0 }) C(0, 2.6, 1.6, 0.8, 1.6, H"23202e") Emit(C(0, 4.1, 1.6, 1.2, 0.4, H"23202e"), "smoke", WHITE, 12, 1) B(0, 1.1, -1.2, 2.1, 3, 1.8, H"c9302c") B(0, 4.1, -1.2, 2.5, 0.3, 2.2, p.a) S(0, 2.2, 2.2, 0.8, H"fff3b0", NE) else B(0, 1.1, 0, 2, 1.7, 3.8, ({ p.b, H"3a6fd8", p.b })[k + 1] or p.b) E(0, 2.8, 0, 1.8, 1.4, 3.4, k == 0 and H"ffd024" or k == 1 and H"57e36a" or H"ff5fb0") end end) end end) At(0, 0, 0, 0, 0.8, function() house(6, 4, 5, H"f0dfc2", H"c9703c", H"6b4430") C(0, 7, 0, 2, 0.4, WHITE, SP, { 90, 0, 0 }) end) end
function L.balloon() B(0, 0, 3, 7, 1, 5, H"a5703f") for _, s in ipairs({ -1, 1 }) do C(s * 3, 0, 1, 0.4, 3, H"6b4430") end Anim(0, 4, -1, "bob", nil, 0.7, 1.1, function() B(0, -1.6, 0, 3.2, 2.2, 3.2, H"c98b4f") B(0, 0.5, 0, 3.6, 0.4, 3.6, H"7a5230") for i = 0, 3 do Line(V((i % 2 * 2 - 1) * 1.5, 0.6, (floor(i / 2) * 2 - 1) * 1.5), V((i % 2 * 2 - 1) * 2.4, 5, (floor(i / 2) * 2 - 1) * 2.4), 0.16, H"e8d5a8") end local cs = { p.a, WHITE, p.b, H"ff5a4a" } for i = 0, 7 do local a = i * pi / 4 E(cos(a) * 2.2, 10, sin(a) * 2.2, 6, 10, 6, cs[i % 4 + 1]) end C(0, 4.6, 0, 3.6, 0.8, H"7a5230") E(0, 14.8, 0, 4, 1.4, 4, H"ffd24a") Emit(S(0, 2, 0, 0.7, H"ffb02e", NE), "fire", nil, 16, 0.8) end) for i = 0, 1 do Anim(-6 + i * 12, 9 + i * 3, 3, "bob", nil, 0.9, 1, function() S(0, 1.6, 0, 3, i == 0 and p.b or H"ff5a4a") B(0, -1, 0, 0.9, 0.8, 0.9, H"c98b4f") end) end end
function L.clocktower() B(0, 0, 0, 7, 1, 7, H"5a4334") B(0, 1, 0, 5, 11, 5, H"d9b27a") for _, x in ipairs({ -1, 1 }) do for _, z in ipairs({ -1, 1 }) do B(x * 2.5, 1, z * 2.5, 0.7, 15.4, 0.7, H"7a5230") end end for i = 0, 2 do B(0, 3 + i * 3, -2.55, 1.2, 1.6, 0.15, H"ffe29a", NE) end B(0, 12, 0, 6, 4.6, 6, H"b98a4e") for r = 0, 3 do At(0, 14.3, 0, r * 90, 1, function() C(0, -1.9, -3.1, 3.8, 0.2, H"fff6e3", NE, { 90, 0, 0 }) for i = 0, 11 do raw(V(0.16, 0.45, 0.2), CF(0, 0, -3.25) * ANG(0, 0, i * pi / 6) * CF(0, 1.55, 0), H"3a2a20") end Anim(0, 0, -3.3, "spin", V(0, 0, 1), -0.9, 1, function() B(0, 0, 0, 0.2, 1.5, 0.12, H"3a2a20") end) Anim(0, 0, -3.35, "spin", V(0, 0, 1), -0.08, 1, function() B(0, 0, 0, 0.26, 1, 0.12, H"c9302c") end) end) end Roof(0, 16.6, 0, 7, 7, 5.4, p.b, SP, 7) C(0, 22, 0, 0.3, 1.8, p.a, ME) S(0, 24, 0, 0.8, p.a, ME) end
function L.observatory() C(0, 0, 0, 10, 5, H"f0dfc2") for i = 0, 9 do local a = i * 0.628 B(cos(a) * 5, 0, sin(a) * 5, 0.6, 5, 0.6, p.a) end C(0, 5, 0, 10.8, 0.6, p.a) B(0, 0, -5, 2, 3, 0.5, H"6b4430") Anim(0, 5.6, 0, "sway", V(0, 1, 0), 0.4, 0.8, function() E(0, 0, 0, 10, 10, 10, H"43a0b0", ME) B(0, 1, -2.6, 2.4, 4.4, 4, H"1b1147") Line(V(0, 2, 0), V(0, 8, -8), 2, H"ffcf5c", ME, true) Line(V(0, 7.4, -7.2), V(0, 9, -9.4), 2.7, H"b98a4e", ME, true) Line(V(0, 9, -9.4), V(0, 9.1, -9.55), 2.2, H"9ff1ff", NE, true) end) for i = 0, 6 do Anim(cos(i * 0.9) * 6, 13 + i % 3, sin(i * 0.9) * 6, "bob", nil, 0.9, 0.7, function() raw(V(0.7, 0.7, 0.7), ANG(0.8, 0, 0.8), H"fff3b0", NE) end) end end
function L.carousel() C(0, 0, 0, 13, 0.8, H"c9302c") C(0, 0.8, 0, 12, 0.3, H"ffe3b0") C(0, 1, 0, 1.8, 9, p.a, ME) Anim(0, 1.1, 0, "spin", V(0, 1, 0), 0.6, 1, function() for i = 0, 5 do local a = i * 1.047 C(cos(a) * 4.4, 0, sin(a) * 4.4, 0.25, 8, H"ffd24a", ME) Anim(cos(a) * 4.4, 1.4, sin(a) * 4.4, "bob", nil, 1.6, 0.6, function() At(0, 0, 0, -a * 57.3, 0.36, function() horse(i % 2 == 0 and WHITE or H"ffb3d9", ({ H"ff5f7a", H"4cc9ff", H"ffd24a" })[i % 3 + 1]) end) end) end for i = 0, 11 do local a = i * 0.5236 raw(V(3.4, 0.4, 6.8), CF(0, 9.2, 0) * ANG(0, -a, 0) * ANG(-0.35, 0, 0) * CF(0, 0, 3.2), i % 2 == 0 and WHITE or H"ff5a4a") S(cos(a) * 6.3, 8, sin(a) * 6.3, 0.6, H"fff3b0", NE) end end) S(0, 12, 0, 1.6, H"ffd24a", ME) end
function L.titan() robot(H"c98b4f", H"7a5230", H"ffcf5c", true) end
function L.hourglass() for _, y in ipairs({ 0, 15 }) do C(0, y, 0, 9, 1.1, H"7a5230") C(0, y + 0.3, 0, 9.4, 0.4, p.a, ME) end for i = 0, 3 do local a = i * pi / 2 + pi / 4 for j = 0, 6 do C(cos(a) * 3.8, 1.1 + j * 2, sin(a) * 3.8, j % 2 == 0 and 0.8 or 0.55, 2, j % 2 == 0 and p.a or H"7a5230", ME) end end for i = 0, 4 do local d = ({ 6.6, 5.6, 4, 2.4, 1.2 })[i + 1] for _, s in ipairs({ -1, 1 }) do local g = C(0, 8.05 + s * (6.3 - i * 1.4) - 0.7, 0, d, 1.42, H"dff8ff", GL) g.Transparency = 0.6 end end Cone(0, 1.1, 0, 5.8, 3.6, H"ffd024", NE, 6) Cone(0, 8.8, 0, 1.2, 0.8, H"ffd024", NE, 2, 1.6) C(0, 9.6, 0, 3.4, 2, H"ffd024", NE) C(0, 1.4, 0, 0.3, 8, H"ffe96b", NE) Lamp(S(0, 8, 0, 0.5, H"ffd024", NE), H"ffd36b", 28, 2) for k = 0, 1 do Anim(0, 8, 0, "spin", V(0, 1, 0), 0.7 - k * 1.5, 1, function() Ring(0, 0, 0, 6 + k * 0.9, 0.35, k == 0 and p.b or p.a, NE, 22) for i = 0, 5 do local a = i * 1.047 B(cos(a) * (6 + k * 0.9), -0.4, sin(a) * (6 + k * 0.9), 0.5, 0.9, 0.5, H"fff3b0", NE) end end, { 18 - k * 40, 0, 12 }) end end
-- Космос
function L.moonbase() for i, t in ipairs({ { 0, 1, 7 }, { -5.4, -2.6, 4.4 }, { 5.2, -2.8, 4.8 } }) do C(t[1], 0, t[2], t[3] + 0.6, 0.8, H"9aa3c9") local d = E(t[1], 0.8, t[2], t[3], t[3], t[3], i == 1 and H"9ff1ff" or H"e9f0ff", i == 1 and GL or SP) if i == 1 then d.Transparency = 0.35 At(t[1], 0.8, t[2], 0, 0.7, Prop.oak) end B(t[1], 0, t[2] - t[3] / 2 - 0.2, 1.3, 2, 0.8, H"5b6388") B(t[1], 0.3, t[2] - t[3] / 2 - 0.65, 0.9, 1.4, 0.1, p.a, NE) end Line(V(-3, 1, -1), V(3, 1, -1), 1.5, H"9aa3c9", SP, true) C(1, 0, 6.4, 0.3, 6, H"c9d3de") B(2.2, 4.4, 6.4, 2.4, 1.5, 0.1, p.b) for _, t in ipairs({ { -6, 4, 3 }, { 6.4, 3.6, 2.4 } }) do Ring(t[1], 0.1, t[2], t[3] / 2, 0.5, light(p.top, 0.15), SP, 12) C(t[1], 0, t[2], t[3] - 0.4, 0.08, dark(p.top, 0.3)) end At(0, 0, -6.6, 20, 0.9, function() B(0, 0.6, 0, 2.4, 0.7, 3.4, H"e9f0ff") for _, s in ipairs({ -1, 1 }) do for _, z in ipairs({ -1.2, 1.2 }) do C(s * 1.3, 0, z, 1.2, 0.5, H"3a3d63", SP, { 0, 0, 90 }) end end B(0, 1.3, 0.8, 2, 0.2, 1.4, H"3b7dff", GL) end) end
function L.rocket() C(0, 0, 0, 9, 0.8, H"5b6388") Ring(0, 0.8, 0, 4, 0.4, H"ffe14d", NE, 14, nil, H"23253d") At(0, 2.4, 0, 0, 1, function() C(0, 0, 0, 4, 9, WHITE) C(0, 1, 0, 4.1, 1, H"ff3b5c") C(0, 7.4, 0, 4.1, 0.7, H"ff3b5c") Cone(0, 9, 0, 4, 4.6, H"ff3b5c", SP, 7) C(0, 4.4, -1.9, 1.9, 0.4, H"5b6388", SP, { 90, 0, 0 }) C(0, 4.7, -2, 1.3, 0.4, H"9ff1ff", NE, { 90, 0, 0 }) for i = 0, 3 do local a = i * pi / 2 + pi / 4 W(cos(a) * 2.7, -1.6, sin(a) * 2.7, 0.5, 4.4, 2.2, H"ff3b5c", SP, { 0, -a * 57.3 - 90, 0 }) end C(0, -1, 0, 2.4, 1, H"3a3d63") local f = S(0, -1.3, 0, 1.8, H"ffb02e", NE) Emit(f, "fire", nil, 40, 2).EmissionDirection = Enum.NormalId.Bottom Emit(f, "smoke", WHITE, 14, 2).EmissionDirection = Enum.NormalId.Bottom Lamp(f, H"ffa02e", 24, 2) end) for i = 0, 6 do B(5, i * 2, 0, 1.5, 2, 1.5, i % 2 == 0 and H"c9302c" or H"e9e9f2") end B(3.4, 9.6, 0, 3, 0.5, 0.8, H"c9302c") end
function L.dish() B(0, 0, 0, 7, 3.4, 6, H"9aa3c9") B(0, 3.4, 0, 5, 0.6, 4.4, H"5b6388") for i = -1, 1 do B(i * 2, 1.2, -3.05, 1.2, 1.2, 0.15, p.a, NE) end C(0, 4, 0, 1.6, 4, H"5b6388") Anim(0, 8.6, 0, "sway", V(0, 1, 0), 0.5, 0.7, function() At(0, 0, 0, 0, 1, function() local o = CF(0, 0, 0) * ANG(rad(-50), 0, 0) for i = 0, 4 do raw(V(0.7, 4 + i * 2, 4 + i * 2), o * CF(0, 0.4 + i * 0.6, 0) * ANG(0, 0, pi / 2), i % 2 == 0 and WHITE or H"dfe6f5", nil, Enum.PartType.Cylinder) end raw(V(0.2, 10, 10), o * CF(0, 3.2, 0) * ANG(0, 0, pi / 2), H"b9c6e6", nil, Enum.PartType.Cylinder) raw(V(5, 0.4, 0.4), o * CF(0, 5.4, 0) * ANG(0, 0, pi / 2), H"5b6388", nil, Enum.PartType.Cylinder) for i = 0, 2 do local r = 1.4 + i * 1.1 for j = 0, 9 do local a = j * 0.628 raw(V(0.2, 0.2, r * 0.66), o * CF(cos(a) * r, 8.6 + i * 1.6, sin(a) * r) * ANG(0, -a, 0), i % 2 == 0 and p.a or p.b, NE).Transparency = 0.1 + i * 0.25 end end raw(V(1, 1, 1), o * CF(0, 8, 0), H"ff3b5c", NE) end) end) end
function L.alien() At(0, 0, 0, 0, 1.5, function() local g = H"6fe36a" E(0, 2.4, 0, 3, 4.4, 2.6, H"9aa3c9", ME) B(0, 2.6, -1.25, 1.2, 0.8, 0.3, p.a, NE) E(0, 6.6, 0, 6, 5, 4.8, g) E(-1.4, 6.4, -2, 1.7, 2.2, 1, H"15102e", SP, { 0, 0, -22 }) E(1.4, 6.4, -2, 1.7, 2.2, 1, H"15102e", SP, { 0, 0, 22 }) S(-1.1, 7, -2.45, 0.4, WHITE) S(1.7, 7, -2.45, 0.4, WHITE) E(0, 4.9, -2, 1.2, 0.35, 0.4, H"2f7a3a") for _, s in ipairs({ -1, 1 }) do Line(V(s * 1.2, 8.6, 0), V(s * 2, 10.6, 0), 0.25, g, SP, true) S(s * 2, 10.8, 0, 0.8, p.b, NE) E(s * 0.8, 0.4, -0.6, 1.2, 0.8, 1.8, g) end Line(V(-1.3, 3.4, 0), V(-2.6, 2, -0.8), 0.7, g, SP, true) Anim(1.3, 3.6, 0, "sway", V(0, 0, 1), 3, 0.35, function() Line(V(0, 0, 0), V(2, 2, -0.4), 0.7, g, SP, true) S(2.1, 2.2, -0.4, 1, g) end) end) end
function L.planet() for i = 0, 2 do C(0, i * 0.6, 0, 6 - i * 1.4, 0.62, i % 2 == 0 and H"5b6388" or p.a) end Anim(0, 10, 0, "spin", V(0, 1, 0), 0.4, 1, function() S(0, 0, 0, 9, H"ff9a5c") for i, t in ipairs({ { 2.4, 7.4 }, { 0.6, 8.95 }, { -1.6, 8.3 }, { -3, 6.5 } }) do C(0, t[1], 0, t[2] + 0.1, 0.8, i % 2 == 0 and H"ffd36b" or H"ff6f5c") end S(2.9, 1, -2.8, 2.2, H"e0503c") end, { 0, 0, 16 }) Anim(0, 10, 0, "spin", V(0, 1, 0), -0.3, 1, function() Ring(0, 0, 0, 6.6, 0.5, H"ffe3a8", NE, 26, nil, H"ffc96b") Ring(0, 0, 0, 7.6, 0.6, H"b98aff", SP, 28) Ring(0, 0, 0, 8.5, 0.35, p.a, NE, 30) end, { 0, 0, 22 }) Anim(0, 10, 0, "spin", V(0.2, 1, 0), 0.9, 1, function() S(9.6, 2, 0, 1.8, H"dfe6f5") end) end
function L.stargate() for i = 0, 2 do B(0, i * 0.6, 0, 10 - i, 0.62, 6 - i * 0.8, i % 2 == 0 and H"5b6388" or H"7a83ad") end At(0, 8.4, 0, 0, 1, function() Ring(0, 0, 0, 6.6, 1.9, H"5b6388", ME, 24, "z", H"4a5178") for i = 0, 8 do local a = i * 0.698 + pi / 2 raw(V(1.5, 1.3, 2.3), CF(cos(a) * 6.8, sin(a) * 6.8, 0) * ANG(0, 0, a), p.a, NE) end local w = C(0, -5.6, 0, 11.4, 0.3, H"4f9dff", NE, { 90, 0, 0 }) w.Transparency = 0.25 Lamp(w, H"6fc3ff", 32, 2.4) Emit(w, "spark", WHITE, 30, 1.6) end) Anim(0, 8.4, -0.3, "spin", V(0, 0, 1), 1, 1, function() for i = 0, 2 do for j = 0, 6 do local a, r = i * 2.09 + j * 0.42, 0.8 + j * 0.68 raw(V(1.2, 0.5, 0.2), CF(cos(a) * r, sin(a) * r, 0) * ANG(0, 0, a + 1.2), j % 2 == 0 and H"c9ecff" or p.b, NE) end end end) end
function L.galaxy() C(0, 0, 0, 7, 0.6, H"271c5a") for i = 0, 4 do Crystal(cos(i * 1.257) * 4.4, 0, sin(i * 1.257) * 4.4, 1, 3, p.a, 18) end Anim(0, 10, 0, "spin", V(0, 1, 0), 0.5, 1, function() local c = S(0, 0, 0, 3.4, H"fff3d0", NE) Lamp(c, H"ffd9ff", 34, 2.4) Emit(c, "spark", H"ffe3ff", 30, 2) for arm = 0, 3 do for j = 1, 11 do local a, r = arm * pi / 2 + j * 0.27, 1.6 + j * 0.62 S(cos(a) * r, sin(j * 2.3) * 0.25, sin(a) * r, 1.5 - j * 0.09, ({ H"ff9af0", H"b26bff", H"5cf2ff", WHITE })[(j + arm) % 4 + 1], NE) end end end, { 18, 0, 12 }) end
function L.blackhole() for i = 0, 6 do local a = i * 0.9 Anim(0, 9, 0, "spin", V(0, 1, 0), 0.6, 1, function() B(cos(a) * 8.4, sin(i * 2) * 3, sin(a) * 8.4, 1.4, 1.2, 1.3, H"4a3a8a", SP, { i * 40, i * 60, 0 }) end) end Anim(0, 9, 0, "bob", nil, 0.7, 0.4, function() S(0, 0, 0, 6.4, BLACK) Ring(0, 0, 0, 3.7, 0.35, H"fff3d0", NE, 22, "z") Lamp(S(0, 0, 0, 0.5, BLACK, NE), H"ff9a5c", 36, 2.4) for k = 0, 2 do Anim(0, 0, 0, "spin", V(0, 1, 0), 1.8 - k * 0.5, 1, function() Ring(0, 0, 0, 4.4 + k * 1.1, 0.7 - k * 0.12, ({ H"fff0b0", H"ff9a3c", H"ff4fa0" })[k + 1], NE, 26, nil, ({ H"ffd36b", H"ff6f3c", H"b04fff" })[k + 1]) end, { 14, 0, 8 }) end for _, s in ipairs({ -1, 1 }) do for j = 0, 4 do C(0, s * (3.4 + j * 1.6) - 0.8, 0, 0.9 - j * 0.14, 1.6, H"9ff1ff", NE).Transparency = 0.2 + j * 0.15 end end end) end
-- Країна іграшок
function L.toyblocks() local cs = { H"ff4d5e", H"ffd024", H"3fa9ff", H"57e36a", H"b45cff", H"ff9a3c" } for i, t in ipairs({ { -3, 0, 0 }, { 1.6, 0, -1 }, { 5.8, 0, 1.4 }, { -0.8, 4, 0 }, { 3.4, 4, 0.4 }, { 1.2, 8, 0.2 } }) do At(t[1], t[2], t[3], (i * 17) % 40 - 20, 1, function() B(0, 0, 0, 4, 4, 4, cs[i]) B(0, 0.4, -2.05, 3.2, 3.2, 0.1, WHITE) if i % 3 == 0 then S(0, 2, -2.1, 1.6, cs[i]) elseif i % 3 == 1 then B(-0.8, 0.9, -2.15, 0.6, 2.2, 0.15, cs[i], SP, { 0, 0, -16 }) B(0.8, 0.9, -2.15, 0.6, 2.2, 0.15, cs[i], SP, { 0, 0, 16 }) B(0, 1.5, -2.15, 1.4, 0.5, 0.15, cs[i]) else for k = 0, 2 do B(0, 0.8 + k * 1, -2.15, 1.8, 0.5, 0.15, cs[i]) end B(-0.7, 0.8, -2.15, 0.5, 2.5, 0.15, cs[i]) end end) end Anim(1.2, 14, 0.2, "spin", V(0, 1, 0), 1.2, 1, function() for i = 0, 4 do raw(V(0.9, 2.4, 0.8), ANG(0, 0, i * 1.2566) * CF(0, 1.1, 0), H"ffe14d") end end) end
function L.rubberduck() C(0, 0, 0, 13, 0.4, H"6fd6ff", GL) Anim(0, 1, 0, "bob", nil, 1, 0.4, function() Anim(0, 0, 0, "spin", V(0, 1, 0), 0.25, 1, function() local y = H"ffd92e" E(0, 2.4, 0.8, 7.4, 5.4, 8.6, y) E(0, 4.6, 4.6, 3, 2.6, 3, y) S(0, 7.6, -1.8, 5.4, y) E(0, 7, -4.8, 2.8, 0.8, 2.2, H"ff8a24") E(0, 6.4, -4.5, 2.2, 0.6, 1.8, H"ff7a1f") Eyes(0, 8.4, -3.9, 1.2, 1) for _, s in ipairs({ -1, 1 }) do E(s * 3.6, 3.2, 1.2, 1.2, 2.6, 4.4, H"ffc91f") end C(0, 9.8, -1.8, 3.4, 0.4, H"3a6fd8") C(0, 10.2, -1.8, 2.4, 1.4, WHITE) end) end) for i = 0, 7 do local a = i * 0.785 S(cos(a) * 5.8, 0.6, sin(a) * 5.8, 1 + (i % 3) * 0.5, H"e6faff", GL).Transparency = 0.35 end end
function L.teddy() At(0, 0, 0, 0, 1.6, function() local c, l = H"b9783f", H"f0cf9a" E(0, 3, 0, 5.2, 5.4, 4.4, c) E(0, 2.9, -0.8, 3.6, 4, 3.2, l) S(0, 6.8, -0.1, 4.2, c) E(0, 6.1, -1.8, 2, 1.5, 1.4, l) E(0, 6.6, -2.5, 0.7, 0.5, 0.4, BLACK) for _, s in ipairs({ -1, 1 }) do S(s * 1.7, 8.4, 0, 1.7, c) S(s * 1.7, 8.4, -0.4, 1.1, l) S(s * 0.85, 7.2, -1.85, 0.5, BLACK) E(s * 1.9, 0.9, -2, 1.8, 1.8, 3, c) S(s * 1.9, 1, -3.4, 1.1, l) end Line(V(-2.2, 4.4, -0.4), V(-1, 3.4, -2.6), 1.4, c, SP, true) Line(V(2.2, 4.4, -0.4), V(1, 3.4, -2.6), 1.4, c, SP, true) local h = H"ff3b5c" for _, s in ipairs({ -1, 1 }) do S(s * 0.65, 3.8, -3, 1.6, h) W(s * 1, 4.6, -1.9, 0.5, 1.2, 1.4, H"3fa9ff", SP, { 0, s * 90, 0 }) end raw(V(1.45, 1.45, 1.2), CF(0, 3.3, -3) * ANG(0, 0, pi / 4), h) end) end
function L.rubikcube() Anim(0, 8.6, 0, "bob", nil, 0.9, 0.7, function() Anim(0, 0, 0, "spin", V(0, 1, 0), 0.5, 1, function() local cs = { H"ff4d5e", H"57e36a", H"3fa9ff", H"ffd024", WHITE, H"ff9a3c" } raw(V(8.6, 8.6, 8.6), ANG(0.6, 0, 0.6), H"1b1b2f") for f = 0, 5 do local fr = ANG(0.6, 0, 0.6) * (f < 4 and ANG(0, f * pi / 2, 0) or ANG(f == 4 and pi / 2 or -pi / 2, 0, 0)) for x = -1, 1 do for y = -1, 1 do raw(V(2.5, 2.5, 0.2), fr * CF(x * 2.8, y * 2.8, -4.35), cs[(f + (x * y + 3) * (x + 2)) % 6 + 1]) end end end end) end) Ring(0, 0.3, 0, 5, 0.8, H"ffd024", NE, 20) C(0, 0, 0, 9, 0.5, H"3a3d63") end
function L.jackbox() B(0, 0, 0, 8, 7, 8, H"b45cff") for r = 0, 3 do At(0, 0, 0, r * 90, 1, function() raw(V(3, 3, 0.2), CF(0, 3.5, -4.05) * ANG(0, 0, pi / 4), H"ffd024") S(0, 3.5, -4.1, 1.4, H"ff4d5e") B(0, 0, -4, 8.2, 0.7, 0.4, H"ffd024") B(0, 6.4, -4, 8.2, 0.7, 0.4, H"ffd024") end) end B(0, 7, 5.6, 8, 0.6, 8, H"b45cff", SP, { -65, 0, 0 }) At(4.4, 3.4, 0, 0, 1, function() Anim(0, 0, 0, "spin", V(1, 0, 0), 2, 1, function() C(0.6, -0.6, 0, 0.5, 1.4, H"c9d3de", ME, { 0, 0, 90 }) B(1.3, 0, 0, 0.4, 2.2, 0.4, H"c9d3de", ME) S(1.6, 2.4, 0, 1, H"ff4d5e") end) end) Anim(0, 7, 0, "sway", V(0, 0, 1), 2.4, 0.16, function() for i = 0, 5 do Ring(sin(i) * 0.2, i * 0.9, 0, 1.6, 0.4, i % 2 == 0 and H"c9d3de" or H"ffffff", ME, 10) end S(0, 7.6, 0, 4.4, H"ffe3c9") S(0, 7.4, -2.2, 1.1, H"ff3b5c") Eyes(0, 8.5, -1.8, 0.8, 0.8) E(0, 6.3, -1.9, 1.8, 0.5, 0.5, H"ff3b5c") for _, s in ipairs({ -1, 1 }) do S(s * 2.2, 8, 0, 1.7, H"ff9a3c") Line(V(s * 0.6, 9.2, 0), V(s * 2.6, 12, 0), 1.6, s < 0 and H"3fa9ff" or H"57e36a", SP, true) S(s * 2.7, 12.2, 0, 1.2, H"ffe14d") end C(0, 5, 0, 4, 0.5, WHITE) end) end
function L.toycastle() castle(H"ffd024", H"ff4d5e", H"3fa9ff", H"57e36a") for x = -2, 2 do for z = -1, 2 do C(x * 1.7, 4.6, z * 1.7, 0.9, 0.35, H"ffe36b") end end for i = 0, 3 do At(-6 + i * 4, 0, -8, 0, 1, function() C(0, 0, 0, 1.2, 0.3, H"3f9e3a") C(0, 0.3, 0, 0.8, 1.6, H"c9302c") S(0, 2.3, 0, 0.8, H"ffe3c9") C(0, 2.5, 0, 0.9, 1, H"23202e") end) end end
function L.toyrobot() robot(H"ff4d5e", H"3fa9ff", H"ffe14d", false) Anim(0, 7.6, 2.4, "spin", V(0, 0, 1), 1.6, 1, function() for _, s in ipairs({ -1, 1 }) do Ring(s * 1.4, 0, 0, 1.1, 0.5, H"ffd024", ME, 10, "z") end C(0, -0.4, -0.6, 0.6, 1, H"ffd024", ME, { 90, 0, 0 }) end) end
function L.snowglobe() C(0, 0, 0, 13, 1.4, H"7a3a2c") C(0, 1.4, 0, 11.6, 1.2, H"9a4a38") C(0, 0.4, 0, 13.3, 0.4, H"ffd024", ME) local g = S(0, 9, 0, 13.6, H"dff6ff", GL) g.Transparency = 0.74 E(0, 3.4, 0, 9.6, 2.6, 9.6, WHITE) At(-1.4, 4.4, 0.6, 0, 0.62, function() house(6, 4, 5, H"ffe3b0", H"ff4d5e", H"3f7a3a") E(0, 7, 0, 5, 1, 5, WHITE) end) At(2.4, 4.2, 0, 0, 1.1, Prop.pine) At(-3.6, 3.8, -1.4, 0, 0.7, Prop.pine) At(1.2, 4.4, -2.4, 0, 0.8, function() S(0, 0.6, 0, 1.4, WHITE) S(0, 1.7, 0, 1, WHITE) S(0, 2.4, 0, 0.7, WHITE) end) local e = S(0, 11, 0, 0.4, WHITE, NE) Lamp(e, H"dff6ff", 22, 1.4) Emit(e, "fall", WHITE, 24, 1).SpreadAngle = Vector2.new(120, 120) end
-- Чарівний ліс фей
function L.mushroomhouse() for i, t in ipairs({ { 0, 0.6, 1 }, { -5.4, -2.4, 0.55 }, { 5.2, -2, 0.65 } }) do At(t[1], 0, t[2], 0, t[3], function() for k = 0, 3 do C(0, k * 1.6, 0, 6.4 - k * 0.5, 1.62, k % 2 == 0 and H"fff1dc" or H"f5e0c4") end E(0, 7, 0, 13, 7, 13, ({ H"ff4d6d", H"b45cff", H"4cc9ff" })[i]) C(0, 6, 0, 10.6, 0.7, H"fff1dc") for k = 0, 8 do local a, r = k * 2.4, 1.6 + math.sqrt(k) * 1.3 E(cos(a) * r, 10.4 - r * r * 0.09, sin(a) * r, 1.7, 0.7, 1.7, WHITE) end B(0, 0, -3.1, 1.7, 2.9, 0.4, H"7a4a2c") C(0, 2, -3.1, 1.7, 0.4, H"7a4a2c", SP, { 90, 0, 0 }) for _, s in ipairs({ -1, 1 }) do C(s * 1.9, 3, -2.7, 1.3, 0.3, H"ffe98a", NE, { 90, s * -30, 0 }) end end) end end
function L.fairyring() for i = 0, 9 do local a = i * 0.628 At(cos(a) * 6.4, 0, sin(a) * 6.4, i * 40, 1.4 + (i % 3) * 0.3, Prop.mushroom) end C(0, 0, 0, 9, 0.16, H"9affd0", NE).Transparency = 0.4 for i = 0, 5 do Anim(0, 4 + i * 1.3, 0, "spin", V(0, 1, 0), 0.8 + i * 0.15, 1, function() At(3 + (i % 3), 0, 0, 0, 1, function() local c = ({ H"ffb3e6", H"b3ffd9", H"fff0a0" })[i % 3 + 1] E(0, 0, 0, 0.7, 1.5, 0.7, c) S(0, 1.1, 0, 0.8, H"ffe3c9") S(0, 1.4, 0, 0.7, H"ffd24a") for _, s in ipairs({ -1, 1 }) do E(0.3, 0.7, s * 1, 0.2, 1.6, 1.6, H"dffaff", NE).Transparency = 0.3 end Emit(S(0, 0, 0, 0.3, c, NE), "spark", c, 12, 0.9) end) end) end end
function L.enchantedwell() Ring(0, 1, 0, 3.4, 1.9, H"a9adbd", SP, 14, nil, H"8f94a8") local w = C(0, 0.4, 0, 5.8, 0.9, H"7dffe6", NE) Lamp(w, H"7dffe6", 24, 2) Emit(w, "spark", H"c9fff2", 26, 1.4) for _, s in ipairs({ -1, 1 }) do B(s * 3.4, 0, 0, 0.8, 8.4, 0.8, H"7a5230") end Line(V(-3.4, 6.6, 0), V(3.4, 6.6, 0), 0.6, H"a5703f", SP, true) Gable(0, 8.2, 0, 9.4, 3.2, 6, H"b45cff") Anim(0, 6.4, 0, "bob", nil, 0.9, 0.7, function() Line(V(0, 0, 0), V(0, -2.4, 0), 0.14, H"e8d5a8") C(0, -3.8, 0, 1.5, 1.4, H"a5703f") C(0, -2.6, 0, 1.3, 0.3, H"7dffe6", NE) end) for i = 0, 7 do local a = i * 0.785 At(cos(a) * 5.6, 0, sin(a) * 5.6, i * 45, 1.2, i % 2 == 0 and Prop.flowerbush or Prop.fern) end end
local function butterfly(c1, c2, sp) E(0, 0, 0, 1, 1, 4.4, H"3a2a4a") S(0, 0.3, -2.4, 1.2, H"3a2a4a") for _, s in ipairs({ -1, 1 }) do Line(V(s * 0.2, 0.7, -2.7), V(s * 1.1, 2.2, -3.6), 0.14, H"3a2a4a") flap(s * 0.4, 0.2, 0, sp, 0.65, function() E(s * 3, 0, -1.4, 5.4, 0.3, 4.2, c1) E(s * 2.4, 0, 1.8, 4, 0.3, 3.2, c2) E(s * 3.4, 0.08, -1.5, 2.6, 0.32, 2, light(c1, 0.5), NE) E(s * 2.6, 0.08, 1.9, 1.6, 0.32, 1.4, light(c2, 0.5), NE) end, s < 0) end end
function L.butterfly() At(0, 0, 0, 0, 1, function() C(0, 0, 0, 0.9, 5, H"3f9e3a") for i = 0, 7 do raw(V(2.6, 0.5, 4.4), CF(0, 5, 0) * ANG(0, i * 0.785, 0) * ANG(0.35, 0, 0) * CF(0, 0, -2.6), i % 2 == 0 and H"ff9fe0" or H"ffc9ee") end S(0, 5.2, 0, 2.6, H"ffe14d") end) Anim(0, 10, 0, "bob", nil, 1, 0.9, function() At(0, 0, 0, 0, 1.4, function() butterfly(H"8a5cff", H"4cc9ff", 3) end) end) for i = 0, 3 do Anim(0, 4 + i * 2.6, 0, "spin", V(0, 1, 0), 0.7 + i * 0.1, 1, function() At(6.6, 0, 0, 0, 0.35, function() butterfly(({ H"ff7be0", H"57e36a", H"ffb52e", H"4cc9ff" })[i + 1], H"fff3b0", 6) end) end) end end
function L.fairycastle() castle(H"ffe6fa", H"ff8ad0", H"8affda", H"b45cff") for i = 0, 9 do local a = i * 0.628 Line(V(cos(a) * 6.6, 0, sin(a) * 6.6), V(cos(a + 0.3) * 6.2, 5 + i % 3, sin(a + 0.3) * 6.2), 0.4, H"5fbf5a", SP, true) S(cos(a + 0.3) * 6.2, 5 + i % 3, sin(a + 0.3) * 6.2, 1.2, i % 2 == 0 and H"ff9fe0" or H"fff3b0") end end
function L.spiritdeer() E(0, 0, 0, 10, 1.6, 10, light(p.top, 0.15)) At(0, 0.6, 0, 20, 1.3, function() horse(H"bffff0", H"7dffe6", false) for _, s in ipairs({ -1, 1 }) do Line(V(s * 0.5, 8.6, -2.8), V(s * 2.4, 11, -2), 0.35, H"dffff8", NE) Line(V(s * 2.4, 11, -2), V(s * 2, 13.4, -2.4), 0.3, H"dffff8", NE) Line(V(s * 1.6, 10, -2.4), V(s * 3.8, 11.4, -3), 0.26, H"dffff8", NE) Line(V(s * 2.4, 11, -2), V(s * 4, 13, -1.6), 0.26, H"dffff8", NE) end local e = S(0, 5, 0, 0.5, H"7dffe6", NE) Lamp(e, H"7dffe6", 26, 1.8) Emit(e, "spark", H"bffff0", 26, 1.4) end) for i = 0, 5 do local a = i * 1.05 Anim(cos(a) * 7, 3 + i % 3 * 2, sin(a) * 7, "bob", nil, 0.9, 1, function() S(0, 0, 0, 0.8, H"b3ffd9", NE) end) end end
function L.moonflower() local g = H"2f8f6a" for i = 0, 6 do S(sin(i * 0.7) * 1.4, i * 1.2, cos(i * 0.9) * 0.4, 1.7, g) end for i = 0, 5 do raw(V(2.2, 0.35, 5.4), CF(0, 0.7, 0) * ANG(0, i * 1.05, 0) * ANG(0.4, 0, 0) * CF(0, 0, -2.8), g) end Anim(-1, 9.6, 0, "sway", V(0, 0, 1), 0.9, 0.09, function() for k = 0, 2 do for i = 0, 7 do raw(V(3 - k * 0.6, 0.4, 6.4 - k * 1.5), ANG(0, i * 0.785 + k * 0.39, 0) * ANG(0.25 + k * 0.38, 0, 0) * CF(0, 0, -3.4 + k * 0.7), ({ H"8a6bff", H"c4a8ff", H"efe3ff" })[k + 1]) end end local s = S(0, 1.6, 0, 3, H"fff6c9", NE) Lamp(s, H"fff0b8", 30, 2.2) Emit(s, "spark", H"fff3c9", 30, 1.6) end) Anim(0, 17.6, 1, "bob", nil, 0.6, 0.5, function() for i = 0, 10 do local a = -1.9 + i * 0.38 S(cos(a) * -3, sin(a) * 3, 0, 1.7 - abs(i - 5) * 0.24, H"fff6d0", NE) end end) end
function L.fairyqueen() C(0, 0, 0, 9, 0.7, H"ffd0f2") Anim(0, 8, 0, "bob", nil, 0.9, 0.7, function() for i = 0, 4 do C(0, -5.4 + i * 1.1, 0, 7.4 - i * 1.3, 1.15, i % 2 == 0 and H"ff9fe0" or H"ffc4ee") end E(0, 0.8, 0, 2.6, 3, 2, H"ff7bd0") S(0, 3.6, 0, 2.8, H"ffe3c9") S(0, 4.3, 0.4, 3.1, H"ffd24a") for _, s in ipairs({ -1, 1 }) do S(s * 0.55, 3.6, -1.3, 0.4, BLACK) S(s * 1.5, 3, 0.4, 1.4, H"ffd24a") Line(V(s * 1.2, 1.6, 0), V(s * 3.2, 1.2 + s * 1.2, -1), 0.6, H"ffe3c9", SP, true) flap(s * 0.6, 1.4, 0.9, 4, 0.3, function() E(s * 3.4, 2, 0.6, 6, 6.4, 0.4, H"c9fff6", NE, { 0, 0, s * -20 }).Transparency = 0.3 E(s * 2.8, -2, 0.6, 4.4, 4.6, 0.4, H"ffd9fa", NE, { 0, 0, s * 20 }).Transparency = 0.3 end, s < 0) end for i = 0, 4 do B(cos(i * 1.257) * 1.1, 5.4, sin(i * 1.257) * 1.1, 0.35, 1.3, 0.35, H"fff3b0", NE) end Line(V(3.2, 2.4, -1), V(4.4, 6, -1.6), 0.25, WHITE) local st = S(4.5, 6.4, -1.7, 1.3, H"ffe96b", NE) Lamp(st, H"ffb3ee", 30, 2) Emit(st, "spark", H"ffb3ee", 40, 1.6) end) end
-- Гора Олімп
local MARB = H"f6f2e8"
function L.amphora() for i, t in ipairs({ { 0, 0, 1.5 }, { -5.4, -2.6, 0.8 }, { 5.4, -2, 0.9 } }) do At(t[1], 0, t[2], i * 30, t[3], function() local c = i == 1 and H"d9783c" or H"3a6fd8" for k, d in ipairs({ 2.4, 4, 5, 5.2, 4.6, 3, 1.8, 1.7, 2.8 }) do C(0, (k - 1) * 1.05, 0, d, 1.07, (k == 4 or k == 6) and H"23202e" or c) end for k = 0, 7 do local a = k * 0.785 raw(V(1, 0.5, 0.3), CF(cos(a) * 2.6, 3.7, sin(a) * 2.6) * ANG(0, -a + pi / 2, 0), H"ffd24a", ME) end for _, s in ipairs({ -1, 1 }) do Ring(s * 1.8, 6.6, 0, 1.3, 0.4, c, SP, 10, "z") end end) end end
function L.harp() for i = 0, 2 do C(0, i * 0.6, 0, 9 - i * 2, 0.62, i % 2 == 0 and MARB or H"ffd24a") end local g = H"ffd24a" At(0, 1.8, 0, 0, 1, function() Line(V(-4, 0, 0), V(-4.4, 12, 0), 1.2, g, ME, true) Line(V(-4, 0.6, 0), V(3.4, 6.6, 0), 1.4, g, ME, true) for i = 0, 8 do local t = i / 8 S(-4.4 + t * 8, 12 + sin(t * 5) * 1.4 - t * 4.6, 0, 1.4, g, ME) end for i = 1, 8 do local t = i / 9 Line(V(-4 + t * 7.4, 0.6 + t * 6, 0), V(-4.4 + t * 8, 12 + sin(t * 5) * 1.4 - t * 4.6, 0), 0.14, H"9ff1ff", NE) end S(-4.4, 13, 0, 1.8, H"fff3b0", NE) end) for i = 0, 5 do Anim(cos(i) * 5, 6 + i, sin(i) * 4, "bob", nil, 1.2, 1, function() S(0, 0, 0, 0.8, H"ffe96b", NE) B(0.35, 0, 0, 0.14, 1.8, 0.14, H"ffe96b", NE) end) end end
function L.parthenon() for i = 0, 2 do B(0, i * 0.6, 0, 15 - i * 1.4, 0.62, 12 - i * 1.4, i % 2 == 0 and MARB or dark(MARB, 0.08)) end At(0, 1.8, 0, 0, 1, function() columns(10.4, 7.4, 6.4, 6, MARB) B(0, 6.4, 0, 12.4, 1, 9.4, H"ffd24a", ME) Gable(0, 7.4, 0, 12.8, 3.2, 9.8, H"3a6fd8") C(0, 0, 0, 3, 1, H"ffd24a", ME) Emit(S(0, 2, 0, 1.6, H"ffb02e", NE), "fire", nil, 30, 1.6) for _, s in ipairs({ -1, 1 }) do S(s * 6.2, 7.9, -4.8, 1.3, H"ffd24a", ME) end S(0, 11.2, -4.6, 1.8, H"ffd24a", ME) end) end
function L.statue() B(0, 0, 0, 6, 3, 6, MARB) B(0, 3, 0, 5, 0.6, 5, H"ffd24a", ME) At(0, 3.6, 0, 0, 1.1, function() for _, s in ipairs({ -1, 1 }) do C(s * 0.9, 0, s * 0.5, 1.4, 4, MARB) end E(0, 6, 0, 4, 5, 2.8, MARB) E(0, 4, 0, 3.8, 2.4, 3, H"e9e2d0") S(0, 9.4, 0, 2.4, MARB) for i = 0, 6 do S(cos(i * 0.9) * 1, 10.2, sin(i * 0.9) * 1, 0.9, H"e9e2d0") end Line(V(1.6, 7.6, 0), V(4, 10.6, -0.6), 1.1, MARB, SP, true) S(4.2, 11, -0.7, 1.1, MARB) S(4.4, 12.6, -0.8, 2.2, H"ffd24a", NE) Line(V(-1.6, 7.6, 0), V(-3, 4.6, -1), 1.1, MARB, SP, true) C(-3.4, 2, -1.6, 4.6, 0.5, H"ffd24a", ME, { 90, 0, 0 }) C(-3.4, 2, -1.8, 2.4, 0.6, H"3a6fd8", SP, { 90, 0, 0 }) end) end
function L.pegasus() E(0, 0, 0, 10, 2.4, 10, WHITE) Anim(0, 2.4, 0, "bob", nil, 1, 0.8, function() At(0, 0, 0, 20, 1.2, function() horse(WHITE, H"ffd24a", false) for _, s in ipairs({ -1, 1 }) do flap(s * 1.1, 5.4, 0, 2.4, 0.4, function() for i = 0, 6 do raw(V(1.3, 0.3, 5.2 - i * 0.35), CF(s * (0.8 + i * 1), i * 0.5, 1 + i * 0.3) * ANG(0, s * -i * 0.09, s * 0.45), i % 2 == 0 and WHITE or H"fff0c0") end end, s < 0) end end) end) for i = 0, 5 do local a = i * 1.05 E(cos(a) * 6, 0.6, sin(a) * 6, 5, 2.6, 4, i % 2 == 0 and WHITE or H"eaf4ff") end end
function L.zeusbolt() for i = 0, 3 do C(0, i * 0.6, 0, 11 - i * 2, 0.62, i % 2 == 0 and MARB or H"ffd24a") end Anim(0, 9.6, 0, "bob", nil, 1.2, 0.7, function() local y = H"ffe96b" for i, q in ipairs({ { V(2.4, 8, 0), V(-2, 1.4, 0), 2.4 }, { V(-2.2, 1.2, 0), V(2.4, 0.4, 0), 1.8 }, { V(2.2, 0.8, 0), V(-2.4, -7, 0), 1.6 } }) do Line(q[1], q[2], q[3], y, NE) Line(q[1] + V(0, 0, -0.1), q[2] + V(0, 0, -0.1), q[3] * 0.5, WHITE, NE) end local s = S(0, 0, 0, 0.5, y, NE) Lamp(s, y, 38, 3) Emit(s, "spark", H"fff6b0", 46, 2).Speed = NumberRange.new(8, 18) end) for k = 0, 1 do Anim(0, 9.6, 0, "spin", V(0, 1, 0), 1.4 - k * 2.6, 1, function() Ring(0, 0, 0, 5.4 + k, 0.3, k == 0 and H"9ff1ff" or H"ffd24a", NE, 20) end, { 24 - k * 48, 0, 0 }) end for i = 0, 3 do local a = i * 1.57 + 0.78 At(cos(a) * 6.8, 0, sin(a) * 6.8, 0, 1, function() C(0, 0, 0, 1.3, 6, MARB) B(0, 6, 0, 2, 0.5, 2, H"ffd24a", ME) end) end end
function L.titanhead() At(0, 0, 0, 0, 1.15, function() B(0, 0, 0, 7, 3, 6, MARB) E(0, 6.6, 0, 8, 10, 8, MARB) B(0, 6, -4, 1.3, 2.6, 1.4, MARB) E(0, 3, -2.8, 6, 5.4, 4, H"e4dcc8") for i = -2, 2 do E(i * 1.2, 1.4 - abs(i) * -0.5, -3.6, 1.5, 3.4, 1.6, i % 2 == 0 and H"e4dcc8" or H"d9d0ba") end for _, s in ipairs({ -1, 1 }) do B(s * 1.8, 8.6, -3.6, 2.4, 0.7, 1, H"e4dcc8", SP, { 0, 0, s * 12 }) E(s * 1.8, 7.6, -3.5, 1.5, 1, 0.8, H"7de6ff", NE) for i = 0, 3 do raw(V(0.5, 1.8, 0.9), CF(s * 4.1, 8 + i * 1, -2 + i * 1.2) * ANG(0.8, 0, s * -0.4), H"ffd24a", ME) end end for i = 0, 9 do local a = i * 0.63 S(cos(a) * 3, 10.6 + (i % 2) * 0.6, sin(a) * 3, 2.2, H"e4dcc8") end Ring(0, 10, 0, 4.2, 0.6, H"ffd24a", ME, 18) end) end
function L.olympusgate() for i = 0, 4 do B(0, i * 0.5, -3 + i * 1, 14 - i, 0.52, 9 - i * 1.4, i % 2 == 0 and MARB or H"fff6e0") end At(0, 2.5, 2, 0, 1, function() for _, s in ipairs({ -1, 1 }) do for k = 0, 1 do C(s * (4.4 + k * 2), 0, 0, 1.4, 11, MARB) B(s * (4.4 + k * 2), 11, 0, 2, 0.6, 2, H"ffd24a", ME) end E(s * 7, 0, 0, 7, 3.6, 5, WHITE) Anim(s * 3.6, 0, 0, "sway", V(0, 1, 0), 0.6, 0.35 * s, function() for i = 0, 4 do C(-s * (0.4 + i * 0.75), 0, 0, 0.35, 8 - i * 0.2 + sin(i) * 0.6, H"ffd24a", ME) end B(-s * 1.8, 2, 0, 3.4, 0.35, 0.4, H"ffd24a", ME) B(-s * 1.8, 6, 0, 3.4, 0.35, 0.4, H"ffd24a", ME) end) end Ring(0, 11.4, 0, 4.4, 1.2, H"ffd24a", ME, 16, "z", MARB, 0, 0.5) local l = B(0, 0, 1, 7, 10.6, 0.3, H"fff6c9", NE) l.Transparency = 0.25 Lamp(l, H"fff0b0", 40, 3) Emit(l, "spark", H"fff6d0", 40, 1.8) Anim(0, 18.4, 0, "spin", V(0, 0, 1), 0.4, 1, function() S(0, 0, 0, 2.4, H"ffe96b", NE) for i = 0, 11 do raw(V(0.5, i % 2 == 0 and 2.6 or 1.5, 0.4), ANG(0, 0, i * 0.5236) * CF(0, 2.8, 0), H"ffd024", NE) end end) end) end
-- Безодня
local VO = H"1a1030"
function L.voidobelisk() for i = 0, 6 do local w = 4.4 - i * 0.45 raw(V(w, 2.1, w), CF(0, 1 + i * 2.1, 0) * ANG(0, i * 0.2, 0), i % 2 == 0 and VO or H"2b1c4d") if i % 2 == 1 then raw(V(w + 0.1, 0.5, w + 0.1), CF(0, 1 + i * 2.1, 0) * ANG(0, i * 0.2, 0), H"c45cff", NE) end end Anim(0, 18, 0, "spin", V(0, 1, 0), 1, 1, function() Crystal(0, -1.8, 0, 1.8, 4, H"ff5cf4") end) for i = 0, 5 do local a = i * 1.05 Anim(cos(a) * 6, 3 + i % 3, sin(a) * 6, "bob", nil, 0.8, 1.2, function() B(0, -1, 0, 1.6, 2.4, 1.6, i % 2 == 0 and VO or H"3a2766", SP, { 20 * i, 30, 15 }) B(0, -0.2, 0, 1.65, 0.3, 1.65, H"5cf2ff", NE, { 20 * i, 30, 15 }) end) end end
function L.voidmirror() for _, s in ipairs({ -1, 1 }) do for i = 0, 5 do S(s * (4.4 + sin(i) * 0.4), 0.6 + i * 2.2, 0, 2.4 - i * 0.16, i % 2 == 0 and VO or H"3a2766") end end Ring(0, 11.4, 0, 4.4, 1.6, VO, SP, 12, "z", H"3a2766", 0, 0.5) local m = B(0, 0.6, 0, 7.4, 13.4, 0.3, H"8a5cff", NE) m.Transparency = 0.2 Lamp(m, H"a88aff", 34, 2.4) Emit(m, "spark", H"d9c4ff", 40, 1.8) E(0, 7, -0.3, 1.6, 5, 0.4, BLACK) S(0, 9.4, -0.4, 1.4, BLACK) S(-0.35, 9.6, -1, 0.3, H"ff5cf4", NE) S(0.35, 9.6, -1, 0.3, H"ff5cf4", NE) end
function L.voidhand() local c = H"2b1c4d" C(0, 0, 0, 5, 3, c) E(0, 5, 0, 7, 6.4, 3.4, c) for i = -2, 1 do Anim(i * 1.7 + 0.8, 7.4, 0, "sway", V(1, 0, 0), 1 + i * 0.1, 0.16, function() for j = 0, 3 do S(i * j * 0.16, j * 1.5, -j * j * 0.28, 1.9 - j * 0.2, j % 2 == 0 and c or H"3a2766") end W(i * 0.55, 5.4, -3, 0.8, 1.4, 0.8, H"c45cff", NE) end) end for j = 0, 2 do S(3.6 + j * 1, 4.6 + j * 1.2, -j * 0.5, 2 - j * 0.2, c) end Anim(0, 13, -4.4, "bob", nil, 1, 0.6, function() local s = S(0, 0, 0, 3.4, H"ff5cf4", NE) Lamp(s, H"ff5cf4", 34, 2.4) Emit(s, "spark", H"ffb3fa", 34, 1.8) Ring(0, 0, 0, 2.6, 0.2, H"5cf2ff", NE, 16) end) end
function L.voidruins() for i = 0, 10 do local a, r = i * 2.4, 1.6 + math.sqrt(i) * 1.8 Anim(cos(a) * r, 2 + (i * 5 % 11), sin(a) * r, "bob", nil, 0.5 + i % 3 * 0.15, 1.2, function() Anim(0, 0, 0, "spin", V(0, 1, 0), 0.2 * (i % 2 == 0 and 1 or -1), 1, function() At(0, 0, 0, i * 40, 0.7, function() B(0, -1, 0, 4, 1, 4, VO) B(0, 0, 0, 4.2, 0.2, 4.2, i % 2 == 0 and H"c45cff" or H"5cf2ff", NE) if i % 3 == 0 then C(0, 0.2, 0, 1.2, 4, H"4f3a80") elseif i % 3 == 1 then Crystal(0, 0, 0, 1, 3.4, H"ff5cf4") else house(2.6, 2, 2.4, H"3a2766", H"6b4fae", H"5cf2ff") end end) end) end) end end
function L.eyetower() for i = 0, 6 do C(0, i * 2, 0, 5.4 - i * 0.44, 2.02, i % 2 == 0 and VO or H"2b1c4d") end for i = 0, 4 do local a = i * 1.257 S(cos(a) * 2.3, 2 + i * 2, sin(a) * 2.3, 1.3, WHITE) S(cos(a) * 2.8, 2 + i * 2, sin(a) * 2.8, 0.7, H"ff5cf4", NE) end for _, s in ipairs({ -1, 1 }) do for j = 0, 5 do local t = j / 5 S(s * (1.4 + sin(t * 2.2) * 3), 13.8 + t * 7, 0, 1.6 - t * 1.1, H"3a2766") end end Anim(0, 17.6, 0, "sway", V(0, 1, 0), 0.6, 0.7, function() local s = S(0, 0, 0, 5, H"ff5cf4", NE) Lamp(s, H"ff5cf4", 40, 3) Emit(s, "fire", H"ff5cf4", 30, 2.4) E(0, 0, -2, 1, 3.8, 1.4, BLACK) for j = 0, 3 do local b = B(0, -0.8 - j * 0.3, -4.6 - j * 3.4, 1.4 + j * 0.8, 1.6 + j * 0.6, 3.4, H"ffb3fa", NE) b.Transparency = 0.6 + j * 0.1 end end) end
function L.voidkraken() for i = 0, 6 do local a = i * 0.898 Anim(cos(a) * 5.4, 0, sin(a) * 5.4, "sway", V(-sin(a), 0, cos(a)), 0.9 + (i % 3) * 0.2, 0.14, function() for j = 0, 7 do local t = j / 7 S(cos(a + 1.5) * sin(t * 4) * 1.6, t * 11, sin(a + 1.5) * sin(t * 4) * 1.6, 2.7 - t * 2, j % 2 == 0 and H"2b1c4d" or H"4f3a80") if j % 2 == 0 then S(cos(a + 1.5) * sin(t * 4) * 1.6 + cos(a) * 0.9, t * 11, sin(a + 1.5) * sin(t * 4) * 1.6 + sin(a) * 0.9, 0.7, H"5cf2ff", NE) end end end) end Anim(0, 4, 0, "bob", nil, 0.7, 0.7, function() E(0, 1, 0, 6.4, 8, 6.4, VO) Eyes(0, 1.4, -2.7, 1.4, 1.5, H"ff5cf4") end) end
function L.voiddragon() dragon(H"2b1c4d", H"c45cff", H"6b3fd0", H"ff5cf4") Anim(0, 7, 0, "spin", V(0, 1, 0), 0.7, 1, function() for i = 0, 6 do local a = i * 0.898 raw(V(1, 1.6, 1), CF(cos(a) * 9, sin(i * 2) * 3, sin(a) * 9) * ANG(i, i, 0), i % 2 == 0 and H"5cf2ff" or H"ff5cf4", NE) end end) end
function L.finalcore() for i = 0, 7 do local a = i * 0.785 At(cos(a) * 7, 0, sin(a) * 7, -a * 57.3 + 90, 1, function() raw(V(1.8, 9, 1.8), CF(0, 4, 0) * ANG(-0.2, 0, 0), VO) raw(V(0.5, 8, 1.9), CF(0, 4, 0) * ANG(-0.2, 0, 0), i % 2 == 0 and H"ff5cf4" or H"5cf2ff", NE) end) end Anim(0, 11.6, 0, "bob", nil, 0.7, 0.8, function() local s = S(0, 0, 0, 5.6, WHITE, NE) Lamp(s, H"ffd9ff", 46, 3) Emit(s, "spark", H"ffd9ff", 60, 2.4).Speed = NumberRange.new(8, 20) for k = 0, 3 do Anim(0, 0, 0, "spin", V(0, 1, 0), 0.8 + k * 0.4, 1, function() Ring(0, 0, 0, 4 + k * 1.15, 0.5, ({ H"ff5cf4", H"5cf2ff", H"ffe96b", H"8a5cff" })[k + 1], NE, 22, nil, VO) for q = 0, 1 do S(cos(q * pi) * (4 + k * 1.15), 0, sin(q * pi) * (4 + k * 1.15), 1.3, WHITE, NE) end end, { k * 45, 0, k * 30 + 10 }) end end) end
-- Штормові (тільки під час подій)
function L.throne() local c = H"3b3560" for i = 0, 3 do C(0, i * 0.7, 0, 12 - i * 2, 0.72, i % 2 == 0 and c or light(c, 0.12)) end At(0, 2.8, 0, 0, 1, function() B(0, 0, 1, 5, 2.4, 4, c) B(0, 2.4, 2.6, 5, 9, 0.9, light(c, 0.1)) B(0, 2.4, 0.6, 3.8, 0.5, 3, H"b88cff") B(0, 3.4, 2.05, 3.4, 6.6, 0.3, H"b88cff") for _, s in ipairs({ -1, 1 }) do B(s * 2.4, 2.4, 0.8, 0.8, 2, 3.8, H"ffd24a", ME) S(s * 2.4, 4.9, -1, 1.2, H"d9c4ff", NE) Line(V(s * 2, 11, 2.6), V(s * 4.4, 14, 2.6), 0.6, H"ffd24a", ME) Line(V(s * 4.4, 14, 2.6), V(s * 3.2, 14.6, 2.6), 0.6, H"ffe96b", NE) Line(V(s * 3.2, 14.6, 2.6), V(s * 5.6, 18.4, 2.6), 0.5, H"ffe96b", NE) end Line(V(0.4, 11, 2.6), V(-0.8, 14, 2.6), 0.8, H"ffe96b", NE) Line(V(-0.8, 14, 2.6), V(0.9, 14.4, 2.6), 0.8, H"ffe96b", NE) Line(V(0.9, 14.4, 2.6), V(-0.4, 19, 2.6), 0.6, H"fff3b0", NE) end) Anim(0, 21, 0, "spin", V(0, 1, 0), 0.6, 1, function() for i = 0, 8 do local a = i * 0.698 E(cos(a) * 5, sin(i * 3) * 0.6, sin(a) * 5, 5, 2.6, 4, i % 2 == 0 and H"4a4570" or H"5f5990") end Lamp(S(0, -1, 0, 1, H"d9c4ff", NE), H"b88cff", 40, 3) end) for i = 0, 3 do local a = i * pi / 2 + pi / 4 At(cos(a) * 7, 0, sin(a) * 7, 0, 1, function() C(0, 0, 0, 1.4, 6, c) local o = S(0, 7, 0, 1.6, H"d9c4ff", NE) Emit(o, "spark", H"d9c4ff", 16, 1.2) end) end end
function L.santa() At(-3.6, 0, 1.6, 0, 1, function() house(7, 4.2, 6, H"c9302c", WHITE, H"3f7a3a") C(1.8, 6, 1, 1.4, 3, H"8a4a3c") Emit(C(1.8, 9, 1, 1.8, 0.4, WHITE), "smoke", WHITE, 6, 0.8) for i = -3, 3 do S(i * 1.1, 4.3, -3.7, 0.45, ({ H"ff4d5e", H"57e36a", H"ffe14d" })[(i + 3) % 3 + 1], NE) end end) At(5, 0, 2.6, 0, 1, function() C(0, 0, 0, 1.2, 1.4, H"6b4430") for i = 0, 4 do C(0, 1.2 + i * 1.8, 0, 6 - i * 1.1, 1.4, H"2f8a4a") C(0, 2.6 + i * 1.8, 0, 5 - i, 0.4, WHITE) for j = 0, 4 do local a = j * 1.257 + i S(cos(a) * (2.9 - i * 0.5), 1.8 + i * 1.8, sin(a) * (2.9 - i * 0.5), 0.6, ({ H"ff4d5e", H"ffe14d", H"4cc9ff" })[j % 3 + 1], NE) end end Anim(0, 11, 0, "spin", V(0, 1, 0), 1.4, 1, function() for i = 0, 4 do raw(V(0.6, 1.4, 0.4), ANG(0, 0, i * 1.257) * CF(0, 0.7, 0), H"ffe14d", NE) end end) end) Anim(0, 13.4, -1, "spin", V(0, 1, 0), 0.5, 1, function() At(7, 0, 0, 0, 0.85, function() B(0, 0, 2.4, 2, 1, 3, H"c9302c") B(0, 0.8, 3.6, 2, 1.4, 0.5, H"c9302c") B(0, -0.5, 2.2, 0.2, 0.2, 4.6, H"ffd24a", ME) S(0, 1.8, 2.2, 1.5, H"ff3b4d") S(0, 2.9, 2, 1, H"ffd9c0") S(0, 2.6, 1.8, 0.8, WHITE) Cone(0, 3.2, 2, 0.9, 1, H"ff3b4d", SP, 3) S(0.3, 2, 3.4, 1.3, H"8a5a3a") for i = 0, 2 do At(0, 0, -1 - i * 2.2, 0, 0.42, function() horse(H"a5703f", H"6b4430") if i == 2 then S(0, 7.6, -5.1, 1.1, H"ff2e4d", NE) end for _, s in ipairs({ -1, 1 }) do Line(V(s * 0.4, 8.6, -3), V(s * 1.4, 11, -2.6), 0.3, H"f0cf9a") end end) end end) end) for i = 0, 5 do B(1 + (i % 3) * 1.4, i > 2 and 1.2 or 0, -4 + (i % 2) * 0.6, 1.2, 1.2, 1.2, ({ H"ff4d5e", H"57e36a", H"4cc9ff" })[i % 3 + 1]) B(1 + (i % 3) * 1.4, i > 2 and 1.2 or 0, -4 + (i % 2) * 0.6, 0.3, 1.25, 1.25, H"ffe14d") end end
function L.goldpalace() castle(H"ffc928", H"fff3b0", H"b5223c", H"ff3b5c") for _, o in ipairs(cur:GetChildren()) do if o:IsA("Part") and o.Material == SP and rng:NextNumber() < 0.6 then o.Material = ME end end for i = 0, 11 do local a = i * 0.5236 E(cos(a) * 7.6, 0.4, sin(a) * 7.6, 2, 1.2 + i % 3 * 0.4, 2, H"ffd94a", ME) end Emit(S(0, 16, 0, 0.6, H"ffe96b", NE), "spark", H"ffe96b", 30, 1.8) end
function L.rainbowkingdom() local cs = { H"ff4d5e", H"ff9a3c", H"ffe14d", H"57e36a", H"4cc9ff", H"6b6bff", H"c45cff" } for i, c in ipairs(cs) do Ring(0, 0.6, 2.6, 13 - i * 0.7, 0.72, c, NE, 26, "z", nil, 0, 0.5) end for _, s in ipairs({ -1, 1 }) do for i = 0, 4 do S(s * 10 + cos(i * 1.3) * 2, 1 + sin(i * 1.3), 2.6 + sin(i * 2), 3.4, WHITE) end end At(0, 0, 0, 0, 0.72, function() castle(H"fff6ff", H"b06bff", H"ff7be0", H"ffd24a") end) for i = 0, 6 do Anim(cos(i * 0.9) * 5.6, 5 + i % 4, -4 + sin(i * 0.9) * 2, "bob", nil, 1, 1, function() raw(V(0.9, 0.9, 0.9), ANG(0.8, 0, 0.8), cs[i + 1], NE) end) end end

---------------------------------------------------------------- ФОРМА ОСТРОВА
local function lump(r, d, y, h, n, c)
	for i = 0, n - 1 do
		local a = i * 2 * pi / n + R(-0.15, 0.15)
		C(cos(a) * r, y, sin(a) * r, d * R(0.85, 1.15), h, i % 2 == 0 and c or light(c, 0.05))
	end
end
-- повертає висоту центру та радіуси, де можна ставити декор
local function shapeBase(shape)
	local top, side = p.top, p.side
	if shape == "square" then
		B(0, -2, 0, 27, 2, 27, top) B(0, -5.4, 0, 25.6, 3.4, 25.6, side) B(0, -7.6, 0, 21, 2.4, 21, dark(side, 0.12))
		for i = 0, 3 do local a = i * pi / 2 At(cos(a) * 13.2, -2, sin(a) * 13.2, i * 90, 1, function() for j = -3, 3 do B(0, 0, j * 3.7, 1.8, 2.3, 1.9, light(top, 0.1)) end end) end
		return 0, 10, 12.6
	elseif shape == "voxel" then
		for x = -3, 3 do for z = -3, 3 do
			local d = math.sqrt(x * x + z * z)
			if d < 3.7 then local h = R(-0.25, 0.25) B(x * 4.3, -2.4, z * 4.3, 4.32, 2.4 + (d > 2.2 and h or 0), 4.32, (x + z) % 2 == 0 and top or light(top, 0.06)) if d < 3.2 then B(x * 4.3, -4.8 - R(0, 2.4) - (3.2 - d), z * 4.3, 4.32, 2.6 + (3.2 - d) + 2, 4.32, (x + z) % 2 == 0 and side or dark(side, 0.08)) end end
		end end
		return 0, 10, 13.4
	elseif shape == "hex" then
		for i = 0, 2 do B(0, -2, 0, 29, 2, 16.7, top, SP, { 0, i * 60, 0 }) B(0, -5.6, 0, 27, 3.7, 15.6, side, SP, { 0, i * 60, 0 }) B(0, -7.6, 0, 21, 2.4, 12, dark(side, 0.12), SP, { 0, i * 60, 0 }) end
		for i = 0, 5 do local a = i * pi / 3 raw(V(0.7, 0.5, 15), CF(cos(a + pi / 6) * 13.9, 0.1, sin(a + pi / 6) * 13.9) * ANG(0, -(a + pi / 6), 0), light(top, 0.35)) end
		return 0, 10, 12.4
	elseif shape == "star" then
		C(0, -2, 0, 24, 2, top) C(0, -5.6, 0, 21, 3.7, side)
		for i = 0, 4 do local a = i * 1.2566 for j = 0, 2 do raw(V(5 - j * 0.4, 1.96, 9 - j * 2.8), CF(cos(a) * (12.6 + j * 1.6), -0.98 - j * 0.02, sin(a) * (12.6 + j * 1.6)) * ANG(0, -a, 0), light(top, j * 0.08)) end raw(V(5, 3, 6), CF(cos(a) * 11.6, -3.4, sin(a) * 11.6) * ANG(0, -a, 0), side) end
		return 0, 10, 11.6
	elseif shape == "petal" then
		C(0, -2, 0, 22, 2, top) C(0, -5.6, 0, 20, 3.7, side)
		for i = 0, 7 do local a = i * pi / 4 C(cos(a) * 10.6, -2.02, sin(a) * 10.6, 9.6, 2, i % 2 == 0 and top or light(top, 0.1)) C(cos(a) * 10, -5, sin(a) * 10, 7.6, 3.1, i % 2 == 0 and side or dark(side, 0.1)) end
		return 0, 10, 14
	elseif shape == "cog" then
		C(0, -2, 0, 28, 2, top) C(0, -5, 0, 25, 3.1, side) Ring(0, 0, 0, 12.8, 0.4, p.a, p.under == "tech" and NE or ME, 32)
		for i = 0, 5 do B(0, -2.1, 0, 32.5, 2, 3.6, i % 2 == 0 and top or light(top, 0.08), SP, { 0, i * 30, 0 }) end
		return 0, 10, 12.2
	elseif shape == "heart" then
		C(-6, -2, 4, 17, 2, top) C(6, -2, 4, 17, 2, top) B(0, -2, 0.6, 17, 2, 17, top, SP, { 0, 45, 0 }) C(-5, -5.6, 3, 14, 3.7, side) C(5, -5.6, 3, 14, 3.7, side) B(0, -5.6, 0, 14, 3.7, 14, side, SP, { 0, 45, 0 })
		return 0, 10, 11.6
	elseif shape == "moat" then
		C(0, -2.8, 0, 30, 1.6, dark(side, 0.05)) C(0, -5.8, 0, 26, 3, side) C(0, -1.2, 0, 26, 0.7, p.liquid, p.liquidMat or GL).Transparency = p.liquidMat and 0 or 0.12 C(0, -2, 0, 17, 2, top)
		for i = 0, 19 do local a = i * 0.31416 if i % 10 ~= 5 then raw(V(4.4, 2.2, 5), CF(cos(a) * 13.6, -1.1, sin(a) * 13.6) * ANG(0, -a, 0), i % 2 == 0 and top or light(top, 0.07)) end end
		for _, z in ipairs({ -9.6 }) do B(0, -0.4, z, 3, 0.5, 5.4, H"b07a45") for _, s in ipairs({ -1, 1 }) do B(s * 1.5, 0, z, 0.25, 0.8, 5.4, H"7a5230") end end
		return 0, 12.4, 14.6
	elseif shape == "terrace" then
		C(0, -2, 0, 30, 2, top) lump(12.4, 8, -2.02, 2, 9, top) C(0, -5.6, 0, 27, 3.7, side) C(0, 0, 0, 21, 0.9, side) C(0, 0.9, 0, 21.4, 0.6, light(top, 0.08)) C(0, 1.5, 0, 17, 0.7, side) C(0, 2.2, 0, 17.4, 0.6, light(top, 0.16))
		for i = 0, 4 do B(0, 0, -11.4 + i * 0.8, 3, 0.55 * (i + 1), 0.85, light(p.rock, 0.3)) end
		return 2.8, 12, 14.4
	elseif shape == "blob" then
		C(0, -2, 0, 24, 2, top) lump(9.6, 11.4, -2.03, 2, 7, top) C(0, -5.6, 0, 21, 3.7, side) lump(8.4, 8, -5, 3, 6, side)
		return 0, 10, 13.4
	end
	C(0, -2, 0, 29, 2, top) lump(12, 7, -2.02, 2, 10, top) C(0, -5.6, 0, 27, 3.7, side) lump(11, 5, -5, 3, 8, side)
	return 0, 10, 14.2
end

local function underside(kind)
	local rk = p.rock
	if kind == "tech" then
		C(0, -8, 0, 20, 2.4, rk) C(0, -9.6, 0, 14, 1.8, p.a, NE) C(0, -12, 0, 11, 2.6, rk)
		for i = 0, 3 do local a = i * pi / 2 + pi / 4 C(cos(a) * 8, -11, sin(a) * 8, 3.4, 4, light(rk, 0.12)) Emit(C(cos(a) * 8, -11.6, sin(a) * 8, 2.4, 0.7, p.b, NE), "fire", p.b, 14, 1.6).EmissionDirection = Enum.NormalId.Left end
	elseif kind == "gear" then
		C(0, -8, 0, 20, 2.4, rk) Anim(0, -10.4, 0, "spin", V(0, 1, 0), 0.4, 1, function() gear(15, 2, p.a, 12) end) Anim(0, -13, 0, "spin", V(0, 1, 0), -0.7, 1, function() gear(8.6, 2, p.b, 10) end) C(0, -16, 0, 3, 3, rk)
	else
		-- кам'яний низ острова
		for i, t in ipairs({ { -8.4, 23, 3 }, { -11, 17.6, 2.8 }, { -13.8, 12, 3 }, { -16.8, 7, 3.2 }, { -20, 3, 3.4 } }) do C(R(-0.6, 0.6), t[1], R(-0.6, 0.6), t[2], t[3], i % 2 == 0 and rk or dark(rk, 0.1)) end
		for i = 0, 8 do local a = i * 0.698 + R(-0.2, 0.2) local r = R(7, 10.4) local h = R(3, 6.6) B(cos(a) * r, -7.4 - h, sin(a) * r, R(3, 4.6), h, R(3, 4.6), i % 2 == 0 and light(rk, 0.08) or rk, SP, { R(-10, 10), R(0, 90), R(-10, 10) }) end
		if kind == "ice" or kind == "crystal" then for i = 0, 6 do local a = i * 0.9 Crystal(cos(a) * 6.4, -9, sin(a) * 6.4, 1.6, -R(5, 8), p.a, 0, kind == "ice" and IC or NE) end
		elseif kind == "lava" then for i = 0, 6 do local a = i * 0.9 B(cos(a) * 9.6, -9.4, sin(a) * 9.6, 0.9, 4, 0.9, p.a, NE) C(cos(a) * 5, -14.5, sin(a) * 5, 0.8, 4, p.b, NE) end
		elseif kind == "root" then for i = 0, 7 do local a = i * 0.785 Line(V(cos(a) * 10, -6, sin(a) * 10), V(cos(a + 0.5) * 7, -13 - R(0, 4), sin(a + 0.5) * 7), 0.7, dark(p.trunk, 0.1)) end
		elseif kind == "coral" then for i = 0, 5 do local a = i * 1.05 C(cos(a) * 9, -10.5, sin(a) * 9, 2.2, 3.4, i % 2 == 0 and p.a or p.b) S(cos(a) * 9, -10.8, sin(a) * 9, 2.4, light(i % 2 == 0 and p.a or p.b, 0.2)) end
		elseif kind == "candy" then for i = 0, 9 do local a = i * 0.628 local h = R(2, 5) C(cos(a) * 12.6, -2 - h, sin(a) * 12.6, 3, h + 0.5, WHITE) S(cos(a) * 12.6, -2 - h, sin(a) * 12.6, 3, WHITE) end
		else for i = 0, 5 do local a = i * 1.05 + 0.4 Line(V(cos(a) * 12.8, -2, sin(a) * 12.8), V(cos(a) * 12.4, -6 - R(1, 4), sin(a) * 12.4), 0.5, p.leaf) end end
	end
end

---------------------------------------------------------------- 10 СВІТІВ: кожен міняє кольори та додає своє
local function ringOf(n, r, fn, off) for i = 0, n - 1 do local a = i * 2 * pi / n + (off or 0) fn(cos(a) * r, sin(a) * r, a, i) end end
local V2 = {}
V2.classic = { tint = function() end, add = function() end }
V2.bloom = {
	tint = function() p.top = mix(p.top, H"a8f07a", 0.45) p.leaf = H"ff9fd0" p.leaf2 = H"ffd0ea" p.a = mix(p.a, H"ff6bb5", 0.35) end,
	add = function(y, r1, r2)
		ringOf(9, r2 + 0.3, function(x, z, a) At(x, 0, z, a * 60, 1.1, Prop.flowerbush) end)
		Ring(0, 5.6, -r2 + 1, 5.6, 0.9, H"5fbf5a", SP, 14, "z", nil, -0.02, 0.52) for i = 0, 12 do local a = i / 12 * pi S(cos(a) * 5.6, 5.6 + sin(a) * 5.6, -r2 + 0.5, 1.3, i % 2 == 0 and H"ff8ac6" or H"fff3fa") end
		Emit(E(0, 14, 0, 22, 0.4, 22, H"ffd0ea").Transparency == 0 and cur:GetChildren()[#cur:GetChildren()], "fall", H"ffc4e6", 24, 1.2) cur:GetChildren()[#cur:GetChildren()].Transparency = 1
	end }
V2.autumn = {
	tint = function() p.top = mix(p.top, H"e09a35", 0.7) p.leaf = H"ff8a2e" p.leaf2 = H"ffc13c" p.side = mix(p.side, H"8a5230", 0.4) end,
	add = function(y, r1, r2)
		ringOf(6, r2 - 0.6, function(x, z, a) At(x, 0, z, a * 60, 1.35, Prop.maple) end, 0.5) ringOf(6, r2 - 0.4, function(x, z, a, i) At(x, 0, z, a * 60, 1, i % 2 == 0 and Prop.pumpkin or function() E(0, 0, 0, 2.6, 1.1, 2.4, H"ff9a3c") E(0.6, 0.1, 0.4, 1.4, 0.9, 1.4, H"e0552e") end) end, 1)
		local e = E(0, 14, 0, 22, 0.4, 22, WHITE) e.Transparency = 1 Emit(e, "fall", H"ffa03c", 20, 1.4)
	end }
V2.flood = {
	tint = function() p.top = mix(p.top, H"3fc6a0", 0.35) p.side = mix(p.side, H"3a7f9b", 0.4) end,
	add = function(y, r1, r2)
		ringOf(6, r2 + 0.6, function(x, z, a) raw(V(4.6, 0.4, 5), CF(x * 0.94, 0.12, z * 0.94) * ANG(0, -a, 0), p.liquid, GL).Transparency = 0.15 for k = -1, 1 do local w = raw(V(0.6, 15 - abs(k) * 3, 1.5), CF(x * 1.09, -7 + abs(k) * 1.5, z * 1.09) * ANG(0, -a, 0) * CF(0, 0, k * 1.5), k == 0 and light(p.liquid, 0.4) or p.liquid, GL) w.Transparency = 0.25 w.CanCollide = false if k == 0 then Emit(w, "spark", WHITE, 8, 1) end end end)
		ringOf(8, r2 - 1.2, function(x, z, a) At(x, 0.3, z, a * 50, 1.1, Prop.lily) end, 0.3)
		At(r2 * 0.8, 0.4, -r2 * 0.6, 35, 1, function() B(0, 0, 0, 1.6, 0.6, 3.4, H"a5703f") W(0, 0, -2.1, 1.6, 0.7, 1, H"a5703f") Line(V(0, 0.6, 0), V(0, 4, 0), 0.2, H"6b4430") W(0, 1.2, -0.9, 0.12, 2.6, 1.6, WHITE) end)
	end }
V2.lantern = {
	tint = function() p.top = mix(dark(p.top, 0.45), H"2b3a6b", 0.35) p.side = dark(p.side, 0.4) p.rock = dark(p.rock, 0.4) p.leaf = mix(dark(p.leaf, 0.4), H"2b3a8a", 0.3) p.leaf2 = mix(p.leaf2, H"8a6bff", 0.4) end,
	add = function(y, r1, r2)
		local last ringOf(8, r2, function(x, z, a, i) C(x, 0, z, 0.5, 6.4, H"4a3440") S(x, 6.6, z, 0.8, H"ffd24a") local n = V(cos(a + pi / 4) * r2, 6.2, sin(a + pi / 4) * r2) local s = V(x, 6.2, z) local m = (s + n) / 2 - V(0, 1.3, 0) Line(s, m, 0.12, H"2b2030") Line(m, n, 0.12, H"2b2030") local c = ({ H"ff7a3c", H"ffd24a", H"ff5a7a" })[i % 3 + 1] C(m.X, m.Y - 1.7, m.Z, 1.4, 1.5, c, NE) C(m.X, m.Y - 0.3, m.Z, 0.8, 0.25, H"2b2030") if i % 4 == 0 then Lamp(S(m.X, m.Y - 1, m.Z, 0.4, c, NE), H"ffb06b", 18, 1.6) end end)
		for i = 0, 8 do Anim(R(-14, 14), R(12, 22), R(-14, 14), "bob", nil, R(0.4, 0.8), 1.6, function() C(0, -1, 0, 1.5, 1.8, i % 2 == 0 and H"ffc46b" or H"ff8a5c", NE) C(0, 0.8, 0, 1.1, 0.3, H"ffe9b0", NE) end) end
	end }
V2.ancient = {
	tint = function() p.top = mix(p.top, H"7a8f5c", 0.55) p.side = mix(p.side, H"8f8a78", 0.5) p.rock = mix(p.rock, H"8f8a78", 0.5) p.leaf = H"5f8f4a" end,
	add = function(y, r1, r2)
		ringOf(8, r2 - 0.2, function(x, z, a) At(x, 0, z, a * 60, 1.35, Prop.broken) end)
		ringOf(2, r2 - 0.4, function(x, z, a) At(x, 0, z, -a * 57.3 + 90, 1, function() Ring(0, 4.6, 0, 3.4, 1.3, H"cfc8b2", SP, 12, "z", H"b8b19a", -0.02, 0.52) for _, s in ipairs({ -1, 1 }) do B(s * 3.4, 0, 0, 1.6, 4.8, 1.6, H"cfc8b2") Line(V(s * 2.4, 7.4, -0.8), V(s * 2.6, 4, -0.9), 0.35, p.leaf) end B(0, 7.6, -0.75, 1, 1, 0.3, H"57ffb0", NE) end) end, pi / 8)
		ringOf(5, r2 - 2.6, function(x, z, a) B(x, -0.1, z, 2.6, 0.3, 2.2, H"cfc8b2", SP, { 0, a * 70, 0 }) end, 0.4)
	end }
V2.crystal = {
	tint = function() p.top = mix(p.top, H"9ff5ff", 0.6) p.side = mix(p.side, H"6a7dff", 0.5) p.rock = mix(p.rock, H"5a5ce0", 0.6) p.leaf = H"7dffe6" p.leaf2 = H"d9b0ff" p.under = "crystal" p.topMat = GL end,
	add = function(y, r1, r2)
		ringOf(9, r2 + 0.6, function(x, z, a, i) Crystal(x, -1, z, 2, R(5, 9), ({ H"7df0ff", H"c78aff", H"ff9af0" })[i % 3 + 1], 16) Crystal(x * 0.9, -0.5, z * 0.9 + 1, 1.1, R(2.4, 4), H"dffaff", 24) end)
		Anim(0, 9, 0, "spin", V(0, 1, 0), 0.35, 1, function() ringOf(8, r2 + 5, function(x, z, a, i) Crystal(x, sin(i * 2) * 3, z, 1.2, 3, i % 2 == 0 and H"7df0ff" or H"e0a8ff", 0) end) end) local e = S(0, 4, 0, 0.3, WHITE, NE) Lamp(e, H"9ff5ff", 26, 1.2) Emit(e, "spark", H"dffaff", 16, 1.4).Speed = NumberRange.new(8, 16)
	end }
V2.sky = {
	tint = function() p.top = mix(p.top, WHITE, 0.6) p.side = mix(p.side, H"ffe9b8", 0.65) p.rock = mix(p.rock, WHITE, 0.6) p.leaf = mix(p.leaf, WHITE, 0.5) p.leaf2 = H"fff6d0" end,
	add = function(y, r1, r2)
		ringOf(11, r2 + 2.2, function(x, z, a, i) E(x, -2.4 + sin(i * 2) * 0.8, z, R(7, 10), R(4, 6), R(7, 10), i % 2 == 0 and WHITE or H"eaf4ff").CanCollide = false end) ringOf(7, 9, function(x, z, a, i) E(x, -10, z, R(8, 12), R(5, 7), R(8, 12), H"f3f9ff").CanCollide = false end)
		Anim(0, 27, 0, "spin", V(0, 1, 0), 0.4, 1, function() Ring(0, 0, 0, 8, 0.7, H"ffe07a", NE, 26) Ring(0, 0, 0, 9.4, 0.3, H"fff6d0", NE, 28) end) ringOf(6, r2 - 0.6, function(x, z) C(x, 0, z, 1.5, 0.5, H"ffd24a", ME) C(x, 0.5, z, 1, 6, WHITE) C(x, 6.5, z, 1.5, 0.5, H"ffd24a", ME) S(x, 7.8, z, 1.3, H"fff3b0", NE) end)
	end }
V2.lava = {
	tint = function() p.top = mix(p.top, H"3a2a30", 0.75) p.side = H"33272d" p.rock = H"241a20" p.liquid = H"ff6a1a" p.liquidMat = NE p.leaf = H"ff7a2e" p.leaf2 = H"ffb02e" p.under = "lava" end,
	add = function(y, r1, r2)
		ringOf(7, 11, function(x, z, a, i) for j = 0, 3 do local r = 8.6 + j * 1.7 raw(V(0.6 + (j % 2) * 0.35, 0.3, 1.9), CF(cos(a + sin(j * 2) * 0.08) * r, 0.02, sin(a + sin(j * 2) * 0.08) * r) * ANG(0, -a + pi / 2 + sin(j * 3) * 0.4, 0), j % 2 == 0 and H"ff5a1f" or H"ffb02e", NE) end local f = raw(V(2, 11, 0.6), CF(cos(a) * (r2 + 1.6), -5.4, sin(a) * (r2 + 1.6)) * ANG(0, -a + pi / 2, 0), i % 2 == 0 and H"ff5a1f" or H"ff8a24", NE) if i % 2 == 0 then Emit(f, "fire", nil, 8, 1) end end)
		ringOf(6, r2, function(x, z) At(x, 0, z, 0, 1.5, Prop.firecrystal) end, 0.45) Lamp(S(0, 2, 0, 0.3, H"ff7a2e", NE), H"ff6a1a", 28, 1.8)
	end }
V2.royal = {
	tint = function() p.side = H"e0b040" p.rock = H"b5223c" p.a = mix(p.a, H"ffd024", 0.5) p.sideMat = ME end,
	add = function(y, r1, r2)
		Ring(0, 0.1, 0, r2 + 1.1, 0.9, H"ffd024", ME, 34) for i = 0, 7 do B(0, 0.02 + y * 0, -r2 - 0.4 + i * 1.1, 3.4, 0.14, 1.12, H"d92b45") end
		ringOf(6, r2 - 0.2, function(x, z, a) At(x, 0, z, -a * 57.3 - 90, 1, function() C(0, 0, 0, 1.6, 0.6, H"ffd024", ME) C(0, 0.6, 0, 0.4, 8.6, H"ffd024", ME) B(0, 8.6, 0, 3, 0.3, 0.3, H"ffd024", ME) B(0, 4, 0, 2.5, 4.6, 0.16, H"d92b45") W(-0.62, 2.9, 0, 0.16, 1.1, 1.25, H"d92b45", SP, { 0, 90, 180 }) W(0.62, 2.9, 0, 0.16, 1.1, 1.25, H"d92b45", SP, { 0, -90, 180 }) B(0, 5.6, -0.12, 1, 1, 0.1, H"ffd024", SP, { 0, 0, 45 }) S(0, 9.7, 0, 1, H"ffd024", ME) end) end, pi / 6)
		Anim(0, 28, 0, "bob", nil, 0.8, 1, function() Anim(0, 0, 0, "spin", V(0, 1, 0), 0.7, 1, function() local g = H"ffd024" Ring(0, 0, 0, 4, 1.3, g, ME, 18) ringOf(6, 4, function(x, z, a, i) B(x, 0.4, z, 1.3, 3, 1.3, g, ME, { 0, -a * 57.3, 0 }) B(x, 3.2, z, 0.8, 1.2, 0.8, g, ME, { 0, -a * 57.3 + 45, 0 }) S(x, 4.9, z, 1.1, ({ H"ff3b5c", H"3ad0ff", H"57e36a" })[i % 3 + 1], NE) end) local s = S(0, 1, 0, 0.6, H"ffe96b", NE) Lamp(s, H"ffe08a", 32, 1.6) Emit(s, "spark", H"ffe96b", 26, 1.8).Speed = NumberRange.new(6, 12) end) end)
	end }

---------------------------------------------------------------- МУТАЦІЇ (перефарбовують увесь острів)
local function mutate(model, mut, root)
	local def = Config.Mutations[mut]
	if not def then return end
	local parts = {}
	for _, o in ipairs(model:GetDescendants()) do if o:IsA("BasePart") and o ~= root then table.insert(parts, o) end end
	for i, o in ipairs(parts) do
		local h, s, v = o.Color:ToHSV()
		local lum = 0.35 + v * 0.65
		if mut == "golden" then o.Color = H"8a5a00":Lerp(H"ffe45c", lum) if o.Material == SP then o.Material = ME end
		elseif mut == "frozen" then o.Color = o.Color:Lerp(H"2f6fd0":Lerp(H"e6fbff", lum), 0.78) if o.Material == SP then o.Material = IC end
		elseif mut == "burning" then o.Color = (o.Material == NE) and H"ffc13c" or H"1f0d10":Lerp(H"ff5a24", lum * lum) if i % 7 == 0 and o.Material == SP then o.Material = NE o.Color = H"ff7a1f" end
		elseif mut == "thunder" then o.Color = H"17132e":Lerp(H"7a62d8", lum * lum) if o.Material == NE or i % 8 == 0 then o.Material = NE o.Color = i % 2 == 0 and H"ffe96b" or H"c9a8ff" end
		elseif mut == "rainbow" then local y = root.CFrame:PointToObjectSpace(o.CFrame.Position) o.Color = Color3.fromHSV(((y.Y / K + y.X / K * 0.5) / 34) % 1, 0.55 + s * 0.15, 0.6 + lum * 0.4)
		elseif mut == "galaxy" then o.Color = H"0f0a2b":Lerp(i % 3 == 0 and H"ff6bea" or H"6b5cff", lum * lum * 0.9) if o.Material == NE or i % 9 == 0 then o.Material = NE o.Color = i % 2 == 0 and H"5cf2ff" or H"ff9af0" end end
	end
	local e = Instance.new("ParticleEmitter")
	e.Name = "MutationAura"
	e.Texture = (mut == "burning") and TEX.fire or TEX.spark
	e.Color = mut == "rainbow" and ColorSequence.new({ ColorSequenceKeypoint.new(0, H"ff5c7a"), ColorSequenceKeypoint.new(0.5, H"6bff9a"), ColorSequenceKeypoint.new(1, H"6b9aff") }) or seq(def.color)
	e.Size, e.Rate, e.Lifetime = nseq(0, 1.1 * K, 0), 34, NumberRange.new(1.5, 3)
	e.Speed, e.SpreadAngle, e.LightEmission = NumberRange.new(4, 12), Vector2.new(180, 180), 1
	e.Parent = root
end

---------------------------------------------------------------- ГОЛОВНЕ: побудувати острів
Builder.Scale = 1.9 -- острів виходить ~60 студів завширшки
local leafByZone = { H"4fbf45", H"5fb04a", H"2f9e45", H"2fbf8a", H"3f8f6a", H"6fbf5a", H"ff7a2e", H"ff8ad0", H"5f7a3a", H"20e5ff", H"7aa04a", H"5ce0d0", H"57e36a", H"5fd6a0", H"8fcf6a", H"8a5cff" }

local function begin(scale, seed)
	local model = Instance.new("Model")
	cur, T, K, rng, solid = model, CF(), scale, Random.new(seed or 1), true
	return model
end
local function rootPart(model)
	local r = Instance.new("Part")
	r.Name, r.Size, r.Transparency, r.Anchored = "Root", V(1, 1, 1), 1, true
	r.CanCollide, r.CanQuery, r.CanTouch, r.CastShadow = false, false, false, false
	r.CFrame = CF()
	r.Parent = model
	model.PrimaryPart = r
	return r
end

-- themeId = "z1r3", variant = 1..10, mut = nil або назва мутації, scale = масштаб
function Builder.Island(themeId, variant, mut, scale, lite)
	local th = Config.Themes[themeId]
	local z = Config.Zones[th.look]
	local va = Config.Variants[variant or 1]
	local model = begin(scale or Builder.Scale, th.order * 97 + (variant or 1) * 13)
	model.Name = "Island"
	local root = rootPart(model)
	p = { top = z.top, side = z.side, rock = z.rock, a = z.accent, b = z.accent2, liquid = z.liquid, liquidMat = th.look == 7 and NE or nil,
		leaf = leafByZone[th.look], leaf2 = H"ff9fcf", trunk = th.look == 5 and H"6b4f45" or H"8a5a3a", under = z.under }
	local vk = V2[va.key]
	vk.tint()
	local y, r1, r2 = shapeBase(th.shape)
	if p.topMat then for _, o in ipairs(model:GetChildren()) do if o:IsA("Part") and o.Color == p.top then o.Material = p.topMat o.Reflectance = 0.08 end end end
	underside(p.under)
	At(0, y, 0, 0, 0.98, L[th.landmark])
	vk.add(y, r1, r2)
	if not lite then
		-- декор навколо, без накладання
		local spots = {}
		for name, count in string.gmatch(z.props, "(%w+):(%d+)") do
			for _ = 1, math.ceil(tonumber(count) * (variant == 1 and 1 or 0.6)) do
				for _ = 1, 6 do
					local a, r = R(0, 2 * pi), R(r1, r2)
					local x, zz = cos(a) * r, sin(a) * r
					local ok = not (zz < 0 and abs(x) < 2.4)
					for _, s in ipairs(spots) do if (s.X - x) ^ 2 + (s.Y - zz) ^ 2 < 3.2 then ok = false break end end
					if ok then
						table.insert(spots, Vector2.new(x, zz))
						At(x, 0, zz, R(0, 360), R(0.85, 1.25), Prop[name])
						break
					end
				end
			end
		end
		-- маленькі супутники, що літають поруч
		for i = 0, 2 do
			local a = i * 2.09 + R(0, 1)
			Anim(cos(a) * 19.5, R(-7, 3), sin(a) * 19.5, "bob", nil, R(0.4, 0.8), 1.4, function()
				local s = R(3, 5)
				C(0, 0, 0, s, 0.8, p.top) C(0, -1.4, 0, s * 0.8, 1.5, p.side) C(0, -2.8, 0, s * 0.45, 1.6, p.rock)
				if i > 0 then local first = string.match(z.props, "%w+") At(0, 0.8, 0, i * 80, 0.6, Prop[first]) end
			end)
		end
	end
	if mut then mutate(model, mut, root) end
	model:SetAttribute("Theme", themeId)
	model:SetAttribute("Variant", variant or 1)
	return model
end

---------------------------------------------------------------- ЯКОРІ
function Builder.Anchor(index, scale)
	local d = Config.Anchors[index]
	local model = begin(scale or 1, index)
	model.Name = "Anchor"
	local root = rootPart(model)
	solid = false
	local a, b, g, st = d.a, d.b, d.glow, d.style
	local mat = (st == "crystal" and IC) or ((st == "tech" or st == "galaxy" or st == "eternity") and SP) or (st == "candy" and SP) or (index == 2 and WO) or ME
	if st == "heart" or st == "bone" or st == "trident" then mat = SP end
	-- центр моделі = середина якоря, вістря дивиться вниз
	Ring(0, 5.4, 0, 1.1, 0.42, b, mat, 12, "z")
	C(0, -4.6, 0, 0.95, 9, a, mat)
	for i = 0, 3 do C(0, -3 + i * 1.9, 0, 1.15, 0.35, i % 2 == 0 and b or g, i % 2 == 0 and mat or NE) end
	B(0, 3, 0, 5, 0.75, 0.75, b, mat) S(-2.6, 3.37, 0, 1.1, g, NE) S(2.6, 3.37, 0, 1.1, g, NE)
	local function arms(n, r, th, tipLen)
		for i = 0, n do local t = i / n local an = -pi / 2 + (t - 0.5) * 2.5 S(cos(an) * r, -1.6 + sin(an) * r, 0, th * (1 - abs(t - 0.5) * 0.7), (i % 2 == 0) and a or b, mat) end
		for _, s in ipairs({ -1, 1 }) do local an = -pi / 2 + s * 1.25 raw(V(1.9, tipLen, 0.8), CF(cos(an) * r, -1.6 + sin(an) * r + tipLen * 0.3, 0) * ANG(0, 0, s * -0.35), a, mat) raw(V(1.1, tipLen * 0.6, 0.6), CF(cos(an) * r + s * 0.2, -1.6 + sin(an) * r + tipLen * 0.75, 0) * ANG(0, 0, s * -0.35) * ANG(0, 0, pi / 4), g, NE) end
		Cone(0, -1.6 - r - 0.7, 0, 1.5, -1.5, g, NE, 3)
	end
	if st == "classic" then arms(10, 3.6, 1.2, 1.6)
	elseif st == "bone" then arms(8, 3.6, 1.35, 1.6) S(0, 3.4, -0.5, 1.9, a) S(-0.45, 3.5, -1.3, 0.55, H"2b1f1c") S(0.45, 3.5, -1.3, 0.55, H"2b1f1c") for i = 0, 3 do B(0, -2 + i, 0, 2.6 - i * 0.4, 0.35, 0.4, a) end
	elseif st == "trident" then arms(10, 3.8, 1.2, 2.4) for i = -1, 1 do Cone(i * 1.7, -5.6 - (i == 0 and 1 or 0), 0, 0.9, -2.2, g, NE, 4) end for i = 0, 5 do S(cos(i) * 0.7, -3 + i * 1.1, sin(i) * 0.7, 0.6, i % 2 == 0 and a or H"ffd36b") end
	elseif st == "crystal" then arms(8, 3.8, 1.3, 2.6) for i = 0, 5 do local an = -pi / 2 + (i / 5 - 0.5) * 2.4 At(cos(an) * 4, -1.6 + sin(an) * 4, 0, i * 40, 1, function() Crystal(0, 0, 0, 0.7, i % 2 == 0 and 2.4 or 1.6, g, 30, IC) end) end
	elseif st == "heart" then arms(10, 3.7, 1.25, 1.8) for _, s in ipairs({ -1, 1 }) do S(s * 0.75, 3.9, -0.4, 1.8, H"ff5fa0") end raw(V(1.65, 1.65, 1.4), CF(0, 3.3, -0.4) * ANG(0, 0, pi / 4), H"ff5fa0") for i = 0, 5 do local an = -pi / 2 + (i / 5 - 0.5) * 2.2 for k = 0, 4 do S(cos(an) * 3.8 + cos(k * 1.257) * 0.45, -1.6 + sin(an) * 3.8 + sin(k * 1.257) * 0.45, -0.7, 0.5, g) end end
	elseif st == "claw" then arms(10, 3.9, 1.5, 2.8) for i = 0, 6 do local an = -pi / 2 + (i / 6 - 0.5) * 2.3 raw(V(0.6, 1.8, 0.6), CF(cos(an) * 4.7, -1.6 + sin(an) * 4.7, 0) * ANG(0, 0, an + pi / 2), i % 2 == 0 and g or b, i % 2 == 0 and NE or mat) end for _, s in ipairs({ -1, 1 }) do Line(V(s * 0.5, -3, -0.5), V(s * 0.3, 2.4, -0.5), 0.25, g, NE) end
	elseif st == "candy" then for i = 0, 10 do local an = -pi / 2 + (i / 10 - 0.5) * 2.5 S(cos(an) * 3.7, -1.6 + sin(an) * 3.7, 0, 1.5, i % 2 == 0 and a or WHITE) end for i = 0, 8 do C(0, -4.6 + i, 0, 1.05, 0.5, i % 2 == 0 and WHITE or a) end for _, s in ipairs({ -1, 1 }) do C(s * 3.6, -1.7, 0, 2.4, 0.7, g, SP, { 90, 0, 0 }) C(s * 3.6, -1.775, 0, 1.4, 0.85, WHITE, SP, { 90, 0, 0 }) C(s * 3.6, -1.825, 0, 0.7, 0.95, a, SP, { 90, 0, 0 }) end
	elseif st == "tech" then for i = 0, 8 do local an = -pi / 2 + (i / 8 - 0.5) * 2.5 raw(V(1.5, 1.2, 1.2), CF(cos(an) * 3.8, -1.6 + sin(an) * 3.8, 0) * ANG(0, 0, an + pi / 2), b) raw(V(1.2, 0.3, 1.3), CF(cos(an) * 3.8, -1.6 + sin(an) * 3.8, 0) * ANG(0, 0, an + pi / 2), i % 2 == 0 and a or g, NE) end for _, s in ipairs({ -1, 1 }) do raw(V(1.2, 3, 0.7), CF(s * 3.8, -1.2, 0) * ANG(0, 0, s * -0.3), a, NE) end B(0, -4, -0.5, 0.4, 7.6, 0.2, g, NE)
	elseif st == "gear" then arms(10, 3.8, 1.3, 2) Anim(0, 0.6, -0.7, "spin", V(0, 1, 0), 2, 1, function() gear(2.8, 0.5, a, 10) end, { 90, 0, 0 }) for _, s in ipairs({ -1, 1 }) do Anim(s * 2.7, -4.2, -0.8, "spin", V(0, 1, 0), s * -3, 1, function() gear(1.9, 0.45, g, 8) end, { 90, 0, 0 }) end
	elseif st == "wings" then arms(10, 3.8, 1.25, 2.4) for _, s in ipairs({ -1, 1 }) do Anim(s * 0.5, 1.4, 0.4, "sway", V(0, 0, s), 5, 0.22, function() for i = 0, 5 do raw(V(0.8, 3.8 - i * 0.35, 0.3), ANG(0, 0, s * -(0.7 + i * 0.24)) * CF(0, 2.2, 0), i % 2 == 0 and WHITE or H"fff3c9") end end) end Ring(0, 7.6, 0, 1.5, 0.3, H"ffe96b", NE, 14)
	elseif st == "galaxy" then for i = 0, 12 do local t = i / 12 local an = -pi / 2 + (t - 0.5) * 2.7 S(cos(an) * 4, -1.6 + sin(an) * 4, 0, 1.6 - abs(t - 0.5) * 1.2, ({ a, H"ff6bea", g })[i % 3 + 1], i % 2 == 0 and NE or SP) end Anim(0, 0, 0, "spin", V(0, 1, 0), 2, 1, function() Ring(0, 0, 0, 2.6, 0.2, g, NE, 16, nil, H"ff6bea") for i = 0, 3 do S(cos(i * 1.57) * 2.6, 0, sin(i * 1.57) * 2.6, 0.6, WHITE, NE) end end, { 24, 0, 12 })
	else for i = 0, 14 do local t = i / 14 local an = -pi / 2 + (t - 0.5) * 2.8 S(cos(an) * 4.2, -1.6 + sin(an) * 4.2, 0, 1.8 - abs(t - 0.5) * 1.3, Color3.fromHSV(t, 0.55, 1), NE) end for _, s in ipairs({ -1, 1 }) do for i = 0, 4 do raw(V(0.7, 3.4 - i * 0.3, 0.3), CF(s * 0.6, 1.6, 0.4) * ANG(0, 0, s * -(0.8 + i * 0.26)) * CF(0, 2, 0), Color3.fromHSV(i / 5, 0.35, 1), NE) end end for k = 0, 1 do Anim(0, 0, 0, "spin", V(0, 1, 0), 2 - k * 4, 1, function() Ring(0, 0, 0, 3 + k * 0.6, 0.22, k == 0 and a or b, NE, 18) end, { 30 - k * 60, 0, 10 }) end end
	if index >= 5 then local e = Emit(root, st == "claw" and "fire" or "spark", g, 16, 0.9) e.Name = "Glow" Lamp(root, g, 14, 1.4) end
	solid = true
	return model
end

---------------------------------------------------------------- ТЕКСТ НАД ПРЕДМЕТОМ
function Builder.Label(parent, text, color, offset, size)
	local bg = Instance.new("BillboardGui")
	bg.Name, bg.Size, bg.StudsOffset = "Label", UDim2.fromScale((size or 1) * 14, (size or 1) * 3.4), offset or V(0, 6, 0)
	bg.MaxDistance, bg.LightInfluence = 260, 0
	local t = Instance.new("TextLabel")
	t.Name, t.Size, t.BackgroundTransparency, t.Text = "Text", UDim2.fromScale(1, 1), 1, text
	t.Font, t.TextScaled, t.TextColor3 = Enum.Font.GothamBlack, true, color or WHITE
	local s = Instance.new("UIStroke")
	s.Thickness, s.Color = 3, H"1b1b2f"
	s.Parent = t
	t.Parent = bg
	bg.Parent = parent
	return bg
end

---------------------------------------------------------------- БАЗА ГРАВЦЯ
-- повертає модель і таблицю точок { spawn, stations = {..} }
function Builder.Home()
	local model = begin(1, 7)
	model.Name = "Home"
	local root = rootPart(model)
	p = { top = H"74dd52", side = H"9a6238", rock = H"8790a8", a = H"ff5f7a", b = H"ffd24a", liquid = H"49c4ff", leaf = H"4fbf45", leaf2 = H"ff9fcf", trunk = H"8a5a3a" }
	local R0 = Config.HomeRadius
	-- земля
	C(0, -3, 0, R0 * 2 - 6, 3, p.top) for i = 0, 17 do local a = i * 0.349 C(cos(a) * (R0 - 8), -3.02, sin(a) * (R0 - 8), 19 + (i % 3) * 1.6, 3, i % 2 == 0 and p.top or light(p.top, 0.07)) C(cos(a) * (R0 - 10), -9, sin(a) * (R0 - 10), 15 + (i % 3) * 2, 6.1, i % 2 == 0 and p.side or dark(p.side, 0.08)) end
	C(0, -11, 0, R0 * 1.8, 8, p.side) for i, t in ipairs({ { -18, 1.6, 7.5 }, { -26, 1.25, 8.5 }, { -36, 0.85, 10.5 }, { -48, 0.45, 12.5 } }) do C(R(-2, 2), t[1], R(-2, 2), R0 * t[2], t[3], i % 2 == 0 and p.rock or dark(p.rock, 0.12)) end
	for i = 0, 11 do local a = i * 0.5236 local h = R(9, 20) B(cos(a) * 31, -12 - h, sin(a) * 31, R(10, 15), h, R(10, 15), i % 2 == 0 and p.rock or light(p.rock, 0.1), SP, { R(-8, 8), R(0, 90), R(-8, 8) }) end
	-- площа з якорем на плитці
	C(0, -0.1, 0, 40, 0.4, H"d9cfb8") C(0, 0, 0, 36, 0.42, H"f0e6cf") C(0, 0.1, 0, 15, 0.44, H"6fc3e0") for i = 0, 11 do local a = i * 0.5236 raw(V(0.9, 0.2, 9), CF(cos(a) * 13, 0.42, sin(a) * 13) * ANG(0, -a + pi / 2, 0), H"d9cfb8") end
	Ring(0, 0.62, 3.4, 1.5, 0.5, WHITE, SP, 12) B(0, 0.5, -1, 0.9, 0.25, 8, WHITE) B(0, 0.5, 0.8, 5, 0.25, 0.9, WHITE) for i = 0, 8 do local a = pi + i * pi / 8 raw(V(0.9, 0.25, 2), CF(cos(a) * 4.4, 0.62, -1.4 + sin(a) * 3.4) * ANG(0, -a, 0), WHITE) end
	-- причал для кидка (дивиться в -Z)
	for i = 0, 13 do B(0, -0.4, -40 - i * 2.05, 14, 0.8, 1.9, i % 2 == 0 and H"c98b4f" or H"b87a42") end for _, s in ipairs({ -1, 1 }) do for i = 0, 3 do C(s * 7.2, -10, -41 - i * 8.4, 1.4, 13, H"7a5230") S(s * 7.2, 3.4, -41 - i * 8.4, 1.8, H"ffd24a") if i < 3 then for k = 0, 3 do local t = (k + 0.5) / 4 S(s * 7.2, 2.6 - sin(t * pi) * 0.9, -41 - i * 8.4 - t * 8.4, 0.55, H"f3e9d2") end end end C(s * 7.2, 0, -66.4, 0.6, 9, H"4a3440") local l = B(s * 7.2, 9, -66.4, 1.8, 2.2, 1.8, H"ffe29a", NE) Lamp(l, H"ffd89a", 26, 1.6) Roof(s * 7.2, 11.2, -66.4, 2.6, 2.6, 1.2, H"4a3440", SP, 3) end
	Ring(0, 0.1, -61, 4.6, 0.6, H"ffd24a", NE, 20) C(0, 0, -61, 8.6, 0.12, H"ff7a3c") At(0, 0.5, -56, 0, 1, function() for i = 0, 2 do for _, s in ipairs({ -1, 1 }) do raw(V(3, 0.14, 0.8), CF(s * 1, -0.05, i * 2.2 + 1) * ANG(0, s * 0.7, 0), WHITE) end end end)
	-- арка на вході до причалу
	for _, s in ipairs({ -1, 1 }) do B(s * 9.4, 0, -37, 3.4, 12, 3.4, H"5f8fd8") B(s * 9.4, 12, -37, 4.2, 1.2, 4.2, H"ffd24a") Anim(s * 9.4, 16, -37, "spin", V(0, 1, 0), 1, 1, function() Crystal(0, -1.8, 0, 1.6, 4, H"7df0ff") end) end B(0, 12.4, -37, 16, 3.6, 2, H"3f6fc0") B(0, 11.9, -37, 17, 0.6, 2.4, H"ffd24a") B(0, 16, -37, 17, 0.6, 2.4, H"ffd24a")
	-- доріжки до мостів і станцій
	for _, s in ipairs({ -1, 1 }) do for i = 0, 8 do B(s * (21 + i * 2.9), -0.1, 0, 2.5, 0.35, 8 + (i % 2), H"d9cfb8") end end for i = 0, 8 do B(0, -0.1, -20.4 - i * 2.2, 8 + (i % 2), 0.35, 1.9, H"d9cfb8") end
	-- станції
	local stations = {}
	local function station(name, x, zz, color, fn)
		local ry = math.deg(math.atan2(x, zz))
		At(x, 0, zz, ry, 1, function()
			C(0, -0.1, 0, 15, 0.6, light(color, 0.35)) C(0, 0, 0, 13, 0.62, H"f0e6cf")
			fn()
			local pad = raw(V(9, 0.3, 4), CF(0, 0.7, -5.4), color, NE) pad.Name = "Station_" .. name pad.Transparency = 0.25
			stations[name] = pad
		end)
	end
	local function stall(c1, c2) B(0, 0.5, 1.4, 9, 3, 3, H"a5703f") B(0, 3.5, 1.2, 9.6, 0.5, 3.8, H"d9a05c") for _, s in ipairs({ -1, 1 }) do B(s * 4.4, 0.5, 3.4, 0.7, 9, 0.7, H"7a5230") B(s * 4.4, 0.5, -0.4, 0.7, 7.6, 0.7, H"7a5230") end for i = 0, 6 do raw(V(1.5, 0.4, 6.4), CF(-4.5 + i * 1.5, 8.8, 1.2) * ANG(0.25, 0, 0), i % 2 == 0 and c1 or c2) S(-4.5 + i * 1.5, 7.8, -1.9, 1.5, i % 2 == 0 and c1 or c2) end end
	station("Anchors", -27, 20, H"ff7a3c", function() stall(H"ff5a4a", WHITE) for i, id in ipairs({ 1, 6, 8 }) do local d = Config.Anchors[id] At(-3 + (i - 1) * 3, 6.4, 1, 0, 0.42, function() Ring(0, 5.4, 0, 1.1, 0.5, d.b, SP, 8, "z") C(0, -4.6, 0, 1, 9, d.a) B(0, 3, 0, 5, 0.8, 0.8, d.b) for k = 0, 8 do local an = -pi / 2 + (k / 8 - 0.5) * 2.5 S(cos(an) * 3.6, -1.6 + sin(an) * 3.6, 0, 1.3, d.a) end end) end end)
	station("Upgrades", 27, 20, H"57e36a", function() B(0, 0.5, 2, 8, 1.4, 5, H"5b6388") C(0, 1.9, 2, 5.4, 0.6, H"ffd24a", ME) Anim(0, 7, 2, "bob", nil, 1.2, 0.8, function() B(0, -2.6, 0, 2.2, 3, 2.2, H"57e36a", NE) W(-1.25, 0.4, 0, 2.2, 2.6, 2.5, H"8dff9a", NE, { 0, 90, 0 }) W(1.25, 0.4, 0, 2.2, 2.6, 2.5, H"8dff9a", NE, { 0, -90, 0 }) end) for _, s in ipairs({ -1, 1 }) do Anim(s * 3.4, 3.6, 4, "spin", V(0, 1, 0), s * 1.4, 1, function() gear(3.4, 0.7, H"c9d3de", 10) end, { 90, 0, 0 }) end end)
	station("Merge", -17, 33, H"b45cff", function() for i = 0, 2 do C(0, 0.5 + i * 0.6, 2, 11 - i * 2.2, 0.62, i % 2 == 0 and H"4a3a7a" or H"6b58a8") end for i = 0, 2 do local a = i * 2.09 - pi / 2 C(cos(a) * 3.6, 1.6, 2 + sin(a) * 3.6, 1.8, 2, H"8573c9") S(cos(a) * 3.6, 4.4, 2 + sin(a) * 3.6, 1.5, ({ H"ff6bea", H"5cf2ff", H"ffe96b" })[i + 1], NE) end Ring(0, 7.4, 3, 4.6, 0.9, H"8a5cff", NE, 20, "z", H"4a3a7a") Anim(0, 7.4, 3, "spin", V(0, 0, 1), 1.4, 1, function() for i = 0, 2 do for j = 0, 5 do local a, r = i * 2.09 + j * 0.5, 0.6 + j * 0.65 S(cos(a) * r, sin(a) * r, 0, 1.1 - j * 0.1, j % 2 == 0 and H"ff9af0" or H"b98aff", NE) end end end) end)
	station("Rebirth", 17, 33, H"ff5cf4", function() for i = 0, 3 do C(0, 0.5 + i * 0.5, 2, 10 - i * 1.6, 0.52, i % 2 == 0 and WHITE or H"ffe3a8") end for i = 0, 5 do local a = i * 1.047 C(cos(a) * 4.2, 0.5, 2 + sin(a) * 4.2, 0.9, 8, WHITE) S(cos(a) * 4.2, 9, 2 + sin(a) * 4.2, 1.3, H"ffd24a", ME) end Ring(0, 8.8, 2, 4.2, 0.7, H"ffd24a", ME, 18) Anim(0, 6.4, 2, "bob", nil, 1, 0.7, function() local s = S(0, 0, 0, 3.2, H"ff9af0", NE) Emit(s, "spark", H"ffd0ff", 14, 1.4) Lamp(s, H"ff9af0", 20) for _, q in ipairs({ -1, 1 }) do for i = 0, 3 do raw(V(0.6, 3 - i * 0.4, 0.3), CF(q * 1.2, 0, 0.6) * ANG(0, 0, q * -(0.8 + i * 0.32)) * CF(0, 1.8, 0), WHITE) end end end) end)
	station("Index", 0, 38, H"3fa9ff", function() B(0, 0.5, 2.6, 12, 9, 3, H"8a5a3a") for r = 0, 2 do B(0, 1.2 + r * 2.8, 1.4, 11, 2.3, 1.4, H"5a3d28") for i = 0, 8 do B(-4.7 + i * 1.18, 1.3 + r * 2.8, 1, 0.9, 1.5 + ((i * 7 + r) % 3) * 0.3, 1.2, ({ H"ff5f7a", H"4cc9ff", H"57e36a", H"ffd24a", H"b45cff" })[(i + r) % 5 + 1]) end end B(0, 9.5, 2.6, 13, 0.8, 4, H"ffd24a") Anim(0, 13, 2.4, "spin", V(0, 1, 0), 0.8, 1, function() S(0, 0, 0, 4, H"4cc9ff") for i = 0, 5 do S(cos(i * 1.7) * 1.4, sin(i * 2.3) * 1, sin(i * 1.7) * 1.4, 1.5, H"57e36a") end Ring(0, 0, 0, 2.7, 0.25, H"ffd24a", ME, 16, "z") end) end)
	-- природа
	for i = 0, 8 do local a = -2.6 + i * 0.27 local x, zz = cos(a) * 36, sin(a) * 36 if abs(x) > 13 and abs(zz) > 8 then At(x, 0, zz, i * 60, 2.1, i % 3 == 0 and Prop.sakura or Prop.oak) end end for _, q in ipairs({ { 38, 12 }, { -38, 12 }, { 40, -10 }, { -40, -10 } }) do At(q[1], 0, q[2], q[1], 2, Prop.oak) end
	for i = 0, 40 do local a, r = i * 2.4, R(22, 42) local x, zz = cos(a) * r, sin(a) * r if abs(x) > 6 and abs(zz) > 6 then At(x, 0, zz, i * 40, 1.4, ({ Prop.flower, Prop.tuft, Prop.flower, Prop.bush })[i % 4 + 1]) end end
	for _, q in ipairs({ { 19, 9 }, { -19, 9 }, { 19, -9 }, { -19, -9 } }) do At(q[1], 0, q[2], 0, 1.9, Prop.lamp) end
	-- мости та причали до островів
	for _, s in ipairs({ -1, 1 }) do
		for i = 0, 38 do local x = s * (41 + i * 2.9) if abs(x) < 153 then B(x, -0.7, 0, 2.7, 0.7, 9, i % 2 == 0 and H"c98b4f" or H"b87a42") if i % 4 == 0 then for _, q in ipairs({ -1, 1 }) do C(x, -1.6, q * 4.7, 0.7, 5, H"7a5230") S(x, 3.6, q * 4.7, 1, H"ffd24a") end end end end
		for i = 0, 56 do local zz = -158 + i * 5.64 B(s * 152, -0.72, zz, 9, 0.7, 5.4, i % 2 == 0 and H"c98b4f" or H"b87a42") if i % 4 == 0 then for _, q in ipairs({ -1, 1 }) do C(s * 152 + q * 4.7, -1.6, zz, 0.7, 5, H"7a5230") S(s * 152 + q * 4.7, 3.6, zz, 1, H"ffd24a") end end end
	end
	return model, { stations = stations, throwSpot = CF(0, 3.2, -61), spawn = CF(0, 4, -8) }
end

-- причал одного місця для острова: буй, трап, площадка збору
function Builder.Mooring(slot)
	local model = begin(1, slot)
	model.Name = "Mooring"
	rootPart(model)
	local s = Config.Slots[slot]
	local toBoard = math.sign((s.pos.X > 0 and 152 or -152) - s.pos.X)
	for i = 0, 7 do B(toBoard * (24.6 + i * 2.35), -0.62, 0, 2.3, 0.6, 7, i % 2 == 0 and H"d9a05c" or H"c98b4f") end
	local pad = raw(V(4.2, 0.35, 7), CF(toBoard * 44.6, 0.2, 0), H"57e36a", NE)
	pad.Name = "Pad"
	pad.Transparency = 0.2
	local rim = raw(V(4.8, 0.3, 7.8), CF(toBoard * 44.6, 0.08, 0), WHITE)
	rim.Name = "Rim"
	Builder.Label(pad, "", WHITE, V(0, 6, 0), 0.9)
	return model, pad, toBoard
end

---------------------------------------------------------------- ДЛЯ КЛІЄНТА: хмари, декорації зон, ефекти
function Builder.CloudPuff(size, color, transparency)
	local m = begin(1, floor(size * 10))
	solid = false
	local r = rootPart(m)
	for i = 0, 5 do local a = i * 1.05 local e = E(cos(a) * size * 0.42, sin(i * 2.1) * size * 0.06, sin(a) * size * 0.34, size * R(0.55, 0.85), size * R(0.3, 0.46), size * R(0.5, 0.8), i % 2 == 0 and color or light(color, 0.18)) e.Transparency = transparency or 0 e.CastShadow = false e.CanCollide = false end
	local e = E(0, size * 0.1, 0, size * 0.9, size * 0.55, size * 0.8, light(color, 0.3)) e.Transparency = transparency or 0 e.CastShadow = false e.CanCollide = false
	solid = true
	return m
end
-- скеля збоку коридору польоту
function Builder.Pillar(zoneIndex, seed)
	local z = Config.Zones[zoneIndex]
	local m = begin(1, seed)
	solid = false
	rootPart(m)
	p = { top = z.top, side = z.side, rock = z.rock, a = z.accent, b = z.accent2, liquid = z.liquid, leaf = leafByZone[zoneIndex], leaf2 = H"ff9fcf", trunk = H"8a5a3a" }
	local w, h = R(34, 58), R(50, 130)
	for i = 0, 3 do local t = i / 3 B(R(-4, 4), -70 + i * (h + 70) / 4, R(-4, 4), w * (1.15 - t * 0.25), (h + 70) / 4 + 0.5, w * (1.1 - t * 0.2), i % 2 == 0 and z.rock or z.side, SP, { 0, R(-14, 14), 0 }) end
	B(0, h, 0, w * 1.02, 6, w, z.top, SP, { 0, R(-10, 10), 0 }) B(w * 0.3, h * 0.55, -w * 0.4, w * 0.5, 5, w * 0.5, z.top, SP, { 0, 20, 0 })
	for name in string.gmatch(z.props, "(%w+):") do At(R(-w, w) * 0.34, h + 6, R(-w, w) * 0.34, R(0, 360), R(4.5, 7.5), Prop[name]) end
	At(w * 0.3, h * 0.55 + 5, -w * 0.4, 0, 5, Prop[string.match(z.props, "%w+")])
	solid = true
	return m
end
-- небесна арка між зонами
function Builder.Gate(zoneIndex)
	local z = Config.Zones[zoneIndex]
	local m = begin(1, zoneIndex)
	solid = false
	rootPart(m)
	Ring(0, 30, 0, 74, 7, z.rock, SP, 34, "z", light(z.rock, 0.12)) Ring(0, 30, 0, 68, 2.4, z.accent, NE, 34, "z", z.accent2)
	for i = 0, 11 do local a = i * 0.5236 raw(V(6, 14, 6), CF(cos(a) * 80, 30 + sin(a) * 80, 0) * ANG(0, 0, a - pi / 2), i % 2 == 0 and z.accent or z.top, i % 2 == 0 and NE or SP) end
	solid = true
	return m
end
-- кільце для польоту
function Builder.SkyRing(gold)
	local m = begin(1, 1)
	solid = false
	rootPart(m)
	Ring(0, 0, 0, 9, 1.4, gold and H"ffd024" or H"5cf2ff", NE, 18, "z", gold and H"fff3b0" or H"dffaff")
	Anim(0, 0, 0, "spin", V(0, 1, 0), 3, 1, function() for i = 0, 4 do raw(V(1.5, 3, 0.8), ANG(0, 0, i * 1.2566) * CF(0, 1.5, 0), gold and H"ffe96b" or H"9ff1ff", NE) end end)
	solid = true
	return m
end
-- небесний кит, що пливе поміж хмар
function Builder.Whale(color)
	local m = begin(1, 3)
	solid = false
	rootPart(m)
	E(0, 0, 0, 22, 18, 46, color) E(0, -4, -3, 18, 12, 38, H"eaf4ff") for i = 0, 3 do S(0, 1 + i * 0.8, 20 + i * 5, 11 - i * 2.2, color) end
	Anim(0, 4, 36, "sway", V(1, 0, 0), 1.2, 0.3, function() for _, s in ipairs({ -1, 1 }) do E(s * 7, 0, 5, 14, 2, 8, dark(color, 0.1), SP, { 0, s * -25, 0 }) end end)
	for _, s in ipairs({ -1, 1 }) do flap(s * 10, -4, -6, 1.1, 0.35, function() E(s * 8, -1, 3, 18, 1.8, 8, dark(color, 0.1), SP, { 0, s * -25, 0 }) end, s < 0) S(s * 9.4, 1, -14, 2.6, WHITE) S(s * 10.2, 1, -14.6, 1.6, BLACK) end
	for i = 0, 4 do C(R(-4, 4), 8, -8 + i * 6, 5 - i * 0.4, 1.4, H"74dd52") end At(0, 9, 0, 0, 3, function() foliage(2, 3, H"4fbf45") C(0, 0, 0, 0.8, 2, H"8a5a3a") end)
	solid = true
	return m
end

---------------------------------------------------------------- Центральна площа (рейтинг)
function Builder.Hub()
	local m = begin(1, 11)
	m.Name = "Hub"
	rootPart(m)
	p = { top = H"8fe06a", side = H"8a6bb0", rock = H"5f5a8a", a = H"ff5f7a", b = H"ffd24a", liquid = H"49c4ff", leaf = H"ff9fd0", leaf2 = H"ffd0ea", trunk = H"8a5a3a" }
	C(0, -3, 0, 110, 3, p.top) for i = 0, 13 do local a = i * 0.4488 C(cos(a) * 46, -3.02, sin(a) * 46, 26, 3, i % 2 == 0 and p.top or light(p.top, 0.07)) end C(0, -12, 0, 100, 9, p.side) for i, t in ipairs({ { -22, 78, 10 }, { -34, 52, 12 }, { -48, 24, 14 } }) do C(0, t[1], 0, t[2], t[3], i % 2 == 0 and p.rock or dark(p.rock, 0.1)) end
	C(0, -0.1, 0, 64, 0.4, H"d9cfb8") C(0, 0, 0, 58, 0.42, H"f0e6cf") At(0, 0.4, 0, 0, 1.9, L.worldtree)
	for i = 0, 11 do local a = i * 0.5236 + 0.26 At(cos(a) * 46, 0, sin(a) * 46, i * 50, 2.4, Prop.sakura) At(cos(a + 0.26) * 34, 0, sin(a + 0.26) * 34, 0, 2, Prop.lamp) end
	return m
end

return Builder
