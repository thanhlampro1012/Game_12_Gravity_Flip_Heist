# BỘ KHUNG MASTER PROMPT HOÀN THIỆN — Game 12: Gravity Flip Heist

> **Phiên bản:** v1.0 (Nâng cấp từ [`MASTER_PROMPTS_5_PHA_ANTI_IDE.md`](./MASTER_PROMPTS_5_PHA_ANTI_IDE.md) sau khi audit toàn bộ mã nguồn).  
> **Mục tiêu:** Đưa dự án từ khung MVP (`verify_project.py` 10/10, ~15–20% hoàn thiện) lên bản phát hành **LIVE production** ổn định, cân bằng, đẹp mắt, tối ưu Mobile `<= 392px`, an toàn bảo mật và sẵn sàng monetization.  
> **Nguyên tắc bảo toàn:** Không xóa/sửa file [`MASTER_PROMPTS_5_PHA_ANTI_IDE.md`](./MASTER_PROMPTS_5_PHA_ANTI_IDE.md) gốc; mọi thay đổi mã nguồn sau mỗi Prompt phải qua `tools/build_roblox_artifacts.py` và `tools/verify_project.py`.

---

## Phần 1: Đánh giá Hiện trạng & Bảng Đối Chiếu Lộ Trình

### 1.1. Tóm tắt hiện trạng dự án
- **Điểm mạnh hiện có:**
  - `python tools/verify_project.py` đạt **`10/10 checks passed`** (15 file `.luau` tuân thủ `--!strict`, 0 `any`, 0 API cũ, đồng bộ 3 lớp byte-for-byte giữa `src/`, `Game_12_Gravity_Flip_Heist_MVP.rbxlx`, `Game_12_Gravity_Flip_Heist_Package.rbxmx` và `sourcemap.json`).
  - Selene 0.27.1 đạt 0 errors / 0 warnings; Rojo 7.4.4 build thành công.
  - Có sẵn kiến trúc nền tảng sạch: `SecurityGuard`, `DataProfileService`, `MonetizationService` (có chốt chặn `assetId <= 0`), `Localization` EN/VI, Help Modal, Giftcodes, Daily Login/Quest khung cơ bản.
- **Đánh giá mức độ hoàn thiện:** Hiện tại mới là **khung MVP kỹ thuật (~15–20%)**. Còn nhiều lỗi logic gameplay nghiêm trọng, dead features đã bán/khai báo nhưng chưa có tác dụng, UI chưa đạt chuẩn Mobile `<= 392px`, âm thanh/visual còn sơ khai và chưa có cơ chế chống exploit thực chất / DataStore production.

### 1.2. Bảng 12 lỗ hổng & thiếu sót phát hiện trực tiếp trong mã nguồn

| # | Hạng mục / Lỗ hổng phát hiện trong code | File & vị trí thực tế | Mức độ |
|---|---|---|---|
| 1 | `applyGravitySnap` dùng `VectorForce` (`2.08x`) nhưng teleport cứng `CFrame.new(clampedX, targetY, clampedZ)` — làm mất hướng nhìn (yaw), không xoay ngược 180° trên trần, không bay mượt và chưa xử lý di chuyển ngược trên trần chuẩn. | `src/server/HeistRoundService.luau` (`applyGravitySnap`) | **P0** |
| 2 | Bị bắt (`captured = true`) nhưng `CaptureCage` có `CanCollide = false` và không khoá di chuyển → Trộm tự đi bộ ra khỏi lồng. Giải cứu không có grace period hay vị trí thả an toàn. | `src/server/MapBuilder.luau`, `src/server/HeistRoundService.luau` (`captureThief`, `handleHeistAction`) | **P0** |
| 3 | Lỗ hổng `SwitchTeam` giữa ván: ai join cũng là `THIEF`; bấm `ĐỔI PHE` set `playerCaptured[plr.UserId] = false` (**tự thoát tù!**) và không thả `relicCarrierId`. Chưa có phân vai tự động 1v4 và chưa có điều kiện thắng cho phe Guard. | `src/server/HeistRoundService.luau` (`onPlayerAdded`, `handleSwitchTeam`, `heartbeat`) | **P0** |
| 4 | **Dead features** (đã khai báo/bán nhưng chưa có tác dụng): `silent_boots` không được đọc ở đâu; GamePass `vip_heister` và `neon_flipgun` chưa có perk/model; `LaserBarrier_1/2` vô hại (`CanCollide = false`, không xử lý va chạm); key `btn_rescue` chưa dùng; `setReduceMotion` chưa nối UI. | `src/shared/GameConfig.luau`, `src/shared/MonetizationConfig.luau`, `src/shared/Localization.luau`, `src/client/EffectsAndAudioController.luau` | **P0** |
| 5 | Bug `GoldenRelic` khi người cầm rời phòng: `onPlayerRemoving` set `relicCarrierId = 0` nhưng quên reset `Transparency = 0` và `Position = GameConfig.RELIC_POS` (trận đấu có thể kẹt). | `src/server/HeistRoundService.luau` (`onPlayerRemoving`) | **P0** |
| 6 | Bug `ProcessReceipt` & DataStore: `receipts` chỉ lưu trong RAM (mất khi restart/crash → rủi ro duplicate hoặc mất xu); `DataProfileService` chưa có session lock, retry backoff, schema migration. | `src/server/MonetizationService.luau`, `src/server/DataProfileService.luau` | **P0** |
| 7 | Thiếu kiểm tra vị trí/Line-of-Sight phía Server: `handleHeistAction` tin `hrp.Position` do client nắm NetworkOwnership → dễ bị teleport/noclip hack 4 terminal, cướp Relic và chạm Helipad. | `src/server/HeistRoundService.luau`, `src/server/SecurityGuard.luau` | **P1** |
| 8 | Trùng lặp định nghĩa Map ở 3 nơi (`MapBuilder.luau`, `tools/build_roblox_artifacts.py`, `STUDIO_COMMAND_BAR_BUILD_MAP.luau`); map hiện là hộp trống `90×36×90` thiếu cover, cột, hành lang stealth. | `src/server/MapBuilder.luau`, `tools/build_roblox_artifacts.py`, `STUDIO_COMMAND_BAR_BUILD_MAP.luau` | **P1** |
| 9 | Client thiếu feedback gameplay: không hiển thị tiến độ `terminals` (dù server có gửi), không có 3D Waypoints/Billboard, không có VFX/UI đếm ngược cho `gravityStormActive`/`stormTimer`; bấm `Flip` lúc đang cooldown vẫn phát SFX và giật FOV. | `src/client/HudController.luau` (`fireFlip`, `stateSync`), `src/client/EffectsAndAudioController.luau` | **P1** |
| 10 | UI Mobile `<= 392px` & Song ngữ chưa chuẩn: Top bar nhồi 7 phần tử trên 1 hàng (nút `?` chỉ rộng ~5% ≈ 18px < chuẩn chạm 44px); hardcode `"DAILY LOGIN"`, `"Xu"`, thông báo tiếng Anh từ `DataProfileService`/`init.server`; `listScroll.CanvasSize` cứng `400`; chưa có trạng thái `[OWNED]`. | `src/client/HudController.luau`, `src/server/DataProfileService.luau`, `src/server/init.server.luau` | **P1** |
| 11 | Âm thanh đơn điệu: toàn game chỉ dùng 1 file `electronicpingshort.wav` chỉnh pitch; thiếu BGM động theo pha và bộ SFX riêng cho Flip, Hack, Laser, Capture, Rescue, Storm, Helicopter. | `src/client/EffectsAndAudioController.luau` | **P2** |
| 12 | Thiếu vòng lặp giữ chân dài hạn & LiveOps: chưa có Onboarding 30s, chưa có nơi tiêu Xu sau khi max 4 upgrade (Skin súng/Trail), chưa có Map 2 + Vote, Leaderboard 3D, Achievement/BadgeService, AnalyticsService funnel, QA Playtest Matrix. | Toàn dự án | **P2** |

### 1.3. Bảng đối chiếu 12 Prompt gốc → 20 Prompt hoàn thiện (7 Pha)

| Prompt gốc (`MASTER_PROMPTS_5_PHA_ANTI_IDE.md`) | Prompt mới tương ứng | Phân loại | Ghi chú thay đổi |
|---|---|---|---|
| `Prompt 0.1` | `Prompt 0.1` | Kế thừa & Nâng cấp | Mở rộng kiểm định toolchain + chuẩn hóa cấu trúc `verify_project.py` |
| `Prompt 0.2` | `Prompt 0.2` | Kế thừa & Nâng cấp | Hợp nhất Map về 1 nguồn `MapDefinitions.luau`, sửa `CaptureCage` & `LaserBarrier` |
| *(Chưa có)* | `Prompt 0.3` | **MỚI - Bổ sung** | Vá ngay bug logic & dead features MVP (`SwitchTeam`, `GoldenRelic`, `silent_boots`, localization) |
| `Prompt 1.1` | `Prompt 1.1` | Kế thừa & Nâng cấp | Lực hút mượt `VectorForce` + `AlignOrientation` xoay 180°, giữ yaw, raycast chống kẹt |
| `Prompt 1.2` | `Prompt 1.2` | Kế thừa & Nâng cấp | Bắt thật + thanh đếm loại + giải cứu có tiến độ & miễn nhiễm 2.5s + nút ngữ cảnh |
| *(Chưa có)* | `Prompt 1.3` | **MỚI - Bổ sung** | Vòng lặp 1v4 chuẩn (`LOBBY`/`INFILTRATE`/`ESCAPE`/`ROUND_SUMMARY`), phân vai, Spectate |
| `Prompt 2.1` | `Prompt 2.1` | Kế thừa & Nâng cấp | Dây cáp 3D kéo tượng + Súng 3D cầm tay + sóng Neon + trọn bộ VFX/UI Bão Trọng Lực |
| `Prompt 2.2` | `Prompt 2.2` | Kế thừa & Nâng cấp | 3 loại AI Guard (`LaserPatrolBot`, `SoundHunterBot`, `HelipadWardenBot`) + AI Thief Bot Fill |
| *(Chưa có)* | `Prompt 2.3` | **MỚI - Bổ sung** | Nâng cấp Level Design Bảo Tàng 1 (stealth cover, 2 tầng) + BGM động & SFX riêng |
| `Prompt 3.1` | `Prompt 3.1` | Kế thừa & Nâng cấp | Map 2 (**Ga Tàu Vũ Trụ**) + Hệ thống bỏ phiếu map (`MapVoting`) + dọn rác khi đổi map |
| `Prompt 3.2` | `Prompt 3.2` | Kế thừa & Nâng cấp | Bảng xếp hạng 3D (`OrderedDataStore`) Top Siêu Trộm & Top Bảo Vệ có cache 60–90s |
| *(Chưa có)* | `Prompt 3.3` | **MỚI - Bổ sung** | 3D Waypoints/Billboard tiến độ + Onboarding 30 giây đầu lưu `tutorialCompleted` |
| `Prompt 4.1` | `Prompt 4.1` | Kế thừa & Nâng cấp | Tái thiết kế HUD/Shop Mobile `<= 392px`, `>= 44×44px`, Settings, 100% EN/VI |
| `Prompt 4.2` | `Prompt 4.2` | Kế thừa & Nâng cấp | 5 Skin Súng + Thành tựu/`BadgeService` + perk thật cho `vip_heister` & `neon_flipgun` |
| *(Chưa có)* | `Prompt 4.3` | **MỚI - Bổ sung** | Cân bằng kinh tế, chuỗi Daily Login 7 ngày & 3 Daily Quest xoay vòng |
| `Prompt 5.1` | `Prompt 5.1` | Kế thừa & Nâng cấp | Anti-Exploit server-side (speed/LOS raycast) + fuzz-test harness cho mọi RemoteEvent |
| *(Chưa có)* | `Prompt 5.2` | **MỚI - Bổ sung** | Gia cố DataStore (Session Lock, Retry, Migration v1→v2) & Tối ưu hiệu năng/mạng |
| `Prompt 5.2` *(gốc)* | `Prompt 5.3` | Kế thừa & Nâng cấp | Xếp sau `5.2` để đảm bảo DataStore/Perf ổn trước khi điền 6 ID thật, lưu bền `PurchaseId` & tắt Studio test |
| *(Chưa có)* | `Prompt 6.1` | **MỚI - Bổ sung** | `AnalyticsService` funnel + nâng cấp `verify_project.py` kiểm định chuẩn phát hành |
| *(Chưa có)* | `Prompt 6.2` | **MỚI - Bổ sung** | QA Playtest Matrix + Store Assets + Quy trình Publish LIVE & Hotfix |

