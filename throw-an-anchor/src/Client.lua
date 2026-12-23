--!nocheck
-- THROW AN ANCHOR! • Client (LocalScript → StarterPlayer → StarterPlayerScripts)
-- Екран гравця: небо, острови на базі, кидок, випадання, шторми, меню.
local Players, RS, Run, Lighting = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("RunService"), game:GetService("Lighting")
local UIS, Tags, Tween, Debris = game:GetService("UserInputService"), game:GetService("CollectionService"), game:GetService("TweenService"), game:GetService("Debris")
local StarterGui = game:GetService("StarterGui")
local player = Players.LocalPlayer
local Mods = RS:WaitForChild("AnchorModules")
local function mod(n) return require(Mods:WaitForChild(n)) end
local Config, Islands, Harbor, Kit, Reveal, Throw, Storm = mod("Config"), mod("Islands"), mod("Harbor"), mod("Kit"), mod("Reveal"), mod("Throw"), mod("Storm")
local Net = RS:WaitForChild("Net")
local Action, Event = Net:WaitForChild("Action"), Net:WaitForChild("Event")
local uk = player.LocaleId:sub(1, 2) == "uk"
local function L(en, u) return uk and u or en end
local function hex(h) return Color3.fromHex(h) end
local WHITE, INK, FONT = Color3.new(1, 1, 1), hex("0b0d1c"), Enum.Font.FredokaOne
local short = Config.Short

local function new(c, props, parent)
	local o = Instance.new(c)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function call(name, ...)
	local r = table.pack(pcall(Action.InvokeServer, Action, name, ...))
	if not r[1] then warn("[Anchor] " .. tostring(r[2])) return false end
	return table.unpack(r, 2, r.n)
end

---------------------------------------------------------------- СТАН
local core, items, placed, index = nil, {}, {}, {}
local busy = false        -- йде кидок або випадання
local origin = CFrame.new()
local redraw = {}         -- відкриті вікна, які треба оновити

---------------------------------------------------------------- ЗВУК
local SOUND = { beat = "bass.wav", hit = "collide.wav", suck = "swoosh.wav", boom = "impact_explosion_03.mp3", thunder = "impact_explosion_03.mp3", slam = "collide.wav", pop = "button.wav", title = "victory.wav", fizzle = "Rocket whoosh 01.wav",
	swing = "swoosh.wav", throw = "Rocket whoosh 01.wav", gate = "swoosh.wav", coin = "electronicpingshort.wav", splash = "impact_water.mp3", fail = "Kerplunk.wav", tap = "snap.mp3", click = "clickfast.wav", win = "victory.wav", page = "pageturn.wav" }
local lastSound = {}
local soundHome = new("Folder", { Name = "AnchorSounds" }, game:GetService("SoundService"))
local function sound(key, vol, pitch)
	if lastSound[key] and os.clock() - lastSound[key] < 0.05 then return end
	lastSound[key] = os.clock()
	local s = new("Sound", { SoundId = "rbxasset://sounds/" .. (SOUND[key] or "clickfast.wav"), Volume = (vol or 1) * 0.6, PlaybackSpeed = pitch or 1 }, soundHome)
	s:Play()
	Debris:AddItem(s, 6)
end
if Config.MusicId > 0 then new("Sound", { SoundId = "rbxassetid://" .. Config.MusicId, Volume = Config.MusicVolume, Looped = true }, soundHome):Play() end

