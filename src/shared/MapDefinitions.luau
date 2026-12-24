--!strict
-- Dữ liệu bản đồ dùng chung cho MapBuilder và build artifacts

export type PartSpec = {
	name: string,
	className: "Part" | "SpawnLocation",
	size: Vector3,
	pos: Vector3,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean,
	transparency: number,
	attributes: { [string]: string | number | boolean }?,
}

export type TerminalSpec = {
	label: string,
	pos: Vector3,
	onCeiling: boolean,
}

export type MapSpec = {
	id: string,
	nameEn: string,
	nameVi: string,
	roomHalfX: number,
	roomHalfZ: number,
	floorY: number,
	ceilingY: number,
	ceilingSurfaceY: number,
	relicPos: Vector3,
	cagePos: Vector3,
	cageReleasePos: Vector3,
	helipadPos: Vector3,
	spawnPos: Vector3,
	guardSpawnPos: Vector3,
	lightingClockTime: number,
	lightingBrightness: number,
	ambient: Color3,
	outdoorAmbient: Color3,
	leaderboardThiefPos: Vector3,
	leaderboardThiefRotY: number,
	leaderboardGuardPos: Vector3,
	leaderboardGuardRotY: number,
	terminals: { TerminalSpec },
	patrolWaypoints: { { Vector3 } },
	parts: { PartSpec },
}

local function mkPart(
	name: string,
	size: Vector3,
	pos: Vector3,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean,
	transparency: number,
	attributes: { Role: string, TerminalIndex: number? }?
): PartSpec
	local values: { [string]: string | number | boolean } = {}
	if attributes then
		values.Role = attributes.Role
		if attributes.TerminalIndex then
			values.TerminalIndex = attributes.TerminalIndex
		end
	end
	return {
		name = name,
		className = "Part",
		size = size,
		pos = pos,
		color = color,
		material = material,
		canCollide = canCollide,
		transparency = transparency,
		attributes = if attributes then values else nil,
	}
end

local function mkSpawn(name: string, size: Vector3, pos: Vector3, color: Color3): PartSpec
	return {
		name = name,
		className = "SpawnLocation",
		size = size,
		pos = pos,
		color = color,
		material = Enum.Material.SmoothPlastic,
		canCollide = true,
		transparency = 0,
		attributes = nil,
	}
end

