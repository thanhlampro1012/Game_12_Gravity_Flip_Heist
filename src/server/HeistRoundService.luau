--!strict
-- Quản lý vòng chơi, đảo trọng lực, bắt giữ, giải cứu và điều kiện thắng thua

type Vars = { [string]: string | number }

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local GameTypes = require(Shared:WaitForChild("GameTypes"))
local Localization = require(Shared:WaitForChild("Localization"))
local MapDefinitions = require(Shared:WaitForChild("MapDefinitions"))

local AnalyticsBridge = require(script.Parent:WaitForChild("AnalyticsBridge"))
local BadgeAchievementService = require(script.Parent:WaitForChild("BadgeAchievementService"))
local DataProfileService = require(script.Parent:WaitForChild("DataProfileService"))
local GuardAIService = require(script.Parent:WaitForChild("GuardAIService"))
local LeaderboardService = require(script.Parent:WaitForChild("LeaderboardService"))
local MapBuilder = require(script.Parent:WaitForChild("MapBuilder"))
local MonetizationService = require(script.Parent:WaitForChild("MonetizationService"))
local SecurityGuard = require(script.Parent:WaitForChild("SecurityGuard"))
local ToolFactory = require(script.Parent:WaitForChild("ToolFactory"))

type HeistPhase = GameTypes.HeistPhase
type TeamRole = GameTypes.TeamRole
type GravityDir = GameTypes.GravityDir
type ContextAction = GameTypes.ContextAction
type TerminalState = GameTypes.TerminalState
type SpectateTarget = GameTypes.SpectateTarget
type RoundSummary = GameTypes.RoundSummary
type StatePayload = GameTypes.StatePayload
type Lang = Localization.Lang

export type RemotesBundle = {
	stateSync: RemoteEvent,
	toastNotify: RemoteEvent,
	vfxEvent: RemoteEvent,
}

local HeistRoundService = {}

local mapRef: Folder? = nil
local remotesRef: RemotesBundle? = nil
local activeMap: MapDefinitions.MapSpec = MapDefinitions.getDefaultMap()

local phase: HeistPhase = "INTERMISSION"
local phaseTimer: number = GameConfig.INTERMISSION_SEC
local roundNumber = 0
local joined: { Player } = {}
local soloGuard = false
local roundSize = 0
local roundEnded = false
local roundStartClock = os.clock()
local terminals: { TerminalState } = {}
local relicCarrierId = 0
local aiBotRelicCarrierId = ""
local relicExtracted = false
local cageRescueProgress = 0.0
local activeSummaryBase: {
	winnerRole: TeamRole,
	reasonKey: string,
	durationSec: number,
	mvpName: string,
	mvpStatKey: string,
	mvpValue: number,
}? = nil

local stormTimer = 0.0
local stormCooldown = 0.0
local wasStormActive = false
local clockTimeAccum = 0.0
local syncAccum = 0.0
local noiseAccum = 0.0
local antiCheatAccum = 0.0
local heliRotorBasePos: Vector3? = nil
local heliRotorAngle = 0.0
local losStaticIgnore: { Instance } = {}

local playerRole: { [number]: TeamRole } = {}
local pendingRolePref: { [number]: TeamRole } = {}
local mapVotes: { [number]: string } = {}
local tutDidFlip: { [number]: boolean } = {}
local tutDidHack: { [number]: boolean } = {}
local tutDidObj: { [number]: boolean } = {}
local guardWeight: { [number]: number } = {}
local playerGrav: { [number]: GravityDir } = {}
local playerFlipCd: { [number]: number } = {}
local playerCaptured: { [number]: boolean } = {}
local playerCaptureTimer: { [number]: number } = {}
local playerEliminated: { [number]: boolean } = {}
local playerSpectating: { [number]: boolean } = {}
local playerRescueImmune: { [number]: number } = {}
local playerCaptureCd: { [number]: number } = {}
local playerLaserCooldown: { [number]: number } = {}
local playerLang: { [number]: Lang } = {}

local roundHacks: { [number]: number } = {}
local roundRescues: { [number]: number } = {}
local roundCaptures: { [number]: number } = {}
local roundCoinsEarned: { [number]: number } = {}

local bannerEn = Localization.t("en", "banner_infiltrate")
local bannerVi = Localization.t("vi", "banner_infiltrate")

local function setBannerKey(key: string, vars: { [string]: string | number }?)
	bannerEn = Localization.tf("en", key, vars)
	bannerVi = Localization.tf("vi", key, vars)
end

local function notifyPlayerKey(plr: Player, key: string, vars: { [string]: string | number }?)
	if not remotesRef then
		return
	end
	local lang: Lang = playerLang[plr.UserId] or "en"
	remotesRef.toastNotify:FireClient(plr, Localization.tf(lang, key, vars))
end

local function notifyAllKey(key: string, vars: { [string]: string | number }?)
	if not remotesRef then
		return
	end
	for _, plr in ipairs(joined) do
		notifyPlayerKey(plr, key, vars)
	end
end

local function setLaserBarriersVisible(visible: boolean)
	if not mapRef then
		return
	end
	local transp = if visible then 0 else 0.92
	for bIdx = 1, 4 do
		local bar = mapRef:FindFirstChild("LaserBarrier_" .. tostring(bIdx))
		if bar and bar:IsA("BasePart") then
			bar.Transparency = transp
		end
	end
end

local function fireVfx(kind: string, pos: Vector3?, color: Color3?)
	if remotesRef then
		remotesRef.vfxEvent:FireAllClients(kind, pos, color)
	end
end

local function detachRelicCable()
	if mapRef then
		local relic = mapRef:FindFirstChild("GoldenRelic")
		if relic then
			local oldBeam = relic:FindFirstChild("RelicTowBeam")
			if oldBeam then
				oldBeam:Destroy()
			end
			local oldAtt = relic:FindFirstChild("RelicCableTargetAtt")
			if oldAtt then
				oldAtt:Destroy()
			end
		end
	end
	for _, plr in ipairs(joined) do
		local ch = plr.Character
		local hrp = if ch then ch:FindFirstChild("HumanoidRootPart") else nil
		if hrp then
			local oldC = hrp:FindFirstChild("RelicCableCarrierAtt")
			if oldC then
				oldC:Destroy()
			end
		end
	end
end

local function attachRelicCable(carrier: Player)
	detachRelicCable()
	if not mapRef then
		return
	end
	local relic = mapRef:FindFirstChild("GoldenRelic")
	local ch = carrier.Character
	local hrp = if ch then ch:FindFirstChild("HumanoidRootPart") else nil
	if not (relic and relic:IsA("BasePart") and hrp and hrp:IsA("BasePart")) then
		return
	end
	local att0 = Instance.new("Attachment")
	att0.Name = "RelicCableCarrierAtt"
	att0.Position = Vector3.new(0, 0.5, 1.1)
	att0.Parent = hrp

	local att1 = Instance.new("Attachment")
	att1.Name = "RelicCableTargetAtt"
	att1.Parent = relic

	local beam = Instance.new("Beam")
	beam.Name = "RelicTowBeam"
	beam.Attachment0 = att0
	beam.Attachment1 = att1
	beam.Color = ColorSequence.new(Color3.fromRGB(250, 204, 21), Color3.fromRGB(254, 240, 138))
	beam.Width0 = 0.28
	beam.Width1 = 0.36
	beam.CurveSize0 = 1.2
	beam.CurveSize1 = -0.8
	beam.LightEmission = 1
	beam.FaceCamera = true
	beam.Parent = relic
end

local function resetRelicToPedestal(broadcastDrop: boolean, droppedByName: string?)
	local oldCarrierId = relicCarrierId
	relicCarrierId = 0
	aiBotRelicCarrierId = ""
	detachRelicCable()
	if oldCarrierId ~= 0 then
		local oldPlr = Players:GetPlayerByUserId(oldCarrierId)
		if oldPlr and not playerCaptured[oldCarrierId] then
			local ch = oldPlr.Character
			local hum = if ch then ch:FindFirstChildOfClass("Humanoid") else nil
			if hum then
				hum.WalkSpeed = 16
			end
		end
	end
	if mapRef then
		local relic = mapRef:FindFirstChild("GoldenRelic")
		if relic and relic:IsA("BasePart") then
			relic.Transparency = 0
			relic.CFrame = CFrame.new(activeMap.relicPos)
		end
	end
	if broadcastDrop and droppedByName then
		notifyAllKey("toast_relic_returned", { name = droppedByName } :: Vars)
		if phase == "ESCAPE" then
			setBannerKey("banner_escape", nil)
		end
	end
end

local function resetTerminals()
	terminals = {}
	for tIdx, spec in ipairs(activeMap.terminals) do
		table.insert(terminals, {
			index = tIdx,
			label = spec.label,
			onCeiling = spec.onCeiling,
			progress = 0,
			hacked = false,
		})
	end
	if mapRef then
		for tIdx, spec in ipairs(activeMap.terminals) do
			local part = mapRef:FindFirstChild("Terminal_" .. tostring(tIdx))
			if part and part:IsA("BasePart") then
				part.Color = if spec.onCeiling then Color3.fromRGB(56, 189, 248) else Color3.fromRGB(168, 85, 247)
			end
		end
	end
	setLaserBarriersVisible(true)
	resetRelicToPedestal(false, nil)
