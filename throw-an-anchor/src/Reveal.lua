--!nocheck
-- THROW AN ANCHOR! • Reveal — велика анімація випадання острова.
-- 1) вир у хмарах, світло б'ється, як серце, і змінює колір до рідкості
-- 2) з виру піднімається кам'яне ядро, 3 удари, тріщини, промені
-- 3) (рідкісні) обман: світло гасне... і спалахує знову
-- 4) тиша, все засмоктує всередину, ВИБУХ
-- 5) острів сам збирається на очах, головна фігура падає з неба останньою
local Islands = require(script.Parent:WaitForChild("Islands"))
local Epic = require(script.Parent:WaitForChild("Epic"))
local Reveal = {}
Reveal.__index = Reveal
local V3, CF = Vector3.new, CFrame.new
local sin, cos, abs, max, min, floor, pi, exp = math.sin, math.cos, math.abs, math.max, math.min, math.floor, math.pi, math.exp
local ZERO = Vector3.zero
local function clamp01(x) return x < 0 and 0 or x > 1 and 1 or x end
local function smooth(x) x = clamp01(x) return x * x * (3 - 2 * x) end
local function lerp(a, b, t) return a + (b - a) * t end
local function outBack(x) x = clamp01(x) - 1 return 1 + 2.9 * x ^ 3 + 1.9 * x ^ 2 end
local function outElastic(x) if x <= 0 then return 0 elseif x >= 1 then return 1 end return 2 ^ (-9 * x) * sin((x * 10 - 0.75) * 2 * pi / 3) + 1 end
local function outQuart(x) return 1 - (1 - clamp01(x)) ^ 4 end
local function hex(h) return Color3.fromHex(h) end
local WHITE, DARK = Color3.new(1, 1, 1), hex("0a0c1c")

-- свої частинки в кожного світу: модель, кольори, рух, розмір
local THEME = {
	meadow = { "fxpetal", { "b8f07a", "ffe27a", "ffffff" }, "drift", 0.8 }, desert = { "fxshard", { "ffe0a0", "ffc26a", "fff2cc" }, "swirl", 0.7 },
	jungle = { "fxpetal", { "5fd05a", "a8e850", "2f9a4a" }, "swirl", 1.1 }, pirate = { "d_coin", { false }, "fountain", 1.6 },
	frost = { "fxstar", { "ffffff", "c8f0ff", "8fd8ff" }, "drift", 0.7 }, sakura = { "fxpetal", { "ff9ecb", "ffd6e6", "ff7ab8" }, "swirl", 0.9 },
	inferno = { "fxball", { "ff7a1a", "ffc23a", "ff3a12" }, "fountain", 0.8 }, candy = { "fxball", { "ff6fb1", "7fe3ff", "ffe36b", "a8f0c8" }, "fountain", 0.9 },
	haunted = { "fxball", { "6dff8a", "b48aff", "d8ffe0" }, "rise", 0.8 }, city = { "fxshard", { "ffd23a", "ff5a8a", "5ac8ff" }, "drift", 0.9 },
	cosmos = { "fxstar", { "ffffff", "ffd0ff", "9ae0ff" }, "orbit", 0.9 }, feast = { "fxball", { "ff5a3a", "ffd23a", "7ac85a" }, "fountain", 0.9 },
	fairy = { "fxball", { "9affd8", "fff6a0", "ff9ad8" }, "rise", 0.6 }, clock = { "p_gear", { false }, "orbit", 2.6 },
	olympus = { "fxstar", { "ffe14a", "ffffff", "ffd6e8" }, "drift", 1 }, toys = { "fxball", { "ff5a5a", "4ab8ff", "ffd84a", "5ad67a" }, "fountain", 1.2 },
	treasure = { "d_coin", { false }, "fountain", 1.5 }, void = { "fxshard", { "b04aff", "ff4aa0", "4affd8" }, "orbit", 1.1 },
}

function Reveal.new(id, env, opts)
	opts = opts or {}
	local info = Islands.get(id)
	local r = opts.rarity or info.rarity
	local self = setmetatable({ info = info, env = env, r = r, t = 0, real = 0, stop = 0, shake = 0, parts = {}, fx = {}, items = {}, seed = id * 7.13, n = 0, fired = {}, bolts = {} }, Reveal)
	self.color = Islands.RarityInfo[r].color
	self.mult = opts.mult
	local A = 1.1 + 0.36 * r
	self.TA, self.TH = A, { A + 0.75, A + 1.25, A + 1.7 }
	self.TF = A + 2.1
	self.fake = r >= 5 and (1.5 + (r - 5) * 0.2) or 0
	self.TC = self.TF + self.fake
	self.T0 = self.TC + 0.55
	self.TS = self.T0 + 2.3
	self.duration = self.T0 + 6.4 + r * 0.25
	self.out = { sky = 0, flash = 0, invert = 0, bloom = 0.6, dark = 0.55, tint = WHITE, cam = CF(), fov = 60, title = 0, mult = 0, tier = 0, bars = 1, w = info.w }
	self.land, self.prop, self.hero = Epic.plan(id) -- every island appears in its own way
	self.lamps, self.manga = {}, 0
	self.lift = opts.lift -- the island is born from the core on the ground of the map
	self:_build()
	if self.lift then
		self.t = self.T0
		for _, k in ipairs({ "fakeA", "heart1", "heart2", "relit", "suck", "hit1", "hit2", "hit3" }) do self.fired[k] = true end
		for k = 1, 8 do self.fired["beat" .. k] = true end
	end
	return self
