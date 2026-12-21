--!strict
-- src/shared/GameConfig.luau
-- Bảng cân bằng kinh tế (Audit Pha 4.3):
-- - Thu nhập TB / ván (~3 phút): ~200–360 Xu (không tính pass).
-- - Tổng chi 4 nâng cấp F2P (Lv1..Lv5): 10,600 Xu ≈ 30–35 ván (nâng Lv1 ngay sau ~1 ván).
-- - Tổng chi 3 Skin Súng mua bằng Xu: 4,600 Xu (600 + 1,400 + 2,600).
-- - Chuỗi 7 ngày: tổng 2,570 Xu + mở khóa miễn phí skin cyber_cyan ở Ngày 7 (hoặc +400 Xu nếu đã có).

local GameConfig = {
	MAP_FOLDER_NAME = "GravityHeistMap",
	INFILTRATE_SEC = 140,
	ESCAPE_SEC = 55,
	SUMMARY_SEC = 8,
	INTERMISSION_SEC = 8,
	HACKED_NEEDED = 3,

	FLIP_BASE_COOLDOWN = 2.6,
	GRAVITY_UP_MULTIPLIER = 2.15,
	GRAVITY_LAUNCH_VEL = 22,
	GRAVITY_DROP_VEL = -18,
	ALIGN_RESPONSIVENESS = 28,
	RELIC_CARRY_SPEED = 14.2,

	STORM_DURATION_SEC = 10,
	STORM_COOLDOWN_SEC = 28,
	HACK_RANGE = 16,
	GRAB_RANGE = 16,
	CAPTURE_RANGE = 13,
	EXTRACT_RANGE = 16,

	CAPTURE_FREEZE_SEC = 45,
	CAPTURE_COOLDOWN_SEC = 1.6,
	RESCUE_PROGRESS_PER_PRESS = 50,
	RESCUE_DECAY_PER_SEC = 18,
	RESCUE_IMMUNE_SEC = 2.5,

	LASER_BARRIER_HALF_EXTENT = 6.2,
	LASER_BARRIER_MAX_Y = 9.5,
	LASER_BARRIER_COOLDOWN = 1.6,
	GUARD_BASE_DETECT_RANGE = 7.8,
	GUARD_MIN_DETECT_RANGE = 4.2,
	SILENT_BOOTS_STEP_REDUCTION = 0.12,

	AI_PATROL_SPEED = 10.5,
	AI_CHASE_SPEED = 13.8,
	AI_SOUND_HUNTER_SPEED = 14.5,
	AI_WARDEN_SPEED = 14.8,
	AI_VISION_RANGE = 26,
	AI_VISION_DOT = 0.55,
	AI_CAPTURE_RANGE = 6.2,
	AI_SOUND_BASE_RANGE = 32,
	AI_THIEF_FILL_SPEED = 13.0,
	AI_THIEF_HACK_RATE = 14,

	STARTING_COINS = 320,
	WIN_REWARD = 280,
	CARRIER_WIN_BONUS = 80,
	VIP_ROUND_BONUS_MULT = 0.15,
	HACK_REWARD = 75,
	CAPTURE_REWARD = 120,
	RESCUE_REWARD = 100,
	TUTORIAL_REWARD = 100,
	LEADERBOARD_REFRESH_SEC = 75,

	F2P_UPGRADES = {
		{ id = "fast_charge", nameEn = "Fast Flip Core", nameVi = "Sạc Súng Nhanh", baseCost = 180, stepCost = 140, maxLevel = 5 },
		{ id = "silent_boots", nameEn = "Silent Boots", nameVi = "Giày Êm Chân", baseCost = 200, stepCost = 150, maxLevel = 5 },
		{ id = "hack_chip", nameEn = "Hack Chip", nameVi = "Chip Hack Tốc Độ", baseCost = 220, stepCost = 160, maxLevel = 5 },
		{ id = "laser_vest", nameEn = "Laser Vest", nameVi = "Áo Kháng Laser", baseCost = 260, stepCost = 180, maxLevel = 5 },
	},

	GUN_SKINS = {
		{ id = "classic_purple", nameEn = "Classic Violet", nameVi = "Tím Nguyên Bản", cost = 0, passKey = "" },
		{ id = "cyber_cyan", nameEn = "Cyber Cyan", nameVi = "Lam Điện Tử", cost = 600, passKey = "" },
		{ id = "solar_gold", nameEn = "Solar Gold", nameVi = "Vàng Thái Dương", cost = 1400, passKey = "" },
		{ id = "void_crimson", nameEn = "Void Crimson", nameVi = "Đỏ Hư Không", cost = 2600, passKey = "" },
		{ id = "neon_prism", nameEn = "Neon Prism", nameVi = "Lăng Kính Neon", cost = 0, passKey = "neon_flipgun" },
	},

	ACHIEVEMENTS = {
		{ id = "first_flip", labelKey = "ach_first_flip", stat = "flips", goal = 1, reward = 100, badgeId = 0 },
		{ id = "master_hacker", labelKey = "ach_master_hacker", stat = "hacks", goal = 10, reward = 250, badgeId = 0 },
		{ id = "first_escape", labelKey = "ach_first_escape", stat = "wins", goal = 1, reward = 180, badgeId = 0 },
		{ id = "hero_rescuer", labelKey = "ach_hero_rescuer", stat = "rescues", goal = 3, reward = 220, badgeId = 0 },
		{ id = "elite_warden", labelKey = "ach_elite_warden", stat = "captures", goal = 5, reward = 250, badgeId = 0 },
		{ id = "storm_survivor", labelKey = "ach_storm_survivor", stat = "storms", goal = 2, reward = 200, badgeId = 0 },
	},

	GIFTCODES = {
		GRAVITY12 = 250,
		CEILINGRUN = 300,
		HEISTGOLD = 380,
	},

	DAILY_REWARDS = { 100, 150, 220, 300, 420, 560, 1000 },
	DAILY_DAY7_FALLBACK_BONUS = 400,
	DAILY_QUEST_POOL = {
		{ id = "hack_terminals", goal = 4, reward = 300, labelKey = "quest_hack_terminals" },
		{ id = "win_or_capture", goal = 2, reward = 320, labelKey = "quest_win_or_capture" },
		{ id = "rescue_or_storm", goal = 2, reward = 340, labelKey = "quest_rescue_or_storm" },
	},
}

return GameConfig
