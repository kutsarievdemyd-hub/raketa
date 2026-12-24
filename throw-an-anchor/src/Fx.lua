--!nocheck
-- THROW AN ANCHOR! • Fx — спільні ефекти для кидка й штормів: іскри, кільця, блискавки, тряска.
local Fx = {}
Fx.__index = Fx
local V3, CF = Vector3.new, CFrame.new
local sin, cos, min, max, floor, pi = math.sin, math.cos, math.min, math.max, math.floor, math.pi
Fx.WHITE = Color3.new(1, 1, 1)
function Fx.clamp01(x) return x < 0 and 0 or x > 1 and 1 or x end
function Fx.smooth(x) x = Fx.clamp01(x) return x * x * (3 - 2 * x) end
function Fx.lerp(a, b, t) return a + (b - a) * t end
function Fx.outBack(x) x = Fx.clamp01(x) - 1 return 1 + 2.9 * x ^ 3 + 1.9 * x ^ 2 end
function Fx.outQuart(x) return 1 - (1 - Fx.clamp01(x)) ^ 4 end
-- темне кольорове небо для великих сцен
function Fx.night(c) local k = Color3.new() return { k:Lerp(c, 0.05), k:Lerp(c, 0.2), k:Lerp(c, 0.62) } end
function Fx.hex(h) return Color3.fromHex(h) end

function Fx.new(env, seed)
	return setmetatable({ env = env, seed = seed or 1, n = 0, parts = {}, live = {}, pool = {}, count = 0, limit = 220, shake = 0, stop = 0, flash = 0, invert = 0, manga = 0, lamps = {}, lights = {}, bolts = {} }, Fx)
end
function Fx:rnd(a, b) self.n += 1 local x = sin(self.n * 12.9898 + self.seed * 7.13) * 43758.5453 x = x - floor(x) if a then return a + (b - a) * x end return x end
function Fx:mesh(name, color, neon, tr)
	local p = self.env.mesh(name, color, neon)
	p.Transparency = tr or 0
	self.parts[p] = true
	return p
end
function Fx:drop(p) if self.parts[p] then self.parts[p] = nil p:Destroy() end end
function Fx:set(p, cf, size) self.env.set(p, cf, size) end
-- розмір: ефекти fx множать свій розмір, звичайні моделі зменшуються рівномірно до s
function Fx:dim(name, s)
	if name:sub(1, 2) == "fx" then return V3(s, s, s) end
	local n = self.env.native(name)
	return n * (s / max(n.X, n.Y, n.Z))
end
function Fx:snd(...) if self.env.sound then self.env.sound(...) end end
function Fx:kick(shake, stop) self.shake = max(self.shake, shake) if stop then self.stop = max(self.stop, stop) end end

-- справжнє світло: освітлює землю й стіни навколо вибуху
function Fx:light(pos, color, range, power, life) if #self.lamps < 14 then table.insert(self.lamps, { pos = pos, color = color, range = range, power = power, life = life or 0.4, t = 0 }) end end
function Fx:burst(name, color, life, fn, neon)
	local key = name .. (neon == false and "n" or "g")
	local list = self.pool[key]
	if not list then list = {} self.pool[key] = list end
	local p = table.remove(list)
	if not p then
		if self.count > self.limit then return end
		self.count += 1
		p = self:mesh(name, color, neon ~= false)
	elseif color then p.Color = color end
	table.insert(self.live, { p = p, t = 0, life = life, fn = fn, key = key })
end
function Fx:ring(pos, color, size, life, tilt, name)
	tilt = tilt or CFrame.identity
	self:burst(name or "fxring", color, life, function(k) local s = Fx.outQuart(k) * size + 0.5 return CF(pos) * tilt, V3(s, s * (name and 0.6 or 1.4), s), k * k end)
end
function Fx:star(pos, color, size, life) self:burst("fxstar", color, life or 0.3, function(k) local s = size * (0.35 + Fx.outQuart(k) * 0.65) return CF(pos) * CFrame.Angles(k, k * 0.6, 0), V3(s, s, s), k end) end
function Fx:spark(pos, vel, color, size, life, grav, name, drag)
	name = name or "fxball"
	local sp = V3(self:rnd(), self:rnd(), self:rnd()) * 9 * life
	local x, v = pos, vel
	self:burst(name, color, life, function(k, dt)
		v = v * (1 - min(1, (drag or 0.6) * dt)) + V3(0, -(grav or 0) * dt, 0)
		x += v * dt
		return CF(x) * CFrame.Angles(sp.X * k, sp.Y * k, sp.Z * k), self:dim(name, size * (k < 0.12 and k / 0.12 or 1 - max(0, (k - 0.55) / 0.45))), 0
	end, color ~= nil)
