--!strict
-- tests/run.luau · Unit test bố cục HUD thuần cho Game 12 (chạy: lune run run.luau)

local HudLayout = require("../src/client/HudLayout")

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

print(string.format("Luau tests: %d passed, %d failed", passed, failed))
for _, f in ipairs(failures) do
	print("  ✗ " .. f)
end
if failed > 0 then
	error(string.format("%d test thất bại", failed))
end
