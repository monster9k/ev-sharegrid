# Tiến độ Giai đoạn 7 – Hiệu năng

Theo `docs/luu_tru/Ke_hoach_sua_loi_2026-12-13.md` mục 10 (GĐ7, Q8 = A) và phân công `docs/Phan_cong_10k_2026-12-14.md` (C2–C6, C9). Cập nhật 14/12/2026.

Nhánh `fix/gd7-hieu-nang-csdl`, rebase lên `develop` @ 48a88f2 (sau GĐ4 #99, GĐ9 #101, T15 #100).

## Phần 1 (PR GĐ7-A): chỉ mục, SSE, web, nhiều tiến trình, khóa

| Mã | Trạng thái | Việc đã làm | Kiểm chứng |
|---|---|---|---|
| V2-39, V2-40 | Xong | Migration `390_lookup_indexes.sql` + `schema_19_tables.sql`: `idx_vehicle_user_active` (xe còn dùng của một người) và `idx_app_user_email_lower` (đăng nhập/đăng ký so email không phân biệt hoa thường) | `backend/tests/test_lookup_indexes.py`: EXPLAIN có tên chỉ mục; đỏ khi bỏ chỉ mục |
| V2-52 | Xong | `backend/notification_stream.py`: nhịp ping 15 s không truy vấn DB; luồng chỉ đọc khi được LISTEN/NOTIFY đánh thức; các luồng thức cùng lúc gom trong 50 ms thành một truy vấn `unnest … CROSS JOIN LATERAL` | `test_notification_stream.py`: 3 nhịp ping không thêm truy vấn; 5 người nhận chung ≤ 2 truy vấn |
| V2-57 | Xong (bản này thay cho việc B5 trong phân công) | `web/index.html` có splash (logo, tên, thanh chạy, tôn trọng giảm chuyển động); `web/flutter_bootstrap.js` đặt `canvasKitBaseUrl = canvaskit/` và gỡ splash sau `runApp`; CSP bỏ `www.gstatic.com`; Nginx gzip thêm phông. Phát hiện khi đo: khung hình đầu dùng họ phông chưa nạp nên engine tải Noto Sans từ `fonts.gstatic.com` (mốc 936 ms); `main()` nay nạp sẵn các độ đậm Plus Jakarta Sans / Bricolage Grotesque đóng gói trước `runApp`. Dòng kiểm tra trang quản trị dùng icon Material có nhãn thay ký tự ✓/✗ không có trong phông | `test/web_bootstrap_test.dart`, `test_deploy_hardening.py`. Bản build release mở trong trình duyệt: màn giới thiệu và Đăng nhập 0 request ra ngoài, `canvaskit.wasm` từ `/canvaskit/chromium/`, splash đã gỡ |
| V2-50 | Xong | `backend/serve.py` (CMD mới của image): số tiến trình = `WEB_CONCURRENCY` (compose: `BACKEND_PROCESSES`), không đặt thì bằng số nhân dùng được, tối đa 8. `DB_POOL_TOTAL` (mặc định 64) chia đều: mỗi tiến trình `max(2, tổng / số tiến trình)` kết nối. Postgres `max_connections` 200 (`POSTGRES_MAX_CONNECTIONS`). Bộ đếm thử đăng nhập chia hạn mức theo số tiến trình, tổng vẫn ≤ 20 lần/tài khoản/IP/phút | `backend/tests/test_serve.py` (khởi chạy thật 3 tiến trình, đếm tiến trình con; phép chia pool; hạn mức đăng nhập đỏ khi bỏ phép chia). Container thật `WEB_CONCURRENCY=4`: log "4 tiến trình, pool DB 16", 4 tiến trình con, 400/400 request `GET /stations` trả 200, mỗi tiến trình giữ 1 kết nối sau đợt gửi, RAM 336 MiB |
| V2-53 | Xong | Lượt ghi lịch khóa trước `charging_request` (FOR NO KEY UPDATE, theo `request_id`) rồi mới đụng `schedule`, cùng thứ tự với hủy request; `fail_requests_at_station` cũng khóa theo `request_id` trước. Gặp 40P01/40001: route hủy và bước ghi lịch thử lại tối đa 3 lần, ghi cảnh báo kèm nguyên nhân; hết lượt trả 503 `DATABASE_BUSY` + `Retry-After: 1` | `backend/tests/test_lock_order.py`: dựng đúng cảnh hủy trong lúc ghi lịch trên Postgres thật (gỡ bản sửa → deadlock thật, 18 s); thử lại ở route và ở worker; 503 khi hết lượt không đổi dữ liệu. Mỗi test đỏ khi gỡ phần sửa tương ứng |

Test toàn bộ trên nhánh (adb013b): backend 496 passed, AI 496 passed, Flutter 323 passed. `develop` @ 48a88f2 trước nhánh này: backend 474, AI 496, Flutter 319.

## Phần chịu tải 10k – bỏ khỏi phạm vi

Theo quyết định người dùng 14/12/2026: bỏ phần chịu tải 10.000 người dùng khỏi kế hoạch, giữ cả 5 bản sửa ở trên (đã merge, PR #102). Các mã sau **không làm**: V2-49 (503 + `Retry-After` khi hàng đợi đầy), V2-13 (kiểm khả thi chạy nền), V2-51 (phân trang `GET /stations`), V2-56 (một `NotificationFeed` dùng chung), V2-55 (bản đồ nhẹ, tìm không dấu), và việc đo lại E2/E3/E2-02/SOAK. Chưa có số đo nào cho 10.000 người dùng đồng thời; con số 10.000 chỉ là yêu cầu thiết kế chưa kiểm chứng.
