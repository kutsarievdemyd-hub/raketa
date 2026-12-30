--!nocheck
-- THROW AN ANCHOR! • Harbor — гавань гравця: що де стоїть. Тільки дані, без ефектів.
local Islands = require(script.Parent:WaitForChild("Islands"))
local Harbor = {}
local V3, CF, ang, pi = Vector3.new, CFrame.new, CFrame.Angles, math.pi
-- { модель, файл, розмір XYZ, центр XYZ }
Harbor.Kit = {
--KIT--
}
local size, centre = {}, {}
for _, k in ipairs(Islands.Kit) do size[k[1]] = V3(k[3], k[4], k[5]) end
for _, k in ipairs(Harbor.Kit) do size[k[1]] = V3(k[3], k[4], k[5]) centre[k[1]] = V3(k[6], k[7], k[8]) end
Harbor.size, Harbor.centre = size, centre

Harbor.Launch = V3(0, 0.6, -158)          -- центр кидального круга
Harbor.Spawn = CF(0, 4, -52)              -- гравець дивиться на пірс (у бік -Z)
Harbor.IslandScale = 0.8
Harbor.Slots, Harbor.Parts, Harbor.Floors, Harbor.Stations = {}, {}, {}, {}

-- 16 причалів: спершу ближчий ряд, потім дальній і вищий
for i = 1, 16 do
	local near = i <= 8
	local n = (i - 1) % 8
	local side = n % 2 == 0 and 1 or -1
	local row = ({ 2, 3, 1, 4 })[math.floor(n / 2) + 1]
	local pz = (row - 2.5) * 44 + (near and -11 or 11)
	Harbor.Slots[i] = { side = side, row = row, near = near,
		pos = V3(side * (near and 104 or 188), near and 4 or 34, (row - 2.5) * 84 + (near and 0 or 20)),
		pad = V3(side * 30, 0, pz), post = V3(side * 38, 0, pz) }
end
for i, a in ipairs(Harbor.Slots) do
	a.next = {}
	for j, b in ipairs(Harbor.Slots) do if i ~= j and a.side == b.side and ((a.near == b.near and math.abs(a.row - b.row) == 1) or (a.near ~= b.near and a.row == b.row)) then table.insert(a.next, j) end end
end

-- s: число < 0 = висота в студах, > 0 = масштаб
local function put(name, x, y, z, rot, s)
	local n = size[name]
	assert(n, name)
	s = s or 1
	if s < 0 then s = -s / n.Y end
	local c = centre[name]
	local off = c and c * s or V3(0, n.Y * s / 2, 0)
	local p = { kit = name, cf = CF(x, y, z) * ang(0, rot or 0, 0) * CF(off), size = n * s }
	table.insert(Harbor.Parts, p)
	return p
end
-- own buildings of the harbour (kit8): body, lights, moving part
local function own(id, x, y, z, rot, sc, glow, move)
	put("b_y" .. id, x, y, z, rot, sc)
	if size["b_y" .. id .. "_n"] then local p = put("b_y" .. id .. "_n", x, y, z, rot, sc) p.neon, p.color, p.move = true, Color3.fromHex(glow or "f0b850"), id == "airship" and move or nil end
	if size["b_y" .. id .. "_m"] then put("b_y" .. id .. "_m", x, y, z, rot, sc).move = move end
end
put("b_homeland", 0, 0, 0)
for _, z in ipairs({ -104, -120, -136 }) do
	put("b_deck", 0, 0.4, z)
	if z ~= -136 then put("b_rail", 7.4, 0.4, z) put("b_rail", -7.4, 0.4, z) end
