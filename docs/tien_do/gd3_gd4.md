# Tiến độ Giai đoạn 3 và 4 (phiên GĐ3+4)

Cập nhật: 14/12/2026. Căn cứ: `docs/Ke_hoach_sua_loi_2026-12-13.md` mục 6, 7, Phụ lục A/B; bằng chứng gốc ở `docs/danh_gia_v2/evidence/G8` (máy người dùng, không commit).

## Trạng thái từng mã

| Mã | Trạng thái | Nhánh / commit | Test |
|---|---|---|---|
| Bộ test hồi quy | Xong | `feat/gd3-thuat-toan` 2670e39 | `ai_engine/tests/test_algorithm_regression.py`, `bruteforce.py`: 81 ca đỏ trên mã gốc edd11b9, xanh sau sửa |
| V2-45 | Xong | 2670e39 | Bỏ hai ràng buộc ẩn "≤ LLF" (nguyên nhân INFEASIBLE của GLOP); `test_hotspot_is_not_a_solver_error_nor_dominated_by_llf` |
| V2-36 | Xong | 2670e39 | Vét cạn: MILP_MPC kém tối ưu 6/300 → 0/300 |
| V2-35 / V2-42 | Xong (một phần chất lượng) | 2670e39 | Gán cổng xét công suất; LP_MPC 51 → 23, MASTER_LP 59 → 33 bài kém tối ưu trên 300 bài, không còn OPTIMAL sai; quan hệ biến đổi đạt với MILP_MPC |
| V2-15 / V2-43 | Xong | 2670e39 | Công bằng theo nhóm tương đương + tầng tie-break; F-5 (40/41) chia đều ở cả 4 đường; đảo thứ tự input không đổi lịch |
| V2-47 | Xong | 2670e39 | So từ điển cả chi phí; `_better` gồm công bằng; test "không bị LLF trội" |
| V2-48 | Xong một phần | 2670e39 | Tầng cắt theo thời gian chỉ được nhận khi không kém; ca 16.5 (page20) đúng 5.500 đ khi giả lập máy chậm 20 lần (mã gốc ra 6.500 đ). Chưa có giới hạn nút SCIP tất định – xem Việc còn lại |
| V2-37 | Xong | 2670e39 | `test_master_lp_without_demand_is_not_a_fallback` |
| V2-46 | Xong | `feat/gd3-ngan-sach-giai-thich` 0e8578e | Không hạ ngầm ngân sách; `time_budget_ms` trong phản hồi và `optimization_run` (migration 380); chừa thời gian dựng JSON. Chưa đo lại ở 10.000 request |
| V2-34 + V2-04 | Xong | 0e8578e | `test_explanation_truth.py`; backend gửi `port_code` |
| code_version benchmark | Xong | 0e8578e | Build arg `CODE_VERSION` cho backend/worker, `demo.ps1` tự đặt git SHA |
| T15 | **Dừng chờ quyết định Q5** | – | Xem mục "Số đo Q5" |
| V2-18 | Xong | `feat/gd4-on-dinh-lich` 40c983b | Gửi lịch tương lai đã công bố; AI giữ lịch cũ khi lịch mới không tốt hơn |
| V2-14 | Xong | 40c983b | Chỉ ghi schedule/run_request cho request đổi; `test_unchanged_schedule_keeps_its_rows_version_and_sends_no_notice` |
| V2-19 | Xong | 40c983b | `test_schedule_diff_reasons.py` quét mã nguồn |
| V2-58 | Xong | 40c983b | `dead_unscheduled`, `POST /admin/events/dead/ack` (migration 381), nút "Đã xử lý" |

## Phát hiện mới trong lúc làm