local MUSEUM_PARTS: { PartSpec } = {
	-- BEGIN_MAP_PARTS:museum
	mkPart("MuseumFloor", Vector3.new(90, 1, 90), Vector3.new(0, -0.5, 0), Color3.fromRGB(30, 41, 59), Enum.Material.Marble, true, 0, nil),
	mkPart("MuseumCeiling", Vector3.new(90, 1.5, 90), Vector3.new(0, 34.75, 0), Color3.fromRGB(51, 65, 85), Enum.Material.SmoothPlastic, true, 0, nil),
	mkPart("NorthWall", Vector3.new(90, 36, 2), Vector3.new(0, 17, -45), Color3.fromRGB(15, 23, 42), Enum.Material.Slate, true, 0, nil),
	mkPart("SouthWall", Vector3.new(90, 36, 2), Vector3.new(0, 17, 45), Color3.fromRGB(15, 23, 42), Enum.Material.Slate, true, 0, nil),
	mkPart("WestWall", Vector3.new(2, 36, 90), Vector3.new(-45, 17, 0), Color3.fromRGB(15, 23, 42), Enum.Material.Slate, true, 0, nil),
	mkPart("EastWall", Vector3.new(2, 36, 90), Vector3.new(45, 17, 0), Color3.fromRGB(15, 23, 42), Enum.Material.Slate, true, 0, nil),
	mkPart("GravityStripFloor", Vector3.new(2, 0.2, 80), Vector3.new(0, 0.1, 0), Color3.fromRGB(168, 85, 247), Enum.Material.Neon, false, 0, nil),
	mkPart("GravityStripCeil", Vector3.new(2, 0.2, 80), Vector3.new(0, 33.9, 0), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, false, 0, nil),
	mkPart("RelicPedestal", Vector3.new(8, 2.5, 8), Vector3.new(0, 1.25, 0), Color3.fromRGB(71, 85, 105), Enum.Material.Marble, true, 0, nil),
	mkPart("GoldenRelic", Vector3.new(3.2, 5.2, 3.2), Vector3.new(0, 5.2, 0), Color3.fromRGB(250, 204, 21), Enum.Material.Neon, false, 0, { Role = "GoldenRelic" }),
	mkPart("LaserBarrier_1", Vector3.new(10, 0.35, 0.35), Vector3.new(0, 5, -5.5), Color3.fromRGB(239, 68, 68), Enum.Material.Neon, false, 0, { Role = "LaserBarrier" }),
	mkPart("LaserBarrier_2", Vector3.new(10, 0.35, 0.35), Vector3.new(0, 5, 5.5), Color3.fromRGB(239, 68, 68), Enum.Material.Neon, false, 0, { Role = "LaserBarrier" }),
	mkPart("LaserBarrier_3", Vector3.new(0.35, 0.35, 10), Vector3.new(-5.5, 5, 0), Color3.fromRGB(239, 68, 68), Enum.Material.Neon, false, 0, { Role = "LaserBarrier" }),
	mkPart("LaserBarrier_4", Vector3.new(0.35, 0.35, 10), Vector3.new(5.5, 5, 0), Color3.fromRGB(239, 68, 68), Enum.Material.Neon, false, 0, { Role = "LaserBarrier" }),
	mkPart("Terminal_1", Vector3.new(4, 5, 3), Vector3.new(-28, 3.5, -24), Color3.fromRGB(168, 85, 247), Enum.Material.Neon, false, 0, { Role = "Terminal", TerminalIndex = 1 }),
	mkPart("Terminal_2", Vector3.new(4, 5, 3), Vector3.new(28, 3.5, -24), Color3.fromRGB(168, 85, 247), Enum.Material.Neon, false, 0, { Role = "Terminal", TerminalIndex = 2 }),
	mkPart("Terminal_3", Vector3.new(4, 5, 3), Vector3.new(-28, 30.5, 20), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, false, 0, { Role = "Terminal", TerminalIndex = 3 }),
	mkPart("Terminal_4", Vector3.new(4, 5, 3), Vector3.new(28, 30.5, 20), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, false, 0, { Role = "Terminal", TerminalIndex = 4 }),
	mkPart("CaptureCage", Vector3.new(10, 8, 10), Vector3.new(-34, 4, 28), Color3.fromRGB(239, 68, 68), Enum.Material.Glass, false, 0.78, { Role = "CaptureCageZone" }),
	mkPart("CaptureCageWallN", Vector3.new(10, 8, 0.6), Vector3.new(-34, 4, 23), Color3.fromRGB(239, 68, 68), Enum.Material.Glass, true, 0.55, { Role = "CaptureCageWall" }),
	mkPart("CaptureCageWallS", Vector3.new(10, 8, 0.6), Vector3.new(-34, 4, 33), Color3.fromRGB(239, 68, 68), Enum.Material.Glass, true, 0.55, { Role = "CaptureCageWall" }),
	mkPart("CaptureCageWallW", Vector3.new(0.6, 8, 10), Vector3.new(-39, 4, 28), Color3.fromRGB(239, 68, 68), Enum.Material.Glass, true, 0.55, { Role = "CaptureCageWall" }),
	mkPart("CaptureCageWallE", Vector3.new(0.6, 8, 10), Vector3.new(-29, 4, 28), Color3.fromRGB(239, 68, 68), Enum.Material.Glass, true, 0.55, { Role = "CaptureCageWall" }),
	mkPart("CaptureCageRoof", Vector3.new(10, 0.6, 10), Vector3.new(-34, 8.3, 28), Color3.fromRGB(239, 68, 68), Enum.Material.Glass, true, 0.55, { Role = "CaptureCageWall" }),
	mkPart("Helipad", Vector3.new(14, 0.6, 14), Vector3.new(34, 0.3, 28), Color3.fromRGB(34, 197, 94), Enum.Material.Neon, false, 0.25, { Role = "Helipad" }),
	mkPart("PatrolLaser", Vector3.new(40, 0.5, 0.5), Vector3.new(0, 6, -16), Color3.fromRGB(244, 63, 94), Enum.Material.Neon, false, 0, { Role = "PatrolLaser" }),
	mkPart("GuardBot", Vector3.new(3.5, 6, 3.5), Vector3.new(-16, 3, -12), Color3.fromRGB(249, 115, 22), Enum.Material.Metal, false, 0, { Role = "GuardBot" }),
	mkPart("GuardBotEye", Vector3.new(2.2, 0.8, 0.5), Vector3.new(-16, 4.6, -10.1), Color3.fromRGB(239, 68, 68), Enum.Material.Neon, false, 0, { Role = "GuardEye" }),
	mkPart("Pillar_NW", Vector3.new(5, 16, 5), Vector3.new(-16, 8, -14), Color3.fromRGB(51, 65, 85), Enum.Material.Marble, true, 0, { Role = "Cover" }),
	mkPart("Pillar_NE", Vector3.new(5, 16, 5), Vector3.new(16, 8, -14), Color3.fromRGB(51, 65, 85), Enum.Material.Marble, true, 0, { Role = "Cover" }),
	mkPart("Pillar_SW", Vector3.new(5, 16, 5), Vector3.new(-16, 8, 14), Color3.fromRGB(51, 65, 85), Enum.Material.Marble, true, 0, { Role = "Cover" }),
	mkPart("Pillar_SE", Vector3.new(5, 16, 5), Vector3.new(16, 8, 14), Color3.fromRGB(51, 65, 85), Enum.Material.Marble, true, 0, { Role = "Cover" }),
	mkPart("CeilBeam_NW", Vector3.new(5, 8, 5), Vector3.new(-16, 30, -14), Color3.fromRGB(30, 41, 59), Enum.Material.Slate, true, 0, { Role = "Cover" }),
	mkPart("CeilBeam_NE", Vector3.new(5, 8, 5), Vector3.new(16, 30, -14), Color3.fromRGB(30, 41, 59), Enum.Material.Slate, true, 0, { Role = "Cover" }),
	mkPart("CeilBeam_SW", Vector3.new(5, 8, 5), Vector3.new(-16, 30, 14), Color3.fromRGB(30, 41, 59), Enum.Material.Slate, true, 0, { Role = "Cover" }),
	mkPart("CeilBeam_SE", Vector3.new(5, 8, 5), Vector3.new(16, 30, 14), Color3.fromRGB(30, 41, 59), Enum.Material.Slate, true, 0, { Role = "Cover" }),
	mkPart("DisplayCase_W", Vector3.new(4, 6, 14), Vector3.new(-35, 3, -4), Color3.fromRGB(56, 189, 248), Enum.Material.Glass, true, 0.35, { Role = "Cover" }),
	mkPart("DisplayCase_E", Vector3.new(4, 6, 14), Vector3.new(35, 3, -4), Color3.fromRGB(56, 189, 248), Enum.Material.Glass, true, 0.35, { Role = "Cover" }),
	mkPart("Catwalk_W", Vector3.new(6, 1, 22), Vector3.new(-41, 16, 0), Color3.fromRGB(71, 85, 105), Enum.Material.Metal, true, 0, { Role = "Cover" }),
	mkPart("Catwalk_E", Vector3.new(6, 1, 22), Vector3.new(41, 16, 0), Color3.fromRGB(71, 85, 105), Enum.Material.Metal, true, 0, { Role = "Cover" }),
	mkPart("GravityStripFloorEW", Vector3.new(80, 0.2, 2), Vector3.new(0, 0.1, 0), Color3.fromRGB(168, 85, 247), Enum.Material.Neon, false, 0, nil),
	mkPart("GravityStripCeilEW", Vector3.new(80, 0.2, 2), Vector3.new(0, 33.9, 0), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, false, 0, nil),
	mkPart("HeliBody", Vector3.new(7, 3.5, 12), Vector3.new(34, 9.5, 35), Color3.fromRGB(30, 41, 59), Enum.Material.Metal, false, 0, { Role = "Helicopter" }),
	mkPart("HeliCockpit", Vector3.new(6.2, 2.4, 4), Vector3.new(34, 9.8, 28.5), Color3.fromRGB(56, 189, 248), Enum.Material.Glass, false, 0.35, { Role = "Helicopter" }),
	mkPart("HeliTail", Vector3.new(1.6, 1.8, 7), Vector3.new(34, 10, 41.5), Color3.fromRGB(51, 65, 85), Enum.Material.Metal, false, 0, { Role = "Helicopter" }),
	mkPart("HeliRotor", Vector3.new(15, 0.3, 1.1), Vector3.new(34, 12.2, 34.5), Color3.fromRGB(34, 197, 94), Enum.Material.Neon, false, 0, { Role = "HeliRotor" }),
	mkPart("LobbyDeckFloor", Vector3.new(22, 0.4, 14), Vector3.new(0, 0.2, 36), Color3.fromRGB(30, 58, 138), Enum.Material.Glass, true, 0.25, { Role = "LobbyDeck" }),
	mkPart("LobbyGlassRailNW", Vector3.new(7, 3.4, 0.4), Vector3.new(-7.5, 1.9, 29.2), Color3.fromRGB(56, 189, 248), Enum.Material.Glass, true, 0.45, { Role = "LobbyDeck" }),
	mkPart("LobbyGlassRailNE", Vector3.new(7, 3.4, 0.4), Vector3.new(7.5, 1.9, 29.2), Color3.fromRGB(56, 189, 248), Enum.Material.Glass, true, 0.45, { Role = "LobbyDeck" }),
	mkPart("LobbyTrimNeon", Vector3.new(22, 0.25, 0.4), Vector3.new(0, 0.45, 29.2), Color3.fromRGB(168, 85, 247), Enum.Material.Neon, false, 0, { Role = "LobbyDeck" }),
	mkPart("LobbyArchL", Vector3.new(0.8, 7.5, 0.8), Vector3.new(-10.6, 3.95, 29.2), Color3.fromRGB(168, 85, 247), Enum.Material.Neon, false, 0, { Role = "LobbyDeck" }),
	mkPart("LobbyArchR", Vector3.new(0.8, 7.5, 0.8), Vector3.new(10.6, 3.95, 29.2), Color3.fromRGB(168, 85, 247), Enum.Material.Neon, false, 0, { Role = "LobbyDeck" }),
	mkPart("LobbyArchTop", Vector3.new(22, 0.8, 0.8), Vector3.new(0, 7.5, 29.2), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, false, 0, { Role = "LobbyDeck" }),
	mkSpawn("HeistSpawn", Vector3.new(8, 1, 8), Vector3.new(0, 0.5, 34), Color3.fromRGB(168, 85, 247)),
	-- END_MAP_PARTS:museum
}

