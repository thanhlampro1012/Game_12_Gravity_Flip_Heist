--!strict
-- src/server/BadgeAchievementService.luau
-- Hệ thống 6 Thành tựu & BadgeService an toàn (badgeId <= 0 vẫn thưởng Xu & mở trong DataStore)

local BadgeService = game:GetService("BadgeService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Localization = require(Shared:WaitForChild("Localization"))

local AnalyticsBridge = require(script.Parent:WaitForChild("AnalyticsBridge"))
local DataProfileService = require(script.Parent:WaitForChild("DataProfileService"))

type Lang = Localization.Lang

local BadgeAchievementService = {}

local function getStatValue(prof: DataProfileService.StoredProfile, statName: string): number
	if statName == "flips" then
		return prof.statFlips
	elseif statName == "hacks" then
		return prof.statHacks
	elseif statName == "wins" then
		return prof.heistWins
	elseif statName == "rescues" then
		return prof.statRescues
	elseif statName == "captures" then
		return prof.guardCaptures
	elseif statName == "storms" then
		return prof.statStorms
	end
	return 0
end

function BadgeAchievementService.checkAndAward(
	plr: Player,
	lang: Lang,
	notifyKey: (player: Player, key: string, vars: { [string]: string | number }?) -> ()
)
	local prof = DataProfileService.get(plr)
	for _, ach in ipairs(GameConfig.ACHIEVEMENTS) do
		if not prof.achievements[ach.id] and getStatValue(prof, ach.stat) >= ach.goal then
			prof.achievements[ach.id] = true
			DataProfileService.addCoins(plr, ach.reward, false)
			AnalyticsBridge.logEconomy(plr, true, ach.reward, DataProfileService.get(plr).coins, "Gameplay", "ach_" .. ach.id)
			local achName = Localization.t(lang, ach.labelKey)
			notifyKey(plr, "toast_achievement_unlocked", { name = achName, amount = ach.reward })
			if ach.badgeId > 0 then
				local bId = ach.badgeId
				local uid = plr.UserId
				task.spawn(function()
					pcall(function()
						BadgeService:AwardBadge(uid, bId)
					end)
				end)
			end
		end
	end
end

return BadgeAchievementService
