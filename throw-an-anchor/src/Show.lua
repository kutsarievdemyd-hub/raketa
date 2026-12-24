--!nocheck
-- THROW AN ANCHOR! • Show — the big cinematics:
--   Show.Omen : a rare SPECIAL THROW (golden, thunder, meteor, kraken, galaxy), every one with its own scene
--   Show.Odds : black silhouettes and "1 IN 7,048,376" before the island is revealed
local Fx = require(script.Parent:WaitForChild("Fx"))
local Islands = require(script.Parent:WaitForChild("Islands"))
local Epic = require(script.Parent:WaitForChild("Epic"))
local Show = {}
local V3, CF, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, max, min, floor, pi, exp = math.sin, math.cos, math.max, math.min, math.floor, math.pi, math.exp
local clamp01, smooth, lerp, outBack, outQuart, hex = Fx.clamp01, Fx.smooth, Fx.lerp, Fx.outBack, Fx.outQuart, Fx.hex
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

---------------------------------------------------------------- SPECIAL THROW
local Omen = {}
Omen.__index = Omen
Show.STEP = 0.55  -- one banner
Show.SCENE = 2.9  -- the scene itself
-- list: all special throws up to the one we got (weakest first)
function Show.Omen(fx, L, list)
	local self = setmetatable({ fx = fx, L = L, list = list, def = list[#list], n = #list, fired = {}, own = {}, out = {} }, Omen)
	self.STEP = min(Show.STEP, 3.3 / self.n)
	self.T1 = self.STEP * self.n
	self.T = self.T1 + Show.SCENE
	return self
end
function Omen:_once(k) if not self.fired[k] then self.fired[k] = true return true end return false end
function Omen:_every(k, s, dt) if s >= (self.fired[k] or 0) then self.fired[k] = s + dt return true end return false end
function Omen:_prop(name, color, neon) local p = self.fx:mesh(name, color, neon) table.insert(self.own, p) return p end
function Omen:done() for _, p in ipairs(self.own) do self.fx:drop(p) end self.own = {} end
function Omen:_rays(at, color, s, k, n, len) -- light rays that turn slowly
	if not self.rays then self.rays = {} for i = 1, n do self.rays[i] = self:_prop("b_rod", color, true) end end
	for i, p in ipairs(self.rays) do
		local a = i / n * 2 * pi + s * 0.5
		local d = V3(cos(a), sin(a), 0)
		local l = len * k * (0.75 + 0.25 * sin(s * 5 + i * 2))
		p.Transparency = 0.45 + 0.3 * (i % 2)
		self.fx:set(p, CFrame.lookAt(at + d * (l / 2 + 5), at + d * 100) * ang(pi / 2, 0, 0), V3(i % 2 == 0 and 8 or 4, l + 0.1, 0.3))
	end
end
-- s: seconds since the start; head: where the anchor is
function Omen:step(s, head)
	local fx, L, o = self.fx, self.L, self.out
	local i = min(self.n, floor(s / self.STEP) + 1)
	local u = clamp01((s - self.T1) / Show.SCENE)
	local def = s < self.T1 and self.list[i] or self.def
	local c, key = def.color, self.def.key
	o.i, o.def, o.final = i, def, s >= self.T1 - self.STEP
	-- 1. the banner climbs, each step has a stronger magic circle
	if self.lastI ~= i then
		self.lastI = i o.at = s
		fx:kick(1 + i * 0.5, 0.04) fx.flash = max(fx.flash, 0.2 + i * 0.07) fx:snd("beat", 1.1, 0.8 + i * 0.14) fx:snd("gate", 0.7, 0.8 + i * 0.1)
		fx:ring(L + V3(0, 0.8, 0), c, 13 + i * 4, 0.6) fx:ring(head, c, 9 + i * 3, 0.45, ang(1.2, 0, 0.3))
		fx:spray(L + V3(0, 2, 0), 8 + i * 3, 20, 34, c, 0.7, 0.8, 30, i % 2 == 0 and "fxstar" or "fxball")
	end
	if not self.circ then self.circ = {} for q = 1, 3 do self.circ[q] = self:_prop(q == 2 and "b_swirl" or "fxring", c, true) end self.gear = self:_prop("fxring", c, true) end
	for q, p in ipairs(self.circ) do
		local z = (8 + q * 3.4) * outBack(s / 0.35) * (1 + 0.05 * sin(s * 9 + q))
		p.Color, p.Transparency = q == 2 and c:Lerp(WHITE, 0.4) or c, 0.15
		fx:set(p, CF(L + V3(0, 0.7 + q * 0.15, 0)) * ang(0, s * (q % 2 == 0 and -3 or 2), 0), V3(z, q == 2 and 0.3 or 0.5, z))
	end
	local z = 12 + i * 1.6
	self.gear.Color, self.gear.Transparency = c, 0.25
	fx:set(self.gear, CF(L + V3(0, 9, -7)) * ang(pi / 2, 0, s), V3(z, 0.5, z))
	if self:_every("up", s, 0.03) then
		local a, r = fx:rnd() * 6.283, fx:rnd(4, 15)
		fx:spark(L + V3(cos(a) * r, 0.5, sin(a) * r), V3(-cos(a) * 4, fx:rnd(16, 34), -sin(a) * 4), fx:rnd() < 0.3 and WHITE or c, fx:rnd(0.3, 0.7), 0.8, -12, fx:rnd() < 0.3 and "fxshard" or "fxball")
	end
	-- 2. the scene of the throw
	if s >= self.T1 then
		if self:_once("name") then o.nameAt = s fx:kick(3, 0.12) fx.flash, fx.invert = 0.6, 0.8 fx:snd("boom", 1.2, 1) fx:snd("title", 0.8, 1.1) fx:star(head, WHITE, 22, 0.3) fx:light(head, c, 60, 8, 0.7) end
		local k = smooth(u / 0.25)
		if key == "golden" then
			self:_rays(L + V3(0, 9, -16), hex("ffd024"), s, k, 14, 46)
			if self:_every("coin", s, 0.035) then
				local a0, r, sp = fx:rnd() * 6.283, fx:rnd(7, 13), fx:rnd(5, 8)
				fx:burst("d_coin", nil, 1.3, function(q) local a = a0 + q * sp return CF(L + V3(cos(a) * r * (1 - q * 0.5), q * q * 26, sin(a) * r * (1 - q * 0.5))) * ang(q * 14, a, 0), fx:dim("d_coin", 2.2 * min(1, q * 8)), 0 end, false)
			end
			if self:_every("bar", s, 0.4) then fx:ring(L + V3(0, 1, 0), hex("fff2a0"), 22, 0.6) end
		elseif key == "thunder" then
			if not self.clouds then self.clouds = {} for q = 1, 9 do self.clouds[q] = self:_prop("k_cloud_big", hex("2b2f55"), false) end end
			for q, p in ipairs(self.clouds) do local a = q / 9 * 2 * pi + s * 0.9 fx:set(p, CF(L + V3(cos(a) * 21, 30 - k * 3 + sin(s * 2 + q) * 1.5, sin(a) * 21 - 10)) * ang(0, -a, 0), fx:dim("k_cloud_big", 26 * outBack(k))) end
			if self:_every("bolt", s, 0.16) then
				fx:bolt(L + V3(fx:rnd(-16, 16), 34, fx:rnd(-26, 4)), head, fx:rnd() < 0.4 and WHITE or c, 1.1, 3) fx.flash = max(fx.flash, 0.22) fx:kick(1.4) fx:snd("thunder", 0.7, fx:rnd(0.8, 1.3))
				fx:spray(head, 6, 26, 14, c, 0.5, 0.5, 40)
			end
		elseif key == "meteor" then
			self.rock = self.rock or self:_prop("n_meteor")
			local q = clamp01(u / 0.74)
			local at = V3(L.X + 26, 95, L.Z - 210):Lerp(head, q ^ 2.2)
			if q < 1 then
				fx:set(self.rock, CF(at) * ang(s * 3, s * 2, 0), fx:dim("n_meteor", 58 * (1 - q * 0.72)))
				for _ = 1, 2 do fx:spark(at + V3(fx:rnd(-4, 4), fx:rnd(-4, 4), -3), V3(fx:rnd(-6, 6), 16, -34), fx:rnd() < 0.4 and hex("ffe27a") or c, fx:rnd(3, 8) * (1 - q * 0.6), 0.8, 0) end
				fx.shake = max(fx.shake, q * 1.5)
			elseif self:_once("hit") then
				self.rock.Transparency = 1
				fx:kick(4, 0.13) fx.flash, fx.invert = 0.7, 1 fx:snd("slam", 1.3, 0.8) fx:snd("boom", 1, 1.1)
				for q2 = 1, 3 do fx:ring(head, q2 == 2 and WHITE or c, 14 + q2 * 9, 0.5 + q2 * 0.1, ang(q2, 0, q2 * 0.7)) end
				fx:spray(head, 24, 40, 26, hex("ffb03a"), 1.1, 1, 60) fx:puff(L, 12, 24, 6, hex("4a2420"), 1.1)
			end
			if u > 0.74 and self:_every("fire", s, 0.02) then fx:spark(head + V3(fx:rnd(-2.5, 2.5), fx:rnd(-3, 3), fx:rnd(-2, 2)), V3(fx:rnd(-3, 3), 15, fx:rnd(0, 5)), fx:rnd() < 0.4 and hex("ffe27a") or c, fx:rnd(0.8, 1.9), 0.55, -6) end
		elseif key == "kraken" then
			if not self.arms then self.arms = {} for q = 1, 7 do self.arms[q] = self:_prop("p_tentacle") end self.eye = self:_prop("p_eyeball") end
			for q, p in ipairs(self.arms) do
				local a = 0.35 + pi + (q - 1) / 6 * (pi - 0.1) - 0.3 -- half a circle, so the camera sees the pirate
				local up = outBack((u - q * 0.035) / 0.3)
				fx:set(p, CF(L + V3(cos(a) * 27, -36 + up * 36 + 15, sin(a) * 24 - 6)) * ang(0.14 * sin(s * 3 + q), -a, 0.2 * sin(s * 2.4 + q * 2)), fx:dim("p_tentacle", 40))
				if u > q * 0.035 and self:_once("arm" .. q) then fx:kick(1.5) fx:snd("splash", 0.7, 0.7 + q * 0.05) fx:puff(L + V3(cos(a) * 27, 0, sin(a) * 24 - 6), 5, 10, 4, hex("bff6ff"), 0.8) end
			end
			local e = outBack((u - 0.38) / 0.22)
			fx:set(self.eye, CF(L + V3(0, -20 + e * 44, -40)) * ang(0.12 * sin(s * 2), pi + 0.2 * sin(s * 1.7), 0), fx:dim("p_eyeball", 30 * max(0.05, e)))
			if u > 0.42 and self:_once("eye") then fx:kick(3, 0.1) fx.invert = 1 fx:snd("boom", 1, 0.6) fx:ring(L + V3(0, 16, -40), c, 44, 0.8, ang(pi / 2, 0, 0)) end
			if self:_every("bub", s, 0.05) then fx:spark(L + V3(fx:rnd(-18, 18), 0, fx:rnd(-24, 8)), V3(0, fx:rnd(14, 26), 0), fx:rnd() < 0.5 and c or hex("bff6ff"), fx:rnd(0.5, 1.4), 1, -8) end
		elseif Epic.OMEN[key] then Epic.OMEN[key](self, fx, L, head, u, s, k, c)
		else -- galaxy
			if not self.hole then self.hole = self:_prop("p_blackhole") self.pl = {} for q = 1, 6 do self.pl[q] = self:_prop(({ "p_saturn", "n_meteor", "n_gem_pink", "p_saturn", "n_rocket", "n_meteor" })[q]) end end
			fx:set(self.hole, CF(L + V3(0, 22, -52)) * ang(0.5, s * 1.6, 0.25), fx:dim("p_blackhole", 62 * outBack(u / 0.3)))
			local eat = smooth((u - 0.72) / 0.24)
			for q, p in ipairs(self.pl) do
				local a, r = q / 6 * 2 * pi + s * (1.5 + eat * 5), (17 + q % 2 * 6) * k * (1 - eat)
				fx:set(p, CF((L + V3(0, 8, 0)):Lerp(head, eat) + V3(cos(a) * r, sin(a * 2 + q) * 4, sin(a) * r)) * ang(s, s * 2, 0), fx:dim(({ "p_saturn", "n_meteor", "n_gem_pink", "p_saturn", "n_rocket", "n_meteor" })[q], 7 * k * (1 - eat * 0.9)))
			end
			for _ = 1, 2 do
				local d = V3(fx:rnd(-1, 1), fx:rnd(-0.4, 1), fx:rnd(-1, 1)).Unit * fx:rnd(24, 44)
				fx:burst("b_rod", ({ WHITE, c, hex("6ffff0"), hex("ff6ad8") })[floor(fx:rnd(1, 4.99))], 0.35, function(q) local x = head + d * (1 - q * q) return CFrame.lookAt(x, head) * ang(pi / 2, 0, 0), V3(0.3, 8 * (1 - q) + 0.3, 0.3), 0 end)
			end
			if u > 0.95 and self:_once("eat") then fx:kick(4, 0.12) fx.flash, fx.invert = 0.7, 1 fx:snd("boom", 1.2, 0.7) end
		end
		fx.shake = max(fx.shake, 0.3 + u * 0.8)
	end
	o.color = c
	o.skyC, o.skyK = c, smooth(s / 0.4) * (0.75 + 0.25 * smooth(u * 4)) * (1 - smooth((u - 0.94) / 0.06))
	o.dark = 0.5 + 0.22 * smooth(u * 4)
	-- camera: low, slowly around the pirate, then back behind the shoulder
	local a = lerp(0.62, -0.5, smooth(s / self.T))
	local D = lerp(19, 27, smooth(u / 0.3)) - 5 * smooth((u - 0.8) / 0.2)
	o.eye = L + V3(sin(a) * D, 3.6 + u * 3, cos(a) * D)
	o.look = L + V3(0, 9 + 3 * smooth(u / 0.3), -10)
	o.fov = 60 + 12 * smooth(u / 0.3) - 7 * exp(-(s - (o.at or 0)) * 8)
	return s >= self.T
end

---------------------------------------------------------------- SILHOUETTES AND ODDS
local Odds = {}
Odds.__index = Odds
Show.Words = { "NICE!", "GOOD LUCK!", "LUCKY!", "SUPER LUCKY!", "INSANE LUCK!", "GODLY LUCK!!!", "IMPOSSIBLE!!!", "ONE OF A KIND!!!" }
-- o: { final = "1 in" number of the island, odds = function(id) → number }
function Show.Odds(id, env, o)
	local fx = Fx.new(env, id)
	fx.limit = 170
	local rar, w0 = Islands.get(id).rarity, floor((id - 1) / 20) * 20
	local self = setmetatable({ env = env, fx = fx, id = id, r = rar, list = {}, real = 0, t = 0, i = 0, fired = {}, parts = {}, out = { bloom = 0.5, tint = WHITE, dark = 0, bars = 1, black = 0 } }, Odds)
	for r = 1, rar do -- one silhouette for every rarity below, the real one is the last
		local pick = {}
		for q = 1, 20 do local x = Islands.get(w0 + q) if x.rarity == r and w0 + q ~= id then table.insert(pick, w0 + q) end end
		if r == rar then
			if rar <= 2 and #pick > 0 then table.insert(self.list, { id = pick[1], n = o.odds(pick[1]) }) end
			table.insert(self.list, { id = id, n = max(2, o.final) })
		elseif #pick > 0 then local x = pick[id % #pick + 1] table.insert(self.list, { id = x, n = o.odds(x) }) end
	end
	local t = 0
	for k, e in ipairs(self.list) do e.at = t t += (k == #self.list and 1.5) or 0.62 + 0.03 * k end
	self.T1 = t
	self.T = t + 1.15 -- darkness and a tiny light
	return self
end
function Odds:_clear() for _, it in ipairs(self.parts) do it.part:Destroy() end self.parts = {} end
function Odds:skip() if self.t < self.T1 - 0.1 and self.i < #self.list then self.t = self.list[#self.list].at end end
function Odds:step(rdt)
	local fx, o = self.fx, self.out
	local dt = fx:begin(rdt)
	self.real += min(rdt, 0.05)
	self.t += dt
	local t = self.t
	local i = 1
	for k, e in ipairs(self.list) do if t >= e.at then i = k end end
	local e = self.list[i]
	local rr = Islands.get(e.id).rarity
	local c = Islands.RarityInfo[rr].color
	local n = #self.list
	if i ~= self.i then
		self.i = i
		self:_clear()
		self.parts = self.env.island(Islands.get(e.id))
		local top = 10
		for _, it in ipairs(self.parts) do
			top = max(top, it.cf.Position.Y + it.size.Y / 2)
			it.part.Color, it.part.Transparency = BLACK, 0
			if self.env.black then self.env.black(it.part) end
		end
		self.top = top
		o.hitAt = self.real
		fx:kick(1.2 + rr * 0.35, 0.03) fx.flash = max(fx.flash, 0.16 + rr * 0.05)
		if i == n and rr >= 4 then fx.invert = 1 end
		fx:snd("beat", 1.2, 0.7 + rr * 0.11) fx:snd("hit", 0.7, 0.8 + rr * 0.08)
		if rr >= 4 then fx:snd("thunder", 0.6, 1.1) for _ = 1, rr - 3 do fx:bolt(V3(fx:rnd(-50, 50), 130, fx:rnd(-50, 10)), V3(fx:rnd(-20, 20), top, 0), c, 2, 3) end end
		local w = 46 + rr * 6
		fx:burst("fxring", c, 0.65, function(q) local z = outQuart(q) * w + 1 return CF(0, -4, 0), V3(z, z * 0.35, z), 0.35 + 0.65 * q end)
		fx:spray(V3(0, 8, 0), 10 + rr * 2, 60, 40, c, 1.6, 1.1, 40, rr % 2 == 0 and "fxstar" or "fxshard")
	end
	local s = t - e.at
	local last = i == n
	-- turning rays and a glow behind the silhouette
	if not self.rays then self.rays = {} for q = 1, 16 do self.rays[q] = fx:mesh("b_rod", c, true) end self.glow = fx:mesh("fxball", c, true) end
	local a = 0.5 + self.real * 0.28
	local back = V3(-sin(a), 0, -cos(a))
	local side = V3(cos(a), 0, -sin(a))
	local mid = V3(0, self.top * 0.3, 0) + back * 62
	for q, p in ipairs(self.rays) do
		local b = q / 16 * 2 * pi + self.real * 0.7
		local d = side * cos(b) + V3(0, sin(b), 0)
		local l = 105 + 20 * sin(self.real * 6 + q * 1.7)
		p.Color, p.Transparency = q % 2 == 0 and c or c:Lerp(WHITE, 0.6), 0.55 + (q % 2) * 0.12
		fx:set(p, CFrame.lookAt(mid + d * (l / 2 + 12), mid + d * 500, back) * ang(pi / 2, 0, 0), V3(q % 2 == 0 and 14 or 6, l, 0.4))
	end
	self.glow.Color, self.glow.Transparency = c:Lerp(WHITE, 0.45), 0.6
	local g = 21 + 2 * sin(self.real * 8)
	fx:set(self.glow, CF(mid), V3(g, g, g))
	-- the black shape: pops in, trembles, the last one grows
	local k = outBack(s / 0.22) * (last and 1 + 0.1 * smooth(s / 1.5) + 0.02 * sin(self.real * 40) or 1)
	local jx = last and sin(self.real * 47) * 0.5 * smooth(s / 1.2) or 0
	for _, it in ipairs(self.parts) do fx:set(it.part, CF(jx, 0, 0) * ang(0, 0.35 * sin(self.real * 0.8), 0) * CF(it.cf.Position * k) * it.cf.Rotation, it.size * max(0.02, k)) end
	-- clovers rain when the luck is big
	if rr >= 3 and self.t < self.T1 and t >= (self.fired.cl or 0) then
		self.fired.cl = t + 0.12 / rr
		local x, y, z0, sp, v = fx:rnd(-70, 70), fx:rnd(50, 80), fx:rnd(-30, 45), fx:rnd(3, 9), fx:rnd(50, 95)
		fx:burst("b_clover", hex("3fe04a"), 1.5, function(q) return CF(x + sin(q * sp) * 5, y - q * v, z0) * ang(q * sp, q * 5, x), 2.4, 0 end)
	end
	if last then fx.shake = max(fx.shake, smooth(s / 1.5) * 1.6) end
	-- darkness, a tiny light, silence
	local b = clamp01((t - (self.T1 - 0.16)) / 0.16)
	o.black = b
	o.pin = t > self.T1 + 0.2 and clamp01((t - self.T1 - 0.2) / 0.9) or nil
	if o.pin and not self.fired.pin then self.fired.pin = true fx:snd("suck", 1.1, 0.8) end
	-- camera: higher and higher over the map
	local h = (i - 1 + smooth(s / 0.4)) / max(1, n)
	local D = max(112, 78 + self.top) + h * 26 - (last and smooth(s / 1.5) * 16 or 0)
	local el = lerp(-0.16, 0.24, h)
	o.fov = 56 - 8 * exp(-s * 9)
	o.cam = fx:shaken(CFrame.lookAt(V3(sin(a) * cos(el) * D, max(-52, sin(el) * D + self.top * 0.3), cos(a) * cos(el) * D), V3(0, self.top * 0.34, 0)), self.real)
	o.odds, o.color, o.rar, o.word = e.n, c, rr, Show.Words[rr]
	o.skyC, o.skyK = c, smooth(self.real / 0.4) * min(0.95, 0.3 + rr * 0.11)
	o.dark, o.bloom, o.last = 0.4 + 0.04 * rr, 0.5, last
	o.tint = WHITE:Lerp(c, 0.12)
	fx:update(dt)
	o.flash, o.invert = b >= 1 and 0 or fx.flash, fx.invert
	return t >= self.T
end
function Odds:destroy() self:_clear() self.fx:destroy() end
return Show