---------------------------------------------------------------- НЕБО Й СВІТЛО
for _, e in ipairs(Lighting:GetChildren()) do if e:IsA("Sky") or e:IsA("Atmosphere") or e:IsA("PostEffect") then e:Destroy() end end
local cc = new("ColorCorrectionEffect", { Name = "AnchorColor" }, Lighting)
local bloom = new("BloomEffect", { Name = "AnchorBloom", Size = 30, Threshold = 1.15, Intensity = 0.4 }, Lighting)
local world = new("Folder", { Name = "AnchorLocal" }, workspace)
local walls = {}
for i = -1, 1 do -- намальоване небо: три щити далеко позаду всього, завжди навпроти камери
	local p = new("Part", { Name = "Sky", Size = Vector3.new(2048, 2048, 1), Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1 }, world)
	local g = new("SurfaceGui", { Face = Enum.NormalId.Front, CanvasSize = Vector2.new(64, 256), LightInfluence = 0, Adornee = p, MaxDistance = 5000 }, p)
	walls[i + 2] = { p = p, x = i * 2046, grad = new("UIGradient", { Rotation = 90 }, new("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = WHITE }, g)) }
end
local DAY = { hex("1f7fe8"), hex("6cc4ff"), hex("d8f2ff") }
local skyKey = ""
local function paintSky(c)
	local key = c[1]:ToHex() .. c[2]:ToHex() .. c[3]:ToHex()
	if key == skyKey then return end
	skyKey = key
	local K = ColorSequenceKeypoint.new
	local seq = ColorSequence.new({ K(0, c[1]), K(0.28, c[1]), K(0.5, c[2]), K(0.68, c[3]), K(1, c[3]) })
	for _, w in ipairs(walls) do w.grad.Color = seq end
end
local function placeSky(cam)
	local pitch = math.asin(math.clamp(cam.LookVector.Y, -1, 1))
	for _, w in ipairs(walls) do
		w.p.CFrame = cam * CFrame.new(w.x, 0, -940) * CFrame.Angles(0, math.pi, 0)
		w.grad.Offset = Vector2.new(0, busy and 0 or math.clamp(pitch * 0.55, -0.3, 0.3))
	end
end
local function mood(o) -- o: dark, tint, bloom, invert, night
	local dark = o.dark or 0
	Lighting.Brightness = (o.night and 2.1 or 3) * (1 - dark * 0.8)
	local amb = (o.night and hex("8a86b8") or hex("9aa4b8")):Lerp(hex("2a2c44"), math.min(1, dark * 1.1))
	Lighting.Ambient, Lighting.OutdoorAmbient = amb, amb
	Lighting.FogEnd, Lighting.ClockTime = 100000, 9.6
	cc.TintColor = o.tint or WHITE
	local inv = (o.invert or 0) > 0.35
	cc.Saturation, cc.Contrast = inv and -1 or 0.12, inv and -2.6 or 0.08
	bloom.Intensity = o.bloom or 0.4
end

---------------------------------------------------------------- ОСНОВА ІНТЕРФЕЙСУ
local gui = new("ScreenGui", { Name = "AnchorGui", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 20, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
local cine = new("ScreenGui", { Name = "AnchorCinema", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 50, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player.PlayerGui)
local hud = new("Frame", { Name = "Hud", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
local scales = {}
local function autoScale(parent) local s = new("UIScale", {}, parent) table.insert(scales, s) return s end
local function refit()
	local v = workspace.CurrentCamera.ViewportSize
	for _, s in ipairs(scales) do s.Scale = math.clamp(math.min(v.X / 780, v.Y / 640), 0.45, 1.35) end
	local bar = hud:FindFirstChild("StormBar") -- на телефоні сторчма ховаємось під гроші
	if bar then bar.Position = UDim2.new(0.5, 0, 0, v.X < v.Y and 104 or 48) end
end
local function stroke(o, t, c, border) return new("UIStroke", { Thickness = t or 3, Color = c or INK, ApplyStrokeMode = border and Enum.ApplyStrokeMode.Border or Enum.ApplyStrokeMode.Contextual }, o) end
local function round(o, r) new("UICorner", { CornerRadius = UDim.new(0, r or 14) }, o) return o end
local function text(parent, str, x, y, w, h, color, align)
	local t = new("TextLabel", { Position = UDim2.new(x[1], x[2], y[1], y[2]), Size = UDim2.new(w[1], w[2], h[1], h[2]), BackgroundTransparency = 1, Font = FONT, TextScaled = true, TextColor3 = color or WHITE, Text = str, TextXAlignment = align or Enum.TextXAlignment.Center }, parent)
	stroke(t, 2.5)
	return t
end
local function shade(o, c) o.BackgroundColor3 = WHITE local g = o:FindFirstChildOfClass("UIGradient") or new("UIGradient", { Rotation = 90 }, o) g.Color = ColorSequence.new(c:Lerp(WHITE, 0.22), c:Lerp(INK, 0.12)) end
local function button(parent, label, pos, size, color, fn)
	local b = round(new("TextButton", { Position = pos, Size = size, AutoButtonColor = false, Text = "", BorderSizePixel = 0 }, parent), 14)
	shade(b, color)
	stroke(b, 3, INK, true)
	local t = text(b, label, { 0.05, 0 }, { 0.14, 0 }, { 0.9, 0 }, { 0.72, 0 })
	local s = new("UIScale", {}, b)
	b.MouseEnter:Connect(function() Tween:Create(s, TweenInfo.new(0.12), { Scale = 1.06 }):Play() end)
	b.MouseLeave:Connect(function() Tween:Create(s, TweenInfo.new(0.12), { Scale = 1 }):Play() end)
	b.Activated:Connect(function()
		sound("click", 0.6, 1.1)
		s.Scale = 0.88
		Tween:Create(s, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		fn(b, t)
	end)
	return b, t
end

-- повідомлення
local toasts = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 160), Size = UDim2.fromOffset(560, 200), BackgroundTransparency = 1 }, gui)
autoScale(toasts)
new("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center }, toasts)
local TOAST = { good = "7dffb0", bad = "ff8a7a", epic = "ffd84a" }
local function toast(str, kind)
	local t = new("TextLabel", { Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, Font = FONT, TextScaled = true, Text = str, TextColor3 = hex(TOAST[kind] or "ffffff") }, toasts)
	stroke(t, 3)
	local s = new("UIScale", { Scale = 0.3 }, t)
	Tween:Create(s, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	if kind == "epic" then sound("win", 0.6) end
	task.delay(3.4, function()
		Tween:Create(t, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		task.wait(0.4) t:Destroy()
	end)
end

---------------------------------------------------------------- МОДЕЛІ В МЕНЮ
local function envFor(folder, cf)
	return {
		native = Kit.native, sound = sound,
		mesh = function(n, c, neon) Kit.parent = folder local p = Kit.mesh(n, c, neon) return p end,
		set = function(p, f, s) Kit.set(p, cf * f, s) end,
		island = function(info) return Kit.island(info, folder) end,
	}
end
local function viewport(parent, pos, size, bg)
	local v = round(new("ViewportFrame", { Position = pos, Size = size, BackgroundColor3 = bg or hex("8fd0ff"), BorderSizePixel = 0, Ambient = hex("b8c0d8"), LightColor = hex("fff0d8"), LightDirection = Vector3.new(1, -1.4, -1.2) }, parent), 12)
	local cam = new("Camera", { FieldOfView = 36 }, v)
	v.CurrentCamera = cam
	return v, cam
end
local function islandView(parent, pos, size, id, known)
	local info = Islands.get(id)
	local v, cam = viewport(parent, pos, size, hex(info.w.sky[2]))
	local top = 0
	for _, it in ipairs(Kit.island(info, v)) do
		Kit.set(it.part, it.cf, it.size)
		if it.tr then it.part.Transparency = it.tr end
		top = math.max(top, it.cf.Position.Y + it.size.Y / 2)
	end
	local D = 132 + top * 0.9
	cam.CFrame = CFrame.lookAt(Vector3.new(0.4 * D, 0.36 * D, 0.86 * D), Vector3.new(0, top * 0.28 - 6, 0))
	if not known then v.ImageColor3, v.BackgroundColor3 = Color3.new(0, 0, 0), hex("3a4468") end
	return v
end

---------------------------------------------------------------- ВІКНА
local shadeBack = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 5 }, gui)
local current
local function closeWindow()
	if not current then return end
	current.frame:Destroy()
	current, redraw = nil, {}
	shadeBack.Visible = false
end
shadeBack.Activated:Connect(closeWindow)
local function window(title, color, build)
	closeWindow()
	shadeBack.Visible, shadeBack.BackgroundTransparency = true, 0.45
	local f = round(new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(720, 500), BackgroundColor3 = hex("232a4d"), ZIndex = 6, Active = true }, gui), 24)
	stroke(f, 5, INK, true)
	local s = autoScale(f)
	refit()
	local to = s.Scale
	s.Scale = to * 0.6
	Tween:Create(s, TweenInfo.new(0.28, Enum.EasingStyle.Back), { Scale = to }):Play()
	local head = round(new("Frame", { Size = UDim2.new(1, 0, 0, 66), BorderSizePixel = 0 }, f), 24)
	shade(head, color)
	text(head, title, { 0, 20 }, { 0, 12 }, { 1, -110 }, { 0, 42 }, WHITE, Enum.TextXAlignment.Left)
	button(f, "✕", UDim2.new(1, -62, 0, 9), UDim2.fromOffset(48, 48), hex("ff5a5a"), closeWindow)
	local body = new("Frame", { Position = UDim2.fromOffset(16, 78), Size = UDim2.new(1, -32, 1, -92), BackgroundTransparency = 1 }, f)
	current = { frame = f, body = body }
	local mine = current
	local function draw() if current ~= mine then return end body:ClearAllChildren() build(body, draw) end
	redraw = { draw }
	sound("page", 0.6)
	draw()
end
local function scroller(parent, cell, y)
	local s = new("ScrollingFrame", { Position = UDim2.fromOffset(0, y or 0), Size = UDim2.new(1, 0, 1, -(y or 0)), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, parent)
	new("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 12), PaddingBottom = UDim.new(0, 8) }, s)
	new("UIGridLayout", { CellSize = cell, CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, s)
	return s
end
local function card(parent, order, color)
	local c = round(new("Frame", { LayoutOrder = order, BackgroundColor3 = hex("343d6b"), BorderSizePixel = 0 }, parent), 16)
	stroke(c, 3, color or INK, true)
	return c
end
local function buy(ok, why) if ok then sound("coin", 0.8, 1.2) else sound("fail", 0.6) if why == "cash" then toast(L("Not enough money!", "Не вистачає грошей!"), "bad") end end end
local openMenu = {}
local GLOW = {}
for i, a in ipairs(Config.Anchors) do GLOW[i] = a.glow end

function openMenu.Anchors()
	window(L("⚓ ANCHORS", "⚓ ЯКОРІ"), hex("3f8cff"), function(body, draw)
		local s = scroller(body, UDim2.fromOffset(214, 236))
		for i, a in ipairs(Config.Anchors) do
			local own, on = table.find(core.anchors, i), core.anchor == i
			local c = card(s, i, on and hex("ffe14a") or INK)
			local v, cam = viewport(c, UDim2.fromOffset(8, 8), UDim2.new(1, -16, 0, 116), a.a:Lerp(hex("8fd0ff"), 0.55))
			Kit.parent = v
			local m = Kit.mesh("b_anchor" .. i)
			Kit.set(m, CFrame.Angles(0, 0.45, 0), 1)
			cam.CFrame = CFrame.new(0, 0, 25)
			text(c, uk and a.uk or a.en, { 0, 8 }, { 0, 126 }, { 1, -16 }, { 0, 24 })
			text(c, "🍀 x" .. a.luck .. "   🏹 x" .. a.range, { 0, 8 }, { 0, 152 }, { 1, -16 }, { 0, 20 }, hex("a8ffc0"))
			button(c, on and L("EQUIPPED", "У РУЦІ") or own and L("EQUIP", "ВЗЯТИ") or "$" .. short(a.cost), UDim2.new(0, 12, 1, -54), UDim2.new(1, -24, 0, 44), on and hex("8a94b8") or own and hex("3fc66a") or hex("ffb52e"), function()
				if not on then buy(call("anchor", i)) end
			end)
		end
	end)
end
function openMenu.Upgrades()
	window(L("💪 UPGRADES", "💪 ПРОКАЧКА"), hex("ff7a3c"), function(body)
		local s = scroller(body, UDim2.new(1, -4, 0, 92))
		for i, kind in ipairs(Config.UpgradeOrder) do
			local u, lvl = Config.Upgrades[kind], core.up[kind]
			local c = card(s, i)
			text(c, u.icon, { 0, 10 }, { 0, 14 }, { 0, 62 }, { 0, 62 })
			text(c, (uk and u.uk or u.en) .. "  " .. lvl .. "/" .. u.max, { 0, 84 }, { 0, 10 }, { 0, 300 }, { 0, 32 }, u.color, Enum.TextXAlignment.Left)
			text(c, uk and u.duk or u.den, { 0, 84 }, { 0, 44 }, { 0, 300 }, { 0, 22 }, hex("c8d0ee"), Enum.TextXAlignment.Left)
			local bar = round(new("Frame", { Position = UDim2.fromOffset(84, 72), Size = UDim2.fromOffset(300, 9), BackgroundColor3 = INK }, c), 5)
			round(new("Frame", { Size = UDim2.fromScale(math.max(0.02, lvl / u.max), 1), BackgroundColor3 = u.color, BorderSizePixel = 0 }, bar), 5)
			if lvl >= u.max then text(c, "MAX", { 1, -200 }, { 0, 24 }, { 0, 180 }, { 0, 44 }, hex("ffe14a"))
			else
				button(c, "$" .. short(Config.UpgradeCost(kind, lvl)), UDim2.new(1, -272, 0, 20), UDim2.fromOffset(160, 52), hex("3fc66a"), function() buy(call("upgrade", kind, 1)) end)
				button(c, L("MAX", "МАКС"), UDim2.new(1, -102, 0, 20), UDim2.fromOffset(88, 52), hex("ffb52e"), function() buy(call("upgrade", kind, 100)) end)
			end
		end
	end)
end
local bagPage = 1
function openMenu.Bag()
	window(L("🎒 ISLANDS", "🎒 ОСТРОВИ"), hex("3fc66a"), function(body, draw)
		local list = table.clone(items)
		table.sort(list, function(a, b) return Config.Income(a) > Config.Income(b) end)
		local pages = math.max(1, math.ceil(#list / 9))
		bagPage = math.clamp(bagPage, 1, pages)
		button(body, L("⭐ BEST", "⭐ НАЙКРАЩІ"), UDim2.fromOffset(4, 0), UDim2.fromOffset(170, 42), hex("ffb52e"), function() call("best") end)
		button(body, L("SELL ALL COMMON", "ПРОДАТИ ЗВИЧАЙНІ"), UDim2.fromOffset(184, 0), UDim2.fromOffset(230, 42), hex("ff6a5a"), function()
			local sell = {}
			for _, it in ipairs(items) do if Config.RarityOf(it.id) <= 2 and it.s == 1 and not it.x and not it.l and not table.find(placed, it.u) then table.insert(sell, it.u) end end
			local ok, r = call("sell", sell)
			if ok then sound("coin") toast("+$" .. short(r.cash) .. "  (" .. r.n .. ")", "good") else toast(L("Nothing to sell", "Немає чого продати")) end
		end)
		button(body, "◀", UDim2.new(1, -190, 0, 0), UDim2.fromOffset(46, 42), hex("5a6ab0"), function() bagPage -= 1 draw() end)
		text(body, bagPage .. "/" .. pages, { 1, -140 }, { 0, 6 }, { 0, 84 }, { 0, 30 })
		button(body, "▶", UDim2.new(1, -52, 0, 0), UDim2.fromOffset(46, 42), hex("5a6ab0"), function() bagPage += 1 draw() end)
		if #list == 0 then text(body, L("Throw the anchor to catch your first island!", "Кинь якір і злови свій перший острів!"), { 0.1, 0 }, { 0.45, 0 }, { 0.8, 0 }, { 0, 40 }) return end
		local s = scroller(body, UDim2.fromOffset(214, 226), 50)
		for i = (bagPage - 1) * 9 + 1, math.min(#list, bagPage * 9) do
			local it = list[i]
			local r = Islands.RarityInfo[Config.RarityOf(it.id)]
			local on = table.find(placed, it.u)
			local c = card(s, i, r.color)
			islandView(c, UDim2.fromOffset(6, 6), UDim2.new(1, -12, 0, 108), it.id, true)
			text(c, Config.IslandName(it.id, uk), { 0, 8 }, { 0, 116 }, { 1, -16 }, { 0, 24 })
			local mut = it.x and Config.Mutations[it.x]
			text(c, (mut and ((uk and mut.uk or mut.en) .. " ") or "") .. string.rep("★", it.s) .. " x" .. it.m, { 0, 8 }, { 0, 140 }, { 1, -16 }, { 0, 18 }, mut and mut.color or r.color)
			text(c, "$" .. short(Config.Income(it) * Config.RebirthCash(core.rebirths)) .. L("/s", "/с"), { 0, 8 }, { 0, 158 }, { 1, -16 }, { 0, 20 }, hex("8affa0"))
			button(c, on and L("REMOVE", "ЗНЯТИ") or L("PLACE", "ПОСТАВИТИ"), UDim2.new(0, 8, 1, -42), UDim2.fromOffset(112, 34), on and hex("8a94b8") or hex("3fc66a"), function() call("place", it.u) end)
			button(c, it.l and "🔒" or "🔓", UDim2.new(0, 126, 1, -42), UDim2.fromOffset(34, 34), hex("5a6ab0"), function() call("lock", it.u) end)
			button(c, "$", UDim2.new(0, 168, 1, -42), UDim2.fromOffset(34, 34), hex("ff6a5a"), function()
				if on or it.l then toast(L("Remove or unlock it first", "Спершу зніми або розблокуй")) return end
				local ok, got = call("sell", { it.u })
				if ok then sound("coin") toast("+$" .. short(got.cash), "good") end
			end)
		end
	end)
end
local indexWorld = 1
function openMenu.Index()
	local n = 0 for _ in pairs(index) do n += 1 end
	window(L("📖 COLLECTION  ", "📖 КОЛЕКЦІЯ  ") .. n .. "/" .. Config.TotalIslands, hex("9a5cff"), function(body, draw)
		local W = Islands.Worlds[indexWorld]
		local have = 0
		for i = 1, 20 do if index[tostring((indexWorld - 1) * 20 + i)] then have += 1 end end
		button(body, "◀", UDim2.fromOffset(4, 0), UDim2.fromOffset(52, 42), hex("5a6ab0"), function() indexWorld = (indexWorld - 2) % #Islands.Worlds + 1 draw() end)
		text(body, indexWorld .. ". " .. (uk and W.uk or W.en) .. "   " .. have .. "/20" .. (have == 20 and "  +5% 🍀" or ""), { 0, 64 }, { 0, 4 }, { 1, -128 }, { 0, 34 }, hex(W.sky[2]):Lerp(WHITE, 0.4))
		button(body, "▶", UDim2.new(1, -56, 0, 0), UDim2.fromOffset(52, 42), hex("5a6ab0"), function() indexWorld = indexWorld % #Islands.Worlds + 1 draw() end)
		local s = scroller(body, UDim2.fromOffset(157, 148), 50)
		for i = 1, 20 do
			local id = (indexWorld - 1) * 20 + i
			local known = index[tostring(id)]
			local r = Islands.RarityInfo[Islands.Rarity[i]]
			local c = card(s, i, r.color)
			islandView(c, UDim2.fromOffset(5, 5), UDim2.new(1, -10, 0, 92), id, known)
			text(c, known and Config.IslandName(id, uk) or "???", { 0, 6 }, { 0, 99 }, { 1, -12 }, { 0, 22 })
			text(c, uk and r.uk or r.en, { 0, 6 }, { 0, 121 }, { 1, -12 }, { 0, 17 }, r.color)
		end
	end)
end
local reveal -- оголошено нижче
function openMenu.Merge()
	window(L("🌀 MERGE", "🌀 ЗЛИТТЯ"), hex("d04aff"), function(body)
		text(body, L("3 same islands → 1 island with a new star (income x4)", "3 однакові острови → 1 острів з новою зіркою (дохід x4)"), { 0, 6 }, { 0, 0 }, { 1, -12 }, { 0, 26 }, hex("ffd0ff"))
		local groups, order = {}, {}
		for _, it in ipairs(items) do
			if not it.l and it.s < 5 then
				local k = it.id .. ":" .. it.s
				if not groups[k] then groups[k] = { id = it.id, s = it.s, n = 0 } table.insert(order, groups[k]) end
				groups[k].n += 1
			end
		end
		table.sort(order, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.id > b.id end)
		local s = scroller(body, UDim2.fromOffset(214, 200), 34)
		for i = 1, math.min(#order, 12) do
			local g = order[i]
			if g.n < 2 then break end
			local c = card(s, i, Islands.RarityInfo[Config.RarityOf(g.id)].color)
			islandView(c, UDim2.fromOffset(6, 6), UDim2.new(1, -12, 0, 104), g.id, true)
			text(c, Config.IslandName(g.id, uk) .. " " .. string.rep("★", g.s), { 0, 8 }, { 0, 112 }, { 1, -16 }, { 0, 24 })
			button(c, g.n >= 3 and L("MERGE", "ЗЛИТИ") or g.n .. "/3", UDim2.new(0, 12, 1, -54), UDim2.new(1, -24, 0, 44), g.n >= 3 and hex("d04aff") or hex("6a7296"), function()
				if g.n < 3 then return end
				local ok, r = call("merge", g.id, g.s)
				if ok then closeWindow() reveal(r.id, r.m, { short = true }) toast(Config.IslandName(r.id, uk) .. " " .. string.rep("★", r.s) .. "  $" .. short(r.income) .. L("/s", "/с"), "epic") end
			end)
		end
		if #order == 0 or order[1].n < 2 then text(body, L("Collect identical islands first", "Спершу збери однакові острови"), { 0.1, 0 }, { 0.5, 0 }, { 0.8, 0 }, { 0, 34 }) end
	end)
end
function openMenu.Rebirth()
	window(L("🌟 REBIRTH", "🌟 ПЕРЕРОДЖЕННЯ"), hex("ffb52e"), function(body)
		local n = core.rebirths
		local cost = Config.RebirthCost(n)
		text(body, L("Rebirths: ", "Перероджень: ") .. n, { 0, 0 }, { 0, 10 }, { 1, 0 }, { 0, 44 }, hex("ffe14a"))
		text(body, L("Money ", "Гроші ") .. "x" .. Config.RebirthCash(n) .. " → x" .. Config.RebirthCash(n + 1), { 0, 0 }, { 0, 74 }, { 1, 0 }, { 0, 38 }, hex("8affa0"))
		text(body, L("Luck ", "Удача ") .. "x" .. Config.RebirthLuck(n) .. " → x" .. Config.RebirthLuck(n + 1), { 0, 0 }, { 0, 118 }, { 1, 0 }, { 0, 38 }, hex("a8d8ff"))
		text(body, L("You keep islands and anchors. Money, Strength and Luck start over.", "Острови й якорі залишаються. Гроші, Сила та Удача починаються спочатку."), { 0.05, 0 }, { 0, 176 }, { 0.9, 0 }, { 0, 28 })
		if n < 3 then text(body, L("3 rebirths = money collects itself!", "3 переродження = гроші збираються самі!"), { 0.05, 0 }, { 0, 212 }, { 0.9, 0 }, { 0, 28 }, hex("ffd0ff")) end
		local cash = player:GetAttribute("Cash") or 0
		local bar = round(new("Frame", { Position = UDim2.new(0.1, 0, 0, 262), Size = UDim2.new(0.8, 0, 0, 22), BackgroundColor3 = INK }, body), 11)
		round(new("Frame", { Size = UDim2.fromScale(math.clamp(cash / cost, 0.03, 1), 1), BackgroundColor3 = hex("ffb52e"), BorderSizePixel = 0 }, bar), 11)
		button(body, "$" .. short(cost), UDim2.new(0.5, -140, 0, 304), UDim2.fromOffset(280, 66), cash >= cost and hex("3fc66a") or hex("6a7296"), function()
			local ok, why = call("rebirth")
			buy(ok, why)
			if ok then closeWindow() end
		end)
	end)
end
function openMenu.Quests()
	window(L("📜 QUESTS", "📜 ЗАВДАННЯ"), hex("2ec6b0"), function(body, draw)
		for i, q in ipairs(core.quests) do
			local def = Config.Quests[q.i]
			local c = card(body, i)
			c.Position, c.Size = UDim2.fromOffset(4, (i - 1) * 84), UDim2.new(1, -8, 0, 76)
			text(c, string.format(uk and def.uk or def.en, def.goal), { 0, 16 }, { 0, 8 }, { 0, 430 }, { 0, 30 }, WHITE, Enum.TextXAlignment.Left)
			local bar = round(new("Frame", { Position = UDim2.fromOffset(16, 48), Size = UDim2.fromOffset(430, 16), BackgroundColor3 = INK }, c), 8)
			round(new("Frame", { Size = UDim2.fromScale(math.clamp(q.p / def.goal, 0.03, 1), 1), BackgroundColor3 = hex("2ec6b0"), BorderSizePixel = 0 }, bar), 8)
			local done = q.p >= def.goal
			button(c, done and L("CLAIM!", "ЗАБРАТИ!") or q.p .. "/" .. def.goal, UDim2.new(1, -196, 0, 13), UDim2.fromOffset(180, 50), done and hex("ffb52e") or hex("6a7296"), function()
				if not done then return end
				local ok, gain = call("quest", i)
				if ok then sound("win") toast("+$" .. short(gain), "good") end
			end)
		end
		local today = math.floor(os.time() / 86400)
		local can = core.daily.day < today
		button(body, can and L("🎁 DAILY GIFT!", "🎁 ПОДАРУНОК ДНЯ!") or L("🎁 Come back tomorrow", "🎁 Повертайся завтра"), UDim2.fromOffset(4, 262), UDim2.new(1, -8, 0, 58), can and hex("ff5a9a") or hex("6a7296"), function()
			local ok, r = call("daily")
			if ok then sound("win") toast(L("Day ", "День ") .. r.streak .. "  +$" .. short(r.cash), "epic") end
		end)
		local box = round(new("TextBox", { Position = UDim2.fromOffset(4, 338), Size = UDim2.new(1, -210, 0, 54), BackgroundColor3 = hex("141833"), Font = FONT, TextScaled = true, TextColor3 = WHITE, PlaceholderText = L("Enter a code", "Введи код"), Text = "", ClearTextOnFocus = false }, body), 14)
		stroke(box, 3, INK, true)
		button(body, L("REDEEM", "АКТИВУВАТИ"), UDim2.new(1, -196, 0, 338), UDim2.fromOffset(192, 54), hex("3f8cff"), function()
			local ok, r = call("code", box.Text)
			if ok then sound("win") toast("+$" .. short(r), "epic") else sound("fail") toast(r == "used" and L("Code already used", "Код уже використано") or L("Wrong code", "Невірний код"), "bad") end
		end)
	end)
end
local stormTest = 0
function openMenu.Dev() -- лише в Studio або для творця гри
	window("🛠 TEST", hex("6a7296"), function(body)
		local list = {
			{ L("💰 Money", "💰 Гроші"), function() call("dev", "cash") end }, { L("🌩 Next storm", "🌩 Наступний шторм"), function() stormTest = stormTest % #Config.Storms + 1 call("dev", "storm", stormTest) closeWindow() end },
			{ L("🏝 Random island", "🏝 Випадковий острів"), function() call("dev", "island") end }, { L("💪 Max upgrades", "💪 Уся прокачка"), function() call("dev", "max") end },
			{ L("🎬 Reveal: any", "🎬 Випадання: будь-яке"), function() closeWindow() reveal(math.random(1, 360), 5) end }, { L("🎬 Reveal: SECRET", "🎬 Випадання: СЕКРЕТ"), function() closeWindow() reveal(math.random(1, 18) * 20, 9.46) end },
		}
		for i, b in ipairs(list) do button(body, b[1], UDim2.new((i - 1) % 2 * 0.5, 6, 0, math.floor((i - 1) / 2) * 74), UDim2.new(0.5, -12, 0, 62), hex("5a6ab0"), b[2]) end
	end)
end

---------------------------------------------------------------- ГОЛОВНИЙ ЕКРАН
local top = new("Frame", { Position = UDim2.fromOffset(16, 52), Size = UDim2.fromOffset(300, 90), BackgroundTransparency = 1 }, hud)
autoScale(top)
local cashText = text(top, "$0", { 0, 0 }, { 0, 0 }, { 1, 0 }, { 0, 52 }, hex("8affa0"), Enum.TextXAlignment.Left)
local rateText = text(top, "", { 0, 0 }, { 0, 52 }, { 1, 0 }, { 0, 26 }, WHITE, Enum.TextXAlignment.Left)
local stormBar = new("Frame", { Name = "StormBar", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 48), Size = UDim2.fromOffset(420, 62), BackgroundTransparency = 1 }, hud)
autoScale(stormBar)
local stormText = text(stormBar, "", { 0, 0 }, { 0, 0 }, { 1, 0 }, { 0, 34 })
local stormSub = text(stormBar, "", { 0, 0 }, { 0, 34 }, { 1, 0 }, { 0, 22 })
local side = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.52, 0), Size = UDim2.fromOffset(150, 330), BackgroundTransparency = 1 }, hud)
autoScale(side)
local MENU = { { "Bag", "🎒", "3fc66a", "Islands", "Острови" }, { "Upgrades", "💪", "ff7a3c", "Upgrade", "Прокачка" }, { "Anchors", "⚓", "3f8cff", "Anchors", "Якорі" }, { "Index", "📖", "9a5cff", "Index", "Колекція" }, { "Merge", "🌀", "d04aff", "Merge", "Злиття" }, { "Rebirth", "🌟", "ffb52e", "Rebirth", "Нове життя" }, { "Quests", "📜", "2ec6b0", "Quests", "Завдання" }, { "Dev", "🛠", "6a7296", "Test", "Тест" } }
local devButton
for i, m in ipairs(MENU) do
	local b = button(side, m[2], UDim2.fromOffset((i - 1) % 2 * 76, math.floor((i - 1) / 2) * 82), UDim2.fromOffset(66, 60), hex(m[3]), function() if core and not busy then openMenu[m[1]]() end end)
	text(b, L(m[4], m[5]), { -0.1, 0 }, { 1, 0 }, { 1.2, 0 }, { 0, 17 })
	if m[1] == "Dev" then devButton = b b.Visible = false end
end
local startThrow
local bottom = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -26), Size = UDim2.fromOffset(320, 92), BackgroundTransparency = 1 }, hud)
autoScale(bottom)
button(bottom, L("⚓ THROW!", "⚓ КИДАЙ!"), UDim2.fromOffset(0, 0), UDim2.fromOffset(320, 84), hex("ff9a1f"), function() startThrow() end)
local homeButton = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.45, 0), Size = UDim2.fromOffset(70, 70), BackgroundTransparency = 1 }, hud)
autoScale(homeButton)
button(homeButton, "🏠", UDim2.new(), UDim2.fromOffset(66, 60), hex("5a6ab0"), function() call("goto", "home") end)

local shownCash = 0
local function showCash()
	local want = player:GetAttribute("Cash") or 0
	shownCash = math.abs(want - shownCash) < 1 and want or shownCash + (want - shownCash) * 0.25
	cashText.Text = "$" .. short(shownCash)
end

---------------------------------------------------------------- ЕКРАН КІНО (кидок і випадання)
local flash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 5 }, cine)
local barT = new("Frame", { Size = UDim2.fromScale(1, 0), BackgroundColor3 = Color3.new(), BorderSizePixel = 0, ZIndex = 6 }, cine)
local barB = new("Frame", { Size = UDim2.fromScale(1, 0), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = Color3.new(), BorderSizePixel = 0, ZIndex = 6 }, cine)
local function big(y, h, w)
	local l = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, y), Size = UDim2.fromScale(w or 0.9, h), BackgroundTransparency = 1, Font = FONT, TextScaled = true, TextColor3 = WHITE, Text = "", ZIndex = 7 }, cine)
	stroke(l, 4)
	return { l = l, s = new("UIScale", {}, l) }
