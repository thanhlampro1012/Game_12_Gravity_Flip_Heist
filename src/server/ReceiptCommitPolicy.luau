--!strict
-- Luật xác thực sessionLock và commitReceipt (timeout / lockStolen / FIFO idempotency) dạng thuần để dùng chung cho DataProfileService & tests/run.luau

export type LockRecord = {
	jobId: string,
	lockedAt: number,
}

export type ReceiptProfile = {
	coins: number,
	stormCredits: number,
	processedReceipts: { string },
}

export type SessionState = {
	jobId: string,
	lockOwned: boolean,
	writing: boolean,
	closing: boolean,
	suspended: boolean,
	profile: ReceiptProfile,
}

export type PersistFn = (snap: ReceiptProfile) -> (boolean, boolean)

local ReceiptCommitPolicy = {}

ReceiptCommitPolicy.MAX_RECEIPTS_FIFO = 80
ReceiptCommitPolicy.RECEIPT_WAIT_WRITING_TIMEOUT_SEC = 5.0
ReceiptCommitPolicy.SAVE_RELEASE_WAIT_TIMEOUT_SEC = 10.0

-- Kiểm tra bản ghi DataStore còn thuộc về đúng phiên jobId này hay đã bị server khác chiếm (lockStolen)
function ReceiptCommitPolicy.verifyLockOwnership(raw: unknown, currentJobId: string): boolean
	if type(raw) ~= "table" then
		return false
	end
	local lock = (raw :: { [string]: unknown }).sessionLock
	if type(lock) ~= "table" then
		return false
	end
	return (lock :: { jobId: unknown }).jobId == currentJobId
end

function ReceiptCommitPolicy.hasProcessedReceipt(list: { string }, purchaseId: string): boolean
	for _, rid in ipairs(list) do
		if rid == purchaseId then
			return true
		end
	end
	return false
end

function ReceiptCommitPolicy.appendReceiptFifo(list: { string }, purchaseId: string, maxLen: number)
	table.insert(list, purchaseId)
	while #list > maxLen do
		table.remove(list, 1)
	end
end

-- Mô hình thuần của luồng commitReceipt (khớp 1-1 với DataProfileService.commitReceipt):
-- 1) Nếu writing đang bận, chờ tối đa waitTimeoutSec (qua waitStepFn); quá hạn -> trả (false, false), KHÔNG suspend.
-- 2) Nếu mất canPersist/closing -> trả (false, false).
-- 3) Nếu purchaseId đã tồn tại -> idempotent trả (true, true).
-- 4) Nếu persist trả (false, lockStolen):
--    - lockStolen == true -> suspend (clear lockOwned, closing=true, suspended=true), không cộng tiền/receipt.
--    - lockStolen == false (timeout / lỗi mạng tạm) -> GIỮ lockOwned, không suspend, không cộng tiền/receipt.
-- 5) Nếu persist thành công -> cộng delta vào profile (bảo toàn tiền gameplay cộng trong lúc yield) + cập nhật FIFO receipts.
function ReceiptCommitPolicy.commitReceipt(
	session: SessionState,
	purchaseId: string,
	coins: number,
	stormCredits: number,
	persistFn: PersistFn,
	clockFn: () -> number,
	waitStepFn: ((number) -> ())?,
	maxReceipts: number?,
	waitTimeoutSec: number?
): (boolean, boolean)
	local timeout = waitTimeoutSec or ReceiptCommitPolicy.RECEIPT_WAIT_WRITING_TIMEOUT_SEC
	local deadline = clockFn() + timeout
	while session.writing and clockFn() < deadline do
		if waitStepFn then
			waitStepFn(0.05)
		else
			break
		end
	end
	if session.writing or session.closing or not session.lockOwned then
		return false, false
	end
	if ReceiptCommitPolicy.hasProcessedReceipt(session.profile.processedReceipts, purchaseId) then
		return true, true
	end
	local fifoLimit = maxReceipts or ReceiptCommitPolicy.MAX_RECEIPTS_FIFO
	local snap: ReceiptProfile = {
		coins = session.profile.coins + coins,
		stormCredits = session.profile.stormCredits + stormCredits,
		processedReceipts = table.clone(session.profile.processedReceipts),
	}
	ReceiptCommitPolicy.appendReceiptFifo(snap.processedReceipts, purchaseId, fifoLimit)

	session.writing = true
	local saved, lockStolen = persistFn(snap)
	session.writing = false

	if not saved then
		if lockStolen then
			session.lockOwned = false
			session.closing = true
			session.suspended = true
		end
		return false, false
	end

	session.profile.coins += coins
	session.profile.stormCredits += stormCredits
	session.profile.processedReceipts = snap.processedReceipts
	return true, false
end

return ReceiptCommitPolicy
