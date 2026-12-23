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

---------------------------------------------------------------- ЗВУКИ (вбудовані в Roblox)
local S = "rbxasset://sounds/"
Config.Sounds = {
	click   = S .. "clickfast.wav",
	coin    = S .. "electronicpingshort.wav",
	throw   = S .. "Rocket whoosh 01.wav",
	swing   = S .. "swoosh.wav",
	impact  = S .. "impact_explosion_03.mp3",
	crack   = S .. "collide.wav",
	splash  = S .. "impact_water.mp3",
	chain   = S .. "unsheath.wav",
	tap     = S .. "snap.mp3",
	win     = S .. "victory.wav",
	fail    = S .. "Kerplunk.wav",
	ping    = S .. "electronicpingshort.wav",
	page    = S .. "pageturn.wav",
	thunder = S .. "impact_explosion_03.mp3",
}

---------------------------------------------------------------- РІДКІСТЬ
Config.Rarities = {
	{ en = "Common",    uk = "Звичайний",   color = H"b9c6d3", weight = 50,    income = 1 },
	{ en = "Uncommon",  uk = "Незвичайний", color = H"5fe36a", weight = 26,    income = 2.2 },
	{ en = "Rare",      uk = "Рідкісний",   color = H"3fa9ff", weight = 13,    income = 5 },
	{ en = "Epic",      uk = "Епічний",     color = H"b45cff", weight = 7,     income = 12 },
	{ en = "Legendary", uk = "Легендарний", color = H"ffb52e", weight = 2.6,   income = 30 },
	{ en = "Mythic",    uk = "Міфічний",    color = H"ff4d6d", weight = 0.7,   income = 85 },
	{ en = "Divine",    uk = "Божественний",color = H"ffe96b", weight = 0.12,  income = 260 },
	{ en = "Secret",    uk = "Секретний",   color = H"ff5cf4", weight = 0.012, income = 1200 },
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
-- style = форма, luck = множник удачі, range = множник дальності, pull = сила ланцюга
Config.Anchors = {
	{ en = "Rusty Anchor", uk = "Іржавий якір",      cost = 0,      luck = 1,    range = 1,    pull = 1,   a = H"9b5b3c", b = H"6d4230", glow = H"ffb27a" },
	{ en = "Wooden Anchor", uk = "Дерев'яний якір",  cost = 400,    luck = 1.25, range = 1.03, pull = 1.1, a = H"c98b4f", b = H"7d5230", glow = H"b7ff8a" },
	{ en = "Iron Anchor", uk = "Залізний якір",      cost = 4e3,    luck = 1.6,  range = 1.06, pull = 1.25, a = H"c9d3de", b = H"6e7a89", glow = H"ffffff" },
	{ en = "Bone Anchor", uk = "Кістяний якір",      cost = 3e4,    luck = 2,    range = 1.09, pull = 1.4, a = H"fff4da", b = H"c9b48a", glow = H"ffe6a8" },
	{ en = "Coral Trident", uk = "Кораловий тризуб", cost = 2.2e5,  luck = 2.6,  range = 1.12, pull = 1.6, a = H"ff6f91", b = H"2ee6e6", glow = H"6ff7ff" },
	{ en = "Frost Anchor", uk = "Крижаний якір",     cost = 1.6e6,  luck = 3.4,  range = 1.15, pull = 1.8, a = H"9beeff", b = H"3b7dff", glow = H"c9f6ff" },
	{ en = "Blossom Anchor", uk = "Якір сакури",     cost = 1.1e7,  luck = 4.5,  range = 1.18, pull = 2.1, a = H"ff9fcf", b = H"b5386f", glow = H"ffd0e8" },
	{ en = "Magma Anchor", uk = "Лавовий якір",      cost = 8e7,    luck = 6,    range = 1.21, pull = 2.5, a = H"ff5a1f", b = H"2b1a1c", glow = H"ff9a2e" },
	{ en = "Candy Anchor", uk = "Цукерковий якір",   cost = 6e8,    luck = 8,    range = 1.24, pull = 2.9, a = H"ff5fb0", b = H"ffffff", glow = H"8ff3ff" },
	{ en = "Phantom Anchor", uk = "Якір-привид",     cost = 4.5e9,  luck = 11,   range = 1.27, pull = 3.4, a = H"7dff8a", b = H"3a2360", glow = H"a45cff" },
	{ en = "Neon Anchor", uk = "Неоновий якір",      cost = 3.5e10, luck = 15,   range = 1.3,  pull = 4,   a = H"20e5ff", b = H"1a1c33", glow = H"ff2fd0" },
	{ en = "Clockwork Anchor", uk = "Механічний якір", cost = 2.6e11, luck = 21, range = 1.33, pull = 4.8, a = H"ffcf5c", b = H"8a5a2c", glow = H"43c7b0" },
	{ en = "Angel Anchor", uk = "Янгольський якір",  cost = 2e12,   luck = 30,   range = 1.37, pull = 5.8, a = H"ffffff", b = H"ffd24a", glow = H"fff3b0" },
	{ en = "Galaxy Anchor", uk = "Галактичний якір", cost = 1.6e13, luck = 45,   range = 1.42, pull = 7,   a = H"8a5cff", b = H"1b1147", glow = H"5cf2ff" },
	{ en = "Anchor of Eternity", uk = "Якір вічності", cost = 1.5e14, luck = 75, range = 1.5,  pull = 9,   a = H"ffe96b", b = H"ff5cf4", glow = H"ffffff" },
}

---------------------------------------------------------------- ПРОКАЧКА
Config.Upgrades = {
	strength = { max = 135, base = 20,  grow = 1.235, en = "Strength", uk = "Сила кидка",     den = "Throw farther",        duk = "Якір летить далі",          color = H"ff7a3c", icon = "💪" },
	luck     = { max = 60,  base = 90,  grow = 1.42,  en = "Luck",     uk = "Удача",          den = "Rarer islands",        duk = "Рідкісніші острови",        color = H"57e36a", icon = "🍀" },
	chain    = { max = 40,  base = 60,  grow = 1.55,  en = "Chain",    uk = "Міцність ланцюга", den = "Easier tug-of-war",  duk = "Легше перетягувати",        color = H"5fb4ff", icon = "🔗" },
	winch    = { max = 20,  base = 250, grow = 2.6,   en = "Winch",    uk = "Швидка лебідка", den = "Everything is faster", duk = "Кидки проходять швидше",    color = H"ffd24a", icon = "⚙️" },
}
Config.UpgradeOrder = { "strength", "luck", "chain", "winch" }

function Config.UpgradeCost(kind, level)
	local u = Config.Upgrades[kind]
	return math.floor(u.base * u.grow ^ level)
end
function Config.SlotCost(slots) return math.floor(250 * 9 ^ (slots - Config.StartSlots)) end
function Config.RebirthCost(n) return 5e5 * 40 ^ n end
function Config.RebirthCash(n) return 1 + 0.5 * n end
function Config.RebirthLuck(n) return 1 + 0.25 * n end

---------------------------------------------------------------- ФОРМУЛИ
function Config.MaxDistance() return Config.ZoneLength * #Config.Zones - 20 end
function Config.Rings(distance) return math.clamp(math.floor(distance / 170) + 2, 3, 26) end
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
function Config.Income(item)
	local v = Config.Zones[Config.WorldOf(item.id)].income * Config.Rarities[Config.RarityOf(item.id)].income * (0.9 + 0.02 * ((item.id - 1) % 20)) * item.m
	if item.x and Config.Mutations[item.x] then v *= Config.Mutations[item.x].income end
	return v * 4 ^ (item.s - 1)
end
function Config.SellPrice(item) return math.floor(Config.Income(item) * 45) end

-- Перетягування: наскільки острів сильніший за твій ланцюг
function Config.TugRatio(data, id, zone, hits)
	local need = 1 + (Config.RarityOf(id) - 1) * 0.3 + (zone - 1) * 0.28
	local have = (1 + 0.2 * data.up.chain) * Config.Anchors[data.anchor].pull * (1 + 0.12 * hits)
	return need / have
end

---------------------------------------------------------------- БАЗА (розстановка лежить у Harbor)
Config.ComboBonus = 0.2 -- +20% за кожного сусіда з того ж світу
function Config.PlotOrigin(index)
	local n = math.ceil((index - 1) / 2)
	return Vector3.new((index % 2 == 0 and 1 or -1) * n * Config.PlotSpacing, 0, 0)
end

---------------------------------------------------------------- ЗАВДАННЯ
Config.Quests = {
	{ kind = "throw",   goal = 8,  minutes = 4, en = "Throw the anchor %d times", uk = "Кинь якір %d разів" },
	{ kind = "ring",    goal = 25, minutes = 5, en = "Collect %d sky rings",      uk = "Збери %d небесних кілець" },
	{ kind = "perfect", goal = 6,  minutes = 6, en = "Land %d PERFECT hits",      uk = "Зроби %d ударів PERFECT" },
	{ kind = "rare",    goal = 3,  minutes = 6, en = "Pull %d Rare+ islands",     uk = "Витягни %d рідкісних (або кращих)" },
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
