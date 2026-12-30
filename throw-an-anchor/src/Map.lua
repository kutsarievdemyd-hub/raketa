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
-- details of every zone: stream (colour, glows?), grass or spikes, light of the lamps, cloth (two colours), hanging vines, fence?
local X = {
	meadow = { { "6ad4ff" }, "49b83a", "ffe9a0", { "ff6a6a", "ffffff" }, "3f9f3a", true }, desert = { { "ffd98a" }, "a8b04a", "ffd07a", { "e8553a", "3fd8d0" }, "8a9a3a", false },
	jungle = { { "4ad0ea" }, "2f9a3f", "b8ff6a", { "ffb52a", "3fb04a" }, "2f8a3a", false }, pirate = { { "8ff0ff" }, "7ac85a", "ffc86a", { "26262e", "e8453a" }, "c8a060", true },
	frost = { { "d8f6ff" }, "dff6ff", "8fe8ff", { "3a8ae8", "ffffff" }, "c8f0ff", true }, sakura = { { "9ae4ff" }, "ff9ecb", "ffb86a", { "c8322b", "fff4e0" }, "ff8ab8", true },
	inferno = { { "ff7a1c", 1 }, "7a2a20", "ff9a3a", { "8a1f1f", "ff8a24" }, "ff5a1c", true }, candy = { { "ff6fb8" }, "7fe3ff", "fff0a0", { "7fe3ff", "ff6fb0" }, "ffffff", true },
	haunted = { { "6dff8a", 1 }, "4a7a5a", "8affa0", { "5a3a8a", "ff8a24" }, "3a5a4a", true }, city = { { "5ac8ff", 1 }, "4a9a5a", "fff0b0", { "ff3a8a", "3ad6ff" }, "3a7a4a", false },
	cosmos = { { "8a6aff", 1 }, "ff7ad8", "6ffff0", { "ff6bea", "5cf2ff" }, "6ffff0", false }, feast = { { "ffd23a" }, "6ac84a", "fff0a0", { "e8453a", "ffffff" }, "ffb82a", true },
	fairy = { { "8affe0", 1 }, "5affb0", "d8a0ff", { "ff8ad8", "9affd8" }, "5ae0a8", false }, clock = { { "5affdc", 1 }, "c89a4a", "ffe08a", { "8a3a2a", "ffcf5c" }, "a8743a", true },
	olympus = { { "a8e4ff" }, "8ac86a", "fff0b0", { "4a7ae8", "ffcf4a" }, "7ab85a", false }, toys = { { "4ab8ff" }, "5ad67a", "ffffff", { "ffd84a", "ff5a5a" }, "5ad67a", true },
	treasure = { { "ffc83a", 1 }, "ffd84a", "7de8ff", { "6a3aa8", "ffd23a" }, "ffb82a", false }, void = { { "b04aff", 1 }, "7a3ac8", "ff5ac8", { "1a0f30", "c25aff" }, "8a4ae8", false },
}
-- what stands on the floor of every world: { tall things }, { living creatures }, { small things }  — name, height
local F = {
	meadow = { { { "n_tree_oak", 17 }, { "n_tree_fat", 15 }, { "k_tree_single_A", 14 }, { "k_building_well_blue", 9 } }, { { "n_fox", 5 }, { "n_deer", 8 }, { "n_pug", 4.5 }, { "n_slime_green", 5 } }, { { "n_mushroom_red", 4.5 }, { "n_flower_red", 4 }, { "n_bush", 4 }, { "n_log", 3 }, { "k_sack", 3 } } },
	desert = { { { "n_cactus", 13 }, { "p_oasispalm", 18 }, { "n_obelisk", 16 }, { "p_brokencolumn", 10 } }, { { "n_slime_spiky", 5 }, { "n_fennec", 5 }, { "n_goblin", 6 }, { "n_crab", 4 } }, { { "p_vase", 5 }, { "h_skull", 3.5 }, { "h_ribcage", 5 }, { "n_rock_small", 4 }, { "h_bone_A", 3 } } },
	jungle = { { { "p_jungletree", 19 }, { "p_totem", 14 }, { "n_tree_fat", 14 }, { "p_moai", 11 } }, { { "n_raptor", 8 }, { "n_triceratops", 9 }, { "n_dino", 6 }, { "n_frog", 4 } }, { { "n_bush_large", 5 }, { "n_mushroom_red", 5 }, { "n_banana", 3.5 }, { "n_watermelon", 3.5 }, { "h_bone_B", 3 } } },
	pirate = { { { "p_oasispalm", 18 }, { "p_cannon", 7 }, { "p_rowboat", 7 }, { "d_crates_stacked", 8 } }, { { "n_crab", 5 }, { "n_pirate", 7 }, { "s_Skeleton_Rogue", 7 }, { "n_blob_bird", 5 } }, { { "d_chest_gold", 5 }, { "d_barrel_large", 5 }, { "p_starfish", 3 }, { "p_shell", 3.5 }, { "d_keg", 4 } } },
	frost = { { { "p_snowpine", 18 }, { "p_icespikes", 12 }, { "p_igloo", 9 }, { "p_xmastree", 15 } }, { { "n_husky", 5.5 }, { "n_blob_yeti", 6 }, { "n_wolf", 6 }, { "p_snowman", 7.5 } }, { { "n_crystal", 5 }, { "p_gift", 4 }, { "n_crystal_rock", 5 }, { "n_log", 3 }, { "k_rock_single_A", 4 } } },
	sakura = { { { "p_sakura", 17 }, { "p_torii", 13 }, { "p_bonsai", 10 }, { "p_stonelamp", 8 } }, { { "n_shiba", 5 }, { "n_blob_ninja", 6 }, { "n_fox", 5 }, { "n_cat", 4.5 } }, { { "p_drum", 5 }, { "n_sushi", 3.5 }, { "p_vase", 4.5 }, { "n_bush", 4 }, { "h_lantern_standing", 5 } } },
	inferno = { { { "p_lavatree", 16 }, { "n_rock_tall", 14 }, { "p_demongate", 14 }, { "n_meteor", 8 } }, { { "n_imp", 6 }, { "n_demon", 7 }, { "n_dragon_whelp", 7 }, { "n_slime_spiky", 5 } }, { { "h_skull_candle", 4 }, { "n_campfire", 4 }, { "h_ribcage", 5 }, { "x_rock_crystals", 5 }, { "h_bone_C", 3 } } },
	candy = { { { "p_lollipop", 15 }, { "p_candycane", 13 }, { "p_gumtree", 15 }, { "p_gingerhouse", 11 } }, { { "n_slime_pink", 5 }, { "n_pug", 4.5 }, { "p_ducky", 5 }, { "p_teddy", 6 } }, { { "n_donut", 4.5 }, { "n_cupcake", 5 }, { "n_ice_cream", 5.5 }, { "n_cookie", 4 }, { "p_chocobar", 4.5 } } },
	haunted = { { { "h_tree_dead_large", 17 }, { "h_tree_dead_medium", 13 }, { "h_crypt", 11 }, { "h_tree_pine_orange_medium", 14 } }, { { "n_zombie", 6.5 }, { "n_ghost", 6 }, { "s_Skeleton_Minion", 6.5 }, { "n_skull_hopper", 5 } }, { { "h_pumpkin_orange_jackolantern", 4.5 }, { "h_grave_A", 5 }, { "h_gravestone", 5 }, { "h_lantern_standing", 5 }, { "h_skull", 3 } } },
	city = { { { "c_streetlight", 13 }, { "c_watertower", 16 }, { "c_trafficlight_A", 11 }, { "n_tree_fat", 12 } }, { { "c_car_taxi", 6 }, { "n_race_car", 5 }, { "n_firetruck", 7.5 }, { "n_robot_walker", 7 } }, { { "c_firehydrant", 4 }, { "c_dumpster", 5 }, { "n_hot_dog", 3.5 }, { "n_target", 5 }, { "h_bench", 3.5 } } },
	cosmos = { { { "n_rocket", 16 }, { "x_satelliteDish_large", 13 }, { "p_crystalbig", 13 }, { "x_machine_wireless", 11 } }, { { "n_alien_big", 7 }, { "n_astronaut", 6.5 }, { "n_rover", 6 }, { "n_blob_alien", 5 } }, { { "x_rock_crystalsLargeA", 6 }, { "x_meteor_half", 5 }, { "x_crater", 2.5 }, { "x_machine_barrel", 4 }, { "n_crystal", 5 } } },
	feast = { { { "n_carrot", 13 }, { "n_ice_cream", 13 }, { "n_tree_fat", 14 }, { "k_building_market_yellow", 10 } }, { { "n_mushroom_imp", 6 }, { "n_pug", 4.5 }, { "n_slime_drop", 5 }, { "n_cat", 4.5 } }, { { "n_burger", 5 }, { "n_pizza", 4 }, { "n_fries", 5 }, { "n_cheese", 4 }, { "n_taco", 4 }, { "n_apple", 4 } } },
	fairy = { { { "p_glowshroom", 14 }, { "p_fairytree", 18 }, { "p_shroomhouse", 11 }, { "p_fairyhouse", 11 } }, { { "n_deer", 8 }, { "n_bee", 5 }, { "n_mushroom_king", 7 }, { "n_fluffy_flyer", 5 } }, { { "n_mushroom_red", 5 }, { "n_flower_red", 4.5 }, { "n_crystal", 5 }, { "n_bush", 4 }, { "n_stump", 3.5 } } },
	clock = { { { "p_gear", 11 }, { "p_steampipe", 13 }, { "p_robotclock", 13 }, { "p_fan", 11 } }, { { "n_robot_gunner", 7 }, { "n_robot_walker", 7 }, { "n_robot_flyer", 5 }, { "p_trainloco", 8 } }, { { "p_dynamo", 5 }, { "n_generator", 5 }, { "p_geartop", 4 }, { "d_barrel_large", 4.5 }, { "d_key", 3.5 } } },
	olympus = { { { "p_greekcolumn", 16 }, { "p_brokencolumn", 10 }, { "n_tree_oak", 15 }, { "p_statuegod", 15 } }, { { "n_stag", 8 }, { "n_deer", 7 }, { "n_blob_bird", 5 }, { "n_fluffy_flyer", 5 } }, { { "p_vase", 5 }, { "p_harp", 6 }, { "p_laurel", 4 }, { "d_sword_shield_gold", 5 }, { "n_column_broken", 5 } } },
	toys = { { { "p_blocktower", 14 }, { "p_robotgiant", 14 }, { "p_balloon", 16 }, { "p_carousel", 12 } }, { { "p_ducky", 6 }, { "p_teddy", 7 }, { "n_blocky_a", 6 }, { "n_kart_a", 5 } }, { { "p_ballstriped", 5 }, { "p_gift", 5 }, { "p_rubikcube", 5 }, { "p_drum", 5 }, { "n_kart_c", 4.5 } } },
	treasure = { { { "p_crystalbig", 14 }, { "d_pillar_decorated", 14 }, { "p_goldpile", 9 }, { "p_throne", 11 } }, { { "n_goblin", 6 }, { "s_Skeleton_Warrior", 7 }, { "n_slime_horned", 5 }, { "n_dragon_whelp", 7 } }, { { "d_chest_gold", 5.5 }, { "d_coin_stack_large", 5 }, { "n_gem_pink", 5 }, { "d_coin_stack_medium", 4 }, { "d_keyring", 3.5 } } },
	void = { { { "p_tentacle", 16 }, { "p_eyeball", 10 }, { "x_rock_crystalsLargeB", 9 }, { "h_arch", 13 } }, { { "n_alien_big", 7 }, { "n_demon_blue", 7 }, { "n_bat", 5 }, { "n_slime_horned", 5 } }, { { "n_crystal_rock", 5.5 }, { "x_rock_crystals", 5 }, { "h_skull", 3.5 }, { "h_shrine_candles", 4 }, { "x_meteor_detailed", 5 } } },
}
F.desert[2][2] = { "n_fox", 5 }
Map.Floor = F
local Glow = { meadow = "ffd97a", desert = "ffe27a", jungle = "7dff6a", pirate = "ff9a3a", frost = "8ff2ff", sakura = "ffb45a", inferno = "ff6a1c", candy = "fff08a", haunted = "ffd23a", city = "ffe27a", cosmos = "6ffff0", feast = "fff0a0", fairy = "a0ffd8", clock = "a8fff0", olympus = "ffe48a", toys = "fff27a", treasure = "7de8ff", void = "ff6adf" }
local function fit(e) local n = Harbor.size[e[1]] return e[2] / math.max(n.Y, 0.85 * math.max(n.X, n.Z)) end

