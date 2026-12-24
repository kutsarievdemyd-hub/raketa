--!nocheck
-- ╔══════════════════════════════════════════════════════════════╗
-- ║  THROW AN ANCHOR!  •  Config                                  ║
-- ║  ModuleScript → ReplicatedStorage → AnchorModules             ║
-- ║  Тут усі числа гри: ціни, зони, острови, шторми, коди.        ║
-- ╚══════════════════════════════════════════════════════════════╝
local Islands = require(script.Parent:WaitForChild("Islands"))
local Config = {}

local function H(hex) return Color3.fromHex(hex) end

---------------------------------------------------------------- ЗАГАЛЬНЕ
Config.DataKey = "ThrowAnAnchor_v2"   -- зміни назву, щоб обнулити всім прогрес
Config.PlotSpacing = 620              -- відстань між базами гравців
Config.ZoneLength = 400               -- довжина однієї зони в студах
Config.StartSlots = 4
Config.MaxSlots = 16
Config.InventoryCap = 120
Config.OfflineHours = 8
Config.OfflineRate = 0.5
Config.MusicId = 0                    -- встав ID музики (число), якщо маєш
Config.MusicVolume = 0.25

-- Геймпаси: створи їх на сайті Roblox і встав ID замість 0 (0 = вимкнено)
Config.GamePasses = {
	DoubleCash  = 0,
	DoubleLuck  = 0,
	AutoCollect = 0,
}

-- Промокоди для гравців. minutes = скільки хвилин доходу дати
Config.Codes = {
	ANCHOR  = { cash = 500 },
	STORM   = { cash = 1000, minutes = 10 },
	RELEASE = { cash = 2500, minutes = 20 },
}

---------------------------------------------------------------- РІДКІСТЬ
Config.Rarities = {
	{ en = "Common",    uk = "Звичайний",   color = H"b9c6d3", weight = 50,    income = 1 },
	{ en = "Uncommon",  uk = "Незвичайний", color = H"5fe36a", weight = 26,    income = 2 },
	{ en = "Rare",      uk = "Рідкісний",   color = H"3fa9ff", weight = 13,    income = 4 },
	{ en = "Epic",      uk = "Епічний",     color = H"b45cff", weight = 7,     income = 8 },
	{ en = "Legendary", uk = "Легендарний", color = H"ffb52e", weight = 2.6,   income = 18 },
	{ en = "Mythic",    uk = "Міфічний",    color = H"ff4d6d", weight = 0.7,   income = 45 },
	{ en = "Divine",    uk = "Божественний",color = H"ffe96b", weight = 0.12,  income = 120 },
	{ en = "Secret",    uk = "Секретний",   color = H"ff5cf4", weight = 0.012, income = 400 },
}

---------------------------------------------------------------- МУТАЦІЇ
Config.Mutations = {
	golden  = { en = "Golden",   uk = "Золотий",     color = H"ffd024", chance = 0.035, income = 2 },
	frozen  = { en = "Frozen",   uk = "Заморожений", color = H"9be8ff", chance = 0.025, income = 2.5 },
	burning = { en = "Burning",  uk = "Палаючий",    color = H"ff6a1f", chance = 0.018, income = 3 },
	thunder = { en = "Thunder",  uk = "Грозовий",    color = H"b88cff", chance = 0.012, income = 4 },
	rainbow = { en = "Rainbow",  uk = "Веселковий",  color = H"ff7be0", chance = 0.006, income = 8 },
	galaxy  = { en = "Galaxy",   uk = "Галактичний", color = H"8a5cff", chance = 0.002, income = 15 },
}
Config.MutationOrder = { "galaxy", "rainbow", "thunder", "burning", "frozen", "golden" }

