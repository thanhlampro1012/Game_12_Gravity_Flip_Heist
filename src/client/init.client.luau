--!strict
-- Khởi tạo các controller phía client

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))

local EffectsAndAudioController = require(script:WaitForChild("EffectsAndAudioController"))
local GravityController = require(script:WaitForChild("GravityController"))
local HudController = require(script:WaitForChild("HudController"))

local rf = ReplicatedStorage:WaitForChild(RemoteNames.FOLDER_NAME)
local function wr(name: string): RemoteEvent
	return rf:WaitForChild(name) :: RemoteEvent
end

local vfxR = wr(RemoteNames.VFX_EVENT)
vfxR.OnClientEvent:Connect(function(kindRaw: unknown, posRaw: unknown, colRaw: unknown)
	if type(kindRaw) ~= "string" then
		return
	end
	local pos: Vector3? = if typeof(posRaw) == "Vector3" then posRaw :: Vector3 else nil
	local col: Color3? = if typeof(colRaw) == "Color3" then colRaw :: Color3 else nil
	EffectsAndAudioController.handleVfxEvent(kindRaw :: string, pos, col)
end)

EffectsAndAudioController.setGraphicsQuality(2)
GravityController.init()
HudController.init({
	flipGravity = wr(RemoteNames.FLIP_GRAVITY),
	heistAction = wr(RemoteNames.HEIST_ACTION),
	switchTeam = wr(RemoteNames.SWITCH_TEAM),
	shopAction = wr(RemoteNames.SHOP_ACTION),
	monetizeRequest = wr(RemoteNames.MONETIZE_REQUEST),
	setLanguage = wr(RemoteNames.SET_LANGUAGE),
	setGraphics = wr(RemoteNames.SET_GRAPHICS),
	voteMap = wr(RemoteNames.VOTE_MAP),
	tutorialAction = wr(RemoteNames.TUTORIAL_ACTION),
	stateSync = wr(RemoteNames.STATE_SYNC),
	toastNotify = wr(RemoteNames.TOAST_NOTIFY),
})
