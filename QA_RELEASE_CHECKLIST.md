# QA & RELEASE CHECKLIST — Game 12: Gravity Flip Heist

> Checklist trung thực trước khi mở **Public LIVE**. Các mục tự động đã được kiểm chứng bằng script; các mục **Playtest tay** & **Asset ID** cần bạn xác nhận trực tiếp trên Roblox Studio / Creator Dashboard.

## 1. Kiểm định kỹ thuật tự động (Đã xác minh)
- [x] `Python 3.13.17`, `Rojo 7.4.4`, `Selene 0.27.1` hoạt động đầy đủ.
- [x] `python tools/build_roblox_artifacts.py` đồng bộ 3 lớp (`src/`, `_MVP.rbxlx`, `_Package.rbxmx`, `sourcemap.json`).
- [x] `python tools/verify_project.py` đạt **`10/10 CHECKS PASSED`** (strict Luau `--!strict`, 0 `any`, 0 API cũ, 0 lỗi/cảnh báo Selene, Rojo build OK).
- [x] `SecurityFuzzSuite.luau` tích hợp tự kiểm thử 10 ca khi chạy trong Roblox Studio (`RunService:IsStudio()`).
- [x] `ProcessReceipt` lưu bền danh sách `processedReceipts` (FIFO 80 ID) qua DataStore v2 với `lockOwned` & rollback nếu lưu thất bại trước khi trả `PurchaseGranted`.
- [x] Đã hoàn tất **5 vòng kiểm tra sâu** (Gameplay/AI/Physics → Security/DataStore/IAP → HUD/VFX/Waypoints/UX → Config/Build/Verifier → Cross-System Verify).

## 2. QA Playtest Matrix (Cần test tay trong Studio / Private Server)
- [ ] **Solo (1P):** Chơi thử vai `THIEF` (đảo trần 180°, hack 3/4 trạm, kéo cáp Tượng Vàng ra Helipad) và đổi vai `GUARD` (có 2 AI Thief Bot Fill để bắt thật).
- [ ] **2P (1v1):** Kiểm tra tự phân vai 1 Guard + 1 Thief, bắt giam thật trong lồng kính `CaptureCage`, không thoát tù được bằng `ĐỔI PHE`, kết thúc ván hiện `Round Summary`.
- [ ] **Full 5P (1v4):** Kiểm tra áp lực `HACKED_NEEDED = 3`, giải cứu có tiến độ 50%/nhấn + khiên miễn nhiễm `2.5s`, 3 loại AI Guard (`LaserPatrol`, `SoundHunter`+`silent_boots`, `HelipadWarden`), Bão Trọng Lực `[R]`, Spectate `< PREV / NEXT >`.
- [ ] **Mobile (`375×667` & `392×844`):** Kiểm tra top bar không chồng chữ, vùng chạm `>= 44×40px`, dock giữa đáy không đè thumbstick/jump button, Shop 4 tab cuộn mượt, Settings modal (Ngôn ngữ, BGM/SFX, ReduceMotion, CameraFlip).
- [ ] **High Ping (`200–250ms`):** Flip trọng lực liên tục và chạy nhanh không bị `SecurityGuard.validateMovement` kéo lùi sai.
- [ ] **Edge Cases:** Người ôm tượng rời phòng giữa `ESCAPE` (tượng tự về bệ trung tâm); đổi map giữa `Gravity Museum` ↔ `Orbital Space Station` 3 vòng không sót rác; spam remote không lỗi Console; rejoin giữ nguyên Xu, Upgrade, Skin, Thành tựu, Daily Streak, Tutorial.

## 3. Cấu hình Asset ID thật trước khi Publish LIVE
Điền đủ **6 Asset ID thật** vào `src/shared/MonetizationConfig.luau`, sau đó đặt `DEV_FREE_TEST_IN_STUDIO = false`:

| Loại | Key trong code | Giá gợi ý | Asset ID thật |
|---|---|---|---|
| GamePass | `vip_heister` | 149 R$ | `0` *(chưa điền)* |
| GamePass | `double_coins` | 199 R$ | `0` *(chưa điền)* |
| GamePass | `neon_flipgun` | 99 R$ | `0` *(chưa điền)* |
| DevProduct | `coins_s` (+600 Xu) | 49 R$ | `0` *(chưa điền)* |
| DevProduct | `coins_l` (+2,400 Xu) | 149 R$ | `0` *(chưa điền)* |
| DevProduct | `trigger_storm` (Bão ngay) | 39 R$ | `0` *(chưa điền)* |

*(Tùy chọn)* Điền 6 `badgeId` thật vào `ACHIEVEMENTS` trong `src/shared/GameConfig.luau`.

Lệnh kiểm định cuối cùng trước khi Publish Public:
```powershell
python tools/build_roblox_artifacts.py; python tools/verify_project.py --release
```

## 4. Store Assets & Quy trình Publish LIVE
- [ ] Icon `512×512` & 3–5 Thumbnail làm nổi bật twist **Chạy ngược trên trần + Bão Trọng Lực + Kéo Tượng Vàng**.
- [ ] Tên & mô tả song ngữ EN/VI, `Max Players = 8–12`, hoàn thành bảng độ tuổi/questionnaire Roblox.
- [ ] Kiểm tra quyền (permissions) của toàn bộ Audio & Badge.
- [ ] Soft-launch private server / bạn bè → theo dõi Error Log & `AnalyticsService` 24–48h → mở Public LIVE.