---------------------------------------------------------------- ШТОРМИ
Config.StormEvery = 240      -- пауза між штормами (секунди)
Config.StormLength = 100     -- скільки триває шторм
Config.Storms = {
	{ key = "thunder", mut = "thunder", boost = 18, luck = 1.5, color = H"b88cff",
		en = "THUNDERSTORM", uk = "ГРОЗОВИЙ ШТОРМ", den = "Thunder islands are rising!", duk = "Підіймаються грозові острови!" },
	{ key = "blizzard", mut = "frozen", boost = 12, luck = 1.5, color = H"9be8ff",
		en = "GREAT BLIZZARD", uk = "ВЕЛИКА ХУРТОВИНА", den = "Frozen islands are rising!", duk = "Підіймаються крижані острови!" },
	{ key = "gold", mut = "golden", boost = 11, luck = 1.75, color = H"ffd024",
		en = "GOLDEN HOUR", uk = "ЗОЛОТА ГОДИНА", den = "It is raining gold!", duk = "Золотий дощ! Острови стають золотими!" },
	{ key = "aurora", mut = "rainbow", boost = 22, luck = 2, color = H"7dffb8",
		en = "AURORA NIGHT", uk = "НІЧ СЯЙВА", den = "Rainbow islands are rising!", duk = "Підіймаються веселкові острови!" },
	{ key = "meteor", mut = "galaxy", boost = 35, luck = 2, color = H"8a5cff",
		en = "METEOR SHOWER", uk = "МЕТЕОРНИЙ ДОЩ", den = "Galaxy islands are falling!", duk = "Космічні острови вже близько!" },
	{ key = "blood", mut = "burning", boost = 18, luck = 1.75, color = H"ff3b30",
		en = "BLOOD MOON", uk = "КРИВАВИЙ МІСЯЦЬ", den = "The clouds are on fire!", duk = "Хмари палають!" },
}

---------------------------------------------------------------- 18 СВІТІВ (назви й кольори лежать у Islands)
Config.Zones = {}
for i, w in ipairs(Islands.Worlds) do
	Config.Zones[i] = { index = i, en = w.en, uk = w.uk, luck = math.floor(2.55 ^ (i - 1) + 0.5), income = 4 * 5.5 ^ (i - 1), color = H(w.sky[2]) }
end
Config.TotalIslands = Islands.Count
function Config.WorldOf(id) return math.ceil(id / 20) end
function Config.RarityOf(id) return Islands.Rarity[(id - 1) % 20 + 1] end
function Config.IslandName(id, uk)
	local row = Islands.Worlds[Config.WorldOf(id)].rows[(id - 1) % 20 + 1]
	return uk and row[2] or row[1]
end