end
local lines = { rar = big(0.12, 0.055), name = big(0.19, 0.085), mult = big(0.88, 0.1), dist = big(0.12, 0.075), world = big(0.22, 0.085), hint = big(0.74, 0.05), rings = big(0.9, 0.06), hit = big(0.24, 0.13) }
local gauge = round(new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.83), Size = UDim2.fromScale(0.5, 0.034), BackgroundColor3 = INK, Visible = false, ZIndex = 7 }, cine), 20)
stroke(gauge, 5, INK, true)
local fill = round(new("Frame", { Size = UDim2.fromScale(0.5, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 8 }, gauge), 20)
local perfectZone = round(new("Frame", { Position = UDim2.fromScale(0.9, 0), Size = UDim2.fromScale(0.1, 1), BackgroundColor3 = hex("ffe14a"), BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 9 }, gauge), 20)
local quit = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 50), Size = UDim2.fromOffset(60, 60), BackgroundTransparency = 1, Visible = false, ZIndex = 9 }, cine)
autoScale(quit)
local quitNow = false
button(quit, "✕", UDim2.new(), UDim2.fromOffset(56, 56), hex("ff5a5a"), function() quitNow = true end)
local function put(line, str, color, k) line.l.Text = str or "" line.l.Visible = (k or 1) > 0.02 and str ~= nil line.s.Scale = math.max(0.01, k or 1) if color then line.l.TextColor3 = color end end
local function clearLines() for _, l in pairs(lines) do l.l.Visible = false end gauge.Visible, quit.Visible = false, false end
clearLines()
local function lens(o)
	local cam = workspace.CurrentCamera
	local v = cam.ViewportSize
	local tall = v.Y > v.X
	cam.FieldOfView = math.clamp(tall and math.min(o.fov * 1.42, math.max(90, o.fov)) or o.fov, 20, 110)
	flash.BackgroundTransparency = 1 - math.min(1, o.flash)
	barT.Size, barB.Size = UDim2.fromScale(1, 0.075 * o.bars), UDim2.fromScale(1, 0.075 * o.bars)
