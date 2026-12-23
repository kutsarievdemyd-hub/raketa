--!nocheck
-- THROW AN ANCHOR! • Throw — кидок якоря від розкручування до перетягування.
-- Стани: aim (розкручуємо) → fly (летимо крізь світи) → dive → hook (3 удари) → wait → tug (перетягування) → end
-- Гра керує через :release(), :go(дані), :press(), :bite(дані), :tap(). Усе решта — анімація.
local Fx = require(script.Parent:WaitForChild("Fx"))
local Islands = require(script.Parent:WaitForChild("Islands"))
local Throw = {}
Throw.__index = Throw
local V3, CF, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, abs, min, max, floor, pi, exp = math.sin, math.cos, math.abs, math.min, math.max, math.floor, math.pi, math.exp
local hex, smooth, lerp, outBack, outQuart, clamp01, WHITE = Fx.hex, Fx.smooth, Fx.lerp, Fx.outBack, Fx.outQuart, Fx.clamp01, Fx.WHITE
local WLEN = 620 -- довжина одного світу в польоті
Throw.HookTime = { 1.35, 1.15, 0.95 }
Throw.Perfect, Throw.Good = 0.055, 0.17
local DARK = hex("0a0c1c")
local PART = { "fxstar", "fxpetal", "fxball", "fxshard" }

-- opts: anchor (номер), glow (колір), launch (центр круга), speed (швидка лебідка)
function Throw.new(env, opts)
	local self = setmetatable({ env = env, o = opts, fx = Fx.new(env, 3 + opts.anchor), st = "aim", t = 0, real = 0, spin = 0, L = opts.launch, steer = 0, x = 0, vx = 0, trail = {}, worlds = {}, ringsGot = 0, combo = 0, hits = 0, perfects = 0, hookI = 0, p = 0.4, links = {}, speed = opts.speed or 1,
		out = { cam = CF(), fov = 70, power = 0, bars = 0, flash = 0, invert = 0, bloom = 0.7, dark = 0, sky = nil, skyK = 0, state = "aim" } }, Throw)
	local fx = self.fx
	self.g = opts.glow
	self.name = "b_anchor" .. opts.anchor
	self.anchor = fx:mesh(self.name)
	for i = 1, 18 do self.links[i] = fx:mesh("fxlink", hex("8a96a8"), false) end
	self.aura = fx:mesh("fxball", self.g, true, 1)
	self.pos = self.L + V3(9, 10, 0)
	return self
end
function Throw:_state(s) self.st, self.s0, self.out.state = s, self.t, s end
function Throw:_chain(a, b, n, sag, thick)
	local s = thick or 1
	for i, p in ipairs(self.links) do
		if i <= n then
			local k0, k1 = (i - 1) / n, i / n
			local function at(k) return a:Lerp(b, k) - V3(0, sin(k * pi) * (sag or 0), 0) end
			local p0, p1 = at(k0), at(k1)
			p.Transparency = 0
			local d = (p1 - p0).Magnitude
			self.fx:set(p, CFrame.lookAt((p0 + p1) / 2, p1, abs((p1 - p0).Unit.Y) > 0.98 and Vector3.xAxis or Vector3.yAxis) * ang(pi / 2, (i % 2) * pi / 2, 0), V3(s, d * 0.62, s))
		else p.Transparency = 1 end
	end
end
-- відпустили: повертає якість кидка 0..1
function Throw:release()
	if self.st ~= "aim" then return end
	self.q = self.out.power
	self:_state("ready")
	self.fx:kick(1.2, 0.05)
	self.fx:snd("swing", 1.2, 0.8)
	return self.q
end
-- d: { dist = 0.. у світах (3.4 = третина четвертого світу), rings, seed }
function Throw:go(d)
	self.d = d
	self.P = max(420, d.dist * WLEN)
	self.D = min(12.5, 2.7 + 0.95 * d.dist ^ 0.82) / self.speed
	self.top = 58 + 6 * d.dist
	local r = Random and Random.new(d.seed or 1)
	self.rings = {}
	for i = 1, d.rings do
		local q = 0.1 + 0.82 * (i / (d.rings + 0.3))
		local rx = r and r:NextNumber(-1, 1) or sin(i * 2.7 + (d.seed or 1))
		self.rings[i] = { q = q, x = rx * 24, p = false }
	end
	self:_state("throwing")
