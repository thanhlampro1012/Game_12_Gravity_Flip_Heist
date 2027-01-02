--!strict
-- Âm nhạc nền, SFX, vòng sóng trọng lực và hiệu ứng Bão Trọng Lực

local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local EffectsAndAudioController = {}

type GraphicsPreset = {
	globalShadows: boolean,
	maxActiveWaves: number,
	allowInnerWave: boolean,
	stormBloomEnabled: boolean,
	stormBloomIntensity: number,
	stormBloomSize: number,
	stormTintColor: Color3,
	stormTintSaturation: number,
	stormTintContrast: number,
	particleRateScale: number,
	sparklesEnabled: boolean,
}

local GRAPHICS_PRESETS: { [number]: GraphicsPreset } = {
	[1] = {
		globalShadows = false,
		maxActiveWaves = 3,
		allowInnerWave = false,
		stormBloomEnabled = false,
		stormBloomIntensity = 0,
		stormBloomSize = 10,
		stormTintColor = Color3.fromRGB(236, 218, 254),
		stormTintSaturation = 0.08,
		stormTintContrast = 0.05,
		particleRateScale = 0.25,
		sparklesEnabled = false,
	},
	[2] = {
		globalShadows = true,
		maxActiveWaves = 6,
		allowInnerWave = true,
		stormBloomEnabled = true,
		stormBloomIntensity = 0.2,
		stormBloomSize = 14,
		stormTintColor = Color3.fromRGB(224, 194, 254),
		stormTintSaturation = 0.16,
		stormTintContrast = 0.1,
		particleRateScale = 0.65,
		sparklesEnabled = true,
	},
	[3] = {
		globalShadows = true,
		maxActiveWaves = 10,
		allowInnerWave = true,
		stormBloomEnabled = true,
		stormBloomIntensity = 0.35,
		stormBloomSize = 18,
		stormTintColor = Color3.fromRGB(216, 180, 254),
		stormTintSaturation = 0.22,
		stormTintContrast = 0.14,
		particleRateScale = 1.0,
		sparklesEnabled = true,
	},
}

local sfxEnabled = true
local reduceMotion = false
local graphicsQuality = 2
local bgmVolume = 0.22
local sfxVolume = 0.45
local currentBgmKey = ""
local activeWaveCount = 0
local MAX_ACTIVE_WAVES = GRAPHICS_PRESETS[2].maxActiveWaves
local stormAtmosphereActive = false

local bgmGroup: SoundGroup? = nil
local sfxGroup: SoundGroup? = nil
local bgmSound: Sound? = nil
local stormTint: ColorCorrectionEffect? = nil
local stormBloom: BloomEffect? = nil
local descendantConn: RBXScriptConnection? = nil
local baseFov = 70
local fovKickSeq = 0
local fovKickActive = false

local function ensureStormEffects(): (ColorCorrectionEffect, BloomEffect)
	if not stormTint or stormTint.Parent == nil then
		local existing = Lighting:FindFirstChild("GravityStormTint")
		if existing and existing:IsA("ColorCorrectionEffect") then
			stormTint = existing
		else
			local cc = Instance.new("ColorCorrectionEffect")
			cc.Name = "GravityStormTint"
			cc.Enabled = false
			cc.TintColor = Color3.fromRGB(255, 255, 255)
			cc.Saturation = 0
			cc.Contrast = 0
			cc.Parent = Lighting
			stormTint = cc
		end
	end
	if not stormBloom or stormBloom.Parent == nil then
		local existing = Lighting:FindFirstChild("GravityStormBloom")
		if existing and existing:IsA("BloomEffect") then
			stormBloom = existing
		else
			local bl = Instance.new("BloomEffect")
			bl.Name = "GravityStormBloom"
			bl.Enabled = false
			bl.Intensity = 0.35
			bl.Size = 18
			bl.Threshold = 1.2
			bl.Parent = Lighting
			stormBloom = bl
		end
	end
	return stormTint :: ColorCorrectionEffect, stormBloom :: BloomEffect
end

