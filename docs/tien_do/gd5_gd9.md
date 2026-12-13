# Tiến độ Giai đoạn 5 và Giai đoạn 9

Theo `docs/Ke_hoach_sua_loi_2026-12-13.md` mục 8 (GĐ5) và mục 12 (GĐ9). Cập nhật 14/12/2026.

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

Chưa bắt đầu.
