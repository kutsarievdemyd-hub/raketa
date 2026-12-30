--!nocheck
-- THROW AN ANCHOR! • Client (LocalScript → StarterPlayer → StarterPlayerScripts)
-- Екран гравця: небо, острови на базі, кидок, випадання, шторми, меню.
local Players, RS, Run, Lighting = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("RunService"), game:GetService("Lighting")
local UIS, Tags, Tween, Debris = game:GetService("UserInputService"), game:GetService("CollectionService"), game:GetService("TweenService"), game:GetService("Debris")
local StarterGui = game:GetService("StarterGui")
local player = Players.LocalPlayer
local Mods = RS:WaitForChild("AnchorModules")
local function mod(n) return require(Mods:WaitForChild(n)) end
local Config, Islands, Harbor, Kit, Reveal, Throw, Storm, Map, Show = mod("Config"), mod("Islands"), mod("Harbor"), mod("Kit"), mod("Reveal"), mod("Throw"), mod("Storm"), mod("Map"), mod("Show")
local Net = RS:WaitForChild("Net")
local Action, Event = Net:WaitForChild("Action"), Net:WaitForChild("Event")
local function hex(h) return Color3.fromHex(h) end
local WHITE, INK, FONT = Color3.new(1, 1, 1), hex("0b0d1c"), Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy, Enum.FontStyle.Italic)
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
local weak = UIS.TouchEnabled and not UIS.KeyboardEnabled -- на телефоні менше дрібниць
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
	local f = new("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = WHITE }, g)
	walls[i + 2] = { p = p, x = i * 2046, g = g, f = f, grad = new("UIGradient", { Rotation = 90 }, f) }
end
local function showSky(k) for _, w in ipairs(walls) do w.g.Enabled = k > 0.01 w.f.BackgroundTransparency = 1 - math.clamp(k, 0, 1) end end
-- справжнє небо Roblox над картою: колір серпанку змінюється разом із зоною
new("Sky", { Name = "AnchorSky", SunAngularSize = 14 }, Lighting)
local air = new("Atmosphere", { Name = "AnchorAir", Density = 0.27, Offset = 0.1, Haze = 1.4, Glare = 0.2, Color = hex("bfe6ff"), Decay = hex("7fb4e8") }, Lighting)
local rays = new("SunRaysEffect", { Name = "AnchorRays", Intensity = 0.07, Spread = 0.7 }, Lighting)
local depth = new("DepthOfFieldEffect", { Name = "AnchorDepth", FarIntensity = 0.16, NearIntensity = 0, FocusDistance = 60, InFocusRadius = 130, Enabled = not weak }, Lighting)
Lighting.GlobalShadows, Lighting.ShadowSoftness = true, 0.18
Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = 1, 1
Lighting.ColorShift_Top, Lighting.ExposureCompensation = hex("fff0d0"), 0.08
local worldNight = false
local function zoneAir(zone, k) -- zone = nil: над базою
	local w = zone and Islands.Worlds[zone]
	local a, b = hex("bfe6ff"), hex("7fb4e8")
	if w then a, b = hex(w.sky[3]), hex(w.sky[2]) end
	air.Color, air.Decay = air.Color:Lerp(a, k), air.Decay:Lerp(b, k)
	air.Haze += ((zone and zone > 1 and 2.4 or 1.4) - air.Haze) * k
	worldNight = w ~= nil and w.night == true
end
local DAY = { hex("0f62f0"), hex("35a8ff"), hex("bfe8ff") }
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
local Fx = mod("Fx")
local function sceneSky(o, cam) -- темне кольорове небо великих сцен поверх справжнього
	local k = o.skyC and o.skyK or 0
	showSky(k)
	if k > 0.01 then paintSky(Fx.night(o.skyC)) placeSky(cam.CFrame) end
end
local function mood(o) -- o: dark, tint, bloom, invert, night
	local dark = o.dark or 0
	Lighting.Brightness = (o.night and 2.1 or 3) * (1 - dark * 0.8)
	local amb = (o.night and hex("8a86b8") or hex("9aa4b8")):Lerp(hex("2a2c44"), math.min(1, dark * 1.1))
	Lighting.Ambient, Lighting.OutdoorAmbient = amb, amb
	Lighting.FogEnd, Lighting.ClockTime = 100000, o.midnight and 0 or 9.6
	cc.TintColor = o.tint or WHITE
	local inv = (o.invert or 0) > 0.35
	cc.Saturation, cc.Contrast = inv and -1 or 0.34, inv and -2.6 or 0.12
	bloom.Intensity = o.bloom or 0.4
	rays.Enabled = not o.night
end

---------------------------------------------------------------- ОСНОВА ІНТЕРФЕЙСУ
local gui = new("ScreenGui", { Name = "AnchorGui", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 20, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
local cine = new("ScreenGui", { Name = "AnchorCinema", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 50, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player.PlayerGui)
local hud = new("Frame", { Name = "Hud", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
local scales = {}
local wide = {}
local function autoScale(parent, close) local s = new("UIScale", {}, parent) table.insert(scales, s) wide[s] = close return s end
local function refit()
	local v = workspace.CurrentCamera.ViewportSize
	for _, s in ipairs(scales) do s.Scale = wide[s] and math.clamp(math.min(v.X / 460, v.Y / 620), 0.6, 1.5) or math.clamp(math.min(v.X / 780, v.Y / 640), 0.45, 1.35) end
	local bar = hud:FindFirstChild("StormBar") -- на телефоні сторчма ховаємось під гроші
	if bar then bar.Position = UDim2.new(0.5, 0, 0, v.X < v.Y and 104 or 48) end
end
local function stroke(o, t, c, border) return new("UIStroke", { Thickness = t or 3, Color = c or INK, ApplyStrokeMode = border and Enum.ApplyStrokeMode.Border or Enum.ApplyStrokeMode.Contextual }, o) end
local function round(o, r) new("UICorner", { CornerRadius = UDim.new(0, r or 14) }, o) return o end
local function text(parent, str, x, y, w, h, color, align)
	local t = new("TextLabel", { Position = UDim2.new(x[1], x[2], y[1], y[2]), Size = UDim2.new(w[1], w[2], h[1], h[2]), BackgroundTransparency = 1, FontFace = FONT, TextScaled = true, TextColor3 = color or WHITE, Text = str, TextXAlignment = align or Enum.TextXAlignment.Center }, parent)
	stroke(t, 3.2)
	return t
end
local function shade(o, c, flat) -- a flat bright face with a dark lower edge
	o.BackgroundColor3 = WHITE
	local g = o:FindFirstChildOfClass("UIGradient") or new("UIGradient", { Rotation = 90 }, o)
	local K = ColorSequenceKeypoint.new
	if flat then g.Color = ColorSequence.new(c:Lerp(WHITE, 0.3), c) return end
	g.Color = ColorSequence.new({ K(0, c:Lerp(WHITE, 0.32)), K(0.84, c), K(0.85, c:Lerp(INK, 0.38)), K(1, c:Lerp(INK, 0.38)) })
end
local function shiny(t, a, b) t.TextColor3 = WHITE new("UIGradient", { Rotation = 90, Color = ColorSequence.new(a, b) }, t) return t end
-- round studs like on the bricks of the world
local function studs(parent, w, h, step, k) for y = 0, h - 1 do for x = 0, w - 1 do
	round(new("Frame", { Position = UDim2.fromOffset(step * (x + 0.22), step * (y + 0.22)), Size = UDim2.fromOffset(step * 0.56, step * 0.56), BackgroundColor3 = WHITE, BackgroundTransparency = k, BorderSizePixel = 0 }, parent), 99)
end end end
local function button(parent, label, pos, size, color, fn)
	local b = round(new("TextButton", { Position = pos, Size = size, AutoButtonColor = false, Text = "", BorderSizePixel = 0 }, parent), 10)
	shade(b, color)
	stroke(b, 3.5, INK, true)
	local t = text(b, label, { 0.06, 0 }, { 0.1, 0 }, { 0.88, 0 }, { 0.66, 0 })
	local s = new("UIScale", {}, b)
	b.MouseEnter:Connect(function() Tween:Create(s, TweenInfo.new(0.12), { Scale = 1.08 }):Play() end)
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
	local t = new("TextLabel", { Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, FontFace = FONT, TextScaled = true, Text = str, TextColor3 = hex(TOAST[kind] or "ffffff") }, toasts)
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
		native = Kit.native, sound = sound, weak = weak,
		mesh = function(n, c, neon) Kit.parent = folder local p = Kit.mesh(n, c, neon) return p end,
		set = function(p, f, s) Kit.set(p, cf * f, s) end,
		island = function(info) return Kit.island(info, folder) end,
		black = function(p) -- повністю чорний силует
			if p:IsA("MeshPart") then p.TextureID = "" end
			local sa = p:FindFirstChildOfClass("SurfaceAppearance") if sa then sa:Destroy() end
			p.Material, p.Color, p.CastShadow = Enum.Material.Neon, Color3.new(), false
		end,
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
	local f = round(new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.54), Size = UDim2.fromOffset(720, 500), ZIndex = 6, Active = true }, gui), 16)
	shade(f, color, true)
	stroke(f, 6, INK, true)
	local s = autoScale(f)
	refit()
	local to = s.Scale
	s.Scale = to * 0.6
	Tween:Create(s, TweenInfo.new(0.28, Enum.EasingStyle.Back), { Scale = to }):Play()
	studs(f, 15, 1, 48, 0.8)
	local page = round(new("Frame", { Position = UDim2.fromOffset(10, 48), Size = UDim2.new(1, -20, 1, -58), BackgroundColor3 = color:Lerp(INK, 0.72), BorderSizePixel = 0 }, f), 12)
	stroke(page, 3, INK, true)
	studs(page, 14, 9, 49, 0.965)
	local head = text(f, title, { 0, 18 }, { 0, -30 }, { 1, -130 }, { 0, 66 }, WHITE, Enum.TextXAlignment.Left)
	shiny(head, WHITE, color:Lerp(WHITE, 0.55))
	head:FindFirstChildOfClass("UIStroke").Thickness = 5
	head.Rotation = -1.5
	button(f, "X", UDim2.new(1, -46, 0, -20), UDim2.fromOffset(64, 60), hex("ff2f45"), closeWindow)
	local body = new("Frame", { Position = UDim2.fromOffset(18, 60), Size = UDim2.new(1, -36, 1, -76), BackgroundTransparency = 1 }, f)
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
	local c = round(new("Frame", { LayoutOrder = order, BackgroundColor3 = WHITE, BorderSizePixel = 0 }, parent), 10)
	local k = color and color ~= INK and color or hex("5a78e8")
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(k:Lerp(INK, 0.25), k:Lerp(INK, 0.68)) }, c)
	stroke(c, 3.5, INK, true)
	local rim = round(new("Frame", { Name = "Rim", Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), BackgroundTransparency = 1 }, c), 8)
	stroke(rim, 2, k:Lerp(WHITE, 0.25), true)
	return c
