--!strict
-- Cấu hình GamePass và DevProduct

local RunService = game:GetService("RunService")

type PassSpec = { key: string, assetId: number, nameEn: string, nameVi: string, priceRobux: number }
type ProductSpec = { key: string, assetId: number, nameEn: string, nameVi: string, coins: number, priceRobux: number }
local MonetizationConfig = {
	DEV_FREE_TEST_IN_STUDIO = false,
	SALES_ENABLED = false,
	GAMEPASSES = {
		vip_heister = { key = "vip_heister", assetId = 0, nameEn = "VIP Phantom Thief", nameVi = "VIP Siêu Trộm Bóng Đêm", priceRobux = 149 },
		double_coins = { key = "double_coins", assetId = 0, nameEn = "2x Heist Coins", nameVi = "x2 Xu Phi Vụ", priceRobux = 199 },
		neon_flipgun = { key = "neon_flipgun", assetId = 0, nameEn = "Neon Gravity Gun", nameVi = "Súng Trọng Lực Neon", priceRobux = 99 },
	} :: { [string]: PassSpec },
	DEV_PRODUCTS = {
		coins_s = { key = "coins_s", assetId = 0, nameEn = "+600 Coins", nameVi = "+600 Xu", coins = 600, priceRobux = 49 },
		coins_l = { key = "coins_l", assetId = 0, nameEn = "+2,400 Coins", nameVi = "+2.400 Xu", coins = 2400, priceRobux = 149 },
		trigger_storm = { key = "trigger_storm", assetId = 0, nameEn = "Gravity Storm Now", nameVi = "Bão Trọng Lực Ngay", coins = 0, priceRobux = 39 },
	} :: { [string]: ProductSpec },
}

function MonetizationConfig.canUseStudioFreeTest(): boolean
	return MonetizationConfig.DEV_FREE_TEST_IN_STUDIO and RunService:IsStudio()
end

function MonetizationConfig.getUnconfiguredKeys(): { string }
	local missing: { string } = {}
	for k, spec in pairs(MonetizationConfig.GAMEPASSES) do
		if spec.assetId <= 0 then
			table.insert(missing, "gamepass:" .. k)
		end
	end
	for k, prod in pairs(MonetizationConfig.DEV_PRODUCTS) do
		if prod.assetId <= 0 then
			table.insert(missing, "product:" .. k)
		end
	end
	table.sort(missing)
	return missing
end

function MonetizationConfig.isLiveReady(): boolean
	return (#MonetizationConfig.getUnconfiguredKeys() == 0) and (not MonetizationConfig.DEV_FREE_TEST_IN_STUDIO)
end

return MonetizationConfig