---------------------------------------------------------------- ЯКОРІ
-- luck = множник удачі, range = множник дальності, pull = сила ланцюга
Config.Anchors = {
	{ en = "Rusty Anchor", key = "rusty", model = 1, cost = 0, luck = 1.0, range = 1.0, a = H"9b5b3c", b = H"6d4230", glow = H"ffb27a" },
	{ en = "Wooden Anchor", key = "wooden", model = 2, cost = 1500, luck = 1.04, range = 1.005, a = H"c98b4f", b = H"7d5230", glow = H"b7ff8a" },
	{ en = "Cactus Anchor", key = "cactus", model = 16, cost = 2100, luck = 1.09, range = 1.01, a = H"4fae55", b = H"2f7d3f", glow = H"ff7ac0" },
	{ en = "Bamboo Anchor", key = "bamboo", model = 17, cost = 2900, luck = 1.14, range = 1.015, a = H"8ccf4a", b = H"4f8f2f", glow = H"8ccf4a" },
	{ en = "Brick Anchor", key = "bricks", model = 37, cost = 4000, luck = 1.19, range = 1.02, a = H"ff4a4a", b = H"ffd84a", glow = H"ff4a4a" },
	{ en = "Pizza Anchor", key = "pizza", model = 21, cost = 5600, luck = 1.24, range = 1.025, a = H"ffb84a", b = H"e8453a", glow = H"ffb84a" },
	{ en = "Banana Anchor", key = "banana", model = 48, cost = 7800, luck = 1.3, range = 1.03, a = H"ffe14a", b = H"7a5a2a", glow = H"ffe14a" },
	{ en = "Sheriff Anchor", key = "cowboy", model = 36, cost = 11000, luck = 1.36, range = 1.035, a = H"a8663a", b = H"ffd84a", glow = H"ffd84a" },
	{ en = "Watermelon Anchor", key = "melon", model = 47, cost = 15000, luck = 1.42, range = 1.04, a = H"ff4a5a", b = H"2f9a4a", glow = H"ff4a5a" },
	{ en = "Pumpkin Anchor", key = "pumpkin", model = 19, cost = 21000, luck = 1.48, range = 1.045, a = H"ff8a24", b = H"4a7a3a", glow = H"ff8a24" },
	{ en = "Iron Anchor", key = "iron", model = 3, cost = 29000, luck = 1.55, range = 1.051, a = H"c9d3de", b = H"6e7a89", glow = H"ffffff" },
	{ en = "Honey Anchor", key = "honey", model = 18, cost = 41000, luck = 1.62, range = 1.056, a = H"ffb52a", b = H"d97f14", glow = H"ffb52a" },
	{ en = "Football Anchor", key = "soccer", model = 23, cost = 56000, luck = 1.69, range = 1.061, a = H"ffffff", b = H"22242e", glow = H"4ad06a" },
	{ en = "Slam Dunk Anchor", key = "basket", model = 24, cost = 78000, luck = 1.76, range = 1.066, a = H"ff8a3a", b = H"2a2024", glow = H"ff8a3a" },
	{ en = "Frog Anchor", key = "frog", model = 54, cost = 110000, luck = 1.84, range = 1.071, a = H"5fd05a", b = H"2f8a4a", glow = H"ffe14a" },
	{ en = "Crab Anchor", key = "crab", model = 56, cost = 150000, luck = 1.92, range = 1.076, a = H"ff5a3a", b = H"ffc0a0", glow = H"ff5a3a" },
	{ en = "Mushroom Anchor", key = "shroom", model = 50, cost = 210000, luck = 2.01, range = 1.081, a = H"ff4a4a", b = H"fff4e0", glow = H"ff4a4a" },
	{ en = "Donut Anchor", key = "donut", model = 43, cost = 290000, luck = 2.1, range = 1.086, a = H"ff7fc0", b = H"fff2f8", glow = H"ffe14a" },
	{ en = "Bone Anchor", key = "bone4", model = 4, cost = 410000, luck = 2.19, range = 1.091, a = H"fff4da", b = H"c9b48a", glow = H"ffe6a8" },
	{ en = "Burger Anchor", key = "burger", model = 44, cost = 570000, luck = 2.29, range = 1.096, a = H"f0a850", b = H"7ac84a", glow = H"ff5a3a" },
	{ en = "Sushi Anchor", key = "sushi", model = 45, cost = 790000, luck = 2.39, range = 1.101, a = H"ff8a6a", b = H"ffd84a", glow = H"ffd84a" },
	{ en = "Ice Cream Anchor", key = "icecream", model = 46, cost = 1.1e06, luck = 2.5, range = 1.106, a = H"ffb0d8", b = H"a8f0ff", glow = H"ff5a7a" },
	{ en = "Strawberry Anchor", key = "berry", model = 49, cost = 1.5e06, luck = 2.61, range = 1.111, a = H"ff3a5a", b = H"4fae55", glow = H"ff3a5a" },
	{ en = "Kitty Anchor", key = "cat", model = 53, cost = 2.1e06, luck = 2.73, range = 1.116, a = H"ffb060", b = H"ff8ab0", glow = H"ffb060" },
	{ en = "Queen Bee Anchor", key = "hive", model = 52, cost = 2.9e06, luck = 2.85, range = 1.121, a = H"ffd23a", b = H"3a2a1a", glow = H"ffd23a" },
	{ en = "Lucky Dice Anchor", key = "dice", model = 60, cost = 4.1e06, luck = 2.98, range = 1.126, a = H"ffffff", b = H"e8304a", glow = H"e8304a" },
	{ en = "Coral Trident", key = "coral", model = 5, cost = 5.7e06, luck = 3.11, range = 1.131, a = H"ff6f91", b = H"2ee6e6", glow = H"6ff7ff" },
	{ en = "Shark Anchor", key = "shark", model = 20, cost = 7.9e06, luck = 3.25, range = 1.136, a = H"7f9fb8", b = H"dfeaf2", glow = H"ff5a5a" },
	{ en = "Deep Sea Anchor", key = "diver", model = 58, cost = 1.1e07, luck = 3.39, range = 1.141, a = H"4a6a8a", b = H"ffcf4a", glow = H"ffcf4a" },
	{ en = "Pearl Anchor", key = "pearl", model = 57, cost = 1.5e07, luck = 3.54, range = 1.146, a = H"ffd0e4", b = H"b8a0ff", glow = H"b8a0ff" },
	{ en = "Octopus Anchor", key = "octopus", model = 55, cost = 2.1e07, luck = 3.7, range = 1.152, a = H"c05aff", b = H"ffb0e8", glow = H"c05aff" },
	{ en = "Music Anchor", key = "music", model = 22, cost = 3e07, luck = 3.86, range = 1.157, a = H"a45cff", b = H"ffd84a", glow = H"ffd84a" },
	{ en = "Retro TV Anchor", key = "retro", model = 42, cost = 4.1e07, luck = 4.04, range = 1.162, a = H"ff8a5a", b = H"6af0ff", glow = H"ff8a5a" },
	{ en = "Frost Anchor", key = "frost", model = 6, cost = 5.7e07, luck = 4.22, range = 1.167, a = H"9beeff", b = H"3b7dff", glow = H"c9f6ff" },
	{ en = "Knight Anchor", key = "knight", model = 26, cost = 7.9e07, luck = 4.41, range = 1.172, a = H"c9d3de", b = H"4a6ad0", glow = H"e8453a" },
	{ en = "Viking Anchor", key = "viking", model = 29, cost = 1.1e08, luck = 4.6, range = 1.177, a = H"b0683a", b = H"c9d3de", glow = H"ffd84a" },
	{ en = "Ninja Anchor", key = "ninja", model = 28, cost = 1.5e08, luck = 4.81, range = 1.182, a = H"3a3f56", b = H"c9d3de", glow = H"ff4a5a" },
	{ en = "Samurai Anchor", key = "samurai", model = 27, cost = 2.1e08, luck = 5.02, range = 1.187, a = H"c8322b", b = H"ffcf4a", glow = H"ffcf4a" },
	{ en = "Blossom Anchor", key = "blossom", model = 7, cost = 3e08, luck = 5.24, range = 1.192, a = H"ff9fcf", b = H"b5386f", glow = H"ffd0e8" },
	{ en = "Butterfly Anchor", key = "butterfly", model = 51, cost = 4.1e08, luck = 5.48, range = 1.197, a = H"ff8a3a", b = H"5ac8ff", glow = H"ff8a3a" },
	{ en = "Clown Anchor", key = "clown", model = 35, cost = 5.7e08, luck = 5.72, range = 1.202, a = H"ff4a7a", b = H"4ad0ff", glow = H"ff4a7a" },
	{ en = "Gamer Anchor", key = "gamer", model = 40, cost = 8e08, luck = 5.98, range = 1.207, a = H"3f4668", b = H"ff5ab0", glow = H"4affd0" },
	{ en = "Pixel Anchor", key = "pixel", model = 39, cost = 1.1e09, luck = 6.24, range = 1.212, a = H"4ad06a", b = H"2a7a3a", glow = H"ffe14a" },
	{ en = "Puzzle Cube Anchor", key = "rubik", model = 38, cost = 1.5e09, luck = 6.52, range = 1.217, a = H"ff5a4a", b = H"ffffff", glow = H"ff9a3a" },
	{ en = "Magma Anchor", key = "magma", model = 8, cost = 2.1e09, luck = 6.81, range = 1.222, a = H"ff5a1f", b = H"2b1a1c", glow = H"ff9a2e" },
	{ en = "Ace Anchor", key = "cards", model = 62, cost = 3e09, luck = 7.12, range = 1.227, a = H"22242e", b = H"e8304a", glow = H"e8304a" },
	{ en = "Chess King Anchor", key = "chess", model = 61, cost = 4.1e09, luck = 7.43, range = 1.232, a = H"f4ead8", b = H"3a3440", glow = H"d8b46a" },
	{ en = "Treasure Anchor", key = "treasure", model = 59, cost = 5.8e09, luck = 7.77, range = 1.237, a = H"a8663a", b = H"ffd23a", glow = H"ffd23a" },
	{ en = "Pharaoh Anchor", key = "pharaoh", model = 30, cost = 8e09, luck = 8.11, range = 1.242, a = H"ffcf4a", b = H"2f6fd0", glow = H"ffcf4a" },
	{ en = "Candy Anchor", key = "candy9", model = 9, cost = 1.1e10, luck = 8.47, range = 1.247, a = H"ff5fb0", b = H"ffffff", glow = H"8ff3ff" },
	{ en = "Disco Anchor", key = "disco", model = 41, cost = 1.5e10, luck = 8.85, range = 1.253, a = H"c8d0ff", b = H"ff5af0", glow = H"ff5af0" },
	{ en = "Robot Anchor", key = "robot", model = 25, cost = 2.2e10, luck = 9.25, range = 1.258, a = H"b8c4d4", b = H"3ad6ff", glow = H"3ad6ff" },
	{ en = "Witch Anchor", key = "witch", model = 33, cost = 3e10, luck = 9.66, range = 1.263, a = H"6a3a8e", b = H"8aff4a", glow = H"ff9a2a" },
	{ en = "Zombie Anchor", key = "zombie", model = 34, cost = 4.2e10, luck = 10.1, range = 1.268, a = H"7fae5a", b = H"5a4a68", glow = H"d8ff9a" },
	{ en = "Vampire Anchor", key = "vampire", model = 32, cost = 5.8e10, luck = 10.5, range = 1.273, a = H"5a1f3a", b = H"ff3a4a", glow = H"ff3a4a" },
	{ en = "Phantom Anchor", key = "phantom", model = 10, cost = 8.1e10, luck = 11.0, range = 1.278, a = H"7dff8a", b = H"3a2360", glow = H"a45cff" },
	{ en = "Wizard Anchor", key = "wizard", model = 31, cost = 1.1e11, luck = 11.5, range = 1.283, a = H"5a4ad6", b = H"ffe14a", glow = H"ffe14a" },
	{ en = "Hourglass Anchor", key = "hourglass", model = 63, cost = 1.6e11, luck = 12.0, range = 1.288, a = H"e8b84a", b = H"ffe0a0", glow = H"5affdc" },
	{ en = "Rocket Anchor", key = "rocket", model = 64, cost = 2.2e11, luck = 12.5, range = 1.293, a = H"ff4a4a", b = H"c9d3de", glow = H"ffb02a" },
	{ en = "UFO Anchor", key = "ufo", model = 65, cost = 3e11, luck = 13.1, range = 1.298, a = H"a8b4c8", b = H"8aff4a", glow = H"8aff4a" },
	{ en = "Moon Anchor", key = "moon", model = 68, cost = 4.2e11, luck = 13.7, range = 1.303, a = H"fff0b8", b = H"8a8ad8", glow = H"fff0b8" },
	{ en = "Saturn Anchor", key = "saturn", model = 66, cost = 5.8e11, luck = 14.3, range = 1.308, a = H"ffb86b", b = H"ff6bea", glow = H"8a5cff" },
	{ en = "Meteor Anchor", key = "meteor", model = 67, cost = 8.1e11, luck = 14.9, range = 1.313, a = H"5a4a58", b = H"ff7a24", glow = H"ff7a24" },
	{ en = "Neon Anchor", key = "neon", model = 11, cost = 1.1e12, luck = 15.6, range = 1.318, a = H"20e5ff", b = H"1a1c33", glow = H"ff2fd0" },
	{ en = "Storm Anchor", key = "storm", model = 70, cost = 1.6e12, luck = 16.3, range = 1.323, a = H"5a6a9a", b = H"ffe14a", glow = H"ffe14a" },
	{ en = "Tornado Anchor", key = "tornado", model = 71, cost = 2.2e12, luck = 17.0, range = 1.328, a = H"b8d0e0", b = H"6a8aa8", glow = H"6a8aa8" },
	{ en = "Rainbow Anchor", key = "rainbow", model = 72, cost = 3e12, luck = 17.8, range = 1.333, a = H"ff6ab0", b = H"6ae0ff", glow = H"ffe14a" },
	{ en = "Sun Anchor", key = "sun", model = 69, cost = 4.2e12, luck = 18.6, range = 1.338, a = H"ffc62a", b = H"ff7a1a", glow = H"ff7a1a" },
	{ en = "Aurora Anchor", key = "aurora", model = 73, cost = 5.8e12, luck = 19.4, range = 1.343, a = H"5affb0", b = H"7a5aff", glow = H"5affb0" },
	{ en = "Clockwork Anchor", key = "clockwork", model = 12, cost = 8.1e12, luck = 20.3, range = 1.348, a = H"ffcf5c", b = H"8a5a2c", glow = H"43c7b0" },
	{ en = "Ruby Anchor", key = "ruby", model = 74, cost = 1.1e13, luck = 21.2, range = 1.354, a = H"ff2a4a", b = H"ff8a9a", glow = H"ff2a4a" },
	{ en = "Sapphire Anchor", key = "sapphire", model = 76, cost = 1.6e13, luck = 22.1, range = 1.359, a = H"2a6aff", b = H"9ac8ff", glow = H"2a6aff" },
	{ en = "Emerald Anchor", key = "emerald", model = 75, cost = 2.2e13, luck = 23.1, range = 1.364, a = H"1fc86a", b = H"9affb8", glow = H"ffd84a" },
	{ en = "Amethyst Anchor", key = "amethyst", model = 77, cost = 3e13, luck = 24.1, range = 1.369, a = H"9a4aff", b = H"d8a8ff", glow = H"9a4aff" },
	{ en = "Gold Anchor", key = "gold", model = 79, cost = 4.2e13, luck = 25.2, range = 1.374, a = H"ffc82a", b = H"fff0a0", glow = H"ffc82a" },
	{ en = "Obsidian Anchor", key = "obsidian", model = 80, cost = 5.9e13, luck = 26.3, range = 1.379, a = H"2a1f3a", b = H"a03aff", glow = H"a03aff" },
	{ en = "Radioactive Anchor", key = "radio", model = 82, cost = 8.2e13, luck = 27.5, range = 1.384, a = H"ffe12a", b = H"2a2a22", glow = H"ffe12a" },
	{ en = "Plasma Anchor", key = "plasma", model = 81, cost = 1.1e14, luck = 28.7, range = 1.389, a = H"6a3aff", b = H"ff6af0", glow = H"6a3aff" },
	{ en = "Laser Anchor", key = "laser", model = 83, cost = 1.6e14, luck = 30.0, range = 1.394, a = H"2a2f4a", b = H"ff2a4a", glow = H"ff2a4a" },
	{ en = "Hologram Anchor", key = "hologram", model = 84, cost = 2.2e14, luck = 31.4, range = 1.399, a = H"3ae0ff", b = H"b0f8ff", glow = H"3ae0ff" },
	{ en = "Diamond Anchor", key = "diamond", model = 78, cost = 3.1e14, luck = 32.7, range = 1.404, a = H"bff4ff", b = H"ffffff", glow = H"7ae0ff" },
	{ en = "Angel Anchor", key = "angel", model = 13, cost = 4.2e14, luck = 34.2, range = 1.409, a = H"ffffff", b = H"ffd24a", glow = H"fff3b0" },
	{ en = "Cyber Dragon Anchor", key = "cyber", model = 85, cost = 5.9e14, luck = 35.7, range = 1.414, a = H"2a2f4a", b = H"2affd0", glow = H"2affd0" },
	{ en = "Unicorn Anchor", key = "unicorn", model = 87, cost = 8.2e14, luck = 37.3, range = 1.419, a = H"ffffff", b = H"ffb0e0", glow = H"a8e0ff" },
	{ en = "Phoenix Anchor", key = "phoenix", model = 86, cost = 1.1e15, luck = 39.0, range = 1.424, a = H"ff5a1f", b = H"ffc62a", glow = H"ff5a1f" },
	{ en = "Dragon Anchor", key = "dragon", model = 88, cost = 1.6e15, luck = 40.7, range = 1.429, a = H"3fae5a", b = H"ffcf4a", glow = H"ff5a2a" },
	{ en = "Kraken Anchor", key = "kraken", model = 89, cost = 2.2e15, luck = 42.5, range = 1.434, a = H"1f8a8a", b = H"7affd8", glow = H"ffe14a" },
	{ en = "Reaper Anchor", key = "reaper", model = 90, cost = 3.1e15, luck = 44.4, range = 1.439, a = H"3a3448", b = H"8affc0", glow = H"8affc0" },
	{ en = "Demon Anchor", key = "demon", model = 91, cost = 4.3e15, luck = 46.4, range = 1.444, a = H"8a1f2a", b = H"ff8a24", glow = H"ff8a24" },
	{ en = "Valkyrie Anchor", key = "valkyrie", model = 92, cost = 5.9e15, luck = 48.5, range = 1.449, a = H"f4f8ff", b = H"ffd24a", glow = H"ffd24a" },
	{ en = "Thunder Hammer Anchor", key = "thor", model = 95, cost = 8.2e15, luck = 50.7, range = 1.455, a = H"8a94a8", b = H"ffcf4a", glow = H"ffcf4a" },
	{ en = "Poseidon Anchor", key = "poseidon", model = 94, cost = 1.1e16, luck = 52.9, range = 1.46, a = H"2aa8d8", b = H"ffcf4a", glow = H"ffcf4a" },
	{ en = "Zeus Anchor", key = "zeus", model = 93, cost = 1.6e16, luck = 55.3, range = 1.465, a = H"ffd84a", b = H"ffffff", glow = H"ffd84a" },
	{ en = "Galaxy Anchor", key = "galaxy", model = 14, cost = 2.2e16, luck = 57.7, range = 1.47, a = H"8a5cff", b = H"1b1147", glow = H"5cf2ff" },
	{ en = "Anchor of Time", key = "time", model = 96, cost = 3.1e16, luck = 60.3, range = 1.475, a = H"ffcf5c", b = H"5affdc", glow = H"5affdc" },
	{ en = "Black Hole Anchor", key = "blackhole", model = 97, cost = 4.3e16, luck = 63.0, range = 1.48, a = H"ff8a3a", b = H"b04aff", glow = H"ff8a3a" },
	{ en = "Supernova Anchor", key = "supernova", model = 98, cost = 6e16, luck = 65.8, range = 1.485, a = H"ffb02a", b = H"ff4ad0", glow = H"ffb02a" },
	{ en = "Cosmic Anchor", key = "cosmic", model = 100, cost = 8.3e16, luck = 68.7, range = 1.49, a = H"2a1f6a", b = H"5cf2ff", glow = H"5cf2ff" },
	{ en = "Void King Anchor", key = "voidking", model = 99, cost = 1.2e17, luck = 71.8, range = 1.495, a = H"3a1f6a", b = H"c25aff", glow = H"ff4aa0" },
	{ en = "Anchor of Eternity", key = "eternity", model = 15, cost = 1.6e17, luck = 75.0, range = 1.5, a = H"ffe96b", b = H"ff5cf4", glow = H"ffffff" },
}
for _, a in ipairs(Config.Anchors) do a.uk = a.en end

