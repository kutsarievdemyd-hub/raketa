--!nocheck
-- ╔══════════════════════════════════════════════════════════════╗
-- ║  THROW AN ANCHOR!  •  Config                                  ║
-- ║  ModuleScript → ReplicatedStorage → назва: Config             ║
-- ║  Тут усі числа гри: ціни, зони, острови, шторми, коди.        ║
-- ╚══════════════════════════════════════════════════════════════╝
local Config = {}

local function H(hex) return Color3.fromHex(hex) end

---------------------------------------------------------------- ЗАГАЛЬНЕ
Config.DataKey = "ThrowAnAnchor_v1"   -- зміни назву, щоб обнулити всім прогрес
Config.PlotSpacing = 600              -- відстань між базами гравців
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

---------------------------------------------------------------- 10 СВІТІВ (варіантів) кожного острова
-- adj = прикметник для англійської, sfx = підпис для української
Config.Variants = {
	{ key = "classic", en = "",         uk = "",                color = H"ffffff", weight = 42,  income = 1 },
	{ key = "bloom",   en = "Blooming", uk = "Цвітіння",        color = H"ff9ad5", weight = 17,  income = 1.3 },
	{ key = "autumn",  en = "Autumn",   uk = "Золота осінь",    color = H"ff9a3c", weight = 12,  income = 1.5 },
	{ key = "flood",   en = "Flooded",  uk = "Велика повінь",   color = H"4cc9ff", weight = 9,   income = 1.8 },
	{ key = "lantern", en = "Lantern",  uk = "Ніч ліхтарів",    color = H"ffd36b", weight = 7,   income = 2.2 },
	{ key = "ancient", en = "Ancient",  uk = "Прадавні руїни",  color = H"8fbf7a", weight = 5,   income = 2.8 },
	{ key = "crystal", en = "Crystal",  uk = "Кришталь",        color = H"7df0ff", weight = 3.5, income = 3.6 },
	{ key = "sky",     en = "Skyborn",  uk = "Захмар'я",        color = H"e8f4ff", weight = 2.4, income = 4.8 },
	{ key = "lava",    en = "Infernal", uk = "Серце лави",      color = H"ff5a2b", weight = 1.4, income = 6.5 },
	{ key = "royal",   en = "Royal",    uk = "Королівська корона", color = H"ffd700", weight = 0.7, income = 10 },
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
	{ key = "thunder", mut = "thunder", boost = 18, luck = 1.5, special = 1, color = H"b88cff",
		en = "THUNDERSTORM", uk = "ГРОЗОВИЙ ШТОРМ", den = "Thunder islands are rising!", duk = "Підіймаються грозові острови!" },
	{ key = "blizzard", mut = "frozen", boost = 12, luck = 1.5, special = 2, color = H"9be8ff",
		en = "GREAT BLIZZARD", uk = "ВЕЛИКА ХУРТОВИНА", den = "Frozen islands are rising!", duk = "Підіймаються крижані острови!" },
	{ key = "gold", mut = "golden", boost = 11, luck = 1.75, special = 3, color = H"ffd024",
		en = "GOLDEN HOUR", uk = "ЗОЛОТА ГОДИНА", den = "It is raining gold!", duk = "Золотий дощ! Острови стають золотими!" },
	{ key = "aurora", mut = "rainbow", boost = 22, luck = 2, special = 4, color = H"7dffb8",
		en = "AURORA NIGHT", uk = "НІЧ СЯЙВА", den = "Rainbow islands are rising!", duk = "Підіймаються веселкові острови!" },
	{ key = "meteor", mut = "galaxy", boost = 35, luck = 2, special = nil, color = H"8a5cff",
		en = "METEOR SHOWER", uk = "МЕТЕОРНИЙ ДОЩ", den = "Galaxy islands are falling!", duk = "Космічні острови вже близько!" },
	{ key = "blood", mut = "burning", boost = 18, luck = 1.75, special = nil, color = H"ff3b30",
		en = "BLOOD MOON", uk = "КРИВАВИЙ МІСЯЦЬ", den = "The clouds are on fire!", duk = "Хмари палають!" },
}

