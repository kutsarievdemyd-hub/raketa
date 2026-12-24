--!nocheck
-- THROW AN ANCHOR! • Map — the long canyon the anchor flies through: 18 zones, 400 studs each.
-- Data only. Map.zone(i) returns the list of pieces, the client (or the preview) builds them.
local Islands = require(script.Parent:WaitForChild("Islands"))
local Harbor = require(script.Parent:WaitForChild("Harbor"))
local Map = {}
local V3, CF, ang, pi = Vector3.new, CFrame.new, CFrame.Angles, math.pi
local function hex(h) return Color3.fromHex(h) end
Map.LEN = 400
Map.HALF = 48           -- half of the floor width
Map.START = -174        -- where zone 1 starts (just behind the throwing circle)
Map.CEIL = 62           -- height of the walls

-- wall style, wall colours (rock, cap, accent), floor (base, tile, marks), props: big ones on top, middle terrace, low terrace, floor edge
local Z = {
	meadow = { "cliff", { "8d6b52", "6ed04a", "a98a6c" }, { "5fc04a", "74d65a", "4aa83c" },
		{ { "n_tree_oak", 30 }, { "k_building_windmill_blue", 30 }, { "n_tree_fat", 26 }, { "k_building_castle_blue", 32 } }, { { "k_building_home_A_red", 14 }, { "n_tree_fat", 17 }, { "k_building_church_blue", 18 }, { "k_tree_single_A", 17 } }, { { "n_flower_red", 6 }, { "n_bush_large", 6 }, { "k_tree_single_B", 11 }, { "n_mushroom_red", 6 } }, { { "n_flower_red", 4 }, { "n_bush", 3.6 }, { "k_rock_single_C", 3 } } },
	desert = { "fort", { "d99a55", "f4d08a", "3fd8d0" }, { "e6ac50", "f0c06a", "b9803a" },
		{ { "p_pyramid", 34 }, { "p_oasispalm", 26 }, { "p_sphinx", 24 }, { "n_obelisk", 32 } }, { { "p_anubis", 17 }, { "p_oasispalm", 18 }, { "n_obelisk", 18 }, { "n_cactus", 13 } }, { { "n_cactus", 8 }, { "p_vase", 6 }, { "k_tent", 8 }, { "p_oasispalm", 12 } }, { { "p_vase", 4 }, { "n_cactus", 5 }, { "k_rock_single_B", 3 } } },
	jungle = { "cliff", { "5b5648", "3fb04a", "8a7a4a" }, { "3d8f45", "4fae55", "2f7538" },
		{ { "p_jungletree", 34 }, { "p_mayan", 30 }, { "n_trex", 26 }, { "p_jungletree", 38 } }, { { "n_triceratops", 13 }, { "p_moai", 17 }, { "p_jungletree", 20 }, { "p_totem", 18 } }, { { "n_raptor", 8 }, { "p_venus", 9 }, { "n_bush_large", 7 }, { "p_totem", 11 } }, { { "n_bush_large", 5 }, { "p_venus", 5 }, { "n_dino", 5 } } },
	pirate = { "log", { "9a6a42", "e0b878", "ffd45a" }, { "2f9fc4", "46bcd8", "8fe8f2" },
		{ { "p_ship", 32 }, { "p_lighthouse", 36 }, { "p_oasispalm", 28 }, { "p_ship", 28 } }, { { "p_oasispalm", 20 }, { "k_building_tavern_red", 15 }, { "p_anchorp", 14 }, { "p_oasispalm", 17 } }, { { "p_cannon", 6 }, { "d_barrel_large", 6 }, { "d_chest_gold", 6 }, { "n_pirate", 7 } }, { { "d_barrel_large", 4 }, { "n_crab", 3.6 }, { "p_rowboat", 3.4 } } },
	frost = { "hex", { "5a9ed6", "f2fbff", "7ff0ff" }, { "5fb4ea", "8fd0f6", "e6f8ff" },
		{ { "p_icespikes", 28 }, { "p_snowpine", 30 }, { "p_crystalbig", 28 }, { "p_snowpine", 34 } }, { { "p_snowpine", 19 }, { "n_yeti", 14 }, { "p_igloo", 11 }, { "p_icespikes", 15 } }, { { "p_snowman", 8 }, { "p_snowpine", 11 }, { "p_icespikes", 8 }, { "n_crystal", 7 } }, { { "p_icespikes", 5 }, { "p_snowman", 5 }, { "n_crystal", 4 } } },
	sakura = { "colon", { "c94a4a", "3a3f56", "f6d27a" }, { "e87fa6", "f49dbb", "ffe0ea" },
		{ { "p_pagoda", 36 }, { "p_sakura", 28 }, { "p_torii", 26 }, { "p_sakura", 32 } }, { { "p_sakura", 19 }, { "p_torii", 16 }, { "p_pagoda", 20 }, { "p_sakura", 17 } }, { { "p_stonelamp", 8 }, { "p_bonsai", 8 }, { "p_drum", 7 }, { "p_sakura", 12 } }, { { "p_stonelamp", 6 }, { "p_bonsai", 5 }, { "n_fox", 4 } } },
	inferno = { "hex", { "3a2630", "5a3038", "ff6a1c" }, { "4a2a30", "63343a", "ff7a24" },
		{ { "p_demongate", 32 }, { "p_lavatree", 28 }, { "n_dragon", 26 }, { "p_lavatree", 32 } }, { { "p_lavatree", 18 }, { "n_demon", 14 }, { "p_forge", 13 }, { "p_bonesarch", 14 } }, { { "n_imp", 7 }, { "h_skull", 5 }, { "p_lavatree", 11 }, { "h_ribcage", 7 } }, { { "h_skull", 3.4 }, { "n_meteor", 4 }, { "h_bone_C", 2 } } },
	candy = { "drum", { "ff9fd0", "fff4fb", "7fe3ff" }, { "ff6fb0", "ff92c6", "fff0f8" },
		{ { "p_gingerhouse", 28 }, { "p_lollipop", 32 }, { "p_candycane", 30 }, { "n_cake", 24 } }, { { "p_gumtree", 18 }, { "p_lollipop", 19 }, { "n_ice_cream", 16 }, { "p_candycane", 17 } }, { { "n_cupcake", 7 }, { "n_donut", 6 }, { "p_candycane", 10 }, { "p_chocobar", 8 } }, { { "n_donut", 4 }, { "n_cupcake", 4 }, { "n_cookie", 3 } } },
	haunted = { "fort", { "4a4468", "3a3558", "6dff8a" }, { "3f5a5a", "4d6e66", "6dff8a" },
		{ { "h_tree_dead_large", 32 }, { "h_crypt", 26 }, { "h_tree_dead_large_decorated", 30 }, { "k_building_church_green", 32 } }, { { "h_tree_dead_medium", 18 }, { "n_ghost", 13 }, { "h_crypt", 15 }, { "h_arch_gate", 14 } }, { { "h_pumpkin_orange_jackolantern", 6 }, { "h_grave_A", 7 }, { "h_lantern_standing", 8 }, { "n_skeleton", 7 } }, { { "h_gravestone", 4 }, { "h_pumpkin_orange_jackolantern", 3.6 }, { "h_skull_candle", 3 } } },
	city = { "tower", { "4a5a86", "2e3858", "ffd76a" }, { "4b5268", "5b647e", "ffe27a" },
		{ { "n_skyscraper_a", 44 }, { "n_skyscraper_b", 38 }, { "n_skyscraper_c", 48 }, { "p_ferris", 34 } }, { { "c_building_C", 20 }, { "c_building_H", 20 }, { "c_watertower", 16 }, { "c_building_G", 20 } }, { { "c_streetlight", 10 }, { "c_building_A", 11 }, { "c_streetlight", 10 }, { "c_building_E", 12 } }, { { "c_car_taxi", 3.4 }, { "c_car_police", 3.4 }, { "c_firehydrant", 3 } } },
	cosmos = { "hex", { "6a3f8e", "d8607e", "6ffff0" }, { "332a66", "413783", "6ffff0" },
		{ { "n_rocket", 34 }, { "p_saturn", 24 }, { "x_hangar_roundGlass", 18 }, { "p_ufo", 16 } }, { { "x_satelliteDish_large", 15 }, { "n_astronaut", 13 }, { "x_rock_crystalsLargeB", 14 }, { "x_hangar_largeA", 13 } }, { { "x_alien", 7 }, { "n_rover", 6 }, { "x_rock_crystals", 7 }, { "x_machine_generatorLarge", 7 } }, { { "x_meteor_half", 4 }, { "x_rock_crystals", 4 }, { "x_alien", 4.4 } } },
	feast = { "drum", { "e39a45", "ffd75e", "e8453a" }, { "e8b45c", "f6cd7c", "c98a3a" },
		{ { "n_burger", 26 }, { "n_pizza", 24 }, { "n_hot_dog", 20 }, { "n_fries", 30 } }, { { "n_taco", 13 }, { "n_fries", 17 }, { "n_donut", 14 }, { "n_carrot", 18 } }, { { "n_sushi", 6 }, { "n_apple", 7 }, { "n_cheese", 6 }, { "n_banana", 8 } }, { { "n_apple", 4 }, { "n_cheese", 3.6 }, { "n_sushi", 3.6 } } },
	fairy = { "cliff", { "5b4a86", "3fc09a", "a0ffd0" }, { "2f8a7c", "3ea892", "a0ffd0" },
		{ { "p_fairytree", 34 }, { "p_shroomhouse", 26 }, { "p_glowshroom", 30 }, { "p_fairytree", 38 } }, { { "p_glowshroom", 18 }, { "p_fairyhouse", 16 }, { "n_mushroom_king", 14 }, { "n_stag", 15 } }, { { "p_glowshroom", 9 }, { "n_mushroom_red", 6 }, { "n_crystal", 7 }, { "n_deer", 7 } }, { { "p_glowshroom", 5 }, { "n_mushroom_red", 3.6 }, { "n_flower_red", 4 } } },
	clock = { "tower", { "8a5a3a", "e0b04a", "5affdc" }, { "a87a48", "bf9058", "f0cc72" },
		{ { "p_clocktower", 42 }, { "p_zeppelin", 22 }, { "p_robotclock", 30 }, { "p_geartop", 28 } }, { { "p_gear", 15 }, { "p_steampipe", 17 }, { "p_robotclock", 18 }, { "p_dynamo", 13 } }, { { "p_gear", 8 }, { "p_steampipe", 9 }, { "n_robot_walker", 7 }, { "p_fan", 8 } }, { { "p_gear", 4.4 }, { "x_machine_barrel", 3.6 }, { "p_dynamo", 4 } } },
	olympus = { "colon", { "e9e2d2", "ffffff", "ffcf4a" }, { "8fb4e6", "a9c8f2", "ffd76a" },
		{ { "p_temple", 30 }, { "p_statuegod", 36 }, { "p_greekcolumn", 28 }, { "p_throne", 28 } }, { { "p_statuegod", 19 }, { "p_brokencolumn", 14 }, { "p_harp", 14 }, { "p_greekcolumn", 18 } }, { { "p_vase", 7 }, { "p_brokencolumn", 8 }, { "p_laurel", 6 }, { "p_harp", 8 } }, { { "p_vase", 4.4 }, { "p_laurel", 3.6 }, { "p_brokencolumn", 5 } } },
	toys = { "drum", { "ff5a5a", "ffd84a", "4ab8ff" }, { "4ab8ff", "74ccff", "ffffff" },
		{ { "p_carousel", 26 }, { "p_robotgiant", 34 }, { "p_blocktower", 32 }, { "p_ferris", 36 } }, { { "p_teddy", 15 }, { "p_ducky", 13 }, { "p_rubikcube", 12 }, { "p_blocktower", 18 } }, { { "p_ballstriped", 6 }, { "p_gift", 6 }, { "p_ducky", 7 }, { "p_rubikcube", 6 } }, { { "p_ballstriped", 4 }, { "p_gift", 4 }, { "p_drum", 4 } } },
	treasure = { "fort", { "5a4c7c", "ffc83a", "7de8ff" }, { "4c426e", "5d5186", "ffd23a" },
		{ { "p_goldpile", 22 }, { "p_crystalbig", 30 }, { "d_coin", 26 }, { "p_throne", 28 } }, { { "d_chest_gold", 12 }, { "p_goldpile", 12 }, { "n_goblin", 13 }, { "n_gem_pink", 13 } }, { { "d_chest_gold", 7 }, { "d_coin_stack_large", 7 }, { "n_gem_pink", 7 }, { "d_sword_shield_gold", 6 } }, { { "d_coin_stack_medium", 4 }, { "d_chest_gold", 4 }, { "n_crystal", 4 } } },
	void = { "hex", { "2f1c52", "4a2f7c", "c25aff" }, { "24143f", "321d57", "b04aff" },
		{ { "p_blackhole", 26 }, { "p_tentacle", 32 }, { "p_eyeball", 24 }, { "p_tentacle", 36 } }, { { "p_tentacle", 18 }, { "p_eyeball", 14 }, { "n_demon_blue", 14 }, { "x_rock_crystalsLargeA", 14 } }, { { "p_eyeball", 7 }, { "p_tentacle", 11 }, { "n_crystal", 8 }, { "n_ghost_skull", 7 } }, { { "n_crystal", 4 }, { "p_eyeball", 4 }, { "p_tentacle", 5 } } },
}
Map.Zones = Z
local function fit(e) local n = Harbor.size[e[1]] return e[2] / math.max(n.Y, 0.85 * math.max(n.X, n.Z)) end

