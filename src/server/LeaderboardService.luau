--!strict
-- Bảng xếp hạng Top 10 Siêu Trộm và Bảo Vệ trên bản đồ

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local MapDefinitions = require(Shared:WaitForChild("MapDefinitions"))

type MapSpec = MapDefinitions.MapSpec
type RankEntry = {
	userId: number,
	name: string,
	value: number,
}

local LeaderboardService = {}

local thiefStore: OrderedDataStore? = nil
local guardStore: OrderedDataStore? = nil
local thiefBoardGui: SurfaceGui? = nil
local guardBoardGui: SurfaceGui? = nil

local MAX_NAME_CACHE = 500
local nameCache: { [number]: string } = {}
local nameCacheCount = 0
local sessionThief: { [number]: RankEntry } = {}
local sessionGuard: { [number]: RankEntry } = {}
local pendingDirty: { [number]: { thief: number, guard: number } } = {}
local refreshAccum = 0.0

local function setCachedName(userId: number, displayName: string)
	if nameCache[userId] == nil then
		if nameCacheCount >= MAX_NAME_CACHE then
			table.clear(nameCache)
			nameCacheCount = 0
		end
		nameCacheCount += 1
	end
	nameCache[userId] = displayName
end

local function resolveName(userId: number): string
	local cached = nameCache[userId]
	if cached then
		return cached
	end
	local live = Players:GetPlayerByUserId(userId)
	if live then
		setCachedName(userId, live.DisplayName)
		return live.DisplayName
	end
	local ok, fetched = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	if ok and type(fetched) == "string" then
		setCachedName(userId, fetched :: string)
		return fetched :: string
	end
	return "Player_" .. tostring(userId)
end

local function buildBoardPart(parent: Folder, name: string, pos: Vector3, rotY: number, title: string, accent: Color3): SurfaceGui
	local old = parent:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local part = Instance.new("Part")
	part.Name = name
	part.Size = Vector3.new(14, 10, 0.8)
	part.CFrame = CFrame.new(pos) * CFrame.Angles(0, rotY, 0)
	part.Color = Color3.fromRGB(18, 17, 26)
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = true
	part.Parent = parent

	local gui = Instance.new("SurfaceGui")
	gui.Name = "BoardSurface"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 36
	gui.Parent = part

	local bg = Instance.new("Frame")
	bg.Size = UDim2.new(1, 0, 1, 0)
	bg.BackgroundColor3 = Color3.fromRGB(18, 17, 26)
	bg.BorderSizePixel = 0
	bg.Parent = gui

	local stroke = Instance.new("UIStroke")
	stroke.Color = accent
	stroke.Thickness = 6
	stroke.Parent = bg

	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, -24, 0, 54)
	header.Position = UDim2.new(0, 12, 0, 8)
	header.BackgroundTransparency = 1
	header.Text = title
	header.TextColor3 = accent
	header.Font = Enum.Font.GothamBlack
	header.TextScaled = true
	header.Parent = bg

	local listFrame = Instance.new("Frame")
	listFrame.Name = "Rows"
	listFrame.Size = UDim2.new(1, -28, 1, -74)
	listFrame.Position = UDim2.new(0, 14, 0, 64)
	listFrame.BackgroundTransparency = 1
	listFrame.Parent = bg

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 3)
	layout.Parent = listFrame

	for rank = 1, 10 do
		local row = Instance.new("TextLabel")
		row.Name = "Row_" .. tostring(rank)
		row.Size = UDim2.new(1, 0, 0, 26)
		row.BackgroundColor3 = Color3.fromRGB(30, 28, 42)
		row.BackgroundTransparency = if rank % 2 == 0 then 0.55 else 0.35
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.Font = Enum.Font.GothamBold
		row.TextScaled = true
		row.TextColor3 = if rank == 1
			then Color3.fromRGB(250, 204, 21)
			elseif rank == 2
			then Color3.fromRGB(203, 213, 225)
			elseif rank == 3
			then Color3.fromRGB(251, 146, 60)
			else Color3.fromRGB(226, 232, 240)
		row.Text = "  #" .. tostring(rank) .. "  ---"
		row.Parent = listFrame
	end
	return gui
end

local function renderEntries(gui: SurfaceGui?, entries: { RankEntry })
	if not gui or gui.Parent == nil then
		return
	end
	local rows = gui:FindFirstChild("Rows", true)
	if not rows then
		return
	end
	for rank = 1, 10 do
		local lbl = rows:FindFirstChild("Row_" .. tostring(rank))
		if lbl and lbl:IsA("TextLabel") then
			local e = entries[rank]
			if e then
				lbl.Text = "  #" .. tostring(rank) .. "  " .. e.name .. "   —   " .. tostring(e.value)
			else
				lbl.Text = "  #" .. tostring(rank) .. "  ---"
			end
		end
	end