end
function Fx:spray(pos, n, speed, up, color, size, life, grav, name)
	for i = 1, n do local a = self:rnd() * 6.28 self:spark(pos, V3(cos(a) * speed * self:rnd(0.4, 1), up * self:rnd(0.5, 1.2), sin(a) * speed * self:rnd(0.4, 1)), i % 3 == 0 and Fx.WHITE or color, size * self:rnd(0.6, 1.3), life * self:rnd(0.7, 1.2), grav, name, 0.4) end
end
function Fx:puff(pos, n, speed, size, color, life)
	for i = 1, n do
		local a = i / n * 6.283 + self:rnd()
		local d, s0 = V3(cos(a), self:rnd(0, 0.35), sin(a)), size * self:rnd(0.7, 1.3)
		self:burst("k_cloud_big", color, life or 1, function(k) local s = s0 * (0.45 + k * 0.8) * (1 - k ^ 4) return CF(pos + d * Fx.outQuart(k) * speed) * CFrame.Angles(0, a * 3, 0), self:dim("k_cloud_big", s * 1.6), k ^ 3 end, false)
	end
end
-- справжня ламана блискавка з гілками
function Fx:bolt(from, to, color, w, branches)
	local dir, L = (to - from), (to - from).Magnitude
	local n = min(10, max(4, floor(L / 16)))
	local pts = {}
	for i = 0, n do
		local j = (i == 0 or i == n) and 0 or L * 0.055
		pts[i] = from + dir * (i / n) + V3(self:rnd(-j, j), self:rnd(-j, j) * 0.4, self:rnd(-j, j))
	end
	for i = 1, n do
		local a, b = pts[i - 1], pts[i]
		local base = CFrame.lookAt((a + b) / 2, b, math.abs((b - a).Unit.Y) > 0.98 and Vector3.xAxis or Vector3.yAxis) * CFrame.Angles(pi / 2, 0, 0)
		local len, ww = (b - a).Magnitude * 1.04, w * (0.95 - 0.5 * i / n)
		self:burst("b_rod", i % 3 == 0 and Fx.WHITE or color, 0.42, function(k)
			local on = k < 0.22 or (k > 0.34 and k < 0.6)
			local q = ww * (on and 1 or 0.45)
			return base, V3(q, len, q), on and 0 or 0.25 + k * 0.7
		end)
		if (branches or 0) > 0 and i > 1 and i < n and self:rnd() < 0.35 then
			branches -= 1
			self:bolt(b, b + V3(self:rnd(-1, 1) * L * 0.25, dir.Unit.Y * L * self:rnd(0.12, 0.28), self:rnd(-1, 1) * L * 0.25), color, w * 0.5, 0)
		end
	end
end
function Fx:begin(rdt) -- повертає час з урахуванням «стоп-кадру»
	rdt = min(rdt, 0.05)
	local dt = rdt
	if self.stop > 0 then self.stop -= rdt dt = rdt * 0.06 end
	self.flash = max(0, self.flash - rdt * 2.8)
	if self.invert > 0.6 then self.manga = 1 end
	self.manga = max(0, self.manga - rdt * 3)
	self.invert = max(0, self.invert - rdt * 9)
	self.lights = {}
	for i = #self.lamps, 1, -1 do
		local l = self.lamps[i]
		l.t += rdt
		if l.t >= l.life then table.remove(self.lamps, i) else table.insert(self.lights, { l.pos, l.color, l.range, l.power * (1 - l.t / l.life) }) end
	end
	self.shake = max(0, self.shake - self.shake * rdt * 5 - rdt * 0.05)
	return dt, rdt
end
function Fx:update(dt)
	for i = #self.live, 1, -1 do
		local f = self.live[i]
		f.t += dt
		local k = f.t / f.life
		if k >= 1 then
			f.p.Transparency = 1
			table.insert(self.pool[f.key], f.p)
			self.live[i] = self.live[#self.live]
			self.live[#self.live] = nil
		else
			local cf, s, tr = f.fn(k, dt)
			if self.eye then -- ніщо не затуляє камеру
				local d = (cf.Position - self.eye).Magnitude
				local b = typeof(s) == "number" and 1 or max(s.X, s.Y, s.Z)
				local far = (f.key:sub(1, 2) == "b_" and b > 20 or b < 9) and 18 or 26
				if d < far then s *= max(0.03, (d - 7) / (far - 7)) end
			end
			self:set(f.p, cf, s)
			f.p.Transparency = Fx.clamp01(tr or 0)
		end
	end
end
function Fx:shaken(cam, t)
	self.eye = cam.Position
	local sh, q = self.shake, t * 38
	return cam * CFrame.Angles(sin(q) * 0.006 * sh, sin(q * 1.31 + 2) * 0.006 * sh, sin(q * 0.83 + 1) * 0.008 * sh) + V3(sin(q * 1.1), sin(q * 1.7 + 1), 0) * 0.22 * sh
end
function Fx:destroy() for p in pairs(self.parts) do p:Destroy() end self.parts, self.live, self.pool = {}, {}, {} end
return Fx