end
local controls
local function cinema(on)
	busy = on
	hud.Visible, toasts.Visible = not on, not on
	local cam = workspace.CurrentCamera
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, not on) end)
	pcall(function()
		controls = controls or require(player:WaitForChild("PlayerScripts", 2):WaitForChild("PlayerModule", 2)):GetControls()
		if on then controls:Disable() else controls:Enable() end
	end)
	for _, pr in ipairs(Tags:GetTagged("LocPrompt")) do pr.Enabled = not on end
	if on then closeWindow() cam.CameraType = Enum.CameraType.Scriptable
	else
		clearLines()
		flash.BackgroundTransparency, barT.Size, barB.Size = 1, UDim2.fromScale(1, 0), UDim2.fromScale(1, 0)
		cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, 70
	end
end

-- анімація випадання
function reveal(id, m, opts)
	opts = opts or {}
	if not opts.inside then if busy then return end cinema(true) end
	local folder = new("Folder", { Name = "Reveal" }, world)
	local base = CFrame.new(origin.Position.X, 4000, 0)
	local ok, rv = pcall(Reveal.new, id, envFor(folder, base), { mult = m })
	if ok then
		local info, done = rv.info, false
		local r = Islands.RarityInfo[rv.r]
		local W = { hex(info.w.sky[1]), hex(info.w.sky[2]), hex(info.w.sky[3]) }
		local N = { hex("04050f"), hex("0b0d24"), hex("1a1c48") }
		clearLines()
		local conn = Run.RenderStepped:Connect(function(dt)
			local good, e = pcall(function()
				if rv:step(dt) then done = true end
				local o = rv.out
				local cam = workspace.CurrentCamera
				cam.CFrame = base * o.cam
				lens(o)
				paintSky({ N[1]:Lerp(W[1], o.sky), N[2]:Lerp(W[2], o.sky), N[3]:Lerp(W[3], o.sky) })
				placeSky(cam.CFrame)
				mood({ dark = o.dark, tint = o.tint, bloom = o.bloom, invert = o.invert, night = info.w.night })
				put(lines.rar, uk and r.uk or r.en, r.color, o.title)
				put(lines.name, uk and info.uk or info.en, WHITE, o.title)
				if m and o.mult > 0 then
					local k = 1 - (1 - o.mult) ^ 3
					put(lines.mult, ("x%.2f"):format(1 + (m - 1) * k), o.mult >= 1 and hex("ffe14a") or WHITE, 0.75 + 0.35 * k + 0.25 * math.sin(math.min(1, o.mult) * math.pi))
				end
			end)
			if not good then warn("[Anchor] випадання: " .. tostring(e)) done = true end
		end)
		repeat task.wait() until done
		conn:Disconnect()
	else warn("[Anchor] випадання: " .. tostring(rv)) end
	folder:Destroy()
	if not opts.inside then cinema(false) end