local function applyStormAtmosphere()
	local cc, bl = ensureStormEffects()
	local preset = GRAPHICS_PRESETS[graphicsQuality] or GRAPHICS_PRESETS[2]
	if stormAtmosphereActive then
		cc.Enabled = true
		cc.TintColor = preset.stormTintColor
		cc.Saturation = preset.stormTintSaturation
		cc.Contrast = preset.stormTintContrast
		bl.Intensity = preset.stormBloomIntensity
		bl.Size = preset.stormBloomSize
		bl.Enabled = preset.stormBloomEnabled and (not reduceMotion)
	else
		cc.Enabled = false
		cc.TintColor = Color3.fromRGB(255, 255, 255)
		cc.Saturation = 0
		cc.Contrast = 0
		bl.Enabled = false
	end
end

local function applyDecorativeInstance(inst: Instance, preset: GraphicsPreset)
	if inst:IsA("ParticleEmitter") then
		local origRaw = inst:GetAttribute("ClientOrigRate")
		local origRate: number
		if type(origRaw) == "number" then
			origRate = origRaw :: number
		else
			origRate = inst.Rate
			inst:SetAttribute("ClientOrigRate", origRate)
		end
		inst.Rate = math.max(0, origRate * preset.particleRateScale)
	elseif inst:IsA("Sparkles") then
		local origRaw = inst:GetAttribute("ClientOrigEnabled")
		local origEnabled: boolean
		if type(origRaw) == "boolean" then
			origEnabled = origRaw :: boolean
		else
			origEnabled = inst.Enabled
			inst:SetAttribute("ClientOrigEnabled", origEnabled)
		end
		inst.Enabled = origEnabled and preset.sparklesEnabled
	end
end

local function ensureDescendantHook()
	if descendantConn then
		return
	end
	descendantConn = Workspace.DescendantAdded:Connect(function(inst: Instance)
		if inst:IsA("ParticleEmitter") or inst:IsA("Sparkles") then
			local preset = GRAPHICS_PRESETS[graphicsQuality] or GRAPHICS_PRESETS[2]
			applyDecorativeInstance(inst, preset)
		end
	end)
end

local function ensureGroups(): (SoundGroup, SoundGroup)
	if not bgmGroup or bgmGroup.Parent == nil then
		local existing = SoundService:FindFirstChild("GFH_BGM")
		if existing and existing:IsA("SoundGroup") then
			bgmGroup = existing
		else
			local g = Instance.new("SoundGroup")
			g.Name = "GFH_BGM"
			g.Volume = bgmVolume
			g.Parent = SoundService
			bgmGroup = g
		end
	end
	if not sfxGroup or sfxGroup.Parent == nil then
		local existing = SoundService:FindFirstChild("GFH_SFX")
		if existing and existing:IsA("SoundGroup") then
			sfxGroup = existing
		else
			local g = Instance.new("SoundGroup")
			g.Name = "GFH_SFX"
			g.Volume = if sfxEnabled then sfxVolume else 0
			g.Parent = SoundService
			sfxGroup = g
		end
	end
	return bgmGroup :: SoundGroup, sfxGroup :: SoundGroup
end

function EffectsAndAudioController.setSfxEnabled(enabled: boolean)
	sfxEnabled = enabled
	local _bg, sg = ensureGroups()
	sg.Volume = if enabled then sfxVolume else 0
end

function EffectsAndAudioController.isSfxEnabled(): boolean
	return sfxEnabled
end

function EffectsAndAudioController.setBgmVolume(vol: number)
	bgmVolume = math.clamp(vol, 0, 1)
	local bg, _sg = ensureGroups()
	bg.Volume = bgmVolume
end

function EffectsAndAudioController.getBgmVolume(): number
	return bgmVolume
end

function EffectsAndAudioController.setSfxVolume(vol: number)
	sfxVolume = math.clamp(vol, 0, 1)
	local _bg, sg = ensureGroups()
	if sfxEnabled then
		sg.Volume = sfxVolume
	end
end

function EffectsAndAudioController.getSfxVolume(): number
	return sfxVolume
end

function EffectsAndAudioController.setReduceMotion(enabled: boolean)
	reduceMotion = enabled
	if stormAtmosphereActive or stormTint ~= nil or stormBloom ~= nil then
		applyStormAtmosphere()
	end
end

function EffectsAndAudioController.isReduceMotion(): boolean
	return reduceMotion
end

