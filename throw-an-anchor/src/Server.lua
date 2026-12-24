--!nocheck
-- ╔══════════════════════════════════════════════════════════════╗
-- ║  THROW AN ANCHOR!  •  Server                                  ║
-- ║  Script → ServerScriptService → назва: Server                 ║
-- ║  Збереження, гроші, удача, бази, шторми, рейтинг.             ║
-- ╚══════════════════════════════════════════════════════════════╝
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")

local Mods = RS:WaitForChild("AnchorModules")
local Config, Islands = require(Mods:WaitForChild("Config")), require(Mods:WaitForChild("Islands"))
local Harbor, Kit = require(Mods:WaitForChild("Harbor")), require(Mods:WaitForChild("Kit"))

---------------------------------------------------------------- ЗВ'ЯЗОК ІЗ КЛІЄНТОМ
local Net = Instance.new("Folder")
Net.Name = "Net"
local Action = Instance.new("RemoteFunction")
Action.Name = "Action"
Action.Parent = Net
local Event = Instance.new("RemoteEvent")
Event.Name = "Event"
Event.Parent = Net
Net.Parent = RS

---------------------------------------------------------------- СВІТ
for _, name in ipairs({ "Baseplate", "SpawnLocation", "Spawn" }) do
	local o = workspace:FindFirstChild(name)
	if o then o:Destroy() end
end
Lighting.Brightness = 2.6
Lighting.ClockTime = 14.2
Lighting.GeographicLatitude = 28
Lighting.GlobalShadows = true
Lighting.Ambient = Color3.fromRGB(120, 130, 150)
Lighting.OutdoorAmbient = Color3.fromRGB(150, 165, 190)
Lighting.EnvironmentDiffuseScale = 0.6
Lighting.EnvironmentSpecularScale = 0.5

local World = Instance.new("Folder")
World.Name = "World"
World.Parent = workspace

-- тимчасове місце, поки вантажиться гавань
local lobby = Instance.new("SpawnLocation")
lobby.Name, lobby.Anchored, lobby.Neutral = "Lobby", true, true
lobby.Size, lobby.CFrame, lobby.Transparency = Vector3.new(24, 1, 24), CFrame.new(0, 1800, 700), 0.6
lobby.Parent = World

local function makeBoard(parent, cf, title)
	local part = Instance.new("Part")
	part.Name, part.Anchored, part.Size, part.CFrame = "Board", true, Vector3.new(13, 15, 0.9), cf
	part.Color, part.Material = Color3.fromRGB(45, 40, 80), Enum.Material.SmoothPlastic
	part.Parent = parent
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 40, 0
	g.Parent = part
	local function text(y, h, str, color)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency, t.Position, t.Size = 1, UDim2.fromScale(0.05, y), UDim2.fromScale(0.9, h)
		t.Font, t.TextScaled, t.TextColor3, t.Text = Enum.Font.GothamBlack, true, color, str
		t.Parent = g
		return t
	end
	text(0.02, 0.09, title, Color3.fromRGB(255, 214, 80))
	local rows = {}
	for i = 1, 10 do rows[i] = text(0.12 + (i - 1) * 0.086, 0.066, "—", i == 1 and Color3.fromRGB(255, 230, 120) or Color3.new(1, 1, 1)) end
	return rows
end
local boardText = { rich = {}, index = {} }

---------------------------------------------------------------- ЗБЕРЕЖЕННЯ
local store, orderedRich, orderedIndex
pcall(function()
	store = DataStoreService:GetDataStore(Config.DataKey)
	orderedRich = DataStoreService:GetOrderedDataStore(Config.DataKey .. "_rich")
	orderedIndex = DataStoreService:GetOrderedDataStore(Config.DataKey .. "_index")
end)
local JOB = game.JobId ~= "" and game.JobId or HttpService:GenerateGUID(false)

