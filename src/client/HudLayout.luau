--!strict
-- src/client/HudLayout.luau
-- Bố cục HUD thuần theo kích thước màn hình (mọi nút bấm trên topBar & dock ≥ 44px)

export type Rect = { x: number, y: number, w: number, h: number }

export type Layout = {
	narrow: boolean,
	topBar: Rect,
	statusRect: Rect,
	coinsRect: Rect,
	topButtons: { Rect },
	banner: Rect,
	statusMeter: Rect,
	toast: Rect,
	dock: Rect,
	specBar: Rect,
	votePanel: Rect,
	tutCollapsed: Rect,
	tutExpanded: Rect,
	shopModal: Rect,
	settingsModal: Rect,
	helpModal: Rect,
	summaryPanel: Rect,
	minTap: number,
}

local HudLayout = {}

local MARGIN = 8
HudLayout.MIN_TAP = 44

local function rect(x: number, y: number, w: number, h: number): Rect
	return {
		x = math.floor(x + 0.5),
		y = math.floor(y + 0.5),
		w = math.floor(w + 0.5),
		h = math.floor(h + 0.5),
	}
end

function HudLayout.compute(vw: number, vh: number, _touch: boolean, insetTop: number): Layout
	local narrow = vw < 520
	local topY = insetTop + 6
	local barW = math.min(vw - MARGIN * 2, 760)
	local barX = (vw - barW) / 2
	local barH = if narrow then 96 else 56
	local topBar = rect(barX, topY, barW, barH)

	local topButtons: { Rect } = {}
	local statusRect: Rect
	local coinsRect: Rect
	if narrow then
		local textW = barW - 20
		statusRect = rect(10, 4, textW, 22)
		coinsRect = rect(10, 26, textW, 18)
		local btnGap = 6
		local btnW = math.max(56, math.floor((barW - 16 - btnGap * 2) / 3))
		local btnH = HudLayout.MIN_TAP
		local totalW = btnW * 3 + btnGap * 2
		local bx = math.floor((barW - totalW) / 2)
		local by = 48
		for i = 1, 3 do
			table.insert(topButtons, rect(bx + (i - 1) * (btnW + btnGap), by, btnW, btnH))
		end
	else
		local btnGap = 6
		local btnW = 86
		local btnH = HudLayout.MIN_TAP
		local buttonsW = btnW * 3 + btnGap * 2
		local textW = math.max(120, barW - buttonsW - 28)
		statusRect = rect(12, 6, textW, 22)
		coinsRect = rect(12, 30, textW, 18)
		local bx = barW - 8 - buttonsW
		for i = 1, 3 do
			table.insert(topButtons, rect(bx + (i - 1) * (btnW + btnGap), 6, btnW, btnH))
		end
	end

	local y = topY + barH + 6
	local bannerW = math.min(vw - MARGIN * 2, 620)
	local banner = rect((vw - bannerW) / 2, y, bannerW, 28)
	y += 32
	local smW = math.min(vw - MARGIN * 2, 420)
	local statusMeter = rect((vw - smW) / 2, y, smW, 26)
	y += 30
	local toastW = math.min(vw - MARGIN * 2, 480)
	local toast = rect((vw - toastW) / 2, y, toastW, 30)

	local dockW = math.clamp(vw * (if narrow then 0.86 else 0.56), 240, 440)
	local dockH = 58
	local dock = rect((vw - dockW) / 2, vh - dockH - 10, dockW, dockH)

	local specW = math.min(vw - MARGIN * 2, 430)
	local specBar = rect((vw - specW) / 2, dock.y - 58, specW, 50)

	local voteW = math.min(vw - MARGIN * 2, 500)
	local votePanel = rect((vw - voteW) / 2, dock.y - 84, voteW, 76)

	local tutY = banner.y + banner.h + 6
	local tutCW = math.min(vw - MARGIN * 2, 320)
	local tutEW = math.min(vw - MARGIN * 2, 260)
	local tutX = if narrow then (vw - tutCW) / 2 else MARGIN
	local tutEX = if narrow then (vw - tutEW) / 2 else MARGIN
	local tutCollapsed = rect(tutX, tutY, tutCW, 44)
	local tutExpanded = rect(tutEX, tutY, tutEW, 132)

	local shopW = math.min(vw - 16, 460)
	local shopH = math.min(vh - 24, 384)
	local shopModal = rect((vw - shopW) / 2, (vh - shopH) / 2, shopW, shopH)

	local setW = math.min(vw - 16, 390)
	local setH = math.min(vh - 24, 330)
	local settingsModal = rect((vw - setW) / 2, (vh - setH) / 2, setW, setH)

	local helpW = math.min(vw - 16, 430)
	local helpH = math.min(vh - 24, 240)
	local helpModal = rect((vw - helpW) / 2, (vh - helpH) / 2, helpW, helpH)

	local sumW = math.min(vw - 16, 400)
	local sumH = math.min(vh - 24, 220)
	local summaryPanel = rect((vw - sumW) / 2, (vh - sumH) / 2, sumW, sumH)

	return {
		narrow = narrow,
		topBar = topBar,
		statusRect = statusRect,
		coinsRect = coinsRect,
		topButtons = topButtons,
		banner = banner,
		statusMeter = statusMeter,
		toast = toast,
		dock = dock,
		specBar = specBar,
		votePanel = votePanel,
		tutCollapsed = tutCollapsed,
		tutExpanded = tutExpanded,
		shopModal = shopModal,
		settingsModal = settingsModal,
		helpModal = helpModal,
		summaryPanel = summaryPanel,
		minTap = HudLayout.MIN_TAP,
	}
end

return HudLayout
