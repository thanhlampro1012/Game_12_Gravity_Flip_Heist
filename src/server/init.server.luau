--!strict
-- Khởi tạo dịch vụ và xử lý RemoteEvent phía server

type Vars = { [string]: string | number }

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))

local AnalyticsBridge = require(script:WaitForChild("AnalyticsBridge"))
local DataProfileService = require(script:WaitForChild("DataProfileService"))
local HeistRoundService = require(script:WaitForChild("HeistRoundService"))
local LeaderboardService = require(script:WaitForChild("LeaderboardService"))
local MapBuilder = require(script:WaitForChild("MapBuilder"))
local MonetizationService = require(script:WaitForChild("MonetizationService"))
local SecurityFuzzSuite = require(script:WaitForChild("SecurityFuzzSuite"))
local SecurityGuard = require(script:WaitForChild("SecurityGuard"))

local oldFolder = ReplicatedStorage:FindFirstChild(RemoteNames.FOLDER_NAME)
if oldFolder then
	oldFolder:Destroy()
end
local rf = Instance.new("Folder")
rf.Name = RemoteNames.FOLDER_NAME
rf.Parent = ReplicatedStorage

local function mkR(name: string): RemoteEvent
	local e = Instance.new("RemoteEvent")
	e.Name = name
	e.Parent = rf
	return e
end

local flipR = mkR(RemoteNames.FLIP_GRAVITY)
local actR = mkR(RemoteNames.HEIST_ACTION)
local swapR = mkR(RemoteNames.SWITCH_TEAM)
local shopR = mkR(RemoteNames.SHOP_ACTION)
local monR = mkR(RemoteNames.MONETIZE_REQUEST)
local langR = mkR(RemoteNames.SET_LANGUAGE)
local gfxR = mkR(RemoteNames.SET_GRAPHICS)
local syncR = mkR(RemoteNames.STATE_SYNC)
local toastR = mkR(RemoteNames.TOAST_NOTIFY)
local vfxR = mkR(RemoteNames.VFX_EVENT)
local voteR = mkR(RemoteNames.VOTE_MAP)
local tutR = mkR(RemoteNames.TUTORIAL_ACTION)

local mapFolder = MapBuilder.ensureMapBuilt()
DataProfileService.init()
if RunService:IsStudio() then
	local _okFuzz, fuzzMsg = SecurityFuzzSuite.runSelfTest()
	print("[GFH] " .. fuzzMsg)
end
HeistRoundService.init(mapFolder, { stateSync = syncR, toastNotify = toastR, vfxEvent = vfxR })
MonetizationService.init({
	grantCoins = function(plr: Player, amt: number)
		DataProfileService.addCoins(plr, amt, false)
		AnalyticsBridge.logEconomy(plr, true, amt, DataProfileService.get(plr).coins, "IAP", "dev_product")
		HeistRoundService.syncPlayer(plr)
	end,
	receiptGranted = function(plr: Player, amount: number)
		if amount > 0 then
			AnalyticsBridge.logEconomy(plr, true, amount, DataProfileService.get(plr).coins, "IAP", "dev_product")
		end
		HeistRoundService.syncPlayer(plr)
	end,
	notifyKey = function(plr: Player, key: string, vars: { [string]: string | number }?)
		HeistRoundService.notifyPlayerKey(plr, key, vars)
	end,
	onPassUnlocked = function(plr: Player, passKey: string)
		if passKey == "neon_flipgun" then
			local lang: "en" | "vi" = if HeistRoundService.getLanguage(plr) == "vi" then "vi" else "en"
			DataProfileService.buyOrEquipSkin(plr, "neon_prism", true, lang)
		end
		HeistRoundService.refreshPlayerCosmetics(plr)
	end,
	onPassesPreloaded = function(plr: Player, passKeys: { string })
		local prof = DataProfileService.get(plr)
		for _, passKey in ipairs(passKeys) do
			if passKey == "neon_flipgun" and not prof.ownedSkins.neon_prism then
				prof.ownedSkins.neon_prism = true
			end
		end
		HeistRoundService.refreshPlayerCosmetics(plr)
	end,
	langOf = function(plr: Player): "en" | "vi"
		return if HeistRoundService.getLanguage(plr) == "vi" then "vi" else "en"
	end,
})

local playerConns: { [number]: { RBXScriptConnection } } = {}