end

local function fetchTopFromStore(ds: OrderedDataStore?, fallbackMap: { [number]: RankEntry }): { RankEntry }
	local results: { RankEntry } = {}
	if ds then
		local ok, pages = pcall(function()
			return ds:GetSortedAsync(false, 10)
		end)
		if ok and pages then
			local okPage, data = pcall(function()
				return pages:GetCurrentPage()
			end)
			if okPage and type(data) == "table" then
				for _, item in ipairs(data :: { { key: string, value: number } }) do
					local uid = tonumber(string.match(item.key, "%d+")) or 0
					if uid > 0 then
						table.insert(results, {
							userId = uid,
							name = resolveName(uid),
							value = math.floor(item.value),
						})
					end
				end
			end
		end
	end
	if #results == 0 then
		for _, entry in pairs(fallbackMap) do
			table.insert(results, entry)
		end
		table.sort(results, function(a: RankEntry, b: RankEntry): boolean
			return a.value > b.value
		end)
	end
	return results
end

function LeaderboardService.refreshDisplay()
	local topThieves = fetchTopFromStore(thiefStore, sessionThief)
	local topGuards = fetchTopFromStore(guardStore, sessionGuard)
	renderEntries(thiefBoardGui, topThieves)
	renderEntries(guardBoardGui, topGuards)
end

function LeaderboardService.attachToMap(mapFolder: Folder, mapSpec: MapSpec)
	thiefBoardGui = buildBoardPart(
		mapFolder,
		"Leaderboard_TopThieves",
		mapSpec.leaderboardThiefPos,
		mapSpec.leaderboardThiefRotY,
		"TOP 10 THIEVES / SIÊU TRỘM",
		Color3.fromRGB(168, 85, 247)
	)
	guardBoardGui = buildBoardPart(
		mapFolder,
		"Leaderboard_TopGuards",
		mapSpec.leaderboardGuardPos,
		mapSpec.leaderboardGuardRotY,
		"TOP 10 GUARDS / BẢO VỆ",
		Color3.fromRGB(56, 189, 248)
	)
	LeaderboardService.refreshDisplay()
end

function LeaderboardService.init(mapFolder: Folder, mapSpec: MapSpec)
	local suffix = if game:GetService("RunService"):IsStudio() then "_STUDIO" else ""
	local ok1, ds1 = pcall(function()
		return DataStoreService:GetOrderedDataStore("GFH_TopThieves_v1" .. suffix)
	end)
	if ok1 then
		thiefStore = ds1 :: OrderedDataStore
	end
	local ok2, ds2 = pcall(function()
		return DataStoreService:GetOrderedDataStore("GFH_TopGuards_v1" .. suffix)
	end)
	if ok2 then
		guardStore = ds2 :: OrderedDataStore
	end
	LeaderboardService.attachToMap(mapFolder, mapSpec)
end

function LeaderboardService.recordScore(userId: number, displayName: string, heistWins: number, guardCaptures: number)
	nameCache[userId] = displayName
	sessionThief[userId] = { userId = userId, name = displayName, value = math.floor(heistWins) }
	sessionGuard[userId] = { userId = userId, name = displayName, value = math.floor(guardCaptures) }
	pendingDirty[userId] = { thief = math.floor(heistWins), guard = math.floor(guardCaptures) }
end

function LeaderboardService.flushScores()
	local batch: { [number]: { thief: number, guard: number } } = {}
	for uid, vals in pairs(pendingDirty) do
		batch[uid] = vals
		pendingDirty[uid] = nil
	end
	for uid, vals in pairs(batch) do
		if thiefStore and vals.thief > 0 then
			pcall(function()
				(thiefStore :: OrderedDataStore):SetAsync("u_" .. tostring(uid), vals.thief)
			end)
		end
		if guardStore and vals.guard > 0 then
			pcall(function()
				(guardStore :: OrderedDataStore):SetAsync("u_" .. tostring(uid), vals.guard)
			end)
		end
	end
end

function LeaderboardService.flushScoresAsync()
	task.spawn(function()
		LeaderboardService.flushScores()
	end)
end

function LeaderboardService.heartbeat(dt: number)
	refreshAccum += dt
	if refreshAccum >= GameConfig.LEADERBOARD_REFRESH_SEC then
		refreshAccum = 0
		task.spawn(function()
			LeaderboardService.flushScores()
			LeaderboardService.refreshDisplay()
		end)
	end
end

return LeaderboardService
