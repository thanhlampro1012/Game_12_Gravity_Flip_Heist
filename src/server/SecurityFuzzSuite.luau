--!strict
-- src/server/SecurityFuzzSuite.luau
-- Bộ tự kiểm thử Anti-Exploit 10 ca (chỉ chạy trong Roblox Studio)

local SecurityGuard = require(script.Parent:WaitForChild("SecurityGuard"))

local SecurityFuzzSuite = {}

function SecurityFuzzSuite.runSelfTest(): (boolean, string)
	local testUid = -999001

	-- Case 1: Flood rate limit (mô phỏng qua validator nội bộ không cần Instance Player)
	local c1 = not SecurityGuard.isSafeShortString(string.rep("A", 5000), 32)
	-- Case 2: Payload độc hại (nil, table, NaN, inf, enum rác)
	local c2 = (not SecurityGuard.isSafeShortString(nil, 24))
		and (not SecurityGuard.isSafeShortString({}, 24))
		and (not SecurityGuard.isFiniteNumber(0 / 0, -100, 100))
		and (not SecurityGuard.isFiniteNumber(math.huge, -100, 100))
		and (not SecurityGuard.isValidEnum("hack_all", { interact = true, capture = true, storm = true }))
	-- Case 3: Out-of-bounds teleport
	SecurityGuard.resetMovementState(testUid, Vector3.new(0, 3, 0))
	local okOob, safeOob = SecurityGuard.validateMovement(testUid, Vector3.new(999, 5, 999), 0.25, 45, 45, 34)
	local c3 = (not okOob) and safeOob ~= nil
	-- Case 4: Instant cross-map teleport ngoài grace window
	SecurityGuard.cleanupPlayer(testUid)
	local okInit = SecurityGuard.validateMovement(testUid, Vector3.new(0, 3, 0), 0.25, 45, 45, 34)
	-- Không cấp grace → kiểm tra nhảy 60 studs trong 0.25s bị chặn
	local okTp, safeTp = SecurityGuard.validateMovement(testUid, Vector3.new(42, 3, -42), 0.25, 45, 45, 34)
	local c4 = okInit and (not okTp) and safeTp ~= nil
	-- Case 5: Flip trọng lực hợp lệ TRONG grace window → PHẢI PASS (0 false positive)
	SecurityGuard.grantMovementGrace(testUid, 1.5)
	local c5 = SecurityGuard.validateMovement(testUid, Vector3.new(0, 31.5, 0), 0.25, 45, 45, 34)
	-- Case 6: Chạy hợp lệ lúc ping 250ms → PHẢI PASS (0 false positive)
	local c6 = SecurityGuard.validateMovement(testUid, Vector3.new(14, 31.5, 0), 0.25, 45, 45, 34)
	-- Case 7: Cleanup không sót dữ liệu
	SecurityGuard.cleanupPlayer(testUid)
	local c7 = SecurityGuard.validateMovement(testUid, Vector3.new(0, 3, 0), 0.25, 45, 45, 34)
	-- Case 8: NaN position bị chặn và trả về vị trí an toàn không NaN
	local okNan, safeNan = SecurityGuard.validateMovement(testUid, Vector3.new(0 / 0, 5, 0), 0.25, 45, 45, 34)
	local c8 = (not okNan) and safeNan ~= nil and safeNan.X == safeNan.X and safeNan.Y == safeNan.Y and safeNan.Z == safeNan.Z
	-- Case 9: recordStrike tăng dần & cleanupPlayer reset sạch
	SecurityGuard.cleanupPlayer(testUid)
	local s1 = SecurityGuard.recordStrike(testUid, "test")
	local s2 = SecurityGuard.recordStrike(testUid, "test")
	SecurityGuard.cleanupPlayer(testUid)
	local s3 = SecurityGuard.recordStrike(testUid, "test")
	local c9 = (s1 == 1) and (s2 == 2) and (s3 == 1)
	-- Case 10: Map 2 (orbital_station 48x48x38) grace hợp lệ & OOB clamp đúng biên
	SecurityGuard.cleanupPlayer(testUid)
	SecurityGuard.grantMovementGrace(testUid, 1.5)
	local okM2In = SecurityGuard.validateMovement(testUid, Vector3.new(40, 35.5, -40), 0.25, 48, 48, 38)
	local okM2Out, safeM2Out = SecurityGuard.validateMovement(testUid, Vector3.new(60, 35.5, 0), 0.25, 48, 48, 38)
	local c10 = okM2In and (not okM2Out) and safeM2Out ~= nil and math.abs(safeM2Out.X) <= 44
	SecurityGuard.cleanupPlayer(testUid)

	local passed = c1 and c2 and c3 and c4 and c5 and c6 and c7 and c8 and c9 and c10
	local summary = string.format(
		"FuzzSelfTest=%s (c1=%s c2=%s c3=%s c4=%s c5=%s c6=%s c7=%s c8=%s c9=%s c10=%s)",
		if passed then "PASS" else "FAIL",
		tostring(c1),
		tostring(c2),
		tostring(c3),
		tostring(c4),
		tostring(c5),
		tostring(c6),
		tostring(c7),
		tostring(c8),
		tostring(c9),
		tostring(c10)
	)
	return passed, summary
end

return SecurityFuzzSuite