local function clearConns(userId: number)
	local list = playerConns[userId]
	if list then
		for _, c in ipairs(list) do
			c:Disconnect()
		end
		playerConns[userId] = nil
	end
end

local function onJoin(plr: Player)
	local uid = plr.UserId
	if playerConns[uid] then
		return
	end
	local conns: { RBXScriptConnection } = {}
	playerConns[uid] = conns
	local loaded = DataProfileService.loadPlayer(plr)
	if not loaded then
		if plr.Parent then
			plr:Kick("Chưa thể tải dữ liệu. Vui lòng vào lại. / Profile unavailable. Please rejoin.")
		end
		return
	end
	if not plr.Parent or playerConns[uid] ~= conns then
		DataProfileService.cleanupPlayer(uid)
		return
	end
	MonetizationService.preloadPlayerPasses(plr)
	HeistRoundService.onPlayerAdded(plr)
	local function characterReady(character: Model)
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if root and plr.Character == character and DataProfileService.isReady(plr) then
			HeistRoundService.onCharacterAdded(plr)
		end
	end
	table.insert(conns, plr.CharacterAdded:Connect(characterReady))
	if plr.Character then
		task.spawn(characterReady, plr.Character)
	end
end

Players.PlayerAdded:Connect(onJoin)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(onJoin, p)
end
Players.PlayerRemoving:Connect(function(plr: Player)
	clearConns(plr.UserId)
	HeistRoundService.onPlayerRemoving(plr)
	MonetizationService.cleanupPlayer(plr.UserId)
	DataProfileService.cleanupPlayer(plr.UserId)
	SecurityGuard.cleanupPlayer(plr.UserId)
end)

flipR.OnServerEvent:Connect(function(plr: Player)
	if not DataProfileService.isReady(plr) or not SecurityGuard.checkRateLimit(plr, "flip", 0.3, 4) then
		return
	end
	HeistRoundService.handleFlipGravity(plr)
end)

actR.OnServerEvent:Connect(function(plr: Player, kindRaw: unknown)
	if not DataProfileService.isReady(plr) or not SecurityGuard.checkRateLimit(plr, "act", 0.25, 5) then
		return
	end
	if kindRaw == "interact" or kindRaw == "capture" or kindRaw == "storm" then
		HeistRoundService.handleHeistAction(plr, kindRaw :: string)
	end
end)

swapR.OnServerEvent:Connect(function(plr: Player)
	if not DataProfileService.isReady(plr) or not SecurityGuard.checkRateLimit(plr, "swap", 0.4, 3) then
		return
	end
	HeistRoundService.handleSwitchTeam(plr)
end)