end

local function hackedCount(): number
	local c = 0
	for _, tm in ipairs(terminals) do
		if tm.hacked then
			c += 1
		end
	end
	return c
end

local function countThiefStates(): (number, number, number)
	local activeTotal = 0
	local freeCount = 0
	local capturedCount = 0
	for _, plr in ipairs(joined) do
		local uid = plr.UserId
		if not playerSpectating[uid] and (playerRole[uid] or "THIEF") == "THIEF" then
			activeTotal += 1
			if playerCaptured[uid] then
				capturedCount += 1
			elseif not playerEliminated[uid] then
				freeCount += 1
			end
		end
	end
	return activeTotal, freeCount, capturedCount
end

local function computeGuardChancePct(uid: number): number
	local players = joined
	if #players <= 1 then
		return if (playerRole[uid] or "THIEF") == "GUARD" then 100 else 0
	end
	local totalW = 0
	local myW = 0
	for _, plr in ipairs(players) do
		local w = guardWeight[plr.UserId] or 1
		if pendingRolePref[plr.UserId] == "GUARD" then
			w += 4
		end
		totalW += w
		if plr.UserId == uid then
			myW = w
		end
	end
	if totalW <= 0 then
		return 0
	end
	return math.clamp(math.floor((myW / totalW) * 100 + 0.5), 1, 99)
end

local function getSilentDetectRadius(plr: Player, baseRange: number): number
	local bootsLvl = DataProfileService.get(plr).upgrades.silent_boots or 0
	return math.max(GameConfig.GUARD_MIN_DETECT_RANGE, baseRange * (1 - bootsLvl * GameConfig.SILENT_BOOTS_STEP_REDUCTION))
end

local function setMovementLocked(plr: Player, locked: boolean)
	local char = plr.Character
	local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
	if not hum then
		return
	end
	if locked then
		hum.WalkSpeed = 0
		hum.JumpPower = 0
		hum.JumpHeight = 0
	else
		hum.WalkSpeed = 16
		hum.JumpPower = 50
		hum.JumpHeight = 7.2
	end
end

local function applyRescueShieldVisual(plr: Player)
	local char = plr.Character
	if not char then
		return
	end
	local old = char:FindFirstChild("RescueShieldHighlight")
	if old then
		old:Destroy()
	end
	local hl = Instance.new("Highlight")
	hl.Name = "RescueShieldHighlight"
	hl.FillColor = Color3.fromRGB(56, 189, 248)
	hl.OutlineColor = Color3.fromRGB(224, 242, 254)
	hl.FillTransparency = 0.55
	hl.OutlineTransparency = 0.1
	hl.Parent = char
	task.delay(GameConfig.RESCUE_IMMUNE_SEC, function()
		if hl.Parent ~= nil then
			hl:Destroy()
		end
	end)
end

local function rebuildLosCache(folder: Folder?)
	local out: { Instance } = {}
	if folder then
		for _, child in ipairs(folder:GetChildren()) do
			if child:IsA("BasePart") and (not child.CanCollide or child:GetAttribute("Role") == "CaptureCageWall" or string.sub(child.Name, 1, 11) == "CaptureCage") then
				table.insert(out, child)
			end
		end
	end
	losStaticIgnore = out
end

local function hasLineOfSight(fromPos: Vector3, toPos: Vector3, extraIgnore: { Instance }?): boolean
	local diff = toPos - fromPos
	if diff.Magnitude < 0.5 then
		return true
	end
	local ignore: { Instance } = table.clone(losStaticIgnore)
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character then
			table.insert(ignore, plr.Character)
		end
	end
	if extraIgnore then
		for _, item in ipairs(extraIgnore) do
			table.insert(ignore, item)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(fromPos, diff, params)
	return hit == nil
end

local function clearFlipConstraints(plr: Player)
	local char = plr.Character
	if not char then
		return
	end
	char:SetAttribute("GravityDir", "DOWN")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	for _, instName in ipairs({ "GravityFlipForce", "GravityFlipOrient", "GravityFlipAttachment", "CeilingMoveAssist", "CeilingMoveAttachment" }) do
		local found = hrp:FindFirstChild(instName)
		if found then
			found:Destroy()
		end
	end
end

local function applyGravitySnap(plr: Player, dir: GravityDir, snapImmediate: boolean)
	local char = plr.Character
	if not char then
		return
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not (hrp and hrp:IsA("BasePart")) then
		return
	end
	local pos = hrp.Position
	local _, yaw, _ = hrp.CFrame:ToOrientation()
	local clampedX = math.clamp(pos.X, -activeMap.roomHalfX + 4, activeMap.roomHalfX - 4)
	local clampedZ = math.clamp(pos.Z, -activeMap.roomHalfZ + 4, activeMap.roomHalfZ - 4)
	local curVel = hrp.AssemblyLinearVelocity

	if dir == "UP" then
		local attInst = hrp:FindFirstChild("GravityFlipAttachment")
		local att: Attachment
		if attInst and attInst:IsA("Attachment") then
			att = attInst
		else
			att = Instance.new("Attachment")
			att.Name = "GravityFlipAttachment"
			att.Parent = hrp
		end

		local vfInst = hrp:FindFirstChild("GravityFlipForce")
		local vf: VectorForce
		if vfInst and vfInst:IsA("VectorForce") then
			vf = vfInst
		else
			vf = Instance.new("VectorForce")
			vf.Name = "GravityFlipForce"
			vf.Attachment0 = att
			vf.RelativeTo = Enum.ActuatorRelativeTo.World
			vf.ApplyAtCenterOfMass = true
			vf.Parent = hrp
		end
		vf.Force = Vector3.new(0, hrp.AssemblyMass * Workspace.Gravity * GameConfig.GRAVITY_UP_MULTIPLIER, 0)

		local aoInst = hrp:FindFirstChild("GravityFlipOrient")
		local ao: AlignOrientation
		if aoInst and aoInst:IsA("AlignOrientation") then
			ao = aoInst
		else
			ao = Instance.new("AlignOrientation")
			ao.Name = "GravityFlipOrient"
			ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
			ao.Attachment0 = att
			ao.MaxTorque = 1e6
			ao.Responsiveness = GameConfig.ALIGN_RESPONSIVENESS
			ao.RigidityEnabled = false
			ao.Parent = hrp
		end
		ao.CFrame = CFrame.Angles(0, yaw, math.pi)
		char:SetAttribute("GravityDir", "UP")

		if snapImmediate then
			hrp.CFrame = CFrame.new(clampedX, activeMap.ceilingY, clampedZ) * CFrame.Angles(0, yaw, math.pi)
			hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
		else
			-- Kiểm tra vật cản phía trên bằng Raycast trước khi đẩy vận tốc mượt lên trần
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { char }
			local headClear = Workspace:Raycast(pos, Vector3.new(0, 6, 0), params)
			if headClear and headClear.Instance.Name ~= "MuseumCeiling" then
				hrp.CFrame = CFrame.new(clampedX, pos.Y, clampedZ) * CFrame.Angles(0, yaw, 0)
			end
			hrp.AssemblyLinearVelocity = Vector3.new(curVel.X * 0.65, GameConfig.GRAVITY_LAUNCH_VEL, curVel.Z * 0.65)
		end
	else
		clearFlipConstraints(plr)
		if snapImmediate then
			hrp.CFrame = CFrame.new(clampedX, activeMap.floorY, clampedZ) * CFrame.Angles(0, yaw, 0)
			hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
		else
			hrp.CFrame = CFrame.new(clampedX, math.min(pos.Y, activeMap.ceilingY), clampedZ) * CFrame.Angles(0, yaw, 0)
			hrp.AssemblyLinearVelocity = Vector3.new(curVel.X * 0.65, GameConfig.GRAVITY_DROP_VEL, curVel.Z * 0.65)
		end
	end
end

local function computeSpectateTargets(): { SpectateTarget }
	local list: { SpectateTarget } = {}
	for _, plr in ipairs(joined) do
		local uid = plr.UserId
		if not playerSpectating[uid] and not playerEliminated[uid] and plr.Character ~= nil then
			table.insert(list, { userId = uid, name = plr.DisplayName })
		end
	end
	return list
end

local function computeContextAction(plr: Player): ContextAction
	local uid = plr.UserId
	if playerCaptured[uid] or playerEliminated[uid] or playerSpectating[uid] then
		return "NONE"
	end
	if phase ~= "INFILTRATE" and phase ~= "ESCAPE" then
		return "NONE"
	end
	local char = plr.Character
	local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if not (hrp and hrp:IsA("BasePart")) then
		return "NONE"
	end
	local myPos = hrp.Position
	local role = playerRole[uid] or "THIEF"
	if role == "GUARD" then
		return "CAPTURE"
	end

	local _active, _free, capCount = countThiefStates()
	if capCount > 0 and (myPos - activeMap.cagePos).Magnitude <= GameConfig.GRAB_RANGE then
		return "RESCUE"
	end
	if phase == "ESCAPE" and relicCarrierId == 0 and aiBotRelicCarrierId == "" and (myPos - activeMap.relicPos).Magnitude <= GameConfig.GRAB_RANGE then
		return "GRAB"
	end
	for _, tm in ipairs(terminals) do
		if not tm.hacked and (myPos - activeMap.terminals[tm.index].pos).Magnitude <= GameConfig.HACK_RANGE then
			return if phase == "ESCAPE" then "DECOY" else "HACK"
		end
	end
	return if phase == "ESCAPE" then "INTERACT" else "HACK"
