--!strict
-- Điều khiển 3 robot bảo vệ và bot siêu trộm khi chơi solo

type Vars = { [string]: string | number }

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local MapDefinitions = require(Shared:WaitForChild("MapDefinitions"))

type MapSpec = MapDefinitions.MapSpec
type GuardAIState = "PATROL" | "ALERT" | "CHASE" | "RETURN"
type GuardKind = "LASER_PATROL" | "SOUND_HUNTER" | "HELIPAD_WARDEN"

export type AICallbacks = {
	hasLineOfSight: (fromPos: Vector3, toPos: Vector3) -> boolean,
	getNoiseRadius: (plr: Player, baseRange: number) -> number,
	isTargetValid: (plr: Player) -> boolean,
	capturePlayer: (plr: Player) -> (),
	onBotHackTerminal: (termIndex: number, deltaProgress: number) -> boolean,
	onBotGrabRelic: (botId: string, botName: string) -> boolean,
	onBotDropRelic: (botId: string, botName: string) -> (),
	onBotExtractedRelic: (botName: string) -> (),
	notifyAllKey: (key: string, vars: { [string]: string | number }?) -> (),
}

type GuardUnit = {
	id: string,
	kind: GuardKind,
	body: BasePart,
	eye: BasePart,
	eyeLight: PointLight,
	cone: BasePart?,
	statusLbl: TextLabel,
	waypoints: { Vector3 },
	wpIndex: number,
	state: GuardAIState,
	pos: Vector3,
	facing: Vector3,
	walkPhase: number,
	targetPos: Vector3?,
	targetPlayerId: number,
	alertTimer: number,
	spotToastCd: number,
}

type AIThiefBot = {
	id: string,
	name: string,
	body: BasePart,
	head: BasePart,
	pos: Vector3,
	targetTermIdx: number,
	captured: boolean,
	carryingRelic: boolean,
	walkPhase: number,
}

local GuardAIService = {}

local mapRef: Folder? = nil
local activeMapRef: MapSpec? = nil
local callbacksRef: AICallbacks? = nil

local guards: { GuardUnit } = {}
local thiefBots: { AIThiefBot } = {}
local senseAccum = 0.0
local lureTimer = 0
local lurePos = Vector3.zero

local function makeStatusBillboard(parent: BasePart, text: string, color: Color3): TextLabel
	local old = parent:FindFirstChild("AIStatusGui")
	if old then
		old:Destroy()
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "AIStatusGui"
	bb.Size = UDim2.new(0, 48, 0, 28)
	bb.StudsOffset = Vector3.new(0, 4.4, 0)
	bb.AlwaysOnTop = true
	bb.Parent = parent

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = color
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextScaled = true
	lbl.Parent = bb
	return lbl
end

local function makeBotPart(parent: Instance, name: string, size: Vector3, pos: Vector3, color: Color3, mat: Enum.Material, transp: number): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Position = pos
	p.Color = color
	p.Material = mat
	p.Anchored = true
	p.CanCollide = false
	p.Transparency = transp
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function ensureEyeLight(eye: BasePart, color: Color3): PointLight
	local existing = eye:FindFirstChild("GuardEyeLight")
	if existing and existing:IsA("PointLight") then
		existing.Color = color
		return existing
	end
	local pl = Instance.new("PointLight")
	pl.Name = "GuardEyeLight"
	pl.Color = color
	pl.Range = 12
	pl.Brightness = 1.2
	pl.Shadows = false
	pl.Parent = eye
	return pl
end

local function setGuardVisualState(unit: GuardUnit)
	if unit.state == "CHASE" then
		unit.eye.Color = Color3.fromRGB(239, 68, 68)
		unit.eyeLight.Color = unit.eye.Color
		unit.statusLbl.Text = "!"
		unit.statusLbl.TextColor3 = Color3.fromRGB(248, 113, 113)
	elseif unit.state == "ALERT" then
		unit.eye.Color = Color3.fromRGB(250, 204, 21)
		unit.eyeLight.Color = unit.eye.Color
		unit.statusLbl.Text = "?"
		unit.statusLbl.TextColor3 = Color3.fromRGB(250, 204, 21)
	else
		unit.eye.Color = if unit.kind == "SOUND_HUNTER" then Color3.fromRGB(56, 189, 248) else Color3.fromRGB(249, 115, 22)
		unit.eyeLight.Color = unit.eye.Color
		unit.statusLbl.Text = "•"
		unit.statusLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
	end