end
local function buy(ok, why) if ok then sound("coin", 0.8, 1.2) else sound("fail", 0.6) if why == "cash" then toast("Not enough money!", "bad") end end end
local openMenu = {}
local GLOW = {}
for i, a in ipairs(Config.Anchors) do GLOW[i] = a.glow end

function openMenu.Anchors()
	window("⚓ ANCHORS", hex("3f8cff"), function(body, draw)
		local s = scroller(body, UDim2.fromOffset(214, 236))
		for i, a in ipairs(Config.Anchors) do
			local own, on = table.find(core.anchors, i), core.anchor == i
			local c = card(s, i, on and hex("ffe14a") or INK)
			local v, cam = viewport(c, UDim2.fromOffset(8, 8), UDim2.new(1, -16, 0, 116), a.a:Lerp(hex("8fd0ff"), 0.55))
			Kit.parent = v
			if i % 6 == 0 then task.wait() if not s.Parent then return end end
			Kit.parent = v
			local m = Kit.mesh("b_anchor" .. a.model)
			Kit.set(m, CFrame.Angles(0, 0.45, 0), 1)
			cam.CFrame = CFrame.new(0, 0, 25)
			text(c, a.en, { 0, 8 }, { 0, 126 }, { 1, -16 }, { 0, 24 })
			text(c, "🍀 x" .. a.luck .. "   🏹 x" .. a.range, { 0, 8 }, { 0, 152 }, { 1, -16 }, { 0, 20 }, hex("a8ffc0"))
			button(c, on and "EQUIPPED" or own and "EQUIP" or "$" .. short(a.cost), UDim2.new(0, 12, 1, -54), UDim2.new(1, -24, 0, 44), on and hex("8a94b8") or own and hex("3fc66a") or hex("ffb52e"), function()
				if not on then buy(call("anchor", i)) end
			end)
		end
	end)
end
function openMenu.Upgrades()
	window("💪 UPGRADES", hex("ff7a3c"), function(body)
		local s = scroller(body, UDim2.new(1, -4, 0, 92))
		for i, kind in ipairs(Config.UpgradeOrder) do
			local u, lvl = Config.Upgrades[kind], core.up[kind]
			local c = card(s, i)
			text(c, u.icon, { 0, 10 }, { 0, 14 }, { 0, 62 }, { 0, 62 })
			text(c, u.en .. "  " .. lvl .. "/" .. u.max, { 0, 84 }, { 0, 10 }, { 0, 300 }, { 0, 32 }, u.color, Enum.TextXAlignment.Left)
			text(c, u.den, { 0, 84 }, { 0, 44 }, { 0, 300 }, { 0, 22 }, hex("c8d0ee"), Enum.TextXAlignment.Left)
			local bar = round(new("Frame", { Position = UDim2.fromOffset(84, 72), Size = UDim2.fromOffset(300, 9), BackgroundColor3 = INK }, c), 5)
			round(new("Frame", { Size = UDim2.fromScale(math.max(0.02, lvl / u.max), 1), BackgroundColor3 = u.color, BorderSizePixel = 0 }, bar), 5)
			if lvl >= u.max then text(c, "MAX", { 1, -200 }, { 0, 24 }, { 0, 180 }, { 0, 44 }, hex("ffe14a"))
			else
				button(c, "$" .. short(Config.UpgradeCost(kind, lvl)), UDim2.new(1, -272, 0, 20), UDim2.fromOffset(160, 52), hex("3fc66a"), function() buy(call("upgrade", kind, 1)) end)
				button(c, "MAX", UDim2.new(1, -102, 0, 20), UDim2.fromOffset(88, 52), hex("ffb52e"), function() buy(call("upgrade", kind, 100)) end)
			end
		end
	end)
