# Báo cáo kiểm thử toàn diện – 14/12/2026

Phạm vi: code `develop` sau GĐ10 (`aa5fdb9`, cây trùng `main` `44886ed`). Báo cáo gồm: test tự động, benchmark trước/sau, đo lặp 5 lần để chọn đường mặc định, và kiểm thử UI bằng `flutter run` cho 3 vai trò USER/HOST/ADMIN trên stack Docker dựng lại từ code mới (volume DB cũ). Kiểm thử UI chạy hai vòng: bản web (trình duyệt, khung mobile và desktop) và bản Android (máy ảo Android 15, API 35).

Mọi số liệu dưới đây đều đo thật trên máy phát triển (Intel i5‑13420H, Docker Desktop). Benchmark là **dữ liệu mô phỏng** (seed 42), không phải số vận hành thật. Phần chịu tải 10.000 người dùng đã bỏ khỏi phạm vi nên **chưa có số đo nào chứng minh đạt 10k**.

## 1. Tóm tắt

| Hạng mục | Kết quả |
|---|---|
| Test backend | 501 passed |
| Test AI Engine | 496 passed |
| Test Flutter | 323 passed |
| 9 case kiểm chứng | 9/9 passed; chạy lặp 5 lần trên nhánh sửa đều xanh |
| Ca tính tay trang 20 (§16.5) | 5.500 đ, shortfall 0, đỉnh 3 kW, lặp 3 lần cho lịch giống nhau |
| Vi phạm trần (benchmark) | 0 với mọi thuật toán trừ ASAP (mốc đối chiếu, 419) |
| Đường mặc định | Giữ **MASTER_LP** (đo lặp 5 lần, xem §3) |
| Kiểm thử UI 3 vai trò (web) | Mọi luồng chính chạy được end‑to‑end (§5.1–5.3) |
| Kiểm thử UI 3 vai trò (Android) | Mọi luồng chính chạy được end‑to‑end, kể cả check‑in và dừng sạc; không có exception hay lỗi tràn layout trong log (§5.4) |
| Phát hiện | 1 lớn (dữ liệu mẫu xe), 4 vừa, 19 nhỏ (§6) |
| CI | PR #106 đỏ 1 lần do test chập chờn `test_new_joins_old`; đã sửa test ở PR #107 (đã merge) |

## 2. Test tự động