> **Lưu ý về đánh số:** `Prompt 5.2` gốc được dời thành **`Prompt 5.3`** để chèn bước gia cố DataStore Production & Tối ưu Hiệu năng (`Prompt 5.2` mới) ngay trước khi gắn Asset ID thật và tắt `DEV_FREE_TEST_IN_STUDIO`.

---

## Phần 2: Hiến Pháp Kỹ Thuật Toàn Cục (Global Guardrails)

*Copy khối dưới đây dán ở đầu mỗi phiên làm việc mới với AI/IDE trước khi chạy bất kỳ Prompt nào trong Phần 3:*

```markdown
### HIẾN PHÁP KỸ THUẬT — Game 12: Gravity Flip Heist (Bắt buộc tuân thủ 100%)
1. **Ngôn ngữ & Chuẩn Luau:**
   - 100% file `.luau` bắt đầu bằng `--!strict`, **0 `any`**, **0 API cũ** (`wait`, `spawn`, `delay`, `BodyVelocity`, `BodyGyro`). Dùng `task.*`, `VectorForce`, `AlignOrientation`, `LinearVelocity`.
   - Tuân thủ `selene.toml` (0 errors, 0 warnings) và build pass bằng Rojo 7.4.4.
2. **Kiến trúc Server-Authoritative & Bảo mật:**
   - Mọi RemoteEvent trong `ReplicatedStorage.GravityHeistRemotes` phải kiểm tra qua `SecurityGuard.checkRateLimit`, validate type/range/enum và kiểm tra quyền/trạng thái ở server.
   - Mọi state/connection gắn theo `UserId` phải dọn sạch trong `Players.PlayerRemoving` để không rò rỉ bộ nhớ.
3. **Song ngữ & UI/UX Mobile-First:**
   - 100% text hiển thị người chơi (UI, nút, modal, toast, thông báo server) phải đi qua `Localization.t(lang, key)` hỗ trợ `en` và `vi`. Không hardcode chuỗi tiếng Anh/Việt rời rạc.
   - Tối ưu màn hình nhỏ `<= 392px`: vùng chạm `>= 44×44px`, dùng `ScreenInsets`/`SafeArea`, `UITextSizeConstraint`, `AutomaticCanvasSize`, tôn trọng tùy chọn `ReduceMotion`.
4. **Quy trình File, Shell & Đồng bộ 3 lớp (Windows PowerShell 5.1):**
   - Dùng UTF-8 (`encoding='utf-8'`). Đặt tên file mới không dấu dùng dấu `_`. Không dùng `&&`/`||` trong PowerShell 5.1 (dùng `;` và kiểm tra `$LASTEXITCODE`).
   - Không xóa dữ liệu gốc và không làm gãy 12 mốc trong `MASTER_PROMPTS_5_PHA_ANTI_IDE.md`.
   - Kết thúc **mọi** Prompt thay đổi code/map bằng lệnh:
     `python tools/build_roblox_artifacts.py; python tools/verify_project.py`
   - Mọi báo cáo kết quả phải dựa trên output thật, không tự đoán tính năng đã chạy nếu chưa kiểm tra.
```

---

## Phần 3: Bộ Khung 20 Master Prompts Thực Chiến (Pha 0 → Pha 6)

### Pha 0 — Nền tảng, Kiến trúc Map & Vá Lỗi MVP

---

### Prompt 0.1 — Kiểm định toolchain & Chuẩn hoá hệ thống verify
- **Nhãn:** `[Kế thừa & Nâng cấp từ Prompt 0.1 gốc]`
- **Ưu tiên:** `P0` | **Phụ thuộc:** Không

**Prompt thực thi (Copy-Paste):**
```markdown
1. Mục tiêu:
   Kiểm định đầy đủ toolchain (Rojo 7.4.4, Selene 0.27.1, Python 3) và chuẩn hoá `tools/verify_project.py` để dễ mở rộng khi thêm module/map mới ở các pha sau mà không phải sửa cứng danh sách rải rác.

2. File tác động:
   - Kiểm tra: `rokit.toml`, `selene.toml`, `.luaurc`, `default.project.json`, `.vscode/tasks.json`
   - Cải tiến nhẹ: `tools/verify_project.py` (không làm giảm bất kỳ check nào trong 10 check gốc)

3. Yêu cầu chi tiết:
   - Xác minh phiên bản thực tế của `rojo`, `selene`, `python` trên máy.
   - Chạy `tools/verify_project.py`, đảm bảo đạt đủ 10/10 check.
   - Kiểm tra regex trong `verify_project.py` xử lý đúng comment block `--[[ ... ]]` và chỉ kiểm tra `Localization.t` theo đúng contract hiện tại (chưa chặn các pattern của pha sau).
   - Cập nhật ghi chú task PowerShell 5.1 trong `.vscode/tasks.json` nếu dùng toán tử `&&` (thay bằng `;`).

4. Tiêu chí nghiệm thu (Acceptance Criteria):
   - In rõ phiên bản Rojo (7.4.4), Selene (0.27.1), Python.
   - `tools/verify_project.py` thoát mã 0 với thông điệp `ALL 10/10 CHECKS PASSED`.
   - Không có file `.luau` nào bị thay đổi logic.

5. Lệnh xác minh (Verify):
   rojo --version; selene --version; python tools/verify_project.py
```

---

### Prompt 0.2 — Kiểm tra trần `Y=34`, Hợp nhất kiến trúc Map 1 nguồn & Sửa va chạm gốc
- **Nhãn:** `[Kế thừa & Nâng cấp từ Prompt 0.2 gốc]`
- **Ưu tiên:** `P0` | **Phụ thuộc:** `Prompt 0.1`

**Prompt thực thi (Copy-Paste):**
```markdown
1. Mục tiêu:
   Kiểm chứng hình học bản đồ hiện tại (`MuseumFloor`, `MuseumCeiling` tại `Y=34`, `Terminal_1..4`, `GoldenRelic`, `CaptureCage`, `Helipad`, `PatrolLaser`, `GuardBot`), đồng thời loại bỏ trùng lặp định nghĩa Map ở 3 nơi bằng cách gom về **1 nguồn dữ liệu duy nhất** và sửa lỗi va chạm `CaptureCage`/`LaserBarrier`.

2. File tác động:
   - Tạo mới: `src/shared/MapDefinitions.luau`
   - Sửa: `src/server/MapBuilder.luau`, `src/shared/GameConfig.luau` (tái xuất hoặc tham chiếu toạ độ nhất quán)
   - Sửa: `tools/build_roblox_artifacts.py`, `STUDIO_COMMAND_BAR_BUILD_MAP.luau`
   - Cập nhật kiểm tra structure trong `tools/verify_project.py`

3. Yêu cầu chi tiết:
   - Định nghĩa kiểu `MapPartDef` và cấu trúc bản đồ `Museum` trong `src/shared/MapDefinitions.luau` (size, pos, color, material, canCollide, transparency, className, attributes). Đảm bảo chuẩn bị sẵn cấu trúc mảng/dictionary để Pha 3 gắn thêm Map 2 dễ dàng.
   - `MapBuilder.luau` đọc trực tiếp từ `MapDefinitions.luau` để dựng `Workspace.GravityHeistMap`.
   - Chỉnh `build_roblox_artifacts.py` đọc/sync nhất quán với dữ liệu `MapDefinitions.luau` (hoặc xuất JSON/spec trung gian tránh lệch toạ độ) và cập nhật `STUDIO_COMMAND_BAR_BUILD_MAP.luau` khớp 100% thông số.
   - Sửa `CaptureCage` từ 1 block `CanCollide = false` thành khung lồng 4 tường + nóc (vẫn có kính trong suốt) để trộm bị nhốt không tự đi bộ thoát ra; kiểm tra khoảng cách spawn ở tâm lồng.
   - Gắn thuộc tính nhận diện rõ cho `LaserBarrier_1`, `LaserBarrier_2` để ở Prompt 0.3/1.x kích hoạt va chạm thật khi `phase == "INFILTRATE"`.
   - Mở `Game_12_Gravity_Flip_Heist_MVP.rbxlx` trong Roblox Studio xác nhận `MuseumCeiling` ở `Y=34.75` (mặt dưới `Y=34.0`), `Terminal_3/4` bám sát trần, `Helipad` ở góc phải dưới và `SpawnLocation.Neutral = true`.

4. Tiêu chí nghiệm thu (Acceptance Criteria):
   - Toạ độ giữa `MapDefinitions.luau`, `MapBuilder.luau`, `MVP.rbxlx` và `STUDIO_COMMAND_BAR_BUILD_MAP.luau` khớp 100%.
   - Trộm đứng trong `CaptureCage` không thể tự bước xuyên tường ra ngoài.
   - Đồng bộ 3 lớp pass 100%.

5. Lệnh xác minh (Verify):
   python tools/build_roblox_artifacts.py; python tools/verify_project.py
```

---

### Prompt 0.3 — Vá Bug Logic & Dead Features của MVP
- **Nhãn:** `[MỚI - Bổ sung]`
- **Ưu tiên:** `P0` | **Phụ thuộc:** `Prompt 0.2`