end

---------------------------------------------------------------- КИДОК ЯКОРЯ
local T -- поточний кидок
local function onPress()
	if not T then return end
	if T.st == "aim" then T:release()
	elseif T.st == "hook" then
		if T.t >= T.hookT and not T.hookHit then
			local r = T:press()
			T.label, T.labelAt = r == 2 and L("PERFECT!", "ІДЕАЛЬНО!") or r == 1 and L("GOOD", "ДОБРЕ") or L("MISS", "ПОВЗ"), T.real
			T.labelColor = r == 2 and hex("ffe14a") or r == 1 and hex("7dffb0") or hex("ff8a7a")
		end
	elseif T.st == "tug" then T:tap() end
end
local held = {}
UIS.InputBegan:Connect(function(i, eaten)
	held[i.KeyCode] = true
	if not T or (eaten and i.UserInputType ~= Enum.UserInputType.Touch) then return end
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch or i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.ButtonA or i.KeyCode == Enum.KeyCode.ButtonR2 then
		if i.Position.X > workspace.CurrentCamera.ViewportSize.X - 110 and i.Position.Y < 140 and T.st == "aim" and i.UserInputType ~= Enum.UserInputType.Keyboard then return end
		onPress()
	end
end)
UIS.InputEnded:Connect(function(i) held[i.KeyCode] = nil end)
UIS.InputChanged:Connect(function(i)
	if not T then return end
	if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
		T.steer = math.clamp((i.Position.X / workspace.CurrentCamera.ViewportSize.X - 0.5) * 2.6, -1, 1)
	elseif i.KeyCode == Enum.KeyCode.Thumbstick1 then T.steer = i.Position.X end
end)

