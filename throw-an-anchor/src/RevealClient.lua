--!nocheck
-- THROW AN ANCHOR! • RevealClient (LocalScript) — показує анімацію випадання на екрані гравця.
-- Кнопка «ВИТЯГТИ ОСТРІВ» унизу екрана — для перевірки. У готовій грі анімацію запускатиме кидок якоря:
--   ReplicatedStorage.PlayReveal:Fire(номерОстрова, множник)
local Players, RS, Run, Lighting = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("RunService"), game:GetService("Lighting")
local player = Players.LocalPlayer
local Mods = RS:WaitForChild("AnchorModules")
local Islands, Kit, Reveal = require(Mods:WaitForChild("Islands")), require(Mods:WaitForChild("Kit")), require(Mods:WaitForChild("Reveal"))
local uk = player.LocaleId:sub(1, 2) == "uk"
local ORIGIN = CFrame.new(0, 4000, 0) -- сцена високо в небі, її бачить лише цей гравець

local function new(c, props, parent) local o = Instance.new(c) for k, v in pairs(props) do o[k] = v end o.Parent = parent return o end
local gui = new("ScreenGui", { Name = "RevealGui", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 50 }, player:WaitForChild("PlayerGui"))
local flash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 5 }, gui)
local barT = new("Frame", { Size = UDim2.fromScale(1, 0), BackgroundColor3 = Color3.new(), BorderSizePixel = 0, ZIndex = 6 }, gui)
local barB = new("Frame", { Size = UDim2.fromScale(1, 0), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = Color3.new(), BorderSizePixel = 0, ZIndex = 6 }, gui)
local function label(y, h)
	local l = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, y), Size = UDim2.fromScale(0.9, h), BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), Visible = false, ZIndex = 7 }, gui)
	new("UIStroke", { Thickness = 4, Color = Color3.fromHex("0b0d1c") }, l)
	return l, new("UIScale", {}, l)
