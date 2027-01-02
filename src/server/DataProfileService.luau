--!strict
-- Lưu trữ hồ sơ người chơi với session lock, retry và kiểm tra biên lai giao dịch

type Vars = { [string]: string | number }

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ReceiptCommitPolicy = require(script.Parent:WaitForChild("ReceiptCommitPolicy"))

export type SessionLock = {
	jobId: string,
	lockedAt: number,
}

export type StoredProfile = {
	schemaVersion: number,
	sessionLock: SessionLock?,
	coins: number,
	heistWins: number,
	guardWins: number,
	guardCaptures: number,
	streak: number,
	lastDailyDay: number,
	dailyQuestDay: number,
	dailyQuestType: string,
	dailyQuestProgress: number,
	dailyQuestClaimed: boolean,
	tutorialCompleted: boolean,
	upgrades: { [string]: number },
	ownedSkins: { [string]: boolean },
	equippedSkin: string,
	achievements: { [string]: boolean },
	statFlips: number,
	statHacks: number,
	statRescues: number,
	statStorms: number,
	redeemedCodes: { [string]: boolean },
	processedReceipts: { string },
	stormCredits: number,
	graphicsQuality: number,
}

export type QuestSpec = {
	id: string,
	goal: number,
	reward: number,
	labelKey: string,
}

local DataProfileService = {}
local isStudio = game:GetService("RunService"):IsStudio()
local DS_NAME = if isStudio then "GravityFlipHeist_STUDIO_v1" else "GravityFlipHeist_LIVE_v1"
local SCHEMA_VERSION = 2
local SESSION_LOCK_TTL_SEC = 300
local MAX_RECEIPTS_FIFO = 80
local AUTOSAVE_INTERVAL_SEC = 90
local CURRENT_JOB_ID = if #game.JobId > 0 then game.JobId else game:GetService("HttpService"):GenerateGUID(false)

local profiles: { [number]: StoredProfile } = {}
local dirty: { [number]: boolean } = {}
local lockOwned: { [number]: boolean } = {}
local writing: { [number]: boolean } = {}
local closing: { [number]: boolean } = {}
local activeSaves = 0
local store: DataStore? = nil
local autosaveAccum = 0.0

local function utcDay(): number
	return math.floor(os.time() / 86400)
end