function EffectsAndAudioController.setGraphicsQuality(level: number)
	local clamped = if level == level and math.abs(level) ~= math.huge then math.clamp(math.floor(level), 1, 3) else 2
	graphicsQuality = clamped
	local preset = GRAPHICS_PRESETS[clamped] or GRAPHICS_PRESETS[2]
	MAX_ACTIVE_WAVES = preset.maxActiveWaves
	Lighting.GlobalShadows = preset.globalShadows
	if stormAtmosphereActive or stormTint ~= nil or stormBloom ~= nil then
		applyStormAtmosphere()
	end
	ensureDescendantHook()
	for _, desc in ipairs(Workspace:GetDescendants()) do
		if desc:IsA("ParticleEmitter") or desc:IsA("Sparkles") then
			applyDecorativeInstance(desc, preset)
		end
	end
end

function EffectsAndAudioController.getGraphicsQuality(): number
	return graphicsQuality
end

local function playSfxAsset(soundId: string, pitch: number, volume: number)
	if not sfxEnabled then
		return
	end
	local _bg, sg = ensureGroups()
	local s = Instance.new("Sound")
	s.SoundId = soundId
	s.PlaybackSpeed = math.clamp(pitch, 0.35, 2.2)
	s.Volume = math.clamp(volume, 0.04, 0.8)
	s.SoundGroup = sg
	s.Parent = SoundService
	s:Play()
	task.delay(1.1, function()
		if s.Parent ~= nil then
			s:Destroy()
		end
	end)
end

function EffectsAndAudioController.playTone(pitch: number, volume: number)
	playSfxAsset("rbxasset://sounds/electronicpingshort.wav", pitch, volume)
end

local BGM_ASSET_ID = 0 -- Điền Audio Asset ID khi đã upload nhạc nền heist

function EffectsAndAudioController.setPhaseBgm(phase: string, stormActive: boolean)
	local targetKey = if stormActive then "STORM" else phase
	if targetKey == currentBgmKey then
		return
	end
	currentBgmKey = targetKey
	if BGM_ASSET_ID <= 0 then
		if bgmSound and bgmSound.IsPlaying then
			bgmSound:Stop()
		end
		return
	end
	local bg, _sg = ensureGroups()
	if not bgmSound or bgmSound.Parent == nil then
		local s = Instance.new("Sound")
		s.Name = "GFH_AmbientBgm"
		s.SoundId = "rbxassetid://" .. tostring(BGM_ASSET_ID)
		s.Looped = true
		s.Volume = 0.25
		s.SoundGroup = bg
		s.Parent = SoundService
		bgmSound = s
	end
	local sound = bgmSound :: Sound
	if targetKey == "STORM" then
		sound.PlaybackSpeed = 1.15
		sound.Volume = 0.45
	elseif targetKey == "ESCAPE" then
		sound.PlaybackSpeed = 0.96
		sound.Volume = 0.38
	elseif targetKey == "INFILTRATE" then
		sound.PlaybackSpeed = 0.62
		sound.Volume = 0.22
	else
		sound.PlaybackSpeed = 0.48
		sound.Volume = 0.14
	end
	if not sound.IsPlaying then
		sound:Play()
	end
end

function EffectsAndAudioController.spawnFlipWave(pos: Vector3, isCeiling: boolean, waveColor: Color3?)
	if reduceMotion or activeWaveCount >= MAX_ACTIVE_WAVES then
		return
	end
	activeWaveCount += 1
	local wave = Instance.new("Part")
	wave.Name = "GravityWaveFx"
	wave.Shape = Enum.PartType.Cylinder
	wave.Size = Vector3.new(0.28, 2.2, 2.2)
	wave.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)
	wave.Material = Enum.Material.Neon
	local col = waveColor or (if isCeiling then Color3.fromRGB(168, 85, 247) else Color3.fromRGB(56, 189, 248))
	wave.Color = col
	wave.Anchored = true
	wave.CanCollide = false
	wave.CastShadow = false
	wave.Transparency = 0.2
	wave.Parent = Workspace

	local tw = TweenService:Create(wave, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.12, 16, 16),
		Transparency = 1,
	})
	tw:Play()
	task.delay(0.46, function()
		activeWaveCount = math.max(0, activeWaveCount - 1)
		if wave.Parent ~= nil then
			wave:Destroy()
		end
	end)

	-- Lớp vòng lõi mỏng giãn nhanh tạo chiều sâu cho xung trọng lực
	local preset = GRAPHICS_PRESETS[graphicsQuality] or GRAPHICS_PRESETS[2]
	if preset.allowInnerWave and activeWaveCount < MAX_ACTIVE_WAVES then
		activeWaveCount += 1
		local inner = Instance.new("Part")
		inner.Name = "GravityWaveCore"
		inner.Shape = Enum.PartType.Cylinder
		inner.Size = Vector3.new(0.16, 1.4, 1.4)
		inner.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)
		inner.Material = Enum.Material.Neon
		inner.Color = col:Lerp(Color3.fromRGB(255, 255, 255), 0.45)
		inner.Anchored = true
		inner.CanCollide = false
		inner.CastShadow = false
		inner.Transparency = 0.35
		inner.Parent = Workspace

		TweenService:Create(inner, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.06, 9.5, 9.5),
			Transparency = 1,
		}):Play()
		task.delay(0.28, function()
			activeWaveCount = math.max(0, activeWaveCount - 1)
			if inner.Parent ~= nil then
				inner:Destroy()
			end
		end)
	end
