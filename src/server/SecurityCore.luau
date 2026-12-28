--!strict
-- Lõi kiểm tra dữ liệu đầu vào, rate limit và giới hạn di chuyển thuần (0 Roblox globals, test trực tiếp trong tests/run.luau)

export type Vec3 = {
	X: number,
	Y: number,
	Z: number,
}

local SecurityCore = {}

local lastAt: { [string]: number } = {}
local logWin: { [string]: { number } } = {}
local lastValidPos: { [number]: Vec3 } = {}
local graceUntil: { [number]: number } = {}
local exploitStrikes: { [number]: number } = {}
local clockFn: () -> number = os.clock

function SecurityCore.setClockForTests(fn: () -> number)
	clockFn = fn
end

function SecurityCore.v3(x: number, y: number, z: number): Vec3
	return { X = x, Y = y, Z = z }
end

function SecurityCore.isSafeShortString(val: unknown, maxLen: number): boolean
	if type(val) ~= "string" then
		return false
	end
	local s = val :: string
	return #s > 0 and #s <= maxLen and string.find(s, "[%c]") == nil
end

function SecurityCore.isFiniteNumber(val: unknown, minVal: number, maxVal: number): boolean
	if type(val) ~= "number" then
		return false
	end
	local n = val :: number
	if n ~= n or n == math.huge or n == -math.huge then
		return false
	end
	return n >= minVal and n <= maxVal
end

function SecurityCore.isValidEnum(val: unknown, allowed: { [string]: boolean }): boolean
	if type(val) ~= "string" then
		return false
	end
	return allowed[val :: string] == true
end

function SecurityCore.checkRateLimitById(userId: number, channel: string, minCd: number, maxPerSec: number): boolean
	local now = clockFn()
	local key = tostring(userId) .. ":" .. channel
	local prev = lastAt[key]
	if prev and (now - prev) < minCd then
		return false
	end
	local log = logWin[key]
	if not log then
		log = {}
		logWin[key] = log
	end
	local wp = 1
	for rp = 1, #log do
		if (now - log[rp]) < 1.0 then
			log[wp] = log[rp]
			wp += 1
		end
	end
	while #log >= wp do
		table.remove(log)
	end
	if #log >= maxPerSec then
		return false
	end
	table.insert(log, now)
	lastAt[key] = now
	return true
end

function SecurityCore.grantMovementGrace(userId: number, seconds: number)
	local target = clockFn() + math.max(0, seconds)
	local prev = graceUntil[userId] or 0
	if target > prev then
		graceUntil[userId] = target
	end
end

function SecurityCore.resetMovementState(userId: number, safePos: Vec3)
	lastValidPos[userId] = { X = safePos.X, Y = safePos.Y, Z = safePos.Z }
	graceUntil[userId] = clockFn() + 1.5
end

function SecurityCore.recordStrike(userId: number, _reason: string): number
	local count = (exploitStrikes[userId] or 0) + 1
	exploitStrikes[userId] = count
	return count
end

function SecurityCore.validateMovementVec3(
	userId: number,
	pos: Vec3,
	dt: number,
	maxRoomX: number,
	maxRoomZ: number,
	maxY: number
): (boolean, Vec3?)
	-- 1. Kiểm tra NaN / vô hạn / vượt biên phòng
	if pos.X ~= pos.X or pos.Y ~= pos.Y or pos.Z ~= pos.Z then
		return false, lastValidPos[userId] or { X = 0, Y = 3, Z = 30 }
	end
	if math.abs(pos.X) > maxRoomX + 6 or math.abs(pos.Z) > maxRoomZ + 6 or pos.Y < -10 or pos.Y > maxY + 10 then
		SecurityCore.recordStrike(userId, "out_of_bounds")
		local prevSafe = lastValidPos[userId]
		if prevSafe and math.abs(prevSafe.X) <= maxRoomX and math.abs(prevSafe.Z) <= maxRoomZ and prevSafe.Y >= 0 and prevSafe.Y <= maxY + 2 then
			return false, prevSafe
		end
		local fallback: Vec3 = { X = 0, Y = 3, Z = math.min(30, maxRoomZ - 4) }
		lastValidPos[userId] = fallback
		return false, fallback
	end

	-- 2. Trong cửa sổ miễn trừ (Flip, Storm, Capture, Rescue, Respawn, Đổi map) → cập nhật vị trí hợp lệ
	local now = clockFn()
	if (graceUntil[userId] or 0) >= now then
		lastValidPos[userId] = { X = pos.X, Y = pos.Y, Z = pos.Z }
		return true, nil
	end

	local prev = lastValidPos[userId]
	if not prev then
		lastValidPos[userId] = { X = pos.X, Y = pos.Y, Z = pos.Z }
		return true, nil
	end

	-- 3. Ngưỡng khoan dung cho phép chạy nhanh + ping spike, chặn teleport xuyên phòng
	local dx = pos.X - prev.X
	local dy = pos.Y - prev.Y
	local dz = pos.Z - prev.Z
	local stepDist = math.sqrt(dx * dx + dy * dy + dz * dz)
	local maxAllowed = (24 + 28) * math.clamp(dt, 0.05, 1.0) + 14
	if stepDist > maxAllowed then
		SecurityCore.recordStrike(userId, "teleport")
		return false, prev
	end

	lastValidPos[userId] = { X = pos.X, Y = pos.Y, Z = pos.Z }
	return true, nil
end

function SecurityCore.cleanupPlayer(userId: number)
	local prefix = tostring(userId) .. ":"
	for k in pairs(lastAt) do
		if string.sub(k, 1, #prefix) == prefix then
			lastAt[k] = nil
		end
	end
	for k in pairs(logWin) do
		if string.sub(k, 1, #prefix) == prefix then
			logWin[k] = nil
		end
	end
	lastValidPos[userId] = nil
	graceUntil[userId] = nil
	exploitStrikes[userId] = nil
end

return SecurityCore