end

function Reveal:_rnd() self.n += 1 local x = sin(self.n * 12.9898 + self.seed) * 43758.5453 return x - floor(x) end
function Reveal:_mesh(name, color, neon, tr)
	local p = self.env.mesh(name, color, neon)
	p.Transparency = tr or 0
	table.insert(self.parts, p)
	return p
end
function Reveal:_set(p, cf, size) self.env.set(p, cf, size) end
-- ефекти fx множать свій розмір, а звичайні моделі (монета, шестерня) зменшуються рівномірно
function Reveal:_dim(name, s) if name:sub(1, 2) == "fx" then return V3(s, s, s) end local n = self.env.native(name) return n * (s * 2 / max(n.X, n.Y, n.Z)) end
function Reveal:_light(pos, color, range, power, life) if #self.lamps < 10 then table.insert(self.lamps, { pos = pos, color = color, range = range, power = power, life = life, t = 0 }) end end
function Reveal:_hide(p) p.Transparency = 1 end

function Reveal:_build()
	local env, info = self.env, self.info
	-- вир із хмар
	self.puffs = {}
	for i = 1, self.lift and 0 or 64 do
		local q = i / 64
		local p = self:_mesh("k_cloud_big", WHITE, false)
		local ring = 12 + q * 105
		table.insert(self.puffs, { p = p, a = i * 2.399, r = ring, s = 9 + q * 22 + self:_rnd() * 6, y = (q - 0.35) * 20, sp = 2.6 / (0.35 + q * 1.8), sy = 0.45 + self:_rnd() * 0.2 })
	end
	self.glow = self:_mesh("fxball", WHITE, true)
	self.halo = self:_mesh("fxball", self.color, true, 0.7)
	-- ланцюг якоря
	self.links = {}
	for i = 1, self.lift and 0 or 16 do table.insert(self.links, self:_mesh("fxlink", nil, false)) end
	self.anchor = self:_mesh("p_anchorp", nil, false)
	-- кам'яне ядро
	self.shell = {}
	local pal = info.palette
	for i = 1, 74 do
		local y = 1 - 2 * (i - 0.5) / 74
		local k, a = math.sqrt(1 - y * y), i * 2.399
		local d = V3(cos(a) * k, y, sin(a) * k)
		local p = self:_mesh("fxshard", hex(pal[i % 2 + 2]), false)
		table.insert(self.shell, { p = p, d = d, s = 4.6 + self:_rnd() * 1.8, spin = V3(self:_rnd() - 0.5, self:_rnd() - 0.5, self:_rnd() - 0.5) * 16, v = 60 + self:_rnd() * 70, look = CFrame.lookAt(ZERO, d) * CFrame.Angles(pi / 2, self:_rnd() * 6, 0) })
	end
	self.beams = {}
	for i = 1, 13 do
		local a, e = i * 2.399, (self:_rnd() - 0.3) * 1.6
		table.insert(self.beams, { p = self:_mesh("fxbeam", self.color, true, 1), d = V3(cos(a) * cos(e), sin(e), sin(a) * cos(e)), hit = i <= 3 and 1 or i <= 7 and 2 or 3 })
	end
	-- сам острів
	local list = env.island(info)
	local first = 0
	for _, it in ipairs(list) do
		table.insert(self.parts, it.part)
		if it.role == "prop" then first += 1 it.hero = first <= info.heroes end
		it.dist = V3(it.cf.Position.X, 0, it.cf.Position.Z).Magnitude
		it.bottom = it.size.Y / 2
		if it.hero then it.t0 = self.TS + (first - 1) * 0.34 if first == info.heroes then self.TL = it.t0 end
		elseif it.role == "prop" then it.t0 = self.T0 + 0.95 + it.dist / 40 * 0.95 + self:_rnd() * 0.12 end
		table.insert(self.items, it)
		self:_hide(it.part)
	end
	self.TL = self.TL or self.TS
	-- аури для рідкісних
	self.aura = {}
	if self.r >= 5 then
		for i = 1, self.r - 3 do table.insert(self.aura, { p = self:_mesh("fxring", self.color, true, 1), tilt = CFrame.Angles(0.13 * (i % 3 - 1), i * 1.3, 0.11 * (i % 2 == 0 and 1 or -1)), r = 50 + i * 5, sp = (i % 2 == 0 and 1 or -1) * (0.5 + i * 0.13) }) end
	end
	self.pool = {}
end

-- одноразовий ефект: kind(k = 0..1) керує розміром і прозорістю
function Reveal:_burst(name, color, life, fn, neon, tr0)
	local key = name .. (neon == false and "n" or "g")
	local list = self.pool[key]
	if not list then list = {} self.pool[key] = list end
	local p = table.remove(list)
	if not p then
		if #self.fx > (self.env.weak and 200 or 340) then return end
		p = self:_mesh(name, color, neon ~= false)
	elseif color then p.Color = color end
	table.insert(self.fx, { p = p, t = 0, life = life, fn = fn, key = key, tr = tr0 or 0 })