local ORBITAL_PARTS: { PartSpec } = {
	mkPart("MuseumFloor", Vector3.new(96, 1, 96), Vector3.new(0, -0.5, 0), Color3.fromRGB(17, 24, 39), Enum.Material.Metal, true, 0, nil),
	mkPart("MuseumCeiling", Vector3.new(96, 1.5, 96), Vector3.new(0, 38.75, 0), Color3.fromRGB(30, 41, 59), Enum.Material.Metal, true, 0, nil),
	mkPart("NorthWall", Vector3.new(96, 40, 2), Vector3.new(0, 19, -48), Color3.fromRGB(15, 23, 42), Enum.Material.Metal, true, 0, nil),
	mkPart("SouthWall", Vector3.new(96, 40, 2), Vector3.new(0, 19, 48), Color3.fromRGB(15, 23, 42), Enum.Material.Metal, true, 0, nil),
	mkPart("WestWall", Vector3.new(2, 40, 96), Vector3.new(-48, 19, 0), Color3.fromRGB(15, 23, 42), Enum.Material.Glass, true, 0.25, nil),
	mkPart("EastWall", Vector3.new(2, 40, 96), Vector3.new(48, 19, 0), Color3.fromRGB(15, 23, 42), Enum.Material.Glass, true, 0.25, nil),
	mkPart("GravityStripFloor", Vector3.new(2, 0.2, 86), Vector3.new(0, 0.1, 0), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, false, 0, nil),
	mkPart("GravityStripFloorEW", Vector3.new(86, 0.2, 2), Vector3.new(0, 0.1, 0), Color3.fromRGB(249, 115, 22), Enum.Material.Neon, false, 0, nil),
	mkPart("GravityStripCeil", Vector3.new(2, 0.2, 86), Vector3.new(0, 37.9, 0), Color3.fromRGB(249, 115, 22), Enum.Material.Neon, false, 0, nil),
	mkPart("GravityStripCeilEW", Vector3.new(86, 0.2, 2), Vector3.new(0, 37.9, 0), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, false, 0, nil),
	mkPart("RelicPedestal", Vector3.new(8, 2.5, 8), Vector3.new(0, 1.25, 0), Color3.fromRGB(51, 65, 85), Enum.Material.Metal, true, 0, nil),
	mkPart("GoldenRelic", Vector3.new(3.2, 5.2, 3.2), Vector3.new(0, 5.2, 0), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, false, 0, { Role = "GoldenRelic" }),
	mkPart("LaserBarrier_1", Vector3.new(10, 0.35, 0.35), Vector3.new(0, 5, -5.5), Color3.fromRGB(249, 115, 22), Enum.Material.Neon, false, 0, { Role = "LaserBarrier" }),
	mkPart("LaserBarrier_2", Vector3.new(10, 0.35, 0.35), Vector3.new(0, 5, 5.5), Color3.fromRGB(249, 115, 22), Enum.Material.Neon, false, 0, { Role = "LaserBarrier" }),
	mkPart("LaserBarrier_3", Vector3.new(0.35, 0.35, 10), Vector3.new(-5.5, 5, 0), Color3.fromRGB(249, 115, 22), Enum.Material.Neon, false, 0, { Role = "LaserBarrier" }),
	mkPart("LaserBarrier_4", Vector3.new(0.35, 0.35, 10), Vector3.new(5.5, 5, 0), Color3.fromRGB(249, 115, 22), Enum.Material.Neon, false, 0, { Role = "LaserBarrier" }),
	mkPart("Terminal_1", Vector3.new(4, 5, 3), Vector3.new(-34, 3.5, 0), Color3.fromRGB(168, 85, 247), Enum.Material.Neon, false, 0, { Role = "Terminal", TerminalIndex = 1 }),
	mkPart("Terminal_2", Vector3.new(4, 5, 3), Vector3.new(34, 3.5, 0), Color3.fromRGB(168, 85, 247), Enum.Material.Neon, false, 0, { Role = "Terminal", TerminalIndex = 2 }),
	mkPart("Terminal_3", Vector3.new(4, 5, 3), Vector3.new(0, 34.5, -30), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, false, 0, { Role = "Terminal", TerminalIndex = 3 }),
	mkPart("Terminal_4", Vector3.new(4, 5, 3), Vector3.new(0, 34.5, 22), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, false, 0, { Role = "Terminal", TerminalIndex = 4 }),
	mkPart("CaptureCage", Vector3.new(10, 8, 10), Vector3.new(-36, 4, -30), Color3.fromRGB(239, 68, 68), Enum.Material.Glass, false, 0.78, { Role = "CaptureCageZone" }),
	mkPart("CaptureCageWallN", Vector3.new(10, 8, 0.6), Vector3.new(-36, 4, -35), Color3.fromRGB(239, 68, 68), Enum.Material.Glass, true, 0.55, { Role = "CaptureCageWall" }),
	mkPart("CaptureCageWallS", Vector3.new(10, 8, 0.6), Vector3.new(-36, 4, -25), Color3.fromRGB(239, 68, 68), Enum.Material.Glass, true, 0.55, { Role = "CaptureCageWall" }),
	mkPart("CaptureCageWallW", Vector3.new(0.6, 8, 10), Vector3.new(-41, 4, -30), Color3.fromRGB(239, 68, 68), Enum.Material.Glass, true, 0.55, { Role = "CaptureCageWall" }),
	mkPart("CaptureCageWallE", Vector3.new(0.6, 8, 10), Vector3.new(-31, 4, -30), Color3.fromRGB(239, 68, 68), Enum.Material.Glass, true, 0.55, { Role = "CaptureCageWall" }),
	mkPart("CaptureCageRoof", Vector3.new(10, 0.6, 10), Vector3.new(-36, 8.3, -30), Color3.fromRGB(239, 68, 68), Enum.Material.Glass, true, 0.55, { Role = "CaptureCageWall" }),
	mkPart("Helipad", Vector3.new(14, 0.6, 14), Vector3.new(36, 0.3, -30), Color3.fromRGB(34, 197, 94), Enum.Material.Neon, false, 0.25, { Role = "Helipad" }),
	mkPart("HeliBody", Vector3.new(8, 5, 8), Vector3.new(36, 8, -38), Color3.fromRGB(71, 85, 105), Enum.Material.Metal, false, 0, { Role = "Helicopter" }),
	mkPart("HeliCockpit", Vector3.new(6, 3, 4), Vector3.new(36, 8.5, -33), Color3.fromRGB(56, 189, 248), Enum.Material.Glass, false, 0.35, { Role = "Helicopter" }),
	mkPart("HeliRotor", Vector3.new(14, 0.35, 1.2), Vector3.new(36, 11.4, -36), Color3.fromRGB(34, 197, 94), Enum.Material.Neon, false, 0, { Role = "HeliRotor" }),
	mkPart("Bulkhead_NW", Vector3.new(12, 14, 3), Vector3.new(-18, 7, -18), Color3.fromRGB(51, 65, 85), Enum.Material.Metal, true, 0, { Role = "Cover" }),
	mkPart("Bulkhead_NE", Vector3.new(12, 14, 3), Vector3.new(18, 7, -18), Color3.fromRGB(51, 65, 85), Enum.Material.Metal, true, 0, { Role = "Cover" }),
	mkPart("Bulkhead_SW", Vector3.new(12, 14, 3), Vector3.new(-18, 7, 18), Color3.fromRGB(51, 65, 85), Enum.Material.Metal, true, 0, { Role = "Cover" }),
	mkPart("Bulkhead_SE", Vector3.new(12, 14, 3), Vector3.new(18, 7, 18), Color3.fromRGB(51, 65, 85), Enum.Material.Metal, true, 0, { Role = "Cover" }),
	mkPart("CeilBulkhead_W", Vector3.new(5, 10, 20), Vector3.new(-20, 33, 0), Color3.fromRGB(30, 41, 59), Enum.Material.Metal, true, 0, { Role = "Cover" }),
	mkPart("CeilBulkhead_E", Vector3.new(5, 10, 20), Vector3.new(20, 33, 0), Color3.fromRGB(30, 41, 59), Enum.Material.Metal, true, 0, { Role = "Cover" }),
	mkPart("Catwalk_N", Vector3.new(24, 1, 5), Vector3.new(0, 18, -42), Color3.fromRGB(71, 85, 105), Enum.Material.Metal, true, 0, { Role = "Cover" }),
	mkPart("Catwalk_S", Vector3.new(24, 1, 5), Vector3.new(0, 18, 42), Color3.fromRGB(71, 85, 105), Enum.Material.Metal, true, 0, { Role = "Cover" }),
	mkPart("PatrolLaser", Vector3.new(44, 0.5, 0.5), Vector3.new(0, 6, -16), Color3.fromRGB(249, 115, 22), Enum.Material.Neon, false, 0, { Role = "PatrolLaser" }),
	mkPart("GuardBot", Vector3.new(3.5, 6, 3.5), Vector3.new(-16, 3, -12), Color3.fromRGB(249, 115, 22), Enum.Material.Metal, false, 0, { Role = "GuardBot" }),
	mkPart("GuardBotEye", Vector3.new(2.2, 0.8, 0.5), Vector3.new(-16, 4.6, -10.1), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, false, 0, { Role = "GuardEye" }),
	mkPart("LobbyDeckFloor", Vector3.new(22, 0.4, 14), Vector3.new(0, 0.2, 40), Color3.fromRGB(30, 58, 138), Enum.Material.Glass, true, 0.25, { Role = "LobbyDeck" }),
	mkPart("LobbyGlassRailNW", Vector3.new(7, 3.4, 0.4), Vector3.new(-7.5, 1.9, 33.2), Color3.fromRGB(56, 189, 248), Enum.Material.Glass, true, 0.45, { Role = "LobbyDeck" }),
	mkPart("LobbyGlassRailNE", Vector3.new(7, 3.4, 0.4), Vector3.new(7.5, 1.9, 33.2), Color3.fromRGB(56, 189, 248), Enum.Material.Glass, true, 0.45, { Role = "LobbyDeck" }),
	mkPart("LobbyTrimNeon", Vector3.new(22, 0.25, 0.4), Vector3.new(0, 0.45, 33.2), Color3.fromRGB(168, 85, 247), Enum.Material.Neon, false, 0, { Role = "LobbyDeck" }),
	mkPart("LobbyArchL", Vector3.new(0.8, 7.5, 0.8), Vector3.new(-10.6, 3.95, 33.2), Color3.fromRGB(168, 85, 247), Enum.Material.Neon, false, 0, { Role = "LobbyDeck" }),
	mkPart("LobbyArchR", Vector3.new(0.8, 7.5, 0.8), Vector3.new(10.6, 3.95, 33.2), Color3.fromRGB(168, 85, 247), Enum.Material.Neon, false, 0, { Role = "LobbyDeck" }),
	mkPart("LobbyArchTop", Vector3.new(22, 0.8, 0.8), Vector3.new(0, 7.5, 33.2), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, false, 0, { Role = "LobbyDeck" }),
	mkSpawn("HeistSpawn", Vector3.new(8, 1, 8), Vector3.new(0, 0.5, 38), Color3.fromRGB(56, 189, 248)),
}

