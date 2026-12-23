--!nocheck
-- THROW AN ANCHOR! • Storm — шість великих штормів. Кожен має своє небо, рух і подію.
local Fx = require(script.Parent:WaitForChild("Fx"))
local Storm = {}
Storm.__index = Storm
local V3, CF, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, abs, min, max, floor, pi = math.sin, math.cos, math.abs, math.min, math.max, math.floor, math.pi
local hex, smooth, lerp, WHITE = Fx.hex, Fx.smooth, Fx.lerp, Fx.WHITE
-- sky: небо; c: хмари темні/світлі; g: колір сяйва
Storm.Look = {
	thunder  = { sky = { "0a0c1e", "2a2a5c", "6a62a8" }, c = { "2b2d4a", "5a5a8c" }, g = "b9a0ff", dark = 0.55 },
	blizzard = { sky = { "4a78a8", "9cc8e8", "eaf8ff" }, c = { "a8c8e4", "f4fbff" }, g = "7fe4ff", dark = 0.1 },
	gold     = { sky = { "a85a1a", "ffb03a", "fff0a8" }, c = { "f0a040", "fff0b0" }, g = "ffd23a", dark = 0 },
	aurora   = { sky = { "050a24", "10305a", "2a7a8a" }, c = { "1c3a5c", "3a6a8c" }, g = "7dffb8", dark = 0.5 },
	meteor   = { sky = { "08041c", "2c1260", "8a3a9a" }, c = { "2c1a54", "5c3a90" }, g = "ff8ad0", dark = 0.45 },
	blood    = { sky = { "180308", "6a0f18", "ff5a2a" }, c = { "3a0c14", "8a1f24" }, g = "ff3b30", dark = 0.4 },
}
-- env як у Reveal; center — центр гавані
function Storm.new(kind, env, center)
	local L = Storm.Look[kind]
	local self = setmetatable({ kind = kind, L = L, fx = Fx.new(env, #kind * 3.3), t = 0, k = 0, c = center or Vector3.zero, clouds = {}, funnel = {}, extra = {}, nextA = 1.6, nextB = 0.5, out = { flash = 0, shake = 0 } }, Storm)
	local fx = self.fx
	fx.limit = 170
	local c1, c2, g = hex(L.c[1]), hex(L.c[2]), hex(L.g)
	self.g = g
	self.out.sky = { hex(L.sky[1]), hex(L.sky[2]), hex(L.sky[3]) }
	self.out.dark, self.out.tint = L.dark, WHITE:Lerp(g, 0.3)
	-- велетенське «око» зі спіралі хмар над гаванню
	for i = 1, kind == "aurora" and 26 or 60 do
		local q = i / 60
		local p = fx:mesh("k_cloud_big", c1:Lerp(c2, fx:rnd() ^ 2), false)
		table.insert(self.clouds, { p = p, a = q * 6.283 * 3 + (i % 3) * 2.094, r = 70 + q * 330, y = 190 - q * 60 + fx:rnd(-14, 14), s = 70 + q * 90 + fx:rnd(0, 30), sp = 0.34 / (0.4 + q * 1.6) })
	end
	if kind == "thunder" or kind == "blizzard" or kind == "blood" then -- смерч
		for i = 1, 54 do
			local q = i / 54
			table.insert(self.funnel, { p = fx:mesh("k_cloud_big", c1:Lerp(c2, q * 0.7 + fx:rnd() * 0.3), false), q = q, a = i * 2.399, s = 16 + q ^ 1.6 * 62 })
		end
		local things = kind == "blizzard" and { "p_icespikes", "p_snowpine", "p_snowman", "n_rock_tall", "p_igloo" } or { "n_tree_oak", "k_barrel", "k_building_home_A_red", "p_rowboat", "k_tree_single_B", "n_cat", "d_crates_stacked" }
		for i = 1, 12 do local n = things[i % #things + 1] table.insert(self.extra, { p = fx:mesh(n), n = n, q = i / 12, a = i * 1.7, s = 11 + i % 4 * 4 }) end
	end
	if kind == "gold" then
		self.big = fx:mesh("b_anchor15")
		self.rays = {}
		for i = 1, 14 do table.insert(self.rays, { p = fx:mesh("fxbeam", hex("fff0a0"), true, 1), a = i / 14 * 6.283, w = 5 + i % 3 * 5 }) end
	elseif kind == "aurora" then
		self.ribbons = {}
		for r = 1, 4 do for i = 1, 26 do table.insert(self.ribbons, { p = fx:mesh("b_rod", g, true, 1), r = r, i = i }) end end
	elseif kind == "blood" then
		self.moon, self.halo = fx:mesh("fxball", hex("ff4a3a"), true), fx:mesh("fxball", hex("ff2a1a"), true, 0.72)
		self.bats = {}
		for i = 1, 14 do table.insert(self.bats, { p = fx:mesh("n_bat"), a = i * 0.9, r = 60 + i * 9, y = 40 + i % 5 * 14, s = 9 + i % 3 * 4 }) end
	elseif kind == "meteor" then
		self.hole = fx:mesh("p_blackhole")
		self.sat = fx:mesh("p_saturn")
	end
	return self
end

-- cam: де зараз камера (дощ і сніг летять навколо неї); alive=false — шторм згасає
function Storm:step(rdt, cam, alive)
	local fx, t0, kind, C = self.fx, self.t, self.kind, self.c
	local dt = fx:begin(rdt)
	self.t += dt
	local t = self.t
	self.k = max(0, min(1, self.k + (alive == false and -dt / 2.5 or dt / 3)))
	local k = smooth(self.k)
	local g = self.g
	cam = cam or C + V3(0, 20, 60)
	if t0 == 0 then fx:snd("thunder", 1.2, 0.7) fx:ring(C + V3(0, 30, 0), g, 420, 2.2) fx:ring(C + V3(0, 26, 0), WHITE, 340, 1.6) end
	for _, c in ipairs(self.clouds) do
		local a = c.a + t * c.sp
		local r = c.r + (1 - k) * 420
		c.s0 = c.s0 or fx:dim("k_cloud_big", 1)
		fx:set(c.p, CF(C + V3(cos(a) * r, c.y + sin(t * 0.7 + c.a * 5) * 6, sin(a) * r)) * ang(0, -a, 0), c.s0 * c.s * (0.4 + 0.6 * k) * V3(1.25, 0.9, 1))
	end
	-- смерч ходить довкола гавані
	if #self.funnel > 0 then
		local fa = -pi / 2 + sin(t * 0.13) * 0.8
		local base = C + V3(cos(fa) * 330, -70, sin(fa) * 330)
		self.funnelAt = base
		for _, f in ipairs(self.funnel) do
			local a = f.a + t * (5.2 - f.q * 3.2)
			local r = 7 + f.q ^ 1.9 * 88
			local bend = V3(sin(t * 0.9 + f.q * 4) * 22 * f.q, 0, cos(t * 0.7 + f.q * 3) * 16 * f.q)
			fx:set(f.p, CF(base + bend + V3(cos(a) * r, f.q * 255 * k - (1 - k) * 70 + sin(f.a * 7) * 7, sin(a) * r)) * ang(sin(f.a * 3) * 0.6, -a, sin(f.a * 5) * 0.6), fx:dim("k_cloud_big", f.s) * V3(1.2, 1, 1))
		end
		for _, e in ipairs(self.extra) do
			local a = e.a - t * (2.6 - e.q)
			local r = 34 + e.q * 62
			fx:set(e.p, CF(base + V3(cos(a) * r, 24 + e.q * 150 * k + sin(t * 2 + e.a) * 10, sin(a) * r)) * ang(t * 2 + e.a, t * 1.4, e.a), fx:dim(e.n, e.s))
			e.p.Transparency = k < 0.5 and 1 or 0
		end
		if fx:rnd() < 0.5 then local a = fx:rnd() * 6.28 fx:spark(base + V3(cos(a) * 34, 6, sin(a) * 34), V3(-sin(a) * 60, 46, cos(a) * 60), kind == "blood" and hex("ff8a3a") or WHITE, 2.4, 1.1, 0, "fxshard") end
	end
	-- дощ, сніг, попіл біля камери
	self.acc = (self.acc or 0) + dt * k * ({ thunder = 60, blizzard = 46, gold = 13, aurora = 7, meteor = 10, blood = 22 })[kind]
	while self.acc >= 1 do
		self.acc -= 1
		local p0 = cam + V3(fx:rnd(-55, 55), fx:rnd(16, 40), fx:rnd(-70, 40))
		if kind == "thunder" then
			fx:burst("fxbeam", hex("a8c0ff"), 0.45, function(q) return CF(p0 + V3(-16, -110, 5) * q) * ang(0, 0, -0.14), V3(0.13, 6.5, 0.13), 0.5 end)
		elseif kind == "blizzard" then
			local s, w = fx:rnd(0.35, 1), fx:rnd(0, 6)
			fx:burst("fxstar", WHITE, 1.1, function(q) return CF(p0 + V3(-80 * q, -44 * q + sin(q * 7 + w) * 4, 14 * q)) * ang(q * 6, w, 0), V3(s, s, s), 0 end)
		elseif kind == "gold" then
			local s = fx:rnd(2.2, 4.4)
			local d = fx:dim("d_coin", s)
			fx:burst("d_coin", nil, 2.1, function(q) return CF(p0 + V3(0, 25 - 90 * q, -20)) * ang(q * 15, s * 4, q * 9), d, 0 end, false)
		elseif kind == "blood" then
			local s = fx:rnd(0.3, 0.8)
			fx:burst("fxball", hex(s > 0.55 and "ffb03a" or "ff5a1a"), 2, function(q) return CF(p0 + V3(sin(q * 9 + s * 20) * 6, -50 + 70 * q, 0)), V3(s, s, s) * (1 - q), 0 end)
		else
			local s = fx:rnd(0.4, 1.1)
			fx:burst("fxstar", kind == "aurora" and Color3.fromHSV(fx:rnd(), 0.45, 1) or hex("ffc8f0"), 2.4, function(q) return CF(p0 + V3(sin(q * 5 + s * 30) * 5, -20 * q, 0)) * ang(q * 5, q * 3, 0), V3(s, s, s) * sin(q * pi), 0 end)
		end
	end
	-- головні події
	if t > self.nextA and k > 0.4 and alive ~= false then
		local a = fx:rnd() * 6.28
		if kind == "thunder" or kind == "blood" or kind == "blizzard" then
			local r = fx:rnd(120, 280)
			local to = C + V3(cos(a) * r, -50, -abs(sin(a)) * r)
			if self.funnelAt and fx:rnd() < 0.3 then to = self.funnelAt end
			fx:bolt(to + V3(fx:rnd(-60, 60), 240, fx:rnd(-40, 40)), to, g, kind == "blizzard" and 3 or 4.6, 3)
			fx:ring(to, g, 46, 0.6) fx:star(to, WHITE, 30, 0.3)
			fx:spray(to, 8, 50, 70, g, 1.8, 1, 90)
			fx.flash = max(fx.flash, 0.32) fx:kick(1.3)
			fx:snd("thunder", 0.9, fx:rnd(0.7, 1.1))
			self.nextA = t + (fx:rnd() < 0.35 and 0.16 or fx:rnd(0.8, 2.3)) * (kind == "blizzard" and 2 or 1)
		elseif kind == "meteor" then
			local r = fx:rnd(130, 280)
			local to = C + V3(cos(a) * r, -58, -abs(sin(a)) * r + 10)
			local from, s = to + V3(170, 330, -120), fx:rnd(16, 34)
			local dir = (to - from).Unit
			local d, face = fx:dim("n_meteor", s), CFrame.lookAt(Vector3.zero, dir) * ang(pi / 2, 0, 0)
			fx:burst("n_meteor", nil, 1.5, function(q) return CF(from:Lerp(to, q * q)) * ang(q * 9, q * 6, 0), d, 0 end, false)
			for j = 1, 3 do fx:burst("fxbeam", hex(({ "fff0b0", "ff8a3a", "c04aff" })[j]), 1.5, function(q) local L = s * (2.2 + j * 1.6) * min(1, q * 3) return CF(from:Lerp(to, q * q) - dir * (L * 0.5)) * face, V3(s * (0.36 + 0.13 * j), L, s * (0.36 + 0.13 * j)), 0.15 + j * 0.2 end) end
			table.insert(fx.bolts, { t = t + 1.5, at = to, s = s })
			self.nextA = t + fx:rnd(0.45, 1.3)
		elseif kind == "aurora" then
			local from = C + V3(fx:rnd(-260, 60), 210, fx:rnd(-330, -160))
			local dir = V3(150, -46, 0)
			for j = 1, 2 do fx:burst("fxbeam", j == 1 and WHITE or Color3.fromHSV(fx:rnd(), 0.5, 1), 0.9, function(q) return CF(from + dir * q - dir.Unit * j * 14) * ang(0, 0, pi / 2 - 0.3), V3(1.5 / j, 34 * sin(q * pi) + 0.1, 1.5 / j), (j - 1) * 0.4 end) end
			self.nextA = t + fx:rnd(0.3, 1)
		else
			fx:spray(C + V3(cos(a) * 90, -30, sin(a) * 90 - 60), 14, 30, 110, hex("ffd23a"), 2.2, 1.7, 80, "fxstar")
			fx:snd("coin", 0.4, 1) self.nextA = t + fx:rnd(0.5, 1.1)
		end
	end
	for i = #fx.bolts, 1, -1 do
		local m = fx.bolts[i]
		if t >= m.t then
			table.remove(fx.bolts, i)
			fx:ring(m.at, hex("ffb04a"), m.s * 3.4, 0.9) fx:ring(m.at, WHITE, m.s * 2.4, 0.6) fx:star(m.at, hex("fff0c0"), m.s * 2.4, 0.4)
			fx:spray(m.at, 12, 70, 100, hex("ff8ad0"), 3, 1.3, 110, "fxshard")
			fx:puff(m.at, 7, m.s * 1.7, m.s * 0.8, hex(self.L.c[2]), 1.3)
			fx:kick(m.s * 0.07) fx.flash = max(fx.flash, 0.2) fx:snd("boom", 0.8, 0.9)
		end
	end
	if self.big then
		local s = 5.2 * smooth(self.k)
		fx:set(self.big, CF(C + V3(0, 128 + sin(t * 0.8) * 6, -210)) * ang(0, t * 0.5, 0), max(s, 0.05))
		for i, r in ipairs(self.rays) do
			local a = r.a + t * 0.12
			local d = V3(cos(a), sin(a), 0)
			fx:set(r.p, CFrame.lookAt(C + V3(0, 128, -224) + d * 150, C + V3(0, 128, -224) + d * 300) * ang(-pi / 2, 0, 0), V3(r.w, 230, r.w))
			r.p.Transparency = 1 - k * (0.2 + 0.1 * sin(t * 2 + i * 2))
		end
	end
	if self.ribbons then
		for _, r in ipairs(self.ribbons) do
			local u = r.i / 26 - 0.5
			local function at(v) return C + V3(v * 760, 128 + r.r * 17 + sin(v * 9 + t * 0.7 + r.r) * 24, -210 - r.r * 42 + sin(v * 7 - t * 0.5 + r.r * 2) * 66) end
			local p, q = at(u), at(u + 0.04)
			local d = q - p
			local yaw = math.atan2(-d.Z, d.X)
			local h = (74 + 26 * sin(u * 14 + t * 1.3 + r.r)) * k + 0.1
			fx:set(r.p, CF((p + q) / 2 + V3(0, h / 2, 0)) * ang(0, yaw, 0), V3(33, h, 0.8))
			r.p.Color = Color3.fromHSV((0.36 + r.r * 0.1 + u * 0.35 + t * 0.03) % 1, 0.62, 1)
			r.p.Transparency = 1 - k * (0.42 + 0.2 * sin(u * 22 + t * 2.2 + r.r * 3))
		end
	end
	if self.moon then
		local at = C + V3(-90, 104, -430)
		local b = 1 + 0.03 * sin(t * 2.4)
		fx:set(self.moon, CF(at), V3(1, 1, 1) * 66 * k + V3(0.1, 0.1, 0.1)) fx:set(self.halo, CF(at - V3(0, 0, 8)), V3(1, 1, 1) * 92 * b * k + V3(0.1, 0.1, 0.1))
		for _, q in ipairs(self.bats) do
			local a = q.a + t * 0.8
			fx:set(q.p, CF(C + V3(cos(a) * q.r, q.y + sin(t * 3 + q.a) * 8, sin(a) * q.r - 60)) * ang(0, -a + pi, sin(t * 9 + q.a) * 0.3), fx:dim("n_bat", q.s * k + 0.1))
		end
	end
	if self.hole then
		fx:set(self.hole, CF(C + V3(-120, 112, -400)) * ang(0.5, t * 0.6, 0.2), fx:dim("p_blackhole", 170 * k + 0.1))
		fx:set(self.sat, CF(C + V3(190, 92, -400)) * ang(0.3, t * 0.2, 0.3), fx:dim("p_saturn", 100 * k + 0.1))
	end
	fx:update(dt)
	self.out.k, self.out.flash, self.out.shake, self.out.invert = k, fx.flash, fx.shake, 0
	return alive == false and self.k <= 0
end
function Storm:destroy() self.fx:destroy() end
return Storm