end

local function computeMapOptions(): { GameTypes.MapOptionInfo }
	local counts: { [string]: number } = {}
	for _, voteId in pairs(mapVotes) do
		counts[voteId] = (counts[voteId] or 0) + 1
	end
	local list: { GameTypes.MapOptionInfo } = {}
	for _, mId in ipairs(MapDefinitions.getMapOrder()) do
		local spec = MapDefinitions.getMap(mId)
		table.insert(list, {
			id = spec.id,
			nameEn = spec.nameEn,
			nameVi = spec.nameVi,
			votes = counts[mId] or 0,
		})
	end
	return list
end

local function checkTutorialProgress(plr: Player)
	local uid = plr.UserId
	local prof = DataProfileService.get(plr)
	if prof.tutorialCompleted then
		return
	end
	if tutDidFlip[uid] and tutDidHack[uid] and tutDidObj[uid] then
		if DataProfileService.completeTutorial(plr, GameConfig.TUTORIAL_REWARD) then
			AnalyticsBridge.logOnboardingStep(plr, 4, "TutorialComplete")
			AnalyticsBridge.logEconomy(plr, true, GameConfig.TUTORIAL_REWARD, DataProfileService.get(plr).coins, "Onboarding", "tutorial_complete")
			notifyPlayerKey(plr, "toast_tutorial_done", { amount = GameConfig.TUTORIAL_REWARD } :: Vars)
		end
	end
end

local function syncPlayer(plr: Player)
	if not remotesRef or not playerRole[plr.UserId] then
		return
	end
	local uid = plr.UserId
	local prof = DataProfileService.get(plr)
	local qSpec = DataProfileService.getDailyQuestSpec(plr)
	local _active, freeThieves, capThieves = countThiefStates()
	local summaryOut: RoundSummary? = nil
	if phase == "ROUND_SUMMARY" and activeSummaryBase then
		summaryOut = {
			winnerRole = activeSummaryBase.winnerRole,
			reasonKey = activeSummaryBase.reasonKey,
			durationSec = activeSummaryBase.durationSec,
			mvpName = activeSummaryBase.mvpName,
			mvpStatKey = activeSummaryBase.mvpStatKey,
			mvpValue = activeSummaryBase.mvpValue,
			myReward = roundCoinsEarned[uid] or 0,
		}
	end
	local payload: StatePayload = {
		phase = phase,
		phaseTimer = math.max(0, math.ceil(phaseTimer)),
		roundNumber = roundNumber,
		activeMapId = activeMap.id,
		activeMapNameEn = activeMap.nameEn,
		activeMapNameVi = activeMap.nameVi,
		mapVotingOpen = phase == "INTERMISSION",
		mapOptions = computeMapOptions(),
		hackedCount = hackedCount(),
		hackedNeeded = GameConfig.HACKED_NEEDED,
		aliveThiefCount = freeThieves,
		capturedThiefCount = capThieves,
		gravityStormActive = stormTimer > 0,
		stormTimer = math.max(0, math.ceil(stormTimer)),
		relicExtracted = relicExtracted,
		terminals = terminals,
		spectateTargets = computeSpectateTargets(),
		roundSummary = summaryOut,
		playerData = {
			coins = prof.coins,
			persistent = DataProfileService.canPersist(plr),
			loaded = DataProfileService.isReady(plr),
			role = playerRole[uid] or "THIEF",
			gravityDir = playerGrav[uid] or "DOWN",
			flipCooldown = math.max(0, math.ceil((playerFlipCd[uid] or 0) * 10) / 10),
			captured = playerCaptured[uid] == true,
			eliminated = playerEliminated[uid] == true,
			spectating = playerSpectating[uid] == true,
			captureTimer = math.max(0, math.ceil(playerCaptureTimer[uid] or 0)),
			captureMax = GameConfig.CAPTURE_FREEZE_SEC,
			rescueProgress = math.floor(math.clamp(cageRescueProgress, 0, 100)),
			immuneTimer = math.max(0, math.ceil((playerRescueImmune[uid] or 0) * 10) / 10),
			captureCooldown = math.max(0, math.ceil((playerCaptureCd[uid] or 0) * 10) / 10),
			contextAction = computeContextAction(plr),
			guardChancePct = computeGuardChancePct(uid),
			carryingRelic = relicCarrierId == uid,
			anyCaptured = capThieves > 0,
			stormCooldown = math.max(0, math.ceil(stormCooldown)),
			pendingRole = pendingRolePref[uid],
			myMapVote = mapVotes[uid],
			tutorial = {
				completed = prof.tutorialCompleted,
				didFlip = tutDidFlip[uid] == true,
				didHack = tutDidHack[uid] == true,
				didFinishObjective = tutDidObj[uid] == true,
			},
			ownedPasses = MonetizationService.getOwnedPasses(plr),
			ownedSkins = prof.ownedSkins,
			equippedSkin = prof.equippedSkin,
			achievements = prof.achievements,
			dailyStreak = prof.streak,
			dailyClaimedToday = DataProfileService.isDailyClaimedToday(plr),
			dailyQuestLabelKey = qSpec.labelKey,
			heistWins = prof.heistWins,
			guardCaptures = prof.guardCaptures,
			upgrades = prof.upgrades,
			dailyQuestProgress = prof.dailyQuestProgress,
			dailyQuestGoal = qSpec.goal,
			dailyQuestClaimed = prof.dailyQuestClaimed,
			graphicsQuality = prof.graphicsQuality,
		},
		bannerEn = bannerEn,
		bannerVi = bannerVi,
	}
	remotesRef.stateSync:FireClient(plr, payload)
end

local function syncAll()
	for _, plr in ipairs(joined) do
		syncPlayer(plr)
	end
end

local function addRoundCoins(plr: Player, amount: number, doublePass: boolean)
	local gain = math.floor(amount)
	if gain > 0 and doublePass then
		gain = math.floor(gain * 2)
	end
	DataProfileService.addCoins(plr, amount, doublePass)
	roundCoinsEarned[plr.UserId] = (roundCoinsEarned[plr.UserId] or 0) + gain
end

local function finishRound(winnerRole: TeamRole, reasonKey: string, carrierWinId: number?)
	if roundEnded or phase == "ROUND_SUMMARY" or phase == "INTERMISSION" then
		return
	end
	roundEnded = true
	local dur = math.max(1, math.floor(os.clock() - roundStartClock))
	stormTimer = 0
	wasStormActive = false
	cageRescueProgress = 0
	resetRelicToPedestal(false, nil)

	local mvpName = "-"
	local mvpStatKey = if winnerRole == "GUARD" then "mvp_captures" else "mvp_hacks"
	local mvpValue = 0
	local bestScore = -1

	for _, plr in ipairs(joined) do
		local uid = plr.UserId
		if playerCaptured[uid] then
			playerCaptured[uid] = false
			playerCaptureTimer[uid] = 0
			setMovementLocked(plr, false)
			SecurityGuard.grantMovementGrace(uid, 1.5)
			local pChar = plr.Character
			local pHrp = if pChar then pChar:FindFirstChild("HumanoidRootPart") else nil
			if pHrp and pHrp:IsA("BasePart") then
				pHrp.CFrame = CFrame.new(activeMap.cageReleasePos)
				pHrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
			end
		end
		local role = playerRole[uid] or "THIEF"
		local doublePass = MonetizationService.hasGamepass(plr, "double_coins")
		if not playerSpectating[uid] and role == winnerRole then
			local reward = GameConfig.WIN_REWARD
			if carrierWinId ~= nil and uid == carrierWinId then
				reward += GameConfig.CARRIER_WIN_BONUS
			end
			if MonetizationService.hasGamepass(plr, "vip_heister") then
				reward = math.floor(reward * (1 + GameConfig.VIP_ROUND_BONUS_MULT))
			end
			addRoundCoins(plr, reward, doublePass)
			DataProfileService.recordWin(plr, winnerRole == "GUARD")
			BadgeAchievementService.checkAndAward(plr, playerLang[uid] or "en", notifyPlayerKey)
			local updatedProf = DataProfileService.get(plr)
			LeaderboardService.recordScore(uid, plr.DisplayName, updatedProf.heistWins, updatedProf.guardCaptures)
			AnalyticsBridge.logCustom(plr, if winnerRole == "GUARD" then "RoundEnded_GuardWin" else "RoundEnded_ThiefWin", dur)
			tutDidObj[uid] = true
			checkTutorialProgress(plr)
		end
		local h = roundHacks[uid] or 0
		local r = roundRescues[uid] or 0
		local c = roundCaptures[uid] or 0
		local esc = if carrierWinId ~= nil and uid == carrierWinId then 1 else 0
		local score = h * 2 + r * 2 + c * 3 + esc * 3
		if score > bestScore then
			bestScore = score
			mvpName = plr.DisplayName
			if esc == 1 then
				mvpStatKey = "mvp_escape"
				mvpValue = 1
			elseif c >= h and c >= r and c > 0 then
				mvpStatKey = "mvp_captures"
				mvpValue = c
			elseif r > h and r > 0 then
				mvpStatKey = "mvp_rescues"
				mvpValue = r
			else
				mvpStatKey = "mvp_hacks"
				mvpValue = h
			end
		end
	end

	activeSummaryBase = {
		winnerRole = winnerRole,
		reasonKey = reasonKey,
		durationSec = dur,
		mvpName = mvpName,
		mvpStatKey = mvpStatKey,
		mvpValue = mvpValue,
	}
	phase = "ROUND_SUMMARY"
	phaseTimer = GameConfig.SUMMARY_SEC
	LeaderboardService.flushScoresAsync()
	setBannerKey(if winnerRole == "GUARD" then "banner_summary_guard" else "banner_summary_thief", nil)
	syncAll()