---------------------------------------------------------------- 16 ЗОН
-- top/side/rock/accent/accent2 = кольори острова, cloud/fog/sky/light = небо зони
Config.Zones = {
	{ en = "Sunny Meadows", uk = "Сонячні луки", top = H"6fdc4b", side = H"9a6238", rock = H"8b8f9c", accent = H"ff6b8a", accent2 = H"ffe14d", liquid = H"49c4ff",
		cloud = H"ffffff", fog = H"bfe6ff", light = H"9fb6c9", under = "rock", props = "oak:5,bush:5,flower:14,rock:3,tuft:8" },
	{ en = "Golden Desert", uk = "Золота пустеля", top = H"ffd873", side = H"e0a04a", rock = H"b8743a", accent = H"3fc6b0", accent2 = H"ff7d3c", liquid = H"38d6d0",
		cloud = H"ffe9c4", fog = H"ffd9a0", light = H"c9a982", under = "rock", props = "cactus:6,palm:2,rock:6,bones:2,tuft:5,pot:3" },
	{ en = "Lost Jungle", uk = "Загублені джунглі", top = H"2fae4a", side = H"6b4a2c", rock = H"6c7a62", accent = H"ff4fa0", accent2 = H"ffb52e", liquid = H"35d3a2",
		cloud = H"d6ffdf", fog = H"9fe0b4", light = H"7fa98a", under = "root", props = "palm:6,fern:9,mushroom:4,flower:8,rock:3,torch:2" },
	{ en = "Coral Reef", uk = "Кораловий риф", top = H"ffe3b0", side = H"3aa6b9", rock = H"2b6f8f", accent = H"ff6f91", accent2 = H"b06bff", liquid = H"2ee6e6",
		cloud = H"b8f7ff", fog = H"7fdcf0", light = H"6fa8bb", under = "coral", props = "coral:10,seaweed:8,shell:4,bubble:5,rock:3" },
	{ en = "Frostbound Citadel", uk = "Крижана цитадель", top = H"f2fbff", side = H"8fc7f0", rock = H"5b8fd0", accent = H"58d8ff", accent2 = H"3b6cff", liquid = H"9ff1ff",
		cloud = H"dff4ff", fog = H"a9dcff", light = H"86a6cc", under = "ice", props = "pine:7,icecrystal:6,snowpile:6,rock:3,lamp:2" },
	{ en = "Sakura Gardens", uk = "Сади сакури", top = H"8fdc7a", side = H"7d5a4a", rock = H"7b7f94", accent = H"ff9fcf", accent2 = H"e0413c", liquid = H"6fd6ff",
		cloud = H"ffe3f1", fog = H"ffc9e2", light = H"b795ab", under = "rock", props = "sakura:5,bamboo:4,stonelantern:3,flower:10,rock:4,tuft:5" },
	{ en = "Volcano Hell", uk = "Вулканічне пекло", top = H"4a3b41", side = H"33272d", rock = H"261d24", accent = H"ff5a1f", accent2 = H"ffb02e", liquid = H"ff6a1a",
		cloud = H"6d4a4d", fog = H"8f3f2c", light = H"8a5a4c", under = "lava", props = "basalt:7,firecrystal:6,deadtree:3,rock:6,torch:3" },
	{ en = "Candy World", uk = "Цукерковий світ", top = H"ffb3de", side = H"8a4b32", rock = H"6e3826", accent = H"7be7ff", accent2 = H"fff07a", liquid = H"ff7ac4",
		cloud = H"ffd6f3", fog = H"ffbdea", light = H"bd8fb3", under = "candy", props = "lollipop:6,candycane:5,gumdrop:9,cupcake:3,icecone:2" },
	{ en = "Haunted Lands", uk = "Примарні землі", top = H"4d5b46", side = H"3b3040", rock = H"4a4357", accent = H"a45cff", accent2 = H"7dff5c", liquid = H"6dff6a",
		cloud = H"6b5b8c", fog = H"4a3a6b", light = H"6a5a8a", under = "root", props = "deadtree:5,grave:6,pumpkin:5,mushroom:4,lamp:3,bones:2" },
	{ en = "Neon City", uk = "Неон-сіті", top = H"2c2f4a", side = H"1c1e33", rock = H"15172a", accent = H"ff2fd0", accent2 = H"20e5ff", liquid = H"20e5ff",
		cloud = H"3a2f73", fog = H"2b1f66", light = H"5b549c", under = "tech", props = "neonpost:6,minitower:6,holo:4,crate:4,neontree:4" },
	{ en = "Clockwork Town", uk = "Механічне місто", top = H"b98a4e", side = H"7a5230", rock = H"5a4334", accent = H"ffcf5c", accent2 = H"43c7b0", liquid = H"6fe0c8",
		cloud = H"f0d9b0", fog = H"d8b581", light = H"a98a63", under = "gear", props = "gear:6,pipe:5,crate:5,lamp:4,barrel:4" },
	{ en = "Edge of the Cosmos", uk = "Край космосу", top = H"6a4fc4", side = H"3a2b7d", rock = H"271c5a", accent = H"5cf2ff", accent2 = H"ff6bea", liquid = H"b26bff",
		cloud = H"3b2a80", fog = H"1b1147", light = H"6757ad", under = "crystal", props = "starcrystal:7,alienplant:6,asteroid:5,mushroom:4,holo:2" },
	{ en = "Dream Toyland", uk = "Країна іграшок", top = H"6fe05a", side = H"ffb52e", rock = H"3fa9ff", accent = H"ff4d5e", accent2 = H"ffd024", liquid = H"6fd6ff",
		cloud = H"fff3d6", fog = H"ffe0b0", light = H"c2b79a", under = "rock", props = "gumdrop:5,crate:4,oak:4,flower:8,candycane:3,mushroom:4" },
	{ en = "Fairy Forest", uk = "Чарівний ліс фей", top = H"4fd69a", side = H"6b5aa8", rock = H"5a4a8f", accent = H"ff7be0", accent2 = H"8affda", liquid = H"7dffe6",
		cloud = H"e3d6ff", fog = H"b8a0f0", light = H"8f82b8", under = "root", props = "mushroom:9,fern:7,flowerbush:5,sakura:4,starcrystal:4,flower:8" },
	{ en = "Mount Olympus", uk = "Гора Олімп", top = H"fff3cf", side = H"f0d48a", rock = H"d9d2c0", accent = H"ffd24a", accent2 = H"4c8dff", liquid = H"8fe6ff",
		cloud = H"ffffff", fog = H"ffe9b8", light = H"cbbd98", under = "rock", props = "broken:6,flowerbush:4,pot:4,oak:4,tuft:6,flower:6" },
	{ en = "The Endless Void", uk = "Безодня", top = H"3a2766", side = H"1f1438", rock = H"140b26", accent = H"ff5cf4", accent2 = H"5cf2ff", liquid = H"c45cff",
		cloud = H"2b1650", fog = H"12082b", light = H"5a4590", under = "crystal", props = "starcrystal:9,asteroid:6,firecrystal:5,alienplant:4,deadtree:3" },
}
for i, z in ipairs(Config.Zones) do
	z.index = i
	z.luck = ({ 1, 3, 8, 20, 50, 125, 320, 800, 2000, 5000, 12500, 32000, 8e4, 2e5, 5e5, 1.25e6 })[i]
	z.income = 4 * 5.5 ^ (i - 1)
