--!strict
-- Kiểm tra dữ liệu đầu vào, rate limit và giới hạn di chuyển phía server

local SecurityCore = require(script.Parent:WaitForChild("SecurityCore"))

local SecurityGuard = {}

function SecurityGuard.isSafeShortString(val: unknown, maxLen: number): boolean
	return SecurityCore.isSafeShortString(val, maxLen)
end

function SecurityGuard.isFiniteNumber(val: unknown, minVal: number, maxVal: number): boolean
	return SecurityCore.isFiniteNumber(val, minVal, maxVal)
end

function SecurityGuard.isValidEnum(val: unknown, allowed: { [string]: boolean }): boolean
	return SecurityCore.isValidEnum(val, allowed)
end

function SecurityGuard.checkRateLimit(player: Player, channel: string, minCd: number, maxPerSec: number): boolean
	return SecurityCore.checkRateLimitById(player.UserId, channel, minCd, maxPerSec)
end

function SecurityGuard.grantMovementGrace(userId: number, seconds: number)
	SecurityCore.grantMovementGrace(userId, seconds)
end

function SecurityGuard.resetMovementState(userId: number, safePos: Vector3)
	SecurityCore.resetMovementState(userId, { X = safePos.X, Y = safePos.Y, Z = safePos.Z })
end

function SecurityGuard.recordStrike(userId: number, reason: string): number
	return SecurityCore.recordStrike(userId, reason)
end

function SecurityGuard.validateMovement(
	userId: number,
	pos: Vector3,
	dt: number,
	maxRoomX: number,
	maxRoomZ: number,
	maxY: number
): (boolean, Vector3?)
	local ok, safe = SecurityCore.validateMovementVec3(
		userId,
		{ X = pos.X, Y = pos.Y, Z = pos.Z },
		dt,
		maxRoomX,
		maxRoomZ,
		maxY
	)
	if safe then
		return ok, Vector3.new(safe.X, safe.Y, safe.Z)
	end
	return ok, nil
end

function SecurityGuard.cleanupPlayer(userId: number)
	SecurityCore.cleanupPlayer(userId)
end

return SecurityGuard