local function pop(t) return t < 0.18 and t / 0.18 * 1.2 or t < 1.3 and 1 + 0.2 * math.exp(-(t - 0.18) * 9) or math.max(0, 1 - (t - 1.3) * 5) end
function startThrow()
	if busy or not core then return end
	if #items >= Config.InventoryCap + core.slots then toast(L("Storage is full! Sell or merge islands", "Склад повний! Продай або злий острови"), "bad") return end
	call("goto", "pier")
	cinema(true)
	quitNow = false
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local folder = new("Folder", { Name = "Throw" }, world)
	local result, got
	local ok, err = pcall(function()
		T = Throw.new(envFor(folder, origin), { anchor = core.anchor, glow = GLOW[core.anchor], launch = Harbor.Launch, speed = Config.WinchSpeed(core.up.winch) })
	end)
	if not ok then warn("[Anchor] кидок: " .. tostring(err)) T = nil folder:Destroy() cinema(false) return end
	local me, asked, hooked, done = T, false, false, false
	local stand = origin * CFrame.new(Harbor.Launch + Vector3.new(0, 3.4, 0))
	if root then root.Anchored = true end
	local conn = Run.RenderStepped:Connect(function(dt)
		local good, e = pcall(function()
			local kx = ((held[Enum.KeyCode.D] or held[Enum.KeyCode.Right]) and 1 or 0) - ((held[Enum.KeyCode.A] or held[Enum.KeyCode.Left]) and 1 or 0)
			if kx ~= 0 then me.steer = kx end
			result = me:step(dt) or result
			local o, st = me.out, me.st
			if root and root.Parent then root.CFrame = stand * CFrame.Angles(0, (st == "aim" or st == "ready") and -(o.spin or 0) or 0, 0) end
			local cam = workspace.CurrentCamera
			cam.CFrame = origin * o.cam
			lens(o)
			local s = o.sky
			paintSky(s and { DAY[1]:Lerp(s[1], o.skyK), DAY[2]:Lerp(s[2], o.skyK), DAY[3]:Lerp(s[3], o.skyK) } or DAY)
			placeSky(cam.CFrame)
			mood(o)
			-- підказки
			gauge.Visible = st == "aim" or st == "ready" or st == "tug"
			perfectZone.Visible = st == "aim" or st == "ready"
			quit.Visible = st == "aim"
			put(lines.hint, st == "aim" and L("TAP AT FULL POWER!", "ТИСНИ НА ПОВНІЙ СИЛІ!") or st == "tug" and L("TAP FAST!", "ТИСНИ ШВИДКО!") or nil, WHITE, st == "tug" and 1.1 + 0.08 * math.sin(me.real * 14) or 1)
			local v = st == "tug" and me.p or o.power
			fill.Size = UDim2.fromScale(math.clamp(v, 0.03, 1), 1)
			fill.BackgroundColor3 = st == "tug" and (v > 0.7 and hex("5fe07a") or v > 0.3 and hex("ffd23a") or hex("ff5a4a")) or (v > 0.9 and hex("ffe14a") or v > 0.6 and hex("ff9a3a") or hex("5fe07a"))
			local fly = st == "fly"
			put(lines.dist, fly and math.floor((o.prog or 0) * me.dist) .. L(" m", " м") or nil)
			if fly and o.world then local w = Islands.Worlds[o.world] put(lines.world, uk and w.uk or w.en, hex("ffe98a"), pop(me.t - o.worldAt)) else put(lines.world) end
			put(lines.rings, fly and o.rings and "◎ " .. o.rings or nil, hex("ffd23a"), 1 + 0.35 * math.exp(-(me.t - (o.ringAt or 0)) * 7))
			if (st == "hook" or st == "wait") and me.label and me.real - me.labelAt < 0.8 then put(lines.hit, me.label, me.labelColor, pop((me.real - me.labelAt) * 1.6 + 0.08))
			elseif o.hook then put(lines.hit, L("HIT ", "УДАР ") .. o.hook.i .. "/3", WHITE, 0.55) else put(lines.hit) end
			if st == "aim" and quitNow then done = true end
			-- розмова з сервером
			if st == "ready" and not asked then
				asked = true
				task.spawn(function()
					local fine, r = call("throw", me.q)
					if fine then me.dist = r.dist me:go({ dist = r.dist / Config.ZoneLength, rings = r.rings, seed = r.seed }) else done = true end
				end)
			elseif st == "wait" and not hooked then
				hooked = true
				task.spawn(function()
					task.wait(0.45)
					local fine, r = call("hook", me.hits, me.perfects, me.ringsGot)
					if fine then got = r me:bite({ id = r.id, ratio = r.tug, color = Islands.RarityInfo[Config.RarityOf(r.id)].color }) else done = true end
				end)
			end
		end)
		if not good then warn("[Anchor] кидок: " .. tostring(e)) done = true end
	end)
	repeat task.wait() until done or result
	T = nil
	conn:Disconnect()
	me:destroy()
	folder:Destroy()
	if root and root.Parent then root.CFrame = stand root.Anchored = false end
	clearLines()
	if got then
		local win = result == "win"
		local fine, r = call("reel", win)
		if win and fine then
			reveal(got.id, got.m, { inside = true })
			cinema(false)
			local mut = got.x and Config.Mutations[got.x]
			toast((mut and ((uk and mut.uk or mut.en) .. " ") or "") .. Config.IslandName(got.id, uk) .. "  $" .. short(got.income) .. L("/s", "/с"), "epic")
			if r.isNew then toast(L("NEW island in your collection!", "НОВИЙ острів у колекції!"), "good") end
			if not r.slot then toast(L("No free mooring: the island is in your bag", "Немає вільного місця: острів у сумці")) end
		else
			cinema(false)
			toast(L("The chain slipped... try again!", "Ланцюг зірвався... спробуй ще!"), "bad")
			if fine then toast("+$" .. short(r.coins), "good") end
		end
	else cinema(false) end
end

---------------------------------------------------------------- ОСТРОВИ НА БАЗАХ
local shown = {} -- [мітка] = { folder, ... }
local function tagIsland(mark)
	if shown[mark] then return end
	local e = { mark = mark }
	shown[mark] = e