end

---------------------------------------------------------------- 132 ТЕМИ ОСТРОВІВ (по рідкості 1..8 у кожній зоні)
-- { англ, укр, форма основи, головна споруда }
local themes = {
	{ { "Old Oak Hill", "Пагорб старого дуба", "round", "giantoak" }, { "Cozy Cottage", "Затишна хатинка", "blob", "cottage" },
		{ "Windmill Hill", "Вітряний пагорб", "terrace", "windmill" }, { "Sunflower Farm", "Соняхова ферма", "voxel", "farm" },
		{ "Rainbow Falls", "Веселковий водоспад", "terrace", "waterfall" }, { "Royal Castle", "Королівський замок", "hex", "castle" },
		{ "Unicorn Glade", "Галявина єдинорога", "petal", "unicorn" }, { "Tree of Life", "Дерево життя", "moat", "worldtree" } },
	{ { "Cactus Canyon", "Каньйон кактусів", "voxel", "giantcactus" }, { "Hidden Oasis", "Прихований оазис", "moat", "oasis" },
		{ "Bone Valley", "Долина кісток", "blob", "ribs" }, { "Sun Temple", "Храм сонця", "hex", "temple" },
		{ "Great Pyramid", "Велика піраміда", "square", "pyramid" }, { "Silent Sphinx", "Мовчазний сфінкс", "square", "sphinx" },
		{ "Genie's Lamp", "Лампа джина", "round", "genielamp" }, { "Eye of the Sun", "Око сонця", "star", "suneye" } },
	{ { "Banana Beach", "Банановий берег", "blob", "bananagrove" }, { "Treehouse Village", "Село на деревах", "round", "treehouse" },
		{ "Lost Ruins", "Загублені руїни", "terrace", "ruins" }, { "Tiki Totem", "Тотем тікі", "hex", "tiki" },
		{ "Jungle Ziggurat", "Зикурат джунглів", "square", "ziggurat" }, { "Hungry Flytrap", "Голодна мухоловка", "petal", "flytrap" },
		{ "T-Rex Kingdom", "Царство тиранозавра", "voxel", "trex" }, { "Golden Idol", "Золотий ідол", "moat", "idol" } },
	{ { "Coral Garden", "Коралові сади", "petal", "coralgarden" }, { "Pearl Lagoon", "Перлинна лагуна", "moat", "pearl" },
		{ "Sunken Galleon", "Затонулий галеон", "blob", "shipwreck" }, { "Old Lighthouse", "Старий маяк", "terrace", "lighthouse" },
		{ "Octopus Bay", "Бухта восьминога", "round", "octopus" }, { "Jellyfish Dream", "Сон медузи", "moat", "jellyfish" },
		{ "Poseidon's Trident", "Тризуб Посейдона", "star", "trident" }, { "Leviathan's Nest", "Гніздо левіафана", "moat", "leviathan" } },
	{ { "Snowy Pines", "Засніжені сосни", "round", "giantpine" }, { "Igloo Camp", "Табір іглу", "blob", "igloo" },
		{ "Mr. Snowman", "Пан Сніговик", "round", "snowman" }, { "Penguin Rink", "Каток пінгвінів", "moat", "penguins" },
		{ "Ice Spires", "Крижані шпилі", "hex", "icespires" }, { "Frozen Castle", "Замерзлий замок", "hex", "icecastle" },
		{ "Last Mammoth", "Останній мамонт", "voxel", "mammoth" }, { "Frost Dragon", "Крижаний дракон", "star", "frostdragon" } },
	{ { "Blossom Tree", "Квітуче дерево", "round", "giantsakura" }, { "Torii Path", "Шлях торій", "terrace", "torii" },
		{ "Tea House", "Чайний дім", "moat", "teahouse" }, { "Panda Grove", "Гай панди", "blob", "panda" },
		{ "Sky Pagoda", "Небесна пагода", "square", "pagoda" }, { "Koi Fountain", "Фонтан коі", "moat", "koi" },
		{ "Nine-Tail Shrine", "Святиня лисиці", "petal", "kitsune" }, { "Moon Gate", "Місячна брама", "round", "moongate" } },
	{ { "Basalt Columns", "Базальтові колони", "hex", "basaltcols" }, { "Lava Lake", "Лавове озеро", "moat", "lavalake" },
		{ "Dwarf Forge", "Кузня гномів", "voxel", "forge" }, { "Demon Skull", "Череп демона", "blob", "skull" },
		{ "Mount Fury", "Гора Лють", "round", "volcano" }, { "Phoenix Perch", "Гніздо фенікса", "star", "phoenix" },
		{ "Fire Dragon", "Вогняний дракон", "voxel", "firedragon" }, { "Heart of Magma", "Серце магми", "moat", "magmacore" } },
	{ { "Lollipop Forest", "Льодяниковий ліс", "round", "lollipops" }, { "Gingerbread House", "Пряниковий будинок", "blob", "gingerbread" },
		{ "Donut Hill", "Пончиковий пагорб", "round", "donut" }, { "Ice Cream Peak", "Морозивна гора", "petal", "icecream" },
		{ "Birthday Cake", "Святковий торт", "terrace", "cake" }, { "Gumball Machine", "Жуйковий автомат", "square", "gumball" },
		{ "Chocolate Fountain", "Шоколадний фонтан", "moat", "chocofountain" }, { "Gummy Bear King", "Король желейних ведмедів", "heart", "gummybear" } },
	{ { "Pumpkin Patch", "Гарбузове поле", "voxel", "bigpumpkin" }, { "Old Graveyard", "Старе кладовище", "blob", "crypt" },
		{ "Cursed Tree", "Прокляте дерево", "round", "spookytree" }, { "Witch's Cauldron", "Відьмин казан", "petal", "cauldron" },
		{ "Haunted Manor", "Маєток привидів", "square", "mansion" }, { "Giant Ghost", "Гігантський привид", "round", "ghost" },
		{ "Spider Queen", "Королева павуків", "star", "spider" }, { "Eye of Darkness", "Око темряви", "moat", "darkeye" } },
	{ { "Hologram Plaza", "Площа голограм", "cog", "billboard" }, { "Retro Arcade", "Ретро-аркада", "square", "arcade" },
		{ "Downtown", "Діловий центр", "square", "skyscrapers" }, { "Ferris Wheel", "Колесо огляду", "round", "ferris" },
		{ "DJ Stage", "Сцена діджея", "hex", "djstage" }, { "Mech Guardian", "Мех-охоронець", "cog", "mech" },
		{ "UFO Landing", "Посадка НЛО", "round", "ufo" }, { "The AI Core", "Ядро ШІ", "moat", "aicore" } },
	{ { "Gear Garden", "Сад шестерень", "cog", "gears" }, { "Steam Train", "Паровоз", "blob", "train" },
		{ "Balloon Port", "Порт повітряних куль", "terrace", "balloon" }, { "Clock Tower", "Годинникова вежа", "square", "clocktower" },
		{ "Star Observatory", "Зоряна обсерваторія", "round", "observatory" }, { "Magic Carousel", "Чарівна карусель", "cog", "carousel" },
		{ "Steam Titan", "Паровий титан", "cog", "titan" }, { "Hourglass of Time", "Пісочний годинник часу", "moat", "hourglass" } },
	{ { "Moon Base", "Місячна база", "round", "moonbase" }, { "Rocket Launch", "Запуск ракети", "hex", "rocket" },
		{ "Signal Station", "Станція сигналів", "terrace", "dish" }, { "Alien Friend", "Друг-інопланетянин", "blob", "alien" },
		{ "Ringed Planet", "Планета з кільцями", "star", "planet" }, { "Stargate", "Зоряна брама", "cog", "stargate" },
		{ "Spiral Galaxy", "Спіральна галактика", "moat", "galaxy" }, { "Black Hole", "Чорна діра", "star", "blackhole" } },
	{ { "Alphabet Blocks", "Кубики-абетка", "square", "toyblocks" }, { "Giant Rubber Duck", "Гігантська качечка", "moat", "rubberduck" },
		{ "Teddy Bear Hill", "Пагорб ведмедика", "blob", "teddy" }, { "Puzzle Cube", "Куб-головоломка", "hex", "rubikcube" },
		{ "Jack-in-the-Box", "Клоун у коробці", "round", "jackbox" }, { "Toy Brick Castle", "Іграшковий замок", "square", "toycastle" },
		{ "Wind-up Robot", "Заводний робот", "cog", "toyrobot" }, { "Magic Snow Globe", "Чарівна снігова куля", "star", "snowglobe" } },
	{ { "Mushroom Village", "Грибне село", "blob", "mushroomhouse" }, { "Fairy Ring", "Коло фей", "petal", "fairyring" },
		{ "Wishing Well", "Колодязь бажань", "round", "enchantedwell" }, { "Butterfly Bloom", "Метелик на квітці", "petal", "butterfly" },
		{ "Fairytale Castle", "Казковий замок", "hex", "fairycastle" }, { "Spirit Deer", "Олень-дух", "terrace", "spiritdeer" },
		{ "Moonflower", "Місячна квітка", "moat", "moonflower" }, { "Fairy Queen", "Королева фей", "heart", "fairyqueen" } },
	{ { "Ancient Amphoras", "Давні амфори", "round", "amphora" }, { "Golden Harp", "Золота арфа", "terrace", "harp" },
		{ "Parthenon", "Парфенон", "square", "parthenon" }, { "Hero Statue", "Статуя героя", "hex", "statue" },
		{ "Winged Pegasus", "Крилатий пегас", "petal", "pegasus" }, { "Zeus's Lightning", "Блискавка Зевса", "star", "zeusbolt" },
		{ "Fallen Titan", "Повалений титан", "voxel", "titanhead" }, { "Gates of Olympus", "Брама Олімпу", "moat", "olympusgate" } },
	{ { "Void Obelisk", "Обеліск безодні", "hex", "voidobelisk" }, { "Mirror of Shadows", "Дзеркало тіней", "blob", "voidmirror" },
		{ "Hand of the Void", "Рука безодні", "round", "voidhand" }, { "Shattered World", "Розколотий світ", "voxel", "voidruins" },
		{ "Watcher's Tower", "Вежа спостерігача", "star", "eyetower" }, { "Void Kraken", "Кракен безодні", "moat", "voidkraken" },
		{ "Void Dragon", "Дракон безодні", "star", "voiddragon" }, { "The Final Core", "Останнє ядро", "cog", "finalcore" } },
}
-- Острови, які можна зловити ТІЛЬКИ під час шторму
local specials = {
	{ "Throne of Storms", "Трон штормів", "star", "throne", 9 }, { "Santa's Village", "Село Санти", "round", "santa", 5 },
	{ "Palace of Midas", "Палац Мідаса", "hex", "goldpalace", 2 }, { "Rainbow Kingdom", "Веселкове королівство", "petal", "rainbowkingdom", 1 },
}