end

local function syncGuardParts(unit: GuardUnit)
	local flat = Vector3.new(unit.facing.X, 0, unit.facing.Z)
	local dir = if flat.Magnitude > 0.05 then flat.Unit else Vector3.new(0, 0, 1)
	local bob = math.sin(unit.walkPhase) * 0.16
	local visPos = unit.pos + Vector3.new(0, bob, 0)
	local cf = CFrame.lookAt(visPos, visPos + dir)
	unit.body.CFrame = cf
	unit.eye.CFrame = cf * CFrame.new(0, 1.6, -1.9)
	if unit.cone then
		unit.cone.CFrame = CFrame.lookAt(unit.pos, unit.pos + dir) * CFrame.new(0, 0.2, -7.2)
	end
end

local function syncThiefBotVisual(b: AIThiefBot, moveDir: Vector3, dt: number)
	b.walkPhase += dt * 11
	local bob = math.abs(math.sin(b.walkPhase)) * 0.28
	local flat = Vector3.new(moveDir.X, 0, moveDir.Z)
	local dir = if flat.Magnitude > 0.05 then flat.Unit else Vector3.new(0, 0, -1)
	local visPos = b.pos + Vector3.new(0, bob, 0)
	local cf = CFrame.lookAt(visPos, visPos + dir)
	if b.pos.Y > 18 then
		cf *= CFrame.Angles(0, 0, math.pi)
	end
	b.body.CFrame = cf
	b.head.CFrame = cf * CFrame.new(0, 2.3, 0)
end

local function clearGuards()
	for _, g in ipairs(guards) do
		if g.cone and g.cone.Parent ~= nil then
			g.cone:Destroy()
		end
		if g.id ~= "LaserPatrolBot" then
			if g.body.Parent ~= nil then
				g.body:Destroy()
			end
			if g.eye.Parent ~= nil then
				g.eye:Destroy()
			end
		end
	end
	guards = {}
end

local function clearThiefBots()
	for _, b in ipairs(thiefBots) do
		if b.body.Parent ~= nil then
			b.body:Destroy()
		end
		if b.head.Parent ~= nil then
			b.head:Destroy()
		end
	end
	thiefBots = {}
end