end
local rar, rarS = label(0.12, 0.055)
local name, nameS = label(0.19, 0.085)
local mult, multS = label(0.88, 0.1)
local btn = new("TextButton", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -110), Size = UDim2.fromOffset(280, 64), BackgroundColor3 = Color3.fromHex("ffb52e"), Text = uk and "⚓ ВИТЯГТИ ОСТРІВ" or "⚓ PULL AN ISLAND", Font = Enum.Font.FredokaOne, TextSize = 26, TextColor3 = Color3.new(1, 1, 1) }, gui)
new("UICorner", { CornerRadius = UDim.new(0, 18) }, btn)
new("UIStroke", { Thickness = 3, Color = Color3.fromHex("0b0d1c"), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, btn)
new("UIStroke", { Thickness = 2, Color = Color3.fromHex("0b0d1c") }, btn)

local SOUND = { beat = "bass.wav", hit = "collide.wav", suck = "swoosh.wav", boom = "Rocket shot.wav", thunder = "electronicpingshort.wav", slam = "collide.wav", pop = "button.wav", title = "victory.wav", fizzle = "Rocket whoosh 01.wav" }
local last = {}
Kit.sound = function(key, vol, pitch)
	if last[key] and os.clock() - last[key] < 0.05 then return end
	last[key] = os.clock()
	local s = new("Sound", { SoundId = "rbxasset://sounds/" .. SOUND[key], Volume = vol or 1, PlaybackSpeed = pitch or 1 }, gui)
	s:Play()
	game:GetService("Debris"):AddItem(s, 6)
end

local busy = false
local function play(id, m)
	if busy then return end
	busy, btn.Visible = true, false
	local cam = workspace.CurrentCamera
	local save = { cam.CameraType, cam.CFrame, cam.FieldOfView }
	local L = { "Ambient", "OutdoorAmbient", "Brightness", "ClockTime", "FogEnd", "FogColor" }
	local old = {} for _, k in ipairs(L) do old[k] = Lighting[k] end
	local hidden = {} -- чужі ефекти й інший інтерфейс ховаємо на час сцени
	for _, e in ipairs(Lighting:GetChildren()) do if e:IsA("Sky") or e:IsA("Atmosphere") or e:IsA("PostEffect") then hidden[e] = Lighting e.Parent = nil end end
	local guis = {} for _, g in ipairs(player.PlayerGui:GetChildren()) do if g:IsA("ScreenGui") and g ~= gui and g.Enabled then guis[g] = true g.Enabled = false end end
	local folder = new("Folder", { Name = "RevealScene" }, workspace)
	local cc = new("ColorCorrectionEffect", {}, Lighting)
	local bloom = new("BloomEffect", { Size = 30, Threshold = 1.1 }, Lighting)
	local rays = new("SunRaysEffect", { Intensity = 0.06 }, Lighting)
	-- небо: велика стіна позаду сцени з кольорами світу
	local sky = new("Part", { Size = Vector3.new(2048, 2048, 1), Anchored = true, CanCollide = false, CanQuery = false, CastShadow = false, Transparency = 1 }, folder)
	local back = new("SurfaceGui", { Face = Enum.NormalId.Front, CanvasSize = Vector2.new(256, 256), LightInfluence = 0, Adornee = sky }, folder)
	local grad = new("UIGradient", { Rotation = 90 }, new("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1) }, back))
	Kit.parent = folder
	local done, rv = false, nil
	local ok, err = pcall(function() rv = Reveal.new(id, setmetatable({ island = function(info) return Kit.island(info, folder) end, set = function(p, cf, s) Kit.set(p, ORIGIN * cf, s) end }, { __index = Kit }), { mult = m }) end)
	if ok then
		cam.CameraType = Enum.CameraType.Scriptable
		local info = rv.info
		rar.Text, rar.TextColor3 = Islands.RarityInfo[rv.r][uk and "uk" or "en"], rv.color
		name.Text = info[uk and "uk" or "en"]
		local w = { Color3.fromHex(info.w.sky[1]), Color3.fromHex(info.w.sky[2]), Color3.fromHex(info.w.sky[3]) }
		local n = { Color3.fromHex("04050f"), Color3.fromHex("0b0d24"), Color3.fromHex("1a1c48") }
		local conn
		conn = Run.RenderStepped:Connect(function(dt)
			local good, e = pcall(function()
				if rv:step(dt) then done = true end
				local o = rv.out
				cam.CFrame = ORIGIN * o.cam
				local v = cam.ViewportSize
				cam.FieldOfView = math.clamp(o.fov * (v.Y > v.X and 1.42 or 1), 20, 115)
				sky.CFrame = cam.CFrame * CFrame.new(0, 0, -700) * CFrame.Angles(0, math.pi, 0) -- небо завжди позаду сцени
				local a, b, c = n[1]:Lerp(w[1], o.sky), n[2]:Lerp(w[2], o.sky), n[3]:Lerp(w[3], o.sky)
				grad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(0.32, a), ColorSequenceKeypoint.new(0.5, b), ColorSequenceKeypoint.new(0.68, c), ColorSequenceKeypoint.new(1, c) })
				Lighting.ClockTime, Lighting.FogEnd = 9.5, 100000
				Lighting.Brightness = (info.w.night and 2 or 3) * (1 - o.dark * 0.85)
				local amb = (info.w.night and Color3.fromHex("8a86b8") or Color3.fromHex("9aa0b0")):Lerp(Color3.fromHex("2a2c44"), math.min(1, o.dark * 1.2))
				Lighting.Ambient, Lighting.OutdoorAmbient = amb, amb
				cc.TintColor = o.tint
				cc.Saturation = o.invert > 0.35 and -1 or 0.12
				cc.Contrast = o.invert > 0.35 and -2.6 or 0.08 -- від'ємний контраст = негатив, «удар» як в аніме
				bloom.Intensity = o.bloom
				flash.BackgroundTransparency = 1 - math.min(1, o.flash)
				barT.Size, barB.Size = UDim2.fromScale(1, 0.075 * o.bars), UDim2.fromScale(1, 0.075 * o.bars)
				rar.Visible, name.Visible = o.title > 0, o.title > 0
				rarS.Scale, nameS.Scale = math.max(o.title, 0.01), math.max(o.title, 0.01)
				if m and o.mult > 0 then
					local k = 1 - (1 - o.mult) ^ 3
					mult.Visible = true
					mult.Text = ("x%.2f"):format(1 + (m - 1) * k)
					mult.TextColor3 = o.mult >= 1 and Color3.fromHex("ffe14a") or Color3.new(1, 1, 1)
					multS.Scale = 0.75 + 0.35 * k + 0.25 * math.sin(math.min(1, o.mult) * math.pi)
				end
			end)
			if not good then warn("[Anchor] анімація:", e) done = true end
		end)
		repeat task.wait() until done
		conn:Disconnect()
	else warn("[Anchor] не вдалося запустити анімацію:", err) end
	-- повертаємо все, як було
	for _, l in ipairs({ rar, name, mult }) do l.Visible = false end
	flash.BackgroundTransparency, barT.Size, barB.Size = 1, UDim2.fromScale(1, 0), UDim2.fromScale(1, 0)
	folder:Destroy() cc:Destroy() bloom:Destroy() rays:Destroy()
	Kit.parent = workspace
	for k, v in pairs(old) do Lighting[k] = v end
	for e, p in pairs(hidden) do e.Parent = p end
	for g in pairs(guis) do g.Enabled = true end
	cam.CameraType, cam.CFrame, cam.FieldOfView = save[1], save[2], save[3]
	busy, btn.Visible = false, true
end

RS:WaitForChild("PlayReveal").Event:Connect(play)
btn.Activated:Connect(function() play(math.random(1, Islands.Count), math.floor((1 + math.random() ^ 3 * 9) * 100) / 100) end)
task.defer(function() local miss = Kit.missing() if #miss > 0 then warn("[Anchor] бракує моделей: " .. #miss .. " (" .. table.concat(miss, ", ", 1, math.min(8, #miss)) .. ")") else print("[Anchor] усі моделі на місці ✅") end end)