Config.Themes = {}      -- id теми → опис
Config.ThemeList = {}
local function addTheme(id, t, zone, rarity, special)
	local th = { id = id, en = t[1], uk = t[2], shape = t[3], landmark = t[4], zone = zone, look = t[5] or zone, rarity = rarity, special = special, order = #Config.ThemeList + 1 }
	Config.Themes[id] = th
	table.insert(Config.ThemeList, th)
end
for z, list in ipairs(themes) do
	for r, t in ipairs(list) do addTheme("z" .. z .. "r" .. r, t, z, r) end
end
for i, t in ipairs(specials) do addTheme("s" .. i, t, 0, 7, i) end

-- Острів у колекції = тема + світ. Ключ: "z1r3:5"
Config.TotalIslands = #Config.ThemeList * #Config.Variants
function Config.Key(themeId, variant) return themeId .. ":" .. variant end

function Config.IslandName(themeId, variant, uk)
	local t, v = Config.Themes[themeId], Config.Variants[variant]
	if uk then return variant == 1 and t.uk or (t.uk .. " · " .. v.uk) end
	return variant == 1 and t.en or (v.en .. " " .. t.en)
end

---------------------------------------------------------------- ЯКОРІ
-- style = форма, luck = множник удачі, range = множник дальності, pull = сила ланцюга
Config.Anchors = {
	{ en = "Rusty Anchor", uk = "Іржавий якір",      cost = 0,      luck = 1,    range = 1,    pull = 1,   style = "classic", a = H"9b5b3c", b = H"6d4230", glow = H"ffb27a" },
	{ en = "Wooden Anchor", uk = "Дерев'яний якір",  cost = 400,    luck = 1.25, range = 1.03, pull = 1.1, style = "classic", a = H"c98b4f", b = H"7d5230", glow = H"b7ff8a" },
	{ en = "Iron Anchor", uk = "Залізний якір",      cost = 4e3,    luck = 1.6,  range = 1.06, pull = 1.25, style = "classic", a = H"c9d3de", b = H"6e7a89", glow = H"ffffff" },
	{ en = "Bone Anchor", uk = "Кістяний якір",      cost = 3e4,    luck = 2,    range = 1.09, pull = 1.4, style = "bone", a = H"fff4da", b = H"c9b48a", glow = H"ffe6a8" },
	{ en = "Coral Trident", uk = "Кораловий тризуб", cost = 2.2e5,  luck = 2.6,  range = 1.12, pull = 1.6, style = "trident", a = H"ff6f91", b = H"2ee6e6", glow = H"6ff7ff" },
	{ en = "Frost Anchor", uk = "Крижаний якір",     cost = 1.6e6,  luck = 3.4,  range = 1.15, pull = 1.8, style = "crystal", a = H"9beeff", b = H"3b7dff", glow = H"c9f6ff" },
	{ en = "Blossom Anchor", uk = "Якір сакури",     cost = 1.1e7,  luck = 4.5,  range = 1.18, pull = 2.1, style = "heart", a = H"ff9fcf", b = H"b5386f", glow = H"ffd0e8" },
	{ en = "Magma Anchor", uk = "Лавовий якір",      cost = 8e7,    luck = 6,    range = 1.21, pull = 2.5, style = "claw", a = H"ff5a1f", b = H"2b1a1c", glow = H"ff9a2e" },
	{ en = "Candy Anchor", uk = "Цукерковий якір",   cost = 6e8,    luck = 8,    range = 1.24, pull = 2.9, style = "candy", a = H"ff5fb0", b = H"ffffff", glow = H"8ff3ff" },
	{ en = "Phantom Anchor", uk = "Якір-привид",     cost = 4.5e9,  luck = 11,   range = 1.27, pull = 3.4, style = "claw", a = H"7dff8a", b = H"3a2360", glow = H"a45cff" },
	{ en = "Neon Anchor", uk = "Неоновий якір",      cost = 3.5e10, luck = 15,   range = 1.3,  pull = 4,   style = "tech", a = H"20e5ff", b = H"1a1c33", glow = H"ff2fd0" },
	{ en = "Clockwork Anchor", uk = "Механічний якір", cost = 2.6e11, luck = 21, range = 1.33, pull = 4.8, style = "gear", a = H"ffcf5c", b = H"8a5a2c", glow = H"43c7b0" },
	{ en = "Angel Anchor", uk = "Янгольський якір",  cost = 2e12,   luck = 30,   range = 1.37, pull = 5.8, style = "wings", a = H"ffffff", b = H"ffd24a", glow = H"fff3b0" },
	{ en = "Galaxy Anchor", uk = "Галактичний якір", cost = 1.6e13, luck = 45,   range = 1.42, pull = 7,   style = "galaxy", a = H"8a5cff", b = H"1b1147", glow = H"5cf2ff" },
	{ en = "Anchor of Eternity", uk = "Якір вічності", cost = 1.5e14, luck = 75, range = 1.5,  pull = 9,   style = "eternity", a = H"ffe96b", b = H"ff5cf4", glow = H"ffffff" },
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
function Config.VariantWeight(v, L)
	return Config.Variants[v].weight * (1 + 0.12 * math.log(math.max(L, 1))) ^ (v - 1)
end

function Config.Income(item)
	local t = Config.Themes[item.id]
	local zoneIncome = t.zone > 0 and Config.Zones[t.zone].income or Config.Zones[math.clamp(item.z or 1, 1, #Config.Zones)].income
	local v = zoneIncome * Config.Rarities[t.rarity].income * Config.Variants[item.v].income * item.m
	if item.x and Config.Mutations[item.x] then v *= Config.Mutations[item.x].income end
	return v * 4 ^ (item.s - 1)
end
function Config.SellPrice(item) return math.floor(Config.Income(item) * 45) end

-- Перетягування: наскільки острів сильніший за твій ланцюг
function Config.TugRatio(data, themeId, zone, hits)
	local t = Config.Themes[themeId]
	local need = 1 + (t.rarity - 1) * 0.3 + (zone - 1) * 0.28
	local have = (1 + 0.2 * data.up.chain) * Config.Anchors[data.anchor].pull * (1 + 0.12 * hits)
	return need / have
end

---------------------------------------------------------------- БАЗА: 16 місць для великих островів
Config.HomeRadius = 46
Config.Slots = {}
do
	-- порядок відкриття: спершу ближчі до дому
	local order = { { 1, 2 }, { -1, 2 }, { 1, 3 }, { -1, 3 }, { 1, 1 }, { -1, 1 }, { 1, 4 }, { -1, 4 }, { 2, 2 }, { -2, 2 }, { 2, 3 }, { -2, 3 }, { 2, 1 }, { -2, 1 }, { 2, 4 }, { -2, 4 } }
	for i, o in ipairs(order) do
		local side, col = math.sign(o[1]), math.abs(o[1])
		local x = side * (col == 1 and 105 or 199)
		Config.Slots[i] = { col = o[1], row = o[2], pos = Vector3.new(x, 0, (o[2] - 2.5) * 90) }
	end
	for i, a in ipairs(Config.Slots) do
		a.near = {}
		for j, b in ipairs(Config.Slots) do
			if i ~= j and (a.pos - b.pos).Magnitude < 100 then table.insert(a.near, j) end
		end
	end
end
Config.ComboBonus = 0.2 -- +20% за кожного сусіда з тієї ж зони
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