local function ensureGuardUnits(folder: Folder, spec: MapSpec)
	clearGuards()
	local wp1 = spec.patrolWaypoints[1] or { Vector3.new(-24, 3, -24), Vector3.new(24, 3, -24) }
	local wp2 = spec.patrolWaypoints[2] or { Vector3.new(-8, 3, -8), Vector3.new(8, 3, 8) }
	local wp3 = spec.patrolWaypoints[3] or { spec.helipadPos + Vector3.new(-8, 0, -6), spec.helipadPos + Vector3.new(0, 0, -10) }

	-- 1. LaserPatrolBot (tái sử dụng GuardBot / GuardBotEye có sẵn trong map)
	local b1 = folder:FindFirstChild("GuardBot")
	local e1 = folder:FindFirstChild("GuardBotEye")
	local body1: BasePart = if b1 and b1:IsA("BasePart") then b1 else makeBotPart(folder, "GuardBot", Vector3.new(3.5, 6, 3.5), wp1[1], Color3.fromRGB(249, 115, 22), Enum.Material.Metal, 0)
	local eye1: BasePart = if e1 and e1:IsA("BasePart") then e1 else makeBotPart(folder, "GuardBotEye", Vector3.new(2.2, 0.8, 0.5), wp1[1] + Vector3.new(0, 1.6, -1.9), Color3.fromRGB(239, 68, 68), Enum.Material.Neon, 0)
	local cone1 = makeBotPart(folder, "GuardBotCone", Vector3.new(5.5, 0.35, 11.5), wp1[1], Color3.fromRGB(244, 63, 94), Enum.Material.Neon, 0.72)
	local u1: GuardUnit = {
		id = "LaserPatrolBot",
		kind = "LASER_PATROL",
		body = body1,
		eye = eye1,
		eyeLight = ensureEyeLight(eye1, Color3.fromRGB(249, 115, 22)),
		cone = cone1,
		statusLbl = makeStatusBillboard(body1, "•", Color3.fromRGB(148, 163, 184)),
		waypoints = wp1,
		wpIndex = 1,
		state = "PATROL",
		pos = wp1[1],
		facing = Vector3.new(0, 0, 1),
		walkPhase = 0,
		targetPos = nil,
		targetPlayerId = 0,
		alertTimer = 0,
		spotToastCd = 0,
	}
	setGuardVisualState(u1)
	syncGuardParts(u1)
	table.insert(guards, u1)

	-- 2. SoundHunterBot (săn theo âm thanh — chịu tác động trực tiếp của silent_boots)
	local body2 = makeBotPart(folder, "SoundHunterBot", Vector3.new(3.4, 5.8, 3.4), wp2[1], Color3.fromRGB(30, 64, 175), Enum.Material.Metal, 0)
	local eye2 = makeBotPart(folder, "SoundHunterEye", Vector3.new(2.2, 0.8, 0.5), wp2[1], Color3.fromRGB(56, 189, 248), Enum.Material.Neon, 0)
	body2:SetAttribute("Role", "GuardBot")
	local u2: GuardUnit = {
		id = "SoundHunterBot",
		kind = "SOUND_HUNTER",
		body = body2,
		eye = eye2,
		eyeLight = ensureEyeLight(eye2, Color3.fromRGB(56, 189, 248)),
		cone = nil,
		statusLbl = makeStatusBillboard(body2, "•", Color3.fromRGB(56, 189, 248)),
		waypoints = wp2,
		wpIndex = 1,
		state = "PATROL",
		pos = wp2[1],
		facing = Vector3.new(1, 0, 0),
		walkPhase = 1.6,
		targetPos = nil,
		targetPlayerId = 0,
		alertTimer = 0,
		spotToastCd = 0,
	}
	setGuardVisualState(u2)
	syncGuardParts(u2)
	table.insert(guards, u2)

	-- 3. HelipadWardenBot (canh bãi trực thăng ở pha ESCAPE)
	local body3 = makeBotPart(folder, "HelipadWardenBot", Vector3.new(3.8, 6.2, 3.8), wp3[1], Color3.fromRGB(127, 29, 29), Enum.Material.Metal, 0)
	local eye3 = makeBotPart(folder, "HelipadWardenEye", Vector3.new(2.4, 0.8, 0.5), wp3[1], Color3.fromRGB(249, 115, 22), Enum.Material.Neon, 0)
	body3:SetAttribute("Role", "GuardBot")
	local u3: GuardUnit = {
		id = "HelipadWardenBot",
		kind = "HELIPAD_WARDEN",
		body = body3,
		eye = eye3,
		eyeLight = ensureEyeLight(eye3, Color3.fromRGB(249, 115, 22)),
		cone = nil,
		statusLbl = makeStatusBillboard(body3, "•", Color3.fromRGB(251, 146, 60)),
		waypoints = wp3,
		wpIndex = 1,
		state = "PATROL",
		pos = wp3[1],
		facing = Vector3.new(-1, 0, 0),
		walkPhase = 3.1,
		targetPos = nil,
		targetPlayerId = 0,
		alertTimer = 0,
		spotToastCd = 0,
	}
	setGuardVisualState(u3)
	syncGuardParts(u3)
	table.insert(guards, u3)
end

