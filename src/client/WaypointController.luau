--!strict
-- Hiển thị điểm đánh dấu 3D cho trạm hack, tượng vàng, lồng giam và bãi đáp

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local GameTypes = require(Shared:WaitForChild("GameTypes"))
local Localization = require(Shared:WaitForChild("Localization"))

type StatePayload = GameTypes.StatePayload
type Lang = Localization.Lang

local WaypointController = {}

local cachedMapFolder: Folder? = nil
local terminalLabels: { [number]: TextLabel } = {}
local relicLabel: TextLabel? = nil
local helipadLabel: TextLabel? = nil
local cageLabel: TextLabel? = nil

local function makeBeacon(part: BasePart, name: string, offsetY: number, width: number, col: Color3): TextLabel
	local old = part:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = name
	bb.Size = UDim2.new(0, width, 0, 28)
	bb.StudsOffset = Vector3.new(0, offsetY, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 160
	bb.Parent = part

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 1, 0)
	lbl.BackgroundColor3 = Color3.fromRGB(18, 17, 26)
	lbl.BackgroundTransparency = 0.25
	lbl.TextColor3 = col
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.Text = ""
	lbl.Parent = bb

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = lbl
	local s = Instance.new("UIStroke")
	s.Color = col
	s.Thickness = 1.5
	s.Parent = lbl
	return lbl
end

local function ensureAttached(folder: Folder)
	if cachedMapFolder ~= folder then
		cachedMapFolder = folder
		terminalLabels = {}
		relicLabel = nil
		helipadLabel = nil
		cageLabel = nil
	end
	for i = 1, 4 do
		local existing = terminalLabels[i]
		if not existing or existing.Parent == nil then
			local tm = folder:FindFirstChild("Terminal_" .. tostring(i))
			if tm and tm:IsA("BasePart") then
				terminalLabels[i] = makeBeacon(tm, "WpTerminal", 4.2, 108, Color3.fromRGB(216, 180, 254))
			end
		end
	end
	if not relicLabel or relicLabel.Parent == nil then
		local relic = folder:FindFirstChild("GoldenRelic")
		if relic and relic:IsA("BasePart") then
			relicLabel = makeBeacon(relic, "WpRelic", 4.6, 128, Color3.fromRGB(250, 204, 21))
		end
	end
	if not helipadLabel or helipadLabel.Parent == nil then
		local heli = folder:FindFirstChild("Helipad")
		if heli and heli:IsA("BasePart") then
			helipadLabel = makeBeacon(heli, "WpHelipad", 5.0, 134, Color3.fromRGB(74, 222, 128))
		end
	end
	if not cageLabel or cageLabel.Parent == nil then
		local cage = folder:FindFirstChild("CaptureCage")
		if cage and cage:IsA("BasePart") then
			cageLabel = makeBeacon(cage, "WpCage", 6.2, 118, Color3.fromRGB(248, 113, 113))
		end
	end
end

local function setBeaconState(lbl: TextLabel?, visible: boolean, text: string?, color: Color3?)
	if not lbl or lbl.Parent == nil then
		return
	end
	local bb = lbl.Parent
	if bb and bb:IsA("BillboardGui") then
		bb.Enabled = visible
	end
	if visible and text then
		lbl.Text = text
	end
	if color then
		lbl.TextColor3 = color
		local st = lbl:FindFirstChildOfClass("UIStroke")
		if st then
			st.Color = color
		end
	end
end

local function getPlayerPos(): Vector3?
	local char = Players.LocalPlayer.Character
	local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if hrp and hrp:IsA("BasePart") then
		return hrp.Position
	end
	return nil
end

local function withDist(lbl: TextLabel?, text: string, myPos: Vector3?): string
	if not (lbl and myPos) then
		return text
	end
	local bb = lbl.Parent
	local part = if bb then bb.Parent else nil
	if part and part:IsA("BasePart") then
		local dist = math.floor((part.Position - myPos).Magnitude + 0.5)
		return text .. " · " .. tostring(dist) .. "m"
	end
	return text
end

function WaypointController.update(st: StatePayload, lang: Lang)
	local folder = Workspace:FindFirstChild(GameConfig.MAP_FOLDER_NAME)
	if not (folder and folder:IsA("Folder")) then
		return
	end
	ensureAttached(folder)

	local myPos = getPlayerPos()
	local isGuard = st.playerData.role == "GUARD"
	local activePlay = st.phase == "INFILTRATE" or st.phase == "ESCAPE"

	for _, tm in ipairs(st.terminals) do
		local lbl = terminalLabels[tm.index]
		if not activePlay then
			setBeaconState(lbl, false, nil, nil)
		elseif st.phase == "ESCAPE" then
			setBeaconState(lbl, not isGuard and not tm.hacked, withDist(lbl, Localization.t(lang, "wp_decoy"), myPos), Color3.fromRGB(251, 191, 36))
		elseif tm.hacked then
			setBeaconState(lbl, not isGuard, withDist(lbl, "✓ " .. Localization.t(lang, "wp_hacked"), myPos), Color3.fromRGB(74, 222, 128))
		elseif isGuard then
			if tm.progress > 0 then
				setBeaconState(lbl, true, withDist(lbl, "! " .. Localization.t(lang, "wp_alert_hack") .. " " .. tostring(math.floor(tm.progress)) .. "%", myPos), Color3.fromRGB(248, 113, 113))
			else
				setBeaconState(lbl, false, nil, nil)
			end
		else
			local arrow = if tm.onCeiling then "↑ " .. Localization.t(lang, "wp_ceil") else "↓ " .. Localization.t(lang, "wp_floor")
			local pct = math.floor(tm.progress)
			local col = if tm.onCeiling then Color3.fromRGB(56, 189, 248) else Color3.fromRGB(192, 132, 252)
			setBeaconState(lbl, true, withDist(lbl, arrow .. " · " .. tostring(pct) .. "%", myPos), col)
		end
	end

	setBeaconState(
		relicLabel,
		st.phase == "ESCAPE" and not st.relicExtracted,
		withDist(relicLabel, Localization.t(lang, "wp_relic"), myPos),
		Color3.fromRGB(250, 204, 21)
	)
	setBeaconState(
		helipadLabel,
		st.phase == "ESCAPE" and not isGuard,
		withDist(helipadLabel, Localization.t(lang, "wp_helipad"), myPos),
		Color3.fromRGB(74, 222, 128)
	)
	setBeaconState(
		cageLabel,
		activePlay and st.capturedThiefCount > 0 and not isGuard,
		withDist(cageLabel, Localization.t(lang, "wp_rescue"), myPos),
		Color3.fromRGB(248, 113, 113)
	)
end

return WaypointController