end

local function captureThief(thief: Player, captor: Player?): boolean
	local uid = thief.UserId
	if playerCaptured[uid] or playerEliminated[uid] or playerSpectating[uid] then
		return false
	end
	if (playerRescueImmune[uid] or 0) > 0 then
		if captor then
			notifyPlayerKey(captor, "toast_capture_immune", nil)
		end
		return false
	end
	playerCaptured[uid] = true
	playerCaptureTimer[uid] = GameConfig.CAPTURE_FREEZE_SEC
	playerGrav[uid] = "DOWN"
	clearFlipConstraints(thief)
	setMovementLocked(thief, true)
	local char = thief.Character
	local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
	SecurityGuard.grantMovementGrace(uid, 1.5)
	if hrp and hrp:IsA("BasePart") then
		hrp.CFrame = CFrame.new(activeMap.cagePos)
		hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
	end
	if relicCarrierId == uid then
		resetRelicToPedestal(true, thief.DisplayName)
	end
	if captor then
		addRoundCoins(captor, GameConfig.CAPTURE_REWARD, MonetizationService.hasGamepass(captor, "double_coins"))
		roundCaptures[captor.UserId] = (roundCaptures[captor.UserId] or 0) + 1
		DataProfileService.recordCapture(captor)
		BadgeAchievementService.checkAndAward(captor, playerLang[captor.UserId] or "en", notifyPlayerKey)
		local cProf = DataProfileService.get(captor)
		LeaderboardService.recordScore(captor.UserId, captor.DisplayName, cProf.heistWins, cProf.guardCaptures)
	end
	fireVfx("capture", activeMap.cagePos, nil)
	notifyAllKey("toast_captured", { name = thief.DisplayName } :: Vars)

	local activeTotal, freeCount, _cap = countThiefStates()
	if (phase == "INFILTRATE" or phase == "ESCAPE") and activeTotal > 0 and freeCount == 0 then
		finishRound("GUARD", "summary_reason_all_captured", nil)
	end
	return true
end

local function releaseCapturedThief(target: Player, rescuer: Player?)
	local uid = target.UserId
	playerCaptured[uid] = false
	playerCaptureTimer[uid] = 0
	playerRescueImmune[uid] = GameConfig.RESCUE_IMMUNE_SEC
	setMovementLocked(target, false)
	local oChar = target.Character
	local oHrp = if oChar then oChar:FindFirstChild("HumanoidRootPart") else nil
	SecurityGuard.grantMovementGrace(uid, 1.5)
	if oHrp and oHrp:IsA("BasePart") then
		oHrp.CFrame = CFrame.new(activeMap.cageReleasePos)
		oHrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
	end
	applyRescueShieldVisual(target)
	fireVfx("rescue", activeMap.cageReleasePos, nil)
	notifyPlayerKey(target, "toast_immune_active", { sec = GameConfig.RESCUE_IMMUNE_SEC } :: Vars)
	if rescuer then
		addRoundCoins(rescuer, GameConfig.RESCUE_REWARD, MonetizationService.hasGamepass(rescuer, "double_coins"))
		roundRescues[rescuer.UserId] = (roundRescues[rescuer.UserId] or 0) + 1
		DataProfileService.incrementStat(rescuer, "rescues", 1)
		DataProfileService.advanceDailyQuest(rescuer, "rescue_or_storm", 1)
		BadgeAchievementService.checkAndAward(rescuer, playerLang[rescuer.UserId] or "en", notifyPlayerKey)
		tutDidObj[rescuer.UserId] = true
		checkTutorialProgress(rescuer)
		notifyAllKey("toast_rescued", { name = rescuer.DisplayName, target = target.DisplayName } :: Vars)
	end
end

function HeistRoundService.refreshPlayerCosmetics(plr: Player)
	local uid = plr.UserId
	local skinId = DataProfileService.get(plr).equippedSkin
	if (playerRole[uid] or "THIEF") == "THIEF" then
		ToolFactory.equipGravityGun(plr, skinId)
	else
		ToolFactory.clearGravityGun(plr)
	end
	ToolFactory.applyVipAura(plr, MonetizationService.hasGamepass(plr, "vip_heister"))
	syncPlayer(plr)
end

function HeistRoundService.onCharacterAdded(plr: Player)
	local uid = plr.UserId
	playerGrav[uid] = "DOWN"
	SecurityGuard.grantMovementGrace(uid, 2.0)
	clearFlipConstraints(plr)
	if relicCarrierId == uid then
		resetRelicToPedestal(true, plr.DisplayName)
	end
	local isCap = playerCaptured[uid] == true
	setMovementLocked(plr, isCap or playerSpectating[uid] == true)
	if isCap then
		local ch = plr.Character
		local hrp = if ch then ch:FindFirstChild("HumanoidRootPart") else nil
		if hrp and hrp:IsA("BasePart") then
			hrp.CFrame = CFrame.new(activeMap.cagePos)
			hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
		end
	end
	HeistRoundService.refreshPlayerCosmetics(plr)
end

function HeistRoundService.syncPlayer(plr: Player)
	syncPlayer(plr)
end

function HeistRoundService.getLanguage(plr: Player): Lang
	return playerLang[plr.UserId] or "en"
end

function HeistRoundService.notifyPlayerKey(plr: Player, key: string, vars: { [string]: string | number }?)
	notifyPlayerKey(plr, key, vars)
end

local function applyTerminalHackProgress(termIndex: number, deltaProgress: number, hacker: Player?): boolean
	if phase ~= "INFILTRATE" then
		return false
	end
	local tm = terminals[termIndex]
	if not tm then
		return true
	end
	if tm.hacked then
		return true
	end
	tm.progress = math.min(100, tm.progress + deltaProgress)
	if tm.progress >= 100 then
		tm.hacked = true
		if hacker then
			roundHacks[hacker.UserId] = (roundHacks[hacker.UserId] or 0) + 1
			DataProfileService.incrementStat(hacker, "hacks", 1)
			DataProfileService.advanceDailyQuest(hacker, "hack_terminals", 1)
			BadgeAchievementService.checkAndAward(hacker, playerLang[hacker.UserId] or "en", notifyPlayerKey)
			if not tutDidHack[hacker.UserId] then
				AnalyticsBridge.logOnboardingStep(hacker, 3, "FirstAction")
			end
			tutDidHack[hacker.UserId] = true
			tutDidObj[hacker.UserId] = true
			checkTutorialProgress(hacker)
			addRoundCoins(hacker, GameConfig.HACK_REWARD, MonetizationService.hasGamepass(hacker, "double_coins"))
			notifyAllKey("toast_hacked", { name = hacker.DisplayName, label = tm.label } :: Vars)
		end
		if mapRef then
			local part = mapRef:FindFirstChild("Terminal_" .. tostring(tm.index))
			if part and part:IsA("BasePart") then
				part.Color = Color3.fromRGB(34, 197, 94)
			end
		end
		fireVfx("hack_done", activeMap.terminals[tm.index].pos, nil)
		if hackedCount() >= GameConfig.HACKED_NEEDED and phase == "INFILTRATE" then
			phase = "ESCAPE"
			phaseTimer = GameConfig.ESCAPE_SEC
			setBannerKey("banner_escape", nil)
			setLaserBarriersVisible(false)
		end
		return true
	elseif hacker then
		tutDidHack[hacker.UserId] = true
		checkTutorialProgress(hacker)
		fireVfx("hack_tick", activeMap.terminals[tm.index].pos, nil)
		GuardAIService.reportNoise(activeMap.terminals[tm.index].pos, 30, hacker)
	end
	return false
end