end
local function dropIsland(mark) local e = shown[mark] shown[mark] = nil if e and e.folder then e.folder:Destroy() end end
Tags:GetInstanceAddedSignal("PlacedIsland"):Connect(tagIsland)
Tags:GetInstanceRemovedSignal("PlacedIsland"):Connect(dropIsland)
for _, m in ipairs(Tags:GetTagged("PlacedIsland")) do tagIsland(m) end
local function billboard(parent, adornee, size, offset, dist)
	local b = new("BillboardGui", { Size = size, StudsOffsetWorldSpace = offset, MaxDistance = dist, LightInfluence = 0, Adornee = adornee }, parent)
	return b
end
local function buildIsland(e)
	local m = e.mark
	local id, star = m:GetAttribute("Island"), m:GetAttribute("Star") or 1
	if not id then return end
	local mine = m:GetAttribute("Owner") == player.UserId
	local f = new("Folder", { Name = "Island" }, world)
	e.folder = f
	local s = Harbor.IslandScale * (1 + 0.06 * (star - 1))
	local info = Islands.get(id)
	e.parts, e.top = {}, 0
	local body = new("Model", { Name = "Body" }, f)
	for _, it in ipairs(Kit.island(info, body)) do
		local cf, size = m.CFrame * (CFrame.new(it.cf.Position * s) * it.cf.Rotation), it.size * s
		Kit.set(it.part, cf, size)
		if it.tr then it.part.Transparency = it.tr end
		e.top = math.max(e.top, (it.cf.Position.Y + it.size.Y / 2) * s)
		if mine then table.insert(e.parts, { p = it.part, cf = it.cf, size = it.size * s, s = s, d = Vector3.new(it.cf.Position.X, 0, it.cf.Position.Z).Magnitude }) end
	end
	-- ланцюг до гавані
	local plot = m.CFrame.Position - Harbor.Slots[m:GetAttribute("Slot")].pos
	local pts = Harbor.chain(m:GetAttribute("Slot"), Harbor.Slots[m:GetAttribute("Slot")].near and 9 or 17)
	Kit.parent = f
	for i = 1, #pts - 1 do
		local a, b = plot + pts[i], plot + pts[i + 1]
		local p = Kit.mesh("fxlink", hex("8a96a8"), false)
		p.CastShadow = false
		Kit.set(p, CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(math.pi / 2, i % 2 * math.pi / 2, 0), Vector3.new(3, (b - a).Magnitude * 0.62, 3))
	end
	local mut = m:GetAttribute("Mut")
	local def = mut and Config.Mutations[mut]
	if def then e.high = new("Highlight", { Adornee = body, FillColor = def.color, FillTransparency = 0.62, OutlineColor = def.color:Lerp(WHITE, 0.4), OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.Occluded }, f) e.rainbow = mut == "rainbow" or mut == "galaxy" end
	local r = Islands.RarityInfo[Config.RarityOf(id)]
	local b = billboard(f, m, UDim2.fromScale(26, 9), Vector3.new(0, e.top + 7, 0), 330)
	text(b, uk and r.uk or r.en, { 0, 0 }, { 0, 0 }, { 1, 0 }, { 0.24, 0 }, r.color)
	text(b, (def and ((uk and def.uk or def.en) .. " ") or "") .. (uk and info.uk or info.en), { 0, 0 }, { 0.24, 0 }, { 1, 0 }, { 0.4, 0 }, def and def.color or WHITE)
	e.money = text(b, "", { 0, 0 }, { 0.66, 0 }, { 1, 0 }, { 0.32, 0 }, hex("8affa0"))
	local function money()
		local c = m:GetAttribute("Combo") or 0
		e.money.Text = string.rep("★", star) .. " $" .. short(m:GetAttribute("Income") or 0) .. L("/s", "/с") .. (c > 0 and "  🔗+" .. math.floor(c * Config.ComboBonus * 100 + 0.5) .. "%" or "")
	end
	money()
	m:GetAttributeChangedSignal("Income"):Connect(money)
	m:GetAttributeChangedSignal("Combo"):Connect(money)
	local born = m:GetAttribute("Born") or 0
	if mine and workspace:GetServerTimeNow() - born < 40 and not e.old then e.born = -1 end -- новий острів «виростає», коли гравець його побачить
end
task.spawn(function() -- будуємо по одному, щоб гра не смикалась; дуже далекі прибираємо
	while true do
		local eye = workspace.CurrentCamera.CFrame.Position
		for mark, e in pairs(shown) do
			if not busy then
				local d = (mark.Position - eye).Magnitude
				if not e.folder and d < 760 then
					local ok, err = pcall(buildIsland, e)
					if not ok then warn("[Anchor] острів: " .. tostring(err)) end
					task.wait()
				elseif e.folder and d > 940 then e.folder:Destroy() e.folder, e.parts, e.born, e.high, e.old = nil, nil, nil, nil, true end
			end
		end
		task.wait(0.25)
	end
end)

---------------------------------------------------------------- ПЛИТКИ ГРОШЕЙ, НАПИСИ
local function padLabel(pad)
	if pad:GetAttribute("Owner") ~= player.UserId then return end
	local b = billboard(pad, pad, UDim2.fromScale(9, 2.6), Vector3.new(0, 4.4, 0), 120)
	local t = text(b, "", { 0, 0 }, { 0, 0 }, { 1, 0 }, { 1, 0 }, hex("8affa0"))
	local function show()
		if pad:GetAttribute("Locked") then t.Text, t.TextColor3 = "🔒 $" .. short(pad:GetAttribute("Cost") or 0), hex("ffd0a0")
		else local v = pad:GetAttribute("Bank") or 0 t.Text, t.TextColor3 = v >= 1 and "$" .. short(v) or "", hex("8affa0") end
	end
	show()
	for _, k in ipairs({ "Locked", "Cost", "Bank" }) do pad:GetAttributeChangedSignal(k):Connect(show) end
end
Tags:GetInstanceAddedSignal("CollectPad"):Connect(padLabel)
for _, p in ipairs(Tags:GetTagged("CollectPad")) do padLabel(p) end
local function localize(o)
	local s = o:GetAttribute(uk and "Uk" or "En")
	if not s then return end
	if o:IsA("ProximityPrompt") then
		o.ActionText = s
		local pad = o.Parent
		local owner = pad and pad:GetAttribute("Owner")
		if owner and owner ~= player.UserId then o.Enabled = false o.MaxActivationDistance = 0 end
	else o.Text = s end
end
for _, tag in ipairs({ "LocText", "LocPrompt" }) do
	Tags:GetInstanceAddedSignal(tag):Connect(function(o) task.defer(localize, o) end)
	for _, o in ipairs(Tags:GetTagged(tag)) do localize(o) end
end
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(pr)
	if busy or not core then return end
	if pr.Name == "BuySlot" then buy(call("buySlot")) return end
	local st = pr.Parent and pr.Parent:GetAttribute("Station")
	if st == "Throw" then startThrow() elseif st and openMenu[st] then openMenu[st]() end
end)

---------------------------------------------------------------- ПОДІЇ СЕРВЕРА
local function refresh() for _, fn in ipairs(redraw) do fn() end end
local on = {}
function on.core(c)
	core = c
	origin = CFrame.new(Config.PlotOrigin(c.plot))
	rateText.Text = "+$" .. short(c.rate) .. L("/s", "/с")
	devButton.Visible = c.owner == true
	refresh()
end
function on.items(list, where) items, placed = list, where refresh() end
function on.index(list) index = list end
function on.indexAdd(key) index[key] = 1 end
function on.notify(en, u, kind) toast(L(en, u), kind) end
function on.collect(slot, v)
	sound("coin", 0.5, 1 + math.random() * 0.2)
	local s = Harbor.Slots[slot]
	local folder = new("Folder", {}, world)
	Kit.parent = folder
	local from = origin * (s.pad + Vector3.new(0, 1, 0))
	local list = {}
	for i = 1, 7 do local p = Kit.mesh("d_coin") table.insert(list, { p = p, a = i * 0.9, s = Kit.native("d_coin") * (1.7 / Kit.native("d_coin").X) }) end
	local t0 = os.clock()
	local conn conn = Run.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if t > 0.75 or not root then conn:Disconnect() folder:Destroy() return end
		for i, c in ipairs(list) do
			local k = math.clamp(t / 0.6 - i * 0.03, 0, 1)
			local at = (from + Vector3.new(math.cos(c.a) * 5 * math.sin(k * math.pi), 9 * math.sin(k * math.pi), math.sin(c.a) * 5 * math.sin(k * math.pi))):Lerp(root.Position, k * k)
			Kit.set(c.p, CFrame.new(at) * CFrame.Angles(t * 12, c.a, 0), c.s * (1 - k * 0.6))
		end
	end)
