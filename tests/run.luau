--!strict
-- tests/run.luau · Unit test bố cục HUD thuần cho Game 12 (chạy: lune run run.luau)

local HudLayout = require("../src/client/HudLayout")
local SecurityCore = require("../src/server/SecurityCore")
local SecurityFuzzCore = require("../src/server/SecurityFuzzCore")
local ReceiptCommitPolicy = require("../src/server/ReceiptCommitPolicy")

local passed, failed = 0, 0
local failures: { string } = {}

local function test(name: string, fn: () -> ())
	local ok, err = pcall(fn)
	if ok then
		passed += 1
	else
		failed += 1
		table.insert(failures, name .. " → " .. tostring(err))
	end
end

local function expect(cond: boolean, msg: string)
	if not cond then
		error(msg, 2)
	end
end

local SIZES = {
	{ 320, 568 },
	{ 360, 740 },
	{ 392, 844 },
	{ 844, 390 },
	{ 740, 360 },
	{ 768, 1024 },
	{ 1024, 768 },
	{ 1366, 768 },
	{ 1920, 1080 },
}
local INSETS = { 0, 36, 58 }

local function inside(r: HudLayout.Rect, x0: number, y0: number, w: number, h: number): boolean
	return r.x >= x0 and r.y >= y0 and r.x + r.w <= w and r.y + r.h <= h
end

test("HudLayout: panel chính nằm gọn trong màn hình (9 cỡ × touch × 3 inset)", function()
	for _, sz in ipairs(SIZES) do
		for _, touch in ipairs({ true, false }) do
			for _, inset in ipairs(INSETS) do
				local w, h = sz[1], sz[2]
				local L = HudLayout.compute(w, h, touch, inset)
				local tag = string.format("%dx%d touch=%s inset=%d", w, h, tostring(touch), inset)
				expect(L.topBar.y >= inset, tag .. " topBar đè Roblox topbar")
				for _, r in ipairs({ L.topBar, L.banner, L.statusMeter, L.toast, L.dock, L.specBar, L.votePanel, L.tutCollapsed, L.tutExpanded }) do
					expect(inside(r, 0, inset, w, h), tag .. string.format(" panel tràn (%d,%d,%d,%d)", r.x, r.y, r.w, r.h))
				end
			end
		end
	end
end)