local function spawnThiefFillBots(folder: Folder, spec: MapSpec)
	clearThiefBots()
	local names = { "Vex [BOT]", "Kira [BOT]" }
	for i = 1, 2 do
		local spawnPos = spec.spawnPos + Vector3.new((i == 1 and -5 or 5), 2.5, -4)
		local body = makeBotPart(folder, "AIThief_" .. tostring(i), Vector3.new(2.2, 3.4, 1.4), spawnPos, Color3.fromRGB(147, 51, 234), Enum.Material.SmoothPlastic, 0)
		local head = makeBotPart(folder, "AIThiefHead_" .. tostring(i), Vector3.new(1.5, 1.5, 1.5), spawnPos + Vector3.new(0, 2.3, 0), Color3.fromRGB(226, 232, 240), Enum.Material.SmoothPlastic, 0)
		local lbl = makeStatusBillboard(body, names[i], Color3.fromRGB(216, 180, 254))
		local bb = lbl.Parent
		if bb and bb:IsA("BillboardGui") then
			bb.Size = UDim2.new(0, 110, 0, 24)
		end
		local thief: AIThiefBot = {
			id = "AIThief_" .. tostring(i),
			name = names[i],
			body = body,
			head = head,
			pos = spawnPos,
			targetTermIdx = i,
			captured = false,
			carryingRelic = false,
			walkPhase = i * 1.4,
		}
		table.insert(thiefBots, thief)
	end
end

function GuardAIService.init(mapFolder: Folder, mapSpec: MapSpec, callbacks: AICallbacks)
	mapRef = mapFolder
	activeMapRef = mapSpec
	callbacksRef = callbacks
	ensureGuardUnits(mapFolder, mapSpec)
end

function GuardAIService.resetForRound(mapFolder: Folder, mapSpec: MapSpec)
	mapRef = mapFolder
	activeMapRef = mapSpec
	clearThiefBots()
	lureTimer = 0
	ensureGuardUnits(mapFolder, mapSpec)
end

function GuardAIService.reportNoise(pos: Vector3, baseRadius: number, sourcePlayer: Player?)
	local cb = callbacksRef
	if not cb then
		return
	end
	local effRadius = if sourcePlayer then cb.getNoiseRadius(sourcePlayer, baseRadius) else baseRadius
	if activeMapRef and pos.Y > activeMapRef.floorY + 12 then
		-- Thưởng chiến thuật chạy tàng hình trên trần nhà: giảm bán kính tiếng bước chân
		effRadius = effRadius * 0.65
	end
	for _, g in ipairs(guards) do
		if g.kind == "SOUND_HUNTER" then
			local d = (Vector3.new(pos.X, g.pos.Y, pos.Z) - g.pos).Magnitude
			if d <= effRadius then
				g.targetPos = Vector3.new(pos.X, g.pos.Y, pos.Z)
				g.state = "ALERT"
				g.alertTimer = 4.2
				setGuardVisualState(g)
			end
		end
	end
end

function GuardAIService.distract(position: Vector3)
	lurePos = position
	lureTimer = GameConfig.DECOY_DURATION_SEC
end

function GuardAIService.tryCaptureAiThief(guardPos: Vector3, maxRange: number): (boolean, string?, boolean)
	local cb = callbacksRef
	local spec = activeMapRef
	if not spec then
		return false, nil, false
	end
	for _, b in ipairs(thiefBots) do
		if not b.captured and (b.pos - guardPos).Magnitude <= maxRange and cb and cb.hasLineOfSight(guardPos, b.pos) then
			if b.carryingRelic then
				b.carryingRelic = false
				if cb then
					cb.onBotDropRelic(b.id, b.name)
				end
			end
			b.captured = true
			b.pos = spec.cagePos + Vector3.new(math.random(-2, 2), 0, math.random(-2, 2))
			b.body.Position = b.pos
			b.head.Position = b.pos + Vector3.new(0, 2.3, 0)
			b.body.Color = Color3.fromRGB(239, 68, 68)
			local remaining = 0
			for _, other in ipairs(thiefBots) do
				if not other.captured then
					remaining += 1
				end
			end
			return true, b.name, remaining == 0
		end
	end
	return false, nil, false
end

local obstacleIgnore: { Instance } = {}
local obstacleRayParams = RaycastParams.new()
obstacleRayParams.FilterType = Enum.RaycastFilterType.Exclude