---------------------------------------------------------------- ПРОКАЧКА
Config.Upgrades = {
	strength = { max = 135, base = 60,  grow = 1.42,  en = "Strength", uk = "Сила кидка",     den = "Throw farther",        duk = "Якір летить далі",          color = H"ff7a3c", icon = "💪" },
	luck     = { max = 60,  base = 200, grow = 1.85,  en = "Luck",     uk = "Удача",          den = "Rarer islands",        duk = "Рідкісніші острови",        color = H"57e36a", icon = "🍀" },
	chain    = { max = 40,  base = 150, grow = 2,   en = "Focus",    uk = "Влучність",      den = "Bigger green zone, more hits", duk = "Більша зелена зона", color = H"5fb4ff", icon = "🎯" },
	winch    = { max = 20,  base = 250, grow = 2.6,   en = "Winch",    uk = "Швидка лебідка", den = "The anchor flies faster", duk = "Кидки проходять швидше",    color = H"ffd24a", icon = "⚙️" },
}
Config.UpgradeOrder = { "strength", "luck", "chain", "winch" }

function Config.UpgradeCost(kind, level)
	local u = Config.Upgrades[kind]
	return math.floor(u.base * u.grow ^ level)
end
function Config.SlotCost(slots) return math.floor(1200 * 12 ^ (slots - Config.StartSlots)) end
function Config.RebirthCost(n) return 4e6 * 90 ^ n end
function Config.RebirthCash(n) return 1 + 0.5 * n end
function Config.RebirthLuck(n) return 1 + 0.25 * n end