**Prompt thực thi (Copy-Paste):**
```markdown
1. Mục tiêu:
   Xử lý triệt để toàn bộ bug logic nghiêm trọng và các "dead features" đã audit trong mã nguồn MVP trước khi xây thêm tính năng mới.

2. File tác động:
   - `src/server/HeistRoundService.luau`
   - `src/server/DataProfileService.luau`
   - `src/server/init.server.luau`
   - `src/shared/Localization.luau`
   - `src/client/HudController.luau`
   - `src/client/EffectsAndAudioController.luau`

3. Yêu cầu chi tiết:
   - **Vá `SwitchTeam` exploit:** Chặn đổi phe tự thoát tù (`playerCaptured == true` không được reset về `false`). Trong giai đoạn trận đang diễn ra (`INFILTRATE`/`ESCAPE`), chỉ cho phép đăng ký đổi vai cho ván sau (queue role preference) HOẶC nếu giữ chế độ test tự do trong Studio thì kiểm tra rõ cờ config; khi rời khỏi vai `THIEF` đang giữ `GoldenRelic` phải thả tượng về `GameConfig.RELIC_POS` (`Transparency = 0`).
   - **Vá `onPlayerRemoving`:** Khi `relicCarrierId == userId`, phải reset `GoldenRelic.Transparency = 0` và `GoldenRelic.Position = GameConfig.RELIC_POS`, đồng thời broadcast `notifyAll` để đồng đội biết tượng đã rơi về bệ.
   - **Kích hoạt `LaserBarrier_1/2`:** Khi `phase == "INFILTRATE"`, bất kỳ Thief nào xuyên vào vùng barrier đều bị đẩy lùi + cooldown (giảm lực đẩy theo `laser_vest`) giống `PatrolLaser`; khi sang `ESCAPE`, tắt barrier (`Transparency = 0.9`, disable check).
   - **Kích hoạt `silent_boots`:** Gắn thuộc tính/hàm tính `noiseRadius = baseRadius * (1 - lvl * 0.12)` trong `HeistRoundService` để sẵn sàng liên kết trực tiếp với `GuardBot` (và `SoundHunterBot` ở Prompt 2.2), đồng thời giảm bán kính phát hiện của `GuardBot` hiện tại khi nâng cấp `silent_boots`.
   - **Vá client flip feedback:** Trong `HudController.luau` (`fireFlip`), chỉ phát `EffectsAndAudioController.onFlipFeedback` khi `flipCooldown <= 0` và `not captured` (hoặc kích hoạt feedback khi nhận xác nhận từ server).
   - **Song ngữ toàn diện phía server:** Chuyển toàn bộ chuỗi tiếng Anh hardcode trong `DataProfileService.buyUpgrade`, `init.server.luau` (`Daily:`, `Quest:`, `Code:`, `Already claimed.`...) sang key chuẩn trong `Localization.luau` để `toastNotify` gửi đúng ngôn ngữ EN/VI theo `playerLang`. Sử dụng key `btn_rescue` đã khai báo sẵn.

4. Tiêu chí nghiệm thu (Acceptance Criteria):
   - Carrier rời phòng → `GoldenRelic` lập tức hiện lại tại bệ trung tâm.
   - Người chơi bị bắt bấm `ĐỔI PHE` không thể tự thoát khỏi `CaptureCage`.
   - Chạm `LaserBarrier` lúc `INFILTRATE` bị đẩy lùi và trừ lực theo cấp `laser_vest`; `silent_boots` làm giảm tầm phát hiện của `GuardBot`.
   - Bấm `Q` lúc đang cooldown không phát SFX hay giật FOV.
   - Đổi ngôn ngữ `VI`/`EN` → toàn bộ toast mua đồ, daily, quest, giftcode đổi đúng ngôn ngữ.

5. Lệnh xác minh (Verify):
   python tools/build_roblox_artifacts.py; python tools/verify_project.py
```

---

### Pha 1 — Core Gameplay: Đảo Trọng Lực Mượt, Bắt Giam & Vòng Lặp 1v4

---

### Prompt 1.1 — Vật lý Đảo Trọng Lực Mượt & Xoay Ngược `CFrame` 180°
- **Nhãn:** `[Kế thừa & Nâng cấp từ Prompt 1.1 gốc]`
- **Ưu tiên:** `P0` | **Phụ thuộc:** `Prompt 0.3`

**Prompt thực thi (Copy-Paste):**
```markdown
1. Mục tiêu:
   Nâng cấp `applyGravitySnap` từ dịch chuyển cứng (`CFrame.new`) sang chuyển động hút trọng lực mượt bằng `VectorForce` + `AlignOrientation`, xoay ngược nhân vật 180° khi bám trần nhưng vẫn giữ nguyên hướng nhìn (yaw), kèm xử lý điều khiển & camera mượt trên trần.

2. File tác động:
   - `src/server/HeistRoundService.luau`
   - `src/client/EffectsAndAudioController.luau`
   - Có thể thêm: `src/client/GravityController.luau` (tách riêng logic camera/movement client nếu cần)
   - `src/shared/GameConfig.luau` (hằng số physics lực hút, raycast clearance, thời gian chuyển đổi)

3. Yêu cầu chi tiết:
   - Thay thế teleport tức thời bằng lực hút mượt: khi `dir == "UP"`, bật `VectorForce` (`GravityFlipForce`) hướng lên trên với độ lớn đủ thắng trọng lực và tạo gia tốc mượt; khi `dir == "DOWN"`, tắt lực nâng (hoặc lực đệm giảm giật khi đáp sàn).
   - Thêm `AlignOrientation` (cấu hình `RigidityEnabled = false`, `Responsiveness` cân bằng) để xoay `CFrame` nhân vật lộn ngược 180° quanh trục cục bộ khi ở trần nhưng **bảo toàn yaw hiện tại** (tránh giật quay mặt về hướng Bắc).
   - Raycast kiểm tra trần/sàn và chống kẹt vào vật thể trang trí/tường khi đảo chiều (`clampedX`, `clampedZ`, clearance theo chiều cao `HumanoidRootPart`).
   - Đảm bảo không làm nhân vật bị trạng thái `FallingDown`/`Ragdoll` khi đảo chiều; quản lý `Humanoid:SetStateEnabled` hợp lý và tắt sạch `VectorForce` + `AlignOrientation` khi chết, respawn, bị bắt hoặc sang ván mới.
   - Phía client: lật góc camera mượt (Lerp/Tween ~0.25s) khi `gravityDir` đổi chiều; nếu `reduceMotion == true` thì chuyển tức thời không lắc FOV.
   - Kiểm tra cả PC (R6/R15) và Mobile joystick khi đang chạy ngược trên trần nhà.

4. Tiêu chí nghiệm thu (Acceptance Criteria):
   - Nhân vật bay mượt từ sàn lên trần trong ~0.4–0.65s, lộn ngược 180° trên `MuseumCeiling` và giữ đúng hướng di chuyển đang nhìn.
   - Chạy bộ, rẽ trái/phải và nhảy trên trần không bị văng ra khỏi map hay kẹt vào `Terminal_3/4`.
   - Khi respawn hoặc bị bắt, `GravityFlipForce` và `AlignOrientation` bị dọn sạch, không bay ngược trong lồng giam.

5. Lệnh xác minh (Verify):
   python tools/build_roblox_artifacts.py; python tools/verify_project.py
```

---

### Prompt 1.2 — Bắt Giam Thực Tế, Thanh Đếm Loại, Giải Cứu & Nút Ngữ Cảnh
- **Nhãn:** `[Kế thừa & Nâng cấp từ Prompt 1.2 gốc]`
- **Ưu tiên:** `P0` | **Phụ thuộc:** `Prompt 1.1`

**Prompt thực thi (Copy-Paste):**
```markdown
1. Mục tiêu:
   Hoàn thiện cơ chế **Bảo Vệ bắt Siêu Trộm** thật bằng `CaptureRange`, nhốt vào `CaptureCage` có thanh đếm loại (capture meter), giải cứu đồng đội có tiến độ & miễn nhiễm ngắn, và biến nút hành động `[E]` thành nút ngữ cảnh thông minh.

2. File tác động:
   - `src/server/HeistRoundService.luau`
   - `src/shared/GameTypes.luau` (bổ sung `captureTimer`/`captureMax`, `contextAction`, `carryFreeze`)
   - `src/shared/GameConfig.luau` (`CAPTURE_FREEZE_SEC`, `RESCUE_HOLD_SEC`, `RESCUE_IMMUNE_SEC`, `CAPTURE_COOLDOWN`)
   - `src/client/HudController.luau` (nút ngữ cảnh + thanh tiến độ)

3. Yêu cầu chi tiết:
   - Khi `GUARD` bấm `[E]` hoặc chạm/vung bắt trong `CAPTURE_RANGE` có đường nhìn (LOS) hợp lệ → bắt `THIEF` gần nhất (có cooldown chống spam bắt và animation/highlight phản hồi).
   - Khi bị bắt: đưa vào tâm `CaptureCage`, đặt `WalkSpeed = 0` / `JumpPower = 0` (hoặc Neo vị trí/giới hạn trong lồng), tắt khả năng dùng Súng Đảo Trọng Lực, bắt đầu đếm `captureTimer` (ví dụ `45s` — hết giờ chuyển thành `ELIMINATED` / Spectate đến hết ván).
   - Giải cứu đồng đội: `THIEF` khác ở gần `CaptureCage` giữ/bấm tương tác để tăng tiến độ giải cứu (hoặc giữ 1.5s chống cướp trắng), hoàn tất sẽ thả ra vị trí an toàn bên ngoài lồng, khôi phục tốc độ, cấp **`2.5s` miễn nhiễm bắt lại** (nhấp nháy khiên xanh), cộng `RESCUE_REWARD`.
   - Sửa lỗ hổng nút `[E]` của Guard: tách rõ hành động **BẮT** (khi có Thief trong `CAPTURE_RANGE`) và **BÃO TRỌNG LỰC** (khi có nút riêng hoặc khi cooldown sẵn sàng), tránh trường hợp muốn bật Bão nhưng lại bị nuốt input hoặc ngược lại.
   - Đồng bộ `contextAction` để nút di động tự đổi nhãn theo ngữ cảnh: `HACK`, `GRAB`, `RESCUE`, `CAPTURE`, `STORM` (dùng key từ `Localization.luau`).

4. Tiêu chí nghiệm thu (Acceptance Criteria):
   - Guard bắt thật Thief ở khoảng cách `<= CAPTURE_RANGE` (không xuyên tường).
   - Thief trong lồng không thoát được bằng bất kỳ phím/nút nào; đồng đội giải cứu thành công nhận xu và có 2.5s miễn nhiễm.
   - Hết `captureTimer`, Thief chuyển sang loại (`ELIMINATED`).

5. Lệnh xác minh (Verify):
   python tools/build_roblox_artifacts.py; python tools/verify_project.py
```

---

### Prompt 1.3 — Vòng Lặp Trận Đấu Asymmetric 1v4 Hoàn Chỉnh & Spectate
- **Nhãn:** `[MỚI - Bổ sung]`
- **Ưu tiên:** `P0` | **Phụ thuộc:** `Prompt 1.2`

