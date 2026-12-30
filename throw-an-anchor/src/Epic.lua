--!nocheck
-- THROW AN ANCHOR! • Epic — the big library of animations:
--   Epic.hit    : 100 anchors, every one hits the ground in its own way (13 kinds of strikes with its own emblem)
--   Epic.fly    : what flies around the anchor, how it spins, glass gates, giants of every world
--   Epic.ritual : what every world does while the core charges
--   Epic.omen   : scenes of the rarest special throws (dragon, ghost fleet, time stop, titan, big bang)
--   Epic.Land / Prop / Hero : 10 x 10 x 8 ways for an island to appear
local Fx = require(script.Parent:WaitForChild("Fx"))
local Map = require(script.Parent:WaitForChild("Map"))
local Islands = require(script.Parent:WaitForChild("Islands"))
local Epic = {}
local V3, CF, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, abs, max, min, floor, pi, exp = math.sin, math.cos, math.abs, math.max, math.min, math.floor, math.pi, math.exp
local clamp01, smooth, lerp, outBack, outQuart, hex = Fx.clamp01, Fx.smooth, Fx.lerp, Fx.outBack, Fx.outQuart, Fx.hex
local WHITE, DARK = Color3.new(1, 1, 1), hex("0a0c1c")
local FAR = CF(0, -600, 0)

-- a one-shot model with a delay; fn(q) → cframe, size, transparency
local function pop(fx, name, delay, life, fn, color, neon)
	local T = delay + life
	fx:burst(name, color, T, function(k)
		local q = (k * T - delay) / life
		if q < 0 then return FAR, 0.05, 1 end
		return fn(min(q, 1))
	end, neon or false)
end
local function inout(q, a, b) return outBack(q / a) * (1 - smooth((q - b) / (1 - b))) end

---------------------------------------------------------------- ANCHORS
local OLD = { "p_gear", "n_tree_oak", "n_sword", "n_ghost_skull", "n_fish", "p_icespikes", "p_sakura", "n_meteor", "p_lollipop", "n_ghost", "x_rock_crystalsLargeB", "p_gear", "p_harp", "p_saturn", "p_throne" }
function Epic.emblem(model) return OLD[model] or "b_em" .. model end

-- free angle: i of n around the anchor, but never between the camera and the anchor
local function around(T, i, n, gap) local a, g = T.camA or 0.95, gap or 0.75 return a + g + (2 * pi - 2 * g) * (i - 0.5) / n end

local HIT = {}
function HIT.erupt(T, fx, G, e, c, lv) -- a ring of giants breaks out of the ground
	local n = 7 + lv
	for i = 1, n do
		local a, r = around(T, i, n), 13 + (i % 2) * 7
		local x, z = V3(cos(a), 0, sin(a)) * r, 10 + (i % 3) * 3 + lv
		pop(fx, e, i * 0.022, 1.15, function(q) local h = inout(q, 0.22, 0.74) return CF(G + x + V3(0, z * (h - 0.55), 0)) * ang(0, pi / 2 - a, 0) * ang(0.28 * sin(q * 20) * exp(-q * 6), 0, 0), fx:dim(e, z * max(0.05, h)), 0 end)
		if i % 2 == 0 then fx:puff(G + x, 2, 5, 3, WHITE, 0.6) end
	end
end
function HIT.rain(T, fx, G, e, c, lv) -- they fall from the sky and stick in the ground
	local n = 10 + lv * 2
	for i = 1, n do
		local a, r = around(T, i * 5 % n + 0.5, n), fx:rnd(9, 30)
		local x, z, spin, d = G + V3(cos(a) * r, 0, sin(a) * r), fx:rnd(6, 10) + lv * 0.5, fx:rnd(-6, 6), i * 0.028
		local hit
		pop(fx, e, d, 1.3, function(q)
			local f = clamp01(q / 0.2)
			if f >= 1 and not hit then hit = true fx:ring(x + V3(0, 0.6, 0), c, 9, 0.35) fx.shake = max(fx.shake, 1.2) if i % 3 == 0 then fx:snd("hit", 0.5, 1.2) end end
			return CF(x + V3(0, z * 0.42 + (1 - f * f) * 95, 0)) * ang((1 - f) * spin, a, 0.25 * sin(i)), fx:dim(e, z * (1 - smooth((q - 0.8) / 0.2))), 0
		end)
		pop(fx, "b_rod", d, 0.3, function(q) return CF(x + V3(0, 45 * (1 - q) + 8, 0)), V3(1.4 * (1 - q), 60, 1.4 * (1 - q)), 0.35 + q * 0.6 end, c, true)
	end
end
function HIT.helix(T, fx, G, e, c, lv) -- a double helix climbs into the sky
	for i = 1, 14 + lv do
		local s = i % 2 * pi
		pop(fx, e, i * 0.03, 0.85, function(q) local a = s + q * 9 + i * 0.12 local r = 9 + q * 9 return CF(G + V3(cos(a) * r, 2 + q * q * 62, sin(a) * r)) * ang(q * 6, -a, 0), fx:dim(e, 6.5 * min(1, q * 7) * (1 - q * 0.55)), 0 end)
	end
	pop(fx, "b_rod", 0, 0.8, function(q) local w = 9 * (1 - q) ^ 2 return CF(G + V3(0, 70, 0)), V3(w, 140, w), 0.3 + q * 0.6 end, c, true)
end
function HIT.shock(T, fx, G, e, c, lv) -- three waves roll along the ground
	for w = 1, 3 do
		for i = 1, 9 do
			local a = around(T, i, 9) + w * 0.12
			pop(fx, e, (w - 1) * 0.09, 0.62, function(q) local r = 5 + outQuart(q) * (24 + w * 9) return CF(G + V3(cos(a) * r, 2.2 + abs(sin(q * 9)) * 5 * (1 - q), sin(a) * r)) * ang(q * 12, pi / 2 - a, 0), fx:dim(e, (4 + w) * min(1, q * 8) * (1 - smooth((q - 0.7) / 0.3))), 0 end)
		end
		pop(fx, "fxring", (w - 1) * 0.09, 0.55, function(q) local s = 8 + outQuart(q) * (30 + w * 10) return CF(G + V3(0, 1.2 * w, 0)), V3(s, s * 1.2, s), q * q end, w == 2 and WHITE or c, true)
	end
end
function HIT.slash(T, fx, G, e, c, lv) -- three giant sword cuts through the screen
	for i = 1, 3 do
		local roll = ({ 0.75, -0.75, 0.05 })[i]
		for w = 1, 2 do
			pop(fx, "b_rod", (i - 1) * 0.085, 0.36, function(q)
				local l, h = min(1, q / 0.16), 1 - smooth((q - 0.3) / 0.7)
				return CF(G + V3(0, 9, -7)) * ang(0, (T.camA or 0.95) * -1 + pi / 2, 0) * ang(0, 0, pi / 2 + roll) * CF(0, (1 - l) * 40, 0), V3((w == 1 and 3.4 or 1.4) * h, 95 * l, 0.6), w == 1 and 0.35 or 0
			end, w == 1 and c or WHITE, true)
		end
	end
	for i = 1, 14 do local a, u, s = fx:rnd() * 6.28, fx:rnd(0.2, 1), fx:rnd(22, 46) pop(fx, e, 0.24, 0.8, function(q) return CF(G + V3(cos(a) * s * q, 8 + u * 34 * q - 38 * q * q, sin(a) * s * q - 4)) * ang(q * 9, a, q * 7), fx:dim(e, 5 * (1 - q * q)), 0 end) end
	fx.invert = max(fx.invert, 0.8)
end
function HIT.pillars(T, fx, G, e, c, lv) -- columns of light, one after another
	for i = 1, 8 do
		local a = around(T, i, 8)
		local x = G + V3(cos(a), 0, sin(a)) * 22
		pop(fx, "b_rod", i * 0.045, 0.75, function(q) local w = 5.5 * (1 - q) ^ 1.5 + 0.1 return CF(x + V3(0, 60 * min(1, q * 7), 0)), V3(w, 120 * min(1, q * 7), w), 0.25 + q * 0.6 end, i % 2 == 0 and WHITE or c, true)
		pop(fx, e, i * 0.045 + 0.05, 1, function(q) return CF(x + V3(0, 4 + outQuart(q) * 26, 0)) * ang(0, q * 11, 0), fx:dim(e, 9 * inout(q, 0.2, 0.7)), 0 end)
	end
end
function HIT.giant(T, fx, G, e, c, lv) -- one GIANT emblem drops on the anchor
	local z, hit = 26 + lv * 3, nil
	pop(fx, e, 0, 1.25, function(q)
		local f = clamp01(q / 0.2)
		if f >= 1 and not hit then hit = true fx:kick(4, 0.12) fx.invert = 1 fx:snd("boom", 1.1, 0.8) for i = 1, 3 do fx:ring(G + V3(0, 1 + i, 0), i == 2 and WHITE or c, 26 + i * 12, 0.45 + i * 0.1) end fx:puff(G + V3(0, 0, -14), 9, 30, 7, WHITE, 0.9) end
		local sq = f >= 1 and exp(-(q - 0.2) * 14) * cos((q - 0.2) * 50) or 0
		return CF(G + V3(-3, z * 0.5 + (1 - f * f) * 110, -17)) * ang(0, (1 - f) * 7 + 0.4, 0), fx:dim(e, z * (1 - smooth((q - 0.78) / 0.22))) * V3(1 + sq * 0.25, 1 - sq * 0.3, 1 + sq * 0.25), 0
	end)