local function newQuest(taken)
	local i
	repeat i = math.random(#Config.Quests) until not table.find(taken, i)
	table.insert(taken, i)
	return { i = i, p = 0 }
end
local function defaults()
	return {
		cash = 0, total = 0, anchor = 1, anchors = { 1 }, up = { strength = 0, luck = 0, chain = 0, winch = 0 },
		slots = Config.StartSlots, placed = {}, items = {}, index = {}, setCount = 0, rebirths = 0,
		quests = {}, daily = { day = 0, streak = 0 }, codes = {}, nextU = 1, lastSeen = 0,
		stats = { throws = 0, bestLuck = 0, bestZone = 1 },
	}
end
local function repair(d)
	local base = defaults()
	for k, v in pairs(base) do if d[k] == nil then d[k] = v end end
	for k, v in pairs(base.up) do if type(d.up[k]) ~= "number" then d.up[k] = v end end
	for k, v in pairs(base.stats) do if d.stats[k] == nil then d.stats[k] = v end end
	local items = {}
	for _, it in ipairs(d.items) do if type(it.id) == "number" and it.id >= 1 and it.id <= Config.TotalIslands then table.insert(items, it) end end
	d.items = items
	for i = 1, Config.MaxSlots do d.placed[i] = d.placed[i] or 0 end
	local taken = {}
	for i = 1, 3 do local q = d.quests[i] if q and Config.Quests[q.i] then table.insert(taken, q.i) end end
	for i = 1, 3 do if not (d.quests[i] and Config.Quests[d.quests[i].i]) then d.quests[i] = newQuest(taken) end end
	d.anchor = Config.Anchors[d.anchor] and d.anchor or 1
	return d
end

local function loadData(player)
	if not store then return repair(defaults()), false end
	local key = "u" .. player.UserId
	for try = 1, 6 do
		local result, locked
		local ok, err = pcall(function()
			store:UpdateAsync(key, function(old)
				locked = false
				old = old or { data = defaults() }
				if old.lock and old.lock.job ~= JOB and os.time() - old.lock.t < 90 and try < 6 then
					locked = true
					return nil
				end
				old.lock = { job = JOB, t = os.time() }
				result = old.data
				return old
			end)
		end)
		if ok and result then return repair(result), true end
		if not ok then warn("[Anchor] Не вдалося завантажити дані: " .. tostring(err)) end
		if not player.Parent then return nil, false end
		if not ok and RunService:IsStudio() then break end
		task.wait(locked and 3 or 1.5 * try)
	end
	return repair(defaults()), false
end
local function saveData(S, release)
	if not (S and S.canSave and store) then return end
	S.data.lastSeen = os.time()
	local ok, err = pcall(function()
		store:UpdateAsync("u" .. S.userId, function(old)
			if old and old.lock and old.lock.job ~= JOB and os.time() - old.lock.t < 90 then return nil end
			return { data = S.data, lock = (not release) and { job = JOB, t = os.time() } or nil }
		end)
	end)
	if not ok then warn("[Anchor] Збереження: " .. tostring(err)) end
	pcall(function()
		if S.data.total > 0 then orderedRich:SetAsync(tostring(S.userId), math.floor(math.log10(S.data.total + 1) * 1e6)) end
		local n = 0
		for _ in pairs(S.data.index) do n += 1 end
		if n > 0 then orderedIndex:SetAsync(tostring(S.userId), n) end
	end)
end

---------------------------------------------------------------- СЕСІЇ ГРАВЦІВ
local Sessions = {}   -- [player] = S
local plotsUsed = {}  -- [index] = player
local storm = nil     -- активний шторм (запис із Config.Storms)

local function notify(player, en, uk, kind) Event:FireClient(player, "notify", en, uk, kind) end
local function hasPass(S, name) return S.passes[name] == true end
local function findItem(S, u)
	for i, it in ipairs(S.data.items) do if it.u == u then return it, i end end
end
local function slotOf(S, u)
	for i = 1, Config.MaxSlots do if S.data.placed[i] == u then return i end end
end
local function zoneOfItem(it) return Config.WorldOf(it.id) end

local function combo(S, slot)
	local it = S.placedItem[slot]
	if not it then return 0 end
	local n = 0
	for _, j in ipairs(Harbor.Slots[slot].next) do
		local other = S.placedItem[j]
		if other and zoneOfItem(other) == zoneOfItem(it) then n += 1 end
	end
	return n
end
local function moneyMult(S) return Config.RebirthCash(S.data.rebirths) * (hasPass(S, "DoubleCash") and 2 or 1) end
local function slotRate(S, slot)
	local it = S.placedItem[slot]
	return it and Config.Income(it) * (1 + Config.ComboBonus * combo(S, slot)) * moneyMult(S) or 0
end
local function totalRate(S)
	local sum = 0
	for i = 1, S.data.slots do sum += slotRate(S, i) end
	return sum
end

local function setCash(S, v)
	S.data.cash = math.max(v, 0)
	S.player:SetAttribute("Cash", S.data.cash)
	S.leader.Cash.Value = Config.Short(S.data.cash)
end
local function addCash(S, v)
	if v ~= v or v <= 0 then return end
	S.data.total += v
	setCash(S, S.data.cash + v)
end
local function dirty(S, what) S.dirty[what] = true end

local function rewardCash(S, minutes) -- "хвилини доходу", але не менше розумного мінімуму
	local floorRate = Config.Zones[S.data.stats.bestZone].income * 1.5
	return math.floor(math.max(totalRate(S), floorRate) * minutes * 60)
end

local function flush(S)
	local d = S.data
	if S.dirty.core then
		Event:FireClient(S.player, "core", {
			anchor = d.anchor, anchors = d.anchors, up = d.up, slots = d.slots, rebirths = d.rebirths, setCount = d.setCount,
			quests = d.quests, daily = d.daily, stats = d.stats, rate = totalRate(S), passes = S.passes, plot = S.plotIndex,
			owner = S.isOwner, saving = S.canSave,
		})
		S.leader.Rebirths.Value = d.rebirths
	end
	if S.dirty.items then
		Event:FireClient(S.player, "items", d.items, d.placed)
		S.leader.Islands.Value = #d.items
	end
	S.dirty = {}
end

local function quest(S, kind, n)
	for _, q in ipairs(S.data.quests) do
		local def = Config.Quests[q.i]
		if def.kind == kind and q.p < def.goal then
			q.p = math.min(q.p + (n or 1), def.goal)
			dirty(S, "core")
			if q.p >= def.goal then notify(S.player, "Quest complete! Claim your reward", "Завдання виконано! Забери нагороду", "good") end
		end
	end
end

---------------------------------------------------------------- БАЗА ГРАВЦЯ
local function localText(label, en, uk)
	label:SetAttribute("En", en)
	label:SetAttribute("Uk", uk)
	label.Text = en
	label:AddTag("LocText")
end
local function prompt(parent, name, en, uk)
	local pr = Instance.new("ProximityPrompt")
	pr.Name, pr.ActionText, pr.ObjectText = name, en, ""
	pr.HoldDuration, pr.MaxActivationDistance, pr.RequiresLineOfSight = 0, 11, false
	pr:SetAttribute("En", en)
	pr:SetAttribute("Uk", uk)
	pr:AddTag("LocPrompt")
	pr.Parent = parent
	return pr
end

local function refreshMoorings(S)
	local shown = math.min(S.data.slots + 1, Config.MaxSlots)
	for i = 1, shown do
		local m = S.moorings[i]
		if not m then
			local pad = Kit.mesh("b_pad")
			pad.Name = "Pad" .. i
			Kit.set(pad, CFrame.new(S.origin + Harbor.Slots[i].pad + Vector3.new(0, 0.4, 0)), 1)
			pad.Parent = S.folder
			m = { pad = pad }
			S.moorings[i] = m
			pad:SetAttribute("Slot", i)
			pad:SetAttribute("Owner", S.userId)
			pad:AddTag("CollectPad")
		end
		local open = i <= S.data.slots
		m.pad:SetAttribute("Locked", not open)
		m.pad:SetAttribute("Cost", (not open) and Config.SlotCost(S.data.slots) or 0)
		m.pad.Transparency = open and 0 or 0.45
		local pr = m.pad:FindFirstChild("BuySlot")
		if open and pr then pr:Destroy()
		elseif not open and not pr then prompt(m.pad, "BuySlot", "Unlock mooring", "Відкрити місце") end
	end
end

-- ставить/прибирає моделі островів відповідно до data.placed
local function refreshIslands(S, born)
	for i = 1, Config.MaxSlots do
		local u = S.data.placed[i]
		local it = u ~= 0 and i <= S.data.slots and findItem(S, u) or nil
		if not it then S.data.placed[i] = 0 end
		local sig = it and table.concat({ it.u, it.s, it.x or "" }, ":") or nil
		local cur = S.models[i]
		if cur and cur.sig ~= sig then
			cur.model:Destroy()
			S.models[i] = nil
			cur = nil
		end
		S.placedItem[i] = it
		if it and not cur then
			-- сервер ставить лише невидиму мітку, а сам острів малює кожен гравець у себе: так гра не лагає
			local slot = Harbor.Slots[i]
			local model = Instance.new("Part")
			model.Name, model.Anchored, model.Transparency, model.CanCollide, model.CanQuery, model.CanTouch = "Island" .. i, true, 1, false, false, false
			model.Size, model.CFrame = Vector3.one, CFrame.new(S.origin + slot.pos) * CFrame.Angles(0, slot.side * -0.5, 0)
			model:SetAttribute("Island", it.id)
			model:SetAttribute("Uid", it.u)
			model:SetAttribute("Star", it.s)
			model:SetAttribute("Mult", it.m)
			model:SetAttribute("Mut", it.x or "")
			model:SetAttribute("Owner", S.userId)
			model:SetAttribute("Slot", i)
			model:SetAttribute("Born", born and workspace:GetServerTimeNow() or 0)
			model:AddTag("PlacedIsland")
			model.Parent = S.folder
			S.models[i] = { model = model, sig = sig }
		end
	end
	for i, m in pairs(S.models) do
		m.model:SetAttribute("Income", slotRate(S, i))
		m.model:SetAttribute("Combo", combo(S, i))
	end
	dirty(S, "items")
	dirty(S, "core")
end

local NOCOLLIDE = { b_homeland = true, b_path = true, b_flowerbed = true, b_deck = true, b_launch = true }
local function buildPlot(S)
	local folder = Instance.new("Folder")
	folder.Name = "Plot_" .. S.plotIndex
	S.folder = folder
	local origin = CFrame.new(S.origin)
	Kit.parent = folder
	for _, p in ipairs(Harbor.Parts) do
		local m = Kit.mesh(p.kit)
		m.Name = p.kit
		Kit.set(m, origin * p.cf, p.size)
		m.CanCollide = not NOCOLLIDE[p.kit]
		if p.kit == "b_lamp" then local l = Instance.new("PointLight") l.Color, l.Range, l.Brightness = Color3.fromRGB(255, 214, 140), 20, 0.8 l.Parent = m end
	end
	for _, f in ipairs(Harbor.Floors) do
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.Transparency, p.Size, p.CFrame = "Floor", true, 1, f[2], origin * CFrame.new(f[1])
		p.Parent = folder
	end
	S.spawn = origin * Harbor.Spawn
	local names = {
		Anchors = { "⚓ ANCHORS", "⚓ ЯКОРІ" }, Upgrades = { "💪 UPGRADES", "💪 ПРОКАЧКА" }, Merge = { "🌀 MERGE", "🌀 ЗЛИТТЯ" },
		Rebirth = { "🌟 REBIRTH", "🌟 ПЕРЕРОДЖЕННЯ" }, Index = { "📖 COLLECTION", "📖 КОЛЕКЦІЯ" },
	}
	local function spot(name, cf, en, uk, action, ukAction, height)
		local pad = Instance.new("Part")
		pad.Name, pad.Anchored, pad.Transparency, pad.CanCollide, pad.CanQuery = "Station_" .. name, true, 1, false, false
		pad.Size, pad.CFrame = Vector3.one, cf
		pad:SetAttribute("Station", name)
		pad:SetAttribute("Owner", S.userId)
		local g = Instance.new("BillboardGui")
		g.Size, g.StudsOffsetWorldSpace, g.MaxDistance, g.LightInfluence = UDim2.fromScale(13, 2.6), Vector3.new(0, height, 0), 170, 0
		local t = Instance.new("TextLabel")
		t.Size, t.BackgroundTransparency, t.Font, t.TextScaled, t.TextColor3 = UDim2.fromScale(1, 1), 1, Enum.Font.FredokaOne, true, Color3.new(1, 1, 1)
		local stroke = Instance.new("UIStroke")
		stroke.Thickness, stroke.Color = 3, Color3.fromRGB(11, 13, 28)
		stroke.Parent = t
		localText(t, en, uk)
		t.Parent = g
		g.Parent = pad
		prompt(pad, "Open_" .. name, action, ukAction)
		pad:AddTag("Station")
		pad.Parent = folder
	end
	for name, cf in pairs(Harbor.Stations) do spot(name, origin * cf * CFrame.new(0, 3, 5), names[name][1], names[name][2], "Open", "Відкрити", name == "Rebirth" and 16 or 11) end
	spot("Throw", origin * CFrame.new(Harbor.Launch + Vector3.new(0, 3.4, 0)), "⚓ THROW!", "⚓ КИДАЙ!", "Throw the anchor", "Кинути якір", 10)
	local sign = Instance.new("Part")
	sign.Name, sign.Anchored, sign.Transparency, sign.CanCollide, sign.CanQuery = "Sign", true, 1, false, false
	sign.Size, sign.CFrame = Vector3.one, origin * CFrame.new(0, 46, 84)
	local sg = Instance.new("BillboardGui")
	sg.Size, sg.LightInfluence, sg.MaxDistance = UDim2.fromScale(60, 9), 0, 1500
	local st = Instance.new("TextLabel")
	st.Size, st.BackgroundTransparency, st.Font, st.TextScaled = UDim2.fromScale(1, 1), 1, Enum.Font.FredokaOne, true
	st.TextColor3, st.TextStrokeTransparency, st.Text = Color3.fromRGB(255, 240, 190), 0.3, "⚓ " .. S.player.DisplayName
	st.Parent = sg
	sg.Parent = sign
	sign.Parent = folder
	S.boards = {
		rich = makeBoard(folder, origin * CFrame.new(-11.5, 8.2, 68) * CFrame.Angles(0, -0.25, 0), "💰 RICHEST CAPTAINS"),
		index = makeBoard(folder, origin * CFrame.new(11.5, 8.2, 68) * CFrame.Angles(0, 0.25, 0), "📖 TOP COLLECTORS"),
	}
	for key, rows in pairs(S.boards) do for i, row in ipairs(rows) do row.Text = boardText[key][i] or "—" end end
	folder.Parent = World
	S.moorings, S.models, S.placedItem = {}, {}, {}
	refreshMoorings(S)
	refreshIslands(S)
end

-- маленький якір за спиною
local function backAnchor(S)
	local char = S.player.Character
	if not char then return end
	local old = char:FindFirstChild("BackAnchor")
	if old then old:Destroy() end
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	if not torso then return end
	local m = Kit.mesh("b_anchor" .. Config.Anchors[S.data.anchor].model)
	m.Name = "BackAnchor"
	Kit.set(m, torso.CFrame * CFrame.new(0, 0.1, 0.95) * CFrame.Angles(0, 0, math.rad(28)), 0.32)
	m.Massless, m.CanCollide, m.CanTouch, m.CanQuery, m.Anchored = true, false, false, false, false
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1, w.Parent = torso, m, m
	m.Parent = char
end

---------------------------------------------------------------- ВИПАДКОВІСТЬ
local rng = Random.new()
local function pick(list, weightOf)
	local total = 0
	for i = 1, #list do total += weightOf(i) end
	local r = rng:NextNumber() * total
	for i = 1, #list do
		r -= weightOf(i)
		if r <= 0 then return i end
	end
	return 1
end
local function rollIsland(zone, luck)
	local want, choice = pick(Config.Rarities, function(i) return Config.RarityWeight(i, luck) end), {}
	for i, r in ipairs(Islands.Rarity) do if r == want then table.insert(choice, i) end end
	local id = (zone - 1) * 20 + choice[rng:NextInteger(1, #choice)]
	local mut
	for _, key in ipairs(Config.MutationOrder) do
		local chance = Config.Mutations[key].chance * (1 + 0.1 * math.log(luck))
		if storm and storm.mut == key then chance *= storm.boost end
		if rng:NextNumber() < math.min(chance, 0.45) then mut = key break end
	end
	local m = math.min((math.max(rng:NextNumber(), 1e-6)) ^ -0.52, 100)
	return { id = id, m = math.floor(m * 100) / 100, x = mut, s = 1 }
end

local function recount(S)
	local count, n = {}, 0
	for key in pairs(S.data.index) do
		local w = Config.WorldOf(tonumber(key))
		count[w] = (count[w] or 0) + 1
		if count[w] == 20 then n += 1 end
	end
	S.data.setCount = n
end

local function giveItem(S, roll)
	local d = S.data
	roll.u = d.nextU
	d.nextU += 1
	table.insert(d.items, roll)
	local key = tostring(roll.id)
	local isNew = d.index[key] == nil
	if isNew then
		d.index[key] = 1
		local before = d.setCount
		recount(S)
		Event:FireClient(S.player, "indexAdd", key)
		quest(S, "new")
		if d.setCount > before then notify(S.player, "World set complete! +5% luck forever!", "Світ зібрано! +5% удачі назавжди!", "epic") end
	end
	local slot
	for i = 1, d.slots do if d.placed[i] == 0 then slot = i break end end
	if slot then
		d.placed[slot] = roll.u
		S.bank[slot] = 0
	end
	refreshIslands(S, slot ~= nil)
	return slot, isNew
end

---------------------------------------------------------------- ДІЇ ГРАВЦЯ
local A = {}
local function num(v, lo, hi)
	if type(v) ~= "number" or v ~= v then return lo end
	return math.clamp(v, lo, hi)
end

local function throwLuck(S) return Config.BaseLuck(S.data) * (storm and storm.luck or 1) * (hasPass(S, "DoubleLuck") and 2 or 1) end
function A.throw(S, q)
	if S.throw and os.clock() - S.throw.t < 3 then return false end
	if #S.data.items >= Config.InventoryCap + S.data.slots then
		notify(S.player, "Storage is full! Sell or merge islands", "Склад повний! Продай або злий острови", "bad")
		return false
	end
	local d = S.data
	local dist = Config.ThrowDistance(d.up.strength, d.anchor, num(q, 0, 1))
	local special = 0
	for i = #Config.Specials, 1, -1 do if rng:NextNumber() < 1 / Config.Specials[i].odds then special = i break end end
	if S.nextSpecial then special, S.nextSpecial = S.nextSpecial, nil
	elseif d.stats.throws == 0 then special = 0 elseif d.stats.throws == 2 then special = 1 end -- третій кидок завжди золотий
	S.throw = { phase = 1, dist = dist, zone = Config.ZoneAt(dist), t = os.clock(), boost = special > 0 and Config.Specials[special].luck or 1, orbs = Config.Orbs(dist) }
	if special > 0 then quest(S, "special") end
	if special >= 4 then for other in pairs(Sessions) do notify(other, "🌟 " .. S.player.DisplayName .. ": " .. Config.Specials[special].en .. "!", nil, "epic") end end
	d.stats.throws += 1
	quest(S, "throw")
	for other in pairs(Sessions) do
		if other ~= S.player then Event:FireClient(other, "otherThrow", S.player, dist, d.anchor, S.origin) end
	end
	return true, { dist = dist, zone = S.throw.zone, luck = throwLuck(S) * S.throw.boost, special = special, orbs = S.throw.orbs, rounds = Config.Rounds(d.up.chain), green = Config.Green(d.up.chain) }
end

function A.hook(S, hits, perfect, clovers)
	local th = S.throw
	if not th or th.phase ~= 1 or os.clock() - th.t < 1.5 then return false end
	local d = S.data
	hits = math.floor(num(hits, 0, Config.Rounds(d.up.chain)))
	perfect = math.floor(num(perfect, 0, hits))
	clovers = math.floor(num(clovers, 0, th.orbs))
	if clovers > 0 then quest(S, "clover", clovers) end
	local luck = throwLuck(S) * th.boost * (1 + 0.05 * clovers) * Config.HitLuck(hits, perfect)
	local roll = rollIsland(th.zone, luck)
	if d.stats.throws <= 1 then roll.id, roll.x, roll.m = 11, nil, 2.5 end -- перший кидок завжди гарний
	th.phase, th.roll, th.t2, th.hits = 2, roll, os.clock(), hits
	local shown = luck * Config.Zones[th.zone].luck
	d.stats.bestLuck = math.max(d.stats.bestLuck, shown)
	if th.zone > d.stats.bestZone then
		d.stats.bestZone = th.zone
		notify(S.player, "New world reached: " .. Config.Zones[th.zone].en .. "!", "Новий світ: " .. Config.Zones[th.zone].uk .. "!", "epic")
	end
	if perfect > 0 then quest(S, "perfect", perfect) end
	if hits > 0 then quest(S, "hit", hits) end
	dirty(S, "core")
	return true, {
		id = roll.id, m = roll.m, x = roll.x, luck = shown, odds = Config.Odds(roll.id, roll.x, roll.m),
		income = Config.Income(roll) * moneyMult(S), isNew = d.index[tostring(roll.id)] == nil,
	}
end

function A.reel(S)
	local th = S.throw
	if not th or th.phase ~= 2 or os.clock() - th.t2 < 0.6 or os.clock() - th.t < 3 then return false end
	S.throw = nil
	local coins = math.floor(Config.Zones[th.zone].income * 12 * moneyMult(S))
	addCash(S, coins)
	local roll = th.roll
	local rarity = Config.RarityOf(roll.id)
	if rarity >= 3 then quest(S, "rare") end
	if roll.x then quest(S, "mutant") end
	local slot, isNew = giveItem(S, roll)
	if rarity >= 6 or roll.x == "galaxy" or roll.x == "rainbow" then
		Event:FireAllClients("announce", S.player.DisplayName, roll.id, roll.x)
	end
	return true, { coins = coins, slot = slot, u = roll.u, isNew = isNew }
end

function A.upgrade(S, kind, amount)
	local def = type(kind) == "string" and Config.Upgrades[kind]
	if not def then return false end
	local d, bought = S.data, 0
	for _ = 1, math.floor(num(amount, 1, 100)) do
		local cost = Config.UpgradeCost(kind, d.up[kind])
		if d.up[kind] >= def.max or d.cash < cost then break end
		setCash(S, d.cash - cost)
		d.up[kind] += 1
		bought += 1
	end
	if bought == 0 then return false, "cash" end
	quest(S, "upgrade", bought)
	dirty(S, "core")
	return true, bought
end

function A.anchor(S, i)
	local def = type(i) == "number" and Config.Anchors[i]
	if not def then return false end
	local d = S.data
	if not table.find(d.anchors, i) then
		if d.cash < def.cost then return false, "cash" end
		setCash(S, d.cash - def.cost)
		table.insert(d.anchors, i)
	end
	d.anchor = i
	backAnchor(S)
	dirty(S, "core")
	return true
end

function A.buySlot(S)
	local d = S.data
	if d.slots >= Config.MaxSlots then return false end
	local cost = Config.SlotCost(d.slots)
	if d.cash < cost then return false, "cash" end
	setCash(S, d.cash - cost)
	d.slots += 1
	refreshMoorings(S)
	dirty(S, "core")
	return true
end

function A.place(S, u, slot)
	local it = findItem(S, u)
	if not it then return false end
	local d = S.data
	local now = slotOf(S, u)
	if now then d.placed[now] = 0 refreshIslands(S) return true end
	if type(slot) ~= "number" or not (slot >= 1 and slot <= d.slots and slot % 1 == 0) then
		slot = nil
		for i = 1, d.slots do if d.placed[i] == 0 then slot = i break end end
		if not slot then
			local worst = math.huge -- замінюємо найслабший
			for i = 1, d.slots do local r = Config.Income(S.placedItem[i]) if r < worst then worst, slot = r, i end end
		end
	end
	d.placed[slot] = u
	refreshIslands(S, true)
	return true
end

function A.best(S)
	local d = S.data
	local list = table.clone(d.items)
	table.sort(list, function(a, b) return Config.Income(a) > Config.Income(b) end)
	local want, used = {}, {}
	for i = 1, math.min(#list, d.slots) do want[list[i].u] = true end
	for i = 1, d.slots do local u = d.placed[i] if want[u] then used[u] = true else d.placed[i] = 0 end end
	for i = 1, math.min(#list, d.slots) do
		local u = list[i].u
		if not used[u] then
			for s = 1, d.slots do if d.placed[s] == 0 then d.placed[s] = u break end end
		end
	end
	refreshIslands(S, true)
	return true
end

function A.lock(S, u)
	local it = findItem(S, u)
	if not it then return false end
	it.l = (not it.l) or nil
	dirty(S, "items")
	return true
end

function A.sell(S, list)
	if type(list) ~= "table" then return false end
	local gain, n = 0, 0
	for i = 1, math.min(#list, 200) do
		local it, idx = findItem(S, list[i])
		if it and not it.l and not slotOf(S, it.u) then
			gain += Config.SellPrice(it) * moneyMult(S)
			table.remove(S.data.items, idx)
			n += 1
		end
	end
	addCash(S, gain)
	dirty(S, "items")
	return n > 0, { n = n, cash = gain }
end

function A.merge(S, id, star)
	if type(id) ~= "number" or type(star) ~= "number" or star >= 5 then return false end
	local group = {}
	for _, it in ipairs(S.data.items) do if it.id == id and it.s == star and not it.l then table.insert(group, it) end end
	if #group < 3 then return false end
	table.sort(group, function(a, b) return Config.Income(a) > Config.Income(b) end)
	local keep, slot = group[1], nil
	for i = 1, 3 do slot = slot or slotOf(S, group[i].u) end
	for i = 2, 3 do
		local g = group[i]
		keep.m = math.max(keep.m, g.m)
		if g.x and (not keep.x or Config.Mutations[g.x].income > Config.Mutations[keep.x].income) then keep.x = g.x end
		local s = slotOf(S, g.u)
		if s then S.data.placed[s] = 0 end
		local _, idx = findItem(S, g.u)
		table.remove(S.data.items, idx)
	end
	keep.s += 1
	if slot and not slotOf(S, keep.u) then S.data.placed[slot] = keep.u end
	quest(S, "merge")
	refreshIslands(S, true)
	return true, { id = keep.id, x = keep.x, s = keep.s, m = keep.m, income = Config.Income(keep) * moneyMult(S) }
end

function A.rebirth(S)
	local d = S.data
	local cost = Config.RebirthCost(d.rebirths)
	if d.cash < cost then return false, "cash" end
	d.rebirths += 1
	d.up.strength, d.up.luck = 0, 0
	setCash(S, 0)
	refreshIslands(S)
	Event:FireAllClients("rebirth", S.player.DisplayName, d.rebirths)
	return true, d.rebirths
end

function A.quest(S, i)
	local q = type(i) == "number" and S.data.quests[i]
	if not q or q.p < Config.Quests[q.i].goal then return false end
	local gain = rewardCash(S, Config.Quests[q.i].minutes)
	addCash(S, gain)
	local taken = {}
	for _, o in ipairs(S.data.quests) do table.insert(taken, o.i) end
	S.data.quests[i] = newQuest(taken)
	dirty(S, "core")
	return true, gain
end

function A.daily(S)
	local d = S.data.daily
	local today = math.floor(os.time() / 86400)
	if d.day >= today then return false end
	d.streak = (d.day == today - 1) and (d.streak % #Config.Daily) + 1 or 1
	d.day = today
	local gain = rewardCash(S, Config.Daily[d.streak])
	addCash(S, gain)
	dirty(S, "core")
	return true, { cash = gain, streak = d.streak }
end

function A.code(S, text)
	if type(text) ~= "string" or #text > 40 then return false end
	text = string.upper((string.gsub(text, "%s", "")))
	local def = Config.Codes[text]
	if not def then return false, "wrong" end
	if S.data.codes[text] then return false, "used" end
	S.data.codes[text] = 1
	local gain = (def.cash or 0) + (def.minutes and rewardCash(S, def.minutes) or 0)
	addCash(S, gain)
	return true, gain
end

local function collect(S, slot)
	local v = S.bank[slot] or 0
	if v < 1 then return 0 end
	S.bank[slot] = 0
	addCash(S, v)
	S.moorings[slot].pad:SetAttribute("Bank", 0)
	Event:FireClient(S.player, "collect", slot, v)
	return v
end
function A.goto(S, where)
	local char = S.player.Character
	if not char then return false end
	local target = where == "pier" and CFrame.new(S.origin + Harbor.Launch + Vector3.new(0, 4, 5)) or S.spawn
	pcall(function() S.player:RequestStreamAroundAsync(target.Position, 3) end)
	char:PivotTo(target)
	return true
end

local nextStormAt
local startStorm
-- Тестове меню: працює лише в Roblox Studio або для творця гри
function A.dev(S, what, arg)
	if not S.isOwner then return false end
	if what == "cash" then addCash(S, math.max(S.data.cash * 100, 1e6))
	elseif what == "storm" then startStorm(arg)
	elseif what == "special" then S.nextSpecial = math.floor(num(arg, 0, #Config.Specials))
	elseif what == "island" then
		local mut = rng:NextNumber() < 0.4 and Config.MutationOrder[rng:NextInteger(1, #Config.MutationOrder)] or nil
		giveItem(S, { id = type(arg) == "number" and math.clamp(math.floor(arg), 1, Config.TotalIslands) or rng:NextInteger(1, Config.TotalIslands), m = 5, x = mut, s = 1 })
	elseif what == "max" then for k, u in pairs(Config.Upgrades) do S.data.up[k] = u.max end dirty(S, "core") end
	return true
end

Action.OnServerInvoke = function(player, name, ...)
	local S = Sessions[player]
	if not S or not S.ready then return false end
	local now = os.clock()
	S.tokens = math.min(30, S.tokens + (now - S.lastCall) * 15)
	S.lastCall = now
	if S.tokens < 1 then return false end
	S.tokens -= 1
	local fn = type(name) == "string" and A[name]
	if not fn then return false end
	local ok, a, b = pcall(fn, S, ...)
	if not ok then warn("[Anchor] Дія " .. name .. ": " .. tostring(a)) return false end
	return a, b
end

---------------------------------------------------------------- ВХІД / ВИХІД
local function onCharacter(S, char)
	local root = char:WaitForChild("HumanoidRootPart", 10)
	char:WaitForChild("Humanoid", 10)
	if not root then return end
	task.wait(0.15)
	pcall(function() S.player:RequestStreamAroundAsync(S.spawn.Position, 4) end)
	if char.Parent then char:PivotTo(S.spawn) end
	task.wait(0.4)
	if char.Parent then backAnchor(S) end
end

local function onJoin(player)
	if Sessions[player] then return end
	local index = 1
	while plotsUsed[index] do index += 1 end
	plotsUsed[index] = player
	local S = {
		player = player, userId = player.UserId, plotIndex = index, origin = Config.PlotOrigin(index), bank = {}, dirty = {}, passes = {},
		tokens = 30, lastCall = os.clock(), isOwner = RunService:IsStudio() or (game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId),
	}
	Sessions[player] = S
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	S.leader = {}
	for _, v in ipairs({ { "Cash", "StringValue" }, { "Islands", "IntValue" }, { "Rebirths", "IntValue" } }) do
		local o = Instance.new(v[2])
		o.Name = v[1]
		o.Parent = ls
		S.leader[v[1]] = o
	end
	ls.Parent = player
	for name, id in pairs(Config.GamePasses) do
		if id > 0 then
			local ok, owns = pcall(function() return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id) end)
			S.passes[name] = ok and owns or false
		end
	end
	local data, canSave = loadData(player)
	if not data or not player.Parent then
		plotsUsed[index] = nil
		Sessions[player] = nil
		return
	end
	S.data, S.canSave = data, canSave
	setCash(S, data.cash)
	buildPlot(S)
	local away = data.lastSeen > 0 and math.min(os.time() - data.lastSeen, Config.OfflineHours * 3600) or 0
	if away > 60 then
		local gain = math.floor(totalRate(S) * away * Config.OfflineRate)
		if gain > 0 then
			addCash(S, gain)
			S.offline = { cash = gain, time = away }
		end
	end
	player.CharacterAdded:Connect(function(c) onCharacter(S, c) end)
	if player.Character then task.spawn(onCharacter, S, player.Character) end
	S.ready = true
end

-- клієнт каже "я готовий" → надсилаємо весь стан
Event.OnServerEvent:Connect(function(player, what)
	if what ~= "ready" then return end
	local t = os.clock()
	while player.Parent and not (Sessions[player] and Sessions[player].ready) and os.clock() - t < 60 do task.wait(0.1) end
	local S = Sessions[player]
	if not S or S.greeted or not S.ready then return end
	S.greeted = true
	Event:FireClient(player, "index", S.data.index)
	dirty(S, "core")
	dirty(S, "items")
	flush(S)
	if S.offline then Event:FireClient(player, "offline", S.offline.cash, S.offline.time) end
	if not S.canSave then notify(player, "Saving is off (enable API access in Studio)", "Збереження вимкнено (увімкни API в налаштуваннях)", "bad") end
end)

local function onLeave(player)
	local S = Sessions[player]
	if not S then return end
	Sessions[player] = nil
	if S.data then
		for i = 1, Config.MaxSlots do S.data.cash += S.bank[i] or 0 end
		saveData(S, true)
	end
	if S.folder then S.folder:Destroy() end
	plotsUsed[S.plotIndex] = nil
end
Players.PlayerAdded:Connect(onJoin)
Players.PlayerRemoving:Connect(onLeave)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(onJoin, p) end
game:BindToClose(function()
	local left = 0
	for _, S in pairs(Sessions) do
		if S.data then
			left += 1
			task.spawn(function() saveData(S, true) left -= 1 end)
		end
	end
	local t = os.clock()
	while left > 0 and os.clock() - t < 25 do task.wait(0.1) end
end)
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, id, bought)
	local S = Sessions[player]
	if not (S and bought) then return end
	for name, pass in pairs(Config.GamePasses) do if pass == id then S.passes[name] = true dirty(S, "core") end end
end)

---------------------------------------------------------------- ЦИКЛИ
task.spawn(function() -- гроші островів
	while true do
		local dt = task.wait(1)
		for _, S in pairs(Sessions) do
			if S.ready then
				for i = 1, S.data.slots do
					local rate = slotRate(S, i)
					if rate > 0 then
						S.bank[i] = (S.bank[i] or 0) + rate * dt
						S.moorings[i].pad:SetAttribute("Bank", S.bank[i])
						if hasPass(S, "AutoCollect") or S.data.rebirths >= 3 then collect(S, i) end
					end
				end
			end
		end
	end
end)
task.spawn(function() -- збір ногами + порятунок із хмар + надсилання змін
	while true do
		task.wait(0.15)
		for player, S in pairs(Sessions) do
			if S.ready then
				local char = player.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				if root then
					local pos = root.Position
					if pos.Y < S.origin.Y - 62 then char:PivotTo(S.spawn) root.AssemblyLinearVelocity = Vector3.zero end
					for i = 1, S.data.slots do
						local pad = S.moorings[i].pad
						local d = pos - pad.Position
						if math.abs(d.X) < 4.8 and math.abs(d.Z) < 4.8 and math.abs(d.Y) < 9 then collect(S, i) end
					end
				end
				if S.greeted and next(S.dirty) then flush(S) end
			end
		end
	end
end)
task.spawn(function() -- автозбереження
	while true do
		task.wait(60)
		for _, S in pairs(Sessions) do if S.ready then task.spawn(saveData, S) end end
	end
end)

---------------------------------------------------------------- ШТОРМИ
local stormId = 0
startStorm = function(index)
	stormId += 1
	local my = stormId
	local last = storm
	local def = type(index) == "number" and Config.Storms[index]
	if not def then repeat def = Config.Storms[rng:NextInteger(1, #Config.Storms)] until def ~= last and def.key ~= workspace:GetAttribute("LastStorm") end
	storm = def
	workspace:SetAttribute("StormEnds", workspace:GetServerTimeNow() + Config.StormLength)
	workspace:SetAttribute("Storm", def.key)
	workspace:SetAttribute("LastStorm", def.key)
	task.delay(Config.StormLength, function()
		if stormId ~= my then return end
		storm = nil
		workspace:SetAttribute("Storm", "")
		nextStormAt = os.clock() + Config.StormEvery
		workspace:SetAttribute("NextStorm", workspace:GetServerTimeNow() + Config.StormEvery)
	end)
end
workspace:SetAttribute("Storm", "")
nextStormAt = os.clock() + 75
workspace:SetAttribute("NextStorm", workspace:GetServerTimeNow() + 75)
task.spawn(function()
	while true do
		task.wait(1)
		if not storm and os.clock() >= nextStormAt then startStorm() end
	end
end)

---------------------------------------------------------------- РЕЙТИНГ
task.spawn(function()
	local names = {}
	local function fill(key, ordered, format)
		local ok, page = pcall(function() return ordered:GetSortedAsync(false, 10):GetCurrentPage() end)
		if not ok then return end
		for i = 1, 10 do
			local e, text = page[i], "—"
			if e then
				local id = tonumber(e.key)
				if not names[id] then
					local good, n = pcall(function() return Players:GetNameFromUserIdAsync(id) end)
					names[id] = good and n or "Captain"
				end
				text = i .. ". " .. names[id] .. "  " .. format(e.value)
			end
			boardText[key][i] = text
			for _, S in pairs(Sessions) do if S.boards then S.boards[key][i].Text = text end end
		end
	end
	while true do
		task.wait(8)
		if orderedRich then
			fill("rich", orderedRich, function(v) return "$" .. Config.Short(10 ^ (v / 1e6)) end)
			fill("index", orderedIndex, function(v) return v .. "/" .. Config.TotalIslands end)
		end
		task.wait(100)
	end
end)
print("⚓ Throw an Anchor! Сервер запущено. Островів у грі: " .. Config.TotalIslands)