end
local bagPage = 1
function openMenu.Bag()
	window("🎒 ISLANDS", hex("3fc66a"), function(body, draw)
		local list = table.clone(items)
		table.sort(list, function(a, b) return Config.Income(a) > Config.Income(b) end)
		local pages = math.max(1, math.ceil(#list / 9))
		bagPage = math.clamp(bagPage, 1, pages)
		button(body, "⭐ BEST", UDim2.fromOffset(4, 0), UDim2.fromOffset(170, 42), hex("ffb52e"), function() call("best") end)
		button(body, "SELL ALL COMMON", UDim2.fromOffset(184, 0), UDim2.fromOffset(230, 42), hex("ff6a5a"), function()
			local sell = {}
			for _, it in ipairs(items) do if Config.RarityOf(it.id) <= 2 and it.s == 1 and not it.x and not it.l and not table.find(placed, it.u) then table.insert(sell, it.u) end end
			local ok, r = call("sell", sell)
			if ok then sound("coin") toast("+$" .. short(r.cash) .. "  (" .. r.n .. ")", "good") else toast("Nothing to sell") end
		end)
		button(body, "◀", UDim2.new(1, -190, 0, 0), UDim2.fromOffset(46, 42), hex("5a6ab0"), function() bagPage -= 1 draw() end)
		text(body, bagPage .. "/" .. pages, { 1, -140 }, { 0, 6 }, { 0, 84 }, { 0, 30 })
		button(body, "▶", UDim2.new(1, -52, 0, 0), UDim2.fromOffset(46, 42), hex("5a6ab0"), function() bagPage += 1 draw() end)
		if #list == 0 then text(body, "Throw the anchor to catch your first island!", { 0.1, 0 }, { 0.45, 0 }, { 0.8, 0 }, { 0, 40 }) return end
		local s = scroller(body, UDim2.fromOffset(214, 226), 50)
		for i = (bagPage - 1) * 9 + 1, math.min(#list, bagPage * 9) do
			local it = list[i]
			local r = Islands.RarityInfo[Config.RarityOf(it.id)]
			local on = table.find(placed, it.u)
			local c = card(s, i, r.color)
			islandView(c, UDim2.fromOffset(6, 6), UDim2.new(1, -12, 0, 108), it.id, true)
			text(c, Config.IslandName(it.id), { 0, 8 }, { 0, 116 }, { 1, -16 }, { 0, 24 })
			local mut = it.x and Config.Mutations[it.x]
			text(c, (mut and (mut.en .. " ") or "") .. string.rep("★", it.s) .. " x" .. it.m, { 0, 8 }, { 0, 140 }, { 1, -16 }, { 0, 18 }, mut and mut.color or r.color)
			text(c, "$" .. short(Config.Income(it) * Config.RebirthCash(core.rebirths)) .. "/s", { 0, 8 }, { 0, 158 }, { 1, -16 }, { 0, 20 }, hex("8affa0"))
			button(c, on and "REMOVE" or "PLACE", UDim2.new(0, 8, 1, -42), UDim2.fromOffset(112, 34), on and hex("8a94b8") or hex("3fc66a"), function() call("place", it.u) end)
			button(c, it.l and "🔒" or "🔓", UDim2.new(0, 126, 1, -42), UDim2.fromOffset(34, 34), hex("5a6ab0"), function() call("lock", it.u) end)
			button(c, "$", UDim2.new(0, 168, 1, -42), UDim2.fromOffset(34, 34), hex("ff6a5a"), function()
				if on or it.l then toast("Remove or unlock it first") return end
				local ok, got = call("sell", { it.u })
				if ok then sound("coin") toast("+$" .. short(got.cash), "good") end
			end)
		end
	end)
end
local indexWorld = 1
function openMenu.Index()
	local n = 0 for _ in pairs(index) do n += 1 end
	window("📖 COLLECTION  " .. n .. "/" .. Config.TotalIslands, hex("9a5cff"), function(body, draw)
		local W = Islands.Worlds[indexWorld]
		local have = 0
		for i = 1, 20 do if index[tostring((indexWorld - 1) * 20 + i)] then have += 1 end end
		button(body, "◀", UDim2.fromOffset(4, 0), UDim2.fromOffset(52, 42), hex("5a6ab0"), function() indexWorld = (indexWorld - 2) % #Islands.Worlds + 1 draw() end)
		text(body, indexWorld .. ". " .. W.en .. "   " .. have .. "/20" .. (have == 20 and "  +5% 🍀" or ""), { 0, 64 }, { 0, 4 }, { 1, -128 }, { 0, 34 }, hex(W.sky[2]):Lerp(WHITE, 0.4))
		button(body, "▶", UDim2.new(1, -56, 0, 0), UDim2.fromOffset(52, 42), hex("5a6ab0"), function() indexWorld = indexWorld % #Islands.Worlds + 1 draw() end)
		local s = scroller(body, UDim2.fromOffset(157, 148), 50)
		for i = 1, 20 do
			local id = (indexWorld - 1) * 20 + i
			local known = index[tostring(id)]
			local r = Islands.RarityInfo[Islands.Rarity[i]]
			local c = card(s, i, r.color)
			islandView(c, UDim2.fromOffset(5, 5), UDim2.new(1, -10, 0, 92), id, known)
			text(c, known and Config.IslandName(id) or "???", { 0, 6 }, { 0, 99 }, { 1, -12 }, { 0, 22 })
			text(c, r.en, { 0, 6 }, { 0, 121 }, { 1, -12 }, { 0, 17 }, r.color)
		end
	end)
end
local reveal -- оголошено нижче
function openMenu.Merge()
	window("🌀 MERGE", hex("d04aff"), function(body)
		text(body, "3 same islands → 1 island with a new star (income x4)", { 0, 6 }, { 0, 0 }, { 1, -12 }, { 0, 26 }, hex("ffd0ff"))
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
			text(c, Config.IslandName(g.id) .. " " .. string.rep("★", g.s), { 0, 8 }, { 0, 112 }, { 1, -16 }, { 0, 24 })
			button(c, g.n >= 3 and "MERGE" or g.n .. "/3", UDim2.new(0, 12, 1, -54), UDim2.new(1, -24, 0, 44), g.n >= 3 and hex("d04aff") or hex("6a7296"), function()
				if g.n < 3 then return end
				local ok, r = call("merge", g.id, g.s)
				if ok then closeWindow() reveal(r.id, r.m, { short = true }) toast(Config.IslandName(r.id) .. " " .. string.rep("★", r.s) .. "  $" .. short(r.income) .. "/s", "epic") end
			end)
		end
		if #order == 0 or order[1].n < 2 then text(body, "Collect identical islands first", { 0.1, 0 }, { 0.5, 0 }, { 0.8, 0 }, { 0, 34 }) end
	end)
end
function openMenu.Rebirth()
	window("🌟 REBIRTH", hex("ffb52e"), function(body)
		local n = core.rebirths
		local cost = Config.RebirthCost(n)
		text(body, "Rebirths: " .. n, { 0, 0 }, { 0, 10 }, { 1, 0 }, { 0, 44 }, hex("ffe14a"))
		text(body, "Money " .. "x" .. Config.RebirthCash(n) .. " → x" .. Config.RebirthCash(n + 1), { 0, 0 }, { 0, 74 }, { 1, 0 }, { 0, 38 }, hex("8affa0"))
		text(body, "Luck " .. "x" .. Config.RebirthLuck(n) .. " → x" .. Config.RebirthLuck(n + 1), { 0, 0 }, { 0, 118 }, { 1, 0 }, { 0, 38 }, hex("a8d8ff"))
		text(body, "You keep islands and anchors. Money, Strength and Luck start over.", { 0.05, 0 }, { 0, 176 }, { 0.9, 0 }, { 0, 28 })
		if n < 3 then text(body, "3 rebirths = money collects itself!", { 0.05, 0 }, { 0, 212 }, { 0.9, 0 }, { 0, 28 }, hex("ffd0ff")) end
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
	window("📜 QUESTS", hex("2ec6b0"), function(body, draw)
		for i, q in ipairs(core.quests) do
			local def = Config.Quests[q.i]
			local c = card(body, i)
			c.Position, c.Size = UDim2.fromOffset(4, (i - 1) * 84), UDim2.new(1, -8, 0, 76)
			text(c, string.format(def.en, def.goal), { 0, 16 }, { 0, 8 }, { 0, 430 }, { 0, 30 }, WHITE, Enum.TextXAlignment.Left)
			local bar = round(new("Frame", { Position = UDim2.fromOffset(16, 48), Size = UDim2.fromOffset(430, 16), BackgroundColor3 = INK }, c), 8)
			round(new("Frame", { Size = UDim2.fromScale(math.clamp(q.p / def.goal, 0.03, 1), 1), BackgroundColor3 = hex("2ec6b0"), BorderSizePixel = 0 }, bar), 8)
			local done = q.p >= def.goal
			button(c, done and "CLAIM!" or q.p .. "/" .. def.goal, UDim2.new(1, -196, 0, 13), UDim2.fromOffset(180, 50), done and hex("ffb52e") or hex("6a7296"), function()
				if not done then return end
				local ok, gain = call("quest", i)
				if ok then sound("win") toast("+$" .. short(gain), "good") end
			end)
		end
		local today = math.floor(os.time() / 86400)
		local can = core.daily.day < today
		button(body, can and "🎁 DAILY GIFT!" or "🎁 Come back tomorrow", UDim2.fromOffset(4, 262), UDim2.new(1, -8, 0, 58), can and hex("ff5a9a") or hex("6a7296"), function()
			local ok, r = call("daily")
			if ok then sound("win") toast("Day " .. r.streak .. "  +$" .. short(r.cash), "epic") end
		end)
		local box = round(new("TextBox", { Position = UDim2.fromOffset(4, 338), Size = UDim2.new(1, -210, 0, 54), BackgroundColor3 = hex("141833"), FontFace = FONT, TextScaled = true, TextColor3 = WHITE, PlaceholderText = "Enter a code", Text = "", ClearTextOnFocus = false }, body), 14)
		stroke(box, 3, INK, true)
		button(body, "REDEEM", UDim2.new(1, -196, 0, 338), UDim2.fromOffset(192, 54), hex("3f8cff"), function()
			local ok, r = call("code", box.Text)
			if ok then sound("win") toast("+$" .. short(r), "epic") else sound("fail") toast(r == "used" and "Code already used" or "Wrong code", "bad") end
		end)
	end)
end
local stormTest, specialTest = 0, 0
local startThrow
function openMenu.Dev() -- лише в Studio або для творця гри
	window("🛠 TEST", hex("6a7296"), function(body)
		local list = {
			{ "💰 Money", function() call("dev", "cash") end }, { "🌩 Next storm", function() stormTest = stormTest % #Config.Storms + 1 call("dev", "storm", stormTest) closeWindow() end },
			{ "🏝 Random island", function() call("dev", "island") end }, { "💪 Max upgrades", function() call("dev", "max") end },
			{ "🌟 Special throw", function() specialTest = specialTest % #Config.Specials + 1 call("dev", "special", specialTest) closeWindow() startThrow() end }, { "🎬 Reveal: any", function() closeWindow() reveal(math.random(1, 360), 5) end }, { "🎬 Reveal: SECRET", function() closeWindow() reveal(math.random(1, 18) * 20, 9.46) end },
		}
		for i, b in ipairs(list) do button(body, b[1], UDim2.new((i - 1) % 2 * 0.5, 6, 0, math.floor((i - 1) / 2) * 74), UDim2.new(0.5, -12, 0, 62), hex("5a6ab0"), b[2]) end
	end)
end

---------------------------------------------------------------- ГОЛОВНИЙ ЕКРАН
local top = new("Frame", { Position = UDim2.fromOffset(16, 52), Size = UDim2.fromOffset(300, 90), BackgroundTransparency = 1 }, hud)
autoScale(top)
local cashText = text(top, "$0", { 0, 0 }, { 0, 0 }, { 1, 0 }, { 0, 52 }, hex("8affa0"), Enum.TextXAlignment.Left)
shiny(cashText, hex("d8ff5a"), hex("2be04a"))
cashText:FindFirstChildOfClass("UIStroke").Thickness = 4.5
local rateText = text(top, "", { 0, 0 }, { 0, 52 }, { 1, 0 }, { 0, 26 }, WHITE, Enum.TextXAlignment.Left)
local stormBar = new("Frame", { Name = "StormBar", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 48), Size = UDim2.fromOffset(420, 62), BackgroundTransparency = 1 }, hud)
autoScale(stormBar)
local stormText = text(stormBar, "", { 0, 0 }, { 0, 0 }, { 1, 0 }, { 0, 34 })
local stormSub = text(stormBar, "", { 0, 0 }, { 0, 34 }, { 1, 0 }, { 0, 22 })
local side = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.52, 0), Size = UDim2.fromOffset(150, 330), BackgroundTransparency = 1 }, hud)
autoScale(side)
local MENU = { { "Bag", "🎒", "3fc66a", "Islands" }, { "Upgrades", "💪", "ff7a3c", "Upgrade" }, { "Anchors", "⚓", "3f8cff", "Anchors" }, { "Index", "📖", "9a5cff", "Index" }, { "Merge", "🌀", "d04aff", "Merge" }, { "Rebirth", "🌟", "ffb52e", "Rebirth" }, { "Quests", "📜", "2ec6b0", "Quests" }, { "Dev", "🛠", "6a7296", "Test" } }
local devButton
local dots = {}
for i, m in ipairs(MENU) do
	local b = button(side, m[2], UDim2.fromOffset((i - 1) % 2 * 80, math.floor((i - 1) / 2) * 82), UDim2.fromOffset(70, 68), hex(m[3]), function() if core and not busy then openMenu[m[1]]() end end)
	text(b, m[4], { -0.12, 0 }, { 1, -15 }, { 1.24, 0 }, { 0, 21 })
	if m[1] == "Dev" then devButton = b b.Visible = false end
	local dot = round(new("Frame", { Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(26, 26), BackgroundColor3 = hex("ff3b4e"), Visible = false, ZIndex = 3 }, b), 13)
	stroke(dot, 2.5, INK, true)
	text(dot, "!", { 0, 0 }, { 0.06, 0 }, { 1, 0 }, { 0.88, 0 })
	dots[m[1]] = dot
end
local bottom = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -26), Size = UDim2.fromOffset(320, 92), BackgroundTransparency = 1 }, hud)
autoScale(bottom)
do -- the big button breathes, a goal bar above it, red marks on the menu when there is something to take
	local go = button(bottom, "⚓ THROW!", UDim2.fromOffset(0, 0), UDim2.fromOffset(320, 84), hex("ff9a1f"), function() startThrow() end)
	Tween:Create(go:FindFirstChildOfClass("UIScale"), TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.05 }):Play()
	local kind = "Anchors"
	local goal = round(new("TextButton", { Name = "Goal", Position = UDim2.fromOffset(10, -44), Size = UDim2.fromOffset(300, 28), BackgroundColor3 = hex("232a4d"), AutoButtonColor = false, Text = "", BorderSizePixel = 0, Visible = false }, bottom), 14)
	stroke(goal, 3, INK, true)
	local fill = round(new("Frame", { Size = UDim2.fromScale(0.1, 1), BorderSizePixel = 0 }, goal), 14)
	local line = text(goal, "", { 0, 10 }, { 0.12, 0 }, { 1, -20 }, { 0.76, 0 })
	goal.Activated:Connect(function() if core and not busy then openMenu[kind]() end end)
	local function look()
		local cash = player:GetAttribute("Cash") or 0
		local own, best, cost, name = {}, nil, Config.RebirthCost(core.rebirths), "🌟 Rebirth"
		for _, i in ipairs(core.anchors) do own[i] = true end
		kind = "Rebirth"
		for i, a in ipairs(Config.Anchors) do if not own[i] and a.cost < cost then best, cost = a, a.cost end end
		if best then kind, name = "Anchors", "⚓ " .. best.en end
		local k = math.clamp(cash / cost, 0, 1)
		goal.Visible = true
		line.Text = k >= 1 and name .. " — READY!" or name .. "  " .. math.floor(k * 100) .. "%"
		shade(fill, k >= 1 and hex("3fc66a") or hex("3f8cff"))
		Tween:Create(fill, TweenInfo.new(0.4), { Size = UDim2.fromScale(math.max(0.1, k), 1) }):Play()
		local up, quest, same, merge = false, core.daily.day < math.floor(os.time() / 86400), {}, false
		for _, u in ipairs(Config.UpgradeOrder) do local l = core.up[u] if l < Config.Upgrades[u].max and cash >= Config.UpgradeCost(u, l) then up = true end end
		for _, q in ipairs(core.quests) do if q.p >= Config.Quests[q.i].goal then quest = true end end
		for _, it in ipairs(items or {}) do if not it.l and it.s < 5 then local id = it.id .. ":" .. it.s same[id] = (same[id] or 0) + 1 if same[id] >= 3 then merge = true end end end
		dots.Upgrades.Visible, dots.Quests.Visible, dots.Merge.Visible = up, quest, merge
		dots.Rebirth.Visible, dots.Anchors.Visible = cash >= Config.RebirthCost(core.rebirths), best ~= nil and cash >= best.cost
	end
	task.spawn(function()
		while gui.Parent do
			if core and not busy then look() end
			for _, d in pairs(dots) do if d.Visible then d.Rotation = 14 Tween:Create(d, TweenInfo.new(0.7, Enum.EasingStyle.Elastic), { Rotation = 0 }):Play() end end
			task.wait(1)
		end
	end)
