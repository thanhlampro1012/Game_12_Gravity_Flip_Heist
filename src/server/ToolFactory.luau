--!strict
-- src/server/ToolFactory.luau
-- Dựng Súng Đảo Trọng Lực 3D gắn tay nhân vật & bảng màu Skin sẵn cho hệ thống cosmetics

local ToolFactory = {}

export type SkinPalette = {
	bodyColor: Color3,
	coreColor: Color3,
	waveColor: Color3,
}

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

local GUN_MODEL_NAME = "GravityFlipGunModel"

function ToolFactory.getSkinWaveColor(skinId: string): Color3
	local pal = SKIN_PALETTES[skinId] or SKIN_PALETTES.classic_purple
	return pal.waveColor
end

function ToolFactory.clearGravityGun(plr: Player)
	local char = plr.Character
	if not char then
		return
	end
	local old = char:FindFirstChild(GUN_MODEL_NAME)
	if old then
		old:Destroy()
	end
end

local function mkGunPart(name: string, size: Vector3, col: Color3, mat: Enum.Material, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = col
	p.Material = mat
	p.Anchored = false
	p.CanCollide = false
	p.Massless = true
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function weldTo(host: BasePart, child: BasePart, offset: CFrame)
	child.CFrame = host.CFrame * offset
	local w = Instance.new("WeldConstraint")
	w.Part0 = host
	w.Part1 = child
	w.Parent = child
end

function ToolFactory.equipGravityGun(plr: Player, skinId: string)
	local char = plr.Character
	if not char then
		return
	end
	ToolFactory.clearGravityGun(plr)
	local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm") or char:FindFirstChild("HumanoidRootPart")
	if not (hand and hand:IsA("BasePart")) then
		return
	end

	local pal = SKIN_PALETTES[skinId] or SKIN_PALETTES.classic_purple
	local model = Instance.new("Model")
	model.Name = GUN_MODEL_NAME
	model:SetAttribute("SkinId", skinId)

	local body = mkGunPart("GunBody", Vector3.new(0.42, 0.52, 1.55), pal.bodyColor, Enum.Material.Metal, model)
	local core = mkGunPart("GunCore", Vector3.new(0.48, 0.24, 0.9), pal.coreColor, Enum.Material.Neon, model)
	local tip = mkGunPart("GunTip", Vector3.new(0.32, 0.32, 0.35), pal.waveColor, Enum.Material.Neon, model)

	local baseOffset = if hand.Name == "HumanoidRootPart" then CFrame.new(1.3, 0.1, -0.9) else CFrame.new(0, -0.2, -0.65)
	weldTo(hand, body, baseOffset)
	weldTo(body, core, CFrame.new(0, 0.14, -0.1))
	weldTo(body, tip, CFrame.new(0, 0.02, -0.88))

	model.PrimaryPart = body
	model.Parent = char
end

function ToolFactory.applyVipAura(plr: Player, isVip: boolean)
	local char = plr.Character
	if not char then
		return
	end
	local head = char:FindFirstChild("Head")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if head then
		local oldTag = head:FindFirstChild("VipTagBillboard")
		if isVip then
			if not oldTag then
				local bb = Instance.new("BillboardGui")
				bb.Name = "VipTagBillboard"
				bb.Size = UDim2.new(0, 64, 0, 22)
				bb.StudsOffset = Vector3.new(0, 2.2, 0)
				bb.AlwaysOnTop = false
				bb.MaxDistance = 60
				bb.Parent = head
				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.new(1, 0, 1, 0)
				lbl.BackgroundColor3 = Color3.fromRGB(180, 83, 9)
				lbl.TextColor3 = Color3.fromRGB(254, 240, 138)
				lbl.Font = Enum.Font.GothamBlack
				lbl.TextScaled = true
				lbl.Text = "VIP"
				lbl.Parent = bb
				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(0, 6)
				c.Parent = lbl
			end
		elseif oldTag then
			oldTag:Destroy()
		end
	end
	if hrp and hrp:IsA("BasePart") then
		local oldSp = hrp:FindFirstChild("VipSparkles")
		if isVip then
			if not oldSp then
				local sp = Instance.new("Sparkles")
				sp.Name = "VipSparkles"
				sp.SparkleColor = Color3.fromRGB(250, 204, 21)
				sp.Parent = hrp
			end
		elseif oldSp then
			oldSp:Destroy()
		end
	end
end

return ToolFactory