**Prompt thực thi (Copy-Paste):**
```markdown
1. Mục tiêu:
   Hoàn thiện trọn vẹn vòng lặp Asymmetric 1v4: chuyển pha chuẩn xác, phân vai tự động công bằng, đầy đủ điều kiện thắng/thua cho cả 2 phe, chế độ Spectate và màn hình tổng kết ván (Round Summary).

2. File tác động:
   - `src/server/HeistRoundService.luau`
   - `src/shared/GameTypes.luau` (`HeistPhase` thêm `"ROUND_SUMMARY"`, `RoundSummary` payload)
   - `src/shared/GameConfig.luau` (thưởng team, Guard chance weight)
   - `src/shared/Localization.luau`
   - `src/client/HudController.luau` (panel Round Summary + thanh nút Spectate)

3. Yêu cầu chi tiết:
   - Thiết lập chu trình pha chuẩn: `INTERMISSION` (chờ & đếm ngược, cho phép `SwitchTeam` / `VoteMap` ở Pha 3) → `INFILTRATE` → `ESCAPE` → `ROUND_SUMMARY` (~8s) → lặp lại.
   - **Phân vai tự động (Weighted Guard Chance):** Mỗi người chơi có bộ đếm xác suất làm Guard (tăng khi làm Thief, reset về thấp khi vừa làm Guard). Đảm bảo với `>= 2` người luôn có **1 Guard**; nếu chơi **Solo 1 người**, vẫn giữ nút chuyển vai để test cả 2 phe (có AI Thief hỗ trợ ở Prompt 2.2).
   - **Điều kiện kết thúc trận đầy đủ:**
     - **Thief thắng:** Cầm `GoldenRelic` chạm `Helipad` trong `ESCAPE` (thưởng toàn bộ Thief còn sống/đã giải cứu, bonus cho người thoát).
     - **Guard thắng:** (a) Toàn bộ Thief bị bắt/loại (`captured` hoặc `ELIMINATED`), HOẶC (b) Hết giờ `INFILTRATE` / `ESCAPE` mà tượng chưa ra Helipad.
   - **Chế độ Spectate:** Người chơi bị `ELIMINATED` hoặc vào phòng giữa ván chuyển `CameraSubject` theo dõi đồng đội còn sống (có nút Prev/Next target), không ảnh hưởng gameplay.
   - **Màn hình Round Summary:** Hiển thị phe thắng, thời gian ván, MVP (hack nhiều nhất / bắt nhiều nhất / giải cứu), số Xu kiếm được trong ván, song ngữ EN/VI.

4. Tiêu chí nghiệm thu (Acceptance Criteria):
   - Chạy thử 2P: ván tự phân 1 Guard + 1 Thief; Guard bắt xong Thief → trận kết thúc ngay, hiển thị màn hình Guard thắng + thưởng Xu.
   - Thief mang tượng chạm Helipad → Thief thắng, hiển thị Round Summary rồi sang ván mới sạch sẽ.
   - Người chơi mới join giữa ván ở chế độ Spectate, không spawn đè vào trận.

5. Lệnh xác minh (Verify):
   python tools/build_roblox_artifacts.py; python tools/verify_project.py
```

---

### Pha 2 — Juice 3D, AI Bảo Vệ Đa Tầng, Level Art & Âm Thanh

---

### Prompt 2.1 — Dây Cáp 3D Kéo Tượng Vàng, Súng Trọng Lực & VFX Bão Trọng Lực
- **Nhãn:** `[Kế thừa & Nâng cấp từ Prompt 2.1 gốc]`
- **Ưu tiên:** `P1` | **Phụ thuộc:** `Prompt 1.3`

**Prompt thực thi (Copy-Paste):**
```markdown
1. Mục tiêu:
   Tăng "game feel" và nhận diện thị giác đỉnh cao cho dự án: dây cáp 3D kéo Tượng Vàng có lực kéo thực tế, Súng Đảo Trọng Lực 3D gắn tay nhân vật, sóng trọng lực Neon tỏa tròn và trọn bộ hiệu ứng Bão Trọng Lực.

2. File tác động:
   - `src/server/HeistRoundService.luau` (gắn/tháo cáp kéo + giảm nhẹ WalkSpeed khi kéo tượng + replicate VFX trigger)
   - `src/client/EffectsAndAudioController.luau` (VFX pool: sóng Neon, trail trọng lực, hiệu ứng Bão)
   - `src/shared/RemoteNames.luau` (nếu thêm event `VfxEvent` gọn nhẹ để tránh spam `StateSync`)
   - `src/client/HudController.luau` (banner/overlay cảnh báo đếm ngược `stormTimer`)
   - Tạo mới (nếu tách gọn): `src/server/ToolFactory.luau` (tạo model Súng Đảo Trọng Lực 3D)

3. Yêu cầu chi tiết:
   - **Dây cáp 3D kéo Tượng Vàng:** Khi Thief cầm tượng, thay vì teleport cứng tượng bay trên đầu, tạo **`Beam`/`RopeConstraint`** nối từ `HumanoidRootPart`/balo tới `GoldenRelic` phát sáng vàng; tượng lơ lửng trôi theo sau (có damping nhẹ và giảm 10–12% tốc chạy để tạo căng thẳng lúc `ESCAPE`). Khi bị bắt hoặc rời phòng, tự tháo constraint và trả tượng về bệ.
   - **Súng Đảo Trọng Lực 3D:** Tạo model súng sci-fi (dùng Part/Neon gọn nhẹ, hỗ trợ thay màu/skin ở Prompt 4.2) gắn lên nhân vật khi ở vai `THIEF` hoặc khi dùng `[Q]`.
   - **Sóng trọng lực Neon:** Mỗi lần flip, phát ra vòng shockwave Neon mở rộng + fade out (tím khi lên trần, xanh cyan khi xuống sàn) kèm hạt tia năng lượng nhỏ ở chân. Dùng cơ chế cleanup/pool để không lag Mobile.
   - **Bão Trọng Lực (10s):** Đổi nhẹ `Lighting` (ColorCorrection tint tím/xanh, Bloom tăng nhẹ), tạo particle trôi ngược trong phòng, viền màn hình nhấp nháy cảnh báo nhẹ (tôn trọng `ReduceMotion`) và thanh đếm ngược `stormTimer`. Khôi phục sạch `Lighting` gốc ngay khi bão kết thúc hoặc đổi ván.

4. Tiêu chí nghiệm thu (Acceptance Criteria):
   - Kéo Tượng Vàng thấy dây cáp 3D nối mượt, không xuyên tường kéo sập nhân vật.
   - Bấm `[Q]` có sóng Neon + tia phát sáng dưới chân, không rò rỉ instance sau 20 lần flip liên tục.
   - Hết 10s Bão Trọng Lực, ánh sáng và viền cảnh báo trả về đúng nguyên trạng.

5. Lệnh xác minh (Verify):
   python tools/build_roblox_artifacts.py; python tools/verify_project.py
```

---

### Prompt 2.2 — Hệ thống 3 Loại AI Bảo Vệ & AI Bot Fill Chống Chết Sảnh
- **Nhãn:** `[Kế thừa & Nâng cấp từ Prompt 2.2 gốc]`
- **Ưu tiên:** `P1` | **Phụ thuộc:** `Prompt 2.1`

**Prompt thực thi (Copy-Paste):**
```markdown
1. Mục tiêu:
   Nâng cấp 1 `GuardBot` đi vòng tròn đơn điệu thành **3 loại AI Bảo Vệ** có hành vi chiến thuật rõ ràng (có liên kết `silent_boots`), đồng thời thêm **AI Thief Bot Fill** để khi người chơi solo ở vai Guard vẫn có ván chơi thật không bị "chết sảnh".

2. File tác động:
   - Tạo mới: `src/server/GuardAIService.luau`
   - Sửa: `src/server/HeistRoundService.luau` (uỷ quyền AI cho `GuardAIService`, hook noise event & bot fill)
   - Sửa: `src/shared/GameConfig.luau` (thông số speed/range/FOV cho 3 loại bot)
   - Sửa: `src/shared/MapDefinitions.luau` (waypoints tuần tra cho từng bot)

3. Yêu cầu chi tiết:
   - **3 loại AI Bảo Vệ (State machine: `PATROL` → `ALERT` → `CHASE` → `RETURN`):**
     1. **`LaserPatrolBot` (Tuần tra laser):** Đi theo waypoint cố định, quét nón laser đỏ phía trước (`Dot` + Raycast tránh thấy xuyên tường). Phát hiện Thief sẽ đổi mắt sang đỏ rực, hú còi báo động ngắn và truy đuổi.
     2. **`SoundHunterBot` (Đuổi theo âm thanh):** Nghe tiếng bước chân khi chạy nhanh, tiếng Flip gần đó và tiếng Hack lỗi/đang hack. Bán kính nghe được tính giảm trực tiếp theo cấp **`silent_boots`** của Thief.
     3. **`HelipadWardenBot` (Canh bãi trực thăng):** Ngủ/tuần chậm khi `INFILTRATE`; chuyển sang trạng thái cảnh giác cao và chốt chặn đường dẫn ra `Helipad` khi bước vào pha `ESCAPE`.
   - Đọc rõ `state` bằng màu đèn mắt/Billboard icon (`!` vàng khi `ALERT`, `!` đỏ khi `CHASE`).
   - **AI Bot Fill chống chết sảnh:** Nếu tổng số người chơi `< 2` và người chơi chọn vai `GUARD` (hoặc khi solo test), tự spawn 2 AI Thief đơn giản biết chạy tới terminal chưa hack và tránh laser để người chơi vẫn săn bắt được; tự despawn ngay khi có đủ người thật.
   - Đảm bảo hiệu năng: cập nhật AI theo tick hợp lý (~10–15Hz cho raycast/path logic) và nội suy mượt.

4. Tiêu chí nghiệm thu (Acceptance Criteria):
   - Thief nâng `silent_boots` cấp cao chạy sát sau lưng `SoundHunterBot` ít bị phát hiện hơn cấp 0.
   - Cả 3 loại bot không nhìn/bắt xuyên tường đặc.
   - Solo chọn vai Guard thấy có AI Thief để truy bắt; khi đủ `>= 2` người thật bot fill tự ẩn.

5. Lệnh xác minh (Verify):
   python tools/build_roblox_artifacts.py; python tools/verify_project.py
```

---

### Prompt 2.3 — Nâng cấp Level Design Bảo Tàng 1 & Hệ thống Âm thanh (BGM/SFX)
- **Nhãn:** `[MỚI - Bổ sung]`
- **Ưu tiên:** `P1` | **Phụ thuộc:** `Prompt 2.2`