end
local homeButton = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.45, 0), Size = UDim2.fromOffset(70, 70), BackgroundTransparency = 1 }, hud)
autoScale(homeButton)
button(homeButton, "🏠", UDim2.new(), UDim2.fromOffset(66, 60), hex("5a6ab0"), function() call("goto", "home") end)

local shownCash = 0
local function showCash()
	local want = player:GetAttribute("Cash") or 0
	if want > shownCash * 1.02 + 1 then cashText.Rotation = math.sin(os.clock() * 40) * 2.5 else cashText.Rotation = 0 end
	shownCash = math.abs(want - shownCash) < 1 and want or shownCash + (want - shownCash) * 0.25
	cashText.Text = "$" .. short(shownCash)
end

---------------------------------------------------------------- ЕКРАН КІНО (кидок і випадання)
local flash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 5 }, cine)
local barT = new("Frame", { Size = UDim2.fromScale(1, 0), BackgroundColor3 = Color3.new(), BorderSizePixel = 0, ZIndex = 6 }, cine)
local barB = new("Frame", { Size = UDim2.fromScale(1, 0), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = Color3.new(), BorderSizePixel = 0, ZIndex = 6 }, cine)
local function big(y, h, w)
	local l = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, y), Size = UDim2.fromScale(w or 0.9, h), BackgroundTransparency = 1, FontFace = FONT, TextScaled = true, TextColor3 = WHITE, Text = "", ZIndex = 7 }, cine)
	stroke(l, 4)
	return { l = l, s = new("UIScale", {}, l) }
end
local lines = { omen = big(0.2, 0.15), omenName = big(0.35, 0.085), omenLuck = big(0.44, 0.055), oddsWord = big(0.115, 0.05), odds = big(0.185, 0.095), final = big(0.265, 0.06), extra = big(0.8, 0.05), more = big(0.95, 0.032), clover = big(0.4, 0.055), rar = big(0.12, 0.055), name = big(0.19, 0.085), mult = big(0.88, 0.1), luck = big(0.085, 0.085), dist = big(0.225, 0.042), hint = big(0.86, 0.055), tip = big(0.15, 0.038), hit = big(0.3, 0.075), charge = big(0.17, 0.13), chargeWord = big(0.265, 0.06) }
local band = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.165), Size = UDim2.fromScale(1, 0.052), BackgroundColor3 = INK, BackgroundTransparency = 0.4, BorderSizePixel = 0, ZIndex = 6, Visible = false }, cine)
new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0), NumberSequenceKeypoint.new(0.75, 0), NumberSequenceKeypoint.new(1, 1) }) }, band)
local bandText = text(band, "", { 0, 0 }, { 0.08, 0 }, { 1, 0 }, { 0.84, 0 })
bandText.ZIndex = 7
-- шкала сили: зелений верх, червоний низ
local black = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 4 }, cine)
local dots = {} -- крихітний вогник у темряві
for i = 1, 3 do
	dots[i] = round(new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = WHITE, BackgroundTransparency = i == 1 and 0 or 1, BorderSizePixel = 0, ZIndex = 5, Visible = false }, cine), 2000)
	if i > 1 then dots[i].Name = "Ring" stroke(dots[i], 3, WHITE, true) end