end
function Throw:_path(q)
	return self.L + V3(0, 14 + self.top * sin(q * pi * 0.93), 0) - V3(0, 0, self.P * q)
end
function Throw:_enter(w)
	local fx, W = self.fx, Islands.Worlds[w]
	local z = self.L.Z - (w - 1) * WLEN
	local set = { parts = {}, w = w, z = z }
	local function own(p) table.insert(set.parts, p) return p end
	local col, sky2 = hex(W.pal[1][4]), hex(W.sky[2])
	set.gate = w > 1 and own(fx:mesh("fxring", sky2:Lerp(WHITE, 0.4), true)) or nil
	set.gate2 = w > 1 and own(fx:mesh("fxring", hex(W.fluid), true)) or nil
	-- справжні острови цього світу обабіч шляху
	local two = self.d.dist < 7
	for i = 1, two and 2 or 1 do
		local id = (w - 1) * 20 + ({ 14, 17, 11, 19, 16 })[(w + i * 2) % 5 + 1]
		local side = (i + w) % 2 == 0 and 1 or -1
		local base = CF(self.L.X + side * (66 + i * 8), self.L.Y + 4 + (i * 37 + w * 23) % 40, z - WLEN * (i - 0.35) / (two and 2 or 1.4)) * ang(0, side * -0.9 + 0.3, 0)
		for _, it in ipairs(self.env.island(Islands.get(id))) do
			fx.parts[it.part] = true
			own(it.part)
			if it.tr then it.part.Transparency = it.tr end
			fx:set(it.part, base * CF(it.cf.Position * 1.25) * it.cf.Rotation, it.size * 1.25)
		end
	end
	self.worlds[w] = set
end
function Throw:_leave(w) local s = self.worlds[w] if s then for _, p in ipairs(s.parts) do self.fx:drop(p) end self.worlds[w] = nil end end
function Throw:_sea(at, k, spin, col)
	local fx = self.fx
	if not self.puffs then
		self.puffs = {}
		for i = 1, 58 do local q = i / 58 table.insert(self.puffs, { p = fx:mesh("k_cloud_big", col, false), a = i * 2.399, r = 13 + q * 108, s = 20 + q * 46 + fx:rnd(0, 12), y = (q - 0.4) * 20, sp = 2.4 / (0.35 + q * 1.8), d = fx:dim("k_cloud_big", 1) }) end
	end
	for i, p in ipairs(self.puffs) do
		local a = p.a + spin * p.sp
		local r = p.r * (1 + (1 - k) * 0.9 + (self.st == "tug" and self.p * 0.45 or self.st == "win" and 0.5 or 0)) + (self.st == "tug" and self.p * 20 or 0)
		fx:set(p.p, CF(at + V3(cos(a) * r, p.y + sin(self.real * 1.4 + i) * 1.4, sin(a) * r)) * ang(0, -a, 0), p.d * p.s)
		p.p.Color = col
	end
end
function Throw:press() -- удар під час hook
	if self.st ~= "hook" or self.hookHit then return end
	local fx, q = self.fx, self.hk or 0
	local e = abs(q - 0.8)
	local r = e <= Throw.Perfect and 2 or e <= Throw.Good and 1 or 0
	self.hookHit, self.hookR = self.t, r
	local at = self.pos
	if r > 0 then
		self.hits += 1
		if r == 2 then self.perfects += 1 end
		local c = r == 2 and hex("ffe14a") or hex("7dffb0")
		fx:kick(r == 2 and 2.6 or 1.5, r == 2 and 0.13 or 0.06)
		if r == 2 then fx.invert = 1 end
		fx.flash = max(fx.flash, r == 2 and 0.45 or 0.2)
		for i = 1, r + 1 do fx:ring(at + V3(0, 2 + i, 0), i % 2 == 0 and WHITE or c, 34 + i * 20, 0.5 + i * 0.12) end
		fx:star(at + V3(0, 5, 0), WHITE, 22 + r * 12, 0.28)
		fx:spray(at, 8 + r * 8, 34, 60, c, 1.2, 1, 80, r == 2 and "fxstar" or "fxball")
		fx:puff(at, 9, 34, 12, self.sea or WHITE, 0.9)
		if r == 2 then fx:bolt(at + V3(fx:rnd(-30, 30), 150, -20), at, c, 2.6, 2) end
		fx:snd("hit", 1, r == 2 and 1.25 or 0.95)
	else
		fx:kick(0.6) fx:snd("fail", 0.6, 1)
		fx:puff(at, 5, 16, 8, DARK:Lerp(WHITE, 0.4), 0.8)
	end
	return r