**Prompt thực thi (Copy-Paste):**
```markdown
1. Mục tiêu:
   Biến `GravityHeistMap` từ chiếc hộp trống `90×36×90` thành **Bảo Tàng Stealth-Heist có chiều sâu kiến trúc** (nơi núp, cột trưng bày, bục 2 tầng, trực thăng 3D) và xây dựng hệ thống **BGM động + bộ SFX riêng biệt**.

2. File tác động:
   - `src/shared/MapDefinitions.luau`
   - `src/server/MapBuilder.luau`
   - `src/client/EffectsAndAudioController.luau`
   - `src/shared/Localization.luau` (label volume BGM/SFX nếu cần)
   - `tools/build_roblox_artifacts.py`, `STUDIO_COMMAND_BAR_BUILD_MAP.luau`

3. Yêu cầu chi tiết:
   - **Level Design Bảo Tàng 1 (tối ưu thị giác & stealth):**
     - Thêm cụm cột đá/kính trưng bày đối xứng có khe núp (che tầm nhìn của Guard & `LaserPatrolBot`), hành lang bên hông nối từ `Terminal_1/2` tới `RelicPedestal`.
     - Thêm bục trung gian / đèn chùm / dải Neon dẫn đường trên cả sàn và trần để người chơi không bị mất phương hướng khi chạy ngược.
     - Tạo hình mô hình trực thăng cứu hộ đơn giản ở `Helipad` (cánh quạt quay nhẹ khi bước vào pha `ESCAPE`, đèn tín hiệu xanh lá).
     - Kiểm tra ánh sáng (`Lighting` + `PointLight`/`SpotLight` có chọn lọc, tắt Shadow trên part nhỏ để giữ 60 FPS Mobile). Đảm bảo không có part nào chặn lối đi hoặc cản nhân vật flip lên/xuống tại 4 trạm hack.
   - **Hệ thống Âm thanh phân lớp (SoundGroups):**
     - Tách 2 `SoundGroup`: `BGM` và `SFX` (sẵn sàng gắn slider Settings ở Prompt 4.1).
     - **BGM động 3 trạng thái (crossfade mượt):** `INFILTRATE` (nhạc rình rập căng thẳng nhẹ), `ESCAPE` (nhạc rượt đuổi dồn dập), `INTERMISSION`/`LOBBY` (nhạc nền thư giãn).
     - **SFX riêng biệt** thay thế 1 tiếng `electronicpingshort.wav` duy nhất: Flip lên/xuống, Hack tick + hoàn tất, Laser trigger, Capture/Cage lock, Rescue, Storm siren + rumble, Helicopter extract, Click UI, Mua Shop. Dùng sound asset hợp lệ/built-in có fallback an toàn tránh lỗi Console 403/failed to load.

4. Tiêu chí nghiệm thu (Acceptance Criteria):
   - Bảo tàng có đủ cover, cột, đèn dẫn hướng sàn/trần và trực thăng tại Helipad; không có vị trí bị kẹt khi Flip.
   - Output Console Roblox Studio không báo lỗi đỏ failed-to-load audio.
   - BGM tự crossfade khi chuyển pha `INFILTRATE` → `ESCAPE` → `INTERMISSION`.

5. Lệnh xác minh (Verify):
   python tools/build_roblox_artifacts.py; python tools/verify_project.py
```

---

### Pha 3 — Mở Rộng Nội Dung, Bản Đồ 2, Social & Onboarding

---

### Prompt 3.1 — Bản Đồ Thứ 2 (Ga Tàu Vũ Trụ) & Hệ Thống Bỏ Phiếu Map
- **Nhãn:** `[Kế thừa & Nâng cấp từ Prompt 3.1 gốc]`
- **Ưu tiên:** `P1` | **Phụ thuộc:** `Prompt 2.3`

**Prompt thực thi (Copy-Paste):**
```markdown
1. Mục tiêu:
   Thêm bản đồ thứ 2 (**Ga Tàu Vũ Trụ — Orbital Gravity Station**) dựa trên kiến trúc `MapDefinitions.luau` và tích hợp **Hệ thống Bỏ Phiếu Map (`MapVoting`)** ở pha `INTERMISSION`.

2. File tác động:
   - `src/shared/MapDefinitions.luau` (bổ sung definition `orbital_station`)
   - `src/shared/RemoteNames.luau` (thêm `VOTE_MAP = "VoteMap"`)
   - `src/shared/GameTypes.luau` (thêm `activeMapId`, `mapVotes`, `mapVotingOpen`)
   - `src/server/MapBuilder.luau` (hàm `loadMap(mapId)` dọn sạch map cũ trước khi dựng map mới)
   - `src/server/HeistRoundService.luau`, `src/server/init.server.luau`
   - `src/client/HudController.luau` (UI bỏ phiếu gọn đẹp trong lúc `INTERMISSION`)
   - `src/shared/Localization.luau`

3. Yêu cầu chi tiết:
   - **Map 2 — Ga Tàu Vũ Trụ (`orbital_station`):**
     - Phong cách sci-fi tàu quỹ đạo (kim loại tối + Neon xanh lam/cam, cửa sổ ngắm vũ trụ giả lập), bố trí `FLOOR_Y`, `CEILING_Y` (có thể cao hơn nhẹ, ví dụ trần `Y=38`), **4 trạm hack** với vị trí và đường chạy stealth khác hẳn Bảo Tàng 1 (tạo nhịp chơi mới), vị trí `Relic`/`Energy Core`, `CaptureCage`, `Helipad`/`Escape Pod`, waypoints riêng cho 3 AI Guard.
   - **Map Voting:**
     - Mở trong pha `INTERMISSION`; mỗi người chơi được chọn 1 trong 2 map (đổi phiếu được, rate-limit qua `SecurityGuard`).
     - Hết giờ chọn map nhiều phiếu nhất (hòa → random công bằng).
     - `MapBuilder.loadMap(mapId)` destroy sạch folder cũ, cập nhật thông số active map (`FLOOR_Y`, `CEILING_Y`, `TERMINAL_POSITIONS`, `RELIC_POS`, `CAGE_POS`, `HELIPAD_POS`, waypoints) và đặt lại người chơi an toàn tại `SpawnLocation`.

4. Tiêu chí nghiệm thu (Acceptance Criteria):
   - Phiếu vote cập nhật real-time giữa các client.
   - Đổi qua lại giữa Bảo Tàng và Ga Tàu Vũ Trụ 3 vòng liên tiếp không sót part rác, không lỗi trạm hack lơ lửng hay lệch độ cao trần.

5. Lệnh xác minh (Verify):
   python tools/build_roblox_artifacts.py; python tools/verify_project.py
```

---

### Prompt 3.2 — Bảng Xếp Hạng 3D Top Siêu Trộm & Top Bảo Vệ
- **Nhãn:** `[Kế thừa & Nâng cấp từ Prompt 3.2 gốc]`
- **Ưu tiên:** `P2` | **Phụ thuộc:** `Prompt 3.1`

**Prompt thực thi (Copy-Paste):**
```markdown
1. Mục tiêu:
   Xây dựng **2 Bảng Xếp Hạng 3D** đặt ngay trong cả 2 bản đồ hiển thị **Top 10 Siêu Trộm (`heistWins`)** và **Top 10 Bảo Vệ (`guardCaptures`)**, sử dụng `OrderedDataStore` có cache an toàn.

2. File tác động:
   - Tạo mới: `src/server/LeaderboardService.luau`
   - Sửa: `src/server/DataProfileService.luau` (hook đẩy điểm khi thắng/bắt)
   - Sửa: `src/server/init.server.luau` (khởi chạy & cleanup)
   - Sửa: `src/shared/MapDefinitions.luau` (vị trí gắn bảng xếp hạng 3D đẹp mắt trên cả 2 map)
   - Sửa: `src/shared/Localization.luau` (tiêu đề bảng song ngữ hoặc hiển thị chuẩn quốc tế)

3. Yêu cầu chi tiết:
   - Tạo 2 `OrderedDataStore`: `GFH_TopThieves_v1` và `GFH_TopGuards_v1`.
   - **Chống vượt quota & Fallback an toàn:**
     - Chỉ cập nhật `OrderedDataStore` theo batch khi kết thúc ván hoặc trước `PlayerRemoving` (bọc `pcall`).
     - Refresh hiển thị bảng 3D định kỳ **60–90 giây/lần** (không gọi mỗi giây).
     - Cache tên hiển thị (`Players:GetNameFromUserIdAsync`) theo `userId` để không gọi HTTP lặp lại; trong Studio (khi không có quyền API) tự fallback sang dữ liệu phiên hiện tại để vẫn test giao diện bảng đẹp.
   - Thiết kế `SurfaceGui` 3D gọn, độ tương phản cao, tô nổi Top 1 (Vàng), Top 2 (Bạc), Top 3 (Đồng).

4. Tiêu chí nghiệm thu (Acceptance Criteria):
   - Bảng 3D hiện diện rõ ở cả Bảo Tàng và Ga Tàu Vũ Trụ, không cản đường chạy/góc camera.
   - Không spam lỗi DataStore hay vượt quota khi chơi thử 10 phút trong Studio.

5. Lệnh xác minh (Verify):
   python tools/build_roblox_artifacts.py; python tools/verify_project.py
```

---

### Prompt 3.3 — Chỉ Dẫn 3D (Waypoints/Billboard) & Onboarding 30 Giây Đầu
- **Nhãn:** `[MỚI - Bổ sung]`
- **Ưu tiên:** `P1` | **Phụ thuộc:** `Prompt 3.1`

**Prompt thực thi (Copy-Paste):**
```markdown
1. Mục tiêu:
   Đảm bảo người chơi mới hiểu luật trong **30 giây đầu tiên mà không cần đọc chữ dài**, bằng hệ thống **3D Waypoints/Billboard** và checklist hướng dẫn tương tác 3 bước tự tắt khi hoàn thành.

2. File tác động:
   - Tạo mới: `src/client/WaypointController.luau`
   - Sửa: `src/client/HudController.luau` (mini-checklist Onboarding 3 bước)
   - Sửa: `src/server/DataProfileService.luau` (thêm cờ `tutorialCompleted: boolean`, thưởng 100 Xu hoàn thành)
   - Sửa: `src/shared/GameTypes.luau`, `src/shared/Localization.luau`

3. Yêu cầu chi tiết:
   - **3D Waypoints & Billboard động theo pha/vai (cực gọn, không rối màn hình):**
     - `INFILTRATE` (Thief): icon + `% tiến độ` nổi nhẹ trên 4 `Terminal_1..4` (ghi rõ icon Sàn `↓` / Trần `↑`), đổi xanh lá khi đã hack xong.
     - `ESCAPE` (Thief): waypoint tới `GoldenRelic` (nếu chưa ai giữ) hoặc tới `Helipad` (khi đang mang tượng).
     - Khi có đồng đội bị bắt: waypoint đỏ nhấp nháy nhẹ ở `CaptureCage`.
     - `GUARD`: chỉ báo mờ cho `Terminal` đang bị hack hoặc vị trí người cầm tượng lúc `ESCAPE`.
   - **Onboarding 30 giây (tối đa 3 bước ngắn, lưu `tutorialCompleted`):**
     1. Bấm `[Q]` / `ĐẢO` để lộn ngược lên trần lần đầu.
     2. Hack thành công (hoặc tăng tiến độ) 1 trạm.
     3. Hoàn thành thoát thân hoặc bắt giữ 1 mục tiêu (sau đó thưởng `+100 Xu` và vĩnh viễn ẩn checklist).
   - Nút bỏ qua (`Skip`) nhỏ gọn cho người chơi cũ.

4. Tiêu chí nghiệm thu (Acceptance Criteria):
   - Nhìn vào map thấy ngay trạm nào trên trần/dưới sàn và tiến độ hack `%` thực tế từ server.
   - Tài khoản mới hoàn thành 3 bước nhận `+100 Xu`, rejoin không bị hiện lại checklist.

5. Lệnh xác minh (Verify):
   python tools/build_roblox_artifacts.py; python tools/verify_project.py
```