end
function on.offline(cash, time) toast(L("While you were away: ", "Поки тебе не було: ") .. "+$" .. short(cash), "epic") end
function on.announce(who, id, x)
	local mut = x and Config.Mutations[x]
	toast("🌟 " .. who .. ": " .. (mut and ((uk and mut.uk or mut.en) .. " ") or "") .. Config.IslandName(id, uk) .. "!", "epic")
end
function on.rebirth(who, n) toast("🌟 " .. who .. L(" reborn! x", " переродився! x") .. n, "epic") end
function on.otherThrow(who, dist, anchor, from) -- бачимо, як кидають сусіди
	if busy or typeof(from) ~= "Vector3" then return end
	local folder = new("Folder", {}, world)
	Kit.parent = folder
	local ok, p = pcall(Kit.mesh, "b_anchor" .. anchor)
	if not ok then folder:Destroy() return end
	local a0, a1 = new("Attachment", { Position = Vector3.new(0, 3, 0) }, p), new("Attachment", { Position = Vector3.new(0, -3, 0) }, p)
	new("Trail", { Attachment0 = a0, Attachment1 = a1, Lifetime = 0.8, LightEmission = 1, Color = ColorSequence.new(GLOW[anchor] or WHITE), Transparency = NumberSequence.new(0.2, 1) }, p)
	local t0 = os.clock()
	local conn conn = Run.RenderStepped:Connect(function()
		local k = (os.clock() - t0) / 2.6
		if k >= 1 then conn:Disconnect() folder:Destroy() return end
		Kit.set(p, CFrame.new(from + Harbor.Launch + Vector3.new(0, 10 + 90 * math.sin(k * 2.6), -900 * k)) * CFrame.Angles(k * 30, 0, 0), 1)
	end)
end
Event.OnClientEvent:Connect(function(what, ...) if on[what] then on[what](...) end end)

---------------------------------------------------------------- ШТОРМ І ЩОСЕКУНДНЕ ЖИТТЯ
local storm, stormFolder, stormKey
local function stormDef(key) for _, s in ipairs(Config.Storms) do if s.key == key then return s end end end
local function stormChanged()
	local key = workspace:GetAttribute("Storm") or ""
	if key ~= "" and key ~= stormKey then
		if storm then storm:destroy() stormFolder:Destroy() storm = nil end
		stormKey = key
		local d = stormDef(key)
		if d then toast("🌩 " .. L(d.en, d.uk) .. " 🌩", "epic") toast(L(d.den, d.duk)) end
	elseif key == "" then stormKey = nil end
end
workspace:GetAttributeChangedSignal("Storm"):Connect(stormChanged)
stormChanged()
local sea = {}
task.defer(function() -- море хмар під гаванню
	Kit.parent = new("Folder", { Name = "Sea" }, world)
	for i = 1, 34 do
		local p = Kit.mesh("k_cloud_big", hex("eef8ff"))
		p.CastShadow = false
		local a, r = i * 2.399, 70 + i * 13
		table.insert(sea, { p = p, a = a, r = r, y = -118 - i % 5 * 9, s = 60 + i % 7 * 14 })
	end
end)
local clock = 0
Run.RenderStepped:Connect(function(dt)
	local cam = workspace.CurrentCamera
	clock += dt
	showCash()
	if busy then
		if stormFolder then stormFolder:Destroy() stormFolder, storm = nil, nil end
		return
	end
	local o = {}
	if stormKey and not storm and core then -- шторм повертається і після кидка
		stormFolder = new("Folder", { Name = "Storm" }, world)
		local ok, s = pcall(Storm.new, stormKey, envFor(stormFolder, origin))
		if ok then storm = s else warn("[Anchor] шторм: " .. tostring(s)) stormKey = nil end
	end
	local sky = DAY
	if storm then
		local ok, gone = pcall(storm.step, storm, dt, origin:PointToObjectSpace(cam.CFrame.Position), stormKey ~= nil)
		if not ok or gone then
			if not ok then warn("[Anchor] шторм: " .. tostring(gone)) stormKey = nil end
			storm:destroy() stormFolder:Destroy() storm, stormFolder = nil, nil
		else
			local s = storm.out
			sky = { DAY[1]:Lerp(s.sky[1], s.k), DAY[2]:Lerp(s.sky[2], s.k), DAY[3]:Lerp(s.sky[3], s.k) }
			o = { dark = s.dark * s.k, tint = WHITE:Lerp(s.tint, s.k), bloom = 0.4 + s.flash }
			flash.BackgroundTransparency = 1 - math.min(0.45, s.flash)
			if s.shake > 0.05 then cam.CFrame *= CFrame.Angles(math.sin(clock * 41) * 0.003 * s.shake, math.sin(clock * 53) * 0.003 * s.shake, 0) end
		end
	else flash.BackgroundTransparency = 1 end
	paintSky(sky)
	placeSky(cam.CFrame)
	mood(o)
	for i, c in ipairs(sea) do
		if (i + math.floor(clock * 60)) % 3 == 0 then
			local a = c.a + clock * 0.012
			Kit.set(c.p, origin * CFrame.new(math.cos(a) * c.r, c.y + math.sin(clock * 0.5 + i) * 2, math.sin(a) * c.r) * CFrame.Angles(0, -a, 0), Kit.native("k_cloud_big") * (c.s / Kit.native("k_cloud_big").X))
			c.p.Color = WHITE
		end
	end
	for _, e in pairs(shown) do
		if e.rainbow and e.high then e.high.FillColor = Color3.fromHSV(clock * 0.2 % 1, 0.65, 1) end
		if e.born and e.parts then -- острів виростає на своєму місці
			if e.born < 0 then e.born = clock sound("boom", 0.7, 1.3) end
			local t = clock - e.born
			for _, q in ipairs(e.parts) do
				local k = math.clamp((t - q.d / 70) / 0.8, 0, 1)
				local g = k <= 0 and 0.02 or k >= 1 and 1 or 2 ^ (-9 * k) * math.sin((k * 10 - 0.75) * 2.094) + 1
				Kit.set(q.p, e.mark.CFrame * (CFrame.new(q.cf.Position * q.s * Vector3.new(1, g, 1)) * q.cf.Rotation), q.size * math.max(g, 0.02))
			end
			if t > 1.8 then e.born = nil end
		end
	end
end)
task.spawn(function()
	while true do
		local now = workspace:GetServerTimeNow()
		local key = workspace:GetAttribute("Storm") or ""
		local function clockText(s) s = math.max(0, math.floor(s)) return ("%d:%02d"):format(s // 60, s % 60) end
		if key ~= "" then
			local d = stormDef(key)
			stormText.Text, stormText.TextColor3 = L(d.en, d.uk), d.color
			stormSub.Text = "🍀 x" .. d.luck .. "   " .. clockText((workspace:GetAttribute("StormEnds") or now) - now)
		else
			stormText.Text = ""
			stormSub.Text = L("Next storm in ", "Шторм через ") .. clockText((workspace:GetAttribute("NextStorm") or now) - now)
		end
		refit()
		task.wait(0.5)
	end
end)
refit()
task.defer(function()
	local ok, miss = pcall(Kit.missing)
	if not ok then toast(L("Models are missing! See the instructions", "Немає моделей! Дивись інструкцію"), "bad") warn("[Anchor] " .. tostring(miss))
	elseif #miss > 0 then toast(L("Missing models: ", "Бракує моделей: ") .. #miss, "bad") warn("[Anchor] бракує моделей: " .. table.concat(miss, ", ", 1, math.min(8, #miss)))
	else print("[Anchor] усі моделі на місці ✅") end
end)
Event:FireServer("ready")