local function stepGuardMovement(unit: GuardUnit, goal: Vector3, speed: number, dt: number): number
	local flatGoal = Vector3.new(goal.X, unit.pos.Y, goal.Z)
	local diff = flatGoal - unit.pos
	local dist = diff.Magnitude
	if dist > 0.25 then
		local dir = diff.Unit
		local moveDir = dir
		-- Obstacle Slide Avoidance: tái sử dụng RaycastParams & bảng ignore (0 cấp phát GC mỗi Heartbeat)
		table.clear(obstacleIgnore)
		table.insert(obstacleIgnore, unit.body)
		table.insert(obstacleIgnore, unit.eye)
		if unit.cone then
			table.insert(obstacleIgnore, unit.cone)
		end
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr.Character then
				table.insert(obstacleIgnore, plr.Character)
			end
		end
		obstacleRayParams.FilterDescendantsInstances = obstacleIgnore
		local hit = Workspace:Raycast(unit.pos + Vector3.new(0, 1.5, 0), dir * 3.5, obstacleRayParams)
		if hit and hit.Instance.CanCollide then
			local slide = dir - hit.Normal * dir:Dot(hit.Normal)
			local flatSlide = Vector3.new(slide.X, 0, slide.Z)
			if flatSlide.Magnitude > 0.1 then
				moveDir = flatSlide.Unit
			end
		end
		unit.facing = unit.facing:Lerp(moveDir, math.clamp(dt * 8, 0, 1))
		local step = math.min(dist, speed * dt)
		unit.pos = unit.pos + moveDir * step
		unit.walkPhase += dt * (speed * 0.55)
	end
	syncGuardParts(unit)
	return dist
end