- Toàn bộ suite trên `develop`: backend 501, AI 496, Flutter 323. Không có test bị bỏ qua.
- CI của PR #106 (chỉ đổi tài liệu) đỏ ở `backend/tests/test_verification_cases.py::test_new_joins_old` (`assert {1} == {2}`).
  - Nguyên nhân: test giả định request cũ luôn sang version mới. Nhưng `backend/ai_contract.py` cố ý giữ nguyên dòng lịch và version cho request có lịch công suất y hệt lần trước (đã có test riêng `test_unchanged_schedule_keeps_its_rows_version_and_sends_no_notice`). Khi solver trả lại đúng lịch cũ, test đỏ.
  - Sửa (PR #107, chỉ đổi test): request mới phải ở `input_version`; request cũ ở `input_version` (dòng cũ còn, inactive) hoặc giữ `old_version` (không có dòng inactive). Sau sửa: 9 case chạy 5 lần đều xanh, backend 501 passed.

## 3. Benchmark

### 3.1 Trước/sau (22 kịch bản thực nghiệm, giá TOU, tổng shortfall kWh)

| Thuật toán | Trước (`98b307d`) | Sau (`0ffd392`) |
|---|---:|---:|
| MASTER_LP | 23.213,6 | 20.809,4 |
| LP_MPC | 31.197,1 | 20.108,2 |
| MILP_MPC | 35.081,5 | 34.547,7 |

Các baseline (FCFS, EDF, EQUAL_SHARE, LLF, ASAP) không đổi. File: `docs/benchmark/benchmark_final.json`.

### 3.2 Đo lặp 5 lần MASTER_LP và LP_MPC (`44886ed`, TOU)

| | MASTER_LP | LP_MPC |
|---|---|---|
| Shortfall (kWh), TB ± độ lệch | 19.834,8 ± 92,3 | 19.879,5 ± 25,7 |
| Giá điện bình quân (đ/kWh) | 2.821 | 2.873 |
| Tổng thời gian giải (s) | 143,8 | 238,0 |
| Cụm chậm nhất (s) | 7,9 | 9,2 |
| Số cụm FALLBACK | 2–3 | 5–6 |
| Vi phạm trần | 0 | 0 |

- MASTER_LP có shortfall thấp hơn ở 3/5 lần chạy. Theo từng cụm, MASTER_LP thấp hơn ở 13 cụm, LP_MPC ở 11, hòa 10.
- **Kết luận: giữ MASTER_LP làm đường mặc định, không đổi code.** Chênh lệch shortfall nằm trong độ dao động, còn MASTER_LP nhanh hơn khoảng 40% và ít FALLBACK hơn.
- Ý tưởng chưa làm: nếu với mỗi cụm chọn nghiệm tốt hơn trong hai thuật toán, tổng shortfall còn 17.949,5 kWh (−9,5%). Đổi lại phải giải 2 lần.
- Trong lần chạy đủ 8 thuật toán, MASTER_LP ra 20.809 kWh, kém hơn các lần đo riêng. Giả thuyết là tiến trình MILP_MPC chạy trước còn chiếm CPU; chưa kiểm chứng.

File: `docs/benchmark/lap_44886ed/lap1..5.json`.

## 4. Môi trường chạy UI

- Stack Docker dựng lại từ code `develop` bằng `docker compose up -d --build --wait`.
  - `catalog-seed` báo đã áp 7 migration: 360, 370, 371, 380, 381, 390, 400.
  - DB có 111 trạm; không còn 6 trạm khác tỉnh đã xóa (#81, #103–#107); trần trạm không mô phỏng tối đa 1.000 kW.
  - Backend chạy 8 tiến trình, pool DB 8 kết nối/tiến trình.
- `scripts/demo.ps1` bị Execution Policy của PowerShell chặn (script chưa ký). Không vượt chính sách; chạy compose trực tiếp. Hệ quả: `CODE_VERSION` không được đặt, nên Benchmark Lab ghi `code_version = unknown`.
- `flutter run -d chrome` báo không có thiết bị `chrome`. Dùng `flutter run -d web-server --web-port 7357 --no-web-resources-cdn --dart-define=API_BASE_URL=http://localhost:8000` rồi mở bằng trình duyệt tích hợp (khung mobile 375×812 và desktop 1280×800).
- Android: `flutter run -d emulator-5554` (máy ảo `sdk gphone64 x86 64`, Android 15 API 35, 1080×2400). App gọi backend qua `http://10.0.2.2:8000` (mặc định cho Android trong `lib/data/api.dart`). Thao tác bằng `adb shell input`, chụp bằng `adb exec-out screencap`. Trước khi test đã xóa dữ liệu app (`pm clear`) để chạy lại luồng người dùng lần đầu.
- Tài khoản thử tạm: `qa-user`, `qa-host`, `qa-admin` (@sharegrid.test), tạo riêng cho từng vòng. Toàn bộ dữ liệu QA của cả hai vòng **đã xóa sau khi test**, gồm:
  - vòng web: 3 tài khoản, xe, 2 request, trạm #912 và cổng, 8 run/job, 8 outbox event, 1 thông báo, 1 benchmark, 1 dự báo;
  - vòng Android: 3 tài khoản, xe, request #22301 và phiên sạc, trạm #913 và cổng, 6 run/job, 6 outbox event, 1 thông báo.
- Riêng **audit log được giữ nguyên** (8 dòng của các tài khoản QA).

## 5. Kết quả kiểm thử UI theo luồng

### 5.1 USER

| Luồng | Kết quả | Ghi chú |
|---|---|---|
| Onboarding 3 trang | Đạt | Xem N7–N9 |
| Đăng ký email | Đạt | Sau đăng ký bị buộc vào Garage, đúng thiết kế |
| Thêm xe (chọn hãng/mẫu, biển số) | Đạt | Biển số chuẩn hóa `43A-123.45`, chặn trùng. Thông số xe sai do lỗi dữ liệu L1 |
| Bản đồ, lọc, xem nhanh | Đạt | 35 trạm, tile OSM, giá khung hiện tại 2.700 đ |
| Chi tiết trạm | Đạt | Xem V2 |
| Đặt lịch nhanh | Đạt | Công thức (80−30)% × pin ÷ 0,90; danh sách kiểm tra 3 điều kiện |
| Kết quả lịch | Đạt | FEASIBLE · MASTER_LP · version · cổng · Gantt 15 phút · shortfall · chi phí · giải thích. 27.960 đ = 10,356 kWh × 2.700 |
| Xác nhận lịch | Đạt | Cam kết 10,36 kWh |
| Báo đến trễ 15 phút | Đạt | Giờ đến mới 15:00, version mới, cổng P1 15:00–15:30 |
| Chặn trùng giờ cùng xe | Đạt | "Xe này đã có yêu cầu sạc trùng khung giờ", có link tới request đang trùng |
| Hủy request | Đạt | Hộp thoại 3 lựa chọn (Giữ lịch / Chỉ hủy / Hủy & đặt lại); request chuyển "Đã hủy"; cụm được tối ưu lại |
| Đặt lại ở trạm mới duyệt | Đạt | Request #22300 FEASIBLE, P1 15:00–15:30 |
| Thông báo khi lịch đổi do người khác | Đạt | Badge chuông; thẻ "Phiên bản 36 → 37" có trước/sau, lý do, điện thiếu 0 → 10,36 kWh; SSE "Cập nhật trực tiếp" |
| Thông báo khi tự đổi lịch | Không gửi, đúng thiết kế | `ai_contract.py` bỏ qua request vừa gây ra thay đổi |
| Lịch có shortfall 100% | Đạt | Giải thích: "không có cổng hoạt động tương thích tại trạm". Xem V3 |
| Hồ sơ, đăng xuất | Đạt | |
| Check‑in / dừng sạc | Chưa test trên web | Giờ đến 15:00 chưa tới khi test. Đã test trên Android (§5.4) |

### 5.2 HOST

| Luồng | Kết quả | Ghi chú |
|---|---|---|
| Đăng nhập cổng chủ trạm | Đạt | |
| Đăng ký trạm (chọn vị trí trên bản đồ) | Đạt | Trạng thái "Chờ duyệt"; trường gắn nhãn "Chủ trạm khai" |
| Thêm cổng P1 | Đạt | Xem V1 |
| Trạm sau khi được duyệt | Đạt | Nhãn chuyển "Xác nhận", "Đã duyệt" |
| Đưa cổng vào bảo trì | Đạt | Run PORT_FAULT; lịch tương lai bị gỡ; request nhận shortfall và thông báo |
| Lịch sạc tại trạm | Đạt | Trạng thái rỗng rõ ràng sau khi cổng bảo trì |
| Báo cáo tháng | Đạt | 7 thẻ KPI, nút tải CSV, chú thích mốc "so với Sạc ngay" |

### 5.3 ADMIN

| Luồng | Kết quả | Ghi chú |
|---|---|---|
| Cụm điều phối | Đạt | 4 cụm (500/350/800/1.000 kW), nhãn "Cấu hình" |
| Duyệt trạm | Đạt | Cảnh báo trần 0 kW và thiếu cổng cho trạm OSM; hộp thoại xác nhận; sau duyệt trạm hiện ngay trên bản đồ USER và cụm được tối ưu lại. Xem N10 |
| Biểu giá điện | Đạt (chỉ xem) | Bộ MON_SAT khớp D‑02 (1.620/2.700/4.212/2.700). Không lưu thay đổi |
| Giám sát solver & hàng đợi | Đạt | Độ sâu hàng đợi, job theo cụm, solve_ms TB |
| Benchmark Lab | Đạt | Ca trang 20: MILP_MPC OPTIMAL 5.500 đ; MASTER_LP FEASIBLE 5.500 đ; LLF FEASIBLE 6.500 đ; nhãn "Mô phỏng"; có ghi audit |
| Dự báo nhu cầu | Đạt | Không có lịch sử thì báo rõ và gợi ý bật mô phỏng. Bật mô phỏng thì Hourly Mean, MAE 1,97, RMSE 5,58 lượt/giờ, gắn nhãn Mô phỏng |
| Audit log | Đạt | Đủ các thao tác đăng ký trạm, thêm cổng, duyệt trạm, chạy benchmark, kèm giá trị cũ → mới |

### 5.4 Android (máy ảo, Android 15)

Lúc test là 17:38–17:53, nằm trong khung cao điểm, nên các giá hiển thị là 4.212 đ/kWh. Đúng với biểu giá D‑02.

| Vai trò | Luồng | Kết quả | Ghi chú |
|---|---|---|---|
| USER | Mở app lần đầu, onboarding 3 trang | Đạt | Màn khởi động (splash) vẫn là logo Flutter mặc định (N19). N7–N9 tái hiện y như web |
| USER | Đăng ký email | Đạt | Vào thẳng Garage bắt buộc |
| USER | Thêm xe | Đạt | BYD Dolphin (VN 2026): 50,25 kWh / 60 kW. Xe đầu tiên tự thành "Mặc định" dù công tắc để tắt. Danh sách mẫu xe cho thấy rõ L1 |
| USER | Bản đồ OSM, danh sách trạm | Đạt | 35 trạm; giá hiện tại 4.212 đ (cao điểm). Chip "Mọi khoảng…" bị cắt (N1) |
| USER | Chi tiết trạm, "Chỉ đường" | Đạt | Mở đúng Google Maps (không đăng nhập Maps). V2 tái hiện |
| USER | Đặt chi tiết: chọn ngày/giờ bằng bộ chọn Android | Đạt | Chọn "Ngày mai 07:00", năng lượng 27,92 kWh = 50% × 50,25 ÷ 0,90 |
| USER | Kiểm tra độ dài phiên | Đạt | Báo "tối đa 360 phút; yêu cầu dài 795 phút" và gợi ý khung 17:45–23:45 |
| USER | Kết quả lịch | Đạt | FEASIBLE · MASTER_LP · v30 · P1 22:30–23:00 · 55,8 kW · 75.375 đ (= 27,92 × 2.700). Tiết kiệm 42.210 đ so với sạc ngay (117.585 đ = 27,92 × 4.212): solver dời sạc qua khung cao điểm |
| USER | Xác nhận lịch | Đạt | Cam kết 27,92 kWh trước 23:45 |
| USER | Check‑in | Đạt (có lỗi phụ) | Trước 17:45 nút khóa đúng. Sau 17:45 nút **không tự mở**, phải rời tab rồi quay lại (N16). Check‑in tạo phiên #20538, trạng thái "Đang sạc", nhãn Mô phỏng, lịch giữ nguyên v30. Xem V4 |
| USER | Dừng sạc | Đạt | Hộp thoại cảnh báo không hoàn tác; phiên kết thúc, báo "đã nạp 0,0 kWh (Mô phỏng)". Request hiện "Hoàn tất" màu xanh (N17) |
| USER | Thông báo, đánh dấu đã đọc | Đạt | "Phiên sạc đã kết thúc… còn thiếu 27,92 kWh"; SSE "Cập nhật trực tiếp" |
| USER | Tắt hẳn app rồi mở lại | Đạt | Phiên đăng nhập được giữ |
| HOST | Đăng nhập, menu ☰ | Đạt | Bố cục điện thoại dùng menu kéo ra thay cho thanh bên |
| HOST | Đăng ký trạm (chọn vị trí trên bản đồ) | Đạt | Trạm #913 "Chờ duyệt", nhãn "Chủ trạm khai" |
| HOST | Thêm cổng P1 | Đạt | V1 tái hiện (nhãn "Xác nhận") |
| HOST | Báo cáo tháng, Tải CSV | Đạt (có giới hạn) | Thẻ xếp một cột. "Tải CSV" không lưu được tệp, chỉ chép vào clipboard và có báo cho người dùng (N18) |
| ADMIN | Đăng nhập, Cụm điều phối | Đạt | |
| ADMIN | Duyệt trạm #913 | Đạt | Phải vuốt khoảng 40 lần mới tới cuối danh sách (N10 nặng hơn trên điện thoại). Sau duyệt cụm được tối ưu lại |
| ADMIN | Biểu giá, Giám sát solver, Benchmark Lab, Audit log | Đạt | Bảng rộng có gợi ý "Kéo ngang để xem đủ các cột". Audit ghi đủ đăng ký trạm, thêm cổng, duyệt |
| ADMIN → USER | "Mở app người dùng", tìm "QA" | Đạt | Trạm #913 vừa duyệt hiện trên bản đồ USER với giá 4.212 đ |

Log `flutter run` và `logcat` của Flutter không có exception, lỗi tràn layout (overflow) hay lỗi mạng trong suốt phiên test.

## 6. Danh sách phát hiện

### Lớn

- **L1 – `vehicle_model` trên volume cũ sai tên/thông số.**
  - `scripts/import_catalog.py` (khoảng dòng 610–625) upsert `vehicle_model` với `ON CONFLICT (model_id) DO UPDATE` nhưng chỉ cập nhật `battery_kwh`, `max_kw`, `connector_type`. Các cột `brand`, `model_name`, `vehicle_type`, `source_*`, `max_ac_kw`, `max_dc_kw`, `standard_charger_kw`, `data_note` không được cập nhật.
  - Trên DB lâu năm, các mẫu xe bị lệch so với `data/vehicle_model_cleaned.csv`. Ví dụ: model 1 tên "VF 5 Plus" nhưng pin 18,6 kWh / 24 kW (thông số VF 3); model 4 "Feliz S" là MOTORBIKE mà đầu nối CCS2 59,6 kWh.
  - Hệ quả: ước tính kWh và chi phí khi đặt lịch sai với xe thuộc các model này. DB mới thì đúng.
  - Trên Android, danh sách chọn mẫu xe hiện cả "VinFast Feliz S (CCS2)" (xe máy mà ghi đầu nối CCS2), và "VinFast VF e34 (CCS2)" xuất hiện hai lần. Người dùng thấy ngay lỗi này.
  - Hướng sửa: upsert đủ cột và kiểm tra lại các xe đang dùng model 1–6. Việc này đổi tên/loại xe đang hiển thị trên volume hiện có nên **cần anh/chị đồng ý trước**.

### Vừa

- **V1 – Cổng do chủ trạm khai hiện nhãn "Xác nhận" khi trạm chưa duyệt.** `port.source_type = REAL`, nhưng `lib/widgets/source_badge.dart` chỉ đổi sang "Chủ trạm khai" cho trường của trạm, không áp cho cổng.
- **V2 – Chi tiết trạm (USER) hiện "Công suất trạm 1.000,0 kW" không có nhãn "Giả định".** Trần 1.000 kW là giá trị đặt theo GĐ10, không phải số đo.
- **V3 – Lịch 0 slot (shortfall 100%) có ba điểm gây hiểu nhầm:**
  - mất chip version, vì `_version` chỉ lấy từ slot và backend không trả `version` cấp trên;
  - chip trạng thái vẫn "Đã xếp lịch";
  - nút "Xác nhận lịch" vẫn bấm được.
- **V4 – Check‑in đúng giờ vẫn bị tính là đến trễ.**
  - `backend/routes/request_actions.py` (dòng 216) dùng `is_late = checked_at > arrival_time`, không có khoảng ân hạn. App lại khóa nút trước giờ đến, nên gần như mọi lần check‑in đều sinh run `LATE_CHECKIN`. Trên Android, check‑in trễ vài giây sau 17:45 cũng ra như vậy.
  - Hệ quả: cụm bị tối ưu lại không cần thiết. Nếu lịch người khác thay đổi, họ nhận lý do "có xe báo đến trễ".
  - Hướng sửa: so với `arrival_time` cộng một khoảng ân hạn (ví dụ hết slot 15 phút đầu), hoặc so theo slot.

### Nhỏ (UI/nội dung)

- N1. Hàng chip lọc trên bản đồ bị cắt chữ ("Mọi kh…").
- N2. Nút "Sạc ngay" ở chi tiết trạm bị cắt chữ (mobile).
- N3. Nhãn "Đáp ứng nhu c…" ở kết quả lịch bị cắt (mobile).
- N4. "Chỉnh sửa hồ…" bị cắt (mobile); vai trò hiện mã thô "USER".
- N5. Thời gian giải hiện "0,0 giây" khi `solve_ms` là 20–75 ms; nên hiện theo ms.
- N6. Ô "Kiểm tra trước khi gửi" liệt kê đủ 30 cổng, quá dài.
- N7. Onboarding trang 2 có hình tròn đỏ trang trí lạc chỗ.
- N8. Câu onboarding "xe vẫn đủ pin trước giờ lấy" hứa quá mức, vì shortfall vẫn có thể xảy ra.
- N9. Nút "Bắt đầu" dẫn vào tab Đăng nhập thay vì Đăng ký.
- N10. Danh sách "Chờ duyệt" dài (khoảng 100 trạm OSM) sắp theo id; trạm mới đăng ký nằm cuối, phải cuộn rất xa. Nên sắp trạm mới lên đầu hoặc có ô tìm.
- N11. Ô "Nhập lại mật khẩu" thiếu icon khóa/mắt.
- N12. Hộp thoại thêm xe dùng font/kiểu Material mặc định; công tắc "Đặt làm xe mặc định" để tắt cho xe đầu tiên, dù xe vẫn tự thành mặc định (Android).
- N13. Hộp thoại báo đến trễ không có nút hủy.
- N14. Tìm trạm không dấu ("QA Tram") không ra kết quả. Đây là V2‑55, đã bỏ khỏi phạm vi.
- N15. Benchmark Lab ghi `code_version = unknown` khi stack không chạy qua `demo.ps1`.
- N16. Nút Check‑in không tự mở khi tới giờ đến. `tooEarly` chỉ tính lúc dựng màn (`lib/screens/user/sessions_screen.dart:373`), kéo xuống làm mới cũng không giúp; phải rời tab rồi quay lại.
- N17. Request dừng sạc khi mới nạp 0 kWh vẫn hiện nhãn xanh "Hoàn tất". Nên phân biệt "Dừng sớm" hoặc hiện phần còn thiếu.
- N18. Trên Android, "Tải CSV" ở báo cáo tháng chỉ chép nội dung vào clipboard. Nên mở share sheet hoặc lưu vào thư mục Tải xuống.
- N19. Màn khởi động Android (splash) vẫn là logo Flutter mặc định, chưa có nhận diện EV ShareGrid.

### Ghi nhận khác

- Dữ liệu cũ ngày 13/12 có 5 run LLF/FALLBACK với 0 request (run 24–28). Trên code hiện tại, run 0 request ra OPTIMAL (run 29, 35), nên không tái hiện.

## 7. Đề xuất việc tiếp theo

1. Sửa L1 (upsert đủ cột `vehicle_model`) kèm test, sau khi được duyệt việc đổi dữ liệu volume cũ.
2. Sửa V1–V4: nhãn nguồn cho cổng, nhãn "Giả định" cho trần trạm, trạng thái lịch 0 slot, ân hạn khi check‑in.
3. Gom các điểm nhỏ N1–N13 và N16–N19 vào một PR UI.
4. Cân nhắc chế độ "tốt nhất của hai" (MASTER_LP + LP_MPC theo cụm) nếu chấp nhận thời gian giải gấp đôi.
