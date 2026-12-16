# Tiến độ Giai đoạn 5 và Giai đoạn 9

Theo `docs/luu_tru/Ke_hoach_sua_loi_2026-12-13.md` mục 8 (GĐ5) và mục 12 (GĐ9). Cập nhật 14/12/2026.

## Giai đoạn 5 – Thông báo lỗi, nhãn, định dạng thống nhất

Nhánh `fix/gd5-thong-bao-nhan-dinh-dang`.

| Mã | Trạng thái | Đã làm | Kiểm chứng |
|---|---|---|---|
| V2-01 | Xong | `backend/errors.py`: `validation_failed` + handler `RequestValidationError` đăng ký trong `backend/main.py`. Mọi 422 tự sinh theo hợp đồng `{detail:{code:"VALIDATION_ERROR", message, details:{errors:[{field, location, label, type, message}]}, suggestions}}`, câu tiếng Việt có nhãn trường (ví dụ "Trần công suất cụm phải lớn hơn 0."), không chép lại dữ liệu gửi lên. `AuthRoute` dùng chung hàm này. Câu `ValueError` tiếng Anh trong validator (admin, host, requests, auth, sessions, benchmark) đổi sang tiếng Việt | `backend/tests/test_error_contract.py` (body, query, JSON hỏng, model validator, gom nhiều lỗi, quét câu tiếng Anh còn sót); `test_auth.py` |
| T1 | Xong | Lỗi trùng giờ: backend trả `conflicting_request_id`; app cuộn tới hộp lỗi (`ErrorBanner`) và có nút "Xem yêu cầu #N đang trùng" | `test/gd5_messages_test.dart` (khổ 360 dp) |
| T2 | Xong | Nút Check-in tắt trước giờ đến, ghi "Check-in từ HH:MM"; danh sách tự làm mới 30 giây; `AppButton` tắt thì mờ và có semantics `enabled` | `gd5_messages_test.dart` |
| T11 | Xong | `PortalField` có `min`/`max`/`minInclusive`/`integer`/`minLength`, tự kiểm khi gõ, nhận dấu phẩy thập phân; áp cho trần cụm, tọa độ tâm cụm, công suất cổng, lý do từ chối/khóa | `gd5_messages_test.dart` (rộng 1.280 và hẹp 600) |
| G12 | Xong | Câu thành công không còn "· N ms", "(job #N)", mã cổng nội bộ: "Đã thêm cổng P1 · Hoạt động", "Đã gửi tối ưu lại lịch cụm", "Đã tối ưu lại lịch cụm (Tối ưu trong mô hình)"; hộp thành công nền xanh lá | `gd5_messages_test.dart`, `portal_flow_test.dart` |
| T4, G11 | Xong | `lib/data/labels.dart`: nhãn trạng thái yêu cầu/trạm/cổng/cụm/phiên/job, gợi ý trạng thái solver, kiểu điều khiển, loại ngày, khung giá, mô hình dự báo, loại xe, nguồn dữ liệu. Áp ở Trang chủ, Kết quả lịch, Chi tiết trạm, Cổng sạc, Cụm, Biểu giá (cả câu kiểm tra phía app lẫn `backend/tariff_book.validate`), Dự báo | `gd5_messages_test.dart`, `station_detail_screen_test.dart`, `admin_tariff_editor_test.dart` |
| G10 | Xong | `vnDec` nhóm hàng nghìn ("2.871,0"); thêm `vnNum` (bỏ số 0 thừa, nhận chuỗi số của backend) và `asNum`; `formatVnd` nhận chuỗi. Áp ở thẻ trạm, cổng, cụm, garage, Lịch đặt, Kết quả lịch, bảng Benchmark, Lịch tại trạm | `gd5_messages_test.dart` |
| T6 | Xong | Hộp thoại/băng dừng sạc dùng "yêu cầu #N", thẻ dùng "Yêu cầu #N · trạm"; thêm `requestRef`/`sessionRef` | `gd5_messages_test.dart` |
| Lỗi chung | Xong | `ApiException.userMessage` không còn "(HTTP xxx)"; `describeError` dùng chung cho đăng nhập, đặt lịch, walk-in, garage, hồ sơ, kết quả lịch, benchmark; `ApiErrorCard` dùng `ErrorBanner` đỏ (không còn chữ xám) | `user_flow_test.dart`, `admin_*_test.dart` |
| V2-23 | Xong | Bỏ "(arrival)", "(departure)", "trạm thật"; pin "18,64 kWh"; form xe có thanh "Mức pin mục tiêu mặc định" gửi `default_soc_target`; lỗi biển số của máy chủ tự xóa khi sửa | `gd5_messages_test.dart` |
| V2-28 (ngôn ngữ) | Xong | Lỗi AI Engine bằng câu Việt ("Bộ lập lịch AI tạm thời không kết nối được"…) ở `ai_contract.py`, `forecast_pipeline.py`, `reoptimize.py`; thông báo NO_SHOW sau giờ rời không còn ghi "lịch đã được nhả"; trang 404 tiếng Việt (`lib/screens/not_found_screen.dart`) thay GoException | `test_session_lifecycle.py`, `gd5_messages_test.dart` |

