# Gravity Flip Heist — Đánh giá sản phẩm qua 5 vòng

**22/12/2026 · Mốc code `09dcc59` · Đề xuất thử nghiệm kín, chưa mở public.**

Điểm đáng giữ nhất là quyết định **khi nào rời sàn và hạ xuống ở đâu**. Mỗi map có 2 trạm sàn và 2 trạm trần. Mục tiêu 3/4 buộc đội trộm tiếp cận cả hai tầng và cho phép bỏ một trạm bị canh. Cứu đồng đội và kéo tượng tạo thêm lựa chọn sau khi bị phát hiện. Rủi ro lớn nhất là người chơi vào cùng bạn nhưng phải đứng xem, hoặc bấm bắt người lại dùng mất Bão.

Đánh giá dựa trên thiết kế, code, phép tính từ config và công cụ kiểm tra dự án. Chưa chơi trong Studio, chưa đo FPS, thời gian thực tế, win rate hay retention. Các mốc nghiệm thu dưới đây là đề xuất cho đợt thử nghiệm.

## Vòng 1 · Người mới có được chơi cùng bạn ngay không?

**P0 — Ván đầu bỏ qua chia đội.** Server khởi tạo ở `INFILTRATE`. Người vào khi đã có từ 2 người trong server bị gán Spectate. Bốc vai Guard chỉ chạy khi bắt đầu ván mới. Nếu nhiều người cùng chờ tải data, cả nhóm có thể vào Spectate. Nếu vào lần lượt, người đầu có thể chơi solo trong khi bạn bè đứng xem. Tổng thời lượng theo config có thể sát **211 giây** tới ván kế tiếp nếu hack cuối pha rồi chơi hết Escape, Summary và Intermission.

