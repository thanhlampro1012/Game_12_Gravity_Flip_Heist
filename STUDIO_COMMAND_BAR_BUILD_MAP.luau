--!strict
-- Dựng lại bản đồ Bảo Tàng trực tiếp từ Command Bar trong Roblox Studio

local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local old = Workspace:FindFirstChild("GravityHeistMap")
if old then
	old:Destroy()
end
local folder = Instance.new("Folder")
folder.Name = "GravityHeistMap"
folder:SetAttribute("MapId", "museum")
folder.Parent = Workspace

local function mk(name: string, size: Vector3, pos: Vector3, col: Color3, mat: Enum.Material, collide: boolean?, transp: number?, role: string?)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Position = pos
	p.Color = col
	p.Material = mat
	p.Anchored = true
	p.CanCollide = if collide == nil then true else collide
	p.Transparency = transp or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if role then
		p:SetAttribute("Role", role)
	end
	p.Parent = folder
	return p
end

mk("MuseumFloor", Vector3.new(90, 1, 90), Vector3.new(0, -0.5, 0), Color3.fromRGB(30, 41, 59), Enum.Material.Marble)
mk("MuseumCeiling", Vector3.new(90, 1.5, 90), Vector3.new(0, 34.75, 0), Color3.fromRGB(51, 65, 85), Enum.Material.SmoothPlastic)
mk("NorthWall", Vector3.new(90, 36, 2), Vector3.new(0, 17, -45), Color3.fromRGB(15, 23, 42), Enum.Material.Slate)
mk("SouthWall", Vector3.new(90, 36, 2), Vector3.new(0, 17, 45), Color3.fromRGB(15, 23, 42), Enum.Material.Slate)
mk("WestWall", Vector3.new(2, 36, 90), Vector3.new(-45, 17, 0), Color3.fromRGB(15, 23, 42), Enum.Material.Slate)
mk("EastWall", Vector3.new(2, 36, 90), Vector3.new(45, 17, 0), Color3.fromRGB(15, 23, 42), Enum.Material.Slate)
mk("GravityStripFloor", Vector3.new(2, 0.2, 80), Vector3.new(0, 0.1, 0), Color3.fromRGB(168, 85, 247), Enum.Material.Neon, false)
mk("GravityStripCeil", Vector3.new(2, 0.2, 80), Vector3.new(0, 33.9, 0), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, false)
mk("RelicPedestal", Vector3.new(8, 2.5, 8), Vector3.new(0, 1.25, 0), Color3.fromRGB(71, 85, 105), Enum.Material.Marble)
mk("GoldenRelic", Vector3.new(3.2, 5.2, 3.2), Vector3.new(0, 5.2, 0), Color3.fromRGB(250, 204, 21), Enum.Material.Neon, false, 0, "GoldenRelic")
mk("LaserBarrier_1", Vector3.new(10, 0.35, 0.35), Vector3.new(0, 5, -5.5), Color3.fromRGB(239, 68, 68), Enum.Material.Neon, false, 0, "LaserBarrier")
mk("LaserBarrier_2", Vector3.new(10, 0.35, 0.35), Vector3.new(0, 5, 5.5), Color3.fromRGB(239, 68, 68), Enum.Material.Neon, false, 0, "LaserBarrier")
mk("LaserBarrier_3", Vector3.new(0.35, 0.35, 10), Vector3.new(-5.5, 5, 0), Color3.fromRGB(239, 68, 68), Enum.Material.Neon, false, 0, "LaserBarrier")
mk("LaserBarrier_4", Vector3.new(0.35, 0.35, 10), Vector3.new(5.5, 5, 0), Color3.fromRGB(239, 68, 68), Enum.Material.Neon, false, 0, "LaserBarrier")
local t1 = mk("Terminal_1", Vector3.new(4, 5, 3), Vector3.new(-28, 3.5, -24), Color3.fromRGB(168, 85, 247), Enum.Material.Neon, false, 0, "Terminal")
t1:SetAttribute("TerminalIndex", 1)
local t2 = mk("Terminal_2", Vector3.new(4, 5, 3), Vector3.new(28, 3.5, -24), Color3.fromRGB(168, 85, 247), Enum.Material.Neon, false, 0, "Terminal")
t2:SetAttribute("TerminalIndex", 2)
local t3 = mk("Terminal_3", Vector3.new(4, 5, 3), Vector3.new(-28, 30.5, 20), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, false, 0, "Terminal")
t3:SetAttribute("TerminalIndex", 3)
local t4 = mk("Terminal_4", Vector3.new(4, 5, 3), Vector3.new(28, 30.5, 20), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, false, 0, "Terminal")
t4:SetAttribute("TerminalIndex", 4)
mk("CaptureCage", Vector3.new(10, 8, 10), Vector3.new(-34, 4, 28), Color3.fromRGB(239, 68, 68), Enum.Material.Glass, false, 0.78, "CaptureCageZone")
mk("CaptureCageWallN", Vector3.new(10, 8, 0.6), Vector3.new(-34, 4, 23), Color3.fromRGB(239, 68, 68), Enum.Material.Glass, true, 0.55, "CaptureCageWall")
mk("CaptureCageWallS", Vector3.new(10, 8, 0.6), Vector3.new(-34, 4, 33), Color3.fromRGB(239, 68, 68), Enum.Material.Glass, true, 0.55, "CaptureCageWall")
mk("CaptureCageWallW", Vector3.new(0.6, 8, 10), Vector3.new(-39, 4, 28), Color3.fromRGB(239, 68, 68), Enum.Material.Glass, true, 0.55, "CaptureCageWall")
mk("CaptureCageWallE", Vector3.new(0.6, 8, 10), Vector3.new(-29, 4, 28), Color3.fromRGB(239, 68, 68), Enum.Material.Glass, true, 0.55, "CaptureCageWall")
mk("CaptureCageRoof", Vector3.new(10, 0.6, 10), Vector3.new(-34, 8.3, 28), Color3.fromRGB(239, 68, 68), Enum.Material.Glass, true, 0.55, "CaptureCageWall")
mk("Helipad", Vector3.new(14, 0.6, 14), Vector3.new(34, 0.3, 28), Color3.fromRGB(34, 197, 94), Enum.Material.Neon, false, 0.25, "Helipad")
mk("PatrolLaser", Vector3.new(40, 0.5, 0.5), Vector3.new(0, 6, -16), Color3.fromRGB(244, 63, 94), Enum.Material.Neon, false, 0, "PatrolLaser")
mk("GuardBot", Vector3.new(3.5, 6, 3.5), Vector3.new(-16, 3, -12), Color3.fromRGB(249, 115, 22), Enum.Material.Metal, false, 0, "GuardBot")
mk("GuardBotEye", Vector3.new(2.2, 0.8, 0.5), Vector3.new(-16, 4.6, -10.1), Color3.fromRGB(239, 68, 68), Enum.Material.Neon, false, 0, "GuardEye")
mk("Pillar_NW", Vector3.new(5, 16, 5), Vector3.new(-16, 8, -14), Color3.fromRGB(51, 65, 85), Enum.Material.Marble, true, 0, "Cover")
mk("Pillar_NE", Vector3.new(5, 16, 5), Vector3.new(16, 8, -14), Color3.fromRGB(51, 65, 85), Enum.Material.Marble, true, 0, "Cover")
mk("Pillar_SW", Vector3.new(5, 16, 5), Vector3.new(-16, 8, 14), Color3.fromRGB(51, 65, 85), Enum.Material.Marble, true, 0, "Cover")
mk("Pillar_SE", Vector3.new(5, 16, 5), Vector3.new(16, 8, 14), Color3.fromRGB(51, 65, 85), Enum.Material.Marble, true, 0, "Cover")
mk("CeilBeam_NW", Vector3.new(5, 8, 5), Vector3.new(-16, 30, -14), Color3.fromRGB(30, 41, 59), Enum.Material.Slate, true, 0, "Cover")
mk("CeilBeam_NE", Vector3.new(5, 8, 5), Vector3.new(16, 30, -14), Color3.fromRGB(30, 41, 59), Enum.Material.Slate, true, 0, "Cover")
mk("CeilBeam_SW", Vector3.new(5, 8, 5), Vector3.new(-16, 30, 14), Color3.fromRGB(30, 41, 59), Enum.Material.Slate, true, 0, "Cover")
mk("CeilBeam_SE", Vector3.new(5, 8, 5), Vector3.new(16, 30, 14), Color3.fromRGB(30, 41, 59), Enum.Material.Slate, true, 0, "Cover")
mk("DisplayCase_W", Vector3.new(4, 6, 14), Vector3.new(-35, 3, -4), Color3.fromRGB(56, 189, 248), Enum.Material.Glass, true, 0.35, "Cover")
mk("DisplayCase_E", Vector3.new(4, 6, 14), Vector3.new(35, 3, -4), Color3.fromRGB(56, 189, 248), Enum.Material.Glass, true, 0.35, "Cover")
mk("Catwalk_W", Vector3.new(6, 1, 22), Vector3.new(-41, 16, 0), Color3.fromRGB(71, 85, 105), Enum.Material.Metal, true, 0, "Cover")
mk("Catwalk_E", Vector3.new(6, 1, 22), Vector3.new(41, 16, 0), Color3.fromRGB(71, 85, 105), Enum.Material.Metal, true, 0, "Cover")
mk("GravityStripFloorEW", Vector3.new(80, 0.2, 2), Vector3.new(0, 0.1, 0), Color3.fromRGB(168, 85, 247), Enum.Material.Neon, false)
mk("GravityStripCeilEW", Vector3.new(80, 0.2, 2), Vector3.new(0, 33.9, 0), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, false)
mk("HeliBody", Vector3.new(7, 3.5, 12), Vector3.new(34, 9.5, 35), Color3.fromRGB(30, 41, 59), Enum.Material.Metal, false, 0, "Helicopter")
mk("HeliCockpit", Vector3.new(6.2, 2.4, 4), Vector3.new(34, 9.8, 28.5), Color3.fromRGB(56, 189, 248), Enum.Material.Glass, false, 0.35, "Helicopter")
mk("HeliTail", Vector3.new(1.6, 1.8, 7), Vector3.new(34, 10, 41.5), Color3.fromRGB(51, 65, 85), Enum.Material.Metal, false, 0, "Helicopter")
mk("HeliRotor", Vector3.new(15, 0.3, 1.1), Vector3.new(34, 12.2, 34.5), Color3.fromRGB(34, 197, 94), Enum.Material.Neon, false, 0, "HeliRotor")
mk("LobbyDeckFloor", Vector3.new(22, 0.4, 14), Vector3.new(0, 0.2, 36), Color3.fromRGB(30, 58, 138), Enum.Material.Glass, true, 0.25, "LobbyDeck")
mk("LobbyGlassRailNW", Vector3.new(7, 3.4, 0.4), Vector3.new(-7.5, 1.9, 29.2), Color3.fromRGB(56, 189, 248), Enum.Material.Glass, true, 0.45, "LobbyDeck")
mk("LobbyGlassRailNE", Vector3.new(7, 3.4, 0.4), Vector3.new(7.5, 1.9, 29.2), Color3.fromRGB(56, 189, 248), Enum.Material.Glass, true, 0.45, "LobbyDeck")
mk("LobbyTrimNeon", Vector3.new(22, 0.25, 0.4), Vector3.new(0, 0.45, 29.2), Color3.fromRGB(168, 85, 247), Enum.Material.Neon, false, 0, "LobbyDeck")
mk("LobbyArchL", Vector3.new(0.8, 7.5, 0.8), Vector3.new(-10.6, 3.95, 29.2), Color3.fromRGB(168, 85, 247), Enum.Material.Neon, false, 0, "LobbyDeck")
mk("LobbyArchR", Vector3.new(0.8, 7.5, 0.8), Vector3.new(10.6, 3.95, 29.2), Color3.fromRGB(168, 85, 247), Enum.Material.Neon, false, 0, "LobbyDeck")
mk("LobbyArchTop", Vector3.new(22, 0.8, 0.8), Vector3.new(0, 7.5, 29.2), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, false, 0, "LobbyDeck")

local spawn = Instance.new("SpawnLocation")
spawn.Name = "HeistSpawn"
spawn.Size = Vector3.new(8, 1, 8)
spawn.Position = Vector3.new(0, 0.5, 34)
spawn.Anchored = true
spawn.Neutral = true
spawn.Enabled = true
spawn.Color = Color3.fromRGB(168, 85, 247)
spawn.Parent = folder

Lighting.ClockTime = 2.0
Lighting.Brightness = 1.6
Lighting.Ambient = Color3.fromRGB(80, 90, 120)
Lighting.OutdoorAmbient = Color3.fromRGB(50, 60, 95)
print("[OK] Built GravityHeistMap (museum)!")