Test: `flutter analyze` sạch; `flutter test` 276/276; backend `scripts/test.sh backend backend/tests` 422/422 (sau khi sửa 2 test cũ của GĐ8 và biểu giá đọc dạng lỗi cũ).

## Giai đoạn 9 – Giao diện nhẹ và trợ năng

Nhánh `fix/gd9-giao-dien-tro-nang`, tạo lại ngày 14/12 từ `gd9_dang_lam.patch` (commit e762e21 của phiên GĐ5+9) rồi rebase lên `develop` @ 01ba572 (sau GĐ2 #89, GĐ6 #95). Patch đã áp nên xóa khỏi `docs/tien_do/`.

| Mã | Trạng thái | Việc đã làm | Test (`test/gd9_ui_test.dart` trừ khi ghi khác) |
|---|---|---|---|
| T3 | Xong | Đã đăng nhập thì `/` vào thẳng Trang chủ; đã xem giới thiệu thì `/` mở Đăng nhập; lần đầu vẫn xem giới thiệu và lưu cờ khi tới Đăng nhập (`lib/router.dart`) | 3 test nhóm "T3" |
| T5 | Xong | Back ở "Sạc không đặt trước" về chi tiết trạm đang mở; nút tròn (`CircleIconButton`) có nút semantics riêng – trước đó nút Quay lại gộp với tiêu đề thành một nút "Quay lại \| Sạc không đặt trước" rộng 328 px | "T5" chạm qua semantics rồi kiểm route `/station/10` |
| T7 | Xong | Thông báo chưa đọc: nền Sky 100, viền Sky 200, chấm xanh có nhãn "Chưa đọc", tiêu đề đậm | "T7" |
| G1 | Xong | Chip bộ lọc và "Xem thêm" cùng một hàng ở 360 dp | "G1" (360 dp) |
| G3 | Xong | Ô giờ tách giờ/ngày, không cắt "21:…"; ô Đổi trạm hiện tên trạm thay vì "#11" | "G3" (360 dp) |
| G4 | Xong | Vòng tròn trang trí không đè nút "Bỏ qua" | "G4" (360 dp) |
| G5 + G7 | Xong | Nút Xóa xe là nút chữ cùng cỡ "Sửa"; bỏ danh mục mẫu xe hiện sẵn (chỉ chọn mẫu trong hộp thoại Thêm xe); hàng Quản lý xe, Thông báo có mũi tên | "G5 + G7" |
| G6 | Xong | Trên ứng dụng ghi "Phiên đăng nhập được giữ khi mở lại ứng dụng."; câu "khôi phục khi tải lại trang" chỉ còn trên web | "G6" |
| G8 | Xong | Sidebar 260 dp cuộn riêng, nhãn không bị cắt, tên người dùng một dòng, đổi trang giữ vị trí cuộn | "G8" ×2 (1280 × 520): tới được mục cuối; đổi trang giữ offset 219 (bỏ phần ghi nhớ thì đỏ: 0 thay vì 219) |
| G9 | Xong | Thẻ trạm cùng độ rộng ở Trạm của tôi | "G9" ở 1280 và 600 dp |
| G13 | Xong | `WideTable`: bảng nhiều cột cuộn ngang kèm gợi ý "Kéo ngang để xem đủ các cột →" ở khổ hẹp (Giám sát solver, Benchmark) | "G13": có gợi ý ở 600 dp, không có ở 1920 dp |
| V2-24 | Xong | Ô nhập có nhãn trong cây semantics, Tab chuyển ô ở Đăng nhập; hộp thoại "Đăng ký xe mới" có tiêu đề và ô có nhãn | 2 test nhóm "V2-24" (tìm trong cây semantics thật) |
| V2-28 (còn lại) | Xong | `backend/port_order.py`: cổng sắp theo số (P1, P2, …, P10) ở kiểm tra đặt lịch, chi tiết trạm, trạm của chủ trạm và lịch slot tại trạm; SnackBar nổi, không che nút hành động cuối trang | `backend/tests/test_port_order.py` (3 test, test lịch slot đỏ khi bỏ sửa: `['P10', 'P2']`); "V2-28" |
| V2-27 | Xong | Nền đục cho mọi hộp thoại, bottom sheet, chọn ngày/giờ (`lib/theme.dart`) | "V2-27" |

Kiểm chứng (14/12/2026):
- `flutter test`: 316 passed (gồm 19 test GĐ9); `flutter analyze`: sạch.
- `scripts/test.sh all` trên nhánh này: xem mô tả PR.
- Chưa kiểm bằng mắt trên web/Android với tài khoản demo (mật khẩu demo không được đọc trong phiên này); các lỗi hiển thị được kiểm bằng widget test đo đúng thuộc tính bố cục ở khổ ghi trong bảng.