local function questSpecByDay(day: number): QuestSpec
	local pool = GameConfig.DAILY_QUEST_POOL
	local idx = (day % #pool) + 1
	return pool[idx]
end

local function questSpecById(questId: string): QuestSpec
	for _, spec in ipairs(GameConfig.DAILY_QUEST_POOL) do
		if spec.id == questId then
			return spec
		end
	end
	return GameConfig.DAILY_QUEST_POOL[1]
end

local function defaultProf(): StoredProfile
	local today = utcDay()
	return {
		schemaVersion = SCHEMA_VERSION,
		sessionLock = nil,
		coins = GameConfig.STARTING_COINS,
		heistWins = 0,
		guardWins = 0,
		guardCaptures = 0,
		streak = 0,
		lastDailyDay = 0,
		dailyQuestDay = today,
		dailyQuestType = questSpecByDay(today).id,
		dailyQuestProgress = 0,
		dailyQuestClaimed = false,
		tutorialCompleted = false,
		upgrades = { fast_charge = 0, silent_boots = 0, hack_chip = 0, laser_vest = 0 },
		ownedSkins = { classic_purple = true },
		equippedSkin = "classic_purple",
		achievements = {},
		statFlips = 0,
		statHacks = 0,
		statRescues = 0,
		statStorms = 0,
		redeemedCodes = {},
		processedReceipts = {},
		stormCredits = 0,
		graphicsQuality = 2,
	}
end

local function migrateRawProfile(raw: unknown): StoredProfile
	local p = defaultProf()
	if type(raw) ~= "table" then
		return p
	end
	local tbl = raw :: { [string]: unknown }
	if type(tbl.stormCredits) == "number" then
		p.stormCredits = math.max(0, math.floor(tbl.stormCredits :: number))
	end
	if type(tbl.coins) == "number" then
		p.coins = math.max(0, math.floor(tbl.coins :: number))
	end
	if type(tbl.heistWins) == "number" then
		p.heistWins = math.max(0, math.floor(tbl.heistWins :: number))
	end
	if type(tbl.guardWins) == "number" then
		p.guardWins = math.max(0, math.floor(tbl.guardWins :: number))
	end
	if type(tbl.guardCaptures) == "number" then
		p.guardCaptures = math.max(0, math.floor(tbl.guardCaptures :: number))
	end
	if type(tbl.upgrades) == "table" then
		for uKey, uVal in pairs(tbl.upgrades :: { [string]: unknown }) do
			if type(uVal) == "number" then
				p.upgrades[uKey] = math.clamp(math.floor(uVal :: number), 0, 5)
			end
		end
	end
	if type(tbl.streak) == "number" then
		p.streak = math.max(0, math.floor(tbl.streak :: number))
	end
	if type(tbl.lastDailyDay) == "number" then
		p.lastDailyDay = math.floor(tbl.lastDailyDay :: number)
	end
	if type(tbl.dailyQuestDay) == "number" then
		p.dailyQuestDay = math.floor(tbl.dailyQuestDay :: number)
	end
	if type(tbl.dailyQuestType) == "string" then
		p.dailyQuestType = tbl.dailyQuestType :: string
	end
	if type(tbl.dailyQuestProgress) == "number" then
		p.dailyQuestProgress = math.max(0, math.floor(tbl.dailyQuestProgress :: number))
	end
	if type(tbl.dailyQuestClaimed) == "boolean" then
		p.dailyQuestClaimed = tbl.dailyQuestClaimed :: boolean
	end
	if type(tbl.tutorialCompleted) == "boolean" then
		p.tutorialCompleted = tbl.tutorialCompleted :: boolean
	end
	if type(tbl.ownedSkins) == "table" then
		for sKey, sVal in pairs(tbl.ownedSkins :: { [string]: unknown }) do
			if sVal == true then
				p.ownedSkins[sKey] = true
			end
		end
	end
	p.ownedSkins.classic_purple = true
	if type(tbl.equippedSkin) == "string" and p.ownedSkins[tbl.equippedSkin :: string] then
		p.equippedSkin = tbl.equippedSkin :: string
	end
	if type(tbl.achievements) == "table" then
		for aKey, aVal in pairs(tbl.achievements :: { [string]: unknown }) do
			if aVal == true then
				p.achievements[aKey] = true
			end
		end
	end
	if type(tbl.statFlips) == "number" then
		p.statFlips = math.max(0, math.floor(tbl.statFlips :: number))
	end
	if type(tbl.statHacks) == "number" then
		p.statHacks = math.max(0, math.floor(tbl.statHacks :: number))
	end
	if type(tbl.statRescues) == "number" then
		p.statRescues = math.max(0, math.floor(tbl.statRescues :: number))
	end
	if type(tbl.statStorms) == "number" then
		p.statStorms = math.max(0, math.floor(tbl.statStorms :: number))
	end
	if type(tbl.redeemedCodes) == "table" then
		for cKey, cFlag in pairs(tbl.redeemedCodes :: { [string]: unknown }) do
			if cFlag == true then
				p.redeemedCodes[cKey] = true
			end
		end
	end
	if type(tbl.processedReceipts) == "table" then
		for _, rid in ipairs(tbl.processedReceipts :: { unknown }) do
			if type(rid) == "string" then
				table.insert(p.processedReceipts, rid :: string)
			end
		end
		while #p.processedReceipts > MAX_RECEIPTS_FIFO do
			table.remove(p.processedReceipts, 1)
		end
	end
	if type(tbl.graphicsQuality) == "number" then
		local q = tbl.graphicsQuality :: number
		if q == q and math.abs(q) ~= math.huge then
			p.graphicsQuality = math.clamp(math.floor(q), 1, 3)
		end
	end
	p.schemaVersion = SCHEMA_VERSION
	return p
end

local function retryAsync(fn: () -> unknown, maxAttempts: number): (boolean, unknown)
	local lastErr: unknown = nil
	for attempt = 1, maxAttempts do
		local ok, res = pcall(fn)
		if ok then
			return true, res
		end
		lastErr = res
		if attempt < maxAttempts then
			task.wait(math.min(4, 2 ^ (attempt - 1)))
		end
	end
	return false, lastErr
end

local function syncStats(plr: Player, p: StoredProfile)
	local ls = plr:FindFirstChild("leaderstats")
	if not ls then
		local f = Instance.new("Folder")
		f.Name = "leaderstats"
		f.Parent = plr
		ls = f
	end
	assert(ls, "Missing leaderstats folder")
	local cObj = ls:FindFirstChild("Coins")
	if not cObj then
		local iv = Instance.new("IntValue")
		iv.Name = "Coins"
		iv.Parent = ls
		cObj = iv
	end
	local wObj = ls:FindFirstChild("Wins")
	if not wObj then
		local iv = Instance.new("IntValue")
		iv.Name = "Wins"
		iv.Parent = ls
		wObj = iv
	end
	local cIv = cObj :: IntValue
	cIv.Value = math.floor(p.coins)
	local wIv = wObj :: IntValue
	wIv.Value = math.floor(p.heistWins + p.guardWins)
end

local function ensureDailyQuestCurrent(p: StoredProfile)
	local today = utcDay()
	if p.dailyQuestDay ~= today then
		p.dailyQuestDay = today
		p.dailyQuestType = questSpecByDay(today).id
		p.dailyQuestProgress = 0
		p.dailyQuestClaimed = false
	end
end

function DataProfileService.init()
	local ok, ds = pcall(function()
		return DataStoreService:GetDataStore(DS_NAME)
	end)
	if ok then
		store = ds :: DataStore
	end
end

function DataProfileService.loadPlayer(plr: Player): StoredProfile?
	local loaded = defaultProf()
	local acquiredLock = false
	if store then
		local ds = store :: DataStore
		local key = "u_" .. tostring(plr.UserId)
		local ok, res = retryAsync(function()
			local acquired: StoredProfile? = nil
			ds:UpdateAsync(key, function(oldRaw: unknown)
				acquired = nil
				local nowSec = os.time()
				if type(oldRaw) == "table" then
					local oldTbl = oldRaw :: { [string]: unknown }
					local oldLock = oldTbl.sessionLock
					if type(oldLock) == "table" then
						local lockTbl = oldLock :: { jobId: unknown, lockedAt: unknown }
						local lockJob = if type(lockTbl.jobId) == "string" then lockTbl.jobId :: string else ""
						local lockedAt = if type(lockTbl.lockedAt) == "number" then lockTbl.lockedAt :: number else 0
						if lockJob ~= "" and lockJob ~= CURRENT_JOB_ID and (nowSec - lockedAt) < SESSION_LOCK_TTL_SEC then
							-- Server khác đang giữ phiên: không ghi đè để tránh dupe
							return nil
						end
					end
				end
				local mig = migrateRawProfile(oldRaw)
				mig.sessionLock = { jobId = CURRENT_JOB_ID, lockedAt = nowSec }
				acquired = mig
				return mig
			end)
			if acquired == nil then
				error("SESSION_LOCK_BUSY")
			end
			return acquired
		end, 3)
		if ok and type(res) == "table" then
			loaded = res :: StoredProfile
			acquiredLock = true
		end
	end
	-- Offline Studio sessions are explicitly temporary. Never start a live session without a lock.
	if not acquiredLock and not isStudio then
		return nil
	end
	if plr.Parent == nil then
		if acquiredLock and store then
			local dsRef = store :: DataStore
			local releaseKey = "u_" .. tostring(plr.UserId)
			activeSaves += 1
			task.spawn(function()
				pcall(function()
					dsRef:UpdateAsync(releaseKey, function(oldRaw: unknown)
						if type(oldRaw) ~= "table" then
							return nil
						end
						local oldTbl = oldRaw :: { [string]: unknown }
						local oldLock = oldTbl.sessionLock
						if type(oldLock) == "table" and (oldLock :: { jobId: unknown }).jobId == CURRENT_JOB_ID then
							local nextTbl = table.clone(oldTbl)
							nextTbl.sessionLock = nil
							return nextTbl
						end
						return nil
					end)
				end)
				activeSaves = math.max(0, activeSaves - 1)
			end)
		end
		return nil
	end
	ensureDailyQuestCurrent(loaded)
	profiles[plr.UserId] = loaded
	dirty[plr.UserId] = false
	lockOwned[plr.UserId] = acquiredLock
	syncStats(plr, loaded)
	return loaded
end

function DataProfileService.isReady(plr: Player): boolean
	local uid = plr.UserId
	return profiles[uid] ~= nil and not closing[uid] and (lockOwned[uid] == true or isStudio)
end

function DataProfileService.canPersist(plr: Player): boolean
	return DataProfileService.isReady(plr) and store ~= nil and lockOwned[plr.UserId] == true
end

function DataProfileService.get(plr: Player): StoredProfile
	local existing = profiles[plr.UserId]
	if existing then
		ensureDailyQuestCurrent(existing)
		return existing
	end
	error("Player profile is not ready")
end

function DataProfileService.getDailyQuestSpec(plr: Player): QuestSpec
	local p = DataProfileService.get(plr)
	return questSpecById(p.dailyQuestType)
end

function DataProfileService.isDailyClaimedToday(plr: Player): boolean
	return DataProfileService.get(plr).lastDailyDay == utcDay()
end

function DataProfileService.addCoins(plr: Player, amount: number, doublePass: boolean)
	local p = DataProfileService.get(plr)
	local gain = math.floor(amount)
	if gain > 0 and doublePass then
		gain = math.floor(gain * 2)
	end
	p.coins = math.max(0, p.coins + gain)
	dirty[plr.UserId] = true
	syncStats(plr, p)
end

function DataProfileService.incrementStat(plr: Player, statName: "flips" | "hacks" | "rescues" | "storms", delta: number)
	local p = DataProfileService.get(plr)
	local add = math.max(0, math.floor(delta))
	if statName == "flips" then
		p.statFlips += add
	elseif statName == "hacks" then
		p.statHacks += add
	elseif statName == "rescues" then
		p.statRescues += add
	elseif statName == "storms" then
		p.statStorms += add
	end
	dirty[plr.UserId] = true
end

function DataProfileService.advanceDailyQuest(plr: Player, questId: string, delta: number)
	local p = DataProfileService.get(plr)
	if p.dailyQuestClaimed or p.dailyQuestType ~= questId then
		return
	end
	local spec = questSpecById(p.dailyQuestType)
	p.dailyQuestProgress = math.min(spec.goal, p.dailyQuestProgress + math.max(1, math.floor(delta)))
	dirty[plr.UserId] = true
end

function DataProfileService.recordCapture(plr: Player)
	local p = DataProfileService.get(plr)
	p.guardCaptures += 1
	DataProfileService.advanceDailyQuest(plr, "win_or_capture", 1)
	dirty[plr.UserId] = true
end

function DataProfileService.recordWin(plr: Player, isGuard: boolean)
	local p = DataProfileService.get(plr)
	if isGuard then
		p.guardWins += 1
	else
		p.heistWins += 1
	end
	DataProfileService.advanceDailyQuest(plr, "win_or_capture", 1)
	dirty[plr.UserId] = true
	syncStats(plr, p)
end

function DataProfileService.buyUpgrade(plr: Player, upgId: string, lang: "en" | "vi"): (boolean, string, { [string]: string | number }?)
	local p = DataProfileService.get(plr)
	local specFound: { id: string, nameEn: string, nameVi: string, baseCost: number, stepCost: number, maxLevel: number }? = nil
	for _, spec in ipairs(GameConfig.F2P_UPGRADES) do
		if spec.id == upgId then
			specFound = spec
			break
		end
	end
	if not specFound then
		return false, "toast_upg_invalid", nil
	end
	local lvl = p.upgrades[upgId] or 0
	if lvl >= specFound.maxLevel then
		return false, "toast_upg_max", nil
	end
	local cost = specFound.baseCost + lvl * specFound.stepCost
	if p.coins < cost then
		return false, "toast_upg_no_coins", nil
	end
	p.coins -= cost
	p.upgrades[upgId] = lvl + 1
	dirty[plr.UserId] = true
	syncStats(plr, p)
	local displayName = if lang == "vi" then specFound.nameVi else specFound.nameEn
	return true, "toast_upg_ok", { name = displayName, level = lvl + 1 } :: Vars
end

function DataProfileService.buyOrEquipSkin(plr: Player, skinId: string, ownsNeonPass: boolean, lang: "en" | "vi"): (boolean, string, { [string]: string | number }?)
	local p = DataProfileService.get(plr)
	local specFound: { id: string, nameEn: string, nameVi: string, cost: number, passKey: string }? = nil
	for _, spec in ipairs(GameConfig.GUN_SKINS) do
		if spec.id == skinId then
			specFound = spec
			break
		end
	end
	if not specFound then
		return false, "toast_skin_invalid", nil
	end
	local label = if lang == "vi" then specFound.nameVi else specFound.nameEn
	if specFound.passKey ~= "" and ownsNeonPass then
		p.ownedSkins[skinId] = true
	end
	if p.ownedSkins[skinId] then
		p.equippedSkin = skinId
		dirty[plr.UserId] = true
		return true, "toast_skin_equipped", { name = label } :: Vars
	end
	if specFound.passKey ~= "" then
		return false, "toast_skin_need_pass", nil
	end
	if p.coins < specFound.cost then
		return false, "toast_upg_no_coins", nil
	end
	p.coins -= specFound.cost
	p.ownedSkins[skinId] = true
	p.equippedSkin = skinId
	dirty[plr.UserId] = true
	syncStats(plr, p)
	return true, "toast_skin_bought", { name = label } :: Vars
end

function DataProfileService.claimDaily(plr: Player): (boolean, number, boolean)
	local p = DataProfileService.get(plr)
	local today = utcDay()
	if p.lastDailyDay == today then
		return false, 0, false
	end
	p.streak = if p.lastDailyDay == today - 1 then ((p.streak % #GameConfig.DAILY_REWARDS) + 1) else 1
	p.lastDailyDay = today
	local rew = GameConfig.DAILY_REWARDS[p.streak] or 100
	local unlockedSkin = false
	if p.streak == #GameConfig.DAILY_REWARDS then
		if not p.ownedSkins.cyber_cyan then
			p.ownedSkins.cyber_cyan = true
			unlockedSkin = true
		else
			rew += GameConfig.DAILY_DAY7_FALLBACK_BONUS
		end
	end
	DataProfileService.addCoins(plr, rew, false)
	return true, rew, unlockedSkin
end

function DataProfileService.claimQuest(plr: Player): (boolean, number)
	local p = DataProfileService.get(plr)
	local spec = questSpecById(p.dailyQuestType)
	if p.dailyQuestClaimed or p.dailyQuestProgress < spec.goal then
		return false, 0
	end
	p.dailyQuestClaimed = true
	DataProfileService.addCoins(plr, spec.reward, false)
	return true, spec.reward
end

function DataProfileService.redeemCode(plr: Player, rawCode: string): (boolean, number)
	local code = string.upper((string.gsub(rawCode, "%s+", "")))
	local rew = GameConfig.GIFTCODES[code]
	if not rew then
		return false, 0
	end
	local p = DataProfileService.get(plr)
	if p.redeemedCodes[code] then
		return false, 0
	end
	p.redeemedCodes[code] = true
	DataProfileService.addCoins(plr, rew, false)
	return true, rew
end

function DataProfileService.completeTutorial(plr: Player, rewardCoins: number): boolean
	local p = DataProfileService.get(plr)
	if p.tutorialCompleted then
		return false
	end
	p.tutorialCompleted = true
	dirty[plr.UserId] = true
	if rewardCoins > 0 then
		DataProfileService.addCoins(plr, rewardCoins, false)
	end
	return true
end

function DataProfileService.setGraphicsQuality(plr: Player, level: number): number?
	if level ~= 1 and level ~= 2 and level ~= 3 then
		return nil
	end
	local p = DataProfileService.get(plr)
	if p.graphicsQuality ~= level then
		p.graphicsQuality = level
		dirty[plr.UserId] = true
	end
	return p.graphicsQuality
end

function DataProfileService.hasProcessedReceipt(plr: Player, purchaseId: string): boolean
	local p = DataProfileService.get(plr)
	for _, rid in ipairs(p.processedReceipts) do
		if rid == purchaseId then
			return true
		end
	end
	return false
end

local function snapshot(profile: StoredProfile): StoredProfile
	local copy = table.clone(profile)
	copy.upgrades = table.clone(profile.upgrades)
	copy.ownedSkins = table.clone(profile.ownedSkins)
	copy.achievements = table.clone(profile.achievements)
	copy.redeemedCodes = table.clone(profile.redeemedCodes)
	copy.processedReceipts = table.clone(profile.processedReceipts)
	return copy
end

-- Only the session that acquired this exact lock may write. Serialize saves and purchases.
-- Returns (savedOk, lockStolen): only suspend/kick when another server truly stole the lock,
-- never clear lockOwned on transient network errors (otherwise the player gets locked out for 5 minutes).
local function persist(userId: number, snap: StoredProfile, releaseLock: boolean): (boolean, boolean)
	local ds = store
	if not ds or not lockOwned[userId] or writing[userId] then
		return false, false
	end
	writing[userId] = true
	activeSaves += 1
	snap.sessionLock = if releaseLock then nil else { jobId = CURRENT_JOB_ID, lockedAt = os.time() }
	local lockStolen = false
	local ok, result = retryAsync(function()
		lockStolen = false
		return ds:UpdateAsync("u_" .. tostring(userId), function(raw: unknown)
			if not ReceiptCommitPolicy.verifyLockOwnership(raw, CURRENT_JOB_ID) then
				lockStolen = true
				return nil
			end
			return snap
		end)
	end, 3)
	activeSaves = math.max(0, activeSaves - 1)
	writing[userId] = nil
	if not ok or result == nil then
		-- An ambiguous receipt write must never be overwritten by an older snapshot.
		return false, lockStolen
	end
	if releaseLock then
		lockOwned[userId] = nil
	end
	return true, false
end

local function suspend(userId: number)
	lockOwned[userId] = nil
	closing[userId] = true
	local plr = Players:GetPlayerByUserId(userId)
	if plr then
		plr:Kick("Không thể lưu tiến độ. Vui lòng vào lại. / Save unavailable. Please rejoin.")
	end
end

function DataProfileService.savePlayer(userId: number, releaseLock: boolean?): boolean
	local profile = profiles[userId]
	if not profile or not lockOwned[userId] then
		return false
	end
	if releaseLock then
		closing[userId] = true
		local releaseDeadline = os.clock() + ReceiptCommitPolicy.SAVE_RELEASE_WAIT_TIMEOUT_SEC
		while writing[userId] and os.clock() < releaseDeadline do
			task.wait(0.05)
		end
		if writing[userId] then
			return false
		end
	elseif writing[userId] or closing[userId] then
		return false
	end
	-- Refresh the lock even if this player has been idle for the entire interval.
	dirty[userId] = false
	local saved, lockStolen = persist(userId, snapshot(profile), releaseLock == true)
	if not saved then
		dirty[userId] = true
		if lockStolen and not releaseLock then
			suspend(userId)
		end
	end
	return saved
end

function DataProfileService.commitReceipt(plr: Player, purchaseId: string, coins: number, stormCredits: number): (boolean, boolean)
	local uid = plr.UserId
	local waitDeadline = os.clock() + ReceiptCommitPolicy.RECEIPT_WAIT_WRITING_TIMEOUT_SEC
	while writing[uid] and os.clock() < waitDeadline do
		task.wait(0.05)
	end
	if not DataProfileService.canPersist(plr) or writing[uid] then
		return false, false
	end
	if DataProfileService.hasProcessedReceipt(plr, purchaseId) then
		return true, true
	end
	local profile = DataProfileService.get(plr)
	local snap = snapshot(profile)
	snap.coins += coins
	snap.stormCredits += stormCredits
	ReceiptCommitPolicy.appendReceiptFifo(snap.processedReceipts, purchaseId, MAX_RECEIPTS_FIFO)
	local saved, lockStolen = persist(uid, snap, false)
	if not saved then
		if lockStolen then
			suspend(uid)
		end
		return false, false
	end
	-- Preserve any gameplay rewards earned while UpdateAsync yielded.
	profile.coins += coins
	profile.stormCredits += stormCredits
	profile.processedReceipts = snap.processedReceipts
	syncStats(plr, profile)
	return true, false
end

function DataProfileService.commitReceiptOnly(plr: Player, purchaseId: string): (boolean, boolean)
	return DataProfileService.commitReceipt(plr, purchaseId, 0, 1)
end

function DataProfileService.grantStormCredit(plr: Player)
	local profile = profiles[plr.UserId]
	if not profile then
		return
	end
	profile.stormCredits += 1
	dirty[plr.UserId] = true
end

function DataProfileService.consumeStormCredit(plr: Player): boolean
	local profile = DataProfileService.get(plr)
	if profile.stormCredits <= 0 or writing[plr.UserId] or not DataProfileService.isReady(plr) then
		return false
	end
	profile.stormCredits -= 1
	dirty[plr.UserId] = true
	return true
end

function DataProfileService.heartbeat(dt: number)
	autosaveAccum += dt
	if autosaveAccum < AUTOSAVE_INTERVAL_SEC then
		return
	end
	autosaveAccum = 0
	for _, plr in ipairs(Players:GetPlayers()) do
		local uid = plr.UserId
		if lockOwned[uid] and not writing[uid] and not closing[uid] then
			task.spawn(function()
				DataProfileService.savePlayer(uid, false)
			end)
		end
	end
end

function DataProfileService.cleanupPlayer(userId: number)
	if lockOwned[userId] and not DataProfileService.savePlayer(userId, true) then
		warn("[GFH] Final save failed", userId)
	end
	closing[userId] = nil
	profiles[userId] = nil
	dirty[userId] = nil
	lockOwned[userId] = nil
end

function DataProfileService.saveAllActive()
	local targetIds: { number } = {}
	local seenIds: { [number]: boolean } = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		local uid = plr.UserId
		if lockOwned[uid] then
			seenIds[uid] = true
			table.insert(targetIds, uid)
		end
	end
	for uid in pairs(profiles) do
		if not seenIds[uid] and lockOwned[uid] then
			seenIds[uid] = true
			table.insert(targetIds, uid)
		end
	end
	local remaining = #targetIds
	for _, uid in ipairs(targetIds) do
		task.spawn(function()
			DataProfileService.savePlayer(uid, true)
			remaining -= 1
		end)
	end
	local deadline = os.clock() + 20
	while (remaining > 0 or activeSaves > 0) and os.clock() < deadline do
		task.wait(0.1)
	end
end

return DataProfileService