- Bản sửa đầu tiên của vòng giải từ điển khóa tầng thiếu điện bằng dung sai so sánh (1e-3 kWh) nên tầng chi phí đổi một chút điện thiếu lấy chi phí rồi bị bước so sánh loại: MILP_MPC báo OPTIMAL nhưng ca 16.5 ra 6.500 đ. Đã sửa trước khi commit (khóa 1e-7 tương đối khi giá trị lấy từ nghiệm solver); bộ vét cạn 300 bài không bắt được vì toàn cổng bật/tắt, nên đã thêm ca 16.5 vào test.

## Số đo Q5 (chưa phải benchmark công bố)

Máy: Intel Core i5-13420H, Windows 11, venv Python 3.13 + OR-Tools 9.15.6755 (không Docker). Code: commit 2670e39 + 0e8578e. Kịch bản `data/benchmark/manifest.json`, biểu giá TOU, seed 42, ngân sách 10 s (và 30 s cho MILP). Đơn vị thiếu: kWh.

| Cụm (số request) | LLF | MASTER_LP 10 s | MILP_MPC 10 s | MILP_MPC 30 s |
|---|---|---|---|---|
| lot904_overnight_r080 c2 (47) | 13,66 | 13,66 | LLF (hết ngân sách) | LLF |
| hotspot_r050 c1 (59) | 210,53 | 46,90 | LLF | 161,61 |
| lot901_workplace_r100 c1 (79) | 76,58 | LLF (không cải thiện) | LLF | LLF |
| workplace_r050 c2 (71) | 589,00 | 305,89 | LLF | LLF |
| hotspot_r080 c1 (93) | 281,79 | 281,79 | LLF | LLF |
| overnight_r050 c2 (104) | 1.036,97 | 1.036,97 | LLF | LLF |
| hotspot_r100 c1 (119) | 560,53 | 560,53 | LLF | LLF |
| overnight_r050 c1 (142) | 532,62 | 138,23 | LLF | LLF |

Lấy mẫu 10/20/30/40 request từ overnight_r050 c1: MILP_MPC 10 s đều hết ngân sách → LLF; từ hotspot_r100: 10–20 request MILP ra FEASIBLE (thiếu 0,09 / 6,01) nhưng MASTER_LP tốt hơn (0,09 / 0,16), 30–40 request MILP → LLF. Bỏ gộp khối MPC (MPC_BLOCK_MINUTES=15) MILP ra FEASIBLE nhưng gần bằng LLF.

Kết luận: MILP_MPC đầy đủ không giải nổi 100 request trong ngân sách hợp lý → theo Q5 đã dừng, gửi phương án A/B/C cho phiên chính:

- **A (đề xuất):** giữ MASTER_LP làm đường mặc định cho mọi cụm; MILP_MPC dùng trong Benchmark Lab và kiểm chứng bài nhỏ; ghi rõ giới hạn trong báo cáo.
- **B:** MILP_MPC cho cụm rất nhỏ (≤ ~10 request) rồi MASTER_LP – lợi rất ít, tốn ~9 s mỗi lượt.
- **C:** đầu tư thêm nhiều phiên dựng lại MILP (nghiệm khởi đầu tương thích khối gộp, chia thời gian tầng, giới hạn nút) – không chắc đạt 100 request.

## Việc còn lại

- T15: sau khi người dùng chọn Q5, đo lại toàn bộ `ai_engine/scripts/benchmark_real.py` (seed 42, code_version, cấu hình máy), so với `docs/benchmark/benchmark_before.json`; bảng kết quả trong `admin_benchmark_screen.dart` định dạng số, cuộn ngang; chạy lại ma trận 9 case (F-5) và ca 16.5 qua API.
- V2-48: chưa thêm giới hạn nút SCIP tất định; cần đo lặp 5 lần ở snapshot ≥ 248 request sau khi chốt đường mặc định.
- V2-46: đo lại thời gian thực ở 10.000 request với ngân sách 2/5/10 s.
- V2-14: đo lại tốc độ phình bảng `schedule` / `run_request` (SOAK) – cần stack chính.