end
local function darkness(k, pin)
	black.BackgroundTransparency = 1 - (k or 0)
	for i, d in ipairs(dots) do
		d.Visible = pin ~= nil
		if pin then
			local beat = math.abs(math.sin(pin * math.pi * 2.5))
			local z = i == 1 and 10 + 16 * beat + 60 * pin ^ 6 or (30 + (pin * 2.4 + i * 0.5) % 1 * 190)
			d.Size = UDim2.fromOffset(z, z)
			local st = d:FindFirstChildOfClass("UIStroke")
			if st then st.Transparency = (pin * 2.4 + i * 0.5) % 1 end
		end
	end
end
local rainbow = {} -- райдужні написи для найрідкісніших
local function rainbowText(line, on)
	local g = rainbow[line]
	if not g then g = new("UIGradient", { Enabled = false, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, hex("ff5a6a")), ColorSequenceKeypoint.new(0.2, hex("ffd23a")), ColorSequenceKeypoint.new(0.4, hex("5dff6a")), ColorSequenceKeypoint.new(0.6, hex("4ae0ff")), ColorSequenceKeypoint.new(0.8, hex("a06aff")), ColorSequenceKeypoint.new(1, hex("ff5ad0")) }) }, line.l) rainbow[line] = g end
	g.Enabled = on
	if on then line.l.TextColor3 = WHITE g.Offset = Vector2.new(math.sin(os.clock() * 2.2) * 0.35, 0) end
end
local function commas(v)
	if v >= 1e15 then return short(v) end
	return (("%d"):format(v):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end
local gauge = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.74, 0.44), Size = UDim2.fromOffset(44, 290), BackgroundColor3 = WHITE, Visible = false, ZIndex = 7 }, cine)
round(gauge, 22) stroke(gauge, 6, INK, true) autoScale(gauge, true)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, hex("2ee04a")), ColorSequenceKeypoint.new(0.3, hex("a8e82a")), ColorSequenceKeypoint.new(0.65, hex("ffb52a")), ColorSequenceKeypoint.new(1, hex("ff3f2a")) }) }, gauge)
for i = 1, 6 do new("Frame", { Position = UDim2.new(0, 0, i / 7, -2), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = INK, BorderSizePixel = 0, ZIndex = 8 }, gauge) end
local knob = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(72, 22), BackgroundColor3 = WHITE, ZIndex = 9 }, gauge)
round(knob, 11) stroke(knob, 5, INK, true)
local knobText = text(knob, "+0", { 1, 12 }, { -0.4, 0 }, { 0, 80 }, { 1.8, 0 }, WHITE, Enum.TextXAlignment.Left)
knobText.ZIndex = 9
-- кільце: тисни, коли стрілка на зеленому
local RN = 60
local ring = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.76, 0.5), Size = UDim2.fromOffset(190, 190), BackgroundTransparency = 1, Visible = false, ZIndex = 7 }, cine)
local ringBody = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 7 }, ring)
autoScale(ring, true)
local ringPop = new("UIScale", {}, ringBody)
local under = round(new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(124, 124), BackgroundTransparency = 1, ZIndex = 7 }, ringBody), 200)
stroke(under, 40, INK, true)
local segs = {}
for i = 1, RN do
	local a = (i - 0.5) / RN * 2 * math.pi
	segs[i] = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, math.sin(a) * 82, 0.5, -math.cos(a) * 82), Size = UDim2.fromOffset(11, 28), Rotation = math.deg(a), BorderSizePixel = 0, BackgroundColor3 = hex("f0343c"), ZIndex = 8 }, ringBody)
end
local arm = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 9 }, ringBody)
local needle = round(new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -82), Size = UDim2.fromOffset(12, 52), BackgroundColor3 = WHITE, ZIndex = 10 }, arm), 6)
stroke(needle, 4, INK, true)
local ringText = text(ringBody, "", { 0.3, 0 }, { 0.36, 0 }, { 0.4, 0 }, { 0.28, 0 })
ringText.ZIndex = 9
local segKey = ""
local function drawRing(h)
	ring.Visible = h ~= nil
	if not h then return end
	local key = ("%.3f %.3f"):format(h.m, h.s)
	if key ~= segKey then
		segKey = key
		for i, f in ipairs(segs) do
			local d = math.abs(((i - 0.5) / RN - h.m + 0.5) % 1 - 0.5)
			f.BackgroundColor3 = d <= h.s * 0.17 and hex("eaffb0") or d <= h.s * 0.5 and hex("4fdc50") or hex("f0343c")
		end
	end
	arm.Rotation = h.a % 1 * 360
	ringText.Text = h.i .. "/" .. h.n
	needle.BackgroundColor3 = h.on and WHITE or h.r == 0 and hex("ff9a8a") or hex("ffe14a")
	ringPop.Scale = h.on and math.min(1, 0.4 + h.age * 5) or 1.12
end
local function luckText(v)
	if v >= 1e9 then return "🍀 " .. short(v) .. "X" end
	local whole, frac = math.floor(v), math.floor(v % 1 * 100)
	return ("🍀 %s.%02dX"):format(commas(whole), frac)
end
local quit = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 50), Size = UDim2.fromOffset(60, 60), BackgroundTransparency = 1, Visible = false, ZIndex = 9 }, cine)
autoScale(quit)
local quitNow = false
button(quit, "✕", UDim2.new(), UDim2.fromOffset(56, 56), hex("ff5a5a"), function() quitNow = true end)
local noFrame
local function put(line, str, color, k) line.l.Text = str or "" line.l.Visible = (k or 1) > 0.02 and str ~= nil line.s.Scale = math.max(0.01, k or 1) if color then line.l.TextColor3 = color end end
local function clearLines() for _, l in pairs(lines) do l.l.Visible = false end if noFrame then noFrame() end gauge.Visible, quit.Visible, ring.Visible, band.Visible = false, false, false, false darkness(0) for l in pairs(rainbow) do rainbowText(l, false) end end
clearLines()
-- справжні ліхтарі: вибухи освітлюють землю, стіни й острови
local lamps = {}
for i = 1, weak and 3 or 6 do
	local part = new("Part", { Name = "Flash", Size = Vector3.new(1, 1, 1), Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }, world)
	lamps[i] = { part = part, light = new("PointLight", { Enabled = false, Range = 60, Shadows = not weak and i == 1 }, part) }
end
local function shine(list, base)
	for i, l in ipairs(lamps) do
		local q = list and list[i]
		l.light.Enabled = q ~= nil
		if q then l.part.CFrame = base * CFrame.new(q[1]) l.light.Color, l.light.Range, l.light.Brightness = q[2], math.min(60, q[3]), q[4] end
	end
end
-- лінії швидкості, як у манзі, і кольорова рамка навколо екрана
local mangaBox = new("Frame", { Name = "Manga", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 5 }, cine)
local streaks = {}
for i = 1, weak and 26 or 44 do
	local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, BackgroundColor3 = i % 3 == 0 and INK or WHITE, ZIndex = 5 }, mangaBox)
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0.35), NumberSequenceKeypoint.new(1, 0) }) }, f)
	streaks[i] = f
end
local edges = {}
for i = 1, 4 do
	local flat = i > 2
	local f = new("Frame", { AnchorPoint = Vector2.new(i == 2 and 1 or 0, i == 4 and 1 or 0), Position = UDim2.fromScale(i == 2 and 1 or 0, i == 4 and 1 or 0), Size = flat and UDim2.fromScale(1, 0.24) or UDim2.fromScale(0.2, 1), BorderSizePixel = 0, BackgroundTransparency = 1, ZIndex = 4 }, cine)
	new("UIGradient", { Rotation = ({ 0, 180, 90, 270 })[i], Transparency = NumberSequence.new(0, 1) }, f)
	edges[i] = f
end
local function frameFx(o, v)
	local m = o.manga or 0
	mangaBox.Visible = m > 0.03
	if mangaBox.Visible then
		local R = v.Magnitude / 2
		for i, f in ipairs(streaks) do
			local a = (i + math.random() * 0.7) / #streaks * 2 * math.pi
			local r0 = R * (0.5 + math.random() * 0.28 + (1 - m) * 0.4)
			local len = math.max(1, R * 1.08 - r0)
			f.Size = UDim2.fromOffset(len, 3 + math.random() * 13)
			f.Position = UDim2.fromOffset(v.X / 2 + math.cos(a) * (r0 + len / 2), v.Y / 2 + math.sin(a) * (r0 + len / 2))
			f.Rotation, f.BackgroundTransparency = math.deg(a), 1 - m * 0.9
		end
	end
	local k = o.skyC and o.skyK or 0
	local c = k > 0.02 and o.skyC or INK
	for _, f in ipairs(edges) do f.BackgroundColor3, f.BackgroundTransparency = c, 1 - math.max(0.12, 0.42 * k) end