-- piece: { kit, cf, size, color?, neon?, far? } ; far = decoration that weak devices may skip
function Map.zone(i)
	local w = Islands.Worlds[i]
	local z, list = Z[w.id], {}
	local z0 = Map.START - (i - 1) * Map.LEN
	local glowFloor = w.glow
	local function put(kit, cf, s, color, neon, far)
		local n, c = Harbor.size[kit], Harbor.centre[kit]
		assert(n, kit)
		if typeof(s) == "number" then s = V3(s, s, s) end
		table.insert(list, { kit = kit, cf = cf * CF(c and c * s or V3(0, n.Y * s.Y / 2, 0)), size = n * s, color = color, neon = neon, far = far })
	end
	local seed = i * 17.3
	local function rnd(a, b) seed += 1 local x = math.sin(seed * 12.9898) * 43758.5453 x -= math.floor(x) return a + (b - a) * x end
	local c1, c2, c3 = hex(z[2][1]), hex(z[2][2]), hex(z[2][3])
	local f1, f2, f3 = hex(z[3][1]), hex(z[3][2]), hex(z[3][3])
	table.insert(list, { floor = true, cf = CF(0, -2, z0 - 200), size = V3(150, 4, 400), color = f1 })
	if i == 1 then table.insert(list, { floor = true, cf = CF(0, -2, z0 + 4), size = V3(150, 4, 8), color = f1 }) end
	for k = 0, 3 do
		local zc = z0 - 50 - k * 100
		put("b_tiles", CF(0, 0, zc), 1, f2)
		put("b_marks", CF(0, 0, zc), 1, f3, glowFloor, true)
		put("b_curb", CF(0, 0, zc), V3(0.79, 1, 1), c2)
		for side = -1, 1, 2 do
			local v = (k + (side > 0 and 1 or 0)) % 2 == 0 and "a" or "b"
			local base = CF(side * Map.HALF, 0, zc) * ang(0, side > 0 and 0 or pi, 0)
			for L = 1, 3 do put("b_w_" .. z[1] .. v .. L, base, V3(1, 1.35, 1), ({ c1, c2, c3 })[L], L == 3 and (w.glow or z[1] == "tower"), false) end
			-- big landmark on the top, smaller things on the terraces
			local q = (k + (side > 0 and 2 or 0)) % 4 + 1
			local face = side > 0 and -pi / 2 or pi / 2
			local function thing(e, x, y, dz, far) put(e[1], CF(side * (Map.HALF + x), y > 1 and y * 1.35 or y, zc + dz) * ang(0, face + rnd(-0.5, 0.5), 0), fit(e), nil, nil, far) end
			thing(z[4][q], 57, 45, rnd(-18, 18))
			thing(z[5][q], 33, 29, rnd(-34, -14)) thing(z[5][q % 4 + 1], 34, 29, rnd(14, 34), true)
			thing(z[6][q], 12, 13.4, rnd(-38, -20)) thing(z[6][(q + 1) % 4 + 1], 11, 13.4, rnd(-4, 8), true) thing(z[6][(q + 2) % 4 + 1], 12, 13.4, rnd(24, 40), true)
			thing(z[7][(k + i) % 3 + 1], -6, 0.2, rnd(-30, 30), true)
		end
	end
	-- gate between zones
	for side = -1, 1, 2 do
		put("b_pylon1", CF(side * 39, 0, z0 - 3), 1.3, c2:Lerp(c1, 0.45)) put("b_pylon2", CF(side * 39, 0, z0 - 3), 1.3, c3, true)
	end
	table.insert(list, { floor = true, thin = true, cf = CF(0, 0.2, z0 - 3), size = V3(72, 0.5, 5), color = c3, neon = true })
	-- small floating islands above the walls
	for k = 1, 3 do
		local side = (k + i) % 2 == 0 and 1 or -1
		local s, at = rnd(0.35, 0.55), V3(side * rnd(120, 190), rnd(105, 150), z0 - 60 - k * 95)
		local info = Islands.get((i - 1) * 20 + k * 3)
		for j, b in ipairs(Islands.Shapes[info.shape + 1]) do
			if b then table.insert(list, { shape = info.shape, layer = j - 1, cf = CF(at + V3(b[1], b[2], b[3]) * s), size = V3(b[4], b[5], b[6]) * s, color = j == 1 and c2 or hex(info.palette[j]), far = true }) end
		end
		local e = z[4][k]
		put(e[1], CF(at + V3(0, 1, 0)) * ang(0, k, 0), fit({ e[1], 24 }) * (s / 0.45), nil, nil, true)
	end
	return list
end
function Map.at(dist) -- distance flown → position on the floor
	return V3(0, 0, Map.START - dist)
end
return Map