end
-- b: { id = острів, ratio = наскільки він сильніший, color = колір рідкості }
function Throw:bite(b)
	self.b = b
	local list = self.env.island(Islands.get(b.id))
	self.shape = {}
	for _, it in ipairs(list) do
		if it.role == "land" then it.part.Color = DARK self.fx.parts[it.part] = true table.insert(self.shape, it) else it.part:Destroy() end
	end
	self:_state("tug")
	self.fx:kick(2.6, 0.12)
	self.fx.flash, self.fx.invert = 0.5, 1
	self.fx:snd("boom", 1, 0.7)
end
function Throw:tap()
	if self.st ~= "tug" then return end
	self.p = min(1, self.p + 0.075 / max(0.35, self.b.ratio) ^ 0.45)
	self.tapT = self.t
	self.fx:kick(0.45)
	self.fx:snd("tap", 0.5, 0.8 + self.p * 0.7)
	self.fx:spark(self.pos + V3(0, 8, 0), V3(self.fx:rnd(-1, 1) * 40, 30, self.fx:rnd(-1, 1) * 40), hex("ffd98a"), 0.9, 0.5, 70)
end

function Throw:step(rdt)
	local fx, o, L, g = self.fx, self.out, self.L, self.g
	local dt = fx:begin(rdt)
	self.real += rdt
	self.t += dt
	local t = self.t
	local s = t - (self.s0 or 0)
	local st = self.st
	local eye, look, fov = nil, nil, 70
	o.dark, o.bars = 0, 0
	local whirl = st == "aim" or st == "ready"
	if whirl then
		-- розкручування: чим довше, тим швидше
		local fast = smooth(t / 2.4)
		self.spin += dt * (5 + fast * 11)
		if st == "aim" then local w = (t * (0.75 + 0.35 * fast)) % 2 o.power = w < 1 and w or 2 - w end
		local a, R = self.spin, 8.5 + fast * 2.5
		local hand = L + V3(0, 7.2, 0)
		self.pos = hand + V3(cos(a) * R, 1.5 + sin(a) * 2.2, sin(a) * R)
		local out = (self.pos - hand).Unit
		local face = CFrame.lookAt(self.pos, self.pos + V3(-sin(a), 0, cos(a)), -out)
		fx:set(self.anchor, face, 0.62)
		self:_chain(hand, self.pos - out * 3.4, 6, 0.3, 1)
		o.spin = a
		self.acc = (self.acc or 0) + dt * (10 + fast * 34)
		while self.acc > 1 do
			self.acc -= 1
			local p0 = self.pos + out * 2.6
			fx:burst("fxball", fx:rnd() < 0.3 and WHITE or g, 0.32, function(k) local q = (0.5 + fast * 1.1) * (1 - k) return CF(p0), V3(q, q, q), k * 0.6 end)
		end
		if self:_every("wind", 0.42 - fast * 0.2) then fx:burst("fxring", WHITE:Lerp(g, 0.6), 0.55, function(k) local r = 6 + outQuart(k) * (6 + fast * 5) return CF(L + V3(0, 1 + k * 9 * fast, 0)) * ang(0.1 * sin(a), 0, 0.1 * cos(a)), V3(r, 4 + 5 * fast, r), 0.25 + k * 0.7 end) if fast > 0.6 then fx:puff(L, 4, 17, 2.6, WHITE:Lerp(DARK, 0.15), 0.6) end fx:snd("swing", 0.35, 0.8 + fast * 0.7) end
		if fast > 0.7 and o.power > 0.9 and self:_every("arc", 0.2) then fx:bolt(self.pos, L + V3(fx:rnd(-11, 11), 1, fx:rnd(-11, 11)), g, 0.45, 1) end
		eye, look = L + V3(3 + sin(t * 0.7) * 2, 12 - fast * 4.5, 23 - fast * 2), L + V3(0, 9.5 + fast * 2, -8)
		fov = 68 + fast * 6 + (st == "aim" and o.power * 5 or 0)
		o.sky = nil o.skyK = 0
		if st == "ready" then fov -= 9 * smooth(s / 0.35) end
	elseif st == "throwing" then -- ривок і вистріл
		if not self.shot and s > 0.16 then
			self.shot = true
			fx:kick(4, 0.13) fx.flash, fx.invert = 0.7, 1
			local p = L + V3(0, 12, -4)
			for i = 1, 4 do fx:ring(p, i % 2 == 0 and WHITE or g, 26 + i * 20, 0.5 + i * 0.13, ang(pi / 2, 0, 0) * ang(0.2 * i, 0, 0)) end
			fx:star(p, WHITE, 46, 0.35) fx:puff(L, 14, 52, 12, WHITE, 1.1) fx:spray(L, 18, 55, 50, g, 1.4, 1, 80, "fxshard")
			fx:snd("boom", 1.2, 1.2) fx:snd("throw", 1.4, 0.9)
		end
		local k = clamp01((s - 0.16) / 0.5)
		self.pos = self:_path(0):Lerp(self:_path(0.05), k * k) + V3(0, (1 - k) * 2, 0)
		fx:set(self.anchor, CF(self.pos) * ang(-pi / 2 - 0.2, 0, t * 18), 0.62 + k * 0.6)
		self:_chain(L + V3(0, 7, 0), self.pos, 14, 2, 1)
		eye, look = L + V3(-13, 5, -36):Lerp(V3(-17, 10, -46), k), self.pos:Lerp(L + V3(0, 9, 0), 0.45 * (1 - k))
		fov = 62 + k * 34
		if s > 0.72 then self:_state("fly") self.f0 = 0.05 fx.flash = 0.35 end
	elseif st == "fly" then
		local u = clamp01(s / self.D)
		local q = self.f0 + (1 - self.f0) * (1 - (1 - u) ^ 1.3)
		local base = self:_path(q)
		self.vx += ((self.steer * 28 - self.x) * 26 - self.vx * 8.5) * dt
		self.x += self.vx * dt
		self.pos = base + V3(self.x, 0, 0)
		local ahead = self:_path(min(1.02, q + 0.015)) - base
		if ahead.Magnitude < 0.01 then ahead = V3(0, -1, -1) end
		local face = CFrame.lookAt(self.pos, self.pos + ahead) * ang(0, 0, -self.vx * 0.012)
		fx:set(self.anchor, face * ang(-pi / 2, 0, 0) * ang(0, t * 9, 0), 1.25)
		local vel = self.P / self.D * 1.3 * (1 - u) ^ 0.3
		-- вогняний хвіст: ядро + дві спіралі
		local back = -ahead.Unit
		self:_chain(self.pos + back * 8, self.pos + back * 70, 14, 0, 1)
		fx:set(self.aura, CF(self.pos) * face.Rotation, V3(7.4, 7.4, 9) * (1 + 0.06 * sin(t * 40)))
		self.aura.Color, self.aura.Transparency = g, 0.94
		table.insert(self.trail, 1, self.pos + back * 5)
		if #self.trail > 16 then table.remove(self.trail) end
		self.tp = self.tp or {}
		for i = 1, 45 do self.tp[i] = self.tp[i] or fx:mesh("b_rod", g:Lerp(WHITE, i % 3 == 0 and 0.7 or 0.1), true, 1) end
		for i = 1, 15 do
			local a, b = self.trail[i], self.trail[i + 1]
			for j = 0, 2 do
				local p = self.tp[(i - 1) * 3 + j + 1]
				if b and (a - b).Magnitude > 0.05 then
					local function off(n) local w = t * 13 - n * 0.55 + j * pi return j == 0 and Vector3.zero or V3(cos(w), sin(w), 0) * (2.6 + n * 0.5) end
					local p0, p1 = a + off(i), b + off(i + 1)
					local w = (j == 0 and 2.2 or 0.7) * (1 - i / 16)
					fx:set(p, CFrame.lookAt((p0 + p1) / 2, p1) * ang(pi / 2, 0, 0), V3(w, (p1 - p0).Magnitude * 1.15, w))
					p.Transparency = (j == 0 and 0.45 or 0.15) + 0.55 * i / 16
				else p.Transparency = 1 end
			end
		end
		-- світи: будуємо попереду, прибираємо позаду
		local wpos = self.P * q / WLEN
		local cur = min(floor(wpos) + 1, #Islands.Worlds)
		local last = min(#Islands.Worlds, floor(self.d.dist) + 1)
		if not self.built then self.built = 0 end
		if self.built < min(last, floor(wpos + 1.25) + 1) then self.built += 1 self:_enter(self.built) end
		for w in pairs(self.worlds) do if w < wpos - 0.35 then self:_leave(w) break end end
		if cur ~= self.cur then
			self.cur = cur
			o.world, o.worldAt = cur, t
			if cur > 1 then
				local c = hex(Islands.Worlds[cur].sky[2])
				fx.flash = max(fx.flash, 0.38) fx:kick(1.8, 0.04)
				for i = 1, 3 do fx:ring(self.pos - V3(0, 0, i * 6), i == 2 and WHITE or c, 50 + i * 26, 0.7, ang(pi / 2, 0, 0)) end
				fx:snd("gate", 0.9, 0.9 + cur * 0.03)
			end
		end
		for w, set in pairs(self.worlds) do
			if set.gate then
				local gp = V3(L.X, self:_path(clamp01((w - 1) * WLEN / self.P)).Y, set.z)
				local r = 46 + 2 * sin(t * 6)
				fx:set(set.gate, CF(gp) * ang(pi / 2, 0, 0) * ang(0, t, 0), V3(r, r * 3, r))
				fx:set(set.gate2, CF(gp) * ang(pi / 2 + 0.25 * sin(t * 3), 0.25 * cos(t * 3), 0), V3(r * 1.16, r * 1.6, r * 1.16))
			end
		end
		-- небесні кільця
		for i, r in ipairs(self.rings) do
			local ahead2 = r.q - q
			if not r.p and not r.gone and ahead2 < 520 / self.P and ahead2 > 0 then r.p = fx:mesh("fxring", hex("ffd23a"), true) end
			if r.p then
				local at = self:_path(r.q) + V3(r.x, 0, 0)
				fx:set(r.p, CF(at) * ang(pi / 2, 0, 0) * ang(0, 0, sin(t * 3 + i) * 0.25), V3(10, 26, 10))
				if ahead2 <= 0 then
					fx:drop(r.p) r.p, r.gone = nil, true
					if abs(self.x - r.x) < 11.5 then
						self.ringsGot += 1 self.combo += 1
						o.ringAt, o.rings, o.combo = t, self.ringsGot, self.combo
						fx:ring(self.pos, hex("ffe98a"), 26, 0.4, ang(pi / 2, 0, 0))
						for _ = 1, 7 do fx:spark(self.pos, V3(fx:rnd(-30, 30), fx:rnd(-20, 34), -vel * 0.8), hex("ffd23a"), 1.4, 0.6, 20, "fxstar") end
						fx:snd("coin", 0.7, 0.9 + min(self.combo, 12) * 0.07)
					else self.combo = 0 end
				end
			end
		end
		-- швидкість: лінії вітру, хмари під нами, частинки світу
		local W = Islands.Worlds[cur]
		local c3, c2 = hex(W.sky[3]), hex(W.sky[2])
		self.acc = (self.acc or 0) + dt * 40
		while self.acc > 1 do
			self.acc -= 1
			local a, r = fx:rnd() * 6.28, fx:rnd(16, 60)
			local p0 = self.pos + V3(cos(a) * r, sin(a) * r, -90)
			local len = 12 + vel * 0.05
			fx:burst("fxbeam", WHITE:Lerp(c3, 0.3), 0.4, function(k) return CF(p0 + V3(0, 0, k * 70)) * ang(pi / 2, 0, 0), V3(0.22, len, 0.22), 0.5 end)
			if fx:rnd() < 0.3 then
				local s0, p1, kind = fx:rnd(0.8, 2), self.pos + V3(fx:rnd(-70, 70), fx:rnd(-30, 40), -fx:rnd(120, 200)), PART[cur % 4 + 1]
				fx:burst(kind, hex(W.pal[cur % #W.pal + 1][4]), 0.9, function(k) return CF(p1 + V3(0, 0, k * 30)) * ang(k * 9, k * 7, 0), V3(s0, s0, s0), 0 end)
			end
		end
		self.sea2 = self.sea2 or {}
		for i = 1, 34 do
			local p = self.sea2[i]
			if not p then p = { p = fx:mesh("k_cloud_big", WHITE, false), x = fx:rnd(-240, 240), z = fx:rnd(0, 520), y = fx:rnd(-16, 10), s = fx:rnd(50, 120) } self.sea2[i] = p end
			local z = self.pos.Z + 60 - ((p.z - self.pos.Z) % 520 + 520) % 520
			fx:set(p.p, CF(L.X + p.x, L.Y - 92 + p.y, z) * ang(0, p.x, 0), fx:dim("k_cloud_big", p.s))
			p.p.Color = c3:Lerp(c2, 0.55)
		end
		local nk = smooth((wpos % 1 - 0.9) / 0.1)
		local N = Islands.Worlds[min(cur + 1, last)]
		o.sky = { hex(W.sky[1]):Lerp(hex(N.sky[1]), nk), c2:Lerp(hex(N.sky[2]), nk), c3:Lerp(hex(N.sky[3]), nk):Lerp(c2, 0.4) }
		o.night, o.skyK, o.prog = W.night, smooth(s / 0.4), q
		self.sea = c3
		eye = self.pos + V3(-self.x * 0.35 - self.vx * 0.05, 15, 30) + V3(sin(t * 1.1) * 3, 0, 0)
		look = self.pos + V3(self.vx * 0.12, 1, -34)
		fov = 64 + 16 * (1 - u) + (o.ringAt and 6 * exp(-(t - o.ringAt) * 6) or 0)
		if s < 0.3 then eye = eye + V3(0, 5, 14) * (1 - s / 0.3) end
		if u >= 1 then
			self:_state("dive")
			self.from, self.to = self.pos, self.pos + V3(0, -96, -70)
			for w in pairs(self.worlds) do if w ~= cur then self:_leave(w) end end
			for _, p in ipairs(self.sea2) do fx:drop(p.p) end
			for _, r in ipairs(self.rings) do if r.p then fx:drop(r.p) end end
			for _, p in ipairs(self.tp) do p.Transparency = 1 end
			fx:snd("throw", 1, 0.6)
		end
	elseif st == "dive" then
		local k = clamp01(s / 0.85)
		local e = k < 0.45 and k * 0.35 or 0.1575 + ((k - 0.45) / 0.55) ^ 2 * 0.8425 -- завмер у повітрі й рухнув
		self.pos = self.from:Lerp(self.to, e)
		fx:set(self.anchor, CF(self.pos) * ang(-0.5 * (1 - k), t * (3 + k * 14), 0), 1.3 + k * 0.9)
		fx:set(self.aura, CF(self.pos), V3(8, 14, 8) * (1 + k)) self.aura.Transparency = 0.78
		self:_chain(self.pos + V3(0, 9, 0), self.pos + V3(0, 130, 40), 18, 0, 1.8)
		self:_sea(self.to, smooth(k), t, self.sea:Lerp(DARK:Lerp(g, 0.3), 0.7 * k))
		fx:spark(self.pos + V3(0, 10, 0), V3(fx:rnd(-10, 10), 40, fx:rnd(-10, 10)), g, 1.8, 0.5, 0)
		eye = self.from:Lerp(self.to, 0.5) + V3(30 * (1 - k) + 6, 34, 66)
		look, fov = self.pos, 74 - k * 14
		o.bars = k
		if k >= 1 then
			fx:kick(5, 0.16) fx.flash, fx.invert = 0.9, 1
			for i = 1, 5 do fx:ring(self.to + V3(0, i * 1.5, 0), i % 2 == 0 and WHITE or g, 40 + i * 26, 0.6 + i * 0.17) end
			fx:ring(self.to, WHITE, 130, 1.3, nil, "fxdisc") fx:star(self.to + V3(0, 6, 0), WHITE, 70, 0.4)
			fx:puff(self.to, 20, 90, 22, self.sea, 1.5) fx:spray(self.to, 26, 60, 120, g, 1.8, 1.5, 110) fx:spray(self.to, 14, 26, 150, WHITE, 2.2, 1.6, 120)
			fx:burst("fxbeam", g, 0.9, function(q) local w = 20 * (1 - q) ^ 2 + 0.1 return CF(self.to + V3(0, 90, 0)), V3(w, 230, w), 0.2 + q * 0.7 end)
			fx:snd("boom", 1.4, 0.9) fx:snd("splash", 1.3, 0.8)
			for w in pairs(self.worlds) do self:_leave(w) end
			self.at = self.to
			self:_state("hook") self.hookI, self.hookT = 1, t + 0.75
		end
	elseif st == "hook" or st == "wait" or st == "tug" or st == "lose" or st == "win" then
		local at = self.at
		local deep = 0
		local seaC = DARK:Lerp(g:Lerp(self.sea or WHITE, 0.4), 0.34)
		if self.b then seaC = seaC:Lerp(self.b.color, 0.22 + 0.2 * self.p) end
		self:_sea(at, 1, t * (st == "tug" and 1.9 or 1.2), seaC)
		o.sky = { hex("04050f"), hex("0b0d24"), hex("1a1c48"):Lerp(self.b and self.b.color or g, 0.25) }
		o.skyK, o.dark, o.bars = 1, 0.5, 1
		o.tint = WHITE:Lerp(self.b and self.b.color or g, 0.15)
		self.aura.Color = self.b and self.b.color or g
		if st == "hook" then
			local T = Throw.HookTime[self.hookI]
			local k = clamp01((t - self.hookT) / T)
			self.hk = k
			if not self.hookHit and t >= self.hookT and k >= 1 then self:press() end
			local r0 = 9.5 -- нерухоме коло-мішень, а велике стискається до нього
			local R = r0 * (1 + (0.8 - k) * 4.2)
			self.tr, self.mr = self.tr or fx:mesh("fxring", WHITE, true), self.mr or fx:mesh("fxring", hex("ffe14a"), true)
			local on = t >= self.hookT and not self.hookHit
			fx:set(self.tr, CF(at + V3(0, 7, 0)), V3(r0, 26, r0)) self.tr.Transparency = on and 0.05 or 0.6
			fx:set(self.mr, CF(at + V3(0, 7, 0)) * ang(0, t * 2, 0), V3(max(R, 1.2), 34, max(R, 1.2))) self.mr.Transparency = on and 0 or 1
			local near = abs(k - 0.8) <= Throw.Good
			self.mr.Color = near and hex("7dffb0") or g
			o.hook = on and { i = self.hookI, k = k, near = near } or nil
			deep = self.hits * 2.5 + (self.hookHit and -7 * exp(-(t - self.hookHit) * 7) * (self.hookR > 0 and 1 or 0.2) or 3 * k)
			if self.hookHit and t - self.hookHit > 0.55 then
				self.hookHit = nil
				self.hookI += 1
				if self.hookI > 3 then self.tr.Transparency, self.mr.Transparency = 1, 1 self:_state("wait") o.hook = nil else self.hookT = t + 0.12 end
			end
		else deep = self.hits * 2.5 end
		local tug = 0
		if st == "tug" then
			self.p = clamp01(self.p - dt * (0.06 + 0.09 * min(self.b.ratio, 2.4)) * (1 + max(0, s - 9) * 0.08) * (s < 0.7 and 0 or 1))
			tug = 1
			if self:_every("roar", 0.85 - self.p * 0.4) then
				local a = fx:rnd() * 6.28
				fx:bolt(at + V3(cos(a) * 60, 150, sin(a) * 60 - 30), at + V3(cos(a) * 34, 2, sin(a) * 34), self.b.color, 1.8 + self.p * 1.6, 2)
				fx:ring(at, self.b.color, 60 + 40 * self.p, 0.8) fx:puff(at, 7, 50, 14, seaC, 1)
				fx:kick(0.7 + self.p) fx:snd("thunder", 0.5, 0.9 + self.p * 0.4)
			end
			if self.p >= 0.97 then
				self:_state("win") fx.flash = 1 fx:kick(4, 0.12) fx:snd("boom", 1.3, 1)
				for i = 1, 4 do fx:ring(at + V3(0, 10, 0), i % 2 == 0 and WHITE or self.b.color, 60 + i * 24, 0.8, ang(i, 0, i * 2)) end
			elseif self.p <= 0 then
				self:_state("lose") fx.flash = 0.6 fx.invert = 1 fx:kick(3, 0.12) fx:snd("fail", 1.2, 0.7)
				fx:spray(at + V3(0, 26, 0), 26, 70, 60, hex("aab4c4"), 1.8, 1.4, 90, "fxshard")
			end
		end
		o.p = self.p
		local shake = (tug + (st == "wait" and 0.4 or 0)) * (0.4 + self.p * 0.9)
		local jig = V3(sin(self.real * 47), 0, cos(self.real * 53)) * 0.5 * shake
		local lift = st == "tug" and smooth(self.p) * 34 or st == "win" and 34 + s * 60 or 0
		local yank = self.tapT and 3 * exp(-(t - self.tapT) * 9) or 0
		if st == "lose" then
			local k = min(s, 1.4)
			self.pos = at + V3(0, k * 60, k * 50)
			self:_chain(self.pos + V3(0, 9, 0), self.pos + V3(sin(t * 9) * 12, 100, 40), 18, -10 * sin(t * 12), 1.8)
			fx:set(self.anchor, CF(self.pos) * ang(t * 7, 0, t * 5), 2.2) self.aura.Transparency = 1
			for _, it in ipairs(self.shape) do fx:set(it.part, CF(at + V3(0, -34 - k * 40, 0)) * CF(it.cf.Position) * it.cf.Rotation, it.size) end
			if s > 1.4 then o.done = "lose" end
		else
			self.pos = at + V3(0, 3 - deep + lift + yank, 0) + jig
			fx:set(self.anchor, CF(self.pos) * ang(0.05 * sin(self.real * 40) * shake, t * 0.8, 0), 2.2)
			self:_chain(self.pos + V3(0, 12, 0), at + V3(10, 170, 90), 18, 0, 1.9)
			local gr = (7 + self.hits * 2.4 + (self.b and 17 * self.p or 0)) * (1 + 0.08 * sin(t * 9))
			fx:set(self.aura, CF(at + V3(0, -9, 0)), V3(gr, gr, gr)) self.aura.Transparency = 0.45
			if self.shape then
				local y = -30 + lift * 0.95 + yank
				for _, it in ipairs(self.shape) do fx:set(it.part, CF(at + V3(0, y, 0) + jig) * ang(0, t * 0.25, 0.03 * sin(self.real * 31) * shake) * CF(it.cf.Position) * it.cf.Rotation, it.size) end
			end
			if st == "win" and s > 0.4 then o.done = "win" end
		end
		if fx:rnd() < 0.5 then local a = fx:rnd() * 6.28 fx:spark(at + V3(cos(a) * 16, -4, sin(a) * 16), V3(-sin(a) * 14, fx:rnd(20, 50), cos(a) * 14), self.aura.Color, 1, 1.1, 10) end
		local a = 0.5 + t * 0.12
		if st == "tug" or st == "win" or st == "lose" then
			local k = smooth(s / 0.6)
			eye = at + V3(sin(a) * lerp(70, 92, k), lerp(52, 17 + self.p * 12, k), cos(a) * lerp(70, 92, k))
			look, fov = at + V3(0, 6 + lift * 0.7, 0), 58 + self.p * 6 - yank
		else
			eye, look = at + V3(sin(a) * 62, 50, cos(a) * 62), at + V3(0, 3, 0)
			fov = 56 - (o.hook and o.hook.k * 7 or 0) + (self.hookHit and 7 * exp(-(t - self.hookHit) * 8) or 0)
		end
	end
	if fx.live then fx:update(dt) end
	o.flash, o.invert = fx.flash, fx.invert
	o.bloom = (st == "fly" and 0.35 or 0.62) + fx.flash * 0.6
	if eye then
		local c = CFrame.lookAt(eye, look)
		if self.lastCam and st ~= "aim" and (eye - self.lastCam.Position).Magnitude < 60 and st ~= "fly" then c = self.lastCam:Lerp(c, min(1, rdt * 11)) end
		self.lastCam = c
		o.cam = fx:shaken(c, self.real)
		o.fov = fov
	end
	return o.done
end
function Throw:_every(key, gap)
	self.ev = self.ev or {}
	if self.t >= (self.ev[key] or 0) then self.ev[key] = self.t + gap return true end
	return false
end
function Throw:destroy() self.fx:destroy() end
return Throw