end
local function lens(o, base)
	local cam = workspace.CurrentCamera
	local v = cam.ViewportSize
	local tall = v.Y > v.X
	cam.FieldOfView = math.clamp(tall and math.min(o.fov * 1.42, math.max(90, o.fov)) or o.fov, 20, 110)
	flash.BackgroundTransparency = 1 - math.min(1, o.flash)
	frameFx(o, v)
	shine(o.lights, base)
	barT.Size, barB.Size = UDim2.fromScale(1, 0.075 * o.bars), UDim2.fromScale(1, 0.075 * o.bars)
end
noFrame = function() mangaBox.Visible = false shine(nil) for _, f in ipairs(edges) do f.BackgroundTransparency = 1 end end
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

local nextTap = false     -- гравець натиснув «далі»
local oddsShow            -- силуети, які зараз на екрані
-- анімація випадання
function reveal(id, m, opts)
	opts = opts or {}
	if not opts.inside then if busy then return end cinema(true) end
	local folder = new("Folder", { Name = "Reveal" }, world)
	local base = opts.at or CFrame.new(origin.Position.X, 4000, 0)
	local ok, rv = pcall(Reveal.new, id, envFor(folder, base), { mult = m, lift = opts.lift })
	showSky(opts.at and 0 or 1)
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
				lens(o, base)
				paintSky({ N[1]:Lerp(W[1], o.sky), N[2]:Lerp(W[2], o.sky), N[3]:Lerp(W[3], o.sky) })
				placeSky(cam.CFrame)
				mood({ dark = o.dark, tint = o.tint, bloom = o.bloom, invert = o.invert, night = opts.at and worldNight or info.w.night, midnight = opts.at and worldNight })
				put(lines.rar, r.en, r.color, o.title)
				local full = ((opts.mut and opts.mut.en .. " ") or "") .. info.en
				put(lines.name, full:sub(1, math.ceil(#full * math.clamp(o.title * 1.1, 0, 1))), opts.mut and opts.mut.color or WHITE, math.min(1, o.title * 3) * (1 + 0.02 * math.sin(os.clock() * 7)))
				rainbowText(lines.name, rv.r >= 7 or (opts.mut ~= nil and opts.mut.income >= 8))
				if opts.odds and o.title > 0.5 then
					put(lines.final, "1 IN " .. commas(opts.odds), hex("ffe98a"), o.title)
					put(lines.extra, (opts.isNew and "NEW!   " or "") .. "$" .. short(opts.income) .. "/s", hex("8affa0"), o.title)
					put(lines.more, "TAP TO CONTINUE", WHITE, 0.9 + 0.1 * math.sin(os.clock() * 5))
				end
				if m and o.mult > 0 then
					local k = opts.at and 1 or 1 - (1 - o.mult) ^ 3
					put(lines.mult, ("x%.2f"):format(1 + (m - 1) * k), o.mult >= 1 and hex("ffe14a") or WHITE, 0.75 + 0.35 * k + 0.25 * math.sin(math.min(1, o.mult) * math.pi))
				end
			end)
			if not good then warn("[Anchor] reveal: " .. tostring(e)) done = true end
		end)
		nextTap = false
		repeat task.wait() until done or (nextTap and rv.t > rv.TS + 1.2)
		nextTap = false
		conn:Disconnect()
	else warn("[Anchor] reveal: " .. tostring(rv)) end
	folder:Destroy()
	if not opts.inside then cinema(false) end
end

---------------------------------------------------------------- КИДОК ЯКОРЯ
local T -- поточний кидок
local Epic = mod("Epic")
local ground = {} -- [зона] = предмети, що стоять на підлозі
local function onPress()
	if not T then return end
	if T.st == "aim" then T:release()
	elseif T.st == "hook" then T:press() end
end
UIS.InputBegan:Connect(function(i, eaten)
	if busy and not T and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch or i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.ButtonA) then
		nextTap = true
		if oddsShow then oddsShow:skip() end
	end
	if not T or (eaten and i.UserInputType ~= Enum.UserInputType.Touch) then return end
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch or i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.ButtonA or i.KeyCode == Enum.KeyCode.ButtonR2 then
		if i.Position.X > workspace.CurrentCamera.ViewportSize.X - 110 and i.Position.Y < 140 and T.st == "aim" and i.UserInputType ~= Enum.UserInputType.Keyboard then return end
		onPress()
	end
end)
-- керування якорем у польоті: миша, палець, A/D, стрілки або джойстик
local stick = 0
UIS.InputChanged:Connect(function(i)
	if not T then return end
	if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then T.steer = math.clamp((i.Position.X / workspace.CurrentCamera.ViewportSize.X - 0.5) * 2.8, -1, 1)
	elseif i.KeyCode == Enum.KeyCode.Thumbstick1 then T.steer = i.Position.X end
end)
local function keySteer()
	local function down(k) return UIS:IsKeyDown(k) and 1 or 0 end
	local x = math.max(down(Enum.KeyCode.D), down(Enum.KeyCode.Right)) - math.max(down(Enum.KeyCode.A), down(Enum.KeyCode.Left))
	if x ~= 0 then T.steer = x elseif stick ~= 0 then T.steer = 0 end
	stick = x
end
local function pop(t) return t < 0.18 and t / 0.18 * 1.2 or t < 1.3 and 1 + 0.2 * math.exp(-(t - 0.18) * 9) or math.max(0, 1 - (t - 1.3) * 5) end
-- чорні силуети й «1 IN 7,048,376»
local function showOdds(got, at)
	local folder = new("Folder", { Name = "Odds" }, world)
	local e2 = envFor(new("Model", { Name = "Shape" }, folder), at)
	local ok, od = pcall(Show.Odds, got.id, envFor(folder, at), { final = got.odds, odds = function(id) return Config.Odds(id) end })
	if not ok then warn("[Anchor] odds: " .. tostring(od)) folder:Destroy() return end
	od.env = setmetatable({ island = e2.island }, { __index = od.env }) -- силует окремо, щоб обвести його білим
	local line = new("Highlight", { Adornee = folder.Shape, FillColor = Color3.new(), FillTransparency = 0, OutlineColor = WHITE, OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.Occluded }, folder)
	local done = false
	oddsShow = od
	local conn = Run.RenderStepped:Connect(function(dt)
		local good, e = pcall(function()
			done = od:step(dt) or done
			local o = od.out
			workspace.CurrentCamera.CFrame = at * o.cam
			lens(o, at)
			sceneSky(o, workspace.CurrentCamera)
			darkness(o.black, o.pin)
			mood({ dark = o.dark, tint = o.tint, bloom = o.bloom, invert = o.invert, night = worldNight, midnight = worldNight })
			line.OutlineColor = o.color:Lerp(WHITE, 0.6)
			if o.black < 0.9 then
				local beat = math.exp(-(od.real - o.hitAt) * 8)
				put(lines.oddsWord, o.word, WHITE, 1 + 0.4 * beat)
				put(lines.odds, "1 IN " .. commas(o.odds), o.color, 0.8 + 0.06 * o.rar + 0.35 * beat)
				rainbowText(lines.odds, o.rar >= 7)
				put(lines.more, "TAP TO SKIP", WHITE, 0.9)
			else put(lines.oddsWord) put(lines.odds) put(lines.more) end
		end)
		if not good then warn("[Anchor] odds: " .. tostring(e)) done = true end
	end)
	repeat task.wait() until done
	oddsShow = nil
	conn:Disconnect()
	od:destroy()
	folder:Destroy()
	clearLines()