shopR.OnServerEvent:Connect(function(plr: Player, actRaw: unknown, argRaw: unknown)
	if not DataProfileService.isReady(plr) or not SecurityGuard.checkRateLimit(plr, "shop", 0.25, 5) then
		return
	end
	if not SecurityGuard.isSafeShortString(actRaw, 24) then
		return
	end
	local act = actRaw :: string
	local lang: "en" | "vi" = if HeistRoundService.getLanguage(plr) == "vi" then "vi" else "en"
	if act == "upgrade" and SecurityGuard.isSafeShortString(argRaw, 32) then
		local before = DataProfileService.get(plr).coins
		local ok, key, vars = DataProfileService.buyUpgrade(plr, argRaw :: string, lang)
		if ok then
			local after = DataProfileService.get(plr).coins
			AnalyticsBridge.logEconomy(plr, false, before - after, after, "Gameplay", "upg_" .. (argRaw :: string))
			HeistRoundService.syncPlayer(plr)
		end
		HeistRoundService.notifyPlayerKey(plr, key, vars)
	elseif act == "skin" and SecurityGuard.isSafeShortString(argRaw, 32) then
		local ownsNeon = MonetizationService.hasGamepass(plr, "neon_flipgun")
		local before = DataProfileService.get(plr).coins
		local ok, key, vars = DataProfileService.buyOrEquipSkin(plr, argRaw :: string, ownsNeon, lang)
		HeistRoundService.notifyPlayerKey(plr, key, vars)
		if ok then
			local after = DataProfileService.get(plr).coins
			if before > after then
				AnalyticsBridge.logEconomy(plr, false, before - after, after, "Gameplay", "skin_" .. (argRaw :: string))
			end
			HeistRoundService.refreshPlayerCosmetics(plr)
		end
	elseif act == "daily" then
		local ok, rew, unlockedSkin = DataProfileService.claimDaily(plr)
		if ok then
			AnalyticsBridge.logEconomy(plr, true, rew, DataProfileService.get(plr).coins, "TimedReward", "daily_login")
			if unlockedSkin then
				HeistRoundService.notifyPlayerKey(plr, "toast_daily_day7_skin", { amount = rew } :: Vars)
			else
				HeistRoundService.notifyPlayerKey(plr, "toast_daily_ok", { amount = rew } :: Vars)
			end
			HeistRoundService.refreshPlayerCosmetics(plr)
		else
			HeistRoundService.notifyPlayerKey(plr, "toast_daily_claimed", nil)
		end
	elseif act == "quest" then
		local ok, rew = DataProfileService.claimQuest(plr)
		if ok then
			AnalyticsBridge.logEconomy(plr, true, rew, DataProfileService.get(plr).coins, "Gameplay", "daily_quest")
			HeistRoundService.notifyPlayerKey(plr, "toast_quest_ok", { amount = rew } :: Vars)
			HeistRoundService.syncPlayer(plr)
		else
			HeistRoundService.notifyPlayerKey(plr, "toast_quest_incomplete", nil)
		end
	elseif act == "code" and SecurityGuard.isSafeShortString(argRaw, 24) then
		local ok, rew = DataProfileService.redeemCode(plr, argRaw :: string)
		if ok then
			AnalyticsBridge.logEconomy(plr, true, rew, DataProfileService.get(plr).coins, "PromoCode", "giftcode")
			HeistRoundService.notifyPlayerKey(plr, "toast_code_ok", { amount = rew } :: Vars)
			HeistRoundService.syncPlayer(plr)
		else
			HeistRoundService.notifyPlayerKey(plr, "toast_code_invalid", nil)
		end
	end
end)

monR.OnServerEvent:Connect(function(plr: Player, kindRaw: unknown, keyRaw: unknown)
	if not DataProfileService.isReady(plr) or not SecurityGuard.checkRateLimit(plr, "mon", 0.5, 3) then
		return
	end
	if SecurityGuard.isSafeShortString(kindRaw, 16) and SecurityGuard.isSafeShortString(keyRaw, 32) then
		MonetizationService.handleRequest(plr, kindRaw :: string, keyRaw :: string)
	end
end)

langR.OnServerEvent:Connect(function(plr: Player, langRaw: unknown)
	if not DataProfileService.isReady(plr) or not SecurityGuard.checkRateLimit(plr, "lang", 0.3, 4) then
		return
	end
	if langRaw == "en" or langRaw == "vi" then
		HeistRoundService.setLanguage(plr, langRaw :: "en" | "vi")
	end
end)

gfxR.OnServerEvent:Connect(function(plr: Player, levelRaw: unknown)
	if not DataProfileService.isReady(plr) or not SecurityGuard.checkRateLimit(plr, "graphics", 0.25, 4) then
		return
	end
	if typeof(levelRaw) ~= "number" then
		return
	end
	local level = levelRaw :: number
	if level ~= 1 and level ~= 2 and level ~= 3 then
		return
	end
	if DataProfileService.setGraphicsQuality(plr, level) ~= nil then
		HeistRoundService.syncPlayer(plr)
	end
end)

voteR.OnServerEvent:Connect(function(plr: Player, mapIdRaw: unknown)
	if not DataProfileService.isReady(plr) or not SecurityGuard.checkRateLimit(plr, "vote", 0.3, 4) then
		return
	end
	if SecurityGuard.isSafeShortString(mapIdRaw, 32) then
		HeistRoundService.handleVoteMap(plr, mapIdRaw :: string)
	end
end)

tutR.OnServerEvent:Connect(function(plr: Player, actRaw: unknown)
	if not DataProfileService.isReady(plr) or not SecurityGuard.checkRateLimit(plr, "tut", 0.4, 3) then
		return
	end
	if actRaw == "skip" then
		HeistRoundService.handleTutorialAction(plr, "skip")
	end
end)

RunService.Heartbeat:Connect(function(dt: number)
	HeistRoundService.heartbeat(dt)
	DataProfileService.heartbeat(dt)
end)

game:BindToClose(function()
	LeaderboardService.flushScores()
	DataProfileService.saveAllActive()
end)