**Tình huống cần tái hiện trước tiên.** A chơi Guard solo và có 2 bot trộm. B vào, bị xếp xem. Số người kết nối tăng lên 2 khiến AI xóa cả 2 bot. A có thể phải chờ hết giờ dù không còn đối thủ. Xem [khởi tạo và join](src/server/HeistRoundService.luau#L986), [chia vai](src/server/HeistRoundService.luau#L1346) và [điều kiện duy trì bot](src/server/GuardAIService.luau#L442).

**Đề xuất.** Dùng cùng luồng Intermission → chia vai cho ván đầu và các ván sau. Tính bot theo người đang chơi. Giữ bot tới khi có người thay hoặc kết thúc ván. Chốt 5 người cho lần thử 1v4. Checklist đang đề xuất 8–12 người và thuật toán hiện chọn đúng 1 Guard, nên 12 người cùng chơi sẽ thành 1v11.

**Nghiệm thu.** Thử vào đồng thời và lệch 3 giây với 2P, 5P. Sau lượt chờ đầu, tất cả người đã sẵn sàng đều được chơi và có đúng 1 Guard. Thử Guard solo có người vào lúc bot đang mang tượng. Không để ván tiếp diễn khi cả đối thủ lẫn bot đều vắng mặt.

## Vòng 2 · Thao tác có đúng ý người chơi không?

**P1 — Bấm E có thể dùng mất Bão.** [HUD](src/client/HudController.luau#L545) dùng chung hàm cho phím E và nút cảm ứng. Nếu trạng thái gần nhất chưa báo `CAPTURE`, E của Guard gửi `storm`. [Server](src/server/HeistRoundService.luau#L507) tính trạng thái theo khoảng cách và đồng bộ định kỳ mỗi giây, ngoài các lần cập nhật theo sự kiện. Guard vừa áp sát có thể tiêu nhầm kỹ năng hồi 28 giây. Tách E để bắt, R để dùng Bão, mobile có hai nút riêng. Khi hụt, báo lý do ngắn.

**P1 — Bão và bot chưa dạy đúng luật trọng lực.** [Bão](src/server/HeistRoundService.luau#L1105) đảo hướng một lần, vẫn cho flip thủ công. [Hết 10 giây](src/server/HeistRoundService.luau#L1499) chỉ kết thúc hiệu ứng và ghi nhận thành tích, không tự trả hướng cũ. Nên giữ quyền phản ứng bằng Q và viết rõ hiệu ứng trong hướng dẫn. [Bot trộm](src/server/GuardAIService.luau#L600) luôn nhắm Y = 3 khi hack, kể cả trạm trần cao hơn 27,5 hoặc 31,5 studs. Tầm hack của người chỉ 16 studs. Cho bot flip và kiểm tra cùng điều kiện tương tác với người.

**Mobile.** Nút Flip và Action cao 44 px. [Bỏ qua](src/client/HudController.luau#L458) chỉ cao 20 px, đóng Shop và Settings cao 30 px, dưới mục tiêu 40 px trong checklist. Tăng vùng chạm và thay gợi ý phím bằng tên nút khi chơi cảm ứng.

**Nghiệm thu.** Thử 20 lần áp sát rồi bấm E ở ping thường và 200–250 ms. Mục tiêu là 0 lần kích hoạt Bão ngoài ý muốn. Quan sát bot tại trạm thứ ba trên cả hai map. Kiểm tra cảm ứng ở 375×667 và 392×844, cả tiếng Việt lẫn tiếng Anh.

## Vòng 3 · Đoạn nào tạo kịch tính và lý do chơi lại?

**P1 — Đo riêng pha mang tượng.** Pha Escape dài 55 giây, gồm cả tìm đường tới tượng. Lấy khoảng cách từ tâm bệ tới tâm Helipad, trừ bán kính đích 16 rồi chia tốc độ 14,2 studs/giây, ta được khoảng **1,98 giây ở Museum và 2,18 giây ở Station**. Đây là mô hình đường thẳng trống từ tâm bệ, chưa tính vị trí nhặt thực, vật cản, tăng tốc hay truy đuổi. Chưa đủ cơ sở giảm đồng hồ. Xem [tọa độ](src/shared/MapDefinitions.luau#L189) và [điều kiện về đích](src/server/HeistRoundService.luau#L1705).

**Thử nghiệm tiếp theo.** Ghi thời điểm mở rào, nhặt lần đầu, rơi và thoát. Nếu Guard thường chưa kịp phản ứng, thử một tuyến có hai lối trên Station. Lối sàn ngắn đi qua vùng canh. Lối trần vòng xa hơn có chỗ hạ xuống gần đích. Giữ Museum làm mốc so sánh. Đo số lần chặn sau khi nhặt, tỷ lệ từng tuyến và tỷ lệ thoát khi đã cầm tượng.

**P2 — Tách trải nghiệm từng cỡ phòng.** [Bắt hết trộm tự do](src/server/HeistRoundService.luau#L796) kết thúc ngay ván 1v1. Cơ chế giải cứu cần ít nhất 2 trộm. Giữ 1v1 làm đấu nhanh, dùng 3P trở lên để đánh giá cứu đồng đội. Tránh gộp tỷ lệ thắng solo, 1v1 và 1v4.

## Vòng 4 · Nâng cấp có đáng tiền và tiến độ có được giữ lại?

**P1 — Hack Chip chỉ có một mốc giảm số lần bấm khi hack một mình.** Dùng [giá từng cấp](src/shared/GameConfig.luau#L60) và [công thức cộng tiến độ](src/server/HeistRoundService.luau#L1281) cho trạm bắt đầu ở 0%.

| Cấp | Tổng Xu đã chi | Tiến độ mỗi lần bấm | Số lần bấm |
|---|---:|---:|---:|
| 0 | 0 | 34% | 3 |
| 1 | 220 | 42% | 3 |
| 2 | 600 | 50% | 2 |
| 3 | 1.140 | 58% | 2 |
| 4 | 1.840 | 66% | 2 |
| 5 | 2.700 | 74% | 2 |

Các cấp cao vẫn có thể giúp khi đồng đội đã hack một phần. Người mới có 320 Xu, cộng 3 giftcode công khai là 1.250 Xu, đủ mua cấp 3. Nên thử gộp thành 2 cấp hữu ích hoặc chuyển sang giữ nút với thời gian giảm dần. Hiện rõ lợi ích trước khi mua. Đo số lần dùng, tỷ lệ mua tiếp và thời gian hack theo cấp.

**P0 — Mất tiến độ khi profile chỉ đọc.** Khi [không lấy được session lock](src/server/DataProfileService.luau#L307), game có thể đọc profile và vẫn báo mua nâng cấp thành công trong bộ nhớ. [Lệnh lưu](src/server/DataProfileService.luau#L532) sẽ trả về false khi có DataStore nhưng không có lock. Hiển thị trạng thái chưa lưu, tạm khóa chi Xu và nhận thưởng, thử tải lại trước khi cho giao dịch. Kiểm tra bằng profile thử bận lock rồi rejoin.

**P0 trước khi bán Robux — Xác nhận quyền lợi.** Khi khởi tạo DataStore thất bại và `store == nil`, hàm lưu trả về true. [Luồng receipt](src/server/DataProfileService.luau#L583) có thể coi giao dịch đã lưu thành công. Ngoài ra, hai lượt mua Bão trong giờ nghỉ có thể được [xác nhận riêng](src/server/MonetizationService.luau#L59) nhưng cùng đặt [một cờ queuedStorm](src/server/HeistRoundService.luau#L1105). Ván sau chỉ kích hoạt một lần.

**Đề xuất.** Chỉ xác nhận mua sau khi lưu bền quyền lợi. Ưu tiên bán skin và hiệu ứng dây kéo. Tạm ngưng bán Bão khi thử cân bằng vì nó ảnh hưởng toàn phòng. Nếu giữ sản phẩm này, lưu lượt dùng theo từng giao dịch. Thử 2 giao dịch khác nhau trong giờ nghỉ, gửi lại cùng receipt và mô phỏng lỗi lưu. Số quyền lợi phải bằng số giao dịch duy nhất đã xác nhận.

## Vòng 5 · Có đủ bằng chứng để mở public và chọn hướng tiếp theo?

**P1 — Số liệu có thể làm lệch quyết định.** [Lần hack chưa xong](src/server/HeistRoundService.luau#L915) đặt `tutDidHack` trước khi [nhánh hoàn thành](src/server/HeistRoundService.luau#L892) kiểm tra cờ này để gửi `FirstAction`. Người chơi tự hack từ 0% có thể hoàn tất hướng dẫn mà thiếu bước 3. [Sự kiện kết thúc](src/server/HeistRoundService.luau#L703) nằm trong nhánh thưởng người thắng. Một ván 1v4 trộm thắng có thể ghi 4 sự kiện, Guard thắng ghi 1. Đếm thô sẽ làm lệch win rate.

Ghi hành động hợp lệ đầu tiên đúng một lần cho cả hai vai. Ghi một kết quả chung cho mỗi ván, kèm map, số người chơi thực, phe thắng, lý do và thời lượng. Tách thưởng cá nhân. Chạy thử hai ván 1v4 với mỗi phe thắng một lần. Kỳ vọng đúng hai kết quả, tỷ lệ 50/50.

### Kiểm tra đã chạy

| Kiểm tra | Kết quả và giới hạn |
|---|---|
| `python tools/verify_project.py` | Đạt 10/10. Selene đạt, Rojo build thành công, 23 script đồng bộ với hai artifact. Một số mục [chỉ kiểm tra chuỗi trong source](tools/verify_project.py#L132). |
| Luau LSP qua Serena | 129 diagnostics mức Error trong 8/23 file thuộc `src`. Nhiều lỗi lặp cùng nguyên nhân, cần đối chiếu Studio. Đây là kết quả phân tích tĩnh. |
| `python tools/verify_project.py --release` | Dừng ở 6 assetId bằng 0. [Cấu hình](src/shared/MonetizationConfig.luau#L7) cũng đang bật mua thử trong Studio, điều kiện tiếp theo yêu cầu tắt. |
| [Playtest matrix](QA_RELEASE_CHECKLIST.md#L12) | Chưa có kết quả trong đợt này cho solo, 2P, 5P, mobile, ping cao và rejoin. |

Nên xử lý kiểu bảng dùng chung trước. LSP báo 65 lỗi ở [MapDefinitions](src/shared/MapDefinitions.luau#L98), 22 ở [HeistRoundService](src/server/HeistRoundService.luau#L224), 17 ở [HudController](src/client/HudController.luau#L512). Các file còn lại gồm init.server (8), MonetizationService (7), DataProfileService (6), GuardAIService (3), BadgeAchievementService (1). Bổ sung typecheck vào quy trình kiểm tra sau khi thống nhất cấu hình với Studio.

## Thứ tự phát triển đề xuất

1. **Bản chơi kín 5 người.** Sửa vào ván, bot, tách phím và trạng thái lưu. Giữ giao dịch thật tắt. Xác nhận mọi người chơi được ngay ván đầu, không mất tiến độ đã báo lưu và không kích hoạt nhầm Bão.
2. **Bản đo gameplay.** Sửa Analytics, chạy các ca trên hai map và đổi vai. Đo thời gian chờ tới lúc được điều khiển, tỷ lệ hoàn thành hành động đầu, tỷ lệ thoát sau khi cầm tượng, tỷ lệ ở lại ván hai. Xem riêng từng cỡ phòng và thiết bị.
3. **Bản mở rộng.** Dùng kết quả để chọn thử tuyến thoát mới hoặc chỉnh nhiệm vụ. Nếu nhiều người bỏ trước lần flip đầu, ưu tiên hướng dẫn. Nếu họ hoàn thành ván nhưng ít chơi lại, thử biến thể đường thoát trên hai map sẵn có trước khi đầu tư map thứ ba. Chỉ mở bán sau khi kiểm chứng lưu dữ liệu và giao quyền lợi.