function GuardAIService.heartbeat(dt: number, phase: string, relicCarrierId: number, soloGuardMode: boolean)
	local cb = callbacksRef
	local spec = activeMapRef
	local folder = mapRef
	if not (cb and spec and folder) then
		return
	end
	if phase ~= "INFILTRATE" and phase ~= "ESCAPE" then
		return
	end

	-- Tự quản lý AI Thief Bot Fill khi chơi solo ở vai Guard
	if soloGuardMode then
		if #thiefBots == 0 then
			spawnThiefFillBots(folder, spec)
		end
	elseif #thiefBots > 0 then
		clearThiefBots()
	end

	lureTimer = math.max(0, lureTimer - dt)
	-- Sense tick ~10 Hz để giữ 60 FPS ổn định
	senseAccum += dt
	local doSense = senseAccum >= 0.1
	if doSense then
		senseAccum = 0
	end

	local players = Players:GetPlayers()
	for _, g in ipairs(guards) do
		if g.spotToastCd > 0 then
			g.spotToastCd = math.max(0, g.spotToastCd - dt)
		end
		if g.alertTimer > 0 then
			g.alertTimer = math.max(0, g.alertTimer - dt)
		end

		if lureTimer > 0 and g.kind ~= "LASER_PATROL" then
			g.state = "ALERT"
			g.targetPlayerId = 0
			g.targetPos = lurePos
			g.alertTimer = lureTimer
			stepGuardMovement(g, lurePos, GameConfig.AI_SOUND_HUNTER_SPEED, dt)
			if doSense then
				setGuardVisualState(g)
			end
			continue
		end
		if doSense then
			local foundTarget: Player? = nil
			local foundDist = 999
			local visionRange = if g.kind == "HELIPAD_WARDEN" and phase == "ESCAPE" then 28 else GameConfig.AI_VISION_RANGE

			for _, plr in ipairs(players) do
				if cb.isTargetValid(plr) then
					local ch = plr.Character
					local hrp = if ch then ch:FindFirstChild("HumanoidRootPart") else nil
					if hrp and hrp:IsA("BasePart") then
						local diff = hrp.Position - g.pos
						local d = diff.Magnitude
						local detectClose = cb.getNoiseRadius(plr, GameConfig.GUARD_BASE_DETECT_RANGE)
						local canSee = d <= detectClose
						if not canSee and d <= visionRange and g.kind == "LASER_PATROL" then
							local flatF = Vector3.new(g.facing.X, 0, g.facing.Z)
							local flatD = Vector3.new(diff.X, 0, diff.Z)
							if flatF.Magnitude > 0.05 and flatD.Magnitude > 0.05 then
								if flatF.Unit:Dot(flatD.Unit) >= GameConfig.AI_VISION_DOT and cb.hasLineOfSight(g.pos + Vector3.new(0, 1.5, 0), hrp.Position) then
									canSee = true
								end
							end
						elseif not canSee and g.kind == "HELIPAD_WARDEN" and phase == "ESCAPE" and relicCarrierId == plr.UserId and d <= 34 then
							canSee = true
						end
						if canSee and d < foundDist then
							foundDist = d
							foundTarget = plr
						end
					end
				end
			end

			if foundTarget then
				local wasChase = g.state == "CHASE"
				g.state = "CHASE"
				g.targetPlayerId = foundTarget.UserId
				g.alertTimer = 2.6
				if not wasChase and g.spotToastCd <= 0 then
					g.spotToastCd = 5.0
					cb.notifyAllKey("toast_ai_spotted", { name = foundTarget.DisplayName } :: Vars)
				end
				setGuardVisualState(g)
			elseif g.state == "CHASE" and g.alertTimer <= 0 then
				g.state = "RETURN"
				g.targetPlayerId = 0
				setGuardVisualState(g)
			elseif g.state == "ALERT" and g.alertTimer <= 0 then
				g.state = "PATROL"
				g.targetPos = nil
				setGuardVisualState(g)
			end
		end

		-- Di chuyển mượt theo trạng thái
		if g.state == "CHASE" then
			local tPlr = Players:GetPlayerByUserId(g.targetPlayerId)
			local tChar = if tPlr and cb.isTargetValid(tPlr) then tPlr.Character else nil
			local tHrp = if tChar then tChar:FindFirstChild("HumanoidRootPart") else nil
			if tPlr and tHrp and tHrp:IsA("BasePart") then
				local chaseSpeed = if g.kind == "SOUND_HUNTER" then GameConfig.AI_SOUND_HUNTER_SPEED elseif g.kind == "HELIPAD_WARDEN" then GameConfig.AI_WARDEN_SPEED else GameConfig.AI_CHASE_SPEED
				stepGuardMovement(g, tHrp.Position, chaseSpeed, dt)
				if (tHrp.Position - g.pos).Magnitude <= GameConfig.AI_CAPTURE_RANGE and cb.hasLineOfSight(g.pos, tHrp.Position) then
					cb.capturePlayer(tPlr)
					g.state = "RETURN"
					g.targetPlayerId = 0
					setGuardVisualState(g)
				end
			else
				g.state = "RETURN"
				g.targetPlayerId = 0
				setGuardVisualState(g)
			end
		elseif g.state == "ALERT" and g.targetPos then
			local dist = stepGuardMovement(g, g.targetPos, GameConfig.AI_SOUND_HUNTER_SPEED * 0.9, dt)
			if dist < 2.2 then
				g.state = "PATROL"
				g.targetPos = nil
				setGuardVisualState(g)
			end
		else
			local wp = g.waypoints[g.wpIndex] or g.pos
			local speed = if g.kind == "HELIPAD_WARDEN" and phase == "ESCAPE" then GameConfig.AI_PATROL_SPEED * 1.15 else GameConfig.AI_PATROL_SPEED
			local dist = stepGuardMovement(g, wp, speed, dt)
			if dist < 2.0 then
				g.wpIndex = (g.wpIndex % #g.waypoints) + 1
				if g.state == "RETURN" then
					g.state = "PATROL"
					setGuardVisualState(g)
				end
			end
		end
	end

	-- Cập nhật AI Thief Bot Fill (hack trạm ở INFILTRATE, cướp tượng & chạy ra Helipad ở ESCAPE)
	local anyBotCarrying = false
	for _, b in ipairs(thiefBots) do
		if b.carryingRelic and not b.captured then
			anyBotCarrying = true
			break
		end
	end
	local relicInst = folder:FindFirstChild("GoldenRelic")
	for _, b in ipairs(thiefBots) do
		if not b.captured then
			if phase == "ESCAPE" and b.carryingRelic then
				local heliGoal = Vector3.new(spec.helipadPos.X, 3.0, spec.helipadPos.Z)
				if math.abs(b.pos.X - heliGoal.X) > 1 then
					heliGoal = Vector3.new(heliGoal.X, 3, 0)
				end
				local diffH = heliGoal - b.pos
				if diffH.Magnitude > 0.5 then
					local dirH = diffH.Unit
					b.pos = b.pos + dirH * math.min(diffH.Magnitude, GameConfig.AI_THIEF_FILL_SPEED * 0.92 * dt)
					syncThiefBotVisual(b, dirH, dt)
				end
				if relicInst and relicInst:IsA("BasePart") then
					relicInst.CFrame = CFrame.new(b.pos + Vector3.new(0, 3.2, 0))
				end
				if (b.pos - spec.helipadPos).Magnitude <= GameConfig.EXTRACT_RANGE then
					b.carryingRelic = false
					cb.onBotExtractedRelic(b.name)
					return
				end
			elseif phase == "ESCAPE" and relicCarrierId == 0 and not anyBotCarrying then
				local relicGoal = Vector3.new(spec.relicPos.X, 3.0, spec.relicPos.Z)
				if b.pos.Y > 3.5 then
					relicGoal = Vector3.new(b.pos.X, 3, b.pos.Z)
				elseif math.abs(b.pos.X) > 22 and math.abs(b.pos.Z) > 1 then
					relicGoal = Vector3.new(b.pos.X, 3, 0)
				end
				local diffR = relicGoal - b.pos
				if (b.pos - spec.relicPos).Magnitude > 7.0 and diffR.Magnitude > 0.01 then
					local dirR = diffR.Unit
					b.pos = b.pos + dirR * math.min(diffR.Magnitude, GameConfig.AI_THIEF_FILL_SPEED * dt)
					syncThiefBotVisual(b, dirR, dt)
				elseif cb.onBotGrabRelic(b.id, b.name) then
					b.carryingRelic = true
					anyBotCarrying = true
				end
			else
				local tSpec = spec.terminals[b.targetTermIdx]
				if tSpec then
					local height = if tSpec.onCeiling then spec.ceilingY else 3
					local goal = Vector3.new(tSpec.pos.X, height, tSpec.pos.Z)
					-- Use the open outer corridors, then flip vertically before approaching a ceiling terminal.
					if not tSpec.onCeiling and b.pos.Z > 26 and math.abs(b.pos.X - goal.X) > 1 then
						goal = Vector3.new(goal.X, 3, b.pos.Z)
					elseif math.abs(b.pos.Y - height) > 0.5 then
						goal = Vector3.new(b.pos.X, height, b.pos.Z)
					elseif tSpec.onCeiling and spec.id == "orbital_station" and math.abs(b.pos.X) > 26 and math.abs(b.pos.Z - goal.Z) > 1 then
						goal = Vector3.new(b.pos.X, height, goal.Z)
					end
					local diff = goal - b.pos
					if diff.Magnitude > 0.5 then
						local dir = diff.Unit
						b.pos = b.pos + dir * math.min(diff.Magnitude, GameConfig.AI_THIEF_FILL_SPEED * dt)
						syncThiefBotVisual(b, dir, dt)
					elseif phase == "INFILTRATE" and (b.pos - tSpec.pos).Magnitude <= GameConfig.HACK_RANGE and cb.hasLineOfSight(b.pos, tSpec.pos) then
						local isDone = cb.onBotHackTerminal(b.targetTermIdx, GameConfig.AI_THIEF_HACK_RATE * dt)
						if isDone then
							b.targetTermIdx = if b.targetTermIdx <= 2 then b.targetTermIdx + 2 else 5 - b.targetTermIdx
						end
					end
				end
			end
		end
	end
end

return GuardAIService