test("HudLayout: topButtons đủ 3 nút ≥ 44px, gọn trong topBar và không chồng nhau", function()
	for _, sz in ipairs(SIZES) do
		for _, touch in ipairs({ true, false }) do
			for _, inset in ipairs(INSETS) do
				local w, h = sz[1], sz[2]
				local L = HudLayout.compute(w, h, touch, inset)
				local tag = string.format("%dx%d touch=%s inset=%d", w, h, tostring(touch), inset)
				expect(#L.topButtons == 3, tag .. " phải có đúng 3 topButtons")
				for i, b in ipairs(L.topButtons) do
					expect(b.w >= 44 and b.h >= 44, tag .. " nút topBar < 44px")
					expect(inside(b, 0, 0, L.topBar.w, L.topBar.h), tag .. " nút topBar tràn khung")
					for j = i + 1, #L.topButtons do
						expect(not HudLayout.overlaps(b, L.topButtons[j]), tag .. " topButtons chồng nhau")
					end
				end
			end
		end
	end
end)

test("HudLayout: panel HUD chính và tutorial không chồng lấn nhau", function()
	for _, sz in ipairs(SIZES) do
		for _, touch in ipairs({ true, false }) do
			for _, inset in ipairs(INSETS) do
				local w, h = sz[1], sz[2]
				local L = HudLayout.compute(w, h, touch, inset)
				local tag = string.format("%dx%d touch=%s inset=%d", w, h, tostring(touch), inset)
				local stack = { L.topBar, L.banner, L.statusMeter, L.toast, L.dock }
				for i = 1, #stack do
					for j = i + 1, #stack do
						expect(not HudLayout.overlaps(stack[i], stack[j]), tag .. string.format(" stack[%d] đè stack[%d]", i, j))
					end
				end
				for _, tut in ipairs({ L.tutCollapsed, L.tutExpanded }) do
					expect(not HudLayout.overlaps(tut, L.topBar), tag .. " tutorial đè topBar")
					expect(not HudLayout.overlaps(tut, L.banner), tag .. " tutorial đè banner")
					expect(not HudLayout.overlaps(tut, L.dock), tag .. " tutorial đè dock")
				end
			end
		end
	end
end)

test("HudLayout: 4 modal nằm gọn trong [0..vw, insetTop..vh] và cao ≥ 180px", function()
	for _, sz in ipairs(SIZES) do
		for _, touch in ipairs({ true, false }) do
			for _, inset in ipairs(INSETS) do
				local w, h = sz[1], sz[2]
				local L = HudLayout.compute(w, h, touch, inset)
				local tag = string.format("%dx%d touch=%s inset=%d", w, h, tostring(touch), inset)
				for _, m in ipairs({ L.shopModal, L.settingsModal, L.helpModal, L.summaryPanel }) do
					expect(inside(m, 0, inset, w, h), tag .. string.format(" modal tràn (%d,%d,%d,%d)", m.x, m.y, m.w, m.h))
					expect(m.h >= 180, tag .. string.format(" modal quá thấp (%d)", m.h))
				end
			end
		end
	end
end)

test("HudLayout: ngưỡng chuyển bố cục narrow (392×844 vs 844×390 vs 1366×768)", function()
	local m = HudLayout.compute(392, 844, true, 0)
	expect(m.narrow and m.topBar.h == 96, "392x844 phải narrow với topBar.h = 96")
	local land = HudLayout.compute(844, 390, true, 0)
	expect((not land.narrow) and land.topBar.h == 56, "844x390 không narrow với topBar.h = 56")
	local pc = HudLayout.compute(1366, 768, false, 0)
	expect((not pc.narrow) and pc.topBar.h == 56, "1366x768 không narrow với topBar.h = 56")
end)

test("SecurityFuzzSuite: đủ 10/10 fuzz cases (c1..c10) trên SecurityCore", function()
	local ok, summary, passCount, totalCount = SecurityFuzzCore.runSelfTest(SecurityCore)
	expect(ok and passCount == 10 and totalCount == 10, summary)
end)

test("SecurityCore: rate limit trượt và cleanupPlayer reset sạch", function()
	local fakeNow = 10.0
	SecurityCore.setClockForTests(function(): number
		return fakeNow
	end)
	local uid = -999002
	SecurityCore.cleanupPlayer(uid)
	expect(SecurityCore.checkRateLimitById(uid, "flip", 0.3, 2), "lần 1 phải qua")
	fakeNow += 0.1
	expect(not SecurityCore.checkRateLimitById(uid, "flip", 0.3, 2), "dưới minCd 0.3s phải bị chặn")
	fakeNow += 0.25
	expect(SecurityCore.checkRateLimitById(uid, "flip", 0.3, 2), "lần 2 sau 0.35s phải qua")
	fakeNow += 0.35
	expect(not SecurityCore.checkRateLimitById(uid, "flip", 0.3, 2), "vượt 2 lần/giây phải bị chặn")
	SecurityCore.cleanupPlayer(uid)
	expect(SecurityCore.checkRateLimitById(uid, "flip", 0.3, 2), "sau cleanupPlayer phải reset sạch")
	SecurityCore.setClockForTests(os.clock)
end)

test("commitReceipt timeout: writing bận quá hạn trả (false, false) và KHÔNG kick/xóa lockOwned", function()
	local now = 100.0
	local session: ReceiptCommitPolicy.SessionState = {
		jobId = "JOB_A",
		lockOwned = true,
		writing = true,
		closing = false,
		suspended = false,
		profile = { coins = 500, stormCredits = 0, processedReceipts = {} },
	}
	local persistCalls = 0
	local ok, already = ReceiptCommitPolicy.commitReceipt(
		session,
		"rcpt_busy_1",
		250,
		0,
		function(_snap: ReceiptCommitPolicy.ReceiptProfile): (boolean, boolean)
			persistCalls += 1
			return true, false
		end,
		function(): number
			return now
		end,
		function(dt: number)
			now += dt
		end,
		80,
		5.0
	)
	expect((not ok) and (not already), "timeout writing phải trả (false, false)")
	expect(persistCalls == 0, "không được gọi persist khi hết giờ chờ writing")
	expect(session.lockOwned and not session.suspended and not session.closing, "timeout writing không được suspend/xóa lockOwned")
	expect(session.profile.coins == 500 and #session.profile.processedReceipts == 0, "timeout không được cộng xu hay ghi biên lai")
end)

test("commitReceipt timeout: lỗi mạng tạm (lockStolen=false) giữ nguyên lockOwned và retry thành công", function()
	local now = 200.0
	local session: ReceiptCommitPolicy.SessionState = {
		jobId = "JOB_A",
		lockOwned = true,
		writing = false,
		closing = false,
		suspended = false,
		profile = { coins = 320, stormCredits = 0, processedReceipts = {} },
	}
	local okFail, alreadyFail = ReceiptCommitPolicy.commitReceipt(
		session,
		"rcpt_net_1",
		500,
		0,
		function(_snap: ReceiptCommitPolicy.ReceiptProfile): (boolean, boolean)
			return false, false -- transient DataStore timeout
		end,
		function(): number
			return now
		end
	)
	expect((not okFail) and (not alreadyFail), "lỗi mạng tạm trả (false, false)")
	expect(session.lockOwned and not session.suspended and not session.closing, "lỗi mạng tạm KHÔNG được suspend/khóa 5 phút")
	expect(session.profile.coins == 320 and #session.profile.processedReceipts == 0, "lỗi mạng tạm không cộng xu")

	-- Retry thành công + bảo toàn 40 xu gameplay cộng thêm trong lúc UpdateAsync yield
	local okRetry, alreadyRetry = ReceiptCommitPolicy.commitReceipt(
		session,
		"rcpt_net_1",
		500,
		0,
		function(_snap: ReceiptCommitPolicy.ReceiptProfile): (boolean, boolean)
			session.profile.coins += 40 -- gameplay reward while UpdateAsync yields
			return true, false
		end,
		function(): number
			return now
		end
	)
	expect(okRetry and not alreadyRetry, "retry phải thành công")
	expect(session.profile.coins == 320 + 40 + 500, "phải giữ nguyên 40 xu gameplay + 500 xu IAP")
	-- Replay cùng purchaseId → idempotent, không cộng lần 2
	local okReplay, alreadyReplay = ReceiptCommitPolicy.commitReceipt(
		session,
		"rcpt_net_1",
		500,
		0,
		function(_snap: ReceiptCommitPolicy.ReceiptProfile): (boolean, boolean)
			error("replay không được gọi persist")
		end,
		function(): number
			return now
		end
	)
	expect(okReplay and alreadyReplay and session.profile.coins == 860, "replay phải trả (true, true) và không cộng đôi")
end)

test("commitReceipt lockStolen: server khác cướp lock → suspend, xóa lockOwned, không cộng xu/stormCredits", function()
	local now = 300.0
	local remoteRaw: { [string]: unknown } = {
		sessionLock = { jobId = "JOB_OTHER", lockedAt = 299 },
	}
	expect(not ReceiptCommitPolicy.verifyLockOwnership(remoteRaw, "JOB_A"), "phải phát hiện lock thuộc JOB_OTHER")
	expect(not ReceiptCommitPolicy.verifyLockOwnership(nil, "JOB_A"), "raw nil phải coi như mất lock")
	expect(ReceiptCommitPolicy.verifyLockOwnership({ sessionLock = { jobId = "JOB_A", lockedAt = 299 } }, "JOB_A"), "đúng JOB_A phải hợp lệ")

	local session: ReceiptCommitPolicy.SessionState = {
		jobId = "JOB_A",
		lockOwned = true,
		writing = false,
		closing = false,
		suspended = false,
		profile = { coins = 100, stormCredits = 0, processedReceipts = {} },
	}
	local okStolen, alreadyStolen = ReceiptCommitPolicy.commitReceipt(
		session,
		"rcpt_stolen_1",
		0,
		1,
		function(_snap: ReceiptCommitPolicy.ReceiptProfile): (boolean, boolean)
			local owned = ReceiptCommitPolicy.verifyLockOwnership(remoteRaw, session.jobId)
			if not owned then
				return false, true
			end
			return true, false
		end,
		function(): number
			return now
		end
	)
	expect((not okStolen) and (not alreadyStolen), "lockStolen phải trả (false, false)")
	expect(session.suspended and session.closing and not session.lockOwned, "lockStolen phải suspend và clear lockOwned")
	expect(session.profile.coins == 100 and session.profile.stormCredits == 0 and #session.profile.processedReceipts == 0, "lockStolen không được cộng stormCredits hay ghi biên lai")
end)

test("ReceiptCommitPolicy: FIFO 80 biên lai giữ đúng 80 giao dịch gần nhất", function()
	local list: { string } = {}
	for i = 1, 85 do
		ReceiptCommitPolicy.appendReceiptFifo(list, "r_" .. tostring(i), 80)
	end
	expect(#list == 80 and list[1] == "r_6" and list[80] == "r_85", "FIFO phải giữ r_6..r_85")
end)

print(string.format("Luau tests: %d passed, %d failed", passed, failed))
for _, f in ipairs(failures) do
	print("  ✗ " .. f)
end
if failed > 0 then
	error(string.format("%d test thất bại", failed))
end
