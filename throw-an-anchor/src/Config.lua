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
	{ en = "Rusty Anchor", uk = "Іржавий якір",      cost = 0,      luck = 1,    range = 1,    pull = 1,   a = H"9b5b3c", b = H"6d4230", glow = H"ffb27a" },
	{ en = "Wooden Anchor", uk = "Дерев'яний якір",  cost = 1.5e3,    luck = 1.25, range = 1.03, pull = 1.1, a = H"c98b4f", b = H"7d5230", glow = H"b7ff8a" },
	{ en = "Iron Anchor", uk = "Залізний якір",      cost = 1.8e4,    luck = 1.6,  range = 1.06, pull = 1.25, a = H"c9d3de", b = H"6e7a89", glow = H"ffffff" },
	{ en = "Bone Anchor", uk = "Кістяний якір",      cost = 2.2e5,    luck = 2,    range = 1.09, pull = 1.4, a = H"fff4da", b = H"c9b48a", glow = H"ffe6a8" },
	{ en = "Coral Trident", uk = "Кораловий тризуб", cost = 2.6e6,  luck = 2.6,  range = 1.12, pull = 1.6, a = H"ff6f91", b = H"2ee6e6", glow = H"6ff7ff" },
	{ en = "Frost Anchor", uk = "Крижаний якір",     cost = 3.1e7,  luck = 3.4,  range = 1.15, pull = 1.8, a = H"9beeff", b = H"3b7dff", glow = H"c9f6ff" },
	{ en = "Blossom Anchor", uk = "Якір сакури",     cost = 3.7e8,  luck = 4.5,  range = 1.18, pull = 2.1, a = H"ff9fcf", b = H"b5386f", glow = H"ffd0e8" },
	{ en = "Magma Anchor", uk = "Лавовий якір",      cost = 4.5e9,    luck = 6,    range = 1.21, pull = 2.5, a = H"ff5a1f", b = H"2b1a1c", glow = H"ff9a2e" },
	{ en = "Candy Anchor", uk = "Цукерковий якір",   cost = 5.4e10,    luck = 8,    range = 1.24, pull = 2.9, a = H"ff5fb0", b = H"ffffff", glow = H"8ff3ff" },
	{ en = "Phantom Anchor", uk = "Якір-привид",     cost = 6.4e11,  luck = 11,   range = 1.27, pull = 3.4, a = H"7dff8a", b = H"3a2360", glow = H"a45cff" },
	{ en = "Neon Anchor", uk = "Неоновий якір",      cost = 7.7e12, luck = 15,   range = 1.3,  pull = 4,   a = H"20e5ff", b = H"1a1c33", glow = H"ff2fd0" },
	{ en = "Clockwork Anchor", uk = "Механічний якір", cost = 9.3e13, luck = 21, range = 1.33, pull = 4.8, a = H"ffcf5c", b = H"8a5a2c", glow = H"43c7b0" },
	{ en = "Angel Anchor", uk = "Янгольський якір",  cost = 1.1e15,   luck = 30,   range = 1.37, pull = 5.8, a = H"ffffff", b = H"ffd24a", glow = H"fff3b0" },
	{ en = "Galaxy Anchor", uk = "Галактичний якір", cost = 1.3e16, luck = 45,   range = 1.42, pull = 7,   a = H"8a5cff", b = H"1b1147", glow = H"5cf2ff" },
	{ en = "Anchor of Eternity", uk = "Якір вічності", cost = 1.6e17, luck = 75, range = 1.5,  pull = 9,   a = H"ffe96b", b = H"ff5cf4", glow = H"ffffff" },
}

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