end
function Reveal:_ring(pos, color, size, life, tilt, name)
	tilt = tilt or CFrame.identity
	self:_burst(name or "fxring", color, life, function(k) local s = outQuart(k) * size + 1 return CF(pos) * tilt, V3(s, s * (name and 0.6 or 1.4), s), k ^ 2 end)
end
function Reveal:_spark(pos, vel, color, size, life, grav, name, drag)
	name = name or "fxball"
	local sp = V3(self:_rnd(), self:_rnd(), self:_rnd()) * 9
	local x, v = pos, vel
	self:_burst(name, color, life, function(k, dt)
		v = v * (1 - min(1, (drag or 0.6) * dt)) + V3(0, -(grav or 0) * dt, 0)
		x += v * dt
		local s = size * (k < 0.15 and k / 0.15 or 1 - max(0, (k - 0.6) / 0.4))
		return CF(x) * CFrame.Angles(sp.X * k * life, sp.Y * k * life, sp.Z * k * life), self:_dim(name, s), 0
	end, color ~= nil)
end
function Reveal:_bolt(to, color, w)
	local a = self:_rnd() * 6.28
	local from = to + V3(cos(a) * 30, 130, sin(a) * 30)
	local mid, d = (from + to) / 2, to - from
	local base = CFrame.lookAt(mid, to) * CFrame.Angles(pi / 2, 0, 0)
	self:_burst("fxbolt", color, 0.34, function(k) local f = (k < 0.25 or (k > 0.38 and k < 0.62)) and 0 or 0.65 return base * CFrame.Angles(0, floor(k * 6) * 1.7, 0), V3(w, d.Magnitude / 9, w), f end)
	self:_ring(to, color, 12, 0.4)
	for _ = 1, 5 do self:_spark(to, V3(self:_rnd() - 0.5, self:_rnd(), self:_rnd() - 0.5) * 60, WHITE, 0.6, 0.5, 80) end
end
function Reveal:_once(key, at)
	if self.t >= at and not self.fired[key] then self.fired[key] = true return true end
	return false
end
function Reveal:_kick(shake, stop) self.shake = max(self.shake, shake) if stop then self.stop = max(self.stop, stop) end end
function Reveal:_snd(...) if self.env.sound then self.env.sound(...) end end

