# Gravity Flip Heist

Game Roblox thể loại 1v4 lén lút / rượt đuổi, điểm nhấn là cơ chế đảo trọng lực 180° để di chuyển và hack trạm ngay trên trần nhà. Dự án gồm 2 bản đồ có bỏ phiếu giữa ván (`Gravity Museum` và `Orbital Space Station`), 3 loại robot tuần tra, dây cáp kéo Tượng Vàng, HUD tối ưu cho màn hình nhỏ và song ngữ Anh / Việt.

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

## Build & kiểm tra
```powershell
python tools/build_roblox_artifacts.py; python tools/verify_project.py
# Kiểm tra cổng publish LIVE (yêu cầu điền đủ 6 Asset ID thật):
python tools/verify_project.py --release
```

## Tài liệu
- [`GDD_CHI_TIET.md`](./GDD_CHI_TIET.md) — Tóm tắt thiết kế game.
- [`QA_RELEASE_CHECKLIST.md`](./QA_RELEASE_CHECKLIST.md) — Playtest matrix và các mục cần cấu hình trước khi mở public.