function HeistRoundService.init(mapFolder: Folder, remotes: RemotesBundle)
	mapRef = mapFolder
	remotesRef = remotes
	local mapIdAttr = mapFolder:GetAttribute("MapId")
	if type(mapIdAttr) == "string" then
		activeMap = MapDefinitions.getMap(mapIdAttr :: string)
	else
		activeMap = MapDefinitions.getDefaultMap()
	end
	local rotor = mapFolder:FindFirstChild("HeliRotor")
	heliRotorBasePos = if rotor and rotor:IsA("BasePart") then rotor.Position else nil
	heliRotorAngle = 0.0
	rebuildLosCache(mapFolder)
	roundStartClock = os.clock()
	resetTerminals()
	LeaderboardService.init(mapFolder, activeMap)
	GuardAIService.init(mapFolder, activeMap, {
		hasLineOfSight = function(fromPos: Vector3, toPos: Vector3): boolean
			return hasLineOfSight(fromPos, toPos, nil)
		end,
		getNoiseRadius = getSilentDetectRadius,
		isTargetValid = function(plr: Player): boolean
			local uid = plr.UserId
			return playerRole[uid] == "THIEF" and not playerSpectating[uid] and not playerEliminated[uid] and not playerCaptured[uid]
		end,
		capturePlayer = function(plr: Player)
			captureThief(plr, nil)
		end,
		onBotHackTerminal = function(termIndex: number, deltaProgress: number): boolean
			return applyTerminalHackProgress(termIndex, deltaProgress, nil)
		end,
		onBotGrabRelic = function(botId: string, botName: string): boolean
			if phase ~= "ESCAPE" or relicCarrierId ~= 0 or aiBotRelicCarrierId ~= "" then
				return false
			end
			aiBotRelicCarrierId = botId
			setBannerKey("banner_relic_grabbed", { name = botName } :: Vars)
			notifyAllKey("toast_ai_bot_relic", { bot = botName } :: Vars)
			syncAll()
			return true
		end,
		onBotDropRelic = function(botId: string, botName: string)
			if aiBotRelicCarrierId == botId then
				resetRelicToPedestal(true, botName)
				syncAll()
			end
		end,
		onBotExtractedRelic = function(_botName: string)
			if phase == "ESCAPE" then
				relicExtracted = true
				aiBotRelicCarrierId = ""
				fireVfx("extract", activeMap.helipadPos, nil)
				finishRound("THIEF", "summary_reason_escaped", nil)
			end
		end,
		notifyAllKey = notifyAllKey,
	})
end

function HeistRoundService.onPlayerAdded(plr: Player)
	local uid = plr.UserId
	playerLang[uid] = Localization.detectLang(plr.LocaleId)
	if table.find(joined, plr) then
		return
	end
	table.insert(joined, plr)
	local inProgress = phase == "INFILTRATE" or phase == "ESCAPE"
	playerRole[uid] = "THIEF"
	pendingRolePref[uid] = nil
	guardWeight[uid] = 1
	playerGrav[uid] = "DOWN"
	playerFlipCd[uid] = 0
	playerCaptured[uid] = false
	playerCaptureTimer[uid] = 0
	playerEliminated[uid] = false
	playerSpectating[uid] = inProgress
	playerRescueImmune[uid] = 0
	playerCaptureCd[uid] = 0
	playerLaserCooldown[uid] = 0
	roundHacks[uid] = 0
	roundRescues[uid] = 0
	roundCaptures[uid] = 0
	roundCoinsEarned[uid] = 0
	local prof = DataProfileService.get(plr)
	LeaderboardService.recordScore(uid, plr.DisplayName, prof.heistWins, prof.guardCaptures)
	if not prof.tutorialCompleted then
		AnalyticsBridge.logOnboardingStep(plr, 1, "Joined")
	end
	if inProgress then
		setMovementLocked(plr, true)
		notifyPlayerKey(plr, "toast_spectate_join", nil)
	end
	syncPlayer(plr)
end

function HeistRoundService.onPlayerRemoving(plr: Player)
	local userId = plr.UserId
	local index = table.find(joined, plr)
	if not index then
		return
	end
	table.remove(joined, index)
	local leavingName = plr.DisplayName
	if relicCarrierId == userId then
		resetRelicToPedestal(true, leavingName)
	end
	local wasGuard = (playerRole[userId] == "GUARD") and (not playerSpectating[userId])
	LeaderboardService.flushScoresAsync()
	playerRole[userId] = nil
	pendingRolePref[userId] = nil
	mapVotes[userId] = nil
	tutDidFlip[userId] = nil
	tutDidHack[userId] = nil
	tutDidObj[userId] = nil
	guardWeight[userId] = nil
	playerGrav[userId] = nil
	playerFlipCd[userId] = nil
	playerCaptured[userId] = nil
	playerCaptureTimer[userId] = nil
	playerEliminated[userId] = nil
	playerSpectating[userId] = nil
	playerRescueImmune[userId] = nil
	playerCaptureCd[userId] = nil
	playerLaserCooldown[userId] = nil
	playerLang[userId] = nil
	roundHacks[userId] = nil
	roundRescues[userId] = nil
	roundCaptures[userId] = nil
	roundCoinsEarned[userId] = nil
	if phase == "INFILTRATE" or phase == "ESCAPE" then
		local activeTotal, freeCount = countThiefStates()
		if activeTotal == 0 and (not soloGuard or wasGuard) then
			-- Nobody remains to play the objective. Cancel without awarding a win.
			phase = "INTERMISSION"
			phaseTimer = GameConfig.INTERMISSION_SEC
			stormTimer = 0
			wasStormActive = false
			soloGuard = false
			resetTerminals()
			if mapRef then
				GuardAIService.resetForRound(mapRef, activeMap)
			end
		elseif activeTotal > 0 and freeCount == 0 then
			finishRound("GUARD", "summary_reason_all_captured", nil)
			return
		elseif wasGuard then
			notifyAllKey("toast_guard_left", nil)
		end
	end
	syncAll()
end

function HeistRoundService.setLanguage(plr: Player, lang: Lang)
	playerLang[plr.UserId] = lang
	syncPlayer(plr)
end

function HeistRoundService.handleVoteMap(plr: Player, mapId: string)
	if phase ~= "INTERMISSION" then
		return
	end
	local valid = false
	for _, id in ipairs(MapDefinitions.getMapOrder()) do
		if id == mapId then
			valid = true
			break
		end
	end
	if not valid then
		return
	end
	mapVotes[plr.UserId] = mapId
	AnalyticsBridge.logCustom(plr, "MapVoted_" .. mapId, 1)
	local spec = MapDefinitions.getMap(mapId)
	local mapName = if (playerLang[plr.UserId] or "en") == "vi" then spec.nameVi else spec.nameEn
	notifyPlayerKey(plr, "toast_vote_cast", { map = mapName } :: Vars)
	syncAll()
end

function HeistRoundService.handleTutorialAction(plr: Player, action: string)
	if action == "skip" then
		DataProfileService.completeTutorial(plr, 0)
		syncPlayer(plr)
	end
end

local function triggerGravityStorm(source: Player)
	if phase ~= "INFILTRATE" and phase ~= "ESCAPE" then
		return
	end
	stormTimer = GameConfig.STORM_DURATION_SEC
	stormCooldown = GameConfig.STORM_COOLDOWN_SEC
	wasStormActive = true
	for _, plr in ipairs(joined) do
		local uid = plr.UserId
		if not playerCaptured[uid] and not playerEliminated[uid] and not playerSpectating[uid] then
			local nextDir: GravityDir = if (playerGrav[uid] or "DOWN") == "DOWN" then "UP" else "DOWN"
			playerGrav[uid] = nextDir
			SecurityGuard.grantMovementGrace(uid, 1.8)
			applyGravitySnap(plr, nextDir, false)
		end
	end
	setBannerKey("banner_storm_active", { sec = math.ceil(stormTimer) } :: Vars)
	notifyAllKey("banner_storm_active", { sec = math.ceil(stormTimer) } :: Vars)
	AnalyticsBridge.logCustom(source, "StormTriggered", 1)
	fireVfx("storm_start", nil, nil)
	syncAll()
end

function HeistRoundService.handleFlipGravity(plr: Player)
	if phase ~= "INFILTRATE" and phase ~= "ESCAPE" then
		return
	end
	local uid = plr.UserId
	if playerCaptured[uid] or playerEliminated[uid] or playerSpectating[uid] then
		return
	end
	if (playerFlipCd[uid] or 0) > 0 then
		return
	end
	local lvl = DataProfileService.get(plr).upgrades.fast_charge or 0
	playerFlipCd[uid] = math.max(1.0, GameConfig.FLIP_BASE_COOLDOWN - lvl * 0.28)
	local nextDir: GravityDir = if (playerGrav[uid] or "DOWN") == "DOWN" then "UP" else "DOWN"
	playerGrav[uid] = nextDir
	SecurityGuard.grantMovementGrace(uid, 1.5)
	applyGravitySnap(plr, nextDir, false)
	local ch = plr.Character
	local hrp = if ch then ch:FindFirstChild("HumanoidRootPart") else nil
	local skinId = DataProfileService.get(plr).equippedSkin
	if hrp and hrp:IsA("BasePart") then
		fireVfx(if nextDir == "UP" then "flip_up" else "flip_down", hrp.Position, ToolFactory.getSkinWaveColor(skinId))
		GuardAIService.reportNoise(hrp.Position, 36, plr)
	end
	if nextDir == "UP" then
		DataProfileService.incrementStat(plr, "flips", 1)
		BadgeAchievementService.checkAndAward(plr, playerLang[uid] or "en", notifyPlayerKey)
		if not tutDidFlip[uid] then
			AnalyticsBridge.logOnboardingStep(plr, 2, "FirstFlip")
		end
		tutDidFlip[uid] = true
		checkTutorialProgress(plr)
	end
	syncPlayer(plr)
