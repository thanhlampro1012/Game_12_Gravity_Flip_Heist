# Release Checklist — Gravity Flip Heist

Danh sách kiểm tra kỹ thuật, playtest Studio và chuẩn bị media DevOrbit trước khi publish public.

## 1. Kiểm tra tự động
- [x] `Python 3.13`, `Rojo 7.4.4`, `Selene 0.27.1`, `Lune 0.8.9`, `luau-lsp` hoạt động đầy đủ.
- [x] `python -X utf8 tools/build_roblox_artifacts.py` đồng bộ 3 lớp (`src/`, `_MVP.rbxlx`, `_Package.rbxmx`, `sourcemap.json`).
- [x] `python -X utf8 tools/verify_project.py` đạt **`10/10 CHECKS PASSED`** + `Extra: Luau unit tests (lune)` (`HudLayout` 9 cỡ × touch × 3 inset) + `Extra: luau-lsp` (0 lỗi).
- [x] CI `.github/workflows/ci.yml` tự cài Rokit + Lune + `luau-lsp` và chạy kiểm định mỗi lần push.
- [x] `SecurityFuzzSuite.luau` chạy tự kiểm thử 10 ca khi mở trong Roblox Studio.
- [x] `ProcessReceipt` lưu bền `processedReceipts` (FIFO 80 ID) qua DataStore v2 với `lockOwned` và rollback khi ghi lỗi.

## 2. Playtest Matrix (Roblox Studio / Private Server)
- [ ] **Sảnh & 10s đầu (Pha 1):** Glass Lobby Deck (`LobbyDeckFloor`, lan can kính, đèn `LobbyDeckLight`), Title/Loading Overlay và camera xoay chậm quanh `GoldenRelic`, chuyển mượt vào trận khi bấm Chơi.
- [ ] **Đọc hiểu trong trận (Pha 2):** 3D Waypoints kèm khoảng cách `· Xm`, lớp phủ `CdFill` quét trên nút Flip / Storm, chấm đỏ `RedDot` ở Shop & tab Gifts, hàng đợi `toastQueue` không đè chữ.
- [ ] **Thẩm mỹ Neon Heist Dark (Pha 3):** Shop 4 tab + `ViewportFrame` 3D xoay được cho cả **5 skin súng** (`classic_purple`, `cyber_cyan`, `solar_gold`, `void_crimson`, `neon_prism`), Settings (BGM/SFX/Reduce Motion/Language), `TutorialChecklist` thu gọn 1 dòng (`▼`/`▲`, mặc định gọn trên mobile/touch).
- [ ] **Gameplay Solo / 2P / 5P:** Vai `THIEF` (đảo trần 180°, hack 3/4 trạm, kéo Tượng Vàng ra Helipad), `GUARD` (bắt bot / lồng giam `CaptureCage` / giải cứu 50% + khiên `2.5s`), 3 robot bảo vệ, Bão Trọng Lực (`R`), Spectate.
- [ ] **High Ping (`200–250ms`) & Edge Cases:** Flip liên tục không bị kéo lùi sai; người cầm tượng rời phòng giữa `ESCAPE`; đổi map `Gravity Museum` ↔ `Orbital Space Station`; rejoin giữ Xu/nâng cấp/skin/chuỗi ngày/tutorial.

### Device Emulator (bắt buộc kiểm cả **VI** và **EN**)
| Cỡ màn hình | Chế độ | Kiểm tra chính | VI | EN |
| :--- | :--- | :--- | :---: | :---: |
| `320×568` | Dọc · Touch | `topBar` 2 hàng, nút ≥ 44px, không cắt chữ, `TutorialChecklist` thu gọn | [ ] | [ ] |
| `390×844` | Dọc · Touch | Dock giữa đáy không vướng thumbstick/jump, Shop 4 tab cuộn mượt | [ ] | [ ] |
| `844×390` | Ngang · Touch | Roblox topbar inset `58px` không cắt tiêu đề / nút `X` của 4 modal | [ ] | [ ] |
| `768×1024` | iPad | Bố cục 1 hàng `topBar`, `ViewportFrame` sắc nét | [ ] | [ ] |
| `1920×1080` | PC | Camera orbit, phím tắt bàn phím, bảng điểm & Vote map | [ ] | [ ] |

## 3. Asset ID thật trước khi Publish LIVE
Điền đủ **6 Asset ID** vào `src/shared/MonetizationConfig.luau` (hiện `DEV_FREE_TEST_IN_STUDIO = false`):

| Loại | Key | Giá | Asset ID |
| :--- | :--- | :---: | :---: |
| GamePass | `vip_heister` | 149 R$ | `0` |
| GamePass | `double_coins` | 199 R$ | `0` |
| GamePass | `neon_flipgun` | 99 R$ | `0` |
| DevProduct | `coins_s` (+600 Xu) | 49 R$ | `0` |
| DevProduct | `coins_l` (+2,400 Xu) | 149 R$ | `0` |
| DevProduct | `trigger_storm` (Bão ngay) | 39 R$ | `0` |

*(Tùy chọn)* Điền **6 `badgeId`** vào `ACHIEVEMENTS` trong `src/shared/GameConfig.luau`: `first_flip`, `master_hacker`, `first_escape`, `hero_rescuer`, `elite_warden`, `storm_survivor`.

Chạy cổng kiểm tra cuối trước khi mở public:
```powershell
python -X utf8 tools/build_roblox_artifacts.py; python -X utf8 tools/verify_project.py --release
```

## 4. Ảnh thật & Clip cho Roblox / DevOrbit
- [ ] Icon `512×512` và 3 ảnh in-game thật (tỉ lệ `16:9`):
  1. Cảnh **Glass Lobby Deck + Title Overlay** nhìn xuống bảo tàng.
  2. Cảnh **chạy ngược trần 180°** tránh laser + **3D Waypoint `· Xm`**.
  3. Cảnh **Bão Trọng Lực / kéo Tượng Vàng** hoặc **Shop `SKINS` 5 súng 3D**.
- [ ] Quay 1 clip `10–15s` cảnh flip trọng lực + né laser trong trận.
- [ ] Thay ảnh `D:\GITHUB\DevOrbit\media\covers\gravity-flip-heist.jpg` (và thêm ảnh vào `screens/`), sau đó chạy trong `D:\GITHUB\DevOrbit`:
```powershell
python scripts/media_variants.py; python scripts/media_variants.py --check
```
- [ ] Mô tả EN/VI, `Max Players = 8–12`, bảng phân loại độ tuổi, quyền Audio & Badge, test private server trước khi mở public.