---

### Pha 4 — Mobile UX, Cosmetics, Badge & Kinh Tế Giữ Chân

---

### Prompt 4.1 — Tái Thiết Kế HUD & Shop Mobile-First (`<= 392px`) + Settings
- **Nhãn:** `[Kế thừa & Nâng cấp từ Prompt 4.1 gốc]`
- **Ưu tiên:** `P1` | **Phụ thuộc:** `Prompt 3.3`

**Prompt thực thi (Copy-Paste):**
```markdown
1. Mục tiêu:
   Kiểm tra và tái thiết kế toàn bộ HUD, Dock điều khiển, Shop và bảng Settings chuẩn **Mobile-First (`<= 392px`)**, đảm bảo 0 chồng chữ, 0 nút nhỏ hơn chuẩn chạm, `SafeArea` chuẩn và **100% song ngữ EN/VI**.

2. File tác động:
   - `src/client/HudController.luau`
   - `src/client/EffectsAndAudioController.luau` (kết nối slider âm lượng BGM/SFX & nút `ReduceMotion`)
   - `src/shared/Localization.luau`
   - `src/shared/GameTypes.luau` (cờ `ownedPasses` gửi client để hiển thị `[OWNED]`)

3. Yêu cầu chi tiết:
   - **Top bar gọn trên `<= 392px`:** Bỏ nhồi 7 phần tử trên 1 hàng (hiện nút `?` quá bé!). Chỉ giữ cụm thông tin chính (`Vai · Tiến độ · Giờ`, `Xu`) + 2–3 nút vuông lớn (`Shop`, `Menu/Settings`, `Swap`) với vùng chạm **`>= 44×44px`**. Chuyển `Language`, `BGM/SFX Slider`, `ReduceMotion`, `Help` vào **Settings Modal** gọn gàng.
   - **Bottom Action Dock:** Tối ưu 2 nút lớn **`ĐẢO [Q]`** và nút ngữ cảnh **`HACK / LẤY / GIẢI CỨU / BẮT`** không đè lên joystick di chuyển hay nút Jump mặc định của Roblox Mobile (kiểm tra `ScreenGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets` và vùng an toàn tay phải).
   - **Shop Modal chia Tab:** `Nâng Cấp` | `Skin Súng` (chờ Prompt 4.2) | `VIP / Xu` | `Mã & Quà`. Đổi `listScroll` sang **`AutomaticCanvasSize = Enum.AutomaticSize.Y`** (bỏ cứng `400`).
   - **Hiển thị trạng thái thật:** Các GamePass đã sở hữu hiển thị **`[OWNED]` / `[ĐÃ SỞ HỮU]`** (không cho bấm mua lặp); toàn bộ `"DAILY LOGIN"`, `"Xu"`, `"PASS:"` đổi qua `Localization.t`.
   - Test thực tế trên Device Emulator ở `iPhone SE (375×667)`, `392×844` và `PC 1280×720`.

4. Tiêu chí nghiệm thu (Acceptance Criteria):
   - Ở `375px` và `392px`: không có bất kỳ chữ nào bị tràn/cắt, tất cả nút bấm chính `>= 44×44px`, không đè lên thumbstick/jump button.
   - Bật `ReduceMotion` trong Settings → tắt hiệu ứng giật FOV & rung/nháy bão.
   - `grep`/rà soát không còn chuỗi UI hardcode ngoài `Localization.luau`.

5. Lệnh xác minh (Verify):
   python tools/build_roblox_artifacts.py; python tools/verify_project.py
```

---

### Prompt 4.2 — 5 Skin Súng Đảo Trọng Lực, Thành Tựu, `BadgeService` & GamePass Perks
- **Nhãn:** `[Kế thừa & Nâng cấp từ Prompt 4.2 gốc]`
- **Ưu tiên:** `P1` | **Phụ thuộc:** `Prompt 4.1`

**Prompt thực thi (Copy-Paste):**
```markdown
1. Mục tiêu:
   Tạo nơi tiêu Xu dài hạn và hoàn thiện monetization công bằng F2P bằng **5 Skin Súng Đảo Trọng Lực**, hệ thống **Thành tựu + `BadgeService`**, và hiện thực hóa quyền lợi thật cho GamePass `vip_heister` & `neon_flipgun`.

2. File tác động:
   - `src/shared/GameConfig.luau` (danh sách 5 Skin & Thành tựu + placeholder `badgeId`)
   - `src/shared/MonetizationConfig.luau` (giữ `DEV_FREE_TEST_IN_STUDIO = true` cho tới Prompt 5.3)
   - `src/shared/Localization.luau`
   - `src/server/DataProfileService.luau` (lưu `ownedSkins`, `equippedSkin`, `achievements`)
   - Tạo mới: `src/server/BadgeAchievementService.luau`
   - Sửa: `src/server/ToolFactory.luau`, `src/server/HeistRoundService.luau`, `src/server/init.server.luau`
   - Sửa: `src/client/HudController.luau` (Tab `Skin Súng` & danh sách Thành tựu)

3. Yêu cầu chi tiết:
   - **5 Skin Súng Đảo Trọng Lực** (chỉ thay đổi ngoại hình/VFX, **không Pay-to-Win**):
     1. `classic_purple` (Mặc định miễn phí)
     2. `cyber_cyan` (Mua bằng Xu — 600 Xu)
     3. `solar_gold` (Mua bằng Xu — 1,400 Xu)
     4. `void_crimson` (Mua bằng Xu — 2,600 Xu)
     5. `neon_prism` (Mở khóa qua GamePass `neon_flipgun` hoặc sự kiện đặc biệt — có màu sóng Neon đổi sắc riêng)
   - **Quyền lợi GamePass thật (công bằng F2P):**
     - `vip_heister`: tag `[VIP]` trên bảng tên/chat/Summary, hào quang/trail nhẹ và `+15%` Xu thưởng cuối ván (stack riêng với `double_coins` có kiểm soát).
     - `neon_flipgun`: mở khóa skin `neon_prism` + âm thanh Flip sci-fi đặc biệt.
     - `double_coins`: giữ logic x2 Xu nguồn gameplay như hiện có.
   - **Thành tựu & `BadgeService`:** Tối thiểu 6 mốc (Lần đầu đảo trần, Hack 10 trạm, Thoát thân lần đầu, Giải cứu 3 đồng đội, Bắt 5 siêu trộm, Sống sót qua Bão Trọng Lực). Thiết kế an toàn: nếu `badgeId <= 0` thì vẫn mở thành tựu trong DataStore + thưởng Xu mà không báo lỗi `BadgeService`.

4. Tiêu chí nghiệm thu (Acceptance Criteria):
   - Mua & trang bị skin trong Shop → đổi màu/model Súng 3D và sóng Neon thật khi Flip; rejoin vẫn giữ skin đã chọn.
   - Đạt mốc thành tựu → bật toast song ngữ + cộng thưởng + gọi `AwardBadge` an toàn khi `badgeId > 0`.
   - `vip_heister` và `neon_flipgun` thể hiện rõ quyền lợi trên nhân vật/UI.

5. Lệnh xác minh (Verify):
   python tools/build_roblox_artifacts.py; python tools/verify_project.py
```

---

### Prompt 4.3 — Cân Bằng Kinh Tế & Vòng Lặp Giữ Chân 7 Ngày
- **Nhãn:** `[MỚI - Bổ sung]`
- **Ưu tiên:** `P2` | **Phụ thuộc:** `Prompt 4.2`

**Prompt thực thi (Copy-Paste):**
```markdown
1. Mục tiêu:
   Cân bằng toàn bộ nguồn thu (Coin Sources) và nguồn tiêu (Coin Sinks) để tạo nhịp tiến triển hấp dẫn trong 7 ngày đầu mà không lạm phát hay bắt người chơi cày quá lâu, kèm xoay vòng 3 loại Daily Quest.

2. File tác động:
   - `src/shared/GameConfig.luau`
   - `src/server/DataProfileService.luau`
   - `src/server/HeistRoundService.luau` (hook sự kiện quest theo đúng loại)
   - `src/shared/GameTypes.luau`, `src/shared/Localization.luau`
   - `src/client/HudController.luau` (hiển thị chuỗi Daily Login 7 ngày + tên Quest hiện tại)

3. Yêu cầu chi tiết:
   - **Audit & Cân bằng Kinh tế (ghi bảng tính ngay trong comment/tóm tắt):**
     - Mức thu trung bình 1 ván (~3 phút): ~180–350 Xu (không tính pass).
     - Chi phí nâng cấp Lv1–Lv5: đảm bảo nâng được Lv1 sau ~1 ván, max toàn bộ 4 upgrade sau ~25–35 ván.
     - Skin súng từ 600 → 2,600 Xu tạo mục tiêu trung/dài hạn rõ ràng.
   - **Chuỗi Daily Login 7 ngày:** Ngày 1→6 tăng dần Xu, **Ngày 7** thưởng lớn + mở khóa/tặng hiệu ứng hoặc trail đặc biệt (hoặc thưởng lớn nếu đã sở hữu). Hiển thị trực quan 7 ô ngày trong tab Quà.
   - **Xoay vòng 3 loại Daily Quest ngẫu nhiên mỗi ngày UTC:** (a) Hack `4` trạm, (b) Thắng/Thoát thân hoặc Bắt `2` lần, (c) Giải cứu `2` đồng đội hoặc sống sót qua `2` Bão Trọng Lực. Đồng bộ đúng `questType` lên client.

4. Tiêu chí nghiệm thu (Acceptance Criteria):
   - Bảng cân bằng kinh tế rõ ràng (Xu/phút, số ván để mua upgrade & skin).
   - UI hiển thị đúng 7 ô Daily Login (ô đã nhận, ô hôm nay, ô khóa) và đúng loại Quest của ngày.
   - Rejoin trong cùng ngày không reset tiến độ quest hay cho nhận lặp Daily Login.

5. Lệnh xác minh (Verify):
   python tools/build_roblox_artifacts.py; python tools/verify_project.py
```

---

### Pha 5 — Bảo Mật, Độ Bền Dữ Liệu, Hiệu Năng & Go-Live Monetization

---

### Prompt 5.1 — Gia Cố Anti-Exploit & Fuzz-Test Tất Cả RemoteEvents
- **Nhãn:** `[Kế thừa & Nâng cấp từ Prompt 5.1 gốc]`
- **Ưu tiên:** `P0` | **Phụ thuộc:** `Prompt 4.3`