end
function HIT.orbit(T, fx, G, e, c, lv) -- spin around, then shoot away
	for i = 1, 10 do
		local a0 = i / 10 * 2 * pi
		pop(fx, e, 0, 1.15, function(q) local go = max(0, q - 0.55) / 0.45 local a = a0 + min(q, 0.55) ^ 1.6 * 24 local r = 13 * outBack(q / 0.2) + go * go * 90 return CF(G + V3(cos(a) * r, 10 + sin(a0 * 3) * 3 + go * 12, sin(a) * r)) * ang(q * 14, -a, 0), fx:dim(e, 6 * min(1, q * 8) * (1 - go * 0.6)), 0 end)
	end
	for i = 1, 3 do pop(fx, "fxring", i * 0.08, 0.6, function(q) return CF(G + V3(0, 10, 0)) * ang(i * 0.7, q * 4, i), V3(16, 16, 16) * outBack(q * 2), 0.2 + q * 0.8 end, i == 2 and WHITE or c, true) end
end
function HIT.fountain(T, fx, G, e, c, lv)
	for i = 1, 22 + lv do
		local a, s, u = fx:rnd() * 6.28, fx:rnd(8, 30), fx:rnd(48, 78)
		pop(fx, e, i * 0.014, 1.35, function(q) local t = q * 1.35 return CF(G + V3(cos(a) * s * t, max(1, u * t - 56 * t * t), sin(a) * s * t - 3)) * ang(t * 8, a, t * 5), fx:dim(e, (3.5 + i % 4) * min(1, q * 9) * (1 - smooth((q - 0.8) / 0.2))), 0 end)
	end
end
function HIT.tornado(T, fx, G, e, c, lv)
	for i = 1, 9 do local z = 9 + i * 3.4 pop(fx, "b_swirl", i * 0.025, 0.95, function(q) local s = z * outBack(q * 3) return CF(G + V3(sin(q * 9 + i * 0.4) * i * 0.35, i * 4.6 - 3, cos(q * 9 + i * 0.4) * i * 0.35 - 4)) * ang(0, -q * 19 - i, 0), V3(s, 0.8, s), 0.15 + 0.85 * smooth((q - 0.6) / 0.4) end, i % 2 == 0 and WHITE or c, true) end
	for i = 1, 12 do pop(fx, e, i * 0.03, 0.95, function(q) local a = i * 2.4 + q * 13 local h = (i / 12 + q * 0.5) * 34 local r = 6 + h * 0.42 return CF(G + V3(cos(a) * r, h, sin(a) * r - 4)) * ang(q * 9, a, 0), fx:dim(e, 5.4 * inout(q, 0.15, 0.7)), 0 end) end
end
function HIT.line(T, fx, G, e, c, lv) -- a wave of giants runs down the corridor
	for i = 1, 11 do
		local z = 6 + i * 1.7
		pop(fx, e, i * 0.045, 0.8, function(q) local h = inout(q, 0.25, 0.6) return CF(G + V3(sin(i * 1.9) * 9 - 2, z * (h - 0.5), -8 - i * 11)) * ang(-0.35 * h, 0.3 * sin(i), 0), fx:dim(e, z * max(0.05, h)), 0 end)
		pop(fx, "fxring", i * 0.045, 0.45, function(q) local s = 6 + q * z return CF(G + V3(sin(i * 1.9) * 9 - 2, 0.8, -8 - i * 11)), V3(s, s, s), q end, c, true)
	end
end
function HIT.storm(T, fx, G, e, c, lv)
	for i = 1, 7 do
		local a, r = around(T, i, 7), 11 + i % 3 * 8
		local x, hit = G + V3(cos(a) * r, 0, sin(a) * r), nil
		pop(fx, e, i * 0.055, 0.8, function(q)
			if not hit then hit = true fx:bolt(x + V3(fx:rnd(-12, 12), 85, fx:rnd(-12, 0)), x, i % 2 == 0 and WHITE or c, 1.5, 1) fx.flash = max(fx.flash, 0.14) fx.shake = max(fx.shake, 1.4) fx:light(x + V3(0, 9, 0), c, 50, 5, 0.3) end
			return CF(x + V3(0, 4.5 + 3 * sin(q * pi), 0)) * ang(0, q * 5, 0), fx:dim(e, 9 * inout(q, 0.12, 0.65)), 0
		end)
	end
	fx:snd("thunder", 0.8, 1)
end
function HIT.implode(T, fx, G, e, c, lv) -- everything is sucked in, silence, blast
	local C, hit = G + V3(0, 7, 0), nil
	for i = 1, 16 do
		local h, a = 1 - 2 * (i - 0.5) / 16, i * 2.4
		local d = V3(cos(a) * (1 - h * h) ^ 0.5, abs(h), sin(a) * (1 - h * h) ^ 0.5)
		pop(fx, e, 0, 1, function(q)
			local r
			if q < 0.38 then r = 30 * (1 - (q / 0.38) ^ 2) + 3 else
				if not hit then hit = true fx:kick(3.4, 0.08) fx.flash, fx.invert = max(fx.flash, 0.4), 0.8 fx:snd("boom", 1, 1.2) fx:ring(C, c, 42, 0.5, ang(0.4, 0, 0.3)) fx:ring(C, WHITE, 34, 0.4, ang(1.3, 0, 0)) fx:light(C, c, 60, 7, 0.5) end
				r = 3 + outQuart((q - 0.38) / 0.62) * 46
			end
			return CF(C + d * r) * ang(q * 9, a, q * 6), fx:dim(e, 5.6 * min(1, q * 8) * (1 - smooth((q - 0.72) / 0.28))), 0
		end)
	end