end

function HeistRoundService.handleSwitchTeam(plr: Player)
	local uid = plr.UserId
	if playerCaptured[uid] then
		notifyPlayerKey(plr, "toast_cannot_swap_captured", nil)
		return
	end
	local cur: TeamRole = pendingRolePref[uid] or playerRole[uid] or "THIEF"
	local nxt: TeamRole = if cur == "THIEF" then "GUARD" else "THIEF"

	if phase == "INFILTRATE" or phase == "ESCAPE" or #joined >= 2 then
		pendingRolePref[uid] = nxt
		local lang: Lang = playerLang[uid] or "en"
		local roleLabel = Localization.t(lang, if nxt == "GUARD" then "role_guard" else "role_thief")
		notifyPlayerKey(plr, "toast_swap_queued", { role = roleLabel } :: Vars)
		syncPlayer(plr)
		return
	end

	if relicCarrierId == uid and nxt ~= "THIEF" then
		resetRelicToPedestal(true, plr.DisplayName)
	end
	playerRole[uid] = nxt
	pendingRolePref[uid] = nil
	HeistRoundService.refreshPlayerCosmetics(plr)
	syncAll()
end

function HeistRoundService.handleHeistAction(plr: Player, actionKind: string)
	local uid = plr.UserId
	if playerCaptured[uid] or playerEliminated[uid] or playerSpectating[uid] then
		return
	end
	if phase ~= "INFILTRATE" and phase ~= "ESCAPE" then
		return
	end
	local role = playerRole[uid] or "THIEF"
	local char = plr.Character
	local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if not (hrp and hrp:IsA("BasePart")) then
		return
	end
	local myPos = hrp.Position
	local doublePass = MonetizationService.hasGamepass(plr, "double_coins")

	if role == "GUARD" then
		if actionKind == "capture" then
			if (playerCaptureCd[uid] or 0) > 0 then
				return
			end
			local nearestThief: Player? = nil
			local nearestDist = GameConfig.CAPTURE_RANGE + 0.01
			local blockedByWall = false
			for _, other in ipairs(joined) do
				local oUid = other.UserId
				if other ~= plr and not playerSpectating[oUid] and not playerEliminated[oUid] and (playerRole[oUid] or "THIEF") == "THIEF" and not playerCaptured[oUid] then
					local oChar = other.Character
					local oHrp = if oChar then oChar:FindFirstChild("HumanoidRootPart") else nil
					if oHrp and oHrp:IsA("BasePart") then
						local d = (oHrp.Position - myPos).Magnitude
						if d <= GameConfig.CAPTURE_RANGE then
							if hasLineOfSight(myPos, oHrp.Position, nil) then
								if d < nearestDist then
									nearestDist = d
									nearestThief = other
								end
							else
								blockedByWall = true
							end
						end
					end
				end
			end
			if nearestThief then
				if (playerRescueImmune[nearestThief.UserId] or 0) > 0 then
					notifyPlayerKey(plr, "toast_capture_immune", nil)
					return
				end
				playerCaptureCd[uid] = GameConfig.CAPTURE_COOLDOWN_SEC
				tutDidHack[uid] = true
				tutDidObj[uid] = true
				checkTutorialProgress(plr)
				captureThief(nearestThief, plr)
				syncAll()
			else
				local hitBot, botName, lastBot = GuardAIService.tryCaptureAiThief(myPos, GameConfig.CAPTURE_RANGE)
				if hitBot and botName then
					playerCaptureCd[uid] = GameConfig.CAPTURE_COOLDOWN_SEC
					tutDidHack[uid] = true
					tutDidObj[uid] = true
					checkTutorialProgress(plr)
					addRoundCoins(plr, GameConfig.CAPTURE_REWARD, doublePass)
					roundCaptures[uid] = (roundCaptures[uid] or 0) + 1
					DataProfileService.recordCapture(plr)
					BadgeAchievementService.checkAndAward(plr, playerLang[uid] or "en", notifyPlayerKey)
					local cProf = DataProfileService.get(plr)
					LeaderboardService.recordScore(uid, plr.DisplayName, cProf.heistWins, cProf.guardCaptures)
					fireVfx("capture", activeMap.cagePos, nil)
					notifyAllKey("toast_ai_bot_captured", { name = plr.DisplayName, bot = botName } :: Vars)
					if lastBot then
						finishRound("GUARD", "summary_reason_all_captured", nil)
					else
						syncAll()
					end
				else
					notifyPlayerKey(plr, if blockedByWall then "toast_capture_blocked_los" else "toast_capture_range", nil)
				end
			end
			return
		end
		if actionKind == "storm" then
			if stormCooldown > 0 then
				notifyPlayerKey(plr, "toast_storm_cooldown", { sec = math.ceil(stormCooldown) } :: Vars)
			else
				triggerGravityStorm(plr)
			end
		end
		return
	end

	if actionKind == "interact" and role == "THIEF" then
		local action = computeContextAction(plr)
		-- 1. Hack trạm an ninh gần nhất
		local chipLvl = DataProfileService.get(plr).upgrades.hack_chip or 0
		local boost = 34 + chipLvl * 8
		for _, tm in ipairs(terminals) do
			if (action == "HACK" or action == "DECOY") and not tm.hacked then
				local tPos = activeMap.terminals[tm.index].pos
				if (myPos - tPos).Magnitude <= GameConfig.HACK_RANGE and hasLineOfSight(myPos, tPos, nil) then
					if tm.onCeiling ~= (playerGrav[uid] == "UP") then
						notifyPlayerKey(plr, "toast_flip_first", nil)
						return
					end
					if action == "DECOY" then
						tm.hacked = true
						tm.progress = 100
						GuardAIService.distract(tPos)
						fireVfx("hack_done", tPos, nil)
						notifyAllKey("toast_decoy", nil)
						AnalyticsBridge.logCustom(plr, "DecoyUsed", 1)
						addRoundCoins(plr, GameConfig.DECOY_REWARD, doublePass)
					else
						applyTerminalHackProgress(tm.index, boost, plr)
					end
					syncAll()
					return
				end
			end
		end

		-- 2. Cướp Tượng Vàng (gắn dây cáp 3D + giảm nhẹ tốc độ chạy + kiểm tra LOS bỏ qua bệ tượng)
		if action == "GRAB" then
			local pedIgnore: { Instance }? = nil
			if mapRef then
				local ped = mapRef:FindFirstChild("RelicPedestal")
				if ped then
					pedIgnore = { ped }
				end
			end
			if char and hasLineOfSight(myPos, activeMap.relicPos, pedIgnore) then
				relicCarrierId = uid
				attachRelicCable(plr)
				local hum = char:FindFirstChildOfClass("Humanoid")
				if hum then
					hum.WalkSpeed = GameConfig.RELIC_CARRY_SPEED
				end
				if mapRef then
					local relic = mapRef:FindFirstChild("GoldenRelic")
					if relic and relic:IsA("BasePart") then
						relic.Transparency = 0.1
					end
				end
				setBannerKey("banner_relic_grabbed", { name = plr.DisplayName } :: Vars)
				syncAll()
				return
			end
		end

		-- 3. Giải cứu đồng đội có thanh tiến độ, kiểm tra LOS & miễn nhiễm 2.5s
		if action == "RESCUE" and hasLineOfSight(myPos, activeMap.cagePos, nil) then
			local targetToRescue: Player? = nil
			for _, other in ipairs(joined) do
				if playerCaptured[other.UserId] then
					targetToRescue = other
					break
				end
			end
			if targetToRescue then
				cageRescueProgress = math.min(100, cageRescueProgress + GameConfig.RESCUE_PROGRESS_PER_PRESS)
				if cageRescueProgress >= 100 then
					cageRescueProgress = 0
					releaseCapturedThief(targetToRescue, plr)
				else
					notifyPlayerKey(plr, "toast_rescue_progress", { pct = math.floor(cageRescueProgress) } :: Vars)
				end
				syncAll()
				return
			end
		end
	end
end

local function assignRolesForNewRound(players: { Player })
	if #players <= 1 then
		for _, plr in ipairs(players) do
			local uid = plr.UserId
			local pref = pendingRolePref[uid]
			if pref then
				playerRole[uid] = if pref == "GUARD" then "GUARD" else "THIEF"
				pendingRolePref[uid] = nil
			end
		end
		return
	end
	local totalW = 0
	local weights: { number } = {}
	for i, plr in ipairs(players) do
		local uid = plr.UserId
		local w = guardWeight[uid] or 1
		if pendingRolePref[uid] == "GUARD" then
			w += 4
		end
		weights[i] = w
		totalW += w
	end
	local roll = math.random() * totalW
	local pickedIdx = 1
	local acc = 0
	for i, w in ipairs(weights) do
		acc += w
		if roll <= acc then
			pickedIdx = i
			break
		end
	end
	for i, plr in ipairs(players) do
		local uid = plr.UserId
		if i == pickedIdx then
			playerRole[uid] = "GUARD"
			guardWeight[uid] = 1
		else
			playerRole[uid] = "THIEF"
			guardWeight[uid] = (guardWeight[uid] or 1) + 2
		end
		pendingRolePref[uid] = nil
	end