-- how the moving parts move: { kind, speed, size }
local MOVE = {
	g = { desert = { "spin", 0.35 }, pirate = { "bob", 5, 1.8 }, frost = { "spin", 0.5 }, candy = { "spin", 0.7 }, haunted = { "bob", 1.6, 4 }, city = { "turn", 1.6 }, cosmos = { "spin", 0.6 }, feast = { "turn", 0.5 }, fairy = { "sway", 1.8, 0.14, 3 },
		clock = { "spin", 0.45 }, olympus = { "spin", 0.8 }, toys = { "sway", 1.7, 0.09, 1 }, treasure = { "turn", 0.5 }, void = { "spin", -0.6 } },
	s = { meadow = { "bob", 1.3, 1.6 }, desert = { "ride", 7, 260, 0.5 }, pirate = { "sway", 0.8, 0.05, 1.6 }, frost = { "ride", 6, 230, 0.7 }, sakura = { "ride", 34, 520, 6 }, haunted = { "bob", 0.8, 9 }, city = { "ride", 46, 420, 0 },
		cosmos = { "sway", 0.7, 0.07, 4 }, feast = { "bob", 1, 1.6 }, fairy = { "sway", 0.9, 0.12, 2 }, clock = { "ride", 26, 400, 0.25 }, void = { "turn", 0.7 } },
	w = { meadow = { "wheel", 0.7 }, pirate = { "rock", 0.9, 1.2 }, candy = { "turn", 0.5 }, city = { "turn", 1.1 }, clock = { "poke", 1.5, 5 }, toys = { "bob", 3.4, 1.7 }, treasure = { "rock", 0.7, 2.4 } },
}
-- where a moving piece is at the time t
function Map.pose(q, t)
	local m, cf = q.move, q.cf
	local k, a = m[1], t * m[2] + cf.Position.Z * 0.013
	if k == "spin" then return cf * ang(0, 0, a) end
	if k == "turn" then return cf * ang(0, a, 0) end
	if k == "wheel" then return cf * ang(a, 0, 0) end
	if k == "rock" then return cf * ang(math.sin(a) * m[3], 0, 0) end
	if k == "bob" then return cf + V3(0, math.sin(a) * m[3], 0) end
	if k == "sway" then return cf * ang(0, 0, math.sin(a) * m[3]) + V3(0, math.sin(a * 1.3) * m[4], 0) end
	if k == "poke" then return cf * CF(-m[3] * math.clamp(math.sin(a) * 4 - 2.6, 0, 1), 0, 0) end
	return cf + V3((t * m[2] + cf.Position.Z) % m[3] - m[3] / 2, math.sin(t * (m[4] > 2 and 1.6 or 6)) * m[4], 0)
