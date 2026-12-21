--!strict
-- src/server/AnalyticsBridge.luau
-- Cầu nối AnalyticsService bọc pcall an toàn trong Studio/offline (Onboarding Funnel, Economy & Custom Events)

local AnalyticsService = game:GetService("AnalyticsService")

local AnalyticsBridge = {}

function AnalyticsBridge.logOnboardingStep(plr: Player, stepNum: number, stepName: string)
	pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(plr, stepNum, stepName)
	end)
end

function AnalyticsBridge.logEconomy(
	plr: Player,
	isSource: boolean,
	amount: number,
	balanceAfter: number,
	txType: string,
	itemSku: string
)
	if amount <= 0 then
		return
	end
	local flow = if isSource then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink
	pcall(function()
		AnalyticsService:LogEconomyEvent(
			plr,
			flow,
			"Coins",
			math.floor(amount),
			math.floor(balanceAfter),
			txType,
			itemSku
		)
	end)
end

function AnalyticsBridge.logCustom(plr: Player, eventName: string, value: number?)
	pcall(function()
		AnalyticsService:LogCustomEvent(plr, eventName, value or 1)
	end)
end

return AnalyticsBridge
