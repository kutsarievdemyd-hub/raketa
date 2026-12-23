--!nocheck
-- THROW AN ANCHOR! • Harbor — гавань гравця: що де стоїть. Тільки дані, без ефектів.
local Islands = require(script.Parent:WaitForChild("Islands"))
local Harbor = {}
local V3, CF, ang, pi = Vector3.new, CFrame.new, CFrame.Angles, math.pi
-- { модель, файл, розмір XYZ, центр XYZ }
Harbor.Kit = {
	{ "b_anchor1", 5, 10.300, 12.360, 1.884, 0.000, 6.460, 0.122 },
	{ "b_anchor10", 5, 12.540, 12.280, 2.550, 0.000, 6.160, 0.015 },
	{ "b_anchor11", 5, 10.497, 12.503, 1.899, 0.000, 6.508, 0.101 },
	{ "b_anchor12", 5, 10.750, 13.220, 1.980, 0.000, 6.160, 0.070 },
	{ "b_anchor13", 5, 14.976, 14.993, 3.630, 0.000, 6.597, 0.000 },
	{ "b_anchor14", 5, 11.029, 12.387, 6.226, 0.000, 6.556, 0.000 },
	{ "b_anchor15", 5, 13.146, 15.900, 12.534, 0.000, 7.800, 0.000 },
	{ "b_anchor2", 5, 11.340, 12.809, 2.860, 0.000, 6.176, 0.190 },
	{ "b_anchor3", 5, 11.525, 14.380, 2.000, 0.000, 5.990, 0.000 },
	{ "b_anchor4", 5, 10.217, 11.844, 3.085, 0.000, 6.488, 0.193 },
	{ "b_anchor5", 5, 11.159, 14.600, 2.410, -0.020, 4.600, 0.255 },
	{ "b_anchor6", 5, 11.714, 12.389, 2.100, 0.000, 6.306, 0.000 },
	{ "b_anchor7", 5, 11.308, 12.709, 2.126, 0.071, 6.275, 0.163 },
	{ "b_anchor8", 5, 12.042, 12.631, 2.750, 0.000, 6.144, 0.225 },
	{ "b_anchor9", 5, 10.954, 12.680, 1.536, 0.000, 6.560, 0.000 },
	{ "b_bollard", 5, 4.800, 5.300, 4.800, 0.000, 2.650, 0.000 },
	{ "b_bookstand", 5, 10.410, 8.364, 8.800, 0.000, 4.182, 0.000 },
	{ "b_crane", 5, 6.467, 18.900, 21.500, 0.000, 9.450, -5.150 },
	{ "b_deck", 5, 16.400, 9.000, 16.000, 0.000, -3.600, 0.000 },
	{ "b_flag", 5, 7.508, 15.100, 1.379, 3.054, 7.550, 0.000 },
	{ "b_flowerbed", 5, 7.000, 2.836, 2.600, 0.000, 1.418, 0.000 },
	{ "b_forgealtar", 5, 12.000, 7.200, 12.000, 0.000, 3.600, 0.000 },
	{ "b_fountain", 5, 15.363, 13.380, 15.600, 0.000, 6.690, 0.000 },
	{ "b_homeland", 5, 86.393, 52.382, 202.839, -1.875, -26.191, -0.750 },
	{ "b_lamp", 5, 3.878, 8.800, 2.200, 0.839, 4.400, 0.000 },
	{ "b_launch", 5, 29.000, 6.700, 29.000, 0.000, 0.950, 0.000 },
	{ "b_pad", 5, 9.200, 0.820, 9.200, 0.000, 0.360, 0.000 },
	{ "b_path", 5, 11.654, 0.300, 15.490, 0.133, 0.120, -0.137 },
	{ "b_rail", 5, 0.856, 4.250, 14.856, 0.000, 2.025, 0.000 },
	{ "b_rebirthgate", 5, 16.400, 16.400, 12.800, 0.000, 8.000, 0.000 },
	{ "b_rod", 5, 0.866, 1.000, 1.000, 0.000, 0.500, 0.000 },
	{ "b_stall", 5, 11.040, 11.131, 6.425, 0.000, 5.565, 0.863 },
	{ "b_upgradeforge", 5, 11.413, 11.512, 12.000, 0.000, 5.756, 0.000 },
	{ "b_winch", 5, 11.600, 8.500, 8.000, 0.000, 4.250, 0.000 },
}
local size, centre = {}, {}
for _, k in ipairs(Islands.Kit) do size[k[1]] = V3(k[3], k[4], k[5]) end
for _, k in ipairs(Harbor.Kit) do size[k[1]] = V3(k[3], k[4], k[5]) centre[k[1]] = V3(k[6], k[7], k[8]) end
Harbor.size = size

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
put("b_homeland", 0, 0, 0)
for _, z in ipairs({ -104, -120, -136 }) do
	put("b_deck", 0, 0.4, z)
	if z ~= -136 then put("b_rail", 7.4, 0.4, z) put("b_rail", -7.4, 0.4, z) end
