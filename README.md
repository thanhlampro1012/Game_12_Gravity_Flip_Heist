# GAME 12: GRAVITY FLIP HEIST (Đột Nhập Bảo Tàng Đảo Trọng Lực)

Asymmetric 1v4 biến tấu từ *Flee the Facility*: **Đảo Trọng Lực mượt 180° (`[Q]`)**, 2 bản đồ + bỏ phiếu map (**Bảo Tàng Trọng Lực** & **Ga Tàu Vũ Trụ**), 3 loại AI Bảo Vệ + AI Thief Bot Fill, dây cáp 3D kéo Tượng Vàng, Lồng Giam có thanh đếm loại & khiên miễn nhiễm `2.5s`, Bão Trọng Lực (`[R]`), 2 Bảng Xếp Hạng 3D, 5 Skin Súng, 6 Thành tựu/`BadgeService`, HUD Mobile-First (`<= 392px`) + Shop 4 tab + Settings song ngữ EN/VI.

## Chơi thử ngay trong 5 giây
1. Mở **`Game_12_Gravity_Flip_Heist_MVP.rbxlx`** trong **Roblox Studio** → bấm **`Play (F5)`**.
2. **`Q`** (hoặc nút `ĐẢO [Q]`): đảo trọng lực mượt Sàn ↔ Trần bằng `VectorForce` + `AlignOrientation`.
3. **`E`**: nút ngữ cảnh tự đổi — `SIÊU TRỘM` (Hack 3/4 trạm / Lấy Tượng Vàng / Giải cứu đồng đội); `BẢO VỆ` (Bắt trộm gần).
4. **`R`**: `BẢO VỆ` kích hoạt **Bão Trọng Lực** lật ngược cả phòng 10 giây.
5. **Giftcodes:** `GRAVITY12` (+250), `CEILINGRUN` (+300), `HEISTGOLD` (+380).

## Kiểm định & Build đồng bộ 3 lớp (PowerShell 5.1)
```powershell
python tools/build_roblox_artifacts.py; python tools/verify_project.py
# Trước khi Publish Public LIVE (yêu cầu điền đủ 6 Asset ID thật):
python tools/verify_project.py --release
```

## Tài liệu dự án
- [`MASTER_PROMPT_FRAMEWORK_HOAN_THIEN.md`](./MASTER_PROMPT_FRAMEWORK_HOAN_THIEN.md) — Lộ trình 7 Pha / 20 Prompts & tiến độ.
- [`QA_RELEASE_CHECKLIST.md`](./QA_RELEASE_CHECKLIST.md) — Playtest Matrix & checklist Publish LIVE.
- [`MASTER_PROMPTS_5_PHA_ANTI_IDE.md`](./MASTER_PROMPTS_5_PHA_ANTI_IDE.md) — Tài liệu prompt gốc được bảo toàn nguyên vẹn.