end
put("b_deck", 16, 0.4, -136) put("b_deck", -16, 0.4, -136)
put("b_winch", 16, 0.4, -136, 0) put("b_crane", -17, 0.4, -135, 0.35)
put("b_launch", 0, 0, -158)
put("b_flag", 21, 0.4, -130) put("b_flag", -21, 0.4, -130, pi)
own("turf", 0, 0, 0)
for z = -91, 91, 14 do if (z < -14 or z > 2) and (z < 42 or z > 64) then own("road", 0, 0, z) end end
put("b_fountain", 0, 0, -6, 0, 1.1)
for i, s in ipairs(Harbor.Slots) do put("b_bollard", s.post.X, 0, s.post.Z, s.side * pi / 2, 0.9) end
-- місця для меню
local function station(key, id, x, z, rot, s, glow, move) own(id, x, 0, z, rot, s, glow, move) Harbor.Stations[key] = CF(x, 0, z) * ang(0, rot, 0) end
station("Anchors", "shop", -17, -66, pi / 2, 1, "ffd98a", { "turn", 1.1 }) station("Upgrades", "forge", 17, -66, -pi / 2, 1, "ff8a2a", { "spin", 0.8 })
station("Merge", "merge", -17, -30, pi / 2, 1, "c98aff", { "turn", 0.8 }) station("Index", "index", 17, -30, -pi / 2, 1, "ffe29a", { "turn", 0.6 }) station("Rebirth", "rebirth", 0, 54, pi, 0.92, "8a5aff", { "spin", 0.5 })
own("arch", 0, 0, -46, 0, 1) own("arch", 0, 0, 14.5, 0, 1)
own("gazebo", -17, 0, -10.5, pi / 2, 1) own("pond", 17.5, 0, -9.5, 0, 1, nil, { "turn", 0.35 })
own("statue", 15, 0, -89, -0.5, 1) own("sign", -13, 0, -89, 0.5, 1) own("picnic", 14, 0, 72, 0.4, 1)
own("bench", -10, 0, -79, pi / 2, 1) own("bench", 10, 0, -79, -pi / 2, 1) own("bench", -10, 0, 40, pi / 2, 1)
for _, q in ipairs({ { -9.8, -53.5 }, { 9.8, -53.5 }, { -9.8, 33 }, { 9.8, 33 } }) do own("hedge", q[1], 0, q[2], pi / 2, 0.8) end
own("airship", 50, 24, -122, pi / 2, 0.85, "ffe29a", { "sway", 0.7, 0.05, 1.6 }) own("airship", -20, 40, 150, 0.4, 1.2, "ffe29a", { "sway", 0.6, 0.05, 2 })
-- містечко позаду
put("k_building_castle_blue", 0, 0, 84, pi, -30)
put("p_lighthouse", -26, 0, 88, pi, -38) put("k_building_windmill_blue", 25, 0, 86, pi + 0.4, -26)
put("k_building_home_A_red", 17, 0, 24, -pi / 2, -11) put("k_building_home_B_yellow", -17, 0, 24, pi / 2, -12)
put("k_building_market_yellow", 18, 0, 5, -pi / 2, -8) put("k_building_tavern_blue", -18, 0, 5, pi / 2, -11)
put("k_building_home_B_green", 19, 0, 60, -2, -11) put("k_building_blacksmith_blue", -19, 0, 60, 2, -10)
for _, q in ipairs({ { -9, -84 }, { 9, -84 }, { -9, -21 }, { 9, -21 }, { -9, 40 }, { 9, 40 } }) do put("b_lamp", q[1], 0, q[2], q[1] > 0 and pi or 0, 0.95) end
for i, q in ipairs({ { 4.5, -96, 0 }, { -9.5, 63, 1 }, { 9.5, 63, 1 } }) do put("b_flowerbed", q[1] * (i == 1 and 2 or 1), 0, q[2], q[3] * pi / 2, 0.8) end
local TREES = { "n_tree_oak", "n_tree_fat", "k_tree_single_A", "k_tree_single_B", "p_sakura", "k_trees_B_small" }
for i, q in ipairs({ { -21, -84, 14 }, { 23, -46, 11 }, { -23, -48, 12 }, { 23, 42, 14 }, { -23, 43, 13 }, { -12, 72, 11 }, { 36, 90, 12 }, { -36, 78, 10 }, { 9, 97, 9 }, { -12, 98, 11 } }) do put(TREES[i % #TREES + 1], q[1], 0, q[2], i * 1.7, -q[3]) end
for i, q in ipairs({ { "d_barrel_large", 11, -99 }, { "d_crates_stacked", -12, -97 }, { "d_keg", 14, -97 }, { "k_building_well_blue", 12, 44 }, { "p_rowboat", 25, 98 } }) do put(q[1], q[2], 0, q[3], i * 1.3, -4.4) end

-- невидима підлога, щоб по гавані було рівно ходити: { центр, розмір }
Harbor.Floors = {
	{ V3(0, -2, 0), V3(74, 4, 170) }, { V3(0, -2, 0), V3(50, 4, 204) }, { V3(0, -1.6, -120), V3(16, 4, 50) }, { V3(0, -1.6, -136), V3(48, 4, 16) }, { V3(0, -1.6, -158), V3(23, 4, 23) },
}
-- точки ланцюга від стовпчика до острова
function Harbor.chain(i, n)
	local s, list = Harbor.Slots[i], {}
	local a, b = s.post + V3(s.side * 1, 3, 0), s.pos + V3(-s.side * 26, -3, 0)
	for k = 0, n do local t = k / n table.insert(list, a:Lerp(b, t) - V3(0, math.sin(t * pi) * 9, 0)) end
	return list
end
return Harbor
