# Báo cáo kiểm thử toàn diện – 14/12/2026

Phạm vi: code `develop` sau GĐ10 (`aa5fdb9`, cây trùng `main` `44886ed`). Báo cáo gồm: test tự động, benchmark trước/sau, đo lặp 5 lần để chọn đường mặc định, và kiểm thử UI bằng `flutter run` cho 3 vai trò USER/HOST/ADMIN trên stack Docker dựng lại từ code mới (volume DB cũ).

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
| Kiểm thử UI 3 vai trò | Mọi luồng chính chạy được end‑to‑end; 1 lỗi lớn về dữ liệu, 3 lỗi vừa, khoảng 15 điểm nhỏ về UI (§5) |
| CI | PR #106 đỏ 1 lần do test chập chờn `test_new_joins_old`; đã sửa test ở PR #107 |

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
- Tài khoản thử tạm: `qa-user`, `qa-host`, `qa-admin` (@sharegrid.test). Toàn bộ dữ liệu QA (3 tài khoản, xe, 2 request, trạm #912, cổng, 8 run/job, 8 outbox event, 1 thông báo, 1 benchmark, 1 dự báo) **đã xóa sau khi test**. Riêng **audit log được giữ nguyên** (5 dòng của tài khoản QA).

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
| Check‑in / dừng sạc | Chưa test lần này | Giờ đến 15:00 chưa tới khi test; các case "Old charging" đã có trong 9 case tự động |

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

## 6. Danh sách phát hiện

### Lớn

- **L1 – `vehicle_model` trên volume cũ sai tên/thông số.**
  - `scripts/import_catalog.py` (khoảng dòng 610–625) upsert `vehicle_model` với `ON CONFLICT (model_id) DO UPDATE` nhưng chỉ cập nhật `battery_kwh`, `max_kw`, `connector_type`. Các cột `brand`, `model_name`, `vehicle_type`, `source_*`, `max_ac_kw`, `max_dc_kw`, `standard_charger_kw`, `data_note` không được cập nhật.
  - Trên DB lâu năm, các mẫu xe bị lệch so với `data/vehicle_model_cleaned.csv`. Ví dụ: model 1 tên "VF 5 Plus" nhưng pin 18,6 kWh / 24 kW (thông số VF 3); model 4 "Feliz S" là MOTORBIKE mà đầu nối CCS2 59,6 kWh.
  - Hệ quả: ước tính kWh và chi phí khi đặt lịch sai với xe thuộc các model này. DB mới thì đúng.
  - Hướng sửa: upsert đủ cột và kiểm tra lại các xe đang dùng model 1–6. Việc này đổi tên/loại xe đang hiển thị trên volume hiện có nên **cần anh/chị đồng ý trước**.

### Vừa

- **V1 – Cổng do chủ trạm khai hiện nhãn "Xác nhận" khi trạm chưa duyệt.** `port.source_type = REAL`, nhưng `lib/widgets/source_badge.dart` chỉ đổi sang "Chủ trạm khai" cho trường của trạm, không áp cho cổng.
- **V2 – Chi tiết trạm (USER) hiện "Công suất trạm 1.000,0 kW" không có nhãn "Giả định".** Trần 1.000 kW là giá trị đặt theo GĐ10, không phải số đo.
- **V3 – Lịch 0 slot (shortfall 100%) có ba điểm gây hiểu nhầm:**
  - mất chip version, vì `_version` chỉ lấy từ slot và backend không trả `version` cấp trên;
  - chip trạng thái vẫn "Đã xếp lịch";
  - nút "Xác nhận lịch" vẫn bấm được.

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
- N12. Hộp thoại thêm xe dùng font/kiểu Material mặc định; "Đặt làm xe mặc định" tắt sẵn cho xe đầu tiên.
- N13. Hộp thoại báo đến trễ không có nút hủy.
- N14. Tìm trạm không dấu ("QA Tram") không ra kết quả. Đây là V2‑55, đã bỏ khỏi phạm vi.
- N15. Benchmark Lab ghi `code_version = unknown` khi stack không chạy qua `demo.ps1`.

### Ghi nhận khác

- Dữ liệu cũ ngày 13/12 có 5 run LLF/FALLBACK với 0 request (run 24–28). Trên code hiện tại, run 0 request ra OPTIMAL (run 29, 35), nên không tái hiện.

## 7. Đề xuất việc tiếp theo

1. Sửa L1 (upsert đủ cột `vehicle_model`) kèm test, sau khi được duyệt việc đổi dữ liệu volume cũ.
2. Sửa V1–V3: nhãn nguồn cho cổng, nhãn "Giả định" cho trần trạm, trạng thái lịch 0 slot.
3. Gom các điểm nhỏ N1–N13 vào một PR UI.
4. Cân nhắc chế độ "tốt nhất của hai" (MASTER_LP + LP_MPC theo cụm) nếu chấp nhận thời gian giải gấp đôi.
