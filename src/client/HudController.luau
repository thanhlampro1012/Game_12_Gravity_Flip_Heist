--!strict
-- Giao diện người chơi, điều khiển Mobile/PC, Shop 4 tab và cài đặt song ngữ

type Vars = { [string]: string | number }

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local GameTypes = require(Shared:WaitForChild("GameTypes"))
local Localization = require(Shared:WaitForChild("Localization"))
local MonetizationConfig = require(Shared:WaitForChild("MonetizationConfig"))

local EffectsAndAudioController = require(script.Parent:WaitForChild("EffectsAndAudioController"))
local GravityController = require(script.Parent:WaitForChild("GravityController"))
local HudLayout = require(script.Parent:WaitForChild("HudLayout"))
local WaypointController = require(script.Parent:WaitForChild("WaypointController"))

type StatePayload = GameTypes.StatePayload
type ContextAction = GameTypes.ContextAction
type SpectateTarget = GameTypes.SpectateTarget
type Lang = Localization.Lang
type ShopTab = "upgrades" | "skins" | "passes" | "gifts"

export type ClientRemotes = {
	flipGravity: RemoteEvent,
	heistAction: RemoteEvent,
	switchTeam: RemoteEvent,
	shopAction: RemoteEvent,
	monetizeRequest: RemoteEvent,
	setLanguage: RemoteEvent,
	setGraphics: RemoteEvent,
	voteMap: RemoteEvent,
	tutorialAction: RemoteEvent,
	stateSync: RemoteEvent,
	toastNotify: RemoteEvent,
}

local HudController = {}