end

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
		for a = -1, 1, 2 do for b = -1, 1, 2 do put("b_tiles", CF(a * 30, 0, zc + b * 25), V3(0.5, 1, 0.5), f2) end end
		put("b_curb", CF(0, 0, zc), V3(0.79, 1, 1), c2)
		-- big round studs, like on toy bricks
		if Harbor.size["b_ystud"] then for a = -1, 1, 2 do for b = -1, 1, 2 do put("b_ystud", CF(a * 24, 0.1, zc + b * 25), 1, f1:Lerp(Color3.new(1, 1, 1), 0.16), nil, true) list[#list].own = true end end end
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
	-- streams, bridges, flags, lamps, banners, grass: the small things that make a world alive
	local x = X[w.id]
	local sc, sg, gc, lc, k1, k2, vc = hex(x[1][1]), x[1][2] ~= nil, hex(x[2]), hex(x[3]), hex(x[4][1]), hex(x[4][2]), hex(x[5])
	local dark = c1:Lerp(Color3.new(), 0.35)
	-- own buildings of the world (kit7): gate, bridge, floor signs, things on ropes
	local id, glow = w.id, hex(Glow[w.id])
	local function own(kind, cf, s, far, c)
		for _, q in ipairs({ "m", "q" }) do -- the moving part and its lights
			local k = "b_z" .. kind .. q .. "_" .. id
			if Harbor.size[k] then put(k, cf, s, q == "q" and glow or nil, q == "q", far) list[#list].move, list[#list].own = MOVE[kind][id], true end
		end
		if Harbor.size["b_z" .. kind .. "_" .. id] then put("b_z" .. kind .. "_" .. id, cf, s, nil, nil, far) list[#list].own = true end
		if Harbor.size["b_z" .. kind .. "n_" .. id] then put("b_z" .. kind .. "n_" .. id, cf, s, c or glow, true, far) list[#list].own = true end
	end
	own("g", CF(0, 0, z0 - 3), 1)
	own("s", CF(0, 0, z0 - 104), 1)
	for k = 0, 1 do own("m", CF(0, 0.05, z0 - 56 - k * 152) * ang(0, 0, 0), V3(1.35, 0.35, 1.35)) list[#list].cf += V3(0, 0.12, 0) end
	for k = 1, 4 do
		local at = CF(0, 0, z0 - 28 - k * 78)
		own("h", CF(0, 57, at.Z + 30), 1, true)
		if k % 2 == 0 then put("b_garland1", at, 1, dark, nil, true) put("b_garland2", at, 1, k1, nil, true) put("b_garland3", at, 1, k2, nil, true) end
	end
	for side = -1, 1, 2 do
		local turn = ang(0, side > 0 and 0 or pi, 0)
		local fz = z0 - (side > 0 and 150 or 262)
		put("b_fall1", CF(side * Map.HALF, 0, fz) * turn, 1, sc, sg) put("b_fall2", CF(side * Map.HALF, 0, fz) * turn, 1, sc:Lerp(Color3.new(1, 1, 1), 0.65), sg)
		for k = 0, 4 do
			local zz = z0 - 34 - k * 80
			own("l", CF(side * 43.5, 0, zz) * turn, 1.15, nil, lc)
			local big = k < 4 and k ~= (side > 0 and 1 or 2) -- a big decoration on the wall
			if big then own("w", CF(side * (Map.HALF + 0.5), 0, zz - 40) * turn, 1) end
			if not big and math.abs(zz - 26 - fz) > 14 then put("b_banner1", CF(side * Map.HALF, 0, zz - 26) * turn, 1, k % 2 == 0 and k1 or k2, nil, true) put("b_banner2", CF(side * Map.HALF, 0, zz - 26) * turn, 1, k % 2 == 0 and k2 or k1, nil, true) end
			put("b_vines", CF(side * (Map.HALF + 22), 40.5, zz - 8) * turn, V3(1, 1.3, 1.3), vc, nil, true)
			if x[6] and not big and math.abs(zz - 40 - fz) > 24 then put("b_fence1", CF(side * 40.5, 0, zz - 40), 1, c2, nil, true) end
		end
		for k = 1, 15 do
			local zz = z0 - 12 - k * 25 + rnd(-8, 8)
			put("b_tuft", CF(side * rnd(33, 45), 0, zz) * ang(0, k, 0), rnd(0.8, 1.7), gc, nil, k % 2 == 0)
			if k % 3 == 0 then put("b_rocks", CF(side * rnd(34, 44), 0, zz + 9) * ang(0, k * 2, 0), rnd(0.7, 1.5), c1:Lerp(c3, 0.12), nil, true) end
			if k % 4 == 1 then put("b_patch", CF(side * rnd(8, 34), 0, zz) * ang(0, k, 0), V3(rnd(0.6, 1.2), 1, rnd(0.6, 1.2)), f1:Lerp(k % 8 == 1 and f3 or c1, 0.3), nil, true) end
		end
		-- more life on the terraces
		local function more(e, xx, y, zz, k) local s = fit(e) * k put(e[1], CF(side * (Map.HALF + xx), y, zz) * ang(0, (side > 0 and -pi / 2 or pi / 2) + rnd(-0.6, 0.6), 0), s, nil, nil, true) end
		for k = 1, 8 do
			local zz = z0 - 6 - k * 45 + rnd(-6, 6)
			if math.abs(zz - fz) > 13 then more(z[7][k % #z[7] + 1], rnd(4, 9), 18.3, zz, rnd(1, 1.5)) more(z[6][k % #z[6] + 1], rnd(26, 32), 39.6, zz + 12, rnd(0.9, 1.3)) end
		end
		for k = 1, 3 do more(z[4][k % #z[4] + 1], rnd(70, 84), 61, z0 - k * 118 + 40, rnd(0.6, 0.85)) end
		for k = 1, 4 do local s = rnd(26, 48) local n = Harbor.size["k_cloud_big"] put("k_cloud_big", CF(side * rnd(135, 230), rnd(64, 128), z0 - k * 92 + rnd(-20, 20)) * ang(0, k, 0), s / math.max(n.X, n.Z), Color3.new(1, 1, 1):Lerp(hex(w.sky[3]), w.night and 0.75 or 0.3), nil, true) end
	end
	-- things on the floor instead of arrows: trees and creatures at the sides, small things in the middle
	do
		local fl = F[w.id]
		local function stand(e, xx, zz, turn, alive)
			local s = fit(e) * rnd(1.15, 1.6)
			put(e[1], CF(xx, 0.25, zz) * ang(0, turn, 0), s)
			local q = list[#list]
			q.low, q.alive, q.near = true, alive, e[2]
		end
		for k = 1, 12 do -- tall: left and right, the way stays open
			local side = k % 2 == 0 and 1 or -1
			stand(fl[1][(k * 3 + math.floor(k / 4)) % #fl[1] + 1], side * rnd(26, 37), z0 - 4 - k * 31 + rnd(-8, 8), rnd(0, 6.3))
		end
		for k = 1, 14 do
			local side = k % 2 == 0 and -1 or 1
			stand(fl[2][(k * 3 + math.floor(k / 4)) % #fl[2] + 1], side * rnd(7, 27), z0 - 2 - k * 27 + rnd(-7, 7), rnd(-0.9, 0.9), true)
		end
		for k = 1, 23 do
			local a = k * 2.4
			stand(fl[3][(k * 2 + math.floor(k / 5)) % #fl[3] + 1], math.sin(a) * rnd(4, 32), z0 - 4 - k * 16.6 + rnd(-6, 6), a)
		end
	end
	-- the front of the first world: cliffs with a waterfall instead of a bare cut
	if i == 1 and Harbor.size["b_yfront"] then
		for side = -1, 1, 2 do
			put("b_yfront", CF(side * 91, 0, z0 + 7), 1) list[#list].own = true
			put("b_yfront_n", CF(side * 91, 0, z0 + 7), 1, hex("4ab4f0"), true) list[#list].own = true
		end
		put("b_yunder", CF(0, -1.5, z0 + 3), 1) list[#list].own = true
	end
	-- white line between zones
	table.insert(list, { floor = true, thin = true, cf = CF(0, 0.2, z0 - 3), size = V3(96, 0.6, 4), color = Color3.new(1, 1, 1), neon = true })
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