function Reveal:step(rdt)
	rdt = min(rdt, 0.05)
	self.real += rdt
	local dt = rdt
	if self.stop > 0 then self.stop -= rdt dt = rdt * 0.06 end -- «стоп-кадр» у момент удару
	self.t += dt
	local t, o, r, T0 = self.t, self.out, self.r, self.T0
	local col = self.color
	o.flash = max(0, o.flash - rdt * 2.6)
	o.invert = max(0, o.invert - rdt * 9)
	self.shake = max(0, self.shake - self.shake * rdt * 5 - rdt * 0.05)

	-- ===== 1. серцебиття світла: кожен удар — вища рідкість
	local beat, tier = 0, 1
	for k = 1, r do
		local at = 0.55 + (k - 1) * 0.36 * (1 - (k - 1) * 0.018)
		if self:_once("beat" .. k, at) then
			local c = Islands.RarityInfo[k].color
			o.tier = k
			self:_ring(V3(0, 2, 0), c, 40 + k * 9, 0.9)
			self:_ring(V3(0, 1, 0), c, 26 + k * 6, 0.6, nil, "fxdisc")
			for i = 1, 5 + k do local a = i * 2.4 self:_spark(V3(cos(a) * 5, 0, sin(a) * 5), V3(cos(a) * 14, 34 + self:_rnd() * 26, sin(a) * 14), c, 0.5 + k * 0.07, 1.1, 30) end
			self:_kick(0.25 + k * 0.13)
			self:_snd("beat", 0.6 + k * 0.05, 0.8 + k * 0.09)
			if k >= 4 then self:_bolt(V3((self:_rnd() - 0.5) * 60, 0, (self:_rnd() - 0.5) * 60), c, 1.4 + k * 0.16) end
		end
		if t >= at then tier = k beat = max(beat, exp(-(t - at) * 5)) end
	end
	local tc = Islands.RarityInfo[tier].color
	if t > self.TA then tc = col end

	-- ===== 2. ядро піднімається, 3 удари
	local rise = smooth((t - self.TA + 0.25) / 0.7)
	local fakeK = self.fake > 0 and smooth((t - self.TF) / 0.4) * (1 - smooth((t - self.TC + 0.45) / 0.25)) or 0
	local core = V3(0, lerp(-30, 20, outBack(rise)) - fakeK * 9, 0)
	if self.lift then core = V3(0, 9 - self.lift, 0) end
	local hits = 0
	for i = 1, 3 do
		if self:_once("hit" .. i, self.TH[i]) then
			o.invert = 1 o.flash = max(o.flash, 0.25 + i * 0.1)
			self:_kick(1 + i * 0.55, 0.09 + i * 0.035)
			self:_ring(core, WHITE, 30 + i * 12, 0.45, CFrame.Angles(self:_rnd() * 2, 0, self:_rnd() * 2))
			self:_burst("fxstar", WHITE, 0.22, function(k) local s = 16 + k * 26 + i * 5 return CF(core + V3(0, 0, 13)), V3(s, s, s), k end)
			for q = 1, 10 + i * 4 do local d = V3(self:_rnd() - 0.5, self:_rnd() - 0.3, self:_rnd() - 0.2).Unit self:_spark(core + d * 12, d * (40 + self:_rnd() * 50), q % 3 == 0 and WHITE or col, 0.9, 0.7, 60, q % 2 == 0 and "fxshard" or "fxball") end
			self:_snd("hit", 1, 0.8 + i * 0.12)
		end
		if t >= self.TH[i] then hits = i end
	end
	if self.fake > 0 then
		if self:_once("fakeA", self.TF + 0.05) then self:_snd("fizzle", 0.8, 0.7) end
		for i = 1, 2 do if self:_once("heart" .. i, self.TF + self.fake * (0.3 + i * 0.2)) then self:_kick(0.5) self:_ring(core, col, 20 + i * 12, 0.5) self:_snd("beat", 0.9, 0.55) end end
		if self:_once("relit", self.TC - 0.4) then
			o.flash = 0.7 o.invert = 1
			self:_kick(2, 0.1)
			for _ = 1, 2 + (r - 5) * 2 do self:_bolt(core + V3((self:_rnd() - 0.5) * 16, 8, (self:_rnd() - 0.5) * 16), col, 2.4) end
			self:_snd("thunder", 1, 1)
		end
	end
	-- ===== 3. тиша: все засмоктує в ядро
	local suck = clamp01((t - self.TC) / 0.5)
	if suck > 0 and t < T0 and self:_rnd() < 0.9 then
		for _ = 1, 3 do
			local d = V3(self:_rnd() - 0.5, self:_rnd() - 0.5, self:_rnd() - 0.5).Unit * (50 + self:_rnd() * 30)
			local L = max(0.12, T0 - t)
			self:_burst("fxbeam", col, L, function(k) local x = core + d * (1 - k * k) return CFrame.lookAt(x, core) * CFrame.Angles(pi / 2, 0, 0), V3(0.7, 9 * (1 - k) + 1, 0.7), 0.1 end)
		end
	end
	if self:_once("suck", self.TC) then self:_snd("suck", 1, 1) end

	-- ===== 4. ВИБУХ
	local b = t - T0
	if self:_once("boom", T0) then
		o.flash = 1 o.invert = 0
		self:_kick(3 + r * 0.35, 0.1)
		self:_snd("boom", 1.4, 1 - r * 0.03)
		for i = 1, 3 + floor(r / 3) do self:_ring(core, i % 2 == 0 and WHITE or col, 85 + i * 22, 0.8 + i * 0.16, CFrame.Angles((i - 1) * 0.55, i, (i % 2) * 0.5)) end
		self:_ring(V3(0, 4, 0), col, 170, 1.5, nil, "fxdisc")
		self:_burst("fxstar", WHITE, 0.5, function(k) local s = 30 + outQuart(k) * 95 return CF(core) * CFrame.Angles(0, k, k * 0.5), V3(s, s, s), k ^ 0.7 end)
		self:_burst("fxbeam", col, 1.7, function(k) local w = 30 * (1 - k) ^ 2 + 0.2 return CF(core + V3(0, 140, 0)), V3(w, 380, w), 0.25 + k * 0.7 end)
		self:_burst("fxbeam", WHITE, 1.3, function(k) local w = 13 * (1 - k) ^ 2 + 0.1 return CF(core + V3(0, 140, 0)), V3(w, 380, w), k * 0.6 end)
		for i = 1, 26 + r * 3 do local a, e = i * 2.399, self:_rnd() * 1.5 - 0.35 local d = V3(cos(a) * cos(e), sin(e), sin(a) * cos(e)) self:_spark(core + d * 8, d * (70 + self:_rnd() * 90), i % 3 == 0 and WHITE or col, 1.2 + self:_rnd(), 1.5, 34, i % 4 == 0 and "fxstar" or "fxball", 1.2) end
	end
	if r >= 3 and b > 0 and b < 1.6 + r * 0.12 and self:_once("bolt" .. floor(b * (3 + r)), T0) then
		local a = self:_rnd() * 6.28
		self:_bolt(V3(cos(a) * 44, -6 + self:_rnd() * 20, sin(a) * 44), self:_rnd() < 0.4 and WHITE or col, 1.6 + r * 0.14)
		o.flash = max(o.flash, 0.12)
		if b > 0.3 then self:_snd("thunder", 0.35, 0.9 + self:_rnd() * 0.4) end
	end

	-- хмари: крутяться у вирі, потім розлітаються й стають морем під островом
	local spin = t * 1.15 + max(0, t - self.TA) * 0.8
	local blow = outQuart(b / 1.6)
	local dimc = DARK:Lerp(tc, 0.32 + beat * 0.45 - fakeK * 0.26)
	local seac = dimc:Lerp(hex(self.info.w.sky[2]), smooth(b / 0.8))
	for i, p in ipairs(self.puffs) do
		local a = p.a + spin * p.sp * (1 - blow * 0.93) + self.real * 0.03
		local rr = p.r * (1 - suck * (b < 0 and 0.22 or 0)) + (b > 0 and blow * (55 + 26 * sin(i)) or 0)
		local y = lerp(p.y, -62 + 5 * sin(i * 3 + self.real * 0.6), blow) + beat * 2.4 * sin(i)
		local s = p.s * (1 + blow * 0.75)
		self:_set(p.p, CF(cos(a) * rr, y, sin(a) * rr) * CFrame.Angles(0, -a, 0), V3(s * 1.35, s * p.sy, s))
		p.p.Color = seac
	end
	-- світло всередині виру
	if b < 0 then
		local g = min(5 + tier * 1.1, rise > 0 and 8.6 or 99) * (1 + beat * 0.5) * (1 - fakeK * 0.75) * (1 - suck * 0.8)
		local gp = rise > 0 and core or V3(0, -4, 0)
		self:_set(self.glow, CF(gp), V3(g, g, g))
		self.glow.Color = tc:Lerp(WHITE, 0.45)
		self:_set(self.halo, CF(gp), V3(g, g, g) * (1.5 + beat * 0.4))
		self.halo.Color = tc
		self.halo.Transparency = rise > 0 and 1 or 0.72
	else self:_hide(self.glow) self:_hide(self.halo) end
	-- ланцюг і якір
	local tug = sin(self.real * 46) * (0.18 + beat * 0.5) * (1 - fakeK)
	local top = core + V3(0, 15, 0)
	for i, p in ipairs(self.links) do
		if b < 0 then self:_set(p, CF(top + V3(tug * sin(i), (i - 1) * 3.9 + 9, tug * cos(i * 2))) * CFrame.Angles(0, (i % 2) * pi / 2, 0), V3(1.5, 2.4, 2.4)) else self:_hide(p) end
	end
	if b < 0 then self:_set(self.anchor, CF(top + V3(tug * 0.5, 0.5, 0)), 1.35) else self:_hide(self.anchor) end
	-- оболонка ядра
	local open = hits == 0 and 0 or hits * 0.055 + 0.13 * exp(-(t - self.TH[hits]) * 9)
	for _, s in ipairs(self.shell) do
		if b < 0 then
			local rad = 11.5 * (1 + open + beat * 0.015) * (1 - suck * 0.3) + sin(self.real * 60 + s.v) * 0.12 * hits
			self:_set(s.p, CF(core) * CFrame.Angles(0, t * 0.7, 0) * CF(s.d * rad) * s.look, V3(s.s, s.s, s.s) * (1 - suck * 0.25) * (rise > 0 and 1 or 0.01))
		elseif b < 1.7 then
			local q = b
			self:_set(s.p, CF(core + s.d * (12 + s.v * (1 - exp(-q * 1.6)) * 0.8) - V3(0, 42 * q * q, 0)) * CFrame.Angles(s.spin.X * q, s.spin.Y * q, s.spin.Z * q) * s.look, V3(s.s, s.s, s.s) * (1 - q / 1.7 * 0.8))
		else self:_hide(s.p) end
	end
	for i, bm in ipairs(self.beams) do
		local on = hits >= bm.hit and b < 0
		if on then
			local k = smooth((t - self.TH[bm.hit]) / 0.18) * (1 - fakeK) * (1 - suck)
			local len = 62 * k + 0.1
			local d = CFrame.Angles(0, t * 0.7, 0) * bm.d
			local c = core + d * (9 + len / 2)
			self:_set(bm.p, CFrame.lookAt(c, c + d) * CFrame.Angles(-pi / 2, 0, 0), V3(3.6 * k + 0.05, len, 3.6 * k + 0.05))
			bm.p.Transparency = 0.35 + 0.15 * sin(self.real * 30 + i)
		else self:_hide(bm.p) end
	end

	-- ===== 5. острів збирається
	if b > 0 then
		local g = outElastic(b / 1.25)
		local gs = max(0.02, g)
		local turn = (1 - outQuart(b / 1.7)) * -pi * 2.4
		local bob = sin(max(0, b - 3) * 1.1) * 0.9 * smooth((b - 3) / 1.5)
		local base = CF(0, lerp(self.lift and 16 - self.lift or 14, 0, smooth(b / 1.2)) + bob, 0) * CFrame.Angles(0, turn, 0)
		local lcf, lsz, lat, lay = Epic.Land[self.land](b)
		if lcf then
			base, gs = CF(0, bob, 0) * lcf, lsz
			if b >= lat and self:_once("landed", T0) then
				self:_kick(3.4, 0.09) self:_snd("slam", 1.2, 0.75) o.flash = max(o.flash, 0.35) o.invert = 0.8
				self:_light(V3(0, 14, 0), col, 60, 8, 0.6)
				for i = 1, 3 do self:_ring(V3(0, -6 + i * 5, 0), i == 2 and WHITE or col, 70 + i * 26, 0.6 + i * 0.12) end
				for i = 1, 18 do local a = i * 0.349 self:_spark(V3(cos(a) * 24, 2, sin(a) * 24), V3(cos(a) * 60, 30 + self:_rnd() * 40, sin(a) * 60), i % 2 == 0 and WHITE or hex(self.info.palette[2]), 1.6 + self:_rnd() * 1.6, 1.1, 90, "fxshard") end
			end
		end
		local propFn, heroFn = Epic.Prop[self.prop], Epic.Hero[self.hero]
		for n, it in ipairs(self.items) do
			local p = it.part
			if it.role ~= "prop" then
				p.Transparency = it.role == "fluid" and it.tr * 1 or 0
				local c = it.cf
				self:_set(p, base * (CF(c.Position * gs + (lay and lay(n) or ZERO)) * c.Rotation), it.size * gs)
				if it.role == "fluid" and b < 1.4 then self:_hide(p) end
			else
				local q = t - it.t0
				if it.hero then
					local fall = clamp01((q + 0.42) / 0.42)
					if q < -0.42 then self:_hide(p) else
						p.Transparency = 0
						local h = (1 - fall * fall) * 190
						local sq = q > 0 and -0.34 * exp(-q * 7) * cos(q * 24) or 0.16
						local s = V3(1 - sq * 0.55, 1 + sq, 1 - sq * 0.55)
						local e = it.size * s
						local ho, hr, hs = heroFn(fall)
						if ho and q < 0 then self:_set(p, base * CF(it.cf.Position + ho + V3(0, (hs.Y - 1) * it.size.Y / 2, 0)) * hr * it.cf.Rotation, it.size * hs)
							if self:_rnd() < 0.8 then self:_spark((base * CF(it.cf.Position + ho)).Position, V3(self:_rnd() - 0.5, self:_rnd() - 0.5, self:_rnd() - 0.5) * 30, self:_rnd() < 0.4 and WHITE or col, 1 + self:_rnd() * 2.2, 0.7, 0) end
							h = ho.Y
						else self:_set(p, base * CF(it.cf.Position + V3(0, h - it.bottom + e.Y / 2, 0)) * it.cf.Rotation, e) end
						if q < 0 and self:_rnd() < 0.9 then local at = base * (it.cf.Position + V3(0, h, 0)) self:_burst("fxbeam", col, 0.3, function(k) return CF(at + V3(0, 26, 0)), V3(it.size.X * 0.4 * (1 - k), 60, it.size.X * 0.4 * (1 - k)), 0.45 + k * 0.5 end) end
					end
					if self:_once(it, it.t0) then
						local at = base * (it.cf.Position - V3(0, it.bottom, 0))
						local last = it.t0 >= self.TL
						self:_kick(last and 3 + r * 0.3 or 1.6, last and (r >= 8 and 0.34 or 0.12) or 0.05)
						if last then o.invert = 1 o.flash = max(o.flash, 0.55) end
						self.slamAt, self.slamPos = t, at
						self:_light(at + V3(0, 10, 8), col, 60, last and 9 or 5, 0.6)
						if self.hero == 7 or last then for i = 1, 1 + floor(r / 3) do self:_bolt(at + V3(self:_rnd() * 16 - 8, 0, self:_rnd() * 16 - 8), i % 2 == 0 and WHITE or col, 2 + r * 0.15) end self:_snd("thunder", 0.6, 1.1) end
						self:_ring(at + V3(0, 1, 0), WHITE, 46, 0.6) self:_ring(at + V3(0, 2, 0), col, 66, 0.85) self:_ring(at + V3(0, 1, 0), hex(self.info.w.sky[2]), 40, 0.7, nil, "fxdisc")
						for i = 1, 14 do local a = i * 0.449 local d = V3(cos(a), 0, sin(a)) local s0 = 5 + self:_rnd() * 4 self:_burst("k_cloud_big", hex(self.info.palette[1]):Lerp(WHITE, 0.5), 0.9, function(k) local s = s0 * (0.5 + k) * (1 - k ^ 3) return CF(at + d * (6 + outQuart(k) * 24) + V3(0, 2 + k * 5, 0)), V3(s, s * 0.8, s), k * 0.6 end, false) end
						if last then for i = 1, 24 + r * 3 do local a = self:_rnd() * 6.28 self:_spark(at + V3(0, 4, 0), V3(cos(a) * 45, 55 + self:_rnd() * 60, sin(a) * 45), i % 2 == 0 and col or WHITE, 1 + self:_rnd() * 0.8, 1.6, 90, i % 3 == 0 and "fxstar" or "fxshard", 0.4) end end
						self:_snd("slam", last and 1.3 or 0.8, last and 0.8 or 1.05)
					end
				elseif q < 0 then self:_hide(p)
				else
					p.Transparency = 0
					local k = max(0.02, outElastic(q / 0.75))
					local hop = 0
					if self.slamAt then local w = t - self.slamAt - it.dist * 0.007 if w > 0 and w < 0.55 then hop = sin(w / 0.55 * pi) * 4.2 end end
					local s = it.size * V3(0.6 + 0.4 * k, k, 0.6 + 0.4 * k)
					local po, pr, ps = propFn(q, it.cf.Position)
					if po then local e = it.size * V3(max(ps.X, 0.01), max(ps.Y, 0.01), max(ps.Z, 0.01)) self:_set(p, base * CF(it.cf.Position + po + V3(0, hop - it.bottom + e.Y / 2, 0)) * pr * it.cf.Rotation, e)
					else self:_set(p, base * CF(it.cf.Position + V3(0, hop - it.bottom + s.Y / 2, 0)) * it.cf.Rotation * CFrame.Angles(0, (1 - clamp01(q / 0.5)) * 3, 0), s) end
					if self:_once(it, it.t0) then self:_snd("pop", 0.25, 0.8 + it.dist / 40) if self:_rnd() < 0.5 then self:_spark(base * it.cf.Position, V3(0, 16, 0), WHITE, 0.7, 0.4) end end
				end
			end
		end
		-- частинки світу
		local th = THEME[self.info.w.id]
		if b > 0.5 and t < self.duration - 0.6 then
			self.acc = (self.acc or 0) + dt * (t > self.TL and 26 or 15)
			while self.acc > 1 do
				self.acc -= 1
				local h = th[2][floor(self:_rnd() * #th[2]) + 1]
				local c = h and hex(h) or nil
				local a, rad, mode, sz = self:_rnd() * 6.28, 20 + self:_rnd() * 34, th[3], th[4] * (0.7 + self:_rnd() * 0.7)
				if not h then sz *= 0.8 end
				if mode == "fountain" then self:_spark(V3(cos(a) * rad * 0.7, -4, sin(a) * rad * 0.7), V3(cos(a) * 16, 62 + self:_rnd() * 34, sin(a) * 16), c, sz, 2, 62, th[1], 0.1)
				elseif mode == "drift" then self:_spark(V3(cos(a) * rad * 1.3, 58, sin(a) * rad * 1.3), V3(cos(a * 3) * 7, -17, sin(a * 3) * 7), c, sz, 3.2, 0, th[1], 0)
				elseif mode == "rise" then self:_spark(V3(cos(a) * rad, -18, sin(a) * rad), V3(0, 24 + self:_rnd() * 14, 0), c, sz, 2.6, 0, th[1], 0.05)
				else
					local w0, y0, up = (mode == "swirl" and 1.5 or 0.8), -18 + self:_rnd() * 45, mode == "swirl" and 12 or 1.5
					local rr = rad + 14
					self:_burst(th[1], c, 3, function(k) local q = a + k * 3 * w0 local s = sz * (k < 0.15 and k / 0.15 or 1 - max(0, (k - 0.7) / 0.3)) return CF(cos(q) * rr, y0 + k * 3 * up, sin(q) * rr) * CFrame.Angles(k * 9, q, k * 7), self:_dim(th[1], s), 0 end, c ~= nil)
				end
			end
		end
		-- fireworks and rays: the rarer, the more
		if t > self.TL + 0.5 and t < self.duration - 0.8 and r >= 2 then
			if t >= (self.nextShell or 0) then
				self.nextShell = t + max(0.16, 0.75 - r * 0.075)
				local a = self:_rnd() * 6.28
				local at, c = V3(cos(a) * (46 + self:_rnd() * 26), 26 + self:_rnd() * 44, sin(a) * 40 - 26), r >= 6 and Color3.fromHSV(self:_rnd(), 0.65, 1) or (self:_rnd() < 0.5 and col or hex(self.info.palette[1]))
				self:_burst("fxstar", WHITE, 0.25, function(k) local s = 5 + k * 12 return CF(at), V3(s, s, s), k end)
				self:_light(at, c, 60, 5, 0.4) self:_snd("pop", 0.5, 0.7 + self:_rnd() * 0.5)
				for i = 1, 15 + r do local h = 1 - 2 * (i - 0.5) / (15 + r) local w, q = (1 - h * h) ^ 0.5, i * 2.4 self:_spark(at, V3(cos(q) * w, h, sin(q) * w) * 44, i % 3 == 0 and WHITE or c, 1.5, 1.1, 16, i % 2 == 0 and "fxstar" or "fxball", 1.6) end
			end
			if r >= 5 then
				self.rays = self.rays or {}
				local k = smooth((t - self.TL - 0.5) / 0.5) * (1 - smooth((t - self.duration + 1.4) / 0.5))
				local face = CFrame.lookAt(V3(0, 26, 0), V3(self.eye.X, 26, self.eye.Z)) * CF(0, 0, 70)
				for i = 1, 14 do
					local p = self.rays[i] or self:_mesh("b_rod", col, true) self.rays[i] = p
					local a, l = i / 14 * 2 * pi + self.real * 0.35, 150 * k + 0.1
					p.Color, p.Transparency = r >= 7 and Color3.fromHSV((i / 14 + self.real * 0.2) % 1, 0.55, 1) or i % 2 == 0 and WHITE or col, 0.72
					self:_set(p, face * CFrame.Angles(0, 0, a) * CF(0, 24 + l / 2, 0), self.env.native("b_rod") * V3(i % 2 == 0 and 4 or 11, l, 0.4))
				end
			end
		elseif self.rays then for _, p in ipairs(self.rays) do self:_hide(p) end end
		for i, a in ipairs(self.aura) do
			local k = smooth((t - self.TL) / 0.8)
			if k > 0 then
				local c = r >= 7 and Color3.fromHSV((self.real * 0.25 + i * 0.13) % 1, 0.6, 1) or col
				self:_set(a.p, base * CF(0, i * 5 - 14, 0) * CFrame.Angles(0, t * a.sp, 0) * a.tilt, V3(a.r, a.r * 0.32, a.r) * outBack(k))
				a.p.Color = c a.p.Transparency = 0.35 + 0.2 * sin(self.real * 5 + i)
			end
		end
	end
	-- разові ефекти
	for i = #self.fx, 1, -1 do
		local f = self.fx[i]
		f.t += dt
		local k = f.t / f.life
		if k >= 1 then self:_hide(f.p) table.insert(self.pool[f.key], f.p) self.fx[i] = self.fx[#self.fx] self.fx[#self.fx] = nil
		else local cf, s, tr = f.fn(k, dt) self:_set(f.p, cf, s) f.p.Transparency = clamp01(tr or 0) end
	end

	-- ===== камера, світло, підписи
	o.sky = smooth(b / 0.5)
	o.dark = b < 0 and lerp(0.5, 0.75, max(fakeK, suck)) or lerp(0.1, 0, smooth(b))
	o.bloom = 0.7 + beat * 0.8 + max(0, 1 - abs(b) * 1.5) - (b > 0 and 0.35 or 0)
	o.tint = b < 0 and WHITE:Lerp(tc, 0.35) or WHITE
	o.bars = b < 0 and 1 or 1 - smooth((t - self.TL - 0.4) / 0.6) * 0.65
	local eye, look, fov
	if b < 0 then
		local k = smooth((t - self.TA + 0.4) / 0.9)
		local a = 0.5 + t * 0.16
		eye = V3(sin(a) * lerp(92, 62, k), lerp(74, 15, k), cos(a) * lerp(92, 62, k))
		look = V3(0, lerp(0, 23, k), 0):Lerp(core + V3(0, 3, 0), k * 0.8)
		fov = 58 - beat * 3 - hits * 3 + fakeK * 7 - suck * 12
		if hits > 0 then fov -= 5 * exp(-(t - self.TH[hits]) * 8) end
	else
		local top = 0
		for _, it in ipairs(self.items) do if it.hero then top = max(top, it.cf.Position.Y + it.bottom) end end
		local D = max(128, 88 + top * 1.2)
		local a = 0.42 - 2.5 * (1 - smooth(b / (self.TL - T0 + 0.6))) + max(0, t - self.TL) * 0.1
		local near = 1 - outQuart(b / 1.3)
		local pre = smooth((t - self.TS + 0.7) / 0.5) * (1 - smooth((t - self.TL - 0.15) / 0.5))
		local dist = lerp(D, 58, near) - pre * 26
		local el = lerp(0.3, 0.05, near) - pre * 0.16
		eye = V3(sin(a) * cos(el) * dist, sin(el) * dist + top * 0.3, cos(a) * cos(el) * dist)
		look = V3(0, lerp(top * 0.32 - 3, 16, near) + pre * 8, 0)
		if self.lift then local dn = 1 - smooth(b / 1.15) eye -= V3(0, dn * (self.lift - 8), 0) look -= V3(0, dn * (self.lift + 2), 0)
			-- never dive into the canyon walls
			local wall = smooth((abs(eye.X) - 26) / 14) local floorY = 84 - self.lift if eye.Y < floorY then eye = V3(eye.X, lerp(eye.Y, floorY, wall), eye.Z) end end
		fov = lerp(46, 88, near) + pre * 9
		if self.slamAt then fov -= 7 * exp(-(t - self.slamAt) * 6) end
	end
	local sh = self.shake * (b < 0 and 0.55 or 1)
	local q = self.real * 38
	o.cam = CFrame.lookAt(eye, look) * CFrame.Angles(sin(q) * 0.006 * sh, sin(q * 1.31 + 2) * 0.006 * sh, sin(q * 0.83 + 1) * 0.008 * sh) + V3(sin(q * 1.1), sin(q * 1.7 + 1), 0) * 0.22 * sh
	self.eye = eye
	o.fov = max(25, fov)
	if o.invert > 0.6 then self.manga = 1 end
	self.manga = max(0, self.manga - min(rdt, 0.05) * 3)
	o.manga, o.lights = self.manga, {}
	for i = #self.lamps, 1, -1 do local l = self.lamps[i] l.t += min(rdt, 0.05) if l.t >= l.life then table.remove(self.lamps, i) else table.insert(o.lights, { l.pos, l.color, l.range, l.power * (1 - l.t / l.life) }) end end
	o.title = outBack((t - self.TL - 0.35) / 0.4)
	o.mult = clamp01((t - self.TL - 0.9) / 1.1)
	if self:_once("title", self.TL + 0.35) then self:_kick(0.8) self:_snd("title", 1, 1) end
	return t >= self.duration
end

function Reveal:destroy() for _, p in ipairs(self.parts) do p:Destroy() end self.parts = {} end
return Reveal
