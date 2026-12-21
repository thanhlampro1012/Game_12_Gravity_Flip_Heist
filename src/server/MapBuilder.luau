--!strict
-- src/server/MapBuilder.luau
-- Dựng bản đồ từ nguồn dữ liệu duy nhất src/shared/MapDefinitions.luau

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
		return existing
	end
	local folder, _spec = MapBuilder.buildMap(MapDefinitions.getDefaultMap().id)
	return folder
end

return MapBuilder
