--!nocheck
-- THROW AN ANCHOR! • Throw — the whole throw, start to finish:
-- aim (power bar) → throw → flight through the zones → SLAM into the ground → timing ring (press on green!)
-- → the core bursts out of the ground, falls back, lightning charges the multiplier → win (Reveal opens it)
local Fx = require(script.Parent:WaitForChild("Fx"))
local Map = require(script.Parent:WaitForChild("Map"))
local Islands = require(script.Parent:WaitForChild("Islands"))
local Show = require(script.Parent:WaitForChild("Show"))
local Epic = require(script.Parent:WaitForChild("Epic"))
local Throw = {}
Throw.__index = Throw
local V3, CF, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, abs, max, min, floor, pi, exp = math.sin, math.cos, math.abs, math.max, math.min, math.floor, math.pi, math.exp
local clamp01, smooth, lerp, outBack, outQuart, hex = Fx.clamp01, Fx.smooth, Fx.lerp, Fx.outBack, Fx.outQuart, Fx.hex
local WHITE, DARK = Color3.new(1, 1, 1), hex("0a0c1c")
Throw.CoreY = { 8, 12.47, 10.6 }
Throw.Names = { "CRACK!", "DEEP!", "VEIN!", "CORE!", "MASSIVE!", "INSANE!", "GODLIKE!" }

-- opts: anchor, glow, launch, speed, luck (your own luck)
function Throw.new(env, o)
	local fx = Fx.new(env, 3)
	fx.limit = env.weak and 240 or 460
	local self = setmetatable({ env = env, fx = fx, g = o.glow, L = o.launch, sp = o.speed or 1, st = "aim", t = 0, real = 0, s0 = 0, fired = {}, hits = 0, perfects = 0, debris = {}, base = o.luck or 1, luck = o.luck or 1 }, Throw)
	self.model = o.model or o.anchor
	self.anchor = fx:mesh("b_anchor" .. self.model)
	self.asize = env.native("b_anchor" .. self.model)
	self.asize *= 14 / max(self.asize.Y, 12)
	self.core0 = fx:mesh("fxball", self.g, true, 1)
	self.links = {}
	for i = 1, 22 do self.links[i] = fx:mesh("fxlink", hex("9aa6bc"), false, 1) end
	self.trail, self.hist = {}, {}
	for i = 1, 14 do self.trail[i] = fx:mesh("b_rod", self.g, true, 1) end
	self.out = { cam = CF(), fov = 60, power = 0, flash = 0, invert = 0, dark = 0, bars = 0, bloom = 0.45, tint = WHITE, state = "aim" }
	self.pos, self.rot = self.L, CFrame.identity
	return self
end
function Throw:_state(s) self.st, self.s0 = s, self.t end
function Throw:_once(k, at) if (at == nil or self.t >= at) and not self.fired[k] then self.fired[k] = true return true end return false end
function Throw:_every(k, dt) if self.t >= (self.fired[k] or 0) then self.fired[k] = self.t + dt return true end return false end
function Throw:_hide(p) p.Transparency = 1 end
function Throw:destroy() self.fx:destroy() end
function Throw:leave() -- the island takes over: only the crater and the broken blocks stay
	local keep = {}
	for _, d in ipairs(self.debris) do keep[d.p] = true end
	for _, p in ipairs({ self.scorch, self.slabs, self.slabs2, self.cracks }) do keep[p] = true end
	for p in pairs(self.fx.parts) do if not keep[p] then self:_hide(p) end end
end

---------------------------------------------------------------- what the player does
function Throw:release() -- 0..1
	if self.st ~= "aim" then return nil end
	self.q = self.out.power
	self:_state("ready")
	return self.q