**Prompt thực thi (Copy-Paste):**
```markdown
1. Mục tiêu:
   Khóa chặt lỗ hổng teleport/noclip/spam payload trên toàn bộ `GravityHeistRemotes` (`FlipGravity`, `HeistAction`, `SwitchTeam`, `ShopAction`, `MonetizeRequest`, `SetLanguage`, `VoteMap`) và xây dựng harness fuzz-test tự động để chứng minh khả năng phòng vệ.

2. File tác động:
   - `src/server/SecurityGuard.luau`
   - `src/server/HeistRoundService.luau`
   - `src/server/init.server.luau`
   - Tạo mới (tạm hoặc đặt trong `tools/`): `tools/fuzz_remotes_spec.md` hoặc module test chạy trong Studio (chỉ chạy khi `RunService:IsStudio()`)

3. Yêu cầu chi tiết:
   - **Server-side Movement & Teleport Sanity Check:** Theo dõi vị trí hợp lệ gần nhất của mỗi người chơi; phát hiện dịch chuyển bất thường vượt tốc độ tối đa + biên độ lag (`ping tolerance`). **Ngoại lệ bắt buộc:** tạm cấp `graceWindow` (~1.2s) khi vừa Flip trọng lực, bị Bão Trọng Lực, bị bắt vào lồng, được giải cứu hoặc mới đổi map/respawn để không bao giờ phạt nhầm người chơi thật!
   - **Line-of-Sight & Server Distance Check:** Khi xử lý `hack`, `grab`, `rescue`, `capture`, bắn `Raycast` từ `hrp.Position` tới mục tiêu (loại trừ kính mỏng/part non-collide hợp lệ) để chặn hack tương tác xuyên tường.
   - **Kiểm tra payload nghiêm ngặt:** Mọi handler reject ngay `nil`, `NaN`, `inf`, table lồng, string quá dài, enum sai và log đếm vi phạm (tự kick có cảnh báo chỉ khi vi phạm liên tiếp ngưỡng rất cao).
   - **Fuzz-test harness:** Kịch bản spam 50 lần/giây `FlipGravity`, `HeistAction`, `ShopAction` với giá trị rác (`-1`, `math.huge`, `{}`, chuỗi 5000 ký tự, đổi phe liên tục). Xác nhận server không throw error, không cấp trùng xu, không dịch chuyển ra khỏi phòng.

4. Tiêu chí nghiệm thu (Acceptance Criteria):
   - Toàn bộ kịch bản fuzz-test đều bị chặn êm ái, 0 lỗi Console phía server, 0 xu lậu, 0 bypass cooldown.
   - Người chơi hợp lệ ping `200–250ms` flip liên tục và hack bình thường không bao giờ bị kéo lùi sai (false positive = 0).

5. Lệnh xác minh (Verify):
   python tools/build_roblox_artifacts.py; python tools/verify_project.py
```

---

### Prompt 5.2 — Gia Cố DataStore Production & Tối Ưu Hiệu Năng / Mạng
- **Nhãn:** `[MỚI - Bổ sung]`
- **Ưu tiên:** `P0` | **Phụ thuộc:** `Prompt 5.1`

**Prompt thực thi (Copy-Paste):**
```markdown
1. Mục tiêu:
   Nâng cấp `DataProfileService` lên độ bền chuẩn production (chống mất/trùng dữ liệu khi server crash hoặc rejoin nhanh) và tối ưu băng thông/FPS để game chạy mượt 60 FPS trên điện thoại tầm trung.

2. File tác động:
   - `src/server/DataProfileService.luau`
   - `src/server/HeistRoundService.luau` (giảm tải `StateSync` định kỳ)
   - `src/client/EffectsAndAudioController.luau` (VFX pooling / dọn rác)
   - `src/client/HudController.luau` (chỉ redraw UI khi giá trị thực sự đổi)

3. Yêu cầu chi tiết:
   - **DataStore Production:**
     - **Session Locking:** Gắn `sessionLock = { jobId, timestamp }` trong `UpdateAsync`; chờ ngắn/retry nếu người chơi vừa đổi server (tránh dupe Xu & đè dữ liệu). Tự giải phóng lock khi quá hạn an toàn (~5 phút) phòng trường hợp server cũ crash.
     - **Retry Exponential Backoff:** Hàm bọc `pcall` retry tối đa 3 lần (ví dụ 1s → 2s → 4s) cho `GetAsync`/`UpdateAsync`.
     - **Schema Migration (`schemaVersion`):** Chuyển đổi mượt từ `v1` (profile cũ) lên `v2` (có `ownedSkins`, `equippedSkin`, `achievements`, `tutorialCompleted`, `processedReceipts`) mà không mất bất kỳ Xu hay upgrade nào.
     - **Autosave định kỳ** (~90–120s cho profile `dirty`) + **`BindToClose` graceful flush** song song có giới hạn thời gian (`task.wait` cho tới khi tất cả xong hoặc sắp hết 25s).
   - **Tối ưu Mạng & Hiệu năng:**
     - Tách tần suất `StateSync`: gửi ngay khi có sự kiện đổi trạng thái (hack, bắt, đổi pha, mua đồ) và giảm tick định kỳ từ `0.4s` lên `1.0s` (client tự nội suy đồng hồ `phaseTimer`/`flipCooldown` mượt).
     - Kiểm tra memory leak: rà soát toàn bộ `Connect()`, `Instance.new()` trong vòng lặp; xác nhận sau 30 phút/nhiều vòng số instance trong `Workspace`/`SoundService` giữ ổn định.

4. Tiêu chí nghiệm thu (Acceptance Criteria):
   - Profile `v1` giả lập nạp lên tự migrate đầy đủ trường `v2` không mất dữ liệu cũ.
   - Băng thông `StateSync` giảm ít nhất 40% khi không có thao tác đặc biệt.
   - Không còn memory leak khi join/leave nhiều lần và qua nhiều ván.

5. Lệnh xác minh (Verify):
   python tools/build_roblox_artifacts.py; python tools/verify_project.py
```

---

### Prompt 5.3 — Monetization LIVE, Lưu Bền `ProcessReceipt` & Tắt Chế Độ Test Studio
- **Nhãn:** `[Kế thừa & Nâng cấp từ Prompt 5.2 gốc]`
- **Ưu tiên:** `P0` | **Phụ thuộc:** `Prompt 5.2`

**Prompt thực thi (Copy-Paste):**
```markdown
1. Mục tiêu:
   Hoàn tất hệ thống kiếm tiền chuẩn Roblox LIVE: điền 6 Asset ID thật, sửa lỗ hổng `ProcessReceipt` mất lịch sử trong RAM, tắt cờ `DEV_FREE_TEST_IN_STUDIO` và kiểm định chốt chặn LIVE Guard.

2. File tác động:
   - `src/shared/MonetizationConfig.luau`
   - `src/server/MonetizationService.luau`
   - `src/server/DataProfileService.luau` (lưu danh sách `processedReceipts` giới hạn FIFO 50–100 ID gần nhất)

3. Yêu cầu chi tiết:
   - **Sửa lỗi `ProcessReceipt` sống còn:**
     - Trước khi trả `Enum.ProductPurchaseDecision.PurchaseGranted`, phải kiểm tra `PurchaseId` trong `DataProfileService` (bền vững qua DataStore) **AND** thực thi cấp vật phẩm + ghi `processedReceipts[PurchaseId] = true` + lưu bền thành công bằng `UpdateAsync` (bọc `pcall`).
     - Nếu người chơi rời mạng hoặc DataStore lỗi tạm thời, trả `NotProcessedYet` để Roblox tự retry an toàn (0 mất Robux, 0 dupe Xu).
   - **Cấu hình 6 Asset ID thật** trong `src/shared/MonetizationConfig.luau`:
     - 3 GamePasses: `vip_heister`, `double_coins`, `neon_flipgun`
     - 3 DevProducts: `coins_s`, `coins_l`, `trigger_storm`
     *(Nếu người dùng chưa tạo xong ID trên Creator Dashboard, hướng dẫn tạo đúng 6 ID và dừng bước đặt `DEV_FREE_TEST_IN_STUDIO = false` cho tới khi đủ 6 ID > 0).*
   - **Chuyển sang chế độ LIVE:** Khi cả 6 ID đều `> 0`, đặt `DEV_FREE_TEST_IN_STUDIO = false`. Giữ chốt chặn `assetId <= 0` làm lưới an toàn.
   - Kiểm tra test mua giả lập/sandbox trong Studio (đặc biệt test case duplicate `PurchaseId` và case `trigger_storm`).

4. Tiêu chí nghiệm thu (Acceptance Criteria):
   - Gọi lại cùng `PurchaseId` sau khi giả lập server restart không cộng Xu lần 2.
   - Cả 6 `assetId > 0` và `DEV_FREE_TEST_IN_STUDIO == false`.
   - Prompt GamePass/DevProduct hiển thị đúng giá Robux và cộng quyền lợi ngay sau mua.

5. Lệnh xác minh (Verify):
   python tools/build_roblox_artifacts.py; python tools/verify_project.py
```

---

### Pha 6 — Analytics, Kiểm Định Mở Rộng & Phát Hành LIVE

---

### Prompt 6.1 — Tích Hợp `AnalyticsService` & Nâng Cấp `verify_project.py` Chuẩn Phát Hành
- **Nhãn:** `[MỚI - Bổ sung]`
- **Ưu tiên:** `P2` | **Phụ thuộc:** `Prompt 5.3`

**Prompt thực thi (Copy-Paste):**
```markdown
1. Mục tiêu:
   Tích hợp đo lường dữ liệu vận hành (`AnalyticsService`) để theo dõi độ giữ chân & cân bằng sau khi mở server thật, đồng thời nâng cấp `tools/verify_project.py` tự động chặn các lỗi phát hành quan trọng.

2. File tác động:
   - Tạo mới: `src/server/AnalyticsBridge.luau` (bọc `pcall` an toàn trong Studio)
   - Sửa: `src/server/HeistRoundService.luau`, `src/server/DataProfileService.luau`, `src/server/MonetizationService.luau`
   - Sửa: `tools/verify_project.py` (thêm các check release readiness mới)

3. Yêu cầu chi tiết:
   - **Sự kiện `AnalyticsService` cốt lõi:**
     - Onboarding Funnel (3 bước: Join → First Flip → First Hack/Action → Complete Tutorial).
     - Economy Source/Sink (`LogEconomyEvent`: Coin từ Win/Hack/Rescue/Daily/Code/DevProduct vs chi cho Upgrade/Skin).
     - Custom Events: `RoundEnded` (mapId, winnerRole, duration), `MapVoted` (mapId), `StormTriggered`.
   - **Nâng cấp `tools/verify_project.py`:**
     - Kiểm tra sự tồn tại và cú pháp strict của mọi module mới (`MapDefinitions`, `GuardAIService`, `LeaderboardService`, `BadgeAchievementService`, `AnalyticsBridge`, `WaypointController`...).
     - Kiểm tra `MonetizationService.luau` có lưu bền `processedReceipts` / gọi `UpdateAsync`.
     - Thêm cờ tùy chọn `--release` (`python tools/verify_project.py --release`) kiểm tra nghiêm ngặt: cả 6 `assetId > 0`, `DEV_FREE_TEST_IN_STUDIO = false`, không còn TODO nhạy cảm.

4. Tiêu chí nghiệm thu (Acceptance Criteria):
   - Trong Studio không throw lỗi `AnalyticsService`; log debug gọn khi test.
   - `python tools/verify_project.py` pass toàn bộ check mặc định.
   - `python tools/verify_project.py --release` pass sạch (khi đã điền đủ 6 Asset ID thật ở Prompt 5.3).

5. Lệnh xác minh (Verify):
   python tools/build_roblox_artifacts.py; python tools/verify_project.py --release
```