end
local HITS = { "erupt", "rain", "helix", "shock", "slash", "pillars", "giant", "orbit", "fountain", "tornado", "line", "storm", "implode" }
Epic.HITS = HITS
-- every anchor has its own order of strikes: 3 rounds are never the same
function Epic.hit(T, lvl)
	local fx, m = T.fx, T.model
	local step = ({ 1, 2, 3, 4, 5, 6 })[m % 6 + 1]
	local key = HITS[(m * 5 + (lvl - 1) * step) % #HITS + 1]
	T.lastStrike = key
	HIT[key](T, fx, T.G, Epic.emblem(m), T.g, lvl)
	fx:light(T.G + V3(0, 8, 0), T.g, 60, 6, 0.45)
end

-- the flight: rotation of the anchor and what follows it
local SPIN = {
	function(t, v) return ang(-1.15, 0, v) * ang(0, 0, t * 17) end,                       -- roll
	function(t, v) return ang(-t * 15, 0, v) end,                                          -- tumble forward
	function(t, v) return ang(-1.55, 0, v) * ang(0, t * 24, 0) end,                       -- drill
	function(t, v) return ang(-0.15, t * 14, v) * ang(0, 0, 0.5) end,                     -- spinning top
	function(t, v) return ang(-1.2 + 0.35 * sin(t * 9), 0.5 * sin(t * 6), v + 0.6 * sin(t * 7)) * ang(0, 0, floor(t * 3) * pi * 2 + smooth(t * 3 % 1 * 1.6) * 2 * pi) end, -- spin, stop, spin
	function(t, v) return ang(-1.3, 0, v) * ang(0, 0, -t * 26) end,                       -- saw
}
function Epic.spin(T, v) return SPIN[T.model % #SPIN + 1](T.real, v) end
local TRAIL = {}
function TRAIL.orbit(T, fx, e, g, own) for i, p in ipairs(own(4, e)) do local a = i / 4 * 2 * pi + T.real * 7 fx:set(p, CF(T.pos + V3(cos(a) * 8.5, sin(a) * 6.5, 3 + 2 * sin(a * 2))) * ang(T.real * 5, a, 0), fx:dim(e, 4.2)) end end
function TRAIL.wake(T, fx, e) if T:_every("wake", 0.055) then local at, a = T.pos, fx:rnd() * 6.28 local d = V3(cos(a) * fx:rnd(6, 14), sin(a) * 9, 0) fx:burst(e, nil, 0.85, function(q) return CF(at + d * outQuart(q) + V3(0, -9 * q * q, 12 * q)) * ang(q * 9, a, q * 6), fx:dim(e, 4.4 * min(1, q * 8) * (1 - q * 0.8)), 0 end, false) end end
function TRAIL.race(T, fx, e, g, own) for i, p in ipairs(own(6, e)) do local s, row = i % 2 == 0 and 1 or -1, floor((i - 1) / 2) fx:set(p, CF(T.pos.X * 0.4 + s * (17 + row * 4), 3.4 + abs(sin(T.real * 11 + i * 1.3)) * 6, T.pos.Z + 2 - row * 13) * ang(-T.real * 9, 0, 0), fx:dim(e, 6 + row)) end end
function TRAIL.tunnel(T, fx, e, g) if T:_every("tunnel", 0.13) then local z, a = T.pos.Z - 95, T.real * 2 for i = 1, 5 do local q0 = a + i * 1.257 local at = V3(T.pos.X * 0.6 + cos(q0) * 21, 18 + sin(q0) * 15, z) fx:burst(e, nil, 0.75, function(q) return CF(at) * ang(0, q * 8, 0), fx:dim(e, 5 * inout(q, 0.25, 0.8)), 0 end, false) end fx:burst("fxring", g, 0.75, function(q) return CF(T.pos.X * 0.6, 18, z) * ang(pi / 2, 0, 0), V3(27, 9, 21), 0.35 + q * 0.6 end) end end
function TRAIL.ghost(T, fx, e, g) if T:_every("ghost", 0.075) then local at, r = T.pos, T.rot fx:burst("b_anchor" .. T.model, g, 0.36, function(q) return CF(at + V3(0, 0, q * 4)) * r, T.asize * (0.95 + q * 0.25), 0.5 + q * 0.5 end) end TRAIL.wakeSlow(T, fx, e) end
function TRAIL.wakeSlow(T, fx, e) if T:_every("wake2", 0.16) then local at, a = T.pos, fx:rnd() * 6.28 fx:burst(e, nil, 0.9, function(q) return CF(at + V3(cos(a) * 12 * q, sin(a) * 9 * q, 10 * q)) * ang(q * 7, a, 0), fx:dim(e, 4.5 * min(1, q * 8) * (1 - q * 0.7)), 0 end, false) end end
function TRAIL.wings(T, fx, e, g, own) for i, p in ipairs(own(8, e)) do local s, n = i % 2 == 0 and 1 or -1, floor((i - 1) / 2) + 1 local fl = 0.35 * sin(T.real * 13) fx:set(p, CF(T.pos + V3(s * (4 + n * 4), 1 + n * (1.6 + fl * 3.4), 4 + n * 1.6)) * ang(0, 0, s * (0.4 + fl)), fx:dim(e, 5.6 - n * 0.7)) end end
local TRAILS = { "orbit", "wake", "race", "tunnel", "ghost", "wings" }
function Epic.fly(T)
	local fx = T.fx
	TRAIL[TRAILS[floor(T.model * 7 / 3) % #TRAILS + 1]](T, fx, Epic.emblem(T.model), T.g, function(n, name)
		if not T.pack then T.pack = {} for i = 1, n do T.pack[i] = fx:mesh(name) end end
		return T.pack
	end)
end
function Epic.flyEnd(T) for _, p in ipairs(T.pack or {}) do local at, a = T.pos, T.fx:rnd() * 6.28 T.fx:drop(p) end T.pack = nil end
-- how the anchor jumps between the hits; u 0..1, sign → extra rotation, side offset
local JUMP = {
	function(u, s) return ang(0, 0, s * 6 * pi * smooth(u)), V3(0, 0, 0) end,
	function(u, s) return ang(-4 * pi * smooth(u), 0, 0), V3(0, 0, 0) end,
	function(u, s) return ang(0, 10 * pi * smooth(u), 0), V3(0, 0, 0) end,
	function(u, s) local a = 2 * pi * smooth(u) return ang(0, 0, s * 2 * pi * smooth(u)), V3(sin(a) * 13 * s, 0, (cos(a) - 1) * 9) end,
	function(u, s) return ang(2 * pi * smooth(u), 4 * pi * smooth(u), 0), V3(s * 7 * sin(u * pi), 0, -12 * sin(u * pi)) end,
}
function Epic.jump(T, u, s) return JUMP[(T.model + (T.round or 1)) % #JUMP + 1](u, s) end

---------------------------------------------------------------- GATES OF GLASS AND GIANTS
function Epic.gate(T, z, c, zn) -- the glass wall between two zones breaks
	local fx = T.fx
	local at, X = V3(0, 0, z), T.pos
	for i = 1, 30 do
		local x, y = ((i - 1) % 6 - 2.5) * 12, (floor((i - 1) / 6) + 0.5) * 8.6
		local d = V3(x - X.X, y - X.Y, 0)
		local v = d.Unit * (900 / (d.Magnitude + 14))
		local r, s = V3(fx:rnd(-9, 9), fx:rnd(-9, 9), fx:rnd(-9, 9)), fx:rnd(0.5, 1)
		fx:burst("b_cube", i % 4 == 0 and WHITE or c, 0.85, function(q) return CF(at + V3(x, y, 0) + v * q + V3(0, -26 * q * q, -120 * outQuart(q))) * ang(r.X * q, r.Y * q, r.Z * q), V3(8.5 * s, 6 * s, 0.5) * (1 - q * 0.8), 0.5 + q * 0.45 end)
	end
	fx:snd("glass", 0.9, 1) fx.stop = max(fx.stop, 0.045)
	fx:light(V3(X.X, X.Y, z), c, 50, 2.5, 0.35)
end
local GIANT = {
	meadow = { "k_building_castle_blue", "rise" }, desert = { "p_anubis", "rise" }, jungle = { "n_trex", "leap" }, pirate = { "p_ship", "leap" }, frost = { "n_yeti", "stomp" }, sakura = { "p_torii", "stomp" },
	inferno = { "n_dragon", "chase" }, candy = { "n_cake", "stomp" }, haunted = { "n_ghost", "chase" }, city = { "n_robot_large", "stomp" }, cosmos = { "p_ufo", "chase" }, feast = { "n_burger", "roll" },
	fairy = { "n_stag", "leap" }, clock = { "p_gear", "roll" }, olympus = { "p_statuegod", "rise" }, toys = { "p_robotgiant", "stomp" }, treasure = { "d_coin", "roll" }, void = { "p_tentacle", "rise" },
}
function Epic.giant(T, zn)
	local fx, w = T.fx, Islands.Worlds[zn].id
	local e, mode = GIANT[w][1], GIANT[w][2]
	local s = zn % 2 == 0 and 1 or -1
	local Z, X = T.pos.Z, T.pos.X
	local c = hex(Map.Zones[w][2][3])
	if mode == "rise" then
		for i = -1, 1, 2 do local at, a0 = V3(i * 33, 0, Z - 215), i pop(fx, e, 0, 1.7, function(q) local h = outBack(q / 0.22) return CF(at + V3(0, 48 * (h - 0.5), 0)) * ang(0, -i * 0.5, i * 0.2 * smooth((q - 0.15) / 0.3)), fx:dim(e, 48), 0 end) fx:puff(at, 7, 20, 8, WHITE, 1) end
	elseif mode == "leap" then
		pop(fx, e, 0, 1.25, function(q) return CF(lerp(-74, 74, q) * s, 14 + sin(q * pi) * 34, Z - 235 + q * 30) * ang(0, s * pi / 2, 0) * ang(0.7 - q * 1.4, 0, 0), fx:dim(e, 40), 0 end)
	elseif mode == "stomp" then
		for i = 1, 2 do
			local at, hit = V3((i == 1 and -s or s) * 25, 0, Z - 130 - i * 85), nil
			pop(fx, e, (i - 1) * 0.16, 1.3, function(q) local f = clamp01(q / 0.24) if f >= 1 and not hit then hit = true fx:kick(2.4, 0.03) fx:snd("slam", 0.8, 0.9) fx:ring(at + V3(0, 1, 0), c, 40, 0.6) fx:puff(at, 8, 26, 7, WHITE, 0.9) end return CF(at + V3(0, 17 + (1 - f * f) * 110, 0)) * ang(0, -0.35 * (at.X > 0 and 1 or -1), 0), fx:dim(e, 34), 0 end)
		end
	elseif mode == "chase" then
		for i = -1, 1, 2 do pop(fx, e, (i + 1) * 0.06, 1.5, function(q) local z = T.pos.Z + 34 - q * 150 return CF(i * (30 - 12 * sin(q * pi)) + T.pos.X * 0.5, 21 + 6 * sin(q * 7 + i), z) * ang(0.15, pi, i * 0.4 * cos(q * 5)), fx:dim(e, 24), 0 end) end
	else -- roll
		for i = -1, 1, 2 do pop(fx, e, 0, 1.4, function(q) return CF(i * 27, 15 + abs(sin(q * 9)) * 8, Z - 210 + q * 190) * ang(q * 9, i * 0.4, 0), fx:dim(e, 28), 0 end) end
	end
	fx.shake = max(fx.shake, 1) fx:snd("roar", 0.7, 0.8 + zn * 0.03)
end

---------------------------------------------------------------- THINGS ON THE FLOOR ARE ALIVE
-- list: { part, cf, size, alive }. They jump when the anchor flies over them and are blown away by the strike
function Epic.props(T, list)
	local fx, t = T.fx, T.real
	T.moved = T.moved or {}
	local G = T.crater and T.G
	for n, q in ipairs(list) do
		local at = q.cf.Position
		local m = T.moved[q]
		if G and (not m or not m.blow) and abs(at.Z - G.Z) < 66 then
			local d = V3(at.X - G.X, 0, at.Z - G.Z)
			if d.Magnitude < 62 then m = { t = t + d.Magnitude / 170, blow = true, d = (d.Magnitude > 1 and d.Unit or V3(0, 0, -1)) } T.moved[q] = m end
		elseif not m and (T.st == "fly" or T.st == "slam") and T.pos.Z < at.Z + 14 and T.pos.Z > at.Z - 30 then
			m = { t = t, s = n % 2 == 0 and 1 or -1 } T.moved[q] = m
		end
		if m and m.blow then
			local u = (t - m.t) / 0.95
			if u >= 1 then if not m.gone then m.gone = true fx:set(q.part, FAR, q.size) end
			elseif u > 0 then
				-- away from the anchor, never into the camera
				local side = V3(m.d.X * 1.3 + (m.d.X >= 0 and 0.25 or -0.25), 0, -abs(m.d.Z) - 0.35)
				fx:set(q.part, CF(at + side * (85 * outQuart(u)) + V3(0, 58 * u - 46 * u * u, 0)) * ang(u * 9, n, u * 7) * (q.cf - at), q.size * (1 - u * u))
			end
		elseif m then
			local u = (t - m.t) / 0.75
			if u < 1 then
				local h = abs(sin(u * 2 * pi)) * (1 - u)
				fx:set(q.part, CF(0, h * 10, 0) * q.cf * ang(0, m.s * 2 * pi * smooth(u), 0.35 * m.s * sin(u * 12) * (1 - u)), q.size * V3(1 - 0.18 * h, 1 + 0.3 * h, 1 - 0.18 * h))
			elseif not m.done then m.done = true fx:set(q.part, q.cf, q.size) end
		elseif q.alive and abs(at.Z - T.pos.Z) < 330 then
			local h = abs(sin(t * 5 + n * 1.7))
			fx:set(q.part, CF(0, h * 1.1, 0) * q.cf * ang(0, 0.5 * sin(t * 1.3 + n), 0), q.size * V3(1 + 0.06 * (1 - h), 0.94 + 0.09 * h, 1 + 0.06 * (1 - h)))
			q.dirty = true
		end
	end
end
function Epic.restore(T, list) for _, q in ipairs(list) do if (T.moved and T.moved[q]) or q.dirty then q.dirty = nil T.fx:set(q.part, q.cf, q.size) end end T.moved = nil end

---------------------------------------------------------------- LIFE IN THE AIR: weather and flyers of every world, birds and clouds over the base
-- mote: mesh, colours, size, fall, sway, how many | flyer: model, size, how many
local LIFE = {
	base = { "fxpetal", { "ffffff", "ffe98a" }, 0.6, 1.4, 5, 14, "n_blob_bird", 7, 6 },
	meadow = { "fxpetal", { "ffffff", "ffe45a", "ff9ad0" }, 0.8, 2, 6, 26, "n_monarch", 5, 4 }, desert = { "fxball", { "ffe0a0", "e8b868" }, 0.4, 0.6, 16, 34, "n_wyvern", 11, 2 },
	jungle = { "fxpetal", { "5ad04a", "b8ff6a", "2f9a3f" }, 1, 5, 7, 26, "n_pebble_flyer", 7, 3 }, pirate = { "fxball", { "ffffff", "c8f8ff" }, 0.5, -3, 3, 24, "n_blob_bird", 6, 4 },
	frost = { "fxball", { "ffffff", "e0f4ff" }, 0.7, 11, 5, 44, "n_pebble_flyer", 6, 2 }, sakura = { "fxpetal", { "ffb0d4", "ff8abf", "ffffff" }, 1, 5, 9, 40, "n_monarch", 5, 3 },
	inferno = { "fxstar", { "ff8a2a", "ffd24a", "ff4a1c" }, 0.9, -9, 5, 38, "n_dragon_whelp", 9, 3 }, candy = { "fxball", { "ff6fb0", "7fe3ff", "fff0a0", "ffffff" }, 0.8, 5, 3, 30, "p_balloon", 11, 3 },
	haunted = { "fxball", { "8affa0", "d0ffd8" }, 0.6, -1.6, 8, 26, "n_bat", 6, 5 }, city = { "fxstar", { "fff0b0", "ff8ad0" }, 0.5, 1, 4, 18, "n_robot_flyer", 6, 4 },
	cosmos = { "fxstar", { "ffffff", "6ffff0", "ff8aea" }, 0.9, 0.4, 3, 36, "x_craft_speederA", 12, 3 }, feast = { "fxstar", { "ffe07a", "ffffff" }, 0.6, 3, 4, 20, "n_bee", 6, 4 },
	fairy = { "fxstar", { "9affd8", "ffb0f0", "fff6a0" }, 0.8, -1.5, 8, 36, "n_fluffy_flyer", 6, 4 }, clock = { "fxball", { "ffd890", "ffffff" }, 0.5, -5, 3, 22, "p_zeppelin", 20, 2 },
	olympus = { "fxpetal", { "ffffff", "ffe9a0" }, 0.9, 3, 7, 24, "n_fluffy_flyer", 6, 3 }, toys = { "fxpetal", { "ff5a5a", "ffd84a", "4ab8ff", "5ad67a" }, 0.9, 6, 6, 36, "p_balloon", 11, 4 },
	treasure = { "fxstar", { "ffd84a", "fff4b0", "7de8ff" }, 0.9, 4, 2, 34, "n_bat", 5, 3 }, void = { "fxshard", { "c25aff", "ff5ac8", "6a3ad0" }, 1.1, -3, 6, 32, "p_eyeball", 6, 4 },
}
local Life = {}
Life.__index = Life
-- who walks in the harbour: model, height, speed, where
local FOLK = { { "n_blocky_a", 5, 3.4, -80, 3 }, { "n_shiba", 2.6, 5, "ring" }, { "n_mini_male_a", 4.2, 3, "ring" }, { "n_pug", 2.2, 3.8, -78, 4.6 }, { "n_mini_male_b", 4.4, 3.8, 10, 3.4 }, { "n_cat", 2.2, 4.6, 14, 4.8 }, { "n_fox", 2.6, 6, -60, 1.5 }, { "n_goblin", 4.4, 2.6, "ring" } }
function Epic.life(env) return setmetatable({ fx = Fx.new(env), t = 0, own = {} }, Life) end
function Life:_set(w) -- another world: other weather
	for _, q in ipairs(self.own) do self.fx:drop(q.p) end
	self.own, self.w = {}, w
	if not w then return end
	local L, fx = LIFE[w], self.fx
	local weak = fx.env.weak
	for i = 1, weak and floor(L[6] / 3) or L[6] do
		table.insert(self.own, { p = fx:mesh(L[1], hex(L[2][i % #L[2] + 1]), true, 0.1), o = V3(fx:rnd() * 120, fx:rnd() * 70, fx:rnd() * 120), k = fx:rnd(0.6, 1.4) })
	end
	for i = 1, weak and 1 or L[9] do table.insert(self.own, { p = fx:mesh(L[7]), fly = i, a = fx:rnd() * 6.28, r = fx:rnd(16, 32), h = fx:rnd(26, 44), v = fx:rnd(0.5, 0.9), z = fx:rnd(-70, 30) }) end
	if w == "base" then
		for i, k in ipairs(FOLK) do if not weak or i <= 4 then table.insert(self.own, { p = fx:mesh(k[1]), folk = i, k = k }) end end
		for i = 1, weak and 5 or 16 do table.insert(self.own, { p = fx:mesh("k_cloud_big", WHITE), cloud = i, a = i / 16 * 2 * pi * (weak and 3.2 or 1), r = fx:rnd(300, 620), h = fx:rnd(-130, 120), z = fx:rnd(60, 130) }) end
		for i = 1, 3 do table.insert(self.own, { p = fx:mesh(i == 3 and "p_zeppelin" or "p_balloon"), ship = i, a = i * 2.1, r = 210 + i * 40, h = 40 + i * 22, z = i == 3 and 60 or 26 }) end
	end
end
-- w: id of the world, "base" or nil (nothing); eye: where the camera is
function Life:step(dt, w, eye)
	if w ~= self.w then self:_set(w) end
	if not w then return end
	self.t += dt
	local L, fx, t = LIFE[w], self.fx, self.t
	for n, q in ipairs(self.own) do
		if q.o then
			local s = t * q.k
			local x = V3((q.o.X + sin(s * 0.7 + n) * L[5] - eye.X) % 120 - 60, (q.o.Y - s * L[4] - eye.Y) % 70 - 35, (q.o.Z + cos(s * 0.5 + n) * L[5] + t * 3 - eye.Z) % 120 - 60)
			-- small at the borders of the box and in front of the lens
			local e = min(1, (60 - max(abs(x.X), abs(x.Z))) / 10, (35 - abs(x.Y)) / 6, max(0, x.Magnitude - 5) / 8)
			if (eye + x).Y < 0.4 and w ~= "base" then e = 0 end
			local z = max(0.02, L[3] * q.k * e * (0.8 + 0.2 * sin(s * 6 + n)))
			fx:set(q.p, CF(eye + x) * ang(s * 2, s * 1.3 + n, s), V3(z, z, z))
		elseif q.fly then
			local base = w == "base"
			local a = q.a + t * q.v * (q.fly % 2 == 0 and -1 or 1)
			local dir = q.fly % 2 == 0 and -1 or 1
			local r = base and 70 + q.r * 2 or q.r
			local c = base and V3(0, 20, 0) or V3(0, 0, self.mid or 0)
			local at = c + V3(cos(a) * r, q.h + 3 * sin(t * 2.4 + n), sin(a) * r * (base and 1 or 3.2) + (base and 0 or q.z))
			local near = max(0.03, smooth(((at - eye).Magnitude - 14) / 14))
			fx:set(q.p, CF(at) * ang(0, -a + (dir > 0 and 0 or pi), 0) * ang(0.12 * sin(t * 9 + n), 0, 0.3 * dir), fx:dim(L[7], L[8] * near) * V3(1 + 0.1 * sin(t * 16 + n), 1, 1))
		elseif q.folk then -- people and pets walk along the path and round the fountain
			local k, run = q.k, t * q.k[3] + q.folk * 37
			local x, z, yaw
			if k[4] == "ring" then local a = run / 9.3 x, z, yaw = cos(a) * 9.3, -6 + sin(a) * 9.3, -a
			else
				local u = run % 84
				local back = u > 42
				local d = back and 84 - u or u
				local side = back and -1 or 1
				x, z, yaw = side * k[5], k[4] + d, back and pi or 0
				if x and z < 9 and z > -17 then x = side * max(k[5], 9.3) end
			end
			local hop = abs(sin(t * k[3] * 1.5 + n))
			fx:set(q.p, CF(x, 0.35 + hop * k[2] * 0.13, z) * ang(0, yaw, 0) * CF(0, k[2] / 2, 0) * ang(0, 0, 0.09 * sin(t * k[3] * 1.5 + n)), fx:dim(k[1], k[2]))
		elseif q.cloud then
			local a = q.a + t * 0.006
			fx:set(q.p, CF(cos(a) * q.r, q.h + 4 * sin(t * 0.3 + n), sin(a) * q.r) * ang(0, n, 0), fx:dim("k_cloud_big", q.z))
		else
			local a = q.a + t * 0.05
			fx:set(q.p, CF(cos(a) * q.r, q.h + 5 * sin(t * 0.7 + n), sin(a) * q.r) * ang(0, -a, 0.05 * sin(t)), fx:dim(q.ship == 3 and "p_zeppelin" or "p_balloon", q.z))
		end
	end
end
function Life:destroy() self:_set(nil) self.fx:destroy() end

---------------------------------------------------------------- RITUALS: every world charges the core in its own way
local RIT = {}
local viewA = 1.35 -- where the camera is: nothing big may stand there
local function coreAng(i, n) return viewA + 0.95 + (2 * pi - 1.9) * (i - 0.5) / n end
local function clear(a) local d = abs((a - viewA + pi) % (2 * pi) - pi) return max(0.02, smooth((d - 0.45) / 0.45)) end
function RIT.blades(fx, G, C, e, z, hot, tier) for i = 1, 6 do local a, hit = coreAng(i, 6), nil local x = G + V3(cos(a) * 21, 0, sin(a) * 21) pop(fx, e, i * 0.045, 2.1, function(q) local f = clamp01(q / 0.1) if f >= 1 and not hit then hit = true fx:ring(x + V3(0, 0.6, 0), hot, 12, 0.4) fx.shake = max(fx.shake, 1.4) if i % 2 == 0 then fx:snd("slam", 0.5, 1.4) end end return CF(x + V3(0, z * 0.42 + (1 - f * f) * 100, 0)) * ang(0, pi / 2 - a, 0) * ang(-0.22, 0, 0), fx:dim(e, z * (1 - smooth((q - 0.86) / 0.14))), 0 end) end end
function RIT.pillars(fx, G, C, e, z, hot, tier) for i = 1, 7 do local a = coreAng(i, 7) local x = G + V3(cos(a) * 27, 0, sin(a) * 27) pop(fx, e, i * 0.05, 2, function(q) local h = inout(q, 0.12, 0.85) return CF(x + V3(0, z * (h - 0.5), 0)) * ang(0, pi / 2 - a, 0), fx:dim(e, z * max(h, 0.05)), 0 end) if i % 2 == 1 then fx:puff(x, 3, 8, 5, WHITE, 0.8) end end end
function RIT.orbit(fx, G, C, e, z, hot, tier) for i = 1, 8 do local a0 = i / 8 * 2 * pi pop(fx, e, 0, 1.7, function(q) local a = a0 + q * q * 11 local r = 27 * outBack(q / 0.15) * (1 - smooth((q - 0.62) / 0.38) * 0.93) return CF(C + V3(cos(a) * r, 4 * sin(a * 2 + tier), sin(a) * r)) * ang(q * 5, -a, 0), fx:dim(e, z * 0.62 * (1 - smooth((q - 0.8) / 0.2) * 0.8) * clear(a)), 0 end) end end
function RIT.tornado(fx, G, C, e, z, hot, tier) for i = 1, 14 do pop(fx, e, i * 0.035, 1.35, function(q) local a, h = i * 0.9 + q * 10, q * 58 local r = 13 + h * 0.4 return CF(G + V3(cos(a) * r, h, sin(a) * r)) * ang(q * 6, a, 0), fx:dim(e, z * 0.55 * min(1, q * 8) * (1 - q * 0.6) * clear(a)), 0 end) end end
function RIT.stomp(fx, G, C, e, z, hot, tier) local s, hit = tier % 2 == 0 and 1 or -1, nil local x = G + V3(s * 25, 0, -27) pop(fx, e, 0, 2.1, function(q) local f = clamp01(q / 0.13) if f >= 1 and not hit then hit = true fx:kick(3.4, 0.07) fx:snd("slam", 1, 0.7) fx:ring(x + V3(0, 1, 0), hot, 52, 0.6) fx:puff(x, 10, 26, 8, WHITE, 1) end local sq = f >= 1 and exp(-(q - 0.13) * 16) * cos((q - 0.13) * 60) or 0 return CF(x + V3(0, z * 0.95 + (1 - f * f) * 120, 0)) * ang(0, -s * 0.55, 0), fx:dim(e, z * 1.9 * (1 - smooth((q - 0.86) / 0.14))) * V3(1 + sq * 0.2, 1 - sq * 0.25, 1 + sq * 0.2), 0 end) end
function RIT.dragon(fx, G, C, e, z, hot, tier) for s = 0, 1 do pop(fx, e, 0, 2, function(q) local a = s * pi + tier + q * 8 local r, y = 30 - q * 9, 6 + q * 32 local at = G + V3(cos(a) * r, y, sin(a) * r) if fx:rnd() < 0.55 then fx:spark(at, V3(fx:rnd(-6, 6), fx:rnd(-6, 6), fx:rnd(-6, 6)), fx:rnd() < 0.4 and WHITE or hot, fx:rnd(1, 2.4), 0.8, -6) end return CF(at) * ang(0, -a, 0) * ang(-0.3, 0, 0.55), fx:dim(e, z * inout(q, 0.12, 0.88) * clear(a)), 0 end) end end
function RIT.meteors(fx, G, C, e, z, hot, tier) for i = 1, 6 do local a, hit = coreAng((i + tier * 2) % 6 + 0.5, 6), nil local x = G + V3(cos(a) * fx:rnd(17, 31), 0, sin(a) * fx:rnd(17, 31)) pop(fx, e, i * 0.11, 0.55, function(q) if q > 0.97 and not hit then hit = true fx:ring(x + V3(0, 1, 0), hot, 20, 0.45) fx:spray(x, 6, 26, 36, hot, 1.2, 0.8, 70) fx.shake = max(fx.shake, 1.7) fx:snd("hit", 0.7, 0.8) fx:light(x + V3(0, 6, 0), hot, 40, 5, 0.3) end if fx:rnd() < 0.7 then fx:spark(x + V3(38, 95, -38) * (1 - q * q), V3(14, 18, -14), hot, fx:rnd(1.6, 3.4), 0.5, 0) end return CF(x + V3(38, 95, -38) * (1 - q * q)) * ang(q * 9, a, q * 5), fx:dim(e, z * 0.62), 0 end) end end
function RIT.clocks(fx, G, C, e, z, hot, tier) for i = 1, 4 do local r = 17 + i * 11 pop(fx, e, i * 0.05, 2, function(q) return CF(C + V3(0, 9, -20 - i * 6)) * ang(0, 0, (i % 2 == 0 and -1 or 1) * (floor(q * 14) + outBack(q * 14 % 1 * 2)) * 0.3), fx:dim(e, r * 1.5 * inout(q, 0.12, 0.86)), 0 end) end for i = 1, 2 do pop(fx, "b_rod", 0.1, 1.9, function(q) return CF(C + V3(0, 9, -17)) * ang(0, 0, -q * (i == 1 and 40 or 7)) * CF(0, i == 1 and 13 or 9, 0), V3(1.3, (i == 1 and 26 or 18) * inout(q, 0.1, 0.9), 0.5), 0 end, i == 1 and hot or WHITE, true) end end
function RIT.eyes(fx, G, C, e, z, hot, tier) for i = 1, 7 do local x = C + V3((i - 4) * 14, 21 + (i % 2) * 13 + tier, -34 + abs(i - 4) * 4) pop(fx, e, i * 0.06, 1.9, function(q) local h = inout(q, 0.12, 0.85) return CFrame.lookAt(x, C) * ang(0.1 * sin(q * 14 + i), pi, 0), fx:dim(e, z * h) * V3(1, max(0.08, smooth(abs(q * 3 % 1 - 0.5) * 8)), 1), 0 end) end end
function RIT.wave(fx, G, C, e, z, hot, tier) for i = 1, 16 do local a = i / 16 * 2 * pi pop(fx, e, 0.04 * (i % 4), 1, function(q) local r = 46 - 36 * smooth(q) return CF(G + V3(cos(a) * r, abs(sin(q * 12 + i)) * 6 + 2, sin(a) * r)) * ang(0, -pi / 2 - a, 0), fx:dim(e, z * 0.5 * min(1, q * 6) * (1 - smooth((q - 0.8) / 0.2)) * clear(a)), 0 end) end end
local RITUAL = {
	meadow = { { "wave", "n_fox", 13 }, { "pillars", "n_tree_oak", 22 }, { "stomp", "k_building_castle_blue", 20 } },
	desert = { { "pillars", "n_obelisk", 24 }, { "tornado", "p_vase", 12 }, { "stomp", "p_anubis", 22 } },
	jungle = { { "wave", "n_raptor", 16 }, { "pillars", "p_totem", 22 }, { "stomp", "n_trex", 22 } },
	pirate = { { "meteors", "d_barrel_large", 10 }, { "blades", "n_sword", 24 }, { "orbit", "p_ship", 20 } },
	frost = { { "pillars", "p_icespikes", 20 }, { "orbit", "n_crystal", 13 }, { "stomp", "n_yeti", 20 } },
	sakura = { { "blades", "p_katana", 27 }, { "pillars", "p_torii", 20 }, { "dragon", "n_wyvern", 17 } },
	inferno = { { "meteors", "n_meteor", 17 }, { "dragon", "n_dragon", 18 }, { "pillars", "p_lavatree", 20 } },
	candy = { { "blades", "p_candycane", 23 }, { "tornado", "n_donut", 12 }, { "stomp", "n_cake", 18 } },
	haunted = { { "orbit", "n_ghost", 15 }, { "pillars", "h_tree_dead_large", 24 }, { "dragon", "n_ghost_skull", 14 } },
	city = { { "tornado", "c_car_taxi", 13 }, { "pillars", "n_skyscraper_b", 30 }, { "meteors", "c_car_police", 13 } },
	cosmos = { { "orbit", "p_saturn", 17 }, { "meteors", "n_rocket", 16 }, { "dragon", "p_ufo", 16 } },
	feast = { { "meteors", "n_burger", 15 }, { "tornado", "n_sushi", 11 }, { "blades", "n_carrot", 20 } },
	fairy = { { "pillars", "p_glowshroom", 20 }, { "wave", "n_deer", 15 }, { "orbit", "n_bee", 11 } },
	clock = { { "clocks", "p_gear", 20 }, { "orbit", "p_gear", 14 }, { "pillars", "p_clocktower", 28 } },
	olympus = { { "blades", "p_greekcolumn", 25 }, { "orbit", "p_harp", 14 }, { "stomp", "p_statuegod", 24 } },
	toys = { { "meteors", "p_gift", 13 }, { "wave", "p_ducky", 14 }, { "stomp", "p_robotgiant", 22 } },
	treasure = { { "tornado", "d_coin", 12 }, { "blades", "n_greatsword", 26 }, { "orbit", "n_gem_pink", 13 } },
	void = { { "eyes", "p_eyeball", 13 }, { "pillars", "p_tentacle", 25 }, { "clocks", "p_blackhole", 20 } },
}
function Epic.ritual(T, G, C, tier, hot)
	viewA = T.viewA or 1.35
	local r = RITUAL[Islands.Worlds[T.zone].id][(tier - 1) % 3 + 1]
	RIT[r[1]](T.fx, G, C, r[2], r[3], hot, tier)
end
-- the spirit of the anchor stands up behind the core
function Epic.spirit(T, G, u, k, hot, rar)
	local fx, e = T.fx, Epic.emblem(T.model)
	if rar < 4 then return end
	T.ghostE = T.ghostE or fx:mesh(e)
	local h = outBack((u - 0.5) / 0.4) * (1 - smooth((k - 0.97) / 0.1))
	local z = (34 + rar * 2) * max(0.02, h)
	fx:set(T.ghostE, CF(G + V3(0, 30 + 2 * sin(T.real * 2), -46)) * ang(0, 0.35 * sin(T.real * 1.7), 0), fx:dim(e, z))
	if not T.spiritRay then T.spiritRay = {} for i = 1, 12 do T.spiritRay[i] = fx:mesh("b_rod", hot, true, 0.4) end end
	for i, p in ipairs(T.spiritRay) do
		local a = i / 12 * 2 * pi + T.real * 0.6
		local d, l = V3(cos(a), sin(a), 0), 62 * max(0, h) * (0.8 + 0.2 * sin(T.real * 6 + i * 2))
		p.Color, p.Transparency = i % 2 == 0 and WHITE or hot, h > 0.02 and 0.55 or 1
		local c0 = G + V3(0, 30, -50)
		fx:set(p, CFrame.lookAt(c0 + d * (l / 2 + 8), c0 + d * 200) * ang(pi / 2, 0, 0), V3(i % 2 == 0 and 2.4 or 7, l + 0.1, 0.3))
	end
end

---------------------------------------------------------------- SCENES OF THE RAREST THROWS
-- O: the omen (see Show), u 0..1, s seconds, head: where the anchor is
local OMEN = {}
function OMEN.dragon(O, fx, L, head, u, s, k, c)
	O.dr = O.dr or { O:_prop("n_dragon"), O:_prop("n_wyvern"), O:_prop("n_dragon_whelp") }
	local dive = smooth((u - 0.8) / 0.16)
	-- the great dragon rises behind the thrower and breathes fire on the anchor
	local up = outBack(u / 0.3)
	local mouth = L + V3(-13, -26 + up * 36 + 1.6 * sin(s * 5), -40)
	local breathe = u > 0.3 and u < 0.78
	fx:set(O.dr[1], CFrame.lookAt(mouth:Lerp(head, dive), head + V3(0.01, 0, 0.01)) * ang(breathe and -0.1 + 0.05 * sin(s * 40) or -0.35 + 0.2 * sin(s * 6), pi, 0.1 * sin(s * 3)), fx:dim("n_dragon", 44 * max(0.05, min(1, u * 6)) * (1 - dive * 0.92)))
	if O:_once("dragonUp") then fx:kick(3) fx:snd("roar", 1.3, 0.6) fx:puff(L + V3(-13, 0, -38), 12, 26, 10, hex("ffb27a"), 1.3) end
	fx:light(mouth + V3(0, 4, 14), c, 60, 5, 0.06)
	for i = 2, 3 do
		local a = s * 3 + i * pi
		local at = (L + V3(cos(a) * 27, 13 + 4 * sin(s * 3 + i), sin(a) * 12 - 26)):Lerp(head, dive)
		fx:set(O.dr[i], CF(at) * ang(0, -a, 0) * ang(-0.1, 0, 0.5), fx:dim(i == 2 and "n_wyvern" or "n_dragon_whelp", 15 * k * (1 - dive * 0.9)))
		fx:spark(at, V3(fx:rnd(-5, 5), fx:rnd(-3, 8), fx:rnd(-8, 0)), fx:rnd() < 0.4 and hex("ffe27a") or c, fx:rnd(0.8, 1.8), 0.7, -8)
	end
	if breathe and O:_every("breath", s, 0.022) then
		local from, w = mouth + V3(3, 2, 14), V3(fx:rnd(-3, 3), fx:rnd(-3, 3), fx:rnd(-3, 3))
		fx:burst(fx:rnd() < 0.5 and "fxstar" or "fxball", ({ WHITE, c, hex("ffe27a"), hex("ff4a1c") })[floor(fx:rnd() * 4) + 1], 0.42, function(q) local z = 0.5 + q * 2.2 return CF(from:Lerp(head + w, q)) * ang(q * 5, q * 9, 0), V3(z, z, z), q * 0.85 end)
		fx.shake = max(fx.shake, 1)
	end
	if u > 0.95 and O:_once("dhit") then fx:kick(4.5, 0.13) fx.flash, fx.invert = 0.7, 1 fx:snd("roar", 1.2, 0.7) for i = 1, 4 do fx:ring(head, i % 2 == 0 and WHITE or c, 14 + i * 10, 0.6, ang(i, 0, i * 0.6)) end end
end
function OMEN.armada(O, fx, L, head, u, s, k, c)
	O.sh = O.sh or (function() local t = {} for i = 1, 5 do t[i] = O:_prop("p_ship", c:Lerp(DARK, i % 2 == 0 and 0.15 or 0.4), true) end return t end)()
	for i, p in ipairs(O.sh) do
		local up = outBack((u - i * 0.05) / 0.25)
		local x = L + V3((i - 3) * 19, -34 + up * 46 + 1.6 * sin(s * 3 + i), -40 - (i % 2) * 14)
		fx:set(p, CF(x) * ang(0.05 * sin(s * 2 + i), 0.5 * (3 - i) * 0.4, 0.07 * sin(s * 2.4 + i)), fx:dim("p_ship", 31))
		p.Transparency = 0.12 + 0.1 * sin(s * 9 + i * 2)
		fx:light(x + V3(0, 14, 14), c, 60, 2.5, 0.05)
		if u > i * 0.05 and O:_once("ship" .. i) then fx:kick(1.7) fx:snd("splash", 0.8, 0.6 + i * 0.06) fx:puff(V3(x.X, 0, x.Z), 9, 22, 9, hex("c8ffe8"), 1.4) end
		if u > 0.42 and O:_every("gun" .. i, s + i * 0.07, 0.42) then
			local from = x + V3(0, 6, 8)
			fx:puff(from, 3, 6, 4, WHITE, 0.5) fx:snd("cannon", 0.6, 0.9 + i * 0.05) fx.shake = max(fx.shake, 1.4) fx:light(from, c, 40, 4, 0.2)
			fx:burst("fxball", c, 0.4, function(q) return CF(from:Lerp(head, q) + V3(0, sin(q * pi) * 9, 0)), V3(2.4, 2.4, 2.4), 0 end)
			fx:burst("fxring", WHITE, 0.6, function(q) local z = max(0, q - 0.66) * 44 return CF(head) * ang(i, 0, i * 2), V3(z, z, z), q end)
		end
	end
	if O:_every("ghosts", s, 0.09) then local a, r = fx:rnd() * 6.28, fx:rnd(12, 34) fx:burst("n_ghost", fx:rnd() < 0.4 and WHITE or c, 1.4, function(q) return CF(L + V3(cos(a + q) * r, q * 34, -abs(sin(a + q)) * r - 10)) * ang(0, -a, 0), fx:dim("n_ghost", 6 * inout(q, 0.2, 0.7)), 0.25 end) end
end
OMEN["time"] = function(O, fx, L, head, u, s, k, c)
	O.g = O.g or (function() local t = {} for i = 1, 5 do t[i] = O:_prop("p_gear") end t[6], t[7] = O:_prop("b_rod", WHITE, true), O:_prop("b_rod", c, true) O.num = {} for i = 1, 12 do O.num[i] = O:_prop("fxstar", c, true) end return t end)()
	local back = u > 0.5 and -1 or 1                       -- time goes back
	local tick = floor(s * 6) + outBack(s * 6 % 1 * 2.4)
	local at = L + V3(0, 21, -48)
	for i = 1, 5 do fx:set(O.g[i], CF(at + V3(({ 0, -38, 38, -26, 27 })[i], ({ 0, 13, 9, -17, -15 })[i], -5 - i)) * ang(0, 0, back * tick * 0.26 * (i % 2 == 0 and -1 or 1)), fx:dim("p_gear", ({ 66, 34, 30, 26, 32 })[i] * k)) end
	for i = 6, 7 do local h = i == 6 and 24 or 16 fx:set(O.g[i], CF(at + V3(0, 0, 2)) * ang(0, 0, -back * tick * (i == 6 and 0.52 or 0.13)) * CF(0, h / 2, 0), V3(i == 6 and 1.6 or 2.4, h * k + 0.1, 0.6)) end
	for i, p in ipairs(O.num) do local a = i / 12 * 2 * pi local z = (i == floor(tick) % 12 + 1 and 4.6 or 2.6) * k fx:set(p, CF(at + V3(sin(a) * 28, cos(a) * 28, 2)), V3(z, z, z)) end
	if O:_every("tick", s, 1 / 6) then fx:snd("tick", 0.8, floor(s * 6) % 2 == 0 and 1.1 or 0.9) fx.shake = max(fx.shake, 0.7) end
	if u > 0.5 and O:_once("stop") then fx:kick(3.5, 0.45) fx.invert, fx.flash = 1, 0.5 fx:snd("boom", 1.2, 0.5) for i = 1, 4 do fx:ring(at, i % 2 == 0 and WHITE or c, 30 + i * 16, 0.9, ang(pi / 2, 0, 0)) end end
	if O:_every("stuck", s, 0.05) then local a, r, y = fx:rnd() * 6.28, fx:rnd(8, 28), fx:rnd(1, 30) fx:burst("b_cube", fx:rnd() < 0.3 and WHITE or c, 1.2, function(q) return CF(L + V3(cos(a) * r, y + (back > 0 and -q or q) * 7, sin(a) * r - 6)) * ang(a, q, 0), V3(1, 1, 1) * inout(q, 0.15, 0.8) * 1.1, 0.1 end) end
end
function OMEN.titan(O, fx, L, head, u, s, k, c)
	O.ti = O.ti or O:_prop("p_statuegod")
	local up = outBack(u / 0.32)
	local at = L + V3(4, -74 + up * 96, -92)
	fx:set(O.ti, CF(at) * ang(0.1 * smooth((u - 0.4) / 0.2), 0.04 * sin(s * 2), 0), fx:dim("p_statuegod", 118))
	if O:_every("quake", s, 0.09) and u < 0.34 then fx.shake = max(fx.shake, 2.2) fx:puff(L + V3(fx:rnd(-44, 44), 0, -62), 4, 18, 9, hex("d8e4f8"), 1.1) end
	if O:_once("rise") then fx:snd("roar", 1.2, 0.5) end
	if u > 0.4 then
		local face = at + V3(0, 43, 10)
		O.eyes = O.eyes or { O:_prop("b_rod", c, true), O:_prop("b_rod", c, true) }
		local w = smooth((u - 0.4) / 0.06) * (1 - smooth((u - 0.9) / 0.1)) * (1 + 0.25 * sin(s * 50))
		for i, p in ipairs(O.eyes) do local from = face + V3((i == 1 and -1 or 1) * 3.4, 0, 0) fx:set(p, CFrame.lookAt((from + head) / 2, head) * ang(pi / 2, 0, 0), V3(1.5 * w + 0.05, (from - head).Magnitude, 1.5 * w + 0.05)) p.Transparency = 0.1 end
		if O:_once("beam") then fx:kick(4, 0.14) fx.flash, fx.invert = 0.6, 1 fx:snd("beam", 1.2, 0.8) end
		if O:_every("beamy", s, 0.04) then fx:spark(head, V3(fx:rnd(-30, 30), fx:rnd(-8, 34), fx:rnd(-12, 30)), fx:rnd() < 0.4 and WHITE or c, fx:rnd(0.6, 1.5), 0.6, 40, "fxstar") fx.shake = max(fx.shake, 1.2) end
		if O:_every("tb", s, 0.24) then local x = L + V3(fx:rnd(-50, 50), 0, fx:rnd(-70, -25)) fx:bolt(x + V3(0, 95, 0), x, c, 1.7, 2) end
	end
end
function OMEN.bigbang(O, fx, L, head, u, s, k, c)
	local at = L + V3(0, 24, -46)
	O.core = O.core or { O:_prop("fxball", WHITE, true), O:_prop("fxball", c, true), O:_prop("p_blackhole") }
	local grow = u < 0.5 and lerp(2, 16, u / 0.5) or u < 0.6 and lerp(16, 0.7, smooth((u - 0.5) / 0.1)) or 0.7 + outQuart((u - 0.62) / 0.3) * 13
	local bang = u > 0.62
	grow *= 1 + 0.06 * sin(s * 40)
	fx:set(O.core[1], CF(at), V3(grow, grow, grow)) fx:set(O.core[2], CF(at), V3(grow, grow, grow) * 1.35) O.core[2].Transparency = 0.55
	fx:set(O.core[3], CF(at) * ang(0.5, s * 3, 0.2), fx:dim("p_blackhole", bang and 0.1 or grow * 7))
	if not bang then
		for _ = 1, 3 do local a, b = fx:rnd() * 6.28, fx:rnd(-1, 1) local d = V3(cos(a), b, sin(a) * 0.5).Unit * fx:rnd(50, 90) local col = Color3.fromHSV(fx:rnd(), 0.7, 1) fx:burst("b_rod", col, 0.4, function(q) local x = at + d * (1 - q * q) return CFrame.lookAt(x, at) * ang(pi / 2, 0, 0), V3(0.8, 16 * (1 - q) + 0.5, 0.8), 0 end) end
		fx.shake = max(fx.shake, u * 3)
	else
		if O:_once("bang") then
			fx:kick(7, 0.3) fx.flash, fx.invert = 1, 1 fx:snd("boom", 1.6, 0.5) fx:snd("slam", 1.4, 0.5)
			for i = 1, 8 do fx:ring(at, Color3.fromHSV(i / 8, 0.65, 1), 40 + i * 14, 0.8 + i * 0.09, ang(i * 0.8, 0, i * 1.3)) end
			for i = 1, 26 do
				local e = ({ "p_saturn", "n_meteor", "n_gem_pink", "n_rocket", "p_ufo", "p_ballstriped" })[i % 6 + 1]
				local a, b, v, z = i * 2.4, fx:rnd(-0.7, 1), fx:rnd(50, 120), fx:rnd(7, 17)
				local d = V3(cos(a), b, sin(a)).Unit
				fx:burst(e, nil, 1.5, function(q) return CF(at + d * v * outQuart(q)) * ang(q * 7, a, q * 5), fx:dim(e, z * min(1, q * 9) * (1 - q * 0.6)), 0 end, false)
			end
		end
		for _ = 1, 2 do local a = fx:rnd() * 6.28 fx:spark(at, V3(cos(a) * 60, fx:rnd(-30, 60), sin(a) * 40 + 20), Color3.fromHSV(fx:rnd(), 0.6, 1), fx:rnd(1, 3), 1, 0, "fxstar") end
	end
end
Epic.OMEN = OMEN

---------------------------------------------------------------- ISLANDS: how the land appears, b = seconds after the boom
-- returns: extra CFrame of the whole island, its scale (number or Vector3)
local Z1 = CFrame.identity
local function el(b, d) return b <= 0 and 0 or 1 - exp(-b * 5 / d) * cos(b * 15 / d) end
Epic.Land = {
	function(b) return nil end,                                                                                   -- 1 grows out of the light
	function(b) local f = clamp01(b / 0.5) local sq = f >= 1 and exp(-(b - 0.5) * 6) * cos((b - 0.5) * 26) or 0 return CF(0, (1 - f * f) * 190, 0) * ang(0, (1 - f) * 2, 0), V3(1 + sq * 0.28, 1 - sq * 0.38, 1 + sq * 0.28), 0.5 end, -- 2 falls out of the sky
	function(b) local k = smooth(b / 0.95) return CF(sin(b * 70) * (1 - k) * 2, (1 - k) * -95 + 9 * sin(clamp01(b / 1.2) * pi) * k, 0), V3(1, 1, 1), 0.9 end, -- 3 rises with an earthquake
	function(b) return CF(0, 0, 0), V3(1, 1, 1), 0.55, function(j) local k = 1 - clamp01(b / 0.55) ^ 3 local a = j * 1.571 + 0.4 return V3(cos(a) * 130 * k, (j % 2 * 2 - 1) * 24 * k, sin(a) * 40 * k) end end, -- 4 the layers fly together: CLAP
	function(b) local k = outQuart(b / 1.1) return ang(0, (1 - k) * 32, 0), V3(1.7 - 0.7 * k, max(0.04, el(b - 0.35, 0.8)), 1.7 - 0.7 * k), 0.35 end, -- 5 flat disc spins and grows up
	function(b) local k = smooth(b / 0.8) return CF(0, sin(k * pi) * 30, -60 * (1 - k)) * ang((1 - k) * -3 * pi, 0, 0), V3(1, 1, 1) * max(0.05, outBack(b / 0.7)), 0.8 end, -- 6 somersaults
	function(b) local k = clamp01(b / 0.5) return CF(0, (1 - k) * 34, 0), V3(1, 1, 1) * (k < 1 and 3.1 - 2.1 * k ^ 4 or 1 + 0.16 * exp(-(b - 0.5) * 7) * sin((b - 0.5) * 30)), 0.5 end, -- 7 giant, slams down to its size
	function(b) local k = smooth(b / 1.1) local a, r = (1 - k) * 9, (1 - k) * 95 return CF(sin(a) * r, (1 - k) * 34, cos(a) * r * 0.5 - r * 0.4) * ang(0, a, (1 - k) * 0.7), V3(1, 1, 1) * max(0.05, k), 1.05 end, -- 8 spirals in like a comet
	function(b) local n = min(3, floor(b / 0.32) + 1) local q = b - (n - 1) * 0.32 local s0 = ({ 0, 0.35, 0.65 })[n] local s1 = ({ 0.35, 0.65, 1 })[n] return CF(0, 6 * abs(sin(min(q / 0.32, 1) * pi)) * (n < 3 and 1 or exp(-q * 4)), 0), V3(1, 1, 1) * lerp(s0, s1, clamp01(el(q, n == 3 and 0.8 or 0.5))), 0.64 end, -- 9 three beats: BAM BAM BAM
	function(b) local k = outQuart(b / 0.6) return CF((1 - k) * -150, 0, 0) * ang(0, 0, (1 - k) * 0.5 + 0.16 * exp(-max(0, b - 0.35) * 5) * sin(b * 22)), V3(1 + (1 - k) * 1.6, 1 - (1 - k) * 0.6, 1), 0.4 end, -- 10 shoots in from the side and brakes
}
-- small things: q = seconds since its own start → offset, rotation, scale
Epic.Prop = {
	function(q) return nil end,                                                                                     -- grows (elastic)
	function(q, x) local f = clamp01(q / 0.3) return V3(0, (1 - f * f) * 70, 0), Z1, V3(1, 1 - 0.35 * exp(-max(0, q - 0.3) * 9) * (f >= 1 and 1 or 0), 1) end, -- rain
	function(q, x) local k = 1 - outQuart(q / 0.6) return V3(-x.X * k, k * 0 + sin(clamp01(q / 0.6) * pi) * 24, -x.Z * k), ang(k * 9, k * 5, 0), V3(1, 1, 1) * (1 - k * 0.8) end, -- shot from the middle
	function(q, x) local k = outBack(q / 0.45) return V3(0, (k - 1) * 14, 0), ang(0, (1 - k) * 12, 0), V3(1, 1, 1) end,           -- screws out of the ground
	function(q, x) local k = 1 - outQuart(q / 0.55) local d = x.Magnitude > 1 and x.Unit or V3(1, 0, 0) return d * 75 * k, ang(0, k * 6, 0), V3(1, 1, 1) end, -- flies in from the edges
	function(q, x) local on = q > 0.4 or floor(q * 26) % 2 == 0 return V3(0, 0, 0), Z1, V3(1, 1, 1) * (on and 1 + 0.5 * exp(-q * 7) or 0.01) end, -- teleports, flickers
	function(q, x) local k = clamp01(q / 0.4) return V3(0, sin(k * pi) * 13, 0), ang(k * 2 * pi, 0, 0), V3(1, 1, 1) * outBack(q / 0.25) end, -- backflip
	function(q, x) return V3(0, 0, 0), Z1, V3(1, 1, 1) * (1 + 2.6 * (1 - outQuart(q / 0.4))) end,                              -- too big, shrinks
	function(q, x) local k = 1 - smooth(q / 0.6) local a = k * 5 return V3(cos(a) * x.X + sin(a) * x.Z - x.X, k * 34, cos(a) * x.Z - sin(a) * x.X - x.Z), Z1, V3(1, 1, 1) end, -- carousel
	function(q, x) local w = 0.9 * exp(-q * 5) * cos(q * 17) return V3(0, 0, 0), ang(w * 1.5, 0, w), V3(1, outBack(q / 0.2), 1) end, -- domino, stands up and swings
}
-- the main model: f 0..1 while it arrives (0.42 s), then it stands
Epic.Hero = {
	function(f) return nil end,                                                                                    -- slams from the sky
	function(f) return V3(0, (1 - f) * 150, 0), ang(0, (1 - f) * 22, 0), V3(1, 1, 1) end,                       -- drill
	function(f) return V3((1 - f) * 120, (1 - f) * 130, -(1 - f) * 60), ang(0, 0, (1 - f) * -1.1), V3(1, 1, 1) end, -- meteor
	function(f) local k = f < 0.7 and f / 0.7 or 1 return V3(0, k < 1 and -60 * (1 - k * k) or 16 * sin((f - 0.7) / 0.3 * pi), 0), Z1, V3(1, 1, 1) end, -- breaks out from below
	function(f) return V3(0, (1 - f) * 20, 0), Z1, V3(1, 1, 1) * (1 + 3.4 * (1 - f ^ 3)) end,                 -- titan, shrinks to its place
	function(f) return V3(0, sin(f * pi) * 46 + (1 - f) * 30, (1 - f) * -90), ang((1 - f) * -4 * pi, 0, 0), V3(1, 1, 1) end, -- somersault from behind
	function(f) return V3(0, 0, 0), Z1, f < 0.75 and V3(0.02, 0.02, 0.02) or V3(0.25 + 3 * (f - 0.75), 3.4 - 9.6 * (f - 0.75), 0.25 + 3 * (f - 0.75)) end, -- comes with a lightning bolt
	function(f) local a = (1 - f) * 6 return V3(sin(a) * 70 * (1 - f), 60 * (1 - f), cos(a) * 70 * (1 - f)), ang(0, a * 2, 0), V3(1, 1, 1) end, -- comet spiral
}
-- all 360 islands get their own mix (800 combinations)
function Epic.plan(id)
	local n = (id * 317 + 41) % 800
	return n % 10 + 1, floor(n / 10) % 10 + 1, floor(n / 100) + 1
end
return Epic
