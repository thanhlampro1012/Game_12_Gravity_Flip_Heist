# Release Checklist — Gravity Flip Heist

Danh sách kiểm tra kỹ thuật và playtest trước khi publish public.

## 1. Kiểm tra tự động
- [x] `Python 3.13.17`, `Rojo 7.4.4`, `Selene 0.27.1` hoạt động bình thường.
- [x] `python tools/build_roblox_artifacts.py` đồng bộ 3 lớp (`src/`, `_MVP.rbxlx`, `_Package.rbxmx`, `sourcemap.json`).
- [x] `python tools/verify_project.py` đạt **`10/10 CHECKS PASSED`** (`--!strict`, không có `any`, không API cũ, Selene 0 errors / 0 warnings, Rojo build OK).
- [x] `SecurityFuzzSuite.luau` chạy tự kiểm thử 10 ca khi mở trong Roblox Studio.
- [x] `ProcessReceipt` lưu bền `processedReceipts` (FIFO 80 ID) qua DataStore v2 với `lockOwned` và rollback khi ghi lỗi.

## 2. Playtest matrix (Studio / Private Server)
- [ ] **Solo (1P):** Chơi thử vai `THIEF` (đảo trần 180°, hack 3/4 trạm, kéo cáp Tượng Vàng ra Helipad) và đổi sang `GUARD` (bắt 2 bot).
- [ ] **2P (1v1):** Phân vai 1 Guard / 1 Thief, kiểm tra lồng giam `CaptureCage`, khóa đổi phe khi bị bắt và bảng `Round Summary`.
- [ ] **5P (1v4):** Kiểm tra áp lực `HACKED_NEEDED = 3`, tiến độ giải cứu 50%/lần + khiên `2.5s`, 3 robot bảo vệ (`LaserPatrol`, `SoundHunter` + `silent_boots`, `HelipadWarden`), Bão Trọng Lực (`R`), Spectate.
- [ ] **Mobile (`375×667` & `392×844`):** Top bar không chồng chữ, nút chạm `>= 44×40px`, dock giữa đáy không vướng thumbstick/jump, Shop 4 tab và Settings hiển thị rõ.
- [ ] **High Ping (`200–250ms`):** Flip liên tục và chạy nhanh không bị `SecurityGuard.validateMovement` kéo lùi sai.
- [ ] **Edge Cases:** Người cầm tượng rời phòng giữa `ESCAPE`; đổi map giữa `Gravity Museum` ↔ `Orbital Space Station` nhiều vòng; spam remote; rejoin giữ nguyên Xu, nâng cấp, skin, thành tựu, chuỗi ngày và tutorial.

## 3. Asset ID thật trước khi Publish
Điền đủ **6 Asset ID** vào `src/shared/MonetizationConfig.luau` rồi đặt `DEV_FREE_TEST_IN_STUDIO = false`:

| Loại | Key | Giá | Asset ID |
|---|---|---|---|
| GamePass | `vip_heister` | 149 R$ | `0` |
| GamePass | `double_coins` | 199 R$ | `0` |
| GamePass | `neon_flipgun` | 99 R$ | `0` |
| DevProduct | `coins_s` (+600 Xu) | 49 R$ | `0` |
| DevProduct | `coins_l` (+2,400 Xu) | 149 R$ | `0` |
| DevProduct | `trigger_storm` (Bão ngay) | 39 R$ | `0` |

*(Tùy chọn)* Điền 6 `badgeId` vào `ACHIEVEMENTS` trong `src/shared/GameConfig.luau`.

Chạy cổng kiểm tra cuối trước khi mở public:
```powershell
python tools/build_roblox_artifacts.py; python tools/verify_project.py --release
```

## 4. Trang game & Publish
- [ ] Icon `512×512` và 3–5 thumbnail thể hiện cơ chế chạy ngược trần, Bão Trọng Lực và kéo Tượng Vàng.
- [ ] Mô tả EN/VI, `Max Players = 8–12`, hoàn thành bảng phân loại độ tuổi trên Creator Dashboard.
- [ ] Kiểm tra quyền sử dụng toàn bộ Audio & Badge.
- [ ] Chạy thử private server, xem log lỗi và `AnalyticsService` rồi mới mở public.