end
function startThrow()
	if busy or not core then return end
	if #items >= Config.InventoryCap + core.slots then toast("Storage is full! Sell or merge islands", "bad") return end
	call("goto", "pier")
	cinema(true)
	quitNow = false
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local folder = new("Folder", { Name = "Throw" }, world)
	local result, got
	local ok, err = pcall(function()
		T = Throw.new(envFor(folder, origin), { anchor = core.anchor, model = Config.Anchors[core.anchor].model, glow = GLOW[core.anchor], launch = Harbor.Launch, speed = Config.WinchSpeed(core.up.winch), luck = Config.BaseLuck(core) })
	end)
	if not ok then warn("[Anchor] throw: " .. tostring(err)) T = nil folder:Destroy() cinema(false) return end
	local me, asked, hooked, done = T, false, false, false
	local stand = origin * CFrame.new(Harbor.Launch + Vector3.new(0, 3.4, 0))
	if root then root.Anchored = true end
	local conn = Run.RenderStepped:Connect(function(dt)
		local good, e = pcall(function()
			if T then keySteer() end
			result = me:step(dt) or result
			local zi = math.floor((Map.START - me.pos.Z) / Map.LEN) + 1
			for i = zi - 1, zi + 1 do if ground[i] then Epic.props(me, ground[i]) end end
			local o, st = me.out, me.st
			if root and root.Parent then root.CFrame = stand * CFrame.Angles(0, (st == "aim" or st == "ready") and -(o.spin or 0) or 0, 0) end
			local cam = workspace.CurrentCamera
			cam.CFrame = origin * o.cam
			lens(o, origin)
			sceneSky(o, cam)
			zoneAir(o.zone, st == "fly" and 0.05 or 0.12)
			o.night, o.midnight = worldNight, worldNight
			mood(o)
			-- екран: шкала, удача, зона, кільце
			gauge.Visible = st == "aim" or st == "ready"
			quit.Visible = st == "aim"
			knob.Position = UDim2.fromScale(0.5, 1 - o.power)
			knobText.Text = "+" .. math.floor(o.power * 10 + 0.5)
			put(lines.hint, st == "aim" and "CLICK OR [SPACE] TO THROW!" or nil, WHITE, 1 + 0.04 * math.sin(me.real * 6))
			local go = st == "fly" or st == "slam"
			local run = go or st == "hook" or st == "wait"
			put(lines.luck, run and luckText(o.luck) or nil, hex("8dff7a"), 1 + 0.25 * math.exp(-(me.real - (me.lastT or -9)) * 7))
			band.Visible = go and o.zone ~= nil
			if band.Visible then
				local w = Islands.Worlds[o.zone]
				bandText.Text, bandText.TextColor3 = "ZONE " .. o.zone .. " • " .. w.en:upper(), hex(w.sky[3])
				band.Size = UDim2.fromScale(1, 0.052 * (1 + 0.6 * math.exp(-(me.t - (o.zoneAt or 0)) * 6)))
			end
			put(lines.dist, go and math.floor(o.dist or 0) .. " STUDS" or nil)
			put(lines.tip, st == "hook" and "PRESS ON GREEN FOR +10% MORE LUCK!" or nil)
			drawRing(o.hook)
			local om = o.omen
			if om and om.def then
				local beat = math.exp(-(o.omenT - (om.at or 0)) * 8)
				put(lines.omen, "1/" .. commas(om.def.odds), om.color, 1 + 0.5 * beat)
				if om.nameAt then
					local k = math.min(1.15, (o.omenT - om.nameAt) * 7)
					put(lines.omenName, om.def.en, WHITE, k) rainbowText(lines.omenName, om.def.level >= 5)
					put(lines.omenLuck, "🍀 x" .. om.def.luck .. " LUCK", hex("8dff7a"), k)
				end
			else put(lines.omen) put(lines.omenName) put(lines.omenLuck) end
			if st == "fly" and o.gotAt and me.real - o.gotAt < 0.8 then put(lines.clover, "+5% LUCK!", hex("8dff7a"), pop(me.real - o.gotAt + 0.05))
			elseif st == "fly" and o.steer then put(lines.clover, "◀  STEER TO CATCH LUCK!  ▶", WHITE, 0.9 + 0.08 * math.sin(me.real * 9))
			else put(lines.clover) end
			local w = o.word
			if w and st ~= "core" then put(lines.hit, w.r == 0 and "MISS!" or (w.r == 2 and "PERFECT! +20% " or "+10% ") .. Throw.Names[math.clamp(w.n, 1, #Throw.Names)], w.r == 0 and hex("ff7a6a") or w.r == 2 and hex("ffe14a") or hex("7dff7a"), pop(w.age * 1.2 + 0.05)) else put(lines.hit) end
			local x = st == "core" and o.mult or 0
			if x > 0 then
				local beat = 0.35 * math.exp(-(me.real - (o.multHit or 0)) * 7)
				local c = x >= 30 and hex("ff5af0") or x >= 8 and hex("ffd23a") or hex("8dff4a")
				put(lines.charge, (x >= 10 and "x%.1f" or "x%.2f"):format(x), c, 0.8 + beat + 0.2 * (o.multK or 0))
				put(lines.chargeWord, x >= 30 and "INSANE!" or x >= 12 and "HUGE!" or x >= 4 and "BIG!" or nil, c, 1 + beat)
			else put(lines.charge) put(lines.chargeWord) end
			if st == "aim" and quitNow then done = true end
			-- розмова з сервером
			if st == "ready" and not asked then
				asked = true
				task.spawn(function()
					local fine, r = call("throw", me.q)
					if fine then
						local list = {}
						for i = 1, r.special or 0 do list[i] = Config.Specials[i] end
						r.special = #list > 0 and list or nil
						me:go(r)
					else done = true end
				end)
			elseif st == "wait" and not hooked then
				hooked = true
				task.spawn(function()
					task.wait(0.45)
					local fine, r = call("hook", me.hits, me.perfects, me.got)
					if fine then got = r me:bite({ id = r.id, m = r.m }) else done = true end
				end)
			end
		end)
		if not good then warn("[Anchor] throw: " .. tostring(e)) done = true end
	end)
	repeat task.wait() until done or result
	T = nil
	conn:Disconnect()
	clearLines()
	local fine, r = false, nil
	if got and result == "win" then
		me:leave()
		fine, r = call("reel")
		local at = origin * CFrame.new(0, 95, me.G.Z)
		showOdds(got, at)
		reveal(got.id, got.m, { inside = true, lift = 95, at = at, odds = got.odds, income = got.income, isNew = fine and r.isNew, mut = got.x and Config.Mutations[got.x] })
	end
	for _, list in pairs(ground) do pcall(Epic.restore, me, list) end
	me:destroy()
	folder:Destroy()
	if root and root.Parent then root.CFrame = stand root.Anchored = false end
	clearLines()
	zoneAir(nil, 1)
	cinema(false)
	if fine then
		local mut = got.x and Config.Mutations[got.x]
		toast((mut and mut.en .. " " or "") .. Config.IslandName(got.id) .. "  $" .. short(got.income) .. "/s", "epic")
		if r.isNew then toast("NEW island in your collection!", "good") end
		if not r.slot then toast("No free mooring: the island is in your bag") end
	end
end

---------------------------------------------------------------- КАРТА: каньйон із 18 зон, по якому летить якір
local mapFolder = new("Folder", { Name = "Map" }, world)
local zones = {}
local function buildZone(i)
	local f = new("Folder", { Name = "Zone" .. i })
	local z = { f = f, on = false }
	local at = CFrame.new(Config.PlotOrigin(core.plot))
	for n, q in ipairs(Map.zone(i)) do
		if q.floor then
			new("Part", { Name = "Floor", Anchored = true, CFrame = at * q.cf, Size = q.size, Color = q.color, CanCollide = not q.thin, CastShadow = false, Material = q.neon and Enum.Material.Neon or Enum.Material.SmoothPlastic, TopSurface = Enum.SurfaceType.Smooth }, f)
		elseif not (weak and q.far) and (not q.own or Kit.has(q.kit)) then
			Kit.parent = f
			local p = q.shape and Kit.shape(q.shape, q.layer, q.color) or Kit.mesh(q.kit, q.color, q.neon)
			p.CastShadow = q.size.Y > 8 and not q.neon
			Kit.set(p, at * q.cf, q.size)
			if q.move then p.CanCollide = false p.CastShadow = false z.moving = z.moving or {} table.insert(z.moving, { part = p, q = q, off = Kit.turn(p) }) end
			if q.low then ground[i] = ground[i] or {} p.CanCollide = false table.insert(ground[i], { part = p, cf = q.cf, size = q.size, alive = q.alive }) end
		end
		if n % 40 == 0 then task.wait() end
	end
	local mid = Map.START - (i - 0.5) * Map.LEN
	for s = -1, 1, 2 do new("Part", { Name = "Edge", Anchored = true, Transparency = 1, CastShadow = false, CFrame = at * CFrame.new(s * (Map.HALF + 2), 40, mid), Size = Vector3.new(4, 90, Map.LEN) }, f) end
	return z
end
task.spawn(function()
	repeat task.wait(0.2) until core
	pcall(function() Kit.missing() end)
	for i = 1, #Islands.Worlds do
		local ok, z = pcall(buildZone, i)
		if ok then zones[i] = z z.f.Parent = i <= 5 and mapFolder or nil z.on = i <= 5 else warn("[Anchor] map: " .. tostring(z)) end
		task.wait()
	end
end)
task.spawn(function() -- показуємо лише зони, які зараз видно
	local ahead = weak and 3 or 5
	while true do
		local cam = origin:PointToObjectSpace(workspace.CurrentCamera.CFrame.Position)
		local at = math.max(1, math.floor((Map.START - cam.Z) / Map.LEN) + 1)
		for i, z in pairs(zones) do
			local want = i >= at - 1 and i <= at + ahead - 1 and math.abs(cam.X) < 900
			if want ~= z.on then z.on = want z.f.Parent = want and mapFolder or nil end
		end
		task.wait(0.15)
	end
end)

task.spawn(function() -- потяги, дракони, колеса: рухомі частини карти
	repeat task.wait(0.5) until core
	local at, n = CFrame.new(Config.PlotOrigin(core.plot)), 0
	local town = {} -- вивіски, шестерні, качки й дирижаблі в гавані
	local function join(p)
		local q, plot = Harbor.Parts[p:GetAttribute("Part") or 0], p:GetAttribute("Plot")
		if q and q.move and plot then local o = CFrame.new(Config.PlotOrigin(plot)) town[p] = { q = q, at = o, off = (o * q.cf):Inverse() * p.CFrame } end
	end
	Tags:GetInstanceAddedSignal("Mover"):Connect(join)
	Tags:GetInstanceRemovedSignal("Mover"):Connect(function(p) town[p] = nil end)
	for _, p in ipairs(Tags:GetTagged("Mover")) do join(p) end
	Run.RenderStepped:Connect(function()
		n += 1
		if weak and n % 2 == 0 then return end
		local t = os.clock()
		local eye = workspace.CurrentCamera.CFrame.Position
		for p, m in pairs(town) do if (m.at.Position - eye).Magnitude < 420 then p.CFrame = m.at * Map.pose(m.q, t) * m.off end end
		local z0 = math.floor((Map.START - origin:PointToObjectSpace(workspace.CurrentCamera.CFrame.Position).Z) / Map.LEN) + 1
		for i = z0 - 1, z0 + 2 do
			local z = zones[i]
			if z and z.on and z.moving then for _, m in ipairs(z.moving) do m.part.CFrame = at * Map.pose(m.q, t) * m.off end end
		end
	end)
end)

---------------------------------------------------------------- ЖИТТЯ В ПОВІТРІ: сніг, пелюстки, іскри, птахи, хмари
task.spawn(function()
	repeat task.wait(0.3) until core
	local folder = new("Folder", { Name = "Life" }, world)
	local ok, life = pcall(function() return Epic.life(envFor(folder, origin)) end)
	if not ok then warn("[Anchor] air: " .. tostring(life)) return end
	local conn conn = Run.RenderStepped:Connect(function(dt)
		local good, e = pcall(function()
			local eye = origin:PointToObjectSpace(workspace.CurrentCamera.CFrame.Position)
			local z = math.floor((Map.START - eye.Z) / Map.LEN) + 1
			local w = "base"
			if math.abs(eye.X) > 700 or math.abs(eye.Y) > 700 or z > #Islands.Worlds then w = nil
			elseif z >= 1 then w = Islands.Worlds[z].id life.mid = Map.START - (z - 0.5) * Map.LEN end
			life:step(math.min(dt, 0.05), w, eye)
		end)
		if not good then warn("[Anchor] air: " .. tostring(e)) conn:Disconnect() folder:Destroy() end
	end)
end)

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
	text(b, r.en, { 0, 0 }, { 0, 0 }, { 1, 0 }, { 0.24, 0 }, r.color)
	text(b, (def and (def.en .. " ") or "") .. info.en, { 0, 0 }, { 0.24, 0 }, { 1, 0 }, { 0.4, 0 }, def and def.color or WHITE)
	e.money = text(b, "", { 0, 0 }, { 0.66, 0 }, { 1, 0 }, { 0.32, 0 }, hex("8affa0"))
	local function money()
		local c = m:GetAttribute("Combo") or 0
		e.money.Text = string.rep("★", star) .. " $" .. short(m:GetAttribute("Income") or 0) .. "/s" .. (c > 0 and "  🔗+" .. math.floor(c * Config.ComboBonus * 100 + 0.5) .. "%" or "")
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
					if not ok then warn("[Anchor] island: " .. tostring(err)) end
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
	local s = o:GetAttribute("En")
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
	rateText.Text = "+$" .. short(c.rate) .. "/s"
	devButton.Visible = c.owner == true
	refresh()
end
function on.items(list, where) items, placed = list, where refresh() end
function on.index(list) index = list end
function on.indexAdd(key) index[key] = 1 end
function on.notify(en, kind) toast(en, kind) end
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
function on.offline(cash, time) toast("While you were away: " .. "+$" .. short(cash), "epic") end
function on.announce(who, id, x)
	local mut = x and Config.Mutations[x]
	toast("🌟 " .. who .. ": " .. (mut and (mut.en .. " ") or "") .. Config.IslandName(id) .. "!", "epic")
end
function on.rebirth(who, n) toast("🌟 " .. who .. " reborn! x" .. n, "epic") end
function on.otherThrow(who, dist, anchor, from) -- бачимо, як кидають сусіди
	if busy or typeof(from) ~= "Vector3" then return end
	local folder = new("Folder", {}, world)
	Kit.parent = folder
	local ok, p = pcall(Kit.mesh, "b_anchor" .. (Config.Anchors[anchor] or Config.Anchors[1]).model)
	if not ok then folder:Destroy() return end
	local a0, a1 = new("Attachment", { Position = Vector3.new(0, 3, 0) }, p), new("Attachment", { Position = Vector3.new(0, -3, 0) }, p)
	new("Trail", { Attachment0 = a0, Attachment1 = a1, Lifetime = 0.8, LightEmission = 1, Color = ColorSequence.new(GLOW[anchor] or WHITE), Transparency = NumberSequence.new(0.2, 1) }, p)
	local t0 = os.clock()
	local conn conn = Run.RenderStepped:Connect(function()
		local k = (os.clock() - t0) / 2.6
		if k >= 1 then conn:Disconnect() folder:Destroy() return end
		Kit.set(p, CFrame.new(from + Harbor.Launch + Vector3.new(0, 10 + 24 * math.sin(k * 2.6), -math.min(dist, 900) * k)) * CFrame.Angles(k * 30, 0, 0), 1)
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
		if d then toast("🌩 " .. d.en .. " 🌩", "epic") toast(d.den) end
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
		if ok then storm = s else warn("[Anchor] storm: " .. tostring(s)) stormKey = nil end
	end
	local sky = DAY
	if storm then
		local ok, gone = pcall(storm.step, storm, dt, origin:PointToObjectSpace(cam.CFrame.Position), stormKey ~= nil)
		if not ok or gone then
			if not ok then warn("[Anchor] storm: " .. tostring(gone)) stormKey = nil end
			storm:destroy() stormFolder:Destroy() storm, stormFolder = nil, nil
		else
			local s = storm.out
			sky = { DAY[1]:Lerp(s.sky[1], s.k), DAY[2]:Lerp(s.sky[2], s.k), DAY[3]:Lerp(s.sky[3], s.k) }
			o = { dark = s.dark * s.k, tint = WHITE:Lerp(s.tint, s.k), bloom = 0.4 + s.flash }
			flash.BackgroundTransparency = 1 - math.min(0.45, s.flash)
			if s.shake > 0.05 then cam.CFrame *= CFrame.Angles(math.sin(clock * 41) * 0.003 * s.shake, math.sin(clock * 53) * 0.003 * s.shake, 0) end
		end
	else flash.BackgroundTransparency = 1 end
	showSky(storm and storm.out.k or 0)
	if storm then paintSky(sky) placeSky(cam.CFrame) end
	local z = math.floor((Map.START - origin:PointToObjectSpace(cam.CFrame.Position).Z) / Map.LEN) + 1
	zoneAir(z >= 1 and z <= #Islands.Worlds and z or nil, math.min(1, dt * 2))
	o.night, o.midnight = worldNight, worldNight and not storm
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
			stormText.Text, stormText.TextColor3 = d.en, d.color
			stormSub.Text = "🍀 x" .. d.luck .. "   " .. clockText((workspace:GetAttribute("StormEnds") or now) - now)
		else
			stormText.Text = ""
			stormSub.Text = "Next storm in " .. clockText((workspace:GetAttribute("NextStorm") or now) - now)
		end
		refit()
		task.wait(0.5)
	end
end)
refit()
task.defer(function()
	local ok, miss = pcall(Kit.missing)
	if not ok then toast("Models are missing! See the instructions", "bad") warn("[Anchor] " .. tostring(miss))
	elseif #miss > 0 then toast("Missing models: " .. #miss, "bad") warn("[Anchor] missing models: " .. table.concat(miss, ", ", 1, math.min(8, #miss)))
	else print("[Anchor] all models are here ✅") end
end)
Event:FireServer("ready")