---

### Prompt 6.2 — QA Playtest Matrix, Store Assets & Checklist Publish LIVE
- **Nhãn:** `[MỚI - Bổ sung]`
- **Ưu tiên:** `P0` | **Phụ thuộc:** `Prompt 6.1`

**Prompt thực thi (Copy-Paste):**
```markdown
1. Mục tiêu:
   Thực hiện kiểm thử tổng thể (QA Playtest Matrix) trên mọi kịch bản thực tế, hoàn thiện bộ thông tin phát hành trên Roblox Creator Dashboard và chuẩn bị kịch bản theo dõi/hotfix sau ngày mở cửa.

2. File tác động:
   - Tạo mới: `QA_RELEASE_CHECKLIST.md` (ghi kết quả test thật từng mục, không tick ảo)
   - Cập nhật: `README.md` (hướng dẫn chơi, danh sách tính năng cuối, Giftcodes & thông tin bản phát hành)

3. Yêu cầu chi tiết:
   - **QA Playtest Matrix (bắt buộc chạy thật từng dòng trong Roblox Studio / Private Server):**
     1. **Solo (1P):** Chơi thử cả Thief & Guard (có AI Thief fill), hoàn thành Onboarding 30s.
     2. **2P:** Phân 1v1, kiểm tra bắt thật, giải cứu có 2.5s miễn nhiễm, thoát thân với cáp kéo tượng, điều kiện thắng cả 2 phe.
     3. **Full 5P (1v4):** Kiểm tra áp lực `HACKED_NEEDED`, 3 loại AI Guard, Bão Trọng Lực, Round Summary, Spectate.
     4. **Mobile (`375px` & `392px`):** Kiểm tra toàn bộ nút `>= 44×44px`, joystick trên trần ngược, Shop 4 tab, Settings, đổi ngôn ngữ EN/VI.
     5. **High Ping (giả lập `200–250ms`):** Flip & Hack không bị anti-cheat kéo giật sai.
     6. **Edge Cases:** Carrier rời phòng giữa `ESCAPE`, đổi map 3 vòng liên tiếp, spam remote, rejoin kiểm tra DataStore giữ nguyên Xu/Upgrade/Skin/Thành tựu.
   - **Store Assets & Dashboard Readiness:**
     - Icon `512×512`, 3–5 Thumbnail thể hiện rõ twist **Chạy ngược trên trần + Bão Trọng Lực + Kéo Tượng Vàng**.
     - Tên/Mô tả song ngữ EN/VI rõ ràng, cài đặt `Max Players = 8–12`, `Genre`, độ tuổi/questionnaire tuân thủ Roblox.
     - Kiểm tra quyền (permissions) của toàn bộ Audio, Animation và Badge.
   - **Quy trình Publish LIVE:** Soft-launch server private/bạn bè → theo dõi Error Log / Analytics 24–48h → mở Public → giữ tag backup bản `.rbxlx` ổn định trước mỗi đợt update.

4. Tiêu chí nghiệm thu (Acceptance Criteria):
   - Toàn bộ dòng trong `QA_RELEASE_CHECKLIST.md` đều có trạng thái PASS thực tế hoặc ghi chú hotfix đã xử lý.
   - `verify_project.py --release` pass và bản Publish LIVE mở được từ client thường (PC + điện thoại) không lỗi đỏ Console.

5. Lệnh xác minh (Verify):
   python tools/build_roblox_artifacts.py; python tools/verify_project.py --release
```

---

## Phần 4: Quy Trình Vận Hành & Quản Lý Context Khi Chạy Bộ Prompt

1. **Nguyên tắc 1 Prompt / 1 lượt chạy:** Copy *Hiến pháp Kỹ thuật (Phần 2)* ở đầu phiên, sau đó chỉ gửi **1 Prompt** mỗi lượt (từ `0.1` → `6.2`). Chờ AI chạy xong và xác nhận `verify_project.py` pass rồi mới sang Prompt kế.
2. **Quản lý ngữ cảnh AI/IDE:** Khi phiên chat kéo dài ~15+ lượt hoặc sau khi hoàn tất 1–2 Pha lớn, hãy chạy `/compact` (hoặc mở phiên chat mới kèm lại Hiến pháp Kỹ thuật + mã Prompt đang làm) để tránh giảm chất lượng suy luận.
3. **Quy tắc "3 lần fail thì dừng":** Nếu cùng 1 lỗi sửa 3 lần chưa xong, dừng lại kiểm tra thiết kế/giả định thay vì cố vá chồng.
4. **Sao lưu mốc an toàn:** Trước khi chạy các Prompt thay đổi lớn (`0.2`, `1.1`, `3.1`, `5.2`), nên copy backup nhanh bản `.rbxlx` đang ổn định (hoặc khởi tạo Git repo để commit sau mỗi Prompt pass!).
5. **Thứ tự bắt buộc:** Không nhảy cóc `Prompt 5.3` trước khi hoàn thành `Prompt 5.2` (cần lưu bền `ProcessReceipt` vào DataStore trước khi tắt chế độ test Studio).

---

## Phần 5: Bảng Theo Dõi Tiến Độ (Progress Tracker)

| Mã | Hạng mục | Nguồn | Ưu tiên | Trạng thái | Ghi chú verify |
|---|---|---|---|---|---|
| `0.1` | Kiểm định toolchain & chuẩn hoá `verify_project.py` | Gốc+ | `P0` | `[x]` | Python 3.13.17, Rojo 7.4.4, Selene 0.27.1; verify 10/10 |
| `0.2` | Hợp nhất Map (`MapDefinitions.luau`) & sửa `CaptureCage` | Gốc+ | `P0` | `[x]` | 1 nguồn duy nhất (29 parts), 5 vách lồng `CanCollide=true`, 4 `LaserBarrier` |
| `0.3` | Vá bug logic & dead features MVP (`SwitchTeam`, `Relic`, `silent_boots`) | **Mới** | `P0` | `[x]` | Vá thoát tù/relic/laser barrier/silent_boots/flip SFX/song ngữ 100%; verify 10/10 |
| `1.1` | Đảo trọng lực mượt `VectorForce` + `AlignOrientation` 180° | Gốc+ | `P0` | `[x]` | Bay mượt không teleport, giữ yaw, `GravityController.luau` + `LinearVelocity` trên trần |
| `1.2` | Bắt giam thật, thanh đếm loại, giải cứu 2.5s miễn nhiễm & nút ngữ cảnh | Gốc+ | `P0` | `[x]` | Khóa `WalkSpeed/Jump`, LOS raycast, rescue 50%/press + khiên 2.5s, tách `[E]`/`[R]` |
| `1.3` | Vòng lặp 1v4 chuẩn, phân vai tự động, Spectate & Round Summary | **Mới** | `P0` | `[x]` | `INTERMISSION→INFILTRATE→ESCAPE→ROUND_SUMMARY`, weighted guard, Spectate; verify 10/10 |
| `2.1` | Dây cáp 3D kéo tượng, Súng 3D, sóng Neon & VFX Bão Trọng Lực | Gốc+ | `P1` | `[x]` | `ToolFactory.luau` (5 palettes), `Beam` kéo tượng + `WalkSpeed=14.2`, VFX pool & Lighting Bão |
| `2.2` | 3 loại AI Bảo Vệ + AI Thief Bot Fill chống chết sảnh | Gốc+ | `P1` | `[x]` | `GuardAIService.luau` (`LaserPatrol`, `SoundHunter`+`silent_boots`, `HelipadWarden`, 2 Bot Fill) |
| `2.3` | Level Design Bảo Tàng 1 (stealth/cover) + BGM động & SFX riêng | **Mới** | `P1` | `[x]` | 47 parts (4 cột, 4 dầm trần, 2 tủ kính, 2 catwalk, Trực thăng+rotor quay), SoundGroup BGM/SFX; 10/10 |
| `3.1` | Map 2 (**Ga Tàu Vũ Trụ**) + `MapVoting` | Gốc+ | `P1` | `[x]` | `orbital_station` (trần Y=38, bố cục chữ thập) + remote `VoteMap` & reload map sạch |
| `3.2` | Bảng xếp hạng 3D Top Siêu Trộm & Top Bảo Vệ (`OrderedDataStore`) | Gốc+ | `P2` | `[x]` | `LeaderboardService.luau` (2 bảng `SurfaceGui` 3D, cache 75s, fallback Studio) |
| `3.3` | 3D Waypoints/Billboard tiến độ & Onboarding 30s | **Mới** | `P1` | `[x]` | `WaypointController.luau`, checklist 3 bước (`+100 Xu`, lưu `tutorialCompleted`); 10/10 |
| `4.1` | Tái thiết kế HUD/Shop Mobile `<= 392px`, Settings & 100% EN/VI | Gốc+ | `P1` | `[x]` | `CoreUISafeInsets`, top bar 3 nút >=44px, Settings Modal, Shop 4 tab `AutomaticCanvasSize=Y` |
| `4.2` | 5 Skin Súng, Thành tựu/`BadgeService` & GamePass Perks thật | Gốc+ | `P1` | `[x]` | `BadgeAchievementService.luau` (6 mốc), 5 skin + VIP tag/aura/+15% + `[OWNED]` |
| `4.3` | Cân bằng kinh tế, Daily Login 7 ngày & 3 Daily Quest xoay vòng | **Mới** | `P2` | `[x]` | Audit kinh tế, chuỗi 7 ô (ngày 7 tặng `cyber_cyan`), 3 Quest xoay UTC; verify 10/10 |
| `5.1` | Anti-Exploit (speed/LOS raycast) & Fuzz-test RemoteEvents | Gốc+ | `P0` | `[x]` | `SecurityGuard` (validator, OOB/teleport+grace), LOS hack/grab/rescue, `SecurityFuzzSuite` 7 ca |
| `5.2` | DataStore Production (Session Lock, Retry, Migration) & Tối ưu hiệu năng | **Mới** | `P0` | `[x]` | Session Lock TTL 300s, Retry 1/2/4s, Migration `v1→v2`, Autosave 90s, sync 1.0s + nội suy client |
| `5.3` | Monetization LIVE, lưu bền `ProcessReceipt` & tắt Studio test | Gốc+ *(5.2)* | `P0` | `[~]` | Đã lưu bền `processedReceipts` (FIFO 80) + `isLiveReady()`; chờ user điền 6 ID thật |
| `6.1` | `AnalyticsService` & nâng cấp `verify_project.py --release` | **Mới** | `P2` | `[x]` | `AnalyticsBridge.luau` (Funnel/Economy/Custom) + cổng `--release` đã test thật |
| `6.2` | QA Playtest Matrix, Store Assets & Publish LIVE | **Mới** | `P0` | `[~]` | Đã tạo `QA_RELEASE_CHECKLIST.md` & cập nhật `README.md`; chờ Playtest tay & Publish |