---------------------------------------------------------------- ФОРМУЛИ
function Config.MaxDistance() return Config.ZoneLength * #Config.Zones - 20 end
-- Рідкісні кидки: шанс 1 до odds, множник удачі, своя велика сцена
Config.Specials = {
	{ key = "golden",  en = "GOLDEN THROW",  odds = 12,   luck = 2,   level = 1, color = H"ffd024" },
	{ key = "thunder", en = "THUNDER THROW", odds = 45,   luck = 5,   level = 2, color = H"7fb4ff" },
	{ key = "meteor",  en = "METEOR THROW",  odds = 180,  luck = 12,  level = 3, color = H"ff5a1f" },
	{ key = "kraken",  en = "KRAKEN THROW",  odds = 900,  luck = 40,  level = 4, color = H"2fe6b4" },
	{ key = "galaxy",  en = "GALAXY THROW",  odds = 6000, luck = 200, level = 5, color = H"c25aff" },
	{ key = "dragon",  en = "DRAGON THROW",  odds = 25000,   luck = 500,   level = 6, color = H"ff7a2a" },
	{ key = "armada",  en = "GHOST FLEET THROW", odds = 80000, luck = 1200, level = 7, color = H"5affb8" },
	{ key = "time",    en = "TIME STOP THROW", odds = 250000, luck = 3000,  level = 8, color = H"ffcf5c" },
	{ key = "titan",   en = "TITAN THROW",   odds = 1000000, luck = 10000, level = 9, color = H"8fd0ff" },
	{ key = "bigbang", en = "BIG BANG THROW", odds = 10000000, luck = 100000, level = 10, color = H"ff5af0" },
}
function Config.Orbs(distance) return math.clamp(math.floor(distance / 260) + 2, 3, 14) end -- зелені листочки удачі в польоті (+5% кожен)
function Config.Rounds(focus) return 3 + math.min(4, math.floor(focus / 10)) end       -- скільки ударів у кільці
function Config.Green(focus) return 0.17 + 0.0035 * focus end                          -- розмір зеленої зони (частка кола)
function Config.HitLuck(hits, perfect) return 1 + 0.1 * hits + 0.1 * perfect end
function Config.Range(strength, anchorIndex)
	return (250 + 34 * strength) * Config.Anchors[anchorIndex].range
