--!strict
-- Xử lý GamePass, DevProduct và biên lai mua hàng

type Vars = { [string]: string | number }

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared:WaitForChild("MonetizationConfig"))

local DataProfileService = require(script.Parent:WaitForChild("DataProfileService"))

export type Hooks = {
	grantCoins: (player: Player, amount: number) -> (),
	receiptGranted: (plr: Player, amount: number) -> (),
	notifyKey: (player: Player, key: string, vars: { [string]: string | number }?) -> (),
	onPassUnlocked: ((player: Player, passKey: string) -> ())?,
	onPassesPreloaded: ((player: Player, passKeys: { string }) -> ())?,
	langOf: (player: Player) -> "en" | "vi",
}

local MonetizationService = {}
local passCache: { [number]: { [string]: boolean } } = {}
local hooksRef: Hooks? = nil

local function label(h: Hooks, plr: Player, nameEn: string, nameVi: string): string
	return if h.langOf(plr) == "vi" then nameVi else nameEn
end

function MonetizationService.init(hooks: Hooks)
	hooksRef = hooks
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr: Player, passId: number, purchased: boolean)
		if not purchased or not DataProfileService.isReady(plr) then
			return
		end
		local c = passCache[plr.UserId]
		if not c then
			c = {}
			passCache[plr.UserId] = c
		end
		for passKey, spec in pairs(MonetizationConfig.GAMEPASSES) do
			if spec.assetId == passId and passId > 0 then
				c[passKey] = true
				local h = hooksRef
				if h then
					h.notifyKey(plr, "toast_mon_unlocked", { name = label(h, plr, spec.nameEn, spec.nameVi) } :: Vars)
					if h.onPassUnlocked then
						h.onPassUnlocked(plr, passKey)
					end
				end
			end
		end
	end)
	MarketplaceService.ProcessReceipt = function(info: { PlayerId: number, ProductId: number, PurchaseId: string }): Enum.ProductPurchaseDecision
		local plr = Players:GetPlayerByUserId(info.PlayerId)
		if not plr or not hooksRef or not DataProfileService.canPersist(plr) then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		if DataProfileService.hasProcessedReceipt(plr, info.PurchaseId) then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		local h = hooksRef :: Hooks
		for prodKey, prod in pairs(MonetizationConfig.DEV_PRODUCTS) do
			if prod.assetId == info.ProductId and prod.assetId > 0 then
				local savedOk, alreadyDone
				if prodKey == "trigger_storm" then
					savedOk, alreadyDone = DataProfileService.commitReceiptOnly(plr, info.PurchaseId)
				else
					savedOk, alreadyDone = DataProfileService.commitReceipt(plr, info.PurchaseId, prod.coins, 0)
				end
				if not savedOk then
					return Enum.ProductPurchaseDecision.NotProcessedYet
				end
				if not alreadyDone and plr.Parent then
					h.receiptGranted(plr, prod.coins)
					h.notifyKey(plr, "toast_mon_purchased", { name = label(h, plr, prod.nameEn, prod.nameVi) } :: Vars)
				end
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
end

function MonetizationService.preloadPlayerPasses(plr: Player)
	local cache: { [string]: boolean } = {}
	passCache[plr.UserId] = cache
	task.spawn(function()
		local ownedList: { string } = {}
		for passKey, spec in pairs(MonetizationConfig.GAMEPASSES) do
			if plr.Parent == nil or passCache[plr.UserId] ~= cache then
				return
			end
			if spec.assetId > 0 then
				local ok = false
				local owns = false
				for attempt = 1, 3 do
					local callOk, callRes = pcall(function()
						return MarketplaceService:UserOwnsGamePassAsync(plr.UserId, spec.assetId)
					end)
					if callOk then
						ok = true
						owns = callRes == true
						break
					end
					if attempt < 3 then
						task.wait(0.5 * attempt)
					end
				end
				if ok and owns == true and plr.Parent ~= nil and passCache[plr.UserId] == cache then
					cache[passKey] = true
					table.insert(ownedList, passKey)
				end
			end
		end
		if #ownedList > 0 and plr.Parent ~= nil and passCache[plr.UserId] == cache and hooksRef and hooksRef.onPassesPreloaded then
			hooksRef.onPassesPreloaded(plr, ownedList)
		end
	end)
end

function MonetizationService.hasGamepass(plr: Player, passKey: string): boolean
	local cache = passCache[plr.UserId]
	return cache ~= nil and cache[passKey] == true
end

function MonetizationService.getOwnedPasses(plr: Player): { [string]: boolean }
	local out: { [string]: boolean } = {}
	local cache = passCache[plr.UserId]
	if cache then
		for k, v in pairs(cache) do
			if v then
				out[k] = true
			end
		end
	end
	return out
end

function MonetizationService.handleRequest(plr: Player, kind: string, key: string)
	local h = hooksRef
	if not h then
		return
	end
	if not MonetizationConfig.canUseStudioFreeTest()
		and (not MonetizationConfig.SALES_ENABLED or not MonetizationConfig.isLiveReady() or not DataProfileService.canPersist(plr)) then
		h.notifyKey(plr, "toast_mon_not_configured", nil)
		return
	end
	if kind == "gamepass" then
		local spec = MonetizationConfig.GAMEPASSES[key]
		if not spec then
			return
		end
		if spec.assetId <= 0 then
			if MonetizationConfig.canUseStudioFreeTest() then
				local c = passCache[plr.UserId]
				if not c then
					c = {}
					passCache[plr.UserId] = c
				end
				c[key] = true
				h.notifyKey(plr, "toast_mon_studio_pass", { name = label(h, plr, spec.nameEn, spec.nameVi) } :: Vars)
				if h.onPassUnlocked then
					h.onPassUnlocked(plr, key)
				end
			else
				h.notifyKey(plr, "toast_mon_not_configured", nil)
			end
			return
		end
		local okPrompt, promptErr = pcall(function()
			MarketplaceService:PromptGamePassPurchase(plr, spec.assetId)
		end)
		if not okPrompt then
			warn("[MonetizationService] PromptGamePassPurchase failed:", promptErr)
		end
	elseif kind == "product" then
		local prod = MonetizationConfig.DEV_PRODUCTS[key]
		if not prod then
			return
		end
		if prod.assetId <= 0 then
			if MonetizationConfig.canUseStudioFreeTest() then
				if key == "trigger_storm" then
					DataProfileService.grantStormCredit(plr)
				else
					h.grantCoins(plr, prod.coins)
				end
				h.notifyKey(plr, "toast_mon_studio_prod", { name = label(h, plr, prod.nameEn, prod.nameVi) } :: Vars)
			else
				h.notifyKey(plr, "toast_mon_not_configured", nil)
			end
			return
		end
		local okPrompt, promptErr = pcall(function()
			MarketplaceService:PromptProductPurchase(plr, prod.assetId)
		end)
		if not okPrompt then
			warn("[MonetizationService] PromptProductPurchase failed:", promptErr)
		end
	end
end

function MonetizationService.cleanupPlayer(userId: number)
	passCache[userId] = nil
end

return MonetizationService
