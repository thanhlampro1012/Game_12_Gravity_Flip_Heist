--!strict
-- Dựng bản đồ từ cấu hình trong MapDefinitions

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local MapDefinitions = require(Shared:WaitForChild("MapDefinitions"))

type PartSpec = MapDefinitions.PartSpec
type MapSpec = MapDefinitions.MapSpec

local MapBuilder = {}

local function createPartFromSpec(parent: Instance, spec: PartSpec): BasePart
	local inst: BasePart
	if spec.className == "SpawnLocation" then
		local sp = Instance.new("SpawnLocation")
		sp.Neutral = true
		sp.Enabled = true
		inst = sp
	else
		inst = Instance.new("Part")
	end
	inst.Name = spec.name
	inst.Size = spec.size
	inst.Position = spec.pos
	inst.Color = spec.color
	inst.Material = spec.material
	inst.Anchored = true
	inst.CanCollide = spec.canCollide
	inst.Transparency = spec.transparency
	inst.TopSurface = Enum.SurfaceType.Smooth
	inst.BottomSurface = Enum.SurfaceType.Smooth
	if spec.attributes then
		for attrKey, attrVal in pairs(spec.attributes) do
			inst:SetAttribute(attrKey, attrVal)
		end
	end
	inst.Parent = parent
	return inst
end

local function ensurePointLight(part: BasePart, name: string, color: Color3, range: number, brightness: number)
	if part:FindFirstChild(name) then
		return
	end
	local light = Instance.new("PointLight")
	light.Name = name
	light.Color = color
	light.Range = range
	light.Brightness = brightness
	light.Shadows = false
	light.Parent = part
end

local function decorateMapLighting(folder: Folder, spec: MapSpec)
	local relic = folder:FindFirstChild("GoldenRelic")
	if relic and relic:IsA("BasePart") then
		local rCol = if spec.id == "orbital_station" then Color3.fromRGB(56, 189, 248) else Color3.fromRGB(250, 204, 21)
		ensurePointLight(relic, "RelicLight", rCol, 22, 1.6)
	end
	for i, tmSpec in ipairs(spec.terminals) do
		local tm = folder:FindFirstChild("Terminal_" .. tostring(i))
		if tm and tm:IsA("BasePart") then
			local tCol = if tmSpec.onCeiling then Color3.fromRGB(56, 189, 248) else Color3.fromRGB(168, 85, 247)
			ensurePointLight(tm, "TermLight", tCol, 16, 1.1)
		end
	end
	local heli = folder:FindFirstChild("Helipad")
	if heli and heli:IsA("BasePart") then
		ensurePointLight(heli, "HeliLight", Color3.fromRGB(34, 197, 94), 24, 1.3)
	end
	local cage = folder:FindFirstChild("CaptureCage")
	if cage and cage:IsA("BasePart") then
		ensurePointLight(cage, "CageLight", Color3.fromRGB(239, 68, 68), 18, 1.1)
	end
	local lobbyArch = folder:FindFirstChild("LobbyArchTop")
	if lobbyArch and lobbyArch:IsA("BasePart") then
		ensurePointLight(lobbyArch, "LobbyDeckLight", Color3.fromRGB(56, 189, 248), 20, 1.0)
	end
end

function MapBuilder.buildMap(mapId: string): (Folder, MapSpec)
	local spec = MapDefinitions.getMap(mapId)
	local existing = Workspace:FindFirstChild(GameConfig.MAP_FOLDER_NAME)
	if existing then
		existing:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = GameConfig.MAP_FOLDER_NAME
	folder:SetAttribute("MapId", spec.id)
	folder.Parent = Workspace

	for _, partSpec in ipairs(spec.parts) do
		createPartFromSpec(folder, partSpec)
	end
	decorateMapLighting(folder, spec)

	Lighting.ClockTime = spec.lightingClockTime
	Lighting.Brightness = spec.lightingBrightness
	Lighting.Ambient = spec.ambient
	Lighting.OutdoorAmbient = spec.outdoorAmbient
	return folder, spec
end

function MapBuilder.ensureMapBuilt(): Folder
	local existing = Workspace:FindFirstChild(GameConfig.MAP_FOLDER_NAME)
	if existing and existing:IsA("Folder") and existing:FindFirstChild("CaptureCageWallN") and existing:FindFirstChild("LaserBarrier_4") and existing:FindFirstChild("Pillar_NW") and existing:FindFirstChild("HeliRotor") then
		local defaultSpec = MapDefinitions.getDefaultMap()
		if existing:GetAttribute("MapId") == nil then
			existing:SetAttribute("MapId", defaultSpec.id)
		end
		-- Đồng bộ lại Attributes & Lighting khi nạp trực tiếp từ MVP.rbxlx (XML không giữ Roblox Attributes)
		for _, partSpec in ipairs(defaultSpec.parts) do
			if partSpec.attributes then
				local inst = existing:FindFirstChild(partSpec.name)
				if inst and inst:IsA("BasePart") then
					for attrKey, attrVal in pairs(partSpec.attributes) do
						if inst:GetAttribute(attrKey) == nil then
							inst:SetAttribute(attrKey, attrVal)
						end
					end
				end
			end
		end
		Lighting.ClockTime = defaultSpec.lightingClockTime
		Lighting.Brightness = defaultSpec.lightingBrightness
		Lighting.Ambient = defaultSpec.ambient
		Lighting.OutdoorAmbient = defaultSpec.outdoorAmbient
		decorateMapLighting(existing, defaultSpec)
		return existing
	end
	local folder, _spec = MapBuilder.buildMap(MapDefinitions.getDefaultMap().id)
	return folder
end

return MapBuilder