end
function Config.ThrowDistance(strength, anchorIndex, quality)
	return math.min(Config.Range(strength, anchorIndex) * (0.55 + 0.45 * math.clamp(quality, 0, 1)), Config.MaxDistance())
end
function Config.ZoneAt(distance)
	return math.clamp(math.floor(distance / Config.ZoneLength) + 1, 1, #Config.Zones)
end
function Config.WinchSpeed(level) return 1 + 0.045 * level end

-- "Особиста" удача: прокачка, якір, переродження, зони з повною колекцією
function Config.BaseLuck(data)
	return (1 + 0.1 * data.up.luck) * Config.Anchors[data.anchor].luck * Config.RebirthLuck(data.rebirths) * (1 + 0.05 * (data.setCount or 0))
end
-- Вага рідкості r при удачі L
function Config.RarityWeight(r, L)
	return Config.Rarities[r].weight * (1 + 0.38 * math.log(math.max(L, 1))) ^ (r - 1)
end
-- «1 IN ...»: справжній шанс такого острова без удачі (рідкість, мутація, множник)
function Config.Odds(id, x, m)
	local r, same, total = Config.RarityOf(id), 0, 0
	for _, q in ipairs(Islands.Rarity) do if q == r then same += 1 end end
	for _, q in ipairs(Config.Rarities) do total += q.weight end
	local chance = Config.Rarities[r].weight / total / same * math.max(m or 1, 1) ^ (-1 / 0.52)
	if x and Config.Mutations[x] then chance *= Config.Mutations[x].chance end
	return math.floor(1 / chance + 0.5)
end
function Config.Income(item)
	local v = Config.Zones[Config.WorldOf(item.id)].income * Config.Rarities[Config.RarityOf(item.id)].income * (0.9 + 0.02 * ((item.id - 1) % 20)) * item.m
	if item.x and Config.Mutations[item.x] then v *= Config.Mutations[item.x].income end
	return v * 4 ^ (item.s - 1)
end
function Config.SellPrice(item) return math.floor(Config.Income(item) * 45) end

---------------------------------------------------------------- БАЗА (розстановка лежить у Harbor)
Config.ComboBonus = 0.2 -- +20% за кожного сусіда з того ж світу
function Config.PlotOrigin(index)
	local n = math.ceil((index - 1) / 2)
	return Vector3.new((index % 2 == 0 and 1 or -1) * n * Config.PlotSpacing, 1500, 0) -- високо в небі, щоб Roblox не видаляв хмари й небо під гаванню
end

---------------------------------------------------------------- ЗАВДАННЯ
Config.Quests = {
	{ kind = "throw",   goal = 8,  minutes = 4, en = "Throw the anchor %d times", uk = "Кинь якір %d разів" },
	{ kind = "hit",     goal = 25, minutes = 5, en = "Hit the green zone %d times", uk = "Влуч у зелене %d разів" },
	{ kind = "perfect", goal = 6,  minutes = 6, en = "Land %d PERFECT hits",      uk = "Зроби %d ударів PERFECT" },
	{ kind = "rare",    goal = 3,  minutes = 6, en = "Pull %d Rare+ islands",     uk = "Витягни %d рідкісних (або кращих)" },
	{ kind = "clover",  goal = 30, minutes = 5, en = "Catch %d lucky clovers",    uk = "Злови %d листочків удачі" },
	{ kind = "special", goal = 1,  minutes = 8, en = "Get %d SPECIAL throw",       uk = "Отримай %d рідкісний кидок" },
	{ kind = "merge",   goal = 2,  minutes = 8, en = "Merge islands %d times",    uk = "Злий острови %d рази" },
	{ kind = "new",     goal = 5,  minutes = 6, en = "Discover %d new islands",   uk = "Відкрий %d нових островів" },
	{ kind = "mutant",  goal = 1,  minutes = 8, en = "Pull %d mutated island",    uk = "Витягни %d острів з мутацією" },
	{ kind = "upgrade", goal = 10, minutes = 4, en = "Buy %d upgrades",           uk = "Купи %d покращень" },
}
Config.Daily = { 5, 8, 12, 18, 25, 35, 60 } -- хвилини доходу за кожен день поспіль

---------------------------------------------------------------- ФОРМАТ ЧИСЕЛ
local suffix = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }
function Config.Short(n)
	n = n or 0
	if n < 1000 then
		return (n < 100 and n % 1 > 0.049) and string.format("%.1f", n) or tostring(math.floor(n))
	end
	local i = math.min(math.floor(math.log10(n) / 3 + 1e-9), #suffix - 1)
	local v = n / 1000 ^ i
	return string.format(v >= 100 and "%.0f" or v >= 10 and "%.1f" or "%.2f", v) .. suffix[i + 1]
end

return Config