end

function EffectsAndAudioController.setStormAtmosphere(active: boolean)
	stormAtmosphereActive = active
	applyStormAtmosphere()
end

function EffectsAndAudioController.onFlipFeedback(isCeiling: boolean)
	if isCeiling then
		playSfxAsset("rbxasset://sounds/action_jump.mp3", 1.35, 0.32)
	else
		playSfxAsset("rbxasset://sounds/switch.wav", 0.9, 0.28)
	end
	if not reduceMotion then
		local cam = Workspace.CurrentCamera
		if cam then
			if not fovKickActive then
				baseFov = math.clamp(cam.FieldOfView, 60, 85)
			end
			fovKickActive = true
			fovKickSeq += 1
			local seq = fovKickSeq
			cam.FieldOfView = math.min(92, baseFov + 8)
			task.delay(0.14, function()
				if fovKickSeq ~= seq then
					return
				end
				local curCam = Workspace.CurrentCamera
				if curCam then
					local tw = TweenService:Create(curCam, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
						FieldOfView = baseFov,
					})
					tw:Play()
				end
				task.delay(0.21, function()
					if fovKickSeq == seq then
						fovKickActive = false
					end
				end)
			end)
		end
	end
end

function EffectsAndAudioController.handleVfxEvent(kind: string, pos: Vector3?, color: Color3?)
	if kind == "flip_up" then
		if pos then
			EffectsAndAudioController.spawnFlipWave(pos, true, color)
		end
	elseif kind == "flip_down" then
		if pos then
			EffectsAndAudioController.spawnFlipWave(pos, false, color)
		end
	elseif kind == "hack_tick" then
		playSfxAsset("rbxasset://sounds/button.wav", 1.2, 0.26)
	elseif kind == "hack_done" then
		playSfxAsset("rbxasset://sounds/electronicpingshort.wav", 1.7, 0.42)
		if pos then
			EffectsAndAudioController.spawnFlipWave(pos, false, Color3.fromRGB(34, 197, 94))
		end
	elseif kind == "laser" then
		playSfxAsset("rbxasset://sounds/electronicpingshort.wav", 0.65, 0.4)
	elseif kind == "capture" then
		playSfxAsset("rbxasset://sounds/bass.wav", 0.65, 0.5)
	elseif kind == "rescue" then
		playSfxAsset("rbxasset://sounds/electronicpingshort.wav", 1.85, 0.45)
		if pos then
			EffectsAndAudioController.spawnFlipWave(pos, false, Color3.fromRGB(56, 189, 248))
		end
	elseif kind == "storm_start" then
		playSfxAsset("rbxasset://sounds/bass.wav", 0.5, 0.55)
		EffectsAndAudioController.setStormAtmosphere(true)
	elseif kind == "storm_end" then
		EffectsAndAudioController.setStormAtmosphere(false)
	elseif kind == "extract" then
		playSfxAsset("rbxasset://sounds/electronicpingshort.wav", 1.95, 0.5)
		if pos then
			EffectsAndAudioController.spawnFlipWave(pos, false, Color3.fromRGB(250, 204, 21))
		end
	end
end

return EffectsAndAudioController