end

local function pickNextMapId(): string
	local order = MapDefinitions.getMapOrder()
	local counts: { [string]: number } = {}
	local hasVotes = false
	for _, voteId in pairs(mapVotes) do
		counts[voteId] = (counts[voteId] or 0) + 1
		hasVotes = true
	end
	if not hasVotes then
		return order[((roundNumber - 1) % #order) + 1]
	end
	local best = -1
	local winners: { string } = {}
	for _, mId in ipairs(order) do
		local c = counts[mId] or 0
		if c > best then
			best = c
			winners = { mId }
		elseif c == best then
			table.insert(winners, mId)
		end
	end
	return winners[math.random(1, #winners)]
end

local function startNewRound()
	roundNumber += 1
	roundStartClock = os.clock()
	phase = "INFILTRATE"
	phaseTimer = GameConfig.INFILTRATE_SEC
	relicExtracted = false
	stormTimer = 0
	wasStormActive = false
	cageRescueProgress = 0
	activeSummaryBase = nil

	roundEnded = false
	stormCooldown = 0
	local nextMapId = pickNextMapId()
	mapVotes = {}
	if nextMapId ~= activeMap.id then
		local newFolder, newSpec = MapBuilder.buildMap(nextMapId)
		mapRef = newFolder
		activeMap = newSpec
		local rotor = newFolder:FindFirstChild("HeliRotor")
		heliRotorBasePos = if rotor and rotor:IsA("BasePart") then rotor.Position else nil
		heliRotorAngle = 0.0
		rebuildLosCache(newFolder)
		LeaderboardService.attachToMap(newFolder, newSpec)
		for _, plr in ipairs(joined) do
			local mName = if (playerLang[plr.UserId] or "en") == "vi" then newSpec.nameVi else newSpec.nameEn
			notifyPlayerKey(plr, "toast_map_loaded", { map = mName } :: Vars)
		end
	end

	resetTerminals()
	if mapRef then
		GuardAIService.resetForRound(mapRef, activeMap)
	end

	local players: { Player } = {}
	for i, plr in ipairs(joined) do
		local playing = i <= GameConfig.ROUND_CAPACITY
		playerSpectating[plr.UserId] = not playing
		if playing then
			table.insert(players, plr)
		else
			setMovementLocked(plr, true)
		end
	end
	roundSize = #players
	soloGuard = false
	assignRolesForNewRound(players)
	if roundSize == 1 then
		soloGuard = playerRole[players[1].UserId] == "GUARD"
	elseif #joined > roundSize then
		-- Rotate overflow into the next match.
		for _, plr in ipairs(players) do
			table.remove(joined, 1)
			table.insert(joined, plr)
		end
	end
	for idx, plr in ipairs(players) do
		local uid = plr.UserId
		playerCaptured[uid] = false
		playerCaptureTimer[uid] = 0
		playerEliminated[uid] = false
		playerSpectating[uid] = false
		playerRescueImmune[uid] = 0
		playerCaptureCd[uid] = 0
		playerFlipCd[uid] = 0
		playerLaserCooldown[uid] = 0
		playerGrav[uid] = "DOWN"
		roundHacks[uid] = 0
		roundRescues[uid] = 0
		roundCaptures[uid] = 0
		roundCoinsEarned[uid] = 0
		setMovementLocked(plr, false)
		clearFlipConstraints(plr)
		HeistRoundService.refreshPlayerCosmetics(plr)
		local char = plr.Character
		local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
		if hrp and hrp:IsA("BasePart") then
			local offsetX = ((idx - 1) % 4 - 1.5) * 3.5
			local spawnPos = if playerRole[uid] == "GUARD" then activeMap.guardSpawnPos else (activeMap.spawnPos + Vector3.new(offsetX, 2, 0))
			SecurityGuard.resetMovementState(uid, spawnPos)
			hrp.CFrame = CFrame.new(spawnPos)
			hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
		end
	end
	setBannerKey("banner_infiltrate", nil)
	syncAll()
end

function HeistRoundService.heartbeat(dt: number)
	-- Server Idle Pause: tránh chạy AI/laser/timer khi không có người chơi
	if #joined == 0 then
		phase = "INTERMISSION"
		phaseTimer = GameConfig.INTERMISSION_SEC
		stormTimer = 0
		wasStormActive = false
		return
	end
	clockTimeAccum += dt
	phaseTimer -= dt

	if stormTimer > 0 then
		stormTimer = math.max(0, stormTimer - dt)
		setBannerKey("banner_storm_active", { sec = math.ceil(stormTimer) } :: Vars)
	elseif wasStormActive then
		wasStormActive = false
		fireVfx("storm_end", nil, nil)
		notifyAllKey("toast_storm_end", nil)
		for _, plr in ipairs(joined) do
			local uid = plr.UserId
			if not playerSpectating[uid] and not playerEliminated[uid] and not playerCaptured[uid] then
				DataProfileService.incrementStat(plr, "storms", 1)
				DataProfileService.advanceDailyQuest(plr, "rescue_or_storm", 1)
				BadgeAchievementService.checkAndAward(plr, playerLang[uid] or "en", notifyPlayerKey)
			end
		end
		if phase == "INFILTRATE" then
			setBannerKey("banner_infiltrate", nil)
		elseif phase == "ESCAPE" then
			if relicCarrierId ~= 0 then
				local carrier = Players:GetPlayerByUserId(relicCarrierId)
				setBannerKey("banner_relic_grabbed", { name = if carrier then carrier.DisplayName else "Thief" } :: Vars)
			else
				setBannerKey("banner_escape", nil)
			end
		end
	end
	if stormCooldown > 0 then
		stormCooldown = math.max(0, stormCooldown - dt)
	end

	for uid, cd in pairs(playerFlipCd) do
		if cd > 0 then
			playerFlipCd[uid] = math.max(0, cd - dt)
		end
	end
	for uid, lcd in pairs(playerLaserCooldown) do
		if lcd > 0 then
			playerLaserCooldown[uid] = math.max(0, lcd - dt)
		end
	end
	for uid, ccd in pairs(playerCaptureCd) do
		if ccd > 0 then
			playerCaptureCd[uid] = math.max(0, ccd - dt)
		end
	end
	for uid, im in pairs(playerRescueImmune) do
		if im > 0 then
			playerRescueImmune[uid] = math.max(0, im - dt)
		end
	end

	-- Giữ chắc trộm trong lồng + đếm ngược loại khỏi ván + giảm dần tiến độ giải cứu
	if phase == "INFILTRATE" or phase == "ESCAPE" then
		local rescuerNear = false
		for _, plr in ipairs(joined) do
			local uid = plr.UserId
			if not playerCaptured[uid] and not playerEliminated[uid] and not playerSpectating[uid] and (playerRole[uid] or "THIEF") == "THIEF" then
				local ch = plr.Character
				local hrp = if ch then ch:FindFirstChild("HumanoidRootPart") else nil
				if hrp and hrp:IsA("BasePart") and (hrp.Position - activeMap.cagePos).Magnitude <= GameConfig.GRAB_RANGE then
					rescuerNear = true
					break
				end
			end
		end
		if not rescuerNear and cageRescueProgress > 0 then
			cageRescueProgress = math.max(0, cageRescueProgress - GameConfig.RESCUE_DECAY_PER_SEC * dt)
		end

		local eliminatedSomeone = false
		for _, plr in ipairs(joined) do
			local uid = plr.UserId
			if playerCaptured[uid] then
				local ch = plr.Character
				local hrp = if ch then ch:FindFirstChild("HumanoidRootPart") else nil
				if hrp and hrp:IsA("BasePart") and (hrp.Position - activeMap.cagePos).Magnitude > 4.5 then
					hrp.CFrame = CFrame.new(activeMap.cagePos)
					hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
				end
				playerCaptureTimer[uid] = (playerCaptureTimer[uid] or GameConfig.CAPTURE_FREEZE_SEC) - dt
				if playerCaptureTimer[uid] <= 0 then
					playerCaptured[uid] = false
					playerCaptureTimer[uid] = 0
					playerEliminated[uid] = true
					playerSpectating[uid] = true
					setMovementLocked(plr, false)
					notifyAllKey("toast_eliminated", { name = plr.DisplayName } :: Vars)
					eliminatedSomeone = true
				end
			end
		end
		if eliminatedSomeone then
			local activeTotal, freeCount, _cap = countThiefStates()
			if activeTotal > 0 and freeCount == 0 then
				finishRound("GUARD", "summary_reason_all_captured", nil)
				return
			end
		end
	end

	if mapRef and (phase == "INFILTRATE" or phase == "ESCAPE") then
		-- 1. Rào Laser 4 mặt quanh Tượng Vàng (INFILTRATE)
		if phase == "INFILTRATE" then
			for _, plr in ipairs(joined) do
				local uid = plr.UserId
				if not playerSpectating[uid] and not playerEliminated[uid] and (playerRole[uid] or "THIEF") == "THIEF" and not playerCaptured[uid] and (playerLaserCooldown[uid] or 0) <= 0 then
					local ch = plr.Character
					local hrp = if ch then ch:FindFirstChild("HumanoidRootPart") else nil
					if hrp and hrp:IsA("BasePart") then
						local dx = hrp.Position.X - activeMap.relicPos.X
						local dz = hrp.Position.Z - activeMap.relicPos.Z
						if math.abs(dx) <= GameConfig.LASER_BARRIER_HALF_EXTENT and math.abs(dz) <= GameConfig.LASER_BARRIER_HALF_EXTENT and hrp.Position.Y <= GameConfig.LASER_BARRIER_MAX_Y then
							playerLaserCooldown[uid] = GameConfig.LASER_BARRIER_COOLDOWN
							local vestLvl = DataProfileService.get(plr).upgrades.laser_vest or 0
							local knock = math.max(14, 44 - vestLvl * 6)
							local dirFlat = Vector3.new(dx, 0, dz)
							local pushDir = if dirFlat.Magnitude > 0.1 then dirFlat.Unit else Vector3.new(0, 0, 1)
							hrp:ApplyImpulse((pushDir * knock + Vector3.new(0, 12, 0)) * hrp.AssemblyMass)
							SecurityGuard.grantMovementGrace(uid, 1.2)
							fireVfx("laser", hrp.Position, nil)
							notifyAllKey("toast_laser_barrier", { name = plr.DisplayName } :: Vars)
						end
					end
				end
			end
		end

		-- 2. Tia Laser tuần tra động
		local laser = mapRef:FindFirstChild("PatrolLaser")
		if laser and laser:IsA("BasePart") then
			laser.Position = Vector3.new(0, 6 + math.sin(clockTimeAccum * 1.4) * 4, -16 + math.cos(clockTimeAccum * 0.8) * 10)
			for _, plr in ipairs(joined) do
				local uid = plr.UserId
				if not playerSpectating[uid] and not playerEliminated[uid] and (playerRole[uid] or "THIEF") == "THIEF" and not playerCaptured[uid] and (playerLaserCooldown[uid] or 0) <= 0 then
					local ch = plr.Character
					local hrp = if ch then ch:FindFirstChild("HumanoidRootPart") else nil
					if hrp and hrp:IsA("BasePart") then
						local dy = math.abs(hrp.Position.Y - laser.Position.Y)
						local dz = math.abs(hrp.Position.Z - laser.Position.Z)
						local dx = math.abs(hrp.Position.X - laser.Position.X)
						local halfLaserX = laser.Size.X * 0.5
						if dx <= halfLaserX and dy <= 3.5 and dz <= 3.0 then
							playerLaserCooldown[uid] = 2.0
							local vestLvl = DataProfileService.get(plr).upgrades.laser_vest or 0
							local knock = math.max(12, 42 - vestLvl * 6)
							local pushZ = if hrp.Position.Z >= laser.Position.Z then 1 else -1
							hrp:ApplyImpulse(Vector3.new(0, 12, pushZ * knock) * hrp.AssemblyMass)
							SecurityGuard.grantMovementGrace(uid, 1.2)
							fireVfx("laser", hrp.Position, nil)
							notifyAllKey("toast_laser_patrol", { name = plr.DisplayName } :: Vars)
						end
					end
				end
			end
		end

		-- 3. 3 loại AI Bảo Vệ + AI Thief Bot Fill (nối silent_boots & tiếng bước chân)
		GuardAIService.heartbeat(dt, phase, relicCarrierId, soloGuard)

		noiseAccum += dt
		if noiseAccum >= 0.45 then
			noiseAccum = 0
			for _, plr in ipairs(joined) do
				local uid = plr.UserId
				if not playerSpectating[uid] and not playerEliminated[uid] and (playerRole[uid] or "THIEF") == "THIEF" and not playerCaptured[uid] then
					local ch = plr.Character
					local hrp = if ch then ch:FindFirstChild("HumanoidRootPart") else nil
					if hrp and hrp:IsA("BasePart") then
						local flatSpeed = Vector3.new(hrp.AssemblyLinearVelocity.X, 0, hrp.AssemblyLinearVelocity.Z).Magnitude
						if flatSpeed >= 12 then
							GuardAIService.reportNoise(hrp.Position, GameConfig.AI_SOUND_BASE_RANGE, plr)
						end
					end
				end
			end
		end

		-- 4. Quay cánh quạt trực thăng cứu hộ mượt hơn khi ESCAPE
		local rotor = mapRef:FindFirstChild("HeliRotor")
		if rotor and rotor:IsA("BasePart") and heliRotorBasePos then
			local rotorSpeed = if phase == "ESCAPE" then 14 else 4
			heliRotorAngle = (heliRotorAngle + dt * rotorSpeed) % (math.pi * 2)
			rotor.CFrame = CFrame.new(heliRotorBasePos) * CFrame.Angles(0, heliRotorAngle, 0)
		end

		-- 5. Tượng Vàng kéo trôi theo dây cáp khi có người mang, hoặc xoay nhẹ bồng bềnh trên bệ
		if relicCarrierId ~= 0 then
			local carrier = Players:GetPlayerByUserId(relicCarrierId)
			local cChar = if carrier then carrier.Character else nil
			local cHrp = if cChar then cChar:FindFirstChild("HumanoidRootPart") else nil
			local relic = mapRef:FindFirstChild("GoldenRelic")
			if relic and relic:IsA("BasePart") and cHrp and cHrp:IsA("BasePart") then
				local targetPos = cHrp.Position - cHrp.CFrame.LookVector * 5.2 + Vector3.new(0, 2.2 + math.sin(clockTimeAccum * 4) * 0.45, 0)
				local smoothed = relic.Position:Lerp(targetPos, math.clamp(dt * 8, 0, 1))
				relic.CFrame = CFrame.new(smoothed) * CFrame.Angles(0, clockTimeAccum * 1.8, 0)
			end
		elseif aiBotRelicCarrierId == "" then
			local idleRelic = mapRef:FindFirstChild("GoldenRelic")
			if idleRelic and idleRelic:IsA("BasePart") then
				local bobY = math.sin(clockTimeAccum * 2.4) * 0.35
				idleRelic.CFrame = CFrame.new(activeMap.relicPos + Vector3.new(0, bobY, 0)) * CFrame.Angles(0, clockTimeAccum * 0.9, 0)
			end
		end
	end

	-- Kiểm tra người giữ tượng chạm bãi đáp trực thăng
	if phase == "ESCAPE" and relicCarrierId ~= 0 then
		local carrier = Players:GetPlayerByUserId(relicCarrierId)
		local cChar = if carrier then carrier.Character else nil
		local cHrp = if cChar then cChar:FindFirstChild("HumanoidRootPart") else nil
		if carrier and cHrp and cHrp:IsA("BasePart") then
			if (cHrp.Position - activeMap.helipadPos).Magnitude <= GameConfig.EXTRACT_RANGE then
				relicExtracted = true
				fireVfx("extract", activeMap.helipadPos, nil)
				detachRelicCable()
				finishRound("THIEF", "summary_reason_escaped", carrier.UserId)
				return
			end
		end
	end

	if phaseTimer <= 0 then
		if phase == "ROUND_SUMMARY" then
			phase = "INTERMISSION"
			phaseTimer = GameConfig.INTERMISSION_SEC
			activeSummaryBase = nil
			setBannerKey("banner_intermission", { sec = math.ceil(phaseTimer) } :: Vars)
			syncAll()
		elseif phase == "INTERMISSION" then
			startNewRound()
		else
			finishRound("GUARD", "summary_reason_timeout", nil)
		end
		return
	elseif phase == "INTERMISSION" then
		setBannerKey("banner_intermission", { sec = math.ceil(phaseTimer) } :: Vars)
	end

	antiCheatAccum += dt
	if antiCheatAccum >= 0.25 then
		local stepDt = antiCheatAccum
		antiCheatAccum = 0
		for _, plr in ipairs(joined) do
			local uid = plr.UserId
			if not playerSpectating[uid] and not playerEliminated[uid] and not playerCaptured[uid] then
				local ch = plr.Character
				local hrp = if ch then ch:FindFirstChild("HumanoidRootPart") else nil
				if hrp and hrp:IsA("BasePart") then
					local okPos, safePos = SecurityGuard.validateMovement(
						uid,
						hrp.Position,
						stepDt,
						activeMap.roomHalfX,
						activeMap.roomHalfZ,
						activeMap.ceilingSurfaceY
					)
					if not okPos and safePos then
						hrp.CFrame = if playerGrav[uid] == "UP" then CFrame.new(safePos) * CFrame.Angles(0, 0, math.pi) else CFrame.new(safePos)
						hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
					end
				end
			end
		end
	end

	LeaderboardService.heartbeat(dt)
	syncAccum += dt
	if syncAccum >= 1.0 then
		syncAccum = 0
		if (phase == "INFILTRATE" or phase == "ESCAPE") and stormCooldown <= 0 then
			for _, player in ipairs(joined) do
				local uid = player.UserId
				if not playerSpectating[uid] and not playerCaptured[uid] and DataProfileService.consumeStormCredit(player) then
					triggerGravityStorm(player)
					task.spawn(DataProfileService.savePlayer, uid, false)
					break
				end
			end
		end
		syncAll()
	end
end

return HeistRoundService
