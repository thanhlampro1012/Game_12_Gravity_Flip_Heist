--!strict
-- src/server/MonetizationService.luau
-- GamePass/DevProduct F2P với chốt chặn LIVE assetId <= 0 và lưu bền ProcessReceipt qua DataProfileService

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared:WaitForChild("MonetizationConfig"))

local DataProfileService = require(script.Parent:WaitForChild("DataProfileService"))

export type Hooks = {
	grantCoins: (player: Player, amount: number) -> (),
	triggerStorm: () -> (),
	notifyKey: (player: Player, key: string, vars: { [string]: string | number }?) -> (),
	onPassUnlocked: ((player: Player, passKey: string) -> ())?,
	onPassesPreloaded: ((player: Player, passKeys: { string }) -> ())?,
}

local MonetizationService = {}
local passCache: { [number]: { [string]: boolean } } = {}
local hooksRef: Hooks? = nil

function MonetizationService.init(hooks: Hooks)
	hooksRef = hooks
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr: Player, passId: number, purchased: boolean)
		if not purchased then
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
				if hooksRef then
					hooksRef.notifyKey(plr, "toast_mon_unlocked", { name = spec.nameEn })
					if hooksRef.onPassUnlocked then
						hooksRef.onPassUnlocked(plr, passKey)
					end
				end
			end
		end
	end)
	MarketplaceService.ProcessReceipt = function(info: { PlayerId: number, ProductId: number, PurchaseId: string }): Enum.ProductPurchaseDecision
		local plr = Players:GetPlayerByUserId(info.PlayerId)
		if not plr or not hooksRef then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		if DataProfileService.hasProcessedReceipt(plr, info.PurchaseId) then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		local h = hooksRef :: Hooks
		for prodKey, prod in pairs(MonetizationConfig.DEV_PRODUCTS) do
			if prod.assetId == info.ProductId and prod.assetId > 0 then
				if prodKey == "trigger_storm" then
					local savedOk, alreadyDone = DataProfileService.commitReceiptOnly(plr, info.PurchaseId)
					if not savedOk then
						return Enum.ProductPurchaseDecision.NotProcessedYet
					end
					if not alreadyDone then
						h.triggerStorm()
						h.notifyKey(plr, "toast_mon_purchased", { name = prod.nameEn })
					end
					return Enum.ProductPurchaseDecision.PurchaseGranted
				end
				local savedOk = DataProfileService.commitReceipt(plr, info.PurchaseId, function()
					h.grantCoins(plr, prod.coins)
				end)
				if not savedOk then
					return Enum.ProductPurchaseDecision.NotProcessedYet
				end
				h.notifyKey(plr, "toast_mon_purchased", { name = prod.nameEn })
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
			if spec.assetId > 0 then
				local ok, owns = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(plr.UserId, spec.assetId)
				end)
				if ok and owns == true and plr.Parent ~= nil then
					cache[passKey] = true
					table.insert(ownedList, passKey)
				end
			end
		end
		if #ownedList > 0 and plr.Parent ~= nil and hooksRef and hooksRef.onPassesPreloaded then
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
	if not hooksRef then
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
				hooksRef.notifyKey(plr, "toast_mon_studio_pass", { name = spec.nameEn })
				if hooksRef.onPassUnlocked then
					hooksRef.onPassUnlocked(plr, key)
				end
			else
				hooksRef.notifyKey(plr, "toast_mon_not_configured", nil)
			end
			return
		end
		MarketplaceService:PromptGamePassPurchase(plr, spec.assetId)
	elseif kind == "product" then
		local prod = MonetizationConfig.DEV_PRODUCTS[key]
		if not prod then
			return
		end
		if prod.assetId <= 0 then
			if MonetizationConfig.canUseStudioFreeTest() then
				if key == "trigger_storm" then
					hooksRef.triggerStorm()
				else
					hooksRef.grantCoins(plr, prod.coins)
				end
				hooksRef.notifyKey(plr, "toast_mon_studio_prod", { name = prod.nameEn })
			else
				hooksRef.notifyKey(plr, "toast_mon_not_configured", nil)
			end
			return
		end
		MarketplaceService:PromptProductPurchase(plr, prod.assetId)
	end
end

function MonetizationService.cleanupPlayer(userId: number)
	passCache[userId] = nil
end

return MonetizationService
