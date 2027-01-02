# Gravity Flip Heist

<p align="center">
  <img src="assets/thumbnail_main_16x9.png" alt="Gravity Flip Heist Cover" width="100%" />
</p>

## 🎨 Bộ Ảnh Bìa & Biểu Tượng Roblox (`assets/`)

| Tệp ảnh | Kích thước | Công dụng trên Roblox | Xem trước |
| :--- | :---: | :--- | :---: |
| [`assets/game_icon_1x1.png`](assets/game_icon_1x1.png) | `1024 × 1024 (1:1)` | Game Icon (PC & Mobile) | <img src="assets/game_icon_1x1.png" alt="Gravity Flip Heist" width="130" /> |
| [`assets/thumbnail_main_16x9.png`](assets/thumbnail_main_16x9.png) | `1920 × 1080 (16:9)` | Thumbnail #1 (Bão Trọng Lực & Tẩu Thoát) | <img src="assets/thumbnail_main_16x9.png" alt="Gravity Flip Heist" width="230" /> |

---

Game Roblox thể loại **1v4 lén lút / rượt đuổi**, điểm nhấn là cơ chế đảo trọng lực 180° để di chuyển và hack trạm ngay trên trần nhà. Dự án gồm 2 bản đồ có bỏ phiếu giữa ván (`Gravity Museum` và `Orbital Space Station`), 3 loại robot tuần tra, bot điền chỗ khi chơi solo, dây cáp kéo Tượng Vàng, HUD tối ưu cho màn hình nhỏ và song ngữ Anh / Việt.

## Chạy thử trong Roblox Studio
1. Mở file `Game_12_Gravity_Flip_Heist_MVP.rbxlx` trong Roblox Studio rồi bấm **Play (F5)**.
2. Hoặc dùng `rojo serve default.project.json` để đồng bộ trực tiếp mã nguồn từ thư mục `src/`.

## Điều khiển & Giftcode
| Phím | Chức năng |
|---|---|
| `Q` | Đảo trọng lực mượt giữa sàn và trần nhà |
| `E` | Siêu Trộm: Hack trạm / Lấy Tượng Vàng / Giải cứu đồng đội · Bảo Vệ: Bắt người ở gần |
| `R` | Bảo Vệ: Kích hoạt Bão Trọng Lực (đảo ngược cả phòng trong 10 giây) |

Giftcode thử nghiệm: `GRAVITY12` (+250 Xu), `CEILINGRUN` (+300 Xu), `HEISTGOLD` (+380 Xu).

## Tính năng chính
- **Đảo trọng lực 180°:** `VectorForce` + `AlignOrientation`, hỗ trợ chạy trần và tùy chọn lật camera êm mắt / toàn phần.
- **Vòng chơi 1v4 đầy đủ:** `INTERMISSION` (bỏ phiếu bản đồ) → `INFILTRATE` (hack 3/4 trạm sàn & trần) → `ESCAPE` (kéo Tượng Vàng bằng dây cáp ra Helipad) → `ROUND_SUMMARY`.
- **An toàn dữ liệu & giao dịch:** DataStore có `sessionLock` theo `JobId`, `commitReceipt` atomic (`UpdateAsync` thành công mới cộng vào RAM), toast mua hàng song ngữ EN/VI, khóa sẵn bán hàng (`SALES_ENABLED = false`, `DEV_FREE_TEST_IN_STUDIO = false`).
- **Tối ưu & bảo mật:** Cache danh sách ignore cho raycast tầm nhìn robot, quay cánh quạt mượt không giật góc, rate limit + lọc ký tự điều khiển cho chuỗi remote, giữ góc trần khi anti-cheat kéo về.

## Build & kiểm định
```powershell
# Sinh lại artifact 3 lớp (.rbxlx, .rbxmx, sourcemap.json chuẩn className)
python -X utf8 tools/build_roblox_artifacts.py
# Chạy 10 lớp kiểm định (+ luau-lsp khi có LUAU_LSP_BIN, LUAU_DEFS)
python -X utf8 tools/verify_project.py
# Kiểm tra cổng publish LIVE (yêu cầu điền đủ 6 Asset ID thật)
python -X utf8 tools/verify_project.py --release
```

## Việc cần làm trước khi LIVE
1. Tạo 3 GamePass + 3 DevProduct trên Creator Hub và điền `assetId` vào `src/shared/MonetizationConfig.luau`.
2. Tạo 6 Badge và điền `badgeId` vào `src/shared/GameConfig.luau`.
3. Đặt `SALES_ENABLED = true` khi đã sẵn sàng bán, bật **Studio Access to API Services** để test DataStore.
4. Playtest nhóm 2–5 người và Mobile (`≤ 392px`) theo [`QA_RELEASE_CHECKLIST.md`](./QA_RELEASE_CHECKLIST.md), rồi Publish.

## Giới hạn hiện tại
- **Chưa playtest trong Roblox Studio thật** (máy kiểm định không cài Studio); đã kiểm bằng `luau-lsp --strict`, Selene, Rojo build và đồng bộ artifact 3 lớp.
- Cân bằng `Hack Chip` (Lv 2–5 cùng 2 lần bấm khi hack solo) và thời lượng pha kéo tượng đang chờ số liệu playtest nhóm 2–5 người.

## Tài liệu
- [`PRODUCT_REVIEW.md`](./PRODUCT_REVIEW.md) — Đánh giá sản phẩm 5 vòng và danh sách vấn đề đã/đang xử lý.
- [`GDD_CHI_TIET.md`](./GDD_CHI_TIET.md) — Tóm tắt thiết kế game.
- [`QA_RELEASE_CHECKLIST.md`](./QA_RELEASE_CHECKLIST.md) — Playtest matrix và các mục cần cấu hình trước khi mở public.
