--!nocheck
-- THROW AN ANCHOR! • Kit — дістає завантажені 3D-моделі й будує з них острови.
-- Моделі лежать у ReplicatedStorage > IslandModels (kit1..kit7, land1..land4)
local RS = game:GetService("ReplicatedStorage")
local Islands = require(script.Parent:WaitForChild("Islands"))
local Harbor = require(script.Parent:WaitForChild("Harbor"))
local Kit = {}
local V3 = Vector3.new
local index, native = nil, Harbor.size

-- Studio може повернути або збільшити файл під час імпорту. Три кубики REF_ у кожному файлі показують, як саме.
local function load()
	index = {}
	local folder = RS:WaitForChild("IslandModels", 10)
	assert(folder, "Немає папки ReplicatedStorage > IslandModels із завантаженими моделями")
	for _, file in ipairs(folder:GetChildren()) do
		local all = {}
		for _, p in ipairs(file:GetDescendants()) do if p:IsA("BasePart") then all[p.Name] = p end end
		local o, x, z = all.REF_O, all.REF_X, all.REF_Z
		if o and x and z then
			local dx, dz = x.CFrame.Position - o.CFrame.Position, z.CFrame.Position - o.CFrame.Position
			local unit = dx.Magnitude / 40
			local basis = CFrame.fromMatrix(Vector3.zero, dx.Unit, dz.Unit:Cross(dx.Unit), dz.Unit)
			for name, p in pairs(all) do index[name] = { part = p, unit = unit, rot = basis:Inverse() * p.CFrame.Rotation } end
		else warn("[Anchor] у файлі " .. file.Name .. " немає кубиків REF_, модель пропущено") end
	end
end
function Kit.missing()
	if not index then load() end
	local list = {}
	for name in pairs(native) do if not index["K_" .. name] then table.insert(list, name) end end
	return list
end

local rots = setmetatable({}, { __mode = "k" })
local function make(name)
	if not index then load() end
	local e = index[name]
	local p
	if e then p = e.part:Clone() rots[p] = e.rot
	else warn("[Anchor] немає моделі " .. name) p = Instance.new("Part") rots[p] = CFrame.identity end
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, true
	return p
end
local fxp = setmetatable({}, { __mode = "k" }) -- ефекти: size множить рідний розмір
local natives = setmetatable({}, { __mode = "k" })
-- size: Vector3 або число (масштаб від рідного розміру)
function Kit.set(p, cf, size)
	local L = rots[p]
	if typeof(size) == "number" or fxp[p] then size = natives[p] * size end
	local s = L:VectorToObjectSpace(size)
	p.Size = V3(math.max(math.abs(s.X), 0.05), math.max(math.abs(s.Y), 0.05), math.max(math.abs(s.Z), 0.05))
	p.CFrame = cf * L
end
Kit.parent = workspace
function Kit.turn(p) return rots[p] end
function Kit.has(name) if not index then load() end return index["K_" .. name] ~= nil end
function Kit.native(name) return native[name] end
function Kit.mesh(name, color, neon)
	local isfx = name:sub(1, 2) == "fx"
	local p = make("K_" .. (isfx and "p_" .. name or name))
	natives[p] = native[isfx and "p_" .. name or name] or V3(1, 1, 1)
	fxp[p] = isfx or nil
	if color then
		if p:IsA("MeshPart") then p.TextureID = "" end
		local sa = p:FindFirstChildOfClass("SurfaceAppearance") if sa then sa:Destroy() end
		p.Color = color
	end
	p.Material = neon and Enum.Material.Neon or Enum.Material.SmoothPlastic
	p.CastShadow = not neon
	p.Parent = Kit.parent
	return p
end

-- скеля літаючого острова (для карти)
function Kit.shape(shape, layer, color)
	local p = make(("S_%d_%d"):format(shape, layer))
	p.Color, p.Material, p.Parent = color, Enum.Material.SmoothPlastic, Kit.parent
	return p
end
local TOP = { meadow = "Grass", jungle = "Grass", fairy = "Grass", haunted = "Grass", frost = "Snow", desert = "Sand", pirate = "Sand", inferno = "Basalt", olympus = "Marble", city = "Concrete" }
-- острів → список { part, cf (відносно центра), size, role }
function Kit.island(info, parent)
	local list, w = {}, info.w
	parent = parent or Kit.parent
	for j, b in ipairs(Islands.Shapes[info.shape + 1]) do
		if b then
			local p = make(("S_%d_%d"):format(info.shape, j - 1))
			p.Color = Color3.fromHex(info.palette[j])
			p.Material = (j == 1 and Enum.Material[TOP[w.id] or "SmoothPlastic"]) or (j == 4 and w.id == "inferno" and Enum.Material.Neon) or (j ~= 4 and Enum.Material.Slate) or Enum.Material.SmoothPlastic
			p.Parent = parent
			table.insert(list, { part = p, cf = CFrame.new(b[1], b[2], b[3]), size = V3(b[4], b[5], b[6]), role = "land" })
		end
	end
	local f = Islands.Fluid[info.shape]
	if f then
		local mat, col, tr = w.glow and Enum.Material.Neon or Enum.Material.Glass, Color3.fromHex(w.fluid), w.glow and 0 or 0.25
		local function fluid(shape, cf, size) local p = Instance.new("Part") p.Shape = shape p.Material, p.Color = mat, col p.Anchored, p.CanCollide, p.CastShadow = true, false, false rots[p] = CFrame.identity p.Parent = parent table.insert(list, { part = p, cf = cf, size = size, role = "fluid", tr = tr }) end
		if f.disc then fluid(Enum.PartType.Cylinder, CFrame.new(f.disc[1], f.disc[2], f.disc[3]) * CFrame.Angles(0, 0, math.pi / 2), V3(0.8, f.disc[4] * 2, f.disc[4] * 2)) end
		if f.fall then
			for i = 1, #f.fall - 1 do
				local a, b = V3(unpack(f.fall[i])), V3(unpack(f.fall[i + 1]))
				fluid(Enum.PartType.Cylinder, CFrame.lookAt((a + b) / 2, b, math.abs((b - a).Unit.Y) > 0.99 and Vector3.xAxis or Vector3.yAxis) * CFrame.Angles(0, math.pi / 2, 0), V3((b - a).Magnitude + f.w * 0.9, f.w * 2, f.w * 2))
			end
		end
	end
	for _, q in ipairs(info.parts) do
		local p = make("K_" .. q.kit[1])
		p.Material = Enum.Material.SmoothPlastic
		p.Parent = parent
		table.insert(list, { part = p, cf = CFrame.new(q.pos) * CFrame.Angles(0, q.rot, 0), size = V3(q.kit[3], q.kit[4], q.kit[5]) * q.scale, role = "prop" })
	end
	return list
end
-- готовий острів для бази гравця (без анімації)
function Kit.model(id, cframe, scale)
	local m = Instance.new("Model") m.Name = "Island" .. id
	for _, it in ipairs(Kit.island(Islands.get(id), m)) do Kit.set(it.part, cframe * (CFrame.new(it.cf.Position * scale) * it.cf.Rotation), it.size * scale) if it.tr then it.part.Transparency = it.tr end end
	return m
end
return Kit