local function corner(p: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = p
end

local function stroke(p: GuiObject, col: Color3, thick: number)
	local s = Instance.new("UIStroke")
	s.Color = col
	s.Thickness = thick
	s.Parent = p
end

local function addTextLimit(obj: GuiObject, minSz: number, maxSz: number)
	local tc = Instance.new("UITextSizeConstraint")
	tc.MinTextSize = minSz
	tc.MaxTextSize = maxSz
	tc.Parent = obj
end

local function placeRect(obj: GuiObject, r: HudLayout.Rect)
	obj.AnchorPoint = Vector2.zero
	obj.Position = UDim2.fromOffset(r.x, r.y)
	obj.Size = UDim2.fromOffset(r.w, r.h)
end

type SkinPalette = { bodyColor: Color3, coreColor: Color3, waveColor: Color3 }
local SKIN_PALETTES: { [string]: SkinPalette } = {
	classic_purple = {
		bodyColor = Color3.fromRGB(30, 41, 59),
		coreColor = Color3.fromRGB(168, 85, 247),
		waveColor = Color3.fromRGB(168, 85, 247),
	},
	cyber_cyan = {
		bodyColor = Color3.fromRGB(15, 23, 42),
		coreColor = Color3.fromRGB(56, 189, 248),
		waveColor = Color3.fromRGB(56, 189, 248),
	},
	solar_gold = {
		bodyColor = Color3.fromRGB(71, 55, 22),
		coreColor = Color3.fromRGB(250, 204, 21),
		waveColor = Color3.fromRGB(250, 204, 21),
	},
	void_crimson = {
		bodyColor = Color3.fromRGB(30, 10, 20),
		coreColor = Color3.fromRGB(244, 63, 94),
		waveColor = Color3.fromRGB(244, 63, 94),
	},
	neon_prism = {
		bodyColor = Color3.fromRGB(17, 24, 39),
		coreColor = Color3.fromRGB(192, 132, 252),
		waveColor = Color3.fromRGB(34, 211, 238),
	},
}

local function mkGunViewport(parent: Instance, skinId: string): (ViewportFrame, Model)
	local pal = SKIN_PALETTES[skinId] or SKIN_PALETTES.classic_purple
	local vp = Instance.new("ViewportFrame")
	vp.Name = "Preview3D"
	vp.Size = UDim2.fromOffset(52, 44)
	vp.BackgroundColor3 = Color3.fromRGB(12, 11, 20)
	vp.Ambient = Color3.fromRGB(210, 210, 230)
	vp.LightColor = Color3.fromRGB(255, 255, 255)
	vp.LightDirection = Vector3.new(-1, -1, -1)
	vp.BorderSizePixel = 0
	vp.Parent = parent
	corner(vp, 8)
	stroke(vp, pal.coreColor, 1.4)

	local wm = Instance.new("WorldModel")
	wm.Parent = vp
	local model = Instance.new("Model")
	model.Name = "GunPreview"

	local function addPart(name: string, size: Vector3, col: Color3, mat: Enum.Material, offset: CFrame): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = col
		p.Material = mat
		p.Anchored = true
		p.CanCollide = false
		p.CFrame = offset
		p.Parent = model
		return p
	end

	local body = addPart("GunBody", Vector3.new(0.42, 0.52, 1.55), pal.bodyColor, Enum.Material.Metal, CFrame.new(0, 0, 0))
	addPart("GunCore", Vector3.new(0.48, 0.24, 0.9), pal.coreColor, Enum.Material.Neon, CFrame.new(0, 0.14, -0.1))
	addPart("GunTip", Vector3.new(0.32, 0.32, 0.35), pal.waveColor, Enum.Material.Neon, CFrame.new(0, 0.02, -0.88))
	addPart("GunGrip", Vector3.new(0.26, 0.52, 0.32), pal.bodyColor, Enum.Material.SmoothPlastic, CFrame.new(0, -0.36, 0.42) * CFrame.Angles(math.rad(-18), 0, 0))
	addPart("GunRing", Vector3.new(0.56, 0.56, 0.14), pal.waveColor, Enum.Material.Neon, CFrame.new(0, 0.02, -0.58))
	model.PrimaryPart = body
	model.Parent = wm

	local cam = Instance.new("Camera")
	cam.FieldOfView = 42
	cam.CFrame = CFrame.lookAt(Vector3.new(1.5, 0.7, 1.8), Vector3.new(0, 0, -0.15))
	cam.Parent = vp
	vp.CurrentCamera = cam
	return vp, model
end

local THEME = {
	bgDark = Color3.fromRGB(18, 17, 26),
	surface = Color3.fromRGB(30, 28, 42),
	surfaceAlt = Color3.fromRGB(46, 43, 64),
	gold = Color3.fromRGB(234, 179, 58),
	goldSoft = Color3.fromRGB(253, 230, 138),
	violet = Color3.fromRGB(124, 58, 237),
	violetLight = Color3.fromRGB(196, 181, 253),
	teal = Color3.fromRGB(13, 148, 136),
	cyan = Color3.fromRGB(45, 212, 191),
	crimson = Color3.fromRGB(217, 45, 65),
	crimsonDark = Color3.fromRGB(159, 18, 57),
	emerald = Color3.fromRGB(22, 163, 74),
	amber = Color3.fromRGB(194, 107, 14),
	textMain = Color3.fromRGB(244, 242, 250),
	textSub = Color3.fromRGB(205, 200, 224),
}

local function addPanelGradient(frame: GuiObject, topCol: Color3, botCol: Color3)
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(topCol, botCol)
	grad.Parent = frame
end

local function mkBtn(parent: Instance, name: string, txt: string, size: UDim2, pos: UDim2, bg: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = bg
	b.AutoButtonColor = false
	b.TextColor3 = THEME.textMain
	b.Font = Enum.Font.GothamBold
	b.TextScaled = true
	b.Text = txt
	b.Parent = parent
	corner(b, 8)
	addTextLimit(b, 9, 14)

	local bStroke = Instance.new("UIStroke")
	bStroke.Color = Color3.fromRGB(255, 255, 255)
	bStroke.Transparency = 0.86
	bStroke.Thickness = 1
	bStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bStroke.Parent = b

	local uScale = Instance.new("UIScale")
	uScale.Scale = 1
	uScale.Parent = b

	local function tweenScale(target: number, dur: number)
		if EffectsAndAudioController.isReduceMotion() then
			uScale.Scale = 1
			return
		end
		TweenService:Create(uScale, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = target }):Play()
	end
	b.MouseEnter:Connect(function()
		bStroke.Transparency = 0.55
	end)
	b.MouseLeave:Connect(function()
		bStroke.Transparency = 0.86
		tweenScale(1, 0.12)
	end)
	b.MouseButton1Down:Connect(function()
		tweenScale(0.95, 0.08)
	end)
	b.MouseButton1Up:Connect(function()
		tweenScale(1, 0.12)
	end)
	return b
end

function HudController.init(remotes: ClientRemotes)
	local plr = Players.LocalPlayer
	local lang: Lang = Localization.detectLang(plr.LocaleId)
	local function actionLabel(key: string): string
		local label = Localization.t(lang, key)
		if UserInputService.TouchEnabled then
			return (string.gsub(label, " %[[QER]%]", ""))
		end
		return label
	end
	remotes.setLanguage:FireServer(lang)

	local gui = Instance.new("ScreenGui")
	gui.Name = "GravityHeistHUD"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = plr:WaitForChild("PlayerGui")

	local stormBorder = Instance.new("Frame")
	stormBorder.Name = "StormBorder"
	stormBorder.Size = UDim2.new(1, -6, 1, -6)
	stormBorder.Position = UDim2.new(0, 3, 0, 3)
	stormBorder.BackgroundTransparency = 1
	stormBorder.Visible = false
	stormBorder.Parent = gui
	stroke(stormBorder, Color3.fromRGB(192, 132, 252), 4)

	-- Top Bar gọn gàng cho Mobile <=392px: 2 nhãn trái + 3 nút vuông lớn phải (>=44px)
	local top = Instance.new("Frame")
	top.AnchorPoint = Vector2.new(0.5, 0)
	top.Position = UDim2.new(0.5, 0, 0, 6)
	top.Size = UDim2.new(0.96, 0, 0, 50)
	top.BackgroundColor3 = THEME.bgDark
	top.BackgroundTransparency = 0.08
	top.ZIndex = 3
	top.Parent = gui
	corner(top, 12)
	stroke(top, THEME.violet, 1.5)
	addPanelGradient(top, THEME.surface, THEME.bgDark)
	local tmax = Instance.new("UISizeConstraint")
	tmax.MaxSize = Vector2.new(760, 100)
	tmax.Parent = top

	local lblStatus = Instance.new("TextLabel")
	lblStatus.Size = UDim2.new(1, -184, 0, 22)
	lblStatus.Position = UDim2.new(0, 10, 0, 4)
	lblStatus.BackgroundTransparency = 1
	lblStatus.TextColor3 = THEME.violetLight
	lblStatus.Font = Enum.Font.GothamBold
	lblStatus.TextScaled = true
	lblStatus.TextXAlignment = Enum.TextXAlignment.Left
	lblStatus.Text = Localization.t(lang, "role_thief") .. " · 0/3"
	lblStatus.Parent = top
	addTextLimit(lblStatus, 9, 14)

	local lblCoins = Instance.new("TextLabel")
	lblCoins.Size = UDim2.new(1, -184, 0, 18)
	lblCoins.Position = UDim2.new(0, 10, 0, 26)
	lblCoins.BackgroundTransparency = 1
	lblCoins.TextColor3 = THEME.gold
	lblCoins.Font = Enum.Font.GothamBold
	lblCoins.TextScaled = true
	lblCoins.TextXAlignment = Enum.TextXAlignment.Left
	lblCoins.Text = "320 " .. Localization.t(lang, "currency_unit")
	lblCoins.Parent = top
	addTextLimit(lblCoins, 9, 12)

	local btnSwap = mkBtn(top, "SwapBtn", "⇄ " .. Localization.t(lang, "btn_swap"), UDim2.new(0, 86, 0, 44), UDim2.new(1, -278, 0, 6), THEME.violet)
	local btnShop = mkBtn(top, "ShopBtn", "🛒 " .. Localization.t(lang, "btn_shop"), UDim2.new(0, 86, 0, 44), UDim2.new(1, -186, 0, 6), THEME.amber)
	local btnSettings = mkBtn(top, "SettingsBtn", "⚙ " .. Localization.t(lang, "btn_settings"), UDim2.new(0, 86, 0, 44), UDim2.new(1, -94, 0, 6), THEME.surfaceAlt)

	local function mkRedDot(parent: GuiObject): Frame
		local d = Instance.new("Frame")
		d.Name = "RedDot"
		d.AnchorPoint = Vector2.new(1, 0)
		d.Position = UDim2.new(1, -3, 0, 3)
		d.Size = UDim2.fromOffset(10, 10)
		d.BackgroundColor3 = Color3.fromRGB(239, 68, 68)
		d.BorderSizePixel = 0
		d.Visible = false
		d.ZIndex = 12
		d.Parent = parent
		corner(d, 99)
		stroke(d, Color3.fromRGB(255, 255, 255), 1.2)
		return d
	end

	local function mkCdFill(parent: GuiObject): Frame
		parent.ClipsDescendants = true
		local f = Instance.new("Frame")
		f.Name = "CdFill"
		f.AnchorPoint = Vector2.new(0, 1)
		f.Position = UDim2.new(0, 0, 1, 0)
		f.Size = UDim2.new(1, 0, 0, 0)
		f.BackgroundColor3 = Color3.fromRGB(10, 10, 18)
		f.BackgroundTransparency = 0.52
		f.BorderSizePixel = 0
		f.Visible = false
		f.ZIndex = 2
		f.Parent = parent
		corner(f, 8)
		return f
	end

	local shopDot = mkRedDot(btnShop)

	local banner = Instance.new("TextLabel")
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, 62)
	banner.Size = UDim2.new(0.94, 0, 0, 26)
	banner.BackgroundColor3 = THEME.surface
	banner.BackgroundTransparency = 0.2
	banner.TextColor3 = Color3.fromRGB(226, 232, 240)
	banner.Font = Enum.Font.GothamMedium
	banner.TextScaled = true
	banner.Text = ""
	banner.ZIndex = 3
	banner.Parent = gui
	corner(banner, 8)
	addTextLimit(banner, 9, 13)
	local bmax = Instance.new("UISizeConstraint")
	bmax.MaxSize = Vector2.new(620, 30)
	bmax.Parent = banner

	local statusMeter = Instance.new("Frame")
	statusMeter.AnchorPoint = Vector2.new(0.5, 0)
	statusMeter.Position = UDim2.new(0.5, 0, 0, 92)
	statusMeter.Size = UDim2.new(0.78, 0, 0, 24)
	statusMeter.BackgroundColor3 = THEME.bgDark
	statusMeter.BackgroundTransparency = 0.15
	statusMeter.ClipsDescendants = true
	statusMeter.Visible = false
	statusMeter.ZIndex = 4
	statusMeter.Parent = gui
	corner(statusMeter, 8)
	stroke(statusMeter, THEME.surfaceAlt, 1)
	local smMax = Instance.new("UISizeConstraint")
	smMax.MaxSize = Vector2.new(420, 26)
	smMax.Parent = statusMeter

	local statusMeterFill = Instance.new("Frame")
	statusMeterFill.Size = UDim2.new(1, 0, 1, 0)
	statusMeterFill.BackgroundColor3 = THEME.crimsonDark
	statusMeterFill.BorderSizePixel = 0
	statusMeterFill.ZIndex = 1
	statusMeterFill.Parent = statusMeter
	corner(statusMeterFill, 8)

	local statusMeterLbl = Instance.new("TextLabel")
	statusMeterLbl.Size = UDim2.new(1, -12, 1, 0)
	statusMeterLbl.Position = UDim2.new(0, 6, 0, 0)
	statusMeterLbl.BackgroundTransparency = 1
	statusMeterLbl.TextColor3 = THEME.goldSoft
	statusMeterLbl.Font = Enum.Font.GothamBold
	statusMeterLbl.TextScaled = true
	statusMeterLbl.ZIndex = 2
	statusMeterLbl.Parent = statusMeter
	addTextLimit(statusMeterLbl, 9, 12)

	local function setStatusMeter(visible: boolean, color: Color3?, ratio: number?, text: string?)
		statusMeter.Visible = visible
		if not visible then
			return
		end
		if color then
			statusMeterFill.BackgroundColor3 = color
		end
		local clamped = math.clamp(ratio or 1, 0, 1)
		statusMeterFill.Size = UDim2.new(clamped, 0, 1, 0)
		if text then
			statusMeterLbl.Text = text
		end
	end

	local toast = Instance.new("TextLabel")
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.new(0.5, 0, 0, 120)
	toast.Size = UDim2.new(0.88, 0, 0, 28)
	toast.BackgroundColor3 = Color3.fromRGB(88, 28, 135)
	toast.TextColor3 = Color3.fromRGB(250, 204, 21)
	toast.Font = Enum.Font.GothamBold
	toast.TextScaled = true
	toast.Visible = false
	toast.ZIndex = 50
	toast.Parent = gui
	corner(toast, 8)
	addTextLimit(toast, 9, 13)
	local toastMax = Instance.new("UISizeConstraint")
	toastMax.MaxSize = Vector2.new(480, 32)
	toastMax.Parent = toast

	local toastQueue: { string } = {}
	local toastBusy = false
	local toastBaseX = 0
	local toastBaseY = 120
	local function pumpToast()
		if toastBusy then
			return
		end
		local msg = table.remove(toastQueue, 1)
		if not msg then
			toast.Visible = false
			return
		end
		toastBusy = true
		toast.Text = msg
		if EffectsAndAudioController.isReduceMotion() then
			toast.Position = UDim2.fromOffset(toastBaseX, toastBaseY)
			toast.Visible = true
		else
			toast.Position = UDim2.fromOffset(toastBaseX, toastBaseY - 8)
			toast.Visible = true
			TweenService:Create(toast, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.fromOffset(toastBaseX, toastBaseY),
			}):Play()
		end
		task.delay(if #toastQueue > 0 then 1.5 else 2.6, function()
			toastBusy = false
			pumpToast()
		end)
	end
	local function showToast(msg: string)
		local last = toastQueue[#toastQueue]
		if (last and last == msg) or (toastBusy and toast.Text == msg and #toastQueue == 0) then
			return
		end
		table.insert(toastQueue, msg)
		while #toastQueue > 4 do
			table.remove(toastQueue, 1)
		end
		pumpToast()
	end

	-- Bottom Dock gọn giữa đáy để tránh thumbstick trái & nút Jump phải trên Mobile
	local dock = Instance.new("Frame")
	dock.AnchorPoint = Vector2.new(0.5, 1)
	dock.Position = UDim2.new(0.5, 0, 1, -10)
	dock.Size = UDim2.new(0.68, 0, 0, 56)
	dock.BackgroundColor3 = THEME.bgDark
	dock.BackgroundTransparency = 0.1
	dock.ZIndex = 3
	dock.Parent = gui
	corner(dock, 14)
	stroke(dock, THEME.cyan, 1.5)
	addPanelGradient(dock, THEME.surface, THEME.bgDark)
	local dmax = Instance.new("UISizeConstraint")
	dmax.MinSize = Vector2.new(230, 52)
	dmax.MaxSize = Vector2.new(430, 60)
	dmax.Parent = dock

	local btnFlip = mkBtn(dock, "FlipBtn", actionLabel("btn_flip"), UDim2.new(0.46, 0, 0, 44), UDim2.new(0.025, 0, 0, 6), Color3.fromRGB(147, 51, 234))
	local btnAct = mkBtn(dock, "ActBtn", actionLabel("btn_hack"), UDim2.new(0.46, 0, 0, 44), UDim2.new(0.515, 0, 0, 6), Color3.fromRGB(14, 165, 233))
	local btnStorm = mkBtn(dock, "StormBtn", actionLabel("btn_storm_r"), UDim2.new(0.3, 0, 0, 44), UDim2.new(0.68, 0, 0, 6), Color3.fromRGB(126, 34, 206))
	btnStorm.Visible = false
	local flipCdFill = mkCdFill(btnFlip)
	local stormCdFill = mkCdFill(btnStorm)

	-- Thanh Spectate
	local specBar = Instance.new("Frame")
	specBar.AnchorPoint = Vector2.new(0.5, 1)
	specBar.Position = UDim2.new(0.5, 0, 1, -74)
	specBar.Size = UDim2.new(0.88, 0, 0, 50)
	specBar.BackgroundColor3 = THEME.bgDark
	specBar.BackgroundTransparency = 0.1
	specBar.Visible = false
	specBar.ZIndex = 4
	specBar.Parent = gui
	corner(specBar, 10)
	stroke(specBar, Color3.fromRGB(250, 204, 21), 1.5)
	local spMax = Instance.new("UISizeConstraint")
	spMax.MaxSize = Vector2.new(430, 50)
	spMax.Parent = specBar
	local btnSpecPrev = mkBtn(specBar, "SpecPrev", Localization.t(lang, "spec_prev"), UDim2.new(0.24, 0, 0, 40), UDim2.new(0.02, 0, 0, 5), THEME.surfaceAlt)
	local lblSpec = Instance.new("TextLabel")
	lblSpec.Size = UDim2.new(0.48, 0, 1, -4)
	lblSpec.Position = UDim2.new(0.26, 0, 0, 2)
	lblSpec.BackgroundTransparency = 1
	lblSpec.TextColor3 = Color3.fromRGB(250, 204, 21)
	lblSpec.Font = Enum.Font.GothamBold
	lblSpec.TextScaled = true
	lblSpec.Text = ""
	lblSpec.Parent = specBar
	addTextLimit(lblSpec, 9, 13)
	local btnSpecNext = mkBtn(specBar, "SpecNext", Localization.t(lang, "spec_next"), UDim2.new(0.24, 0, 0, 40), UDim2.new(0.74, 0, 0, 5), THEME.surfaceAlt)

	-- Panel Round Summary
	local summaryPanel = Instance.new("Frame")
	summaryPanel.Name = "RoundSummaryPanel"
	summaryPanel.AnchorPoint = Vector2.new(0.5, 0.5)
	summaryPanel.Position = UDim2.new(0.5, 0, 0.5, 0)
	summaryPanel.Size = UDim2.new(0.9, 0, 0, 200)
	summaryPanel.BackgroundColor3 = THEME.bgDark
	summaryPanel.Visible = false
	summaryPanel.ZIndex = 10
	summaryPanel.Parent = gui
	corner(summaryPanel, 14)
	stroke(summaryPanel, THEME.gold, 2)
	addPanelGradient(summaryPanel, THEME.surface, THEME.bgDark)
	local sumMax = Instance.new("UISizeConstraint")
	sumMax.MaxSize = Vector2.new(400, 220)
	sumMax.Parent = summaryPanel

	local sumTitle = Instance.new("TextLabel")
	sumTitle.Size = UDim2.new(1, -24, 0, 34)
	sumTitle.Position = UDim2.new(0, 12, 0, 12)
	sumTitle.BackgroundTransparency = 1
	sumTitle.TextColor3 = Color3.fromRGB(250, 204, 21)
	sumTitle.Font = Enum.Font.GothamBlack
	sumTitle.TextScaled = true
	sumTitle.Parent = summaryPanel
	addTextLimit(sumTitle, 14, 22)

	local sumBody = Instance.new("TextLabel")
	sumBody.Size = UDim2.new(1, -24, 0, 130)
	sumBody.Position = UDim2.new(0, 12, 0, 54)
	sumBody.BackgroundTransparency = 1
	sumBody.TextColor3 = Color3.fromRGB(226, 232, 240)
	sumBody.Font = Enum.Font.GothamMedium
	sumBody.TextWrapped = true
	sumBody.TextSize = 14
	sumBody.TextYAlignment = Enum.TextYAlignment.Top
	sumBody.Parent = summaryPanel

	-- Panel Map Voting
	local votePanel = Instance.new("Frame")
	votePanel.Name = "MapVotePanel"
	votePanel.AnchorPoint = Vector2.new(0.5, 1)
	votePanel.Position = UDim2.new(0.5, 0, 1, -74)
	votePanel.Size = UDim2.new(0.92, 0, 0, 76)
	votePanel.BackgroundColor3 = THEME.bgDark
	votePanel.BackgroundTransparency = 0.08
	votePanel.Visible = false
	votePanel.ZIndex = 4
	votePanel.Parent = gui
	corner(votePanel, 12)
	stroke(votePanel, Color3.fromRGB(56, 189, 248), 1.5)
	local vpMax = Instance.new("UISizeConstraint")
	vpMax.MaxSize = Vector2.new(500, 80)
	vpMax.Parent = votePanel

	local voteTitle = Instance.new("TextLabel")
	voteTitle.Size = UDim2.new(1, -16, 0, 20)
	voteTitle.Position = UDim2.new(0, 8, 0, 4)
	voteTitle.BackgroundTransparency = 1
	voteTitle.TextColor3 = Color3.fromRGB(125, 211, 252)
	voteTitle.Font = Enum.Font.GothamBold
	voteTitle.TextScaled = true
	voteTitle.Text = Localization.t(lang, "vote_title")
	voteTitle.Parent = votePanel
	addTextLimit(voteTitle, 9, 13)

	local voteBtn1 = mkBtn(votePanel, "VoteMap_1", "Map 1", UDim2.new(0.47, 0, 0, 40), UDim2.new(0.02, 0, 0, 28), THEME.surface)
	local voteBtn2 = mkBtn(votePanel, "VoteMap_2", "Map 2", UDim2.new(0.47, 0, 0, 40), UDim2.new(0.51, 0, 0, 28), THEME.surface)
	local voteId1 = "museum"
	local voteId2 = "orbital_station"
	voteBtn1.MouseButton1Click:Connect(function()
		remotes.voteMap:FireServer(voteId1)
	end)
	voteBtn2.MouseButton1Click:Connect(function()
		remotes.voteMap:FireServer(voteId2)
	end)

	-- Mini-Checklist Onboarding 30s
	local tutBox = Instance.new("Frame")
	tutBox.Name = "TutorialChecklist"
	tutBox.Position = UDim2.new(0, 8, 0, 152)
	tutBox.Size = UDim2.new(0, 198, 0, 116)
	tutBox.BackgroundColor3 = THEME.bgDark
	tutBox.BackgroundTransparency = 0.16
	tutBox.Visible = false
	tutBox.ZIndex = 4
	tutBox.Parent = gui
	corner(tutBox, 10)
	stroke(tutBox, Color3.fromRGB(168, 85, 247), 1.2)

	local tutTitle = Instance.new("TextLabel")
	tutTitle.Size = UDim2.new(0.68, -4, 0, 22)
	tutTitle.Position = UDim2.new(0, 8, 0, 4)
	tutTitle.BackgroundTransparency = 1
	tutTitle.TextColor3 = Color3.fromRGB(216, 180, 254)
	tutTitle.Font = Enum.Font.GothamBold
	tutTitle.TextScaled = true
	tutTitle.TextXAlignment = Enum.TextXAlignment.Left
	tutTitle.Text = Localization.t(lang, "tut_title")
	tutTitle.Parent = tutBox
	addTextLimit(tutTitle, 8, 11)

	local btnTutSkip = mkBtn(tutBox, "TutSkipBtn", Localization.t(lang, "tut_skip"), UDim2.new(0, 50, 0, 36), UDim2.new(1, -54, 0, 4), Color3.fromRGB(71, 85, 105))
	btnTutSkip.MouseButton1Click:Connect(function()
		remotes.tutorialAction:FireServer("skip")
	end)

	local btnTutToggle = mkBtn(tutBox, "TutToggleBtn", Localization.t(lang, "tut_expand"), UDim2.new(0, 36, 0, 36), UDim2.new(1, -94, 0, 4), THEME.surfaceAlt)

	local tutBody = Instance.new("TextLabel")
	tutBody.Size = UDim2.new(1, -16, 0, 80)
	tutBody.Position = UDim2.new(0, 8, 0, 46)
	tutBody.BackgroundTransparency = 1
	tutBody.TextColor3 = Color3.fromRGB(226, 232, 240)
	tutBody.Font = Enum.Font.GothamMedium
	tutBody.TextWrapped = true
	tutBody.TextXAlignment = Enum.TextXAlignment.Left
	tutBody.TextYAlignment = Enum.TextYAlignment.Top
	tutBody.TextSize = 11
	tutBody.Parent = tutBox

	local tutExpanded = false
	local tutLayoutInit = false
	local lastLayout: HudLayout.Layout? = nil

	local currentRole = "THIEF"
	local currentGrav = "DOWN"
	local currentFlipCd = 0
	local flipCdMax = GameConfig.FLIP_BASE_COOLDOWN
	local currentStormCd = 0
	local stormCdMax = GameConfig.STORM_COOLDOWN_SEC
	local currentCaptured = false
	local currentEliminated = false
	local currentSpectating = false
	local currentContext: ContextAction = "HACK"
	local hasSyncedOnce = false
	local specIndex = 1
	local specTargets: { SpectateTarget } = {}
	local activeTab: ShopTab = "upgrades"

	local inTitle = true
	local profileLoaded = false
	local titleAngle = 0.55
	local titleOpenedAt = os.clock()

	local lastState: StatePayload? = nil
	local lastStormAtm = false

	-- Title / Loading Overlay (chờ hồ sơ loaded trước khi vào trận)
	top.Visible = false
	banner.Visible = false
	dock.Visible = false
	statusMeter.Visible = false
	GravityController.setCameraOverride(true)

	local titleOverlay = Instance.new("Frame")
	titleOverlay.Name = "TitleOverlay"
	titleOverlay.Size = UDim2.fromScale(1, 1)
	titleOverlay.BackgroundColor3 = THEME.bgDark
	titleOverlay.BackgroundTransparency = 0.30
	titleOverlay.BorderSizePixel = 0
	titleOverlay.Active = true
	titleOverlay.ZIndex = 60
	titleOverlay.Parent = gui

	local titleCard = Instance.new("Frame")
	titleCard.Name = "TitleCard"
	titleCard.AnchorPoint = Vector2.new(0.5, 0.5)
	titleCard.Position = UDim2.fromScale(0.5, 0.5)
	titleCard.Size = UDim2.new(0.9, 0, 0, 268)
	titleCard.BackgroundColor3 = THEME.bgDark
	titleCard.BackgroundTransparency = 0.08
	titleCard.ZIndex = 61
	titleCard.Parent = titleOverlay
	corner(titleCard, 16)
	stroke(titleCard, THEME.violet, 2)
	addPanelGradient(titleCard, THEME.surface, THEME.bgDark)
	local tcMax = Instance.new("UISizeConstraint")
	tcMax.MaxSize = Vector2.new(420, 280)
	tcMax.Parent = titleCard

	local lblTitleName = Instance.new("TextLabel")
	lblTitleName.Size = UDim2.new(1, -28, 0, 44)
	lblTitleName.Position = UDim2.new(0, 14, 0, 22)
	lblTitleName.BackgroundTransparency = 1
	lblTitleName.TextColor3 = THEME.goldSoft
	lblTitleName.Font = Enum.Font.GothamBlack
	lblTitleName.TextScaled = true
	lblTitleName.Text = Localization.t(lang, "title_name")
	lblTitleName.ZIndex = 62
	lblTitleName.Parent = titleCard
	addTextLimit(lblTitleName, 18, 28)

	local lblTitleSub = Instance.new("TextLabel")
	lblTitleSub.Size = UDim2.new(1, -32, 0, 44)
	lblTitleSub.Position = UDim2.new(0, 16, 0, 72)
	lblTitleSub.BackgroundTransparency = 1
	lblTitleSub.TextColor3 = THEME.textSub
	lblTitleSub.Font = Enum.Font.GothamMedium
	lblTitleSub.TextWrapped = true
	lblTitleSub.TextScaled = true
	lblTitleSub.Text = Localization.t(lang, "title_sub")
	lblTitleSub.ZIndex = 62
	lblTitleSub.Parent = titleCard
	addTextLimit(lblTitleSub, 11, 15)

	local lblTitleStatus = Instance.new("TextLabel")
	lblTitleStatus.Size = UDim2.new(1, -32, 0, 24)
	lblTitleStatus.Position = UDim2.new(0, 16, 0, 124)
	lblTitleStatus.BackgroundTransparency = 1
	lblTitleStatus.TextColor3 = THEME.cyan
	lblTitleStatus.Font = Enum.Font.GothamBold
	lblTitleStatus.TextScaled = true
	lblTitleStatus.Text = Localization.t(lang, "title_loading")
	lblTitleStatus.ZIndex = 62
	lblTitleStatus.Parent = titleCard
	addTextLimit(lblTitleStatus, 10, 14)

	local btnPlay = mkBtn(titleCard, "PlayBtn", Localization.t(lang, "btn_play"), UDim2.new(0.62, 0, 0, 46), UDim2.new(0.19, 0, 0, 156), THEME.emerald)
	btnPlay.ZIndex = 62
	btnPlay.BackgroundTransparency = 0.45
	btnPlay.AutoButtonColor = false

	local btnTitleLang = mkBtn(titleCard, "TitleLangBtn", Localization.t(lang, "title_lang_btn"), UDim2.new(0.46, 0, 0, 44), UDim2.new(0.27, 0, 0, 210), THEME.surfaceAlt)
	btnTitleLang.ZIndex = 62

	local titleReadyRendered = false
	local function refreshTitleTexts()
		local ready = profileLoaded or (os.clock() - titleOpenedAt >= 5)
		titleReadyRendered = ready
		lblTitleName.Text = Localization.t(lang, "title_name")
		lblTitleSub.Text = Localization.t(lang, "title_sub")
		lblTitleStatus.Text = Localization.t(lang, if ready then "title_ready" else "title_loading")
		lblTitleStatus.TextColor3 = if ready then THEME.emerald else THEME.cyan
		btnPlay.Text = Localization.t(lang, "btn_play")
		btnPlay.BackgroundTransparency = if ready then 0 else 0.45
		btnPlay.BackgroundColor3 = if ready then THEME.emerald else THEME.surfaceAlt
		btnTitleLang.Text = Localization.t(lang, "title_lang_btn")
	end
	refreshTitleTexts()
	local cdSmoothAccum = 0.0
	local stormSmoothAccum = 0.0

	local function applySpectateCamera()
		if inTitle then
			specBar.Visible = false
			return
		end
		local cam = Workspace.CurrentCamera
		if not cam then
			return
		end
		local activePlayPhase = lastState ~= nil and (lastState.phase == "INFILTRATE" or lastState.phase == "ESCAPE")
		if activePlayPhase and (currentSpectating or currentEliminated) and #specTargets > 0 then
			if specIndex > #specTargets then
				specIndex = 1
			elseif specIndex < 1 then
				specIndex = #specTargets
			end
			local tgt = specTargets[specIndex]
			local targetPlr = Players:GetPlayerByUserId(tgt.userId)
			local tChar = if targetPlr then targetPlr.Character else nil
			local tHum = if tChar then tChar:FindFirstChildOfClass("Humanoid") else nil
			if tHum then
				cam.CameraSubject = tHum
			end
			lblSpec.Text = Localization.tf(lang, "spec_label", { name = tgt.name } :: Vars)
			specBar.Visible = true
		else
			specBar.Visible = false
			local myChar = plr.Character
			local myHum = if myChar then myChar:FindFirstChildOfClass("Humanoid") else nil
			if myHum and cam.CameraSubject ~= myHum then
				cam.CameraSubject = myHum
			end
		end
	end

	btnSpecPrev.MouseButton1Click:Connect(function()
		specIndex -= 1
		applySpectateCamera()
	end)
	btnSpecNext.MouseButton1Click:Connect(function()
		specIndex += 1
		applySpectateCamera()
	end)

	local function isFlipLocked(): boolean
		local inSummary = lastState == nil or lastState.phase == "ROUND_SUMMARY" or lastState.phase == "INTERMISSION"
		return currentCaptured or currentEliminated or currentSpectating or inSummary
	end

	local function fireFlip()
		if isFlipLocked() or currentFlipCd > 0 then
			return
		end
		remotes.flipGravity:FireServer()
	end

	local function fireAction()
		local inPlay = lastState ~= nil and (lastState.phase == "INFILTRATE" or lastState.phase == "ESCAPE")
		if not inPlay or currentCaptured or currentEliminated or currentSpectating or currentContext == "NONE" then
			return
		end
		remotes.heistAction:FireServer(if currentRole == "GUARD" then "capture" else "interact")
		EffectsAndAudioController.playTone(1.3, 0.25)
	end

	local function fireStormDirect()
		if currentRole ~= "GUARD" or currentStormCd > 0 or isFlipLocked() then
			return
		end
		remotes.heistAction:FireServer("storm")
	end

	btnFlip.MouseButton1Click:Connect(fireFlip)
	btnAct.MouseButton1Click:Connect(fireAction)
	btnStorm.MouseButton1Click:Connect(fireStormDirect)
	btnSwap.MouseButton1Click:Connect(function()
		remotes.switchTeam:FireServer()
	end)

	UserInputService.InputBegan:Connect(function(inputObj: InputObject, gameProcessed: boolean)
		if gameProcessed or inTitle then
			return
		end
		if inputObj.KeyCode == Enum.KeyCode.Q then
			fireFlip()
		elseif inputObj.KeyCode == Enum.KeyCode.E then
			fireAction()
		elseif inputObj.KeyCode == Enum.KeyCode.R then
			fireStormDirect()
		end
	end)

	-- Shop Modal 4 Tab (AutomaticCanvasSize = Y)
	local shop = Instance.new("Frame")
	shop.Name = "ShopModal"
	shop.AnchorPoint = Vector2.new(0.5, 0.5)
	shop.Position = UDim2.new(0.5, 0, 0.5, 0)
	shop.Size = UDim2.new(0.94, 0, 0, 356)
	shop.BackgroundColor3 = THEME.bgDark
	shop.Visible = false
	shop.ZIndex = 20
	shop.Parent = gui
	corner(shop, 14)
	stroke(shop, THEME.violet, 2)
	addPanelGradient(shop, THEME.surface, THEME.bgDark)
	local smax = Instance.new("UISizeConstraint")
	smax.MaxSize = Vector2.new(460, 400)
	smax.Parent = shop

	local shopHeader = Instance.new("TextLabel")
	shopHeader.Size = UDim2.new(0.68, 0, 0, 30)
	shopHeader.Position = UDim2.new(0, 14, 0, 8)
	shopHeader.BackgroundTransparency = 1
	shopHeader.TextColor3 = Color3.fromRGB(216, 180, 254)
	shopHeader.Font = Enum.Font.GothamBold
	shopHeader.TextScaled = true
	shopHeader.TextXAlignment = Enum.TextXAlignment.Left
	shopHeader.Text = Localization.t(lang, "btn_shop")
	shopHeader.Parent = shop
	addTextLimit(shopHeader, 11, 16)

	local closeShop = mkBtn(shop, "CloseShop", Localization.t(lang, "btn_close"), UDim2.new(0, 74, 0, 40), UDim2.new(1, -84, 0, 8), Color3.fromRGB(220, 38, 38))
	closeShop.MouseButton1Click:Connect(function()
		shop.Visible = false
	end)

	local tabRow = Instance.new("Frame")
	tabRow.Size = UDim2.new(1, -24, 0, 40)
	tabRow.Position = UDim2.new(0, 12, 0, 50)
	tabRow.BackgroundTransparency = 1
	tabRow.Parent = shop
	local btnTabUpg = mkBtn(tabRow, "TabUpg", "⬆ " .. Localization.t(lang, "tab_upgrades"), UDim2.new(0.24, 0, 1, 0), UDim2.new(0, 0, 0, 0), Color3.fromRGB(147, 51, 234))
	local btnTabSkins = mkBtn(tabRow, "TabSkins", "🎨 " .. Localization.t(lang, "tab_skins"), UDim2.new(0.24, 0, 1, 0), UDim2.new(0.253, 0, 0, 0), THEME.surface)
	local btnTabPass = mkBtn(tabRow, "TabPass", "★ " .. Localization.t(lang, "tab_passes"), UDim2.new(0.24, 0, 1, 0), UDim2.new(0.506, 0, 0, 0), THEME.surface)
	local btnTabGifts = mkBtn(tabRow, "TabGifts", "🎁 " .. Localization.t(lang, "tab_gifts"), UDim2.new(0.24, 0, 1, 0), UDim2.new(0.759, 0, 0, 0), THEME.surface)
	local giftsTabDot = mkRedDot(btnTabGifts)
	local showPasses = MonetizationConfig.canUseStudioFreeTest() or (MonetizationConfig.SALES_ENABLED and MonetizationConfig.isLiveReady())
	btnTabPass.Visible = showPasses
	if not showPasses then
		for index, btn in ipairs({ btnTabUpg, btnTabSkins, btnTabGifts }) do
			btn.Size = UDim2.new(1 / 3, -4, 1, 0)
			btn.Position = UDim2.new((index - 1) / 3, 2, 0, 0)
		end
	end

	local function makeTabScroll(name: string): ScrollingFrame
		local sc = Instance.new("ScrollingFrame")
		sc.Name = name
		sc.Size = UDim2.new(1, -24, 1, -106)
		sc.Position = UDim2.new(0, 12, 0, 96)
		sc.BackgroundTransparency = 1
		sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
		sc.CanvasSize = UDim2.new(0, 0, 0, 0)
		sc.ScrollBarThickness = 4
		sc.Visible = false
		sc.Parent = shop
		local ll = Instance.new("UIListLayout")
		ll.Padding = UDim.new(0, 6)
		ll.Parent = sc
		return sc
	end

	local scrollUpg = makeTabScroll("ScrollUpgrades")
	local scrollSkins = makeTabScroll("ScrollSkins")
	local scrollPasses = makeTabScroll("ScrollPasses")
	local scrollGifts = makeTabScroll("ScrollGifts")

	-- Tab 1: Upgrades
	local upgButtons: { [string]: { btn: TextButton, nameEn: string, nameVi: string, baseCost: number, stepCost: number, maxLevel: number } } = {}
	for _, upg in ipairs(GameConfig.F2P_UPGRADES) do
		local ub = mkBtn(scrollUpg, "Upg_" .. upg.id, upg.nameEn, UDim2.new(1, -8, 0, 42), UDim2.new(0, 0, 0, 0), THEME.surface)
		local uIdCopy = upg.id
		ub.MouseButton1Click:Connect(function()
			remotes.shopAction:FireServer("upgrade", uIdCopy)
		end)
		upgButtons[upg.id] = { btn = ub, nameEn = upg.nameEn, nameVi = upg.nameVi, baseCost = upg.baseCost, stepCost = upg.stepCost, maxLevel = upg.maxLevel }
	end

	-- Tab 2: 5 Skin Súng (ViewportFrame 3D) + 6 Thành tựu
	local skinButtons: { [string]: { btn: TextButton, lbl: TextLabel, nameEn: string, nameVi: string, cost: number, passKey: string } } = {}
	local skinPreviewModels: { Model } = {}
	for _, sk in ipairs(GameConfig.GUN_SKINS) do
		local row = Instance.new("Frame")
		row.Name = "SkinRow_" .. sk.id
		row.Size = UDim2.new(1, -8, 0, 54)
		row.BackgroundColor3 = THEME.surface
		row.Parent = scrollSkins
		corner(row, 10)
		addPanelGradient(row, THEME.surfaceAlt, THEME.surface)
		local vp, previewModel = mkGunViewport(row, sk.id)
		vp.Position = UDim2.fromOffset(6, 5)
		table.insert(skinPreviewModels, previewModel)

		local sLbl = Instance.new("TextLabel")
		sLbl.Name = "SkinName"
		sLbl.Position = UDim2.fromOffset(64, 6)
		sLbl.Size = UDim2.new(1, -206, 1, -12)
		sLbl.BackgroundTransparency = 1
		sLbl.TextColor3 = THEME.textMain
		sLbl.Font = Enum.Font.GothamBold
		sLbl.TextScaled = true
		sLbl.TextXAlignment = Enum.TextXAlignment.Left
		sLbl.Text = sk.nameEn
		sLbl.Parent = row
		addTextLimit(sLbl, 10, 13)

		local sb = mkBtn(row, "Skin_" .. sk.id, "", UDim2.fromOffset(130, 44), UDim2.new(1, -135, 0.5, -22), THEME.surfaceAlt)
		local sIdCopy = sk.id
		sb.MouseButton1Click:Connect(function()
			remotes.shopAction:FireServer("skin", sIdCopy)
		end)
		skinButtons[sk.id] = { btn = sb, lbl = sLbl, nameEn = sk.nameEn, nameVi = sk.nameVi, cost = sk.cost, passKey = sk.passKey }
	end
	local achHeader = Instance.new("TextLabel")
	achHeader.Size = UDim2.new(1, -8, 0, 24)
	achHeader.BackgroundTransparency = 1
	achHeader.TextColor3 = Color3.fromRGB(250, 204, 21)
	achHeader.Font = Enum.Font.GothamBold
	achHeader.TextScaled = true
	achHeader.TextXAlignment = Enum.TextXAlignment.Left
	achHeader.Text = Localization.t(lang, "ach_section")
	achHeader.Parent = scrollSkins
	addTextLimit(achHeader, 10, 14)

	local achLabels: { [string]: { lbl: TextLabel, labelKey: string, reward: number } } = {}
	for _, ach in ipairs(GameConfig.ACHIEVEMENTS) do
		local al = Instance.new("TextLabel")
		al.Size = UDim2.new(1, -8, 0, 26)
		al.BackgroundColor3 = THEME.surface
		al.BackgroundTransparency = 0.25
		al.TextColor3 = Color3.fromRGB(226, 232, 240)
		al.Font = Enum.Font.GothamMedium
		al.TextScaled = true
		al.TextXAlignment = Enum.TextXAlignment.Left
		al.Parent = scrollSkins
		corner(al, 6)
		addTextLimit(al, 9, 12)
		achLabels[ach.id] = { lbl = al, labelKey = ach.labelKey, reward = ach.reward }
	end

	-- Tab 3: GamePasses (có [OWNED]) & DevProducts
	local ownedPassCache: { [string]: boolean } = {}
	local passButtons: { [string]: { btn: TextButton, nameEn: string, priceRobux: number } } = {}
	for passKey, spec in pairs(MonetizationConfig.GAMEPASSES) do
		local pb = mkBtn(scrollPasses, "Pass_" .. passKey, "", UDim2.new(1, -8, 0, 40), UDim2.new(0, 0, 0, 0), Color3.fromRGB(180, 83, 9))
		local pkCopy = passKey
		pb.MouseButton1Click:Connect(function()
			if not ownedPassCache[pkCopy] then
				remotes.monetizeRequest:FireServer("gamepass", pkCopy)
			end
		end)
		passButtons[passKey] = { btn = pb, nameEn = spec.nameEn, priceRobux = spec.priceRobux }
	end
	for prodKey, prodSpec in pairs(MonetizationConfig.DEV_PRODUCTS) do
		local db = mkBtn(scrollPasses, "Prod_" .. prodKey, prodSpec.nameEn .. " (" .. tostring(prodSpec.priceRobux) .. " R$)", UDim2.new(1, -8, 0, 40), UDim2.new(0, 0, 0, 0), Color3.fromRGB(14, 116, 144))
		local prCopy = prodKey
		db.MouseButton1Click:Connect(function()
			remotes.monetizeRequest:FireServer("product", prCopy)
		end)
	end

	-- Tab 4: Daily 7 ngày + Daily Quest xoay vòng + Giftcodes
	local dailyRow = Instance.new("Frame")
	dailyRow.Size = UDim2.new(1, -8, 0, 42)
	dailyRow.BackgroundTransparency = 1
	dailyRow.Parent = scrollGifts
	local dayBoxes: { TextLabel } = {}
	for d = 1, 7 do
		local box = Instance.new("TextLabel")
		box.Size = UDim2.new(0.132, 0, 1, 0)
		box.Position = UDim2.new((d - 1) * 0.144, 0, 0, 0)
		box.BackgroundColor3 = THEME.surface
		box.TextColor3 = Color3.fromRGB(226, 232, 240)
		box.Font = Enum.Font.GothamBold
		box.TextScaled = true
		box.Text = "D" .. tostring(d)
		box.Parent = dailyRow
		corner(box, 6)
		addTextLimit(box, 8, 11)
		dayBoxes[d] = box
	end
	local lblDay7Hint = Instance.new("TextLabel")
	lblDay7Hint.Size = UDim2.new(1, -8, 0, 20)
	lblDay7Hint.BackgroundTransparency = 1
	lblDay7Hint.TextColor3 = Color3.fromRGB(125, 211, 252)
	lblDay7Hint.Font = Enum.Font.GothamBold
	lblDay7Hint.TextScaled = true
	lblDay7Hint.Text = Localization.t(lang, "daily_day7_hint")
	lblDay7Hint.Parent = scrollGifts
	addTextLimit(lblDay7Hint, 9, 12)

	local btnDaily = mkBtn(scrollGifts, "DailyBtn", Localization.t(lang, "btn_daily"), UDim2.new(1, -8, 0, 40), UDim2.new(0, 0, 0, 0), Color3.fromRGB(37, 99, 235))
	btnDaily.MouseButton1Click:Connect(function()
		remotes.shopAction:FireServer("daily", "")
	end)
	local btnQuest = mkBtn(scrollGifts, "QuestBtn", "", UDim2.new(1, -8, 0, 40), UDim2.new(0, 0, 0, 0), Color3.fromRGB(147, 51, 234))
	btnQuest.MouseButton1Click:Connect(function()
		remotes.shopAction:FireServer("quest", "")
	end)
	local codeRow = Instance.new("Frame")
	codeRow.Size = UDim2.new(1, -8, 0, 40)
	codeRow.BackgroundTransparency = 1
	codeRow.Parent = scrollGifts
	local codeBox = Instance.new("TextBox")
	codeBox.Size = UDim2.new(0.64, 0, 1, 0)
	codeBox.BackgroundColor3 = THEME.surface
	codeBox.TextColor3 = Color3.fromRGB(248, 250, 252)
	codeBox.PlaceholderText = "GRAVITY12 / HEISTGOLD"
	codeBox.Text = ""
	codeBox.Font = Enum.Font.Gotham
	codeBox.TextSize = 13
	codeBox.Parent = codeRow
	corner(codeBox, 8)
	local btnRedeem = mkBtn(codeRow, "RedeemBtn", Localization.t(lang, "btn_redeem"), UDim2.new(0.33, 0, 1, 0), UDim2.new(0.67, 0, 0, 0), Color3.fromRGB(22, 163, 74))
	local function submitCode()
		if #codeBox.Text > 0 then
			remotes.shopAction:FireServer("code", codeBox.Text)
			codeBox.Text = ""
		end
	end
	btnRedeem.MouseButton1Click:Connect(submitCode)
	codeBox.FocusLost:Connect(function(enterPressed: boolean)
		if enterPressed then
			submitCode()
		end
	end)

	local function setShopTab(tab: ShopTab)
		activeTab = tab
		scrollUpg.Visible = tab == "upgrades"
		scrollSkins.Visible = tab == "skins"
		scrollPasses.Visible = tab == "passes"
		scrollGifts.Visible = tab == "gifts"
		btnTabUpg.BackgroundColor3 = if tab == "upgrades" then Color3.fromRGB(147, 51, 234) else THEME.surface
		btnTabSkins.BackgroundColor3 = if tab == "skins" then Color3.fromRGB(147, 51, 234) else THEME.surface
		btnTabPass.BackgroundColor3 = if tab == "passes" then Color3.fromRGB(147, 51, 234) else THEME.surface
		btnTabGifts.BackgroundColor3 = if tab == "gifts" then Color3.fromRGB(147, 51, 234) else THEME.surface
	end
	setShopTab(activeTab)
	btnTabUpg.MouseButton1Click:Connect(function()
		setShopTab("upgrades")
	end)
	btnTabSkins.MouseButton1Click:Connect(function()
		setShopTab("skins")
	end)
	btnTabPass.MouseButton1Click:Connect(function()
		setShopTab("passes")
	end)
	btnTabGifts.MouseButton1Click:Connect(function()
		setShopTab("gifts")
	end)

	-- Help modal
	local helpModal = Instance.new("Frame")
	helpModal.Name = "helpModal"
	helpModal.AnchorPoint = Vector2.new(0.5, 0.5)
	helpModal.Position = UDim2.new(0.5, 0, 0.5, 0)
	helpModal.Size = UDim2.new(0.92, 0, 0, 220)
	helpModal.BackgroundColor3 = THEME.bgDark
	helpModal.Visible = false
	helpModal.ZIndex = 20
	helpModal.Parent = gui
	corner(helpModal, 14)
	stroke(helpModal, THEME.violet, 2)
	addPanelGradient(helpModal, THEME.surface, THEME.bgDark)
	local hmax = Instance.new("UISizeConstraint")
	hmax.MaxSize = Vector2.new(430, 240)
	hmax.Parent = helpModal

	local helpText = Instance.new("TextLabel")
	helpText.Size = UDim2.new(1, -24, 1, -60)
	helpText.Position = UDim2.new(0, 12, 0, 12)
	helpText.BackgroundTransparency = 1
	helpText.TextColor3 = Color3.fromRGB(226, 232, 240)
	helpText.Font = Enum.Font.Gotham
	helpText.TextWrapped = true
	helpText.TextSize = 13
	helpText.TextYAlignment = Enum.TextYAlignment.Top
	helpText.Text = actionLabel("help_body")
	helpText.Parent = helpModal

	local btnCloseHelp = mkBtn(helpModal, "CloseHelp", Localization.t(lang, "btn_close"), UDim2.new(0, 110, 0, 40), UDim2.new(0.5, -55, 1, -46), THEME.surfaceAlt)
	btnCloseHelp.MouseButton1Click:Connect(function()
		helpModal.Visible = false
	end)

	-- Settings Modal (Ngôn ngữ, BGM/SFX, Đồ họa 3 mức, ReduceMotion, CameraFlip, Help)
	local settingsModal = Instance.new("Frame")
	settingsModal.Name = "SettingsModal"
	settingsModal.AnchorPoint = Vector2.new(0.5, 0.5)
	settingsModal.Position = UDim2.new(0.5, 0, 0.5, 0)
	settingsModal.Size = UDim2.new(0.92, 0, 0, 384)
	settingsModal.BackgroundColor3 = THEME.bgDark
	settingsModal.Visible = false
	settingsModal.ZIndex = 20
	settingsModal.Parent = gui
	corner(settingsModal, 14)
	stroke(settingsModal, THEME.cyan, 2)
	addPanelGradient(settingsModal, THEME.surface, THEME.bgDark)
	local stMax = Instance.new("UISizeConstraint")
	stMax.MaxSize = Vector2.new(390, 384)
	stMax.Parent = settingsModal

	local setHeader = Instance.new("TextLabel")
	setHeader.Size = UDim2.new(0.66, 0, 0, 30)
	setHeader.Position = UDim2.new(0, 14, 0, 10)
	setHeader.BackgroundTransparency = 1
	setHeader.TextColor3 = Color3.fromRGB(125, 211, 252)
	setHeader.Font = Enum.Font.GothamBold
	setHeader.TextScaled = true
	setHeader.TextXAlignment = Enum.TextXAlignment.Left
	setHeader.Text = Localization.t(lang, "settings_title")
	setHeader.Parent = settingsModal
	addTextLimit(setHeader, 11, 16)

	local btnCloseSet = mkBtn(settingsModal, "CloseSettings", Localization.t(lang, "btn_close"), UDim2.new(0, 74, 0, 40), UDim2.new(1, -84, 0, 8), Color3.fromRGB(220, 38, 38))
	btnCloseSet.MouseButton1Click:Connect(function()
		settingsModal.Visible = false
	end)

	local settingsScroll = Instance.new("ScrollingFrame")
	settingsScroll.Name = "SettingsScroll"
	settingsScroll.Size = UDim2.new(1, -24, 1, -64)
	settingsScroll.Position = UDim2.new(0, 12, 0, 54)
	settingsScroll.BackgroundTransparency = 1
	settingsScroll.BorderSizePixel = 0
	settingsScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	settingsScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	settingsScroll.ScrollBarThickness = 4
	settingsScroll.Parent = settingsModal
	local settingsPad = Instance.new("UIPadding")
	settingsPad.PaddingTop = UDim.new(0, 2)
	settingsPad.PaddingBottom = UDim.new(0, 2)
	settingsPad.PaddingLeft = UDim.new(0, 2)
	settingsPad.PaddingRight = UDim.new(0, 6)
	settingsPad.Parent = settingsScroll
	local settingsList = Instance.new("UIListLayout")
	settingsList.Padding = UDim.new(0, 5)
	settingsList.SortOrder = Enum.SortOrder.LayoutOrder
	settingsList.Parent = settingsScroll

	local btnSetLang = mkBtn(settingsScroll, "SetLangBtn", "", UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 0, 0), THEME.surfaceAlt)
	btnSetLang.LayoutOrder = 1
	local btnSetBgm = mkBtn(settingsScroll, "SetBgmBtn", "", UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 0, 0), THEME.surface)
	btnSetBgm.LayoutOrder = 2
	local btnSetSfx = mkBtn(settingsScroll, "SetSfxBtn", "", UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 0, 0), THEME.surface)
	btnSetSfx.LayoutOrder = 3
	local btnSetGraphics = mkBtn(settingsScroll, "SetGraphicsBtn", "", UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 0, 0), THEME.surface)
	btnSetGraphics.LayoutOrder = 4
	local btnSetMotion = mkBtn(settingsScroll, "SetMotionBtn", "", UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 0, 0), THEME.surface)
	btnSetMotion.LayoutOrder = 5
	local btnSetCam = mkBtn(settingsScroll, "SetCamBtn", "", UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 0, 0), THEME.surface)
	btnSetCam.LayoutOrder = 6
	local btnSetHelp = mkBtn(settingsScroll, "SetHelpBtn", Localization.t(lang, "settings_help"), UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 0, 0), Color3.fromRGB(147, 51, 234))
	btnSetHelp.LayoutOrder = 7

	local lastServerGraphicsQuality: number? = nil
	local pendingGraphicsQuality: number? = nil
	local pendingGraphicsDeadline = 0.0

	local function refreshSettingsTexts()
		setHeader.Text = Localization.t(lang, "settings_title")
		btnCloseSet.Text = Localization.t(lang, "btn_close")
		btnSetLang.Text = Localization.t(lang, "settings_lang") .. ": " .. string.upper(lang)
		btnSetBgm.Text = Localization.t(lang, "settings_bgm") .. ": " .. tostring(math.floor(EffectsAndAudioController.getBgmVolume() * 100 + 0.5)) .. "%"
		local sfxPct = if EffectsAndAudioController.isSfxEnabled() then math.floor(EffectsAndAudioController.getSfxVolume() * 100 + 0.5) else 0
		btnSetSfx.Text = Localization.t(lang, "settings_sfx") .. ": " .. tostring(sfxPct) .. "%"
		local gfxLevel = EffectsAndAudioController.getGraphicsQuality()
		local gfxLabel = if gfxLevel == 1
			then Localization.t(lang, "opt_gfx_low")
			elseif gfxLevel == 3 then Localization.t(lang, "opt_gfx_high")
			else Localization.t(lang, "opt_gfx_med")
		btnSetGraphics.Text = Localization.t(lang, "settings_graphics") .. ": " .. gfxLabel
		btnSetMotion.Text = Localization.t(lang, "settings_reduce_motion") .. ": " .. Localization.t(lang, if EffectsAndAudioController.isReduceMotion() then "opt_on" else "opt_off")
		btnSetCam.Text = Localization.t(lang, "settings_cam_flip") .. ": " .. Localization.t(lang, if GravityController.isFullCameraFlip() then "opt_cam_full" else "opt_cam_comfort")
		btnSetHelp.Text = Localization.t(lang, "settings_help")
	end
	refreshSettingsTexts()

	local function refreshShop(st: StatePayload)
		shopHeader.Text = "🛒 " .. Localization.t(lang, "btn_shop")
		closeShop.Text = Localization.t(lang, "btn_close")
		btnTabUpg.Text = "⬆ " .. Localization.t(lang, "tab_upgrades")
		btnTabSkins.Text = "🎨 " .. Localization.t(lang, "tab_skins")
		btnTabPass.Text = "★ " .. Localization.t(lang, "tab_passes")
		btnTabGifts.Text = "🎁 " .. Localization.t(lang, "tab_gifts")
		btnRedeem.Text = Localization.t(lang, "btn_redeem")
		btnDaily.Text = Localization.t(lang, "btn_daily")
		btnDaily.BackgroundColor3 = if st.playerData.dailyClaimedToday then Color3.fromRGB(21, 128, 61) else Color3.fromRGB(37, 99, 235)
		lblDay7Hint.Text = Localization.t(lang, "daily_day7_hint")
		achHeader.Text = Localization.t(lang, "ach_section")

		if st.playerData.dailyQuestClaimed then
			btnQuest.Text = Localization.t(lang, "btn_quest_claimed")
		else
			local qDesc = Localization.tf(lang, st.playerData.dailyQuestLabelKey, { goal = st.playerData.dailyQuestGoal } :: Vars)
			btnQuest.Text = qDesc .. " (" .. tostring(st.playerData.dailyQuestProgress) .. "/" .. tostring(st.playerData.dailyQuestGoal) .. ")"
		end

		local unit = Localization.t(lang, "currency_unit")
		local maxBadge = Localization.t(lang, "badge_max")
		for uId, info in pairs(upgButtons) do
			local lvl = st.playerData.upgrades[uId] or 0
			local label = if lang == "vi" then info.nameVi else info.nameEn
			if lvl >= info.maxLevel then
				info.btn.Text = label .. " [" .. maxBadge .. "]"
			else
				info.btn.Text = label .. " Lv." .. tostring(lvl) .. "/" .. tostring(info.maxLevel) .. " · " .. tostring(info.baseCost + lvl * info.stepCost) .. " " .. unit
			end
		end

		for sId, sInfo in pairs(skinButtons) do
			local sLabel = if lang == "vi" then sInfo.nameVi else sInfo.nameEn
			sInfo.lbl.Text = sLabel
			local owned = st.playerData.ownedSkins[sId] == true
			local equipped = st.playerData.equippedSkin == sId
			if equipped then
				sInfo.btn.Text = Localization.t(lang, "badge_equipped")
				sInfo.btn.BackgroundColor3 = Color3.fromRGB(22, 163, 74)
			elseif owned then
				sInfo.btn.Text = Localization.t(lang, "badge_equip")
				sInfo.btn.BackgroundColor3 = Color3.fromRGB(14, 116, 144)
			elseif sInfo.passKey ~= "" then
				sInfo.btn.Text = Localization.t(lang, "badge_pass_req")
				sInfo.btn.BackgroundColor3 = Color3.fromRGB(180, 83, 9)
			else
				sInfo.btn.Text = tostring(sInfo.cost) .. " " .. unit
				sInfo.btn.BackgroundColor3 = THEME.surfaceAlt
			end
		end

		for aId, aInfo in pairs(achLabels) do
			local done = st.playerData.achievements[aId] == true
			local mark = if done then "[✓] " else "[ ] "
			aInfo.lbl.Text = "  " .. mark .. Localization.t(lang, aInfo.labelKey) .. " (+" .. tostring(aInfo.reward) .. " " .. unit .. ")"
			aInfo.lbl.TextColor3 = if done then Color3.fromRGB(74, 222, 128) else Color3.fromRGB(226, 232, 240)
		end

		ownedPassCache = st.playerData.ownedPasses
		local passPrefix = Localization.t(lang, "shop_pass_prefix")
		for passKey, pInfo in pairs(passButtons) do
			if ownedPassCache[passKey] then
				pInfo.btn.Text = passPrefix .. ": " .. pInfo.nameEn .. " [" .. Localization.t(lang, "badge_owned") .. "]"
				pInfo.btn.BackgroundColor3 = Color3.fromRGB(21, 128, 61)
			else
				pInfo.btn.Text = passPrefix .. ": " .. pInfo.nameEn .. " (" .. tostring(pInfo.priceRobux) .. " R$)"
				pInfo.btn.BackgroundColor3 = Color3.fromRGB(180, 83, 9)
			end
		end

		for d = 1, 7 do
			local box = dayBoxes[d]
			local dayTag = Localization.tf(lang, "day_short", { n = d } :: Vars)
			box.Text = dayTag .. "\n" .. tostring(GameConfig.DAILY_REWARDS[d] or 100)
			if d <= st.playerData.dailyStreak then
				box.BackgroundColor3 = Color3.fromRGB(21, 128, 61)
			elseif d == (st.playerData.dailyStreak % 7) + 1 and not st.playerData.dailyClaimedToday then
				box.BackgroundColor3 = Color3.fromRGB(217, 119, 6)
			elseif d == 7 then
				box.BackgroundColor3 = Color3.fromRGB(14, 116, 144)
			else
				box.BackgroundColor3 = THEME.surface
			end
		end
	end

	local function isAnyModalOpen(): boolean
		return shop.Visible or settingsModal.Visible or helpModal.Visible
	end

	local function applyTutLayout()
		local L = lastLayout
		if not L then
			return
		end
		if tutExpanded then
			placeRect(tutBox, L.tutExpanded)
			tutBody.Visible = true
			tutTitle.Size = UDim2.new(1, -106, 0, 32)
			tutTitle.Position = UDim2.new(0, 8, 0, 6)
			btnTutToggle.Text = Localization.t(lang, "tut_collapse")
		else
			placeRect(tutBox, L.tutCollapsed)
			tutBody.Visible = false
			tutTitle.Size = UDim2.new(1, -106, 1, -8)
			tutTitle.Position = UDim2.new(0, 8, 0, 4)
			btnTutToggle.Text = Localization.t(lang, "tut_expand")
		end
	end

	local function refreshTutVisibility(st: StatePayload?)
		if not st then
			tutBox.Visible = false
			return
		end
		local tut = st.playerData.tutorial
		if not inTitle and not tut.completed and not st.playerData.spectating and st.phase ~= "ROUND_SUMMARY" and not isAnyModalOpen() then
			tutBox.Visible = true
			btnTutSkip.Text = Localization.t(lang, "tut_skip")
			local s1 = actionLabel("tut_step_1")
			local s2 = actionLabel("tut_step_2")
			local s3 = actionLabel("tut_step_3")
			local c1 = if tut.didFlip then "[✓] " else "[ ] "
			local c2 = if tut.didHack then "[✓] " else "[ ] "
			local c3 = if tut.didFinishObjective then "[✓] " else "[ ] "
			local doneCount = (if tut.didFlip then 1 else 0) + (if tut.didHack then 1 else 0) + (if tut.didFinishObjective then 1 else 0)
			local nextStep = if not tut.didFlip then s1 elseif not tut.didHack then s2 else s3
			if tutExpanded then
				tutTitle.Text = Localization.t(lang, "tut_title")
			else
				tutTitle.Text = Localization.tf(lang, "tut_done_count", { done = doneCount, step = nextStep } :: Vars)
			end
			tutBody.Text = table.concat({ c1 .. s1, c2 .. s2, c3 .. s3 }, "\n")
			applyTutLayout()
		else
			tutBox.Visible = false
		end
	end

	btnTutToggle.MouseButton1Click:Connect(function()
		tutExpanded = not tutExpanded
		refreshTutVisibility(lastState)
	end)

	local function relayout()
		local sz = gui.AbsoluteSize
		if sz.X < 10 or sz.Y < 10 then
			return
		end
		local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		local inset = GuiService:GetGuiInset()
		local L = HudLayout.compute(sz.X, sz.Y, touch, inset.Y)
		lastLayout = L
		if not tutLayoutInit then
			tutLayoutInit = true
			tutExpanded = not (L.narrow or touch)
		end
		placeRect(top, L.topBar)
		placeRect(lblStatus, L.statusRect)
		placeRect(lblCoins, L.coinsRect)
		placeRect(btnSwap, L.topButtons[1])
		placeRect(btnShop, L.topButtons[2])
		placeRect(btnSettings, L.topButtons[3])
		placeRect(banner, L.banner)
		placeRect(statusMeter, L.statusMeter)
		toastBaseX = L.toast.x
		toastBaseY = L.toast.y
		placeRect(toast, L.toast)
		placeRect(dock, L.dock)
		placeRect(specBar, L.specBar)
		placeRect(votePanel, L.votePanel)
		placeRect(shop, L.shopModal)
		placeRect(settingsModal, L.settingsModal)
		placeRect(helpModal, L.helpModal)
		placeRect(summaryPanel, L.summaryPanel)
		applyTutLayout()
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)
	UserInputService.LastInputTypeChanged:Connect(relayout)
	relayout()

	local function updateCdFills()
		if currentFlipCd > 0.05 then
			flipCdFill.Visible = true
			flipCdFill.Size = UDim2.new(1, 0, math.clamp(currentFlipCd / math.max(0.1, flipCdMax), 0, 1), 0)
		else
			flipCdFill.Visible = false
			flipCdFill.Size = UDim2.new(1, 0, 0, 0)
		end
		if currentStormCd > 0.05 then
			stormCdFill.Visible = true
			stormCdFill.Size = UDim2.new(1, 0, math.clamp(currentStormCd / math.max(1, stormCdMax), 0, 1), 0)
		else
			stormCdFill.Visible = false
			stormCdFill.Size = UDim2.new(1, 0, 0, 0)
		end
	end

	local function renderFlipButtonVisual()
		if isFlipLocked() then
			btnFlip.Text = Localization.t(lang, "btn_locked")
			btnFlip.BackgroundColor3 = THEME.surfaceAlt
			btnFlip.BackgroundTransparency = 0.45
		elseif currentFlipCd > 0.05 then
			btnFlip.Text = "⇅ " .. actionLabel("btn_flip") .. " (" .. tostring(math.ceil(currentFlipCd * 10) / 10) .. "s)"
			btnFlip.BackgroundColor3 = Color3.fromRGB(147, 51, 234)
			btnFlip.BackgroundTransparency = 0.15
		else
			btnFlip.Text = "⇅ " .. actionLabel("btn_flip")
			btnFlip.BackgroundColor3 = Color3.fromRGB(147, 51, 234)
			btnFlip.BackgroundTransparency = 0
		end
		updateCdFills()
	end

	local function renderActionButton(st: StatePayload)
		local act = st.playerData.contextAction
		local guard = currentRole == "GUARD" and act ~= "NONE"
		btnStorm.Visible = guard
		btnStorm.Text = "🌀 " .. actionLabel("btn_storm_r") .. (if currentStormCd > 0 then " " .. tostring(math.ceil(currentStormCd)) .. "s" else "")
		btnStorm.BackgroundTransparency = if currentStormCd > 0 then 0.45 else 0
		btnFlip.Size = UDim2.new(if guard then 0.30 else 0.46, 0, 0, 46)
		btnAct.Size = btnFlip.Size
		btnAct.Position = UDim2.new(if guard then 0.35 else 0.515, 0, 0, 6)
		btnStorm.Size = UDim2.new(0.30, 0, 0, 46)
		if act == "NONE" then
			btnAct.Text = Localization.t(lang, "btn_locked")
			btnAct.BackgroundColor3 = THEME.surfaceAlt
			btnAct.BackgroundTransparency = 0.45
		elseif act == "CAPTURE" then
			btnAct.Text = actionLabel("btn_capture")
			btnAct.BackgroundColor3 = Color3.fromRGB(220, 38, 38)
			btnAct.BackgroundTransparency = 0
		elseif act == "DECOY" or act == "INTERACT" then
			btnAct.Text = actionLabel(if act == "DECOY" then "btn_decoy" else "btn_interact")
			btnAct.BackgroundTransparency = 0
			btnAct.BackgroundColor3 = THEME.surfaceAlt
		elseif act == "RESCUE" then
			btnAct.Text = actionLabel("btn_rescue")
			btnAct.BackgroundColor3 = Color3.fromRGB(22, 163, 74)
			btnAct.BackgroundTransparency = 0
		elseif act == "GRAB" then
			btnAct.Text = actionLabel("btn_grab")
			btnAct.BackgroundColor3 = Color3.fromRGB(217, 119, 6)
			btnAct.BackgroundTransparency = 0
		else
			btnAct.Text = actionLabel("btn_hack")
			btnAct.BackgroundColor3 = Color3.fromRGB(14, 165, 233)
			btnAct.BackgroundTransparency = 0
		end
	end

	local function renderState(st: StatePayload)
		local roleTxt = if st.playerData.role == "GUARD" then Localization.t(lang, "role_guard") else Localization.t(lang, "role_thief")
		local gravTxt = if st.playerData.gravityDir == "UP" then Localization.t(lang, "grav_up") else Localization.t(lang, "grav_down")
		lblStatus.Text = roleTxt .. " · " .. tostring(st.hackedCount) .. "/" .. tostring(st.hackedNeeded) .. " · " .. tostring(st.phaseTimer) .. "s"
		lblCoins.Text = tostring(st.playerData.coins) .. " " .. Localization.t(lang, "currency_unit") .. " | " .. gravTxt .. (if st.playerData.persistent then "" else " · " .. Localization.t(lang, "temporary_session"))
		if st.gravityStormActive then
			banner.Text = Localization.tf(lang, "banner_storm_active", { sec = st.stormTimer } :: Vars)
			banner.BackgroundColor3 = Color3.fromRGB(126, 34, 206)
		else
			banner.Text = if lang == "vi" then st.bannerVi else st.bannerEn
			banner.BackgroundColor3 = THEME.surface
		end
		stormBorder.Visible = st.gravityStormActive and not EffectsAndAudioController.isReduceMotion()
		EffectsAndAudioController.setPhaseBgm(st.phase, st.gravityStormActive)
		if lastStormAtm ~= st.gravityStormActive then
			lastStormAtm = st.gravityStormActive
			EffectsAndAudioController.setStormAtmosphere(st.gravityStormActive)
		end

		local hasGiftNotif = (not st.playerData.dailyClaimedToday)
			or (not st.playerData.dailyQuestClaimed and st.playerData.dailyQuestProgress >= st.playerData.dailyQuestGoal)
		shopDot.Visible = hasGiftNotif
		giftsTabDot.Visible = hasGiftNotif

		if inTitle then
			statusMeter.Visible = false
			summaryPanel.Visible = false
			votePanel.Visible = false
			tutBox.Visible = false
			specBar.Visible = false
			refreshTitleTexts()
			refreshShop(st)
			renderFlipButtonVisual()
			renderActionButton(st)
			return
		end

		if st.playerData.captured then
			local maxSec = math.max(1, st.playerData.captureMax)
			setStatusMeter(true, THEME.crimsonDark, st.playerData.captureTimer / maxSec, Localization.tf(lang, "hud_captured_meter", { sec = st.playerData.captureTimer } :: Vars))
		elseif st.playerData.rescueProgress > 0 then
			setStatusMeter(true, THEME.emerald, st.playerData.rescueProgress / 100, Localization.tf(lang, "hud_rescue_meter", { pct = st.playerData.rescueProgress } :: Vars))
		elseif st.playerData.immuneTimer > 0 then
			setStatusMeter(true, THEME.teal, st.playerData.immuneTimer / GameConfig.RESCUE_IMMUNE_SEC, Localization.tf(lang, "hud_immune_tag", { sec = st.playerData.immuneTimer } :: Vars))
		elseif st.playerData.carryingRelic then
			setStatusMeter(true, THEME.amber, 1, Localization.t(lang, "hud_carrying_relic"))
		elseif st.phase == "INTERMISSION" then
			setStatusMeter(true, THEME.surfaceAlt, st.playerData.guardChancePct / 100, Localization.tf(lang, "hud_guard_chance", { pct = st.playerData.guardChancePct } :: Vars))
		else
			setStatusMeter(false, nil, nil, nil)
		end

		if st.phase == "ROUND_SUMMARY" and st.roundSummary then
			local rs = st.roundSummary
			summaryPanel.Visible = true
			sumTitle.Text = Localization.t(lang, if rs.winnerRole == "GUARD" then "summary_title_guard" else "summary_title_thief")
			local statText = Localization.tf(lang, rs.mvpStatKey, { val = rs.mvpValue } :: Vars)
			sumBody.Text = table.concat({
				Localization.t(lang, rs.reasonKey),
				Localization.tf(lang, "summary_duration", { sec = rs.durationSec } :: Vars),
				Localization.tf(lang, "summary_mvp", { name = rs.mvpName, stat = statText } :: Vars),
				Localization.tf(lang, "summary_reward", { coins = rs.myReward } :: Vars),
				Localization.tf(lang, "summary_next_round", { sec = st.phaseTimer } :: Vars),
			}, "\n")
		else
			summaryPanel.Visible = false
		end

		if st.mapVotingOpen and #st.mapOptions >= 2 then
			votePanel.Visible = true
			voteTitle.Text = Localization.t(lang, "vote_title")
			local opt1 = st.mapOptions[1]
			local opt2 = st.mapOptions[2]
			voteId1 = opt1.id
			voteId2 = opt2.id
			local n1 = if lang == "vi" then opt1.nameVi else opt1.nameEn
			local n2 = if lang == "vi" then opt2.nameVi else opt2.nameEn
			voteBtn1.Text = n1 .. " (" .. tostring(opt1.votes) .. ")"
			voteBtn2.Text = n2 .. " (" .. tostring(opt2.votes) .. ")"
			voteBtn1.BackgroundColor3 = if st.playerData.myMapVote == opt1.id then Color3.fromRGB(14, 165, 233) else THEME.surface
			voteBtn2.BackgroundColor3 = if st.playerData.myMapVote == opt2.id then Color3.fromRGB(14, 165, 233) else THEME.surface
		else
			votePanel.Visible = false
		end

		if st.playerData.pendingRole ~= nil then
			btnSwap.Text = "⇄ " .. Localization.t(lang, "btn_swap_queued")
			btnSwap.BackgroundColor3 = Color3.fromRGB(14, 165, 233)
		else
			btnSwap.Text = "⇄ " .. Localization.t(lang, "btn_swap")
			btnSwap.BackgroundColor3 = Color3.fromRGB(147, 51, 234)
		end

		refreshTutVisibility(st)
		WaypointController.update(st, lang)
		refreshShop(st)
		renderFlipButtonVisual()
		renderActionButton(st)
		applySpectateCamera()
	end

	btnShop.MouseButton1Click:Connect(function()
		helpModal.Visible = false
		settingsModal.Visible = false
		shop.Visible = not shop.Visible
		refreshTutVisibility(lastState)
	end)
	btnSettings.MouseButton1Click:Connect(function()
		helpModal.Visible = false
		shop.Visible = false
		settingsModal.Visible = not settingsModal.Visible
		refreshSettingsTexts()
		refreshTutVisibility(lastState)
	end)
	btnSetHelp.MouseButton1Click:Connect(function()
		settingsModal.Visible = false
		shop.Visible = false
		helpModal.Visible = true
		refreshTutVisibility(lastState)
	end)
	closeShop.MouseButton1Click:Connect(function()
		refreshTutVisibility(lastState)
	end)
	btnCloseSet.MouseButton1Click:Connect(function()
		refreshTutVisibility(lastState)
	end)
	btnCloseHelp.MouseButton1Click:Connect(function()
		refreshTutVisibility(lastState)
	end)
	UserInputService.InputBegan:Connect(function(inputObj: InputObject, gameProcessed: boolean)
		if gameProcessed or inTitle then
			return
		end
		if inputObj.KeyCode == Enum.KeyCode.Escape and isAnyModalOpen() then
			shop.Visible = false
			settingsModal.Visible = false
			helpModal.Visible = false
			refreshTutVisibility(lastState)
		end
	end)
	btnSetBgm.MouseButton1Click:Connect(function()
		local cur = EffectsAndAudioController.getBgmVolume()
		local nxt = if cur >= 0.7 then 0 elseif cur < 0.05 then 0.25 elseif cur < 0.45 then 0.5 else 0.75
		EffectsAndAudioController.setBgmVolume(nxt)
		refreshSettingsTexts()
	end)
	btnSetSfx.MouseButton1Click:Connect(function()
		if not EffectsAndAudioController.isSfxEnabled() then
			EffectsAndAudioController.setSfxEnabled(true)
			EffectsAndAudioController.setSfxVolume(0.35)
		else
			local cur = EffectsAndAudioController.getSfxVolume()
			if cur >= 0.85 then
				EffectsAndAudioController.setSfxEnabled(false)
			elseif cur < 0.5 then
				EffectsAndAudioController.setSfxVolume(0.6)
			else
				EffectsAndAudioController.setSfxVolume(0.9)
			end
		end
		refreshSettingsTexts()
	end)
	btnSetGraphics.MouseButton1Click:Connect(function()
		local curGfx = EffectsAndAudioController.getGraphicsQuality()
		local nxtGfx = (curGfx % 3) + 1
		pendingGraphicsQuality = nxtGfx
		pendingGraphicsDeadline = os.clock() + 1.5
		EffectsAndAudioController.setGraphicsQuality(nxtGfx)
		refreshSettingsTexts()
		remotes.setGraphics:FireServer(nxtGfx)
	end)
	btnSetMotion.MouseButton1Click:Connect(function()
		EffectsAndAudioController.setReduceMotion(not EffectsAndAudioController.isReduceMotion())
		refreshSettingsTexts()
		if lastState then
			renderState(lastState)
		end
	end)
	btnSetCam.MouseButton1Click:Connect(function()
		GravityController.setFullCameraFlip(not GravityController.isFullCameraFlip())
		refreshSettingsTexts()
	end)
	local function toggleLanguage()
		lang = if lang == "en" then "vi" else "en"
		btnSwap.Text = "⇄ " .. Localization.t(lang, "btn_swap")
		btnShop.Text = "🛒 " .. Localization.t(lang, "btn_shop")
		btnSettings.Text = "⚙ " .. Localization.t(lang, "btn_settings")
		btnSpecPrev.Text = Localization.t(lang, "spec_prev")
		btnSpecNext.Text = Localization.t(lang, "spec_next")
		helpText.Text = actionLabel("help_body")
		btnCloseHelp.Text = Localization.t(lang, "btn_close")
		refreshSettingsTexts()
		refreshTitleTexts()
		if lastState then
			renderState(lastState)
		end
		remotes.setLanguage:FireServer(lang)
	end
	btnSetLang.MouseButton1Click:Connect(toggleLanguage)
	btnTitleLang.MouseButton1Click:Connect(toggleLanguage)

	btnPlay.MouseButton1Click:Connect(function()
		local ready = profileLoaded or (os.clock() - titleOpenedAt >= 5)
		if not ready or not inTitle then
			return
		end
		inTitle = false
		titleOverlay.Visible = false
		GravityController.setCameraOverride(false)
		local cam = Workspace.CurrentCamera
		if cam then
			cam.CameraType = Enum.CameraType.Custom
			local myChar = plr.Character
			local myHum = if myChar then myChar:FindFirstChildOfClass("Humanoid") else nil
			if myHum then
				cam.CameraSubject = myHum
			end
		end
		top.Visible = true
		banner.Visible = true
		dock.Visible = true
		relayout()
		if lastState then
			renderState(lastState)
		end
	end)

	remotes.stateSync.OnClientEvent:Connect(function(payload: unknown)
		local st = payload :: StatePayload
		local prevGrav = currentGrav
		lastState = st
		if st.playerData.loaded then
			profileLoaded = true
		end
		local srvGfxRaw = st.playerData.graphicsQuality
		local srvGfx = if type(srvGfxRaw) == "number" then math.clamp(math.floor(srvGfxRaw), 1, 3) else 2
		if pendingGraphicsQuality ~= nil then
			if srvGfx == pendingGraphicsQuality then
				pendingGraphicsQuality = nil
				lastServerGraphicsQuality = srvGfx
			elseif os.clock() >= pendingGraphicsDeadline then
				pendingGraphicsQuality = nil
				lastServerGraphicsQuality = srvGfx
				EffectsAndAudioController.setGraphicsQuality(srvGfx)
				refreshSettingsTexts()
			end
		elseif lastServerGraphicsQuality ~= srvGfx then
			lastServerGraphicsQuality = srvGfx
			EffectsAndAudioController.setGraphicsQuality(srvGfx)
			refreshSettingsTexts()
		end
		currentRole = st.playerData.role
		currentGrav = st.playerData.gravityDir
		currentFlipCd = st.playerData.flipCooldown
		if currentFlipCd > 0.05 then
			flipCdMax = math.max(flipCdMax, currentFlipCd)
		else
			flipCdMax = GameConfig.FLIP_BASE_COOLDOWN
		end
		currentStormCd = st.playerData.stormCooldown
		currentCaptured = st.playerData.captured
		currentEliminated = st.playerData.eliminated
		currentSpectating = st.playerData.spectating
		currentContext = st.playerData.contextAction
		specTargets = st.spectateTargets
		if hasSyncedOnce and prevGrav ~= currentGrav then
			EffectsAndAudioController.onFlipFeedback(currentGrav == "UP")
		end
		hasSyncedOnce = true
		renderState(st)
	end)

	remotes.toastNotify.OnClientEvent:Connect(function(msg: unknown)
		if type(msg) == "string" then
			showToast(msg :: string)
		end
	end)

	-- Camera quay chậm quanh Tượng Vàng ở màn hình Title + xoay 3D skin preview + nội suy cooldown overlay
	local skinSpinAngle = 0
	RunService.Heartbeat:Connect(function(dt: number)
		if shop.Visible and activeTab == "skins" and not EffectsAndAudioController.isReduceMotion() then
			skinSpinAngle += dt * 0.9
			local rot = CFrame.Angles(0, skinSpinAngle, 0)
			for _, m in ipairs(skinPreviewModels) do
				if m.Parent ~= nil then
					m:PivotTo(rot)
				end
			end
		end
		if inTitle then
			if not titleReadyRendered and (profileLoaded or (os.clock() - titleOpenedAt >= 5)) then
				refreshTitleTexts()
			end
			local cam = Workspace.CurrentCamera
			if cam then
				local mapFolder = Workspace:FindFirstChild(GameConfig.MAP_FOLDER_NAME)
				local relic = if mapFolder then mapFolder:FindFirstChild("GoldenRelic") else nil
				local center = if relic and relic:IsA("BasePart") then relic.Position else Vector3.new(0, 6, 0)
				if not EffectsAndAudioController.isReduceMotion() then
					titleAngle += dt * 0.18
				else
					titleAngle = 0.55
				end
				local camPos = center + Vector3.new(math.cos(titleAngle) * 34, 15, math.sin(titleAngle) * 34)
				cam.CameraType = Enum.CameraType.Scriptable
				cam.CFrame = CFrame.lookAt(camPos, center)
			end
		end
		if currentFlipCd > 0 then
			cdSmoothAccum += dt
			if cdSmoothAccum >= 0.05 then
				currentFlipCd = math.max(0, currentFlipCd - cdSmoothAccum)
				cdSmoothAccum = 0
				renderFlipButtonVisual()
			end
		end
		if currentStormCd > 0 then
			stormSmoothAccum += dt
			if stormSmoothAccum >= 0.05 then
				currentStormCd = math.max(0, currentStormCd - stormSmoothAccum)
				stormSmoothAccum = 0
				updateCdFills()
				if lastState and currentRole == "GUARD" then
					renderActionButton(lastState)
				end
			end
		end
	end)
end

return HudController
