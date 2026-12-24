--!strict
-- Từ điển song ngữ Anh / Việt

local Localization = {}
export type Lang = "en" | "vi"

local STRINGS: { [string]: { en: string, vi: string } } = {
	temporary_session = { en = "NOT SAVED", vi = "KHÔNG LƯU" },
	title_name = { en = "GRAVITY FLIP HEIST", vi = "PHI VỤ ĐẢO TRỌNG LỰC" },
	title_sub = { en = "Flip floor & ceiling. Hack 3 terminals. Steal the Golden Relic.", vi = "Đảo sàn & trần. Hack 3 trạm. Trộm Tượng Vàng." },
	title_loading = { en = "Loading profile...", vi = "Đang tải hồ sơ..." },
	title_ready = { en = "Profile ready!", vi = "Hồ sơ sẵn sàng!" },
	btn_play = { en = "PLAY", vi = "VÀO CHƠI" },
	title_lang_btn = { en = "LANG: EN", vi = "NGÔN NGỮ: VI" },
	btn_decoy = { en = "LURE [E]", vi = "ĐÁNH LẠC HƯỚNG [E]" },
	btn_interact = { en = "INTERACT [E]", vi = "TƯƠNG TÁC [E]" },
	wp_decoy = { en = "Lure bots", vi = "Dụ robot" },
	toast_decoy = { en = "Diversion! Hunter and Warden distracted for 5s.", vi = "Đã dụ robot săn âm và canh bãi đáp trong 5 giây!" },
	toast_capture_range = { en = "Get closer to capture.", vi = "Đến gần hơn để bắt." },
	toast_flip_first = { en = "Flip to the terminal's side.", vi = "Hãy đảo sang mặt có trạm." },
	btn_flip = { en = "FLIP [Q]", vi = "ĐẢO [Q]" },
	btn_hack = { en = "HACK [E]", vi = "HACK [E]" },
	btn_grab = { en = "GRAB RELIC [E]", vi = "LẤY TƯỢNG [E]" },
	btn_rescue = { en = "RESCUE [E]", vi = "GIẢI CỨU [E]" },
	btn_capture = { en = "CAPTURE [E]", vi = "BẮT [E]" },
	btn_storm = { en = "STORM [R]", vi = "BÃO [R]" },
	btn_storm_r = { en = "STORM [R]", vi = "BÃO [R]" },
	btn_swap = { en = "SWAP ROLE", vi = "ĐỔI PHE" },
	btn_shop = { en = "SHOP", vi = "CỬA HÀNG" },
	btn_close = { en = "CLOSE", vi = "ĐÓNG" },
	btn_redeem = { en = "REDEEM", vi = "NHẬP MÃ" },
	btn_daily = { en = "DAILY LOGIN", vi = "ĐIỂM DANH" },
	btn_quest = { en = "DAILY QUEST ({done}/{goal})", vi = "NHIỆM VỤ ({done}/{goal})" },
	btn_quest_claimed = { en = "QUEST (CLAIMED)", vi = "NHIỆM VỤ (ĐÃ NHẬN)" },
	btn_sfx_on = { en = "SFX", vi = "ÂM" },
	btn_sfx_off = { en = "MUTE", vi = "TẮT" },
	role_thief = { en = "THIEF", vi = "SIÊU TRỘM" },
	role_guard = { en = "GUARD", vi = "BẢO VỆ" },
	currency_unit = { en = "Coins", vi = "Xu" },
	grav_up = { en = "CEIL", vi = "TRẦN" },
	grav_down = { en = "FLOOR", vi = "SÀN" },
	shop_pass_prefix = { en = "PASS", vi = "GÓI" },
	badge_max = { en = "MAX", vi = "TỐI ĐA" },
	banner_infiltrate = { en = "Hack 3/4 terminals (floor & ceiling) to unlock the Golden Relic!", vi = "Hack 3/4 trạm (dưới sàn & trên trần) để mở Tượng Vàng!" },
	banner_escape = { en = "LASERS DOWN! Grab the Golden Relic & reach the Helipad!", vi = "ĐÃ TẮT LASER! Lấy Tượng Vàng chạy ra Bãi Trực Thăng!" },
	banner_relic_grabbed = { en = "{name} grabbed the Golden Relic! Reach green Helipad!", vi = "{name} đã lấy Tượng Vàng! Chạy ra bãi trực thăng xanh lá!" },
	banner_storm_active = { en = "STORM · Flip again to recover ({sec}s)", vi = "BÃO · Có thể đảo lại ngay khi hồi xong ({sec}s)" },
	banner_escaped_win = { en = "{name} ESCAPED with the Golden Relic! (+{reward} Coins)", vi = "{name} ĐÃ THOÁT THÂN CÙNG TƯỢNG VÀNG! (+{reward} Xu)" },
	banner_round_over = { en = "Round over! Next heist starting soon...", vi = "Hết giờ! Chuẩn bị ván đột nhập tiếp theo..." },
	banner_intermission = { en = "INTERMISSION · Next heist starts in {sec}s", vi = "NGHỈ GIỮA VÁN · Bắt đầu sau {sec}s" },
	banner_summary_thief = { en = "THIEVES WIN! Round summary", vi = "SIÊU TRỘM THẮNG! Tổng kết ván" },
	banner_summary_guard = { en = "GUARD WINS! Round summary", vi = "BẢO VỆ THẮNG! Tổng kết ván" },
	summary_title_thief = { en = "THIEVES VICTORY", vi = "SIÊU TRỘM CHIẾN THẮNG" },
	summary_title_guard = { en = "GUARD VICTORY", vi = "BẢO VỆ CHIẾN THẮNG" },
	summary_reason_escaped = { en = "Golden Relic extracted safely!", vi = "Tượng Vàng đã được đưa ra bãi đáp!" },
	summary_reason_all_captured = { en = "All thieves were captured!", vi = "Toàn bộ Siêu Trộm đã bị bắt giam!" },
	summary_reason_timeout = { en = "Time ran out before extraction!", vi = "Hết giờ trước khi thoát thân!" },
	summary_duration = { en = "Duration: {sec}s", vi = "Thời gian: {sec}s" },
	summary_mvp = { en = "MVP: {name} · {stat}", vi = "MVP: {name} · {stat}" },
	summary_reward = { en = "Your reward: +{coins} Coins", vi = "Thưởng ván này: +{coins} Xu" },
	summary_next_round = { en = "Intermission in {sec}s", vi = "Về sảnh chờ sau {sec}s" },
	mvp_hacks = { en = "{val} Hacks", vi = "{val} Trạm hack" },
	mvp_rescues = { en = "{val} Rescues", vi = "{val} Giải cứu" },
	mvp_captures = { en = "{val} Captures", vi = "{val} Lần bắt" },
	mvp_escape = { en = "Relic Escaped", vi = "Thoát cùng Tượng" },
	hud_captured_meter = { en = "CAPTURED · Eliminated in {sec}s", vi = "BỊ GIAM · Loại sau {sec}s" },
	hud_rescue_meter = { en = "RESCUE PROGRESS: {pct}%", vi = "TIẾN ĐỘ GIẢI CỨU: {pct}%" },
	hud_immune_tag = { en = "SHIELD IMMUNE: {sec}s", vi = "MIỄN NHIỄM BẮT: {sec}s" },
	hud_guard_chance = { en = "Guard chance: {pct}%", vi = "Tỉ lệ Bảo Vệ: {pct}%" },
	spec_label = { en = "SPECTATING: {name}", vi = "ĐANG XEM: {name}" },
	spec_prev = { en = "< PREV", vi = "< TRƯỚC" },
	spec_next = { en = "NEXT >", vi = "SAU >" },
	toast_upg_invalid = { en = "Invalid upgrade.", vi = "Nâng cấp không hợp lệ." },
	toast_upg_max = { en = "Already at MAX level!", vi = "Đã đạt cấp TỐI ĐA!" },
	toast_upg_no_coins = { en = "Not enough Coins!", vi = "Không đủ Xu!" },
	toast_upg_ok = { en = "Upgraded {name} to Lv.{level}!", vi = "Đã nâng {name} lên Lv.{level}!" },
	toast_daily_ok = { en = "Daily login: +{amount} Coins!", vi = "Điểm danh: +{amount} Xu!" },
	toast_daily_claimed = { en = "Already claimed today.", vi = "Hôm nay đã điểm danh rồi." },
	toast_quest_ok = { en = "Daily quest: +{amount} Coins!", vi = "Nhiệm vụ ngày: +{amount} Xu!" },
	toast_quest_incomplete = { en = "Daily quest incomplete.", vi = "Chưa hoàn thành nhiệm vụ ngày." },
	toast_code_ok = { en = "Code redeemed: +{amount} Coins!", vi = "Nhập mã thành công: +{amount} Xu!" },
	toast_code_invalid = { en = "Invalid or already used code.", vi = "Mã không hợp lệ hoặc đã dùng." },
	toast_captured = { en = "{name} was CAPTURED! Rescue them at the red cage!", vi = "{name} đã bị BẮT GIAM! Hãy tới lồng đỏ giải cứu!" },
	toast_eliminated = { en = "{name} was ELIMINATED from this round!", vi = "{name} đã bị LOẠI khỏi ván này!" },
	toast_rescue_progress = { en = "Rescuing... {pct}%", vi = "Đang giải cứu... {pct}%" },
	toast_immune_active = { en = "Rescue shield active for {sec}s!", vi = "Khiên miễn nhiễm bắt trong {sec}s!" },
	toast_capture_blocked_los = { en = "No line of sight to capture!", vi = "Bị khuất tầm nhìn, không thể bắt!" },
	toast_capture_immune = { en = "Target has rescue immunity!", vi = "Mục tiêu đang được miễn nhiễm!" },
	toast_spectate_join = { en = "Round in progress — spectating until next round.", vi = "Ván đang diễn ra — xem trực tiếp tới ván sau." },
	toast_hacked = { en = "{name} hacked {label}!", vi = "{name} đã hack xong {label}!" },
	toast_rescued = { en = "{name} rescued {target}!", vi = "{name} đã cứu {target}!" },
	toast_laser_patrol = { en = "{name} triggered the Patrol Laser!", vi = "{name} chạm phải Tia Laser Tuần Tra!" },
	toast_laser_barrier = { en = "{name} hit the Relic Laser Barrier!", vi = "{name} va phải Rào Laser Bảo Vệ Tượng!" },
	toast_relic_returned = { en = "{name} dropped the Golden Relic! It returned to center.", vi = "{name} làm rơi Tượng Vàng! Tượng đã về bệ trung tâm." },
	toast_cannot_swap_captured = { en = "Cannot swap role while captured!", vi = "Không thể đổi phe khi đang bị bắt giam!" },
	toast_swap_queued = { en = "Role switch to {role} queued for next round.", vi = "Đã đăng ký đổi sang {role} ở ván sau." },
	toast_storm_end = { en = "Gravity Storm ended!", vi = "Bão Trọng Lực đã kết thúc!" },
	toast_mon_unlocked = { en = "Unlocked {name}!", vi = "Đã mở khóa {name}!" },
	toast_mon_purchased = { en = "Purchase complete: {name}", vi = "Mua thành công: {name}" },
	toast_mon_studio_pass = { en = "Unlocked {name} (Studio)", vi = "Đã mở {name} (Studio)" },
	toast_mon_studio_prod = { en = "Activated {name} (Studio)", vi = "Đã kích hoạt {name} (Studio)" },
	toast_mon_not_configured = { en = "This item is not available yet.", vi = "Vật phẩm này hiện chưa mở bán." },
	toast_ai_bot_captured = { en = "{name} captured AI Bot {bot}!", vi = "{name} đã bắt Bot {bot}!" },
	toast_ai_spotted = { en = "Guard AI spotted {name}!", vi = "Robot Bảo Vệ đã phát hiện {name}!" },
	vote_title = { en = "VOTE NEXT MAP", vi = "BỎ PHIẾU BẢN ĐỒ" },
	toast_vote_cast = { en = "Voted for {map}!", vi = "Đã bình chọn {map}!" },
	toast_map_loaded = { en = "Map loaded: {map}", vi = "Đang chơi bản đồ: {map}" },
	wp_floor = { en = "FLR", vi = "SÀN" },
	wp_ceil = { en = "CEIL", vi = "TRẦN" },
	wp_relic = { en = "GOLDEN RELIC", vi = "TƯỢNG VÀNG" },
	wp_helipad = { en = "EXTRACT HERE", vi = "BÃI THOÁT THÂN" },
	wp_rescue = { en = "RESCUE!", vi = "GIẢI CỨU!" },
	wp_hacked = { en = "DONE", vi = "XONG" },
	wp_alert_hack = { en = "HACKING!", vi = "ĐANG HACK!" },
	tut_title = { en = "QUICK GUIDE (30s)", vi = "HƯỚNG DẪN NHANH (30s)" },
	tut_step_1 = { en = "Flip to ceiling [Q]", vi = "Đảo lên trần [Q]" },
	tut_step_2 = { en = "Hack a terminal / Action [E]", vi = "Hack trạm hoặc Hành động [E]" },
	tut_step_3 = { en = "Finish a hack, rescue or capture", vi = "Hoàn thành hack, cứu hoặc bắt" },
	tut_skip = { en = "SKIP", vi = "BỎ QUA" },
	tut_expand = { en = "▼", vi = "▼" },
	tut_collapse = { en = "▲", vi = "▲" },
	tut_done_count = { en = "Guide {done}/3 · {step}", vi = "HD {done}/3 · {step}" },
	toast_tutorial_done = { en = "Guide complete! +{amount} Coins!", vi = "Hoàn thành hướng dẫn! +{amount} Xu!" },
	lb_top_thieves = { en = "TOP 10 THIEVES", vi = "TOP 10 SIÊU TRỘM" },
	lb_top_guards = { en = "TOP 10 GUARDS", vi = "TOP 10 BẢO VỆ" },
	btn_settings = { en = "MENU", vi = "CÀI ĐẶT" },
	settings_title = { en = "SETTINGS", vi = "CÀI ĐẶT" },
	settings_lang = { en = "Language", vi = "Ngôn ngữ" },
	settings_bgm = { en = "BGM Volume", vi = "Âm lượng Nhạc" },
	settings_sfx = { en = "SFX Volume", vi = "Âm lượng SFX" },
	settings_reduce_motion = { en = "Reduce Motion", vi = "Giảm chuyển động" },
	settings_cam_flip = { en = "Camera Flip", vi = "Lật Camera" },
	settings_help = { en = "HOW TO PLAY", vi = "HƯỚNG DẪN" },
	opt_on = { en = "ON", vi = "BẬT" },
	opt_off = { en = "OFF", vi = "TẮT" },
	opt_cam_comfort = { en = "COMFORT", vi = "ÊM MẮT" },
	opt_cam_full = { en = "FULL 180°", vi = "LẬT 180°" },
	tab_upgrades = { en = "UPGRADES", vi = "NÂNG CẤP" },
	tab_skins = { en = "SKINS", vi = "SKIN SÚNG" },
	tab_passes = { en = "VIP / R$", vi = "VIP / R$" },
	tab_gifts = { en = "GIFTS", vi = "QUÀ & MÃ" },
	badge_owned = { en = "OWNED", vi = "ĐÃ SỞ HỮU" },
	badge_equipped = { en = "EQUIPPED", vi = "ĐANG DÙNG" },
	badge_equip = { en = "EQUIP", vi = "TRANG BỊ" },
	badge_pass_req = { en = "NEON PASS", vi = "CẦN GÓI NEON" },
	badge_done = { en = "DONE", vi = "ĐẠT" },
	ach_section = { en = "ACHIEVEMENTS", vi = "THÀNH TỰU" },
	day_short = { en = "D{n}", vi = "N{n}" },
	daily_day7_hint = { en = "Day 7 Bonus: Cyber Cyan Skin!", vi = "Mốc Ngày 7: Tặng Skin Lam Điện Tử!" },
	quest_hack_terminals = { en = "Hack {goal} terminals", vi = "Hack {goal} trạm an ninh" },
	quest_win_or_capture = { en = "Win or Capture {goal}x", vi = "Thắng hoặc Bắt {goal} lần" },
	quest_rescue_or_storm = { en = "Rescue / Survive Storm {goal}x", vi = "Cứu / Sống qua Bão {goal} lần" },
	ach_first_flip = { en = "First Ceiling Flip", vi = "Lần đầu đảo lên trần" },
	ach_master_hacker = { en = "Hack 10 Terminals", vi = "Hack 10 trạm an ninh" },
	ach_first_escape = { en = "First Relic Escape", vi = "Thoát thân cùng Tượng" },
	ach_hero_rescuer = { en = "Rescue 3 Teammates", vi = "Giải cứu 3 đồng đội" },
	ach_elite_warden = { en = "Capture 5 Thieves", vi = "Bắt giữ 5 Siêu Trộm" },
	ach_storm_survivor = { en = "Survive 2 Gravity Storms", vi = "Sống qua 2 Bão Trọng Lực" },
	toast_skin_equipped = { en = "Equipped {name}!", vi = "Đã trang bị {name}!" },
	toast_skin_bought = { en = "Purchased & equipped {name}!", vi = "Đã mua & trang bị {name}!" },
	toast_skin_need_pass = { en = "Requires Neon Gravity Gun Pass!", vi = "Cần sở hữu Gói Súng Neon!" },
	toast_skin_invalid = { en = "Invalid skin.", vi = "Skin không hợp lệ." },
	toast_daily_day7_skin = { en = "Day 7 reward: +{amount} Coins + Cyber Cyan Skin!", vi = "Quà Ngày 7: +{amount} Xu + Skin Lam Điện Tử!" },
	toast_achievement_unlocked = { en = "Achievement: {name} (+{amount} Coins)!", vi = "Thành tựu: {name} (+{amount} Xu)!" },
	toast_storm_cooldown = { en = "Gravity Storm recharging ({sec}s)!", vi = "Bão Trọng Lực đang hồi ({sec}s)!" },
	toast_storm_queued = { en = "Gravity Storm queued for round start!", vi = "Bão Trọng Lực sẽ kích hoạt ngay khi vào ván!" },
	toast_guard_left = { en = "Guard left the match! AI Security Bots are taking over.", vi = "Bảo Vệ đã rời trận! Robot An Ninh đang tiếp quản." },
	toast_ai_bot_relic = { en = "AI Bot {bot} stole the Golden Relic! Stop them!", vi = "Bot {bot} đã lấy Tượng Vàng! Chặn lại ngay!" },
	hud_carrying_relic = { en = "CARRYING RELIC · REACH HELIPAD!", vi = "ĐANG MANG TƯỢNG · RA BÃI TRỰC THĂNG!" },
	btn_swap_queued = { en = "QUEUED", vi = "ĐÃ CHỜ" },
	btn_locked = { en = "LOCKED", vi = "ĐÃ KHÓA" },
	help_body = {
		en = "FLIP [Q] switches floor and ceiling.\nTHIEF · Hack 3 stations, then tow the relic to green. Use [E] at the cage to rescue or at the last station to lure bots.\nGUARD · Capture [E]. Storm [R] flips everyone once. You can flip back during its 10s effect.",
		vi = "ĐẢO [Q] để đổi giữa sàn và trần.\nTRỘM · Hack 3 trạm, kéo tượng về bãi xanh. Dùng [E] tại lồng để cứu hoặc tại trạm cuối để dụ robot.\nBẢO VỆ · Bắt [E]. Bão [R] đảo mọi người một lần. Có thể tự đảo lại trong 10 giây hiệu ứng.",
	},
}

function Localization.detectLang(localeId: string?): Lang
	if type(localeId) == "string" and string.sub(string.lower(localeId), 1, 2) == "vi" then
		return "vi"
	end
	return "en"
end

function Localization.t(lang: Lang, key: string): string
	local entry = STRINGS[key]
	if not entry then
		return key
	end
	return if lang == "vi" then entry.vi else entry.en
end

function Localization.tf(lang: Lang, key: string, vars: { [string]: string | number }?): string
	local out = Localization.t(lang, key)
	if not vars then
		return out
	end
	for k, v in pairs(vars) do
		local token = "{" .. k .. "}"
		local valStr = tostring(v)
		out = string.gsub(out, token, function()
			return valStr
		end)
	end
	return out
end

return Localization