end
-- d: dist (studs), rounds, green (size of the green part 0..1)
function Throw:go(d)
	self.d = d
	self.base = d.luck or self.base
	self.endZ = Map.START - d.dist
	self.zone = max(1, min(#Islands.Worlds, floor(d.dist / Map.LEN) + 1))
	self.T = (3 + min(5.4, d.dist / 1150)) / self.sp ^ 0.5
	self.rounds = d.rounds or 3
	-- glowing luck orbs along the way: steer into them
	self.orbs, self.got = {}, 0
	local n = d.orbs or 0
	for i = 1, n do self.orbs[i] = { k = 0.1 + 0.76 * i / n, x = ({ -17, 15, 0, 19, -10 })[(i * 3 + n) % 5 + 1] } end
	if d.special then
		self.omen = Show.Omen(self.fx, self.L, d.special)
		self:_state("omen")
	else self:_state("throwing") end
end
function Throw:press() -- on the timing ring: 2 = perfect, 1 = green, 0 = miss
	if self.st ~= "hook" or self.pressed or self.t < self.needleT then return end
	local a, r = self.needle, 0
	local off = abs((a - self.gm + 0.5) % 1 - 0.5)
	if off <= self.gs * 0.17 then r = 2 elseif off <= self.gs * 0.5 + 0.012 then r = 1 end
	self.pressed, self.hitR = self.t, r
	if r > 0 then
		self.hits += 1
		if r == 2 then self.perfects += 1 end
		self.fx:snd("tap", 0.8, r == 2 and 1.5 or 1.2)
	else self.fx:snd("fail", 0.6, 1) self.fx:kick(0.5) end
	return r
end
-- b: { id, m, color } — what is inside
function Throw:bite(b)
	self.b = b
	self:_state("core")
end

---------------------------------------------------------------- helpers
local function zonePal(z) local w = Islands.Worlds[z] local p = Map.Zones[w.id] return hex(p[2][1]), hex(p[2][2]), hex(p[2][3]), hex(p[3][1]), hex(p[3][2]) end
function Throw:_path(k) -- k = 0..1 along the flight
	local z = lerp(self.L.Z, self.endZ + 26, k)
	local up = 13 + sin(min(1, k * 1.25) * pi) * 7 + 9 * sin(k * pi) + smooth((k - 0.86) / 0.14) * 16
	return V3((self.sx or 0) * smooth((1 - k) / 0.1), up, z)
end
function Throw:_shatter(n, at, speed, c1, c2, size, up) -- blocks that fly, bounce and stay on the ground
	for i = 1, n do
		local a, v = self.fx:rnd() * 6.283, speed * self.fx:rnd(0.35, 1)
		if #self.debris >= 90 then local old = table.remove(self.debris, 1) self.fx:drop(old.p) end
		local s = size * self.fx:rnd(0.45, 1.25)
		table.insert(self.debris, { p = self.fx:mesh("b_cube", i % 3 == 0 and c2 or c1, false), x = at + V3(cos(a) * 3, 1, sin(a) * 3), v = V3(cos(a) * v, up * self.fx:rnd(0.5, 1.2), sin(a) * v), s = V3(s, s * self.fx:rnd(0.5, 1), s * self.fx:rnd(0.7, 1.2)), r = V3(self.fx:rnd(-9, 9), self.fx:rnd(-9, 9), self.fx:rnd(-9, 9)), a = ang(a, a * 2, 0), n = 0 })
	end
end
function Throw:_stepDebris(dt)
	for _, d in ipairs(self.debris) do
		if d.n < 4 then
			d.v += V3(0, -95 * dt, 0)
			d.x += d.v * dt
			local h = d.s.Y * 0.45
			if d.x.Y < h and d.v.Y < 0 then d.n += 1 d.x = V3(d.x.X, h, d.x.Z) d.v = V3(d.v.X * 0.5, -d.v.Y * 0.34, d.v.Z * 0.5) d.r *= 0.45 end
			d.a = ang(d.r.X * dt, d.r.Y * dt, d.r.Z * dt) * d.a
			self.fx:set(d.p, CF(d.x) * d.a, d.s)
		end
	end
end
function Throw:_impact(lvl, r) -- the anchor hits the ground
	local fx, G, g = self.fx, self.G, self.g
	local c1, c2, c3, f1, f2 = zonePal(self.zone)
	local big = 1 + lvl * 0.16
	fx:kick(r == 0 and 1 or 2 + lvl * 0.35, r == 0 and 0.02 or 0.09)
	if r ~= 0 then if r == 2 then fx.invert = 0.7 end fx.flash = max(fx.flash, r == 2 and 0.3 or 0.2) end
	fx:snd("slam", 1, 1.1 - lvl * 0.05) if r ~= 0 then fx:snd("hit", 0.8, 0.8 + lvl * 0.1) end
	if r == 0 then fx:puff(G, 8, 16, 4, f1:Lerp(WHITE, 0.4), 0.7) return end
	fx:ring(G + V3(0, 1.2, 0), WHITE, 22 * big, 0.4) fx:ring(G + V3(0, 0.8, 0), g, 34 * big, 0.65) fx:ring(G + V3(0, 0.5, 0), g, 26 * big, 0.55, nil, "fxdisc")
	fx:star(G + V3(0, 5, 0), WHITE, 13 * big, 0.2)
	fx:puff(G, 13, 25 * big, 5.5, f2:Lerp(WHITE, 0.45), 0.95) fx:puff(G + V3(0, 1, 0), 7, 13, 6, DARK:Lerp(f1, 0.45), 1.25)
	fx:spray(G + V3(0, 2, 0), 16 + lvl * 3, 42, 50, g, 0.75, 0.85, 80)
	fx:spray(G + V3(0, 2, 0), 9, 32, 62, c3, 0.9, 1.1, 90, "fxshard")
	self:_shatter(9 + lvl * 3, G, 30 * big, f1:Lerp(DARK, 0.22), c1, 2.1, 40)
	for i = 1, 12 do local a, l = i / 12 * 6.283 + fx:rnd(), fx:rnd(8, 17) * big -- speed lines from the impact
		local d = V3(cos(a), 0.55, sin(a)).Unit
		fx:burst("b_rod", i % 2 == 0 and WHITE or g, 0.26, function(k) local x = G + d * (5 + outQuart(k) * 24 * big) return CFrame.lookAt(x, x + d) * ang(pi / 2, 0, 0), V3(0.5 * (1 - k), l * (1 - k) + 0.1, 0.5 * (1 - k)), 0 end)
	end
	if r == 2 then fx:bolt(G + V3(fx:rnd(-14, 14), 90, -14), G, g, 1.5, 2) end
	self.crater = lvl
	self.craterT = self.t
	if self.st ~= "core" then Epic.hit(self, lvl) else fx:light(G + V3(0, 12, 0), g, 60, 8, 0.6) end
end
function Throw:_crater()
	local fx, G = self.fx, self.G
	if not self.slabs then
		local _, _, _, f1, f2 = zonePal(self.zone)
		self.scorch = fx:mesh("b_scorch", f1:Lerp(DARK, 0.8), false)
		self.slabs, self.slabs2 = fx:mesh("b_slabs", f2:Lerp(DARK, 0.1), false), fx:mesh("b_slabs", f1:Lerp(DARK, 0.3), false)
		self.cracks = fx:mesh("b_cracks", self.g, true)
	end
	local s = (0.42 + (self.crater or 0) * 0.1) * outBack((self.t - self.craterT) / 0.22 + 0.55) * (1 + (self.grow or 0))
	fx:set(self.scorch, CF(G + V3(0, 0.36, 0)), 1.25 * s) fx:set(self.cracks, CF(G + V3(0, 0.45, 0)), 1.3 * s)
	local n, h = self.env.native("b_slabs"), 1 - 0.55 * (self.flat or 0) -- around the core the slabs lie flatter
	fx:set(self.slabs, CF(G + V3(0, 0.9 * s * h, 0)), V3(n.X * s, n.Y * s * h, n.Z * s)) fx:set(self.slabs2, CF(G + V3(0, 1.2 * s * h, 0)) * ang(0, 1.1, 0), V3(n.X * s, n.Y * s * h, n.Z * s) * 0.72)
	self.cracks.Color = (self.hot or self.g):Lerp(WHITE, 0.25 + 0.25 * sin(self.real * 9))
end
function Throw:_newRound()
	self.round = (self.round or 0) + 1
	self.pressed, self.hitR = nil, nil
	local size = self.d.green or 0.2
	self.gs = max(0.09, size * (1 - (self.round - 1) * 0.07))
	self.gm = (0.4 + self.fx:rnd() * 0.5) % 1
	self.na, self.ns = 0, (0.62 + self.round * 0.07) * (self.round % 2 == 0 and -1 or 1)
	self.needleT = self.t + 0.12
	self.roundT = self.t
end

---------------------------------------------------------------- one frame
function Throw:step(rdt)
	local fx, o, L, g = self.fx, self.out, self.L, self.g
	local dt = fx:begin(rdt)
	rdt = min(rdt, 0.05)
	self.real += rdt
	self.t += dt
	local t, st = self.t, self.st
	local s = t - self.s0
	local eye, look, fov, roll = nil, nil, 62, 0
	local ascale, result = 1.12, nil
	o.bars, o.dark, o.hook, o.bloom, o.skyK = 0, 0, nil, 0.45, 0
	local fly = false

	if st == "aim" or st == "ready" or st == "throwing" or st == "omen" then
		-- the pirate holds a huge anchor over the shoulder, the zones wait ahead
		local cyc = (self.real * 0.62) % 2
		local pw = cyc < 1 and cyc or 2 - cyc
		if st == "aim" then o.power = pw else o.power = self.q or pw end
		local e = o.power
		local breath = sin(self.real * 2.4)
		local wind = st == "ready" and smooth(s / 0.3) or (st == "throwing" or st == "omen") and 1 or 0
		local swing = st == "throwing" and smooth(s / 0.16) or 0
		local hand = L + V3(1.6, 5.4 + breath * 0.12, -1.6)
		self.pos = hand + V3(0.6 * wind, 1.6 * wind, 4 * wind) + V3(0, 1.5, -11) * swing
		self.rot = ang(-0.35 - wind * 0.9 + swing * 2.4, 0.35, -0.85 + wind * 0.35) * CF(0, 1, 0)
		ascale = 0.8
		o.spin = -0.35 + wind * 0.5 - swing * 0.7
		local head = self.pos + (self.rot * V3(0, -4.6, 0))
		if st ~= "throwing" then
			local r = 0.6 + e * 0.75 + 0.1 * sin(self.real * 20)
			fx:set(self.core0, CF(head), V3(r, r, r)) self.core0.Transparency, self.core0.Color = 0.45, g:Lerp(WHITE, 0.35)
			if self:_every("charge", 0.07 - e * 0.035) then
				local a, h = fx:rnd() * 6.28, fx:rnd(-3, 5)
				local from = head + V3(cos(a) * 9, h, sin(a) * 9)
				fx:burst("b_rod", fx:rnd() < 0.4 and WHITE or g, 0.32, function(k) local x = from:Lerp(head, k * k) return CFrame.lookAt(x, head) * ang(pi / 2, 0, 0), V3(0.16, 2.6 * (1 - k) + 0.1, 0.16), 0 end)
				fx:spark(L + V3(fx:rnd(-8, 8), 0.5, fx:rnd(-8, 8)), V3(0, 12 + e * 14, 0), g, 0.32, 0.9, -4)
			end
			if e > 0.55 and self:_every("wave", 0.42) then
				local a = fx:rnd() * 6
				fx:burst("b_swirl", g:Lerp(WHITE, 0.4), 0.6, function(k) local q = 9 + k * 9 return CF(head) * ang(1.2, 0, 0.5) * ang(0, a - k * 5, 0), V3(q, 0.3, q), 0.2 + k * 0.8 end)
			end
			if e > 0.88 and self:_every("arc", 0.13) then fx:bolt(head + V3(fx:rnd(-6, 6), fx:rnd(2, 8), fx:rnd(-5, 5)), head, g, 0.32, 0) end
		else self:_hide(self.core0) end
		if st == "ready" then
			if self:_once("windup") then fx:snd("swing", 0.8, 0.8) end
			o.dark = 0.25 * wind
		end
		eye = L + V3(9.6 - wind * 2, 6.4 - wind * 1.2, 16.5 - wind * 3)
		look = L + V3(-0.6 + wind * 1.4, 7 + wind * 0.6, -16)
		fov = 62 - wind * 9 + e * (st == "aim" and 2.5 or 0)
		if st == "omen" then -- a special throw!
			local om = self.omen
			local fin = om:step(s, head)
			eye, look, fov = om.out.eye, om.out.look, om.out.fov
			o.dark, o.bars, o.omen, o.omenT = om.out.dark, smooth(s / 0.3), om.out, s
			o.skyC, o.skyK = om.out.skyC, om.out.skyK
			self.core0.Color = om.out.color
			if fin then om:done() self.g, self.special = om.def.color, om.def fx.flash = 0.5 o.omen = nil self:_state("throwing") end
		else o.omen = nil end
		if st == "throwing" then
			if self:_once("throw", self.s0 + 0.07) then
				fx:snd("throw", 1.2, 1) fx:kick(2.4, 0.07) fx.flash = 0.55
				fx:ring(self.pos, WHITE, 16, 0.4, ang(pi / 2, 0, 0)) fx:ring(self.pos + V3(0, 0, -5), g, 24, 0.55, ang(pi / 2, 0, 0))
				fx:puff(L, 10, 15, 3, WHITE, 0.7) fx:star(self.pos, WHITE, 9, 0.2)
			end
			fov = lerp(53, 96, swing) eye = eye:Lerp(L + V3(2, 9, 12), swing)
			if s > 0.2 then self:_state("fly") self.zoneAt, self.lastZone = self.t, 0 self.from = self.pos end
		end
	elseif st == "fly" then
		fly = true
		local k = clamp01(s / self.T)
		self.sx = lerp(self.sx or 0, max(-1, min(1, self.steer or 0)) * 22, 1 - exp(-dt * 7))
		self.sv = lerp(self.sv or 0, max(-1, min(1, self.steer or 0)) * 22 - self.sx, 1 - exp(-dt * 9))
		local e = k < 0.12 and k * k / 0.12 * 0.6 or 0.072 + (k - 0.12) / 0.88 * 0.928 -- fast start, steady speed
		e = min(e, 1)
		self.k = e
		local p = self:_path(e)
		self.pos = self.from:Lerp(p, smooth(s / 0.35))
		local ahead = self:_path(min(1, e + 0.01))
		self.rot = Epic.spin(self, self.sv * -0.03) * CF(0, -1, 0)
		Epic.fly(self)
		ascale = 1.3
		local dist = max(0, Map.START - self.pos.Z)
		o.dist, o.prog = dist, e
		local zn = max(1, min(#Islands.Worlds, floor(dist / Map.LEN) + 1))
		o.zone = zn
		self.luck = self.base * 2.55 ^ min(dist / Map.LEN, self.zone - 1) * (1 + 0.05 * self.got)
		if zn ~= self.lastZone then
			self.lastZone, self.zoneAt = zn, t
			if zn > 1 then
				local _, _, c3 = zonePal(zn)
				local gate = V3(0, 14, Map.START - (zn - 1) * Map.LEN)
				fx:snd("gate", 0.9, 0.9 + zn * 0.03) fx:kick(1.1) fx.flash = max(fx.flash, 0.22)
				Epic.gate(self, gate.Z, c3, zn)
				for i = 1, 3 do fx:ring(gate + V3(0, 0, -i * 16), i == 2 and WHITE or c3, 30 + i * 7, 0.55, ang(pi / 2, 0, 0)) end
				fx:spray(gate, 14, 40, 26, c3, 0.9, 0.8, 20, "fxshard")
			end
		end
		o.zoneAt = self.zoneAt
		-- a giant of this world, and the next glass wall
		if self.giantAt ~= zn and dist / Map.LEN % 1 > (zn == 1 and 0.05 or 0.16) and self.endZ < self.pos.Z - 150 then self.giantAt = zn Epic.giant(self, zn) end
		local gz = Map.START - zn * Map.LEN
		self.glass = self.glass or fx:mesh("b_cube", WHITE, true, 1)
		if gz > self.endZ and self.pos.Z - gz < 330 then
			self.glass.Color, self.glass.Transparency = select(3, zonePal(min(zn + 1, #Islands.Worlds))), 0.84
			fx:set(self.glass, CF(0, 21.5, gz), V3(74, 43, 0.6))
		else self:_hide(self.glass) end
		for _, b in ipairs(self.orbs) do
			local at = self:_path(b.k)
			at = V3(b.x, at.Y, at.Z)
			if not b.done and at.Z > self.pos.Z - 520 then
				b.p, b.r = b.p or fx:mesh("b_clover", hex("4dff5a"), true), b.r or fx:mesh("fxring", hex("b8ff9a"), true)
				local z = 5.6 + sin(self.real * 8) * 0.5
				fx:set(b.p, CF(at) * ang(0, self.real * 4, 0), z) fx:set(b.r, CF(at) * ang(pi / 2, 0, 0), V3(z * 1.15, 1, z * 1.15))
				if self.pos.Z <= at.Z then
					b.done = true
					if abs(self.pos.X - at.X) < 10 then
						self.got += 1 self.gotAt = self.real
						fx:snd("coin", 0.9, 1 + self.got * 0.06) fx:kick(0.7) fx.flash = max(fx.flash, 0.12)
						for q = 1, 2 do fx:ring(at + V3(0, 0, -q * 10), q == 1 and hex("7dff7a") or WHITE, 15 + q * 6, 0.4, ang(pi / 2, 0, 0)) end
						for _ = 1, 9 do fx:spark(at, V3(fx:rnd(-26, 26), fx:rnd(-6, 26), -70), hex("4dff5a"), fx:rnd(1.2, 2.6), 0.8, 20, "b_clover") end
					end
					fx:drop(b.p) fx:drop(b.r)
				end
			end
		end
		o.gotAt, o.steer = self.gotAt, #self.orbs > 0 and s < 2.2
		if self.special and self:_every("sp", 0.1) then -- the special throw keeps burning
			local q = self.special.level
			if q >= 2 then fx:bolt(self.pos + V3(fx:rnd(-3, 3), 0, 0), V3(self.pos.X + fx:rnd(-30, 30), 0, self.pos.Z - fx:rnd(5, 40)), g, 0.7, 0) end
			for _ = 1, min(3, q) do fx:spark(self.pos + V3(fx:rnd(-3, 3), fx:rnd(-3, 3), 2), V3(fx:rnd(-14, 14), fx:rnd(-4, 16), 30), fx:rnd() < 0.4 and WHITE or g, fx:rnd(1, 2.2), 0.9, 10, "fxstar") end
		end
		-- glowing core, energy rings, ground wind
		local r = 1.5 + 0.25 * sin(self.real * 30)
		fx:set(self.core0, CF(self.pos), V3(r, r, r)) self.core0.Transparency, self.core0.Color = 0.5, g
		local _, _, c3, f1, f2 = zonePal(zn)
		if self:_every("ring", 0.16) then
			local at, tilt = self.pos, fx:rnd(-0.35, 0.35)
			fx:burst("fxring", fx:rnd() < 0.5 and g or WHITE, 0.42, function(q) local z = 5 + outQuart(q) * 7 return CF(at + V3(0, 0, 6 * q)) * ang(pi / 2 + tilt, 0, tilt), V3(z, 5, z), 0.1 + q * 0.9 end)
		end
		if self:_every("swirl", 0.12) then
			local at, a = self.pos, fx:rnd() * 6
			fx:burst("b_swirl", g:Lerp(WHITE, 0.5), 0.36, function(q) local z = 13 + q * 12 return CF(at) * ang(0.35, 0, 0) * ang(0, a - q * 9, 0), V3(z, 0.35, z), 0.15 + q * 0.85 end)
		end
		if self:_every("lines", 0.02) then
			for _ = 1, 2 do
				local a, rad = fx:rnd() * 6.28, fx:rnd(17, 40)
				local at = V3(cos(a) * rad, max(1.5, 14 + sin(a) * rad * 0.7), self.pos.Z - fx:rnd(60, 190))
				fx:burst("b_rod", fx:rnd() < 0.3 and c3 or WHITE, 0.3, function(q) return CF(at) * ang(pi / 2, 0, 0), V3(0.16, 26, 0.16), 0.35 + 0.65 * abs(q * 2 - 1) end)
			end
		end
		if self:_every("dust", 0.045) then
			local gx, gz = self.pos.X, self.pos.Z + 4
			for side = -1, 1, 2 do fx:spark(V3(gx + side * 3, 1, gz), V3(side * fx:rnd(14, 28), fx:rnd(9, 20), 20), fx:rnd() < 0.4 and WHITE or f2, fx:rnd(0.5, 1.1), 0.55, 40, fx:rnd() < 0.4 and "fxshard" or "fxball") end
			if fx:rnd() < 0.5 then self:_shatter(1, V3(gx, 0, gz), 12, f1:Lerp(DARK, 0.2), f2, 1, 24) end
		end
		local v = smooth(s / 0.5)
		eye = self.pos * V3(0.8, 1, 1) + V3(3 * sin(self.real * 0.9), 5.4, 25)
		look = self.pos * V3(0.9, 0.7, 1) + V3(0, 3.4, -44)
		fov = lerp(96, 78 + min(12, self.d.dist / 500), v)
		roll = self.sv * -0.006
		if s < 0.4 then eye = (L + V3(2, 9, 12)):Lerp(eye, smooth(s / 0.4)) end
		if e >= 1 then
			self:_state("slam")
			Epic.flyEnd(self) self:_hide(self.glass)
			self.G = V3(-5, 0, self.endZ)
			fx:snd("swing", 1, 0.7)
		end
	end

	if st == "slam" or st == "hook" or st == "wait" or st == "core" then
		local G = self.G
		local c1, c2, c3, f1, f2 = zonePal(self.zone)
		o.zone, o.dist, o.zoneAt = self.zone, self.d.dist, self.zoneAt
		local rest = CF(G + V3(1.4, 5.4, 0)) * ang(0.18, 0.5, 0.5) -- stuck in the ground
		if st == "slam" then
			-- up, a moment of silence, down
			local k = clamp01(s / 0.62)
			local from = self:_path(1)
			local q = clamp01((k - 0.42) / 0.58)
			local p = from:Lerp(G + V3(0, 26, 6), smooth(k / 0.45)):Lerp(rest.Position, q ^ 3)
			self.pos = p
			self.rot = ang(-1.15 * (1 - q) + 0.18 * q, 0.5 * q, self.real * 15 * (1 - q) + 0.5 * q)
			local r = 1.8
			ascale = 1.3 - 0.2 * q
			fx:set(self.core0, CF(p), V3(r, r, r)) self.core0.Transparency = 0.5
			if k >= 1 then
				self.crater, self.craterT = 0, t
				self:_impact(0, 1)
				self:_state("hook") self.fired.slam = true
				self:_newRound() self.needleT = t + 0.35
			end
		elseif st == "hook" then
			local lvl = self.hits
			if not self.pressed then
				self.pos, self.rot = rest.Position, rest.Rotation
				self:_hide(self.core0)
				if t >= self.needleT then self.na += self.ns * dt end
				self.needle = self.na % 1
				if abs(self.na) > 1.9 then self.pressed, self.hitR = t, 0 fx:snd("fail", 0.6, 1) end
				if self:_every("ember", 0.09) then fx:spark(G + V3(fx:rnd(-5, 5), 1, fx:rnd(-5, 5)), V3(fx:rnd(-3, 3), fx:rnd(10, 22), fx:rnd(-3, 3)), g, 0.4, 0.9, -6) end
				if self:_every("smoke", 0.3) then local a = fx:rnd() * 6 local z = 4 + lvl fx:burst("k_cloud_big", DARK:Lerp(f1, 0.35), 1.2, function(q) return CF(G + V3(cos(a) * 4, 1 + q * 9, sin(a) * 4)) * ang(0, a, 0), fx:dim("k_cloud_big", z * (0.5 + q)), 0.25 + q * 0.75 end, false) end
			else
				-- jump out, spin, and smash again
				local u = (t - self.pressed) / (self.hitR == 0 and 0.42 or 0.5)
				local h = self.hitR == 0 and 8 or 25 + lvl * 2
				local up = u < 0.55 and outQuart(u / 0.55) or 1 - clamp01((u - 0.62) / 0.38) ^ 3
				local jr, jo = Epic.jump(self, clamp01(u), self.round % 2 == 0 and -1 or 1)
				self.pos = rest.Position + V3(0, max(0, up) * h, 0) + jo * (self.hitR == 0 and 0.3 or 1)
				self.rot = rest.Rotation * jr
				if self.hitR > 0 then
					local r = 1.5 + lvl * 0.2
					fx:set(self.core0, CF(self.pos), V3(r, r, r)) self.core0.Transparency = 0.5
					if u > 0.62 and self:_every("fallline", 0.015) then local at = self.pos + V3(fx:rnd(-3, 3), 6, fx:rnd(-3, 3)) fx:burst("b_rod", fx:rnd() < 0.5 and WHITE or g, 0.2, function(q) return CF(at), V3(0.4 * (1 - q), 11, 0.4 * (1 - q)), q end) end
					if self:_every("spin", 0.09) then local at, a = self.pos, fx:rnd() * 6 fx:burst("b_swirl", g:Lerp(WHITE, 0.5), 0.3, function(q) local z = 13 + q * 9 return CF(at) * ang(pi / 2, 0, 0) * ang(0, a - q * 9, 0), V3(z, 0.35, z), 0.1 + q * 0.9 end) end
				end
				if u >= 1 then
					self.luck = self.base * 2.55 ^ (self.zone - 1) * (1 + 0.05 * self.got) * (1 + 0.1 * self.hits + 0.1 * self.perfects)
					self:_impact(self.hits, self.hitR)
					self.lastR, self.lastHit, self.lastT = self.hitR, self.hits, self.real
					if self.round >= self.rounds then self:_state("wait") else self:_newRound() end
				end
			end
			if self.st == "hook" then o.hook = { i = self.round, n = self.rounds, a = self.needle or 0, m = self.gm, s = self.gs, on = not self.pressed, r = self.hitR, age = t - self.roundT } end
		elseif st == "wait" then
			self.pos, self.rot = rest.Position + V3(sin(self.real * 50) * 0.12 * min(1, s * 2), 0, 0), rest.Rotation
			fx.shake = max(fx.shake, min(1, s * 1.4))
			self.grow = 0.1 * smooth(s)
			if self:_every("rumble", 0.12) then self:_shatter(1, G, 9, f1:Lerp(DARK, 0.2), c1, 1.1, 22) fx:spark(G + V3(fx:rnd(-7, 7), 0.5, fx:rnd(-7, 7)), V3(0, 32, 0), g, 0.5, 0.6, 0) end
		elseif st == "core" then
			result = self:_core(s, G, c1, c2, c3, f1, f2, rest)
		end
		if self.craterT then self:_crater() end
		-- camera
		if self.st ~= "core" and st ~= "core" then
			local far = st == "slam" and 1 - smooth((s - 0.12) / 0.4) or 0
			local punch = self.craterT and exp(-(t - self.craterT) * 6) or 0
			local jump = max(0, self.pos.Y - 14)
			-- a new camera angle after every hit
			local cut = ({ V3(15, 9, 21), V3(-17, 6.5, 19), V3(5, 17, 27), V3(20, 4.5, 14), V3(-10, 12, 26), V3(12, 7, 24) })[(st == "wait" and 5 or self.hits % 5) + 1]
			self.camA = math.atan2(cut.Z, cut.X)
			local e1 = G + cut * (1.06 + self.hits * 0.045)
			local rt = V3(cut.Z, 0, -cut.X).Unit
			local l1 = G + V3(0, 6.5 + jump * 0.34, 0) + rt * 5
			if far > 0 then e1 = e1:Lerp(self:_path(1) + V3(0, 5, 25), far) l1 = l1:Lerp(self.pos, far) end
			eye, look, fov = e1, l1, 60 + far * 22 - punch * 8 + jump * 0.25
			roll = punch * 0.03
		else eye, look, fov = self.ce, self.cl, self.cf end
	end

	-- anchor
	if self.gone then self:_hide(self.anchor)
	else
		self.anchor.Transparency = 0
		fx:set(self.anchor, CF(self.pos) * self.rot, self.asize * ascale)
	end
	-- light ribbon behind it
	if fly or st == "slam" then table.insert(self.hist, 1, self.pos + V3(0, 0.5 * sin(self.real * 17), 0)) while #self.hist > 16 do table.remove(self.hist) end
	elseif #self.hist > 0 then table.remove(self.hist) end
	for i, p in ipairs(self.trail) do
		local a, b = self.hist[i], self.hist[i + 1]
		if a and b and (a - b).Magnitude > 0.05 then
			local w = 1.5 * (1 - i / 15)
			fx:set(p, CFrame.lookAt((a + b) / 2, b, abs((b - a).Unit.Y) > 0.98 and Vector3.xAxis or Vector3.yAxis) * ang(pi / 2, 0, 0), V3(w, (b - a).Magnitude * 1.05, w))
			p.Transparency, p.Color = 0.25 + 0.7 * i / 15, g:Lerp(WHITE, max(0, 0.6 - i * 0.08))
		else self:_hide(p) end
	end
	-- chain
	local tail = self.pos + self.rot * V3(0, 5.6 * ascale, 0)
	for i, p in ipairs(self.links) do
		if fly or st == "slam" then
			local z = i * 2.5
			local h = self.hist[min(#self.hist, 1 + floor(i / 4))] or self.pos
			p.Transparency = 0
			fx:set(p, CF(lerp(self.pos.X, h.X, 0.6) + sin(self.real * 9 + i * 0.5) * i * 0.07, self.pos.Y - 0.3 + cos(self.real * 7 + i * 0.4) * i * 0.05, self.pos.Z + 4 + z) * ang(pi / 2, i % 2 * pi / 2, 0), V3(0.8, 1.25, 1))
		elseif (st == "aim" or st == "ready") and i <= 7 then
			p.Transparency = 0
			fx:set(p, CF(tail:Lerp(L + V3(-1.5, 1, 2.6), i / 7) - V3(0, sin(i / 7 * pi) * 1.6, 0)) * ang(0.5, i % 2 * pi / 2, 0.9), V3(0.5, 0.75, 0.6))
		elseif (st == "hook" or st == "wait") and i <= 12 then
			p.Transparency = 0
			fx:set(p, CF(tail + V3(i * 0.5, i * 0.35 + 0.7 * sin(i * 0.5 + self.real * 3), i * 1.4)) * ang(1, i % 2 * pi / 2, 0.3), V3(0.75, 1.1, 0.95))
		else self:_hide(p) end
	end
	self:_stepDebris(dt)
	fx:update(dt)
	o.state, o.luck, o.flash, o.invert = self.st, self.luck, fx.flash, fx.invert
	o.bloom += fx.flash * 0.5
	if self.lastT and self.real - self.lastT < 1.1 then o.word = { r = self.lastR, n = self.lastHit, age = self.real - self.lastT } else o.word = nil end
	o.fov = fov
	o.cam = fx:shaken(CFrame.lookAt(eye, look) * ang(0, 0, roll), self.real)
	o.shake, o.manga, o.lights = fx.shake, fx.manga, fx.lights
	if st == "core" and self.hot then table.insert(o.lights, 1, { self.G + V3(0, 12, 6), self.hot, 60, 3 + 1.5 * sin(self.real * 22) }) elseif not self.gone and st ~= "aim" then table.insert(o.lights, 1, { self.pos + V3(0, 1, 3), g, 30, 0.8 }) end
	return result
end

---------------------------------------------------------------- the core
function Throw:_core(s, G, c1, c2, c3, f1, f2, rest)
	local fx, o, t, g, b = self.fx, self.out, self.t, self.g, self.b
	local rar = Islands.get(b.id).rarity
	local C = G + V3(0, 9, 0)
	local TF, TD = 1.95, 2.35 + rar * 0.24      -- when it lands, how long it charges
	if not self.core then
		self.core = { fx:mesh("b_core1", c1:Lerp(f1, 0.35), false), fx:mesh("b_core2", g, true), fx:mesh("b_core3", c2, false) }
		self.cn = { self.env.native("b_core1"), self.env.native("b_core2"), self.env.native("b_core3") }
		self.cy = { 8, 8.9, 10.7 }
	end
	local y, spin, size = -14, s * 0.8, 1
	local hot = g
	if s < 0.32 then
		self.pos, self.rot = rest.Position + V3(sin(self.real * 70) * 0.35, 0, 0), rest.Rotation
		fx.shake = max(fx.shake, 1.6)
	elseif self:_once("burst") then
		-- BURST: the ground explodes, the anchor is thrown away, the core flies into the sky
		self.gone = true
		self:_impact(6, 2) fx:kick(4, 0.12) fx.flash = 0.45
		self:_shatter(34, G, 46, f1:Lerp(DARK, 0.2), c1, 2.9, 74)
		local things = Map.Zones[Islands.Worlds[self.zone].id] -- things of this world fly out of the ground
		for i = 1, 9 do
			local e = things[6 + i % 2][i % #things[6 + i % 2] + 1]
			local a, v, up = i / 9 * 6.283, fx:rnd(16, 34), fx:rnd(48, 82)
			fx:burst(e[1], nil, 1.7, function(k) local q = k * 1.7 return CF(G + V3(cos(a) * v * q, max(1, up * q - 48 * q * q), sin(a) * v * q)) * ang(q * 5, q * 4, a), fx:dim(e[1], (6 + i % 3 * 2) * min(1, k * 9) * (1 - max(0, (k - 0.85) / 0.15))), 0 end, false)
		end
		fx:snd("boom", 1.3, 0.95)
		fx:burst("b_rod", g, 0.9, function(k) local w = 9 * (1 - k) ^ 2 + 0.1 return CF(G + V3(0, 90, 0)), V3(w, 180, w), 0.2 + k * 0.7 end)
		for i = 1, 3 do fx:ring(G + V3(0, 2 + i * 9, 0), i == 2 and WHITE or g, 20 + i * 5, 0.6 + i * 0.1) end
	end
	self.crater, self.craterT = 6, self.craterT or t
	self.flat = smooth((s - TF) / 0.2)
	local cam = {}
	if s >= 0.32 and s < TF then
		local k = (s - 0.32) / (TF - 0.32)
		y = k < 0.55 and outQuart(k / 0.55) * 74 or 74 * (1 - ((k - 0.55) / 0.45) ^ 2.6)
		spin = k * 13
		if self:_every("ctrail", 0.03) then local at = G + V3(0, y + 9, 0) fx:spark(at + V3(fx:rnd(-4, 4), -6, fx:rnd(-4, 4)), V3(fx:rnd(-5, 5), -8, fx:rnd(-5, 5)), fx:rnd() < 0.4 and WHITE or g, 1, 0.7, 10) end
		if k > 0.55 and self:_every("cfall", 0.02) then local at = G + V3(fx:rnd(-7, 7), y + 20, fx:rnd(-7, 7)) fx:burst("b_rod", fx:rnd() < 0.5 and WHITE or g, 0.22, function(q) return CF(at), V3(0.5 * (1 - q), 18, 0.5 * (1 - q)), q end) end
		self.grow = 0.1
	elseif s >= TF then
		local u = s - TF
		y = 0.4 * sin(u * 3)
		size = 1 + 0.35 * exp(-u * 9) * sin(u * 30)
		spin = 13 + u * 0.55
		if self:_once("land") then
			self:_impact(9, 2) fx:kick(5, 0.16) fx.flash, fx.invert = 0.5, 1
			self:_shatter(26, G, 52, f1:Lerp(DARK, 0.2), c1, 2.6, 52)
			fx:snd("slam", 1.4, 0.7) fx:snd("boom", 1, 1.2)
			for i = 1, 4 do fx:ring(G + V3(0, 0.6 + i, 0), i % 2 == 0 and WHITE or g, 34 + i * 15, 0.5 + i * 0.14) end
		end
		self.grow = 0.1 + 0.35 * outBack(u / 0.35)
		-- the multiplier climbs, every rarity step adds lightning
		local k = clamp01((u - 0.45) / TD)
		local tier = max(1, min(rar, 1 + floor(k * rar * 1.02)))
		hot = Islands.RarityInfo[tier].color
		o.mult = u < 0.2 and 0 or b.m ^ (k ^ 1.5)
		o.multK = k
		if tier > (self.tier or 0) then
			self.tier = tier
			o.multHit = self.real
			fx:kick(1.5 + tier * 0.25, 0.05) fx.flash = max(fx.flash, 0.3)
			fx:snd("beat", 1, 0.8 + tier * 0.1) fx:snd("thunder", 0.6, 1 + tier * 0.05)
			self.viewA = pi / 2 - (0.22 + u * 0.12) - 0.1
			Epic.ritual(self, G, C, tier, hot)
			fx:light(C + V3(0, 6, 8), hot, 60, 7, 0.5)
			for _ = 1, 1 + floor(tier / 3) do fx:bolt(C + V3(fx:rnd(-40, 40), 120, fx:rnd(-40, 10)), C + V3(0, 8, 0), hot, 1.6 + tier * 0.16, 3) end
			fx:ring(G + V3(0, 1, 0), hot, 40 + tier * 5, 0.7) fx:ring(C, hot, 22 + tier * 2, 0.45, ang(1.2, 0, 0.4)) fx:star(C, WHITE, 16, 0.2)
			fx:spray(C, 14 + tier * 2, 36, 40, hot, 1, 1, 50, tier % 2 == 0 and "fxstar" or "fxball")
			self:_shatter(4, G, 26, f1:Lerp(DARK, 0.2), c1, 1.6, 42)
		end
		if k < 1 then
			if self:_every("wind", 0.11) then local a, yy = fx:rnd() * 6, fx:rnd(0.5, 14) fx:burst("b_swirl", fx:rnd() < 0.4 and WHITE or hot, 0.55, function(q) local z = 44 - q * 20 return CF(G + V3(0, yy + q * 5, 0)) * ang(0, a - q * 7, 0), V3(z, 0.5, z), 0.25 + 0.75 * abs(q * 2 - 1) end) end
			if self:_every("rise", 0.03) then local a, r0 = fx:rnd() * 6.28, fx:rnd(6, 24) fx:spark(G + V3(cos(a) * r0, 0.5, sin(a) * r0), V3(-cos(a) * 5, fx:rnd(18, 42), -sin(a) * 5), fx:rnd() < 0.3 and WHITE or hot, fx:rnd(0.4, 1), 0.9, -10, fx:rnd() < 0.3 and "fxshard" or "fxball") end
			if self:_every("zap", 0.2 - k * 0.1) then local a = fx:rnd() * 6.28 fx:bolt(C + V3(cos(a) * 5, fx:rnd(-4, 9), sin(a) * 5), G + V3(cos(a) * fx:rnd(14, 30), 0.5, sin(a) * fx:rnd(14, 30)), hot, 0.5, 0) end
			if self:_every("dark", 0.14) then local a = fx:rnd() * 6 fx:burst("k_cloud_big", DARK:Lerp(hot, 0.12), 1, function(q) return CF(G + V3(cos(a) * (15 - q * 4), 3 + q * 17, sin(a) * 9 - 12)) * ang(0, a, 0), fx:dim("k_cloud_big", 9 * (0.5 + q)), 0.3 + q * 0.7 end, false) end
			fx.shake = max(fx.shake, 0.25 + k * 0.7)
		end
		Epic.spirit(self, G, u, k, hot, rar)
		-- silence, everything is sucked in
		local e = clamp01((u - 0.45 - TD) / 0.5)
		if e > 0 then
			if self:_once("suck") then fx:snd("suck", 1, 1) end
			size *= 1 - 0.35 * smooth(e)
			hot = hot:Lerp(WHITE, e)
			for _ = 1, 2 do
				local d = V3(fx:rnd(-1, 1), fx:rnd(-0.1, 1), fx:rnd(-1, 1)).Unit * fx:rnd(26, 44)
				fx:burst("b_rod", fx:rnd() < 0.4 and WHITE or hot, 0.22, function(q) local x = C + d * (1 - q * q) return CFrame.lookAt(x, C) * ang(pi / 2, 0, 0), V3(0.45, 9 * (1 - q) + 0.5, 0.45), 0 end)
			end
			o.dark = max(o.dark, 0.6 * smooth(e))
		end
		o.skyC, o.skyK = hot, smooth(u / 0.5) * min(0.95, 0.35 + tier * 0.1)
		o.dark = 0.12 + 0.04 * tier
		o.tint = WHITE:Lerp(hot, 0.14)
		o.bars = smooth(u / 0.4) * 0.8
		o.bloom = 0.55 + 0.3 * k
		self.big = o.mult
		if e >= 1 then self.done = "win" end
		cam.u, cam.k, cam.e = u, k, e
	end
	self.hot = s >= TF and hot or nil
	for i, p in ipairs(self.core) do
		p.Transparency = s < 0.32 and 1 or 0
		local pulse = i == 2 and 1 + 0.06 * sin(self.real * 14) or 1
		fx:set(p, CF(G + V3(0, y, 0)) * ang(sin(s * 2) * 0.05, spin, 0) * CF(0, (Throw.CoreY[i]) * size, 0), self.cn[i] * size * pulse)
	end
	self.core[2].Color = hot:Lerp(WHITE, 0.25)
	if s >= 0.32 then local r = (5 + sin(self.real * 25) * 0.4) * size fx:set(self.core0, CF(G + V3(0, y + 16.5 * size, 0)), V3(r, r, r) * 0.62) self.core0.Color, self.core0.Transparency = hot:Lerp(WHITE, 0.5), 0.45 else self:_hide(self.core0) end
	-- camera: from the ground up to the sky, then around the core
	if s < TF then
		local k = smooth((s - 0.1) / 0.45)
		self.ce = (G + V3(17, 9.5, 23)):Lerp(G + V3(9, 5, 40), k)
		self.cl = (G + V3(4.6, 5.5, -4)):Lerp(G + V3(0, 10 + max(0, y) * 0.78, 0), k)
		self.cf = lerp(58, 70, k)
	else
		local a = 0.22 + cam.u * 0.12
		local D = 38 - cam.k * 6 - cam.e * 7
		self.ce = G + V3(sin(a) * D, 13 + cam.k * 3, cos(a) * D)
		self.cl = G + V3(0, 10.5, 0)
		self.cf = 62 + 10 * exp(-cam.u * 5) - 9 * cam.e
	end
	return self.done
end
return Throw