local MAPS: { [string]: MapSpec } = {
	museum = {
		id = "museum",
		nameEn = "Gravity Museum",
		nameVi = "Bảo Tàng Trọng Lực",
		roomHalfX = 45,
		roomHalfZ = 45,
		floorY = 2.5,
		ceilingY = 31.5,
		ceilingSurfaceY = 34,
		relicPos = Vector3.new(0, 5.5, 0),
		cagePos = Vector3.new(-34, 4, 28),
		cageReleasePos = Vector3.new(-26, 3.5, 28),
		helipadPos = Vector3.new(34, 3, 28),
		spawnPos = Vector3.new(0, 0.5, 34),
		guardSpawnPos = Vector3.new(0, 2.5, -28),
		lightingClockTime = 2.0,
		lightingBrightness = 1.6,
		ambient = Color3.fromRGB(80, 90, 120),
		outdoorAmbient = Color3.fromRGB(50, 60, 95),
		leaderboardThiefPos = Vector3.new(-16, 7.5, 43.2),
		leaderboardThiefRotY = 0,
		leaderboardGuardPos = Vector3.new(16, 7.5, 43.2),
		leaderboardGuardRotY = 0,
		terminals = {
			{ label = "T1-Floor", pos = Vector3.new(-28, 3.5, -24), onCeiling = false },
			{ label = "T2-Floor", pos = Vector3.new(28, 3.5, -24), onCeiling = false },
			{ label = "T3-Ceil", pos = Vector3.new(-28, 30.5, 20), onCeiling = true },
			{ label = "T4-Ceil", pos = Vector3.new(28, 30.5, 20), onCeiling = true },
		},
		patrolWaypoints = {
			{ Vector3.new(-26, 3, -24), Vector3.new(26, 3, -24), Vector3.new(26, 3, 22), Vector3.new(-26, 3, 22) },
			{ Vector3.new(-8, 3, -8), Vector3.new(8, 3, -8), Vector3.new(8, 3, 8), Vector3.new(-8, 3, 8) },
			{ Vector3.new(24, 3, 20), Vector3.new(34, 3, 16), Vector3.new(24, 3, 30) },
		},
		parts = MUSEUM_PARTS,
	},
	orbital_station = {
		id = "orbital_station",
		nameEn = "Orbital Space Station",
		nameVi = "Ga Tàu Vũ Trụ",
		roomHalfX = 48,
		roomHalfZ = 48,
		floorY = 2.5,
		ceilingY = 35.5,
		ceilingSurfaceY = 38,
		relicPos = Vector3.new(0, 5.5, 0),
		cagePos = Vector3.new(-36, 4, -30),
		cageReleasePos = Vector3.new(-28, 3.5, -30),
		helipadPos = Vector3.new(36, 3, -30),
		spawnPos = Vector3.new(0, 0.5, 38),
		guardSpawnPos = Vector3.new(0, 2.5, -26),
		lightingClockTime = 0.0,
		lightingBrightness = 1.4,
		ambient = Color3.fromRGB(60, 90, 140),
		outdoorAmbient = Color3.fromRGB(30, 45, 90),
		leaderboardThiefPos = Vector3.new(-18, 7.5, 46.2),
		leaderboardThiefRotY = 0,
		leaderboardGuardPos = Vector3.new(18, 7.5, 46.2),
		leaderboardGuardRotY = 0,
		terminals = {
			{ label = "S1-West", pos = Vector3.new(-34, 3.5, 0), onCeiling = false },
			{ label = "S2-East", pos = Vector3.new(34, 3.5, 0), onCeiling = false },
			{ label = "S3-CeilN", pos = Vector3.new(0, 34.5, -30), onCeiling = true },
			{ label = "S4-CeilS", pos = Vector3.new(0, 34.5, 22), onCeiling = true },
		},
		patrolWaypoints = {
			{ Vector3.new(-28, 3, -2), Vector3.new(-28, 3, 28), Vector3.new(28, 3, 28), Vector3.new(28, 3, -2) },
			{ Vector3.new(-10, 3, 10), Vector3.new(10, 3, 10), Vector3.new(10, 3, -10), Vector3.new(-10, 3, -10) },
			{ Vector3.new(26, 3, -18), Vector3.new(36, 3, -18), Vector3.new(26, 3, -30) },
		},
		parts = ORBITAL_PARTS,
	},
}

local MAP_ORDER: { string } = { "museum", "orbital_station" }

local MapDefinitions = {}

function MapDefinitions.getMapOrder(): { string }
	return MAP_ORDER
end

function MapDefinitions.getDefaultMap(): MapSpec
	return MAPS.museum
end

function MapDefinitions.getMap(mapId: string): MapSpec
	local spec = MAPS[mapId]
	if spec then
		return spec
	end
	return MAPS.museum
end

return MapDefinitions
