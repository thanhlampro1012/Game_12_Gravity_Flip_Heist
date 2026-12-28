--!strict
-- Bộ 10 fuzz case bảo mật thuần (c1..c10, 0 Roblox globals) dùng chung cho tests/run.luau và đối chiếu SecurityFuzzSuite

local SecurityFuzzCore = {}

export type GuardLike = {
	v3: (x: number, y: number, z: number) -> { X: number, Y: number, Z: number },
	isSafeShortString: (val: unknown, maxLen: number) -> boolean,
	isFiniteNumber: (val: unknown, minVal: number, maxVal: number) -> boolean,
	isValidEnum: (val: unknown, allowed: { [string]: boolean }) -> boolean,
	grantMovementGrace: (userId: number, seconds: number) -> (),
	resetMovementState: (userId: number, safePos: { X: number, Y: number, Z: number }) -> (),
	recordStrike: (userId: number, reason: string) -> number,
	validateMovementVec3: (
		userId: number,
		pos: { X: number, Y: number, Z: number },
		dt: number,
		maxRoomX: number,
		maxRoomZ: number,
		maxY: number
	) -> (boolean, { X: number, Y: number, Z: number }?),
	cleanupPlayer: (userId: number) -> (),
}

function SecurityFuzzCore.runSelfTest(core: GuardLike): (boolean, string, number, number)
	local testUid = -999001
	local v3 = core.v3

	-- Case 1: Chuỗi quá dài bị chặn
	local c1 = not core.isSafeShortString(string.rep("A", 5000), 32)
	-- Case 2: Payload độc hại (nil, table, NaN, inf, enum rác)
	local c2 = (not core.isSafeShortString(nil, 24))
		and (not core.isSafeShortString({}, 24))
		and (not core.isFiniteNumber(0 / 0, -100, 100))
		and (not core.isFiniteNumber(math.huge, -100, 100))
		and (not core.isValidEnum("hack_all", { interact = true, capture = true, storm = true }))
	-- Case 3: Out-of-bounds teleport
	core.resetMovementState(testUid, v3(0, 3, 0))
	local okOob, safeOob = core.validateMovementVec3(testUid, v3(999, 5, 999), 0.25, 45, 45, 34)
	local c3 = (not okOob) and safeOob ~= nil
	-- Case 4: Instant cross-map teleport ngoài grace window
	core.cleanupPlayer(testUid)
	local okInit = core.validateMovementVec3(testUid, v3(0, 3, 0), 0.25, 45, 45, 34)
	local okTp, safeTp = core.validateMovementVec3(testUid, v3(42, 3, -42), 0.25, 45, 45, 34)
	local c4 = okInit and (not okTp) and safeTp ~= nil
	-- Case 5: Flip trọng lực hợp lệ TRONG grace window → PHẢI PASS (0 false positive)
	core.grantMovementGrace(testUid, 1.5)
	local c5 = core.validateMovementVec3(testUid, v3(0, 31.5, 0), 0.25, 45, 45, 34)
	-- Case 6: Chạy hợp lệ lúc ping 250ms → PHẢI PASS (0 false positive)
	local c6 = core.validateMovementVec3(testUid, v3(14, 31.5, 0), 0.25, 45, 45, 34)
	-- Case 7: Cleanup không sót dữ liệu
	core.cleanupPlayer(testUid)
	local c7 = core.validateMovementVec3(testUid, v3(0, 3, 0), 0.25, 45, 45, 34)
	-- Case 8: NaN position bị chặn và trả về vị trí an toàn không NaN
	local okNan, safeNan = core.validateMovementVec3(testUid, v3(0 / 0, 5, 0), 0.25, 45, 45, 34)
	local c8 = (not okNan) and safeNan ~= nil and safeNan.X == safeNan.X and safeNan.Y == safeNan.Y and safeNan.Z == safeNan.Z
	-- Case 9: recordStrike tăng dần & cleanupPlayer reset sạch
	core.cleanupPlayer(testUid)
	local s1 = core.recordStrike(testUid, "test")
	local s2 = core.recordStrike(testUid, "test")
	core.cleanupPlayer(testUid)
	local s3 = core.recordStrike(testUid, "test")
	local c9 = (s1 == 1) and (s2 == 2) and (s3 == 1)
	-- Case 10: Map 2 (orbital_station 48x48x38) grace hợp lệ & OOB clamp đúng biên
	core.cleanupPlayer(testUid)
	core.grantMovementGrace(testUid, 1.5)
	local okM2In = core.validateMovementVec3(testUid, v3(40, 35.5, -40), 0.25, 48, 48, 38)
	local okM2Out, safeM2Out = core.validateMovementVec3(testUid, v3(60, 35.5, 0), 0.25, 48, 48, 38)
	local c10 = okM2In and (not okM2Out) and safeM2Out ~= nil and math.abs(safeM2Out.X) <= 44
	core.cleanupPlayer(testUid)

	local cases = { c1, c2, c3, c4, c5, c6, c7, c8, c9, c10 }
	local passCount = 0
	for _, okCase in ipairs(cases) do
		if okCase then
			passCount += 1
		end
	end
	local passed = passCount == #cases
	local summary = string.format("Security self-test: %s (%d/%d)", if passed then "PASS" else "FAIL", passCount, #cases)
	return passed, summary, passCount, #cases
end

return SecurityFuzzCore
