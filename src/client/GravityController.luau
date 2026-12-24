--!strict
-- Hỗ trợ di chuyển trên trần và xoay camera khi đảo trọng lực

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local EffectsAndAudioController = require(script.Parent:WaitForChild("EffectsAndAudioController"))

local GravityController = {}

local fullCameraFlip = false
local cameraOverride = false
local charConns: { RBXScriptConnection } = {}
local activeChar: Model? = nil
local ceilingVel: LinearVelocity? = nil
local ceilingAtt: Attachment? = nil
local currentRoll = 0.0
local targetRoll = 0.0
local RENDER_STEP_NAME = "GFH_GravityCamera"

local function cleanupCeilingAssist()
	if ceilingVel then
		ceilingVel:Destroy()
		ceilingVel = nil
	end
	if ceilingAtt then
		ceilingAtt:Destroy()
		ceilingAtt = nil
	end
end

local function setHumanoidAntiFall(hum: Humanoid, disabled: boolean)
	hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, not disabled)
	hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, not disabled)
end

local function ensureCeilingAssist(hrp: BasePart): LinearVelocity
	if ceilingVel and ceilingVel.Parent == hrp then
		return ceilingVel
	end
	cleanupCeilingAssist()
	local att = Instance.new("Attachment")
	att.Name = "CeilingMoveAttachment"
	att.Parent = hrp
	ceilingAtt = att

	local lv = Instance.new("LinearVelocity")
	lv.Name = "CeilingMoveAssist"
	lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	-- Đặt MaxAxesForce Y = 0 để không triệt tiêu lực đẩy lên trần
	local mass = math.max(1, hrp.AssemblyMass)
	lv.MaxAxesForce = Vector3.new(mass * 95, 0, mass * 95)
	lv.VectorVelocity = Vector3.new(0, 0, 0)
	lv.Parent = hrp
	ceilingVel = lv
	return lv
end

local function clearCharConns()
	for _, c in ipairs(charConns) do
		c:Disconnect()
	end
	charConns = {}
end

local function bindCharacter(char: Model)
	clearCharConns()
	cleanupCeilingAssist()
	activeChar = char
	local hum = char:FindFirstChildOfClass("Humanoid")
	local function onDirChanged()
		local isUp = char:GetAttribute("GravityDir") == "UP"
		targetRoll = if isUp and fullCameraFlip then math.pi else 0.0
		if hum then
			setHumanoidAntiFall(hum, isUp)
		end
		if not isUp then
			cleanupCeilingAssist()
		end
	end
	table.insert(charConns, char:GetAttributeChangedSignal("GravityDir"):Connect(onDirChanged))
	onDirChanged()
end

function GravityController.setFullCameraFlip(enabled: boolean)
	fullCameraFlip = enabled
	if activeChar then
		local isUp = activeChar:GetAttribute("GravityDir") == "UP"
		targetRoll = if isUp and fullCameraFlip then math.pi else 0.0
	end
end

function GravityController.isFullCameraFlip(): boolean
	return fullCameraFlip
end

function GravityController.setCameraOverride(enabled: boolean)
	cameraOverride = enabled
end

function GravityController.init()
	local plr = Players.LocalPlayer
	if plr.Character then
		bindCharacter(plr.Character)
	end
	plr.CharacterAdded:Connect(bindCharacter)
	plr.CharacterRemoving:Connect(function()
		clearCharConns()
		cleanupCeilingAssist()
		activeChar = nil
		targetRoll = 0.0
	end)

	pcall(function()
		RunService:UnbindFromRenderStep(RENDER_STEP_NAME)
	end)
	RunService:BindToRenderStep(RENDER_STEP_NAME, Enum.RenderPriority.Camera.Value + 1, function(dt: number)
		local char = activeChar
		if char and char.Parent ~= nil then
			local hrp = char:FindFirstChild("HumanoidRootPart")
			local hum = char:FindFirstChildOfClass("Humanoid")
			local isAlive = hum ~= nil and hum.Health > 0 and hum:GetState() ~= Enum.HumanoidStateType.Dead
			if not isAlive then
				cleanupCeilingAssist()
				targetRoll = 0.0
			else
				local isUp = char:GetAttribute("GravityDir") == "UP"
				if isUp and hrp and hrp:IsA("BasePart") and hum then
					local lv = ensureCeilingAssist(hrp)
					local moveDir = hum.MoveDirection
					local flat = Vector3.new(moveDir.X, 0, moveDir.Z)
					if flat.Magnitude > 0.05 then
						lv.VectorVelocity = flat.Unit * hum.WalkSpeed
						local orient = hrp:FindFirstChild("GravityFlipOrient")
						if orient and orient:IsA("AlignOrientation") then
							local targetYaw = math.atan2(-flat.X, -flat.Z)
							orient.CFrame = CFrame.Angles(0, targetYaw, math.pi)
						end
					else
						lv.VectorVelocity = Vector3.new(0, 0, 0)
					end
				else
					cleanupCeilingAssist()
				end
			end
		end

		if EffectsAndAudioController.isReduceMotion() then
			currentRoll = targetRoll
		else
			local alpha = math.clamp(dt * 10, 0, 1)
			currentRoll = currentRoll + (targetRoll - currentRoll) * alpha
		end
		if not cameraOverride and math.abs(currentRoll) > 0.001 then
			local cam = Workspace.CurrentCamera
			if cam and cam.CameraType == Enum.CameraType.Custom then
				cam.CFrame = cam.CFrame * CFrame.Angles(0, 0, currentRoll)
			end
		end
	end)
end

return GravityController