end
put("b_deck", 16, 0.4, -136) put("b_deck", -16, 0.4, -136)
put("b_winch", 16, 0.4, -136, 0) put("b_crane", -17, 0.4, -135, 0.35)
put("b_launch", 0, 0, -158)
put("b_flag", 21, 0.4, -130) put("b_flag", -21, 0.4, -130, pi)
for z = -90, 78, 14 do if math.abs(z + 6) > 9 then put("b_path", 0, 0, z, z) end end
put("b_fountain", 0, 0, -6, 0, 1.1)
for i, s in ipairs(Harbor.Slots) do put("b_bollard", s.post.X, 0, s.post.Z, s.side * pi / 2, 0.9) end
-- місця для меню
local function station(key, name, x, z, rot, s) put(name, x, 0, z, rot, s) Harbor.Stations[key] = CF(x, 0, z) * ang(0, rot, 0) end
station("Anchors", "b_stall", -17, -66, pi / 2) station("Upgrades", "b_upgradeforge", 17, -66, -pi / 2)
station("Merge", "b_forgealtar", -17, -30, pi / 2) station("Index", "b_bookstand", 17, -30, -pi / 2) station("Rebirth", "b_rebirthgate", 0, 54, pi)
-- містечко позаду
put("k_building_castle_blue", 0, 0, 84, pi, -30)
put("p_lighthouse", -26, 0, 88, pi, -38) put("k_building_windmill_blue", 25, 0, 86, pi + 0.4, -26)
put("k_building_home_A_red", 17, 0, 24, -pi / 2, -11) put("k_building_home_B_yellow", -17, 0, 24, pi / 2, -12)
put("k_building_market_yellow", 18, 0, 5, -pi / 2, -8) put("k_building_tavern_blue", -18, 0, 5, pi / 2, -11)
put("k_building_home_B_green", 19, 0, 60, -2, -11) put("k_building_blacksmith_blue", -19, 0, 60, 2, -10)
for _, q in ipairs({ { -9, -84 }, { 9, -84 }, { -9, -48 }, { 9, -48 }, { -9, 16 }, { 9, 16 }, { -9, 40 }, { 9, 40 } }) do put("b_lamp", q[1], 0, q[2], q[1] > 0 and pi or 0, 0.95) end
for i, q in ipairs({ { -9.5, -57, 1 }, { 9.5, -57, 1 }, { -9.5, -39, 1 }, { 9.5, -39, 1 }, { -9.5, 30, 1 }, { 9.5, 30, 1 }, { 13, -90, 0 }, { -13, -90, 0 } }) do put("b_flowerbed", q[1], 0, q[2], q[3] * pi / 2, 0.8) end
local TREES = { "n_tree_oak", "n_tree_fat", "k_tree_single_A", "k_tree_single_B", "p_sakura", "k_trees_B_small" }
for i, q in ipairs({ { 20, -86, 13 }, { -21, -84, 14 }, { 23, -46, 11 }, { -23, -48, 12 }, { 22, -14, 12 }, { -23, -12, 11 }, { 23, 42, 14 }, { -23, 43, 13 }, { 13, 72, 10 }, { -12, 72, 11 }, { 36, 90, 12 }, { -36, 78, 10 }, { 9, 97, 9 }, { -12, 98, 11 } }) do put(TREES[i % #TREES + 1], q[1], 0, q[2], i * 1.7, -q[3]) end
for i, q in ipairs({ { "d_barrel_large", 11, -99 }, { "d_crates_stacked", -12, -97 }, { "d_keg", 14, -97 }, { "k_wheelbarrow", 13, 36 }, { "d_chest_gold", -12, -72 }, { "d_barrel_small_stack", 23, -72 }, { "k_sack", -13, 12 }, { "k_building_well_blue", 12, 44 }, { "p_rowboat", 25, 98 } }) do put(q[1], q[2], 0, q[3], i * 1.3, -4.4) end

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
