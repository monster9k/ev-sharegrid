# Tiến độ Giai đoạn 3 và 4 (phiên GĐ3+4)

Cập nhật: 14/12/2026. Căn cứ: `docs/luu_tru/Ke_hoach_sua_loi_2026-12-13.md` mục 6, 7, Phụ lục A/B; bằng chứng gốc ở `docs/danh_gia_v2/evidence/G8` (máy người dùng, không commit).

## Trạng thái từng mã

| Mã | Trạng thái | Nhánh / commit | Test |
|---|---|---|---|
| Bộ test hồi quy | Xong | `feature/gd3-thuat-toan` #97 | `ai_engine/tests/test_algorithm_regression.py`, `bruteforce.py`: 81 ca đỏ trên mã gốc edd11b9, xanh sau sửa |
| V2-45 | Xong | #97 | Bỏ hai ràng buộc ẩn "≤ LLF" (nguyên nhân INFEASIBLE của GLOP); `test_hotspot_is_not_a_solver_error_nor_dominated_by_llf` |
| V2-36 | Xong | #97 | Vét cạn: MILP_MPC kém tối ưu 6/300 → 0/300 |
| V2-35 / V2-42 | Xong (một phần chất lượng) | #97 | Gán cổng xét công suất; LP_MPC 51 → 23, MASTER_LP 59 → 33 bài kém tối ưu trên 300 bài, không còn OPTIMAL sai; quan hệ biến đổi đạt với MILP_MPC |
| V2-15 / V2-43 | Xong | #97 | Công bằng theo nhóm tương đương + tầng tie-break; F-5 (40/41) chia đều ở cả 4 đường; đảo thứ tự input không đổi lịch |
| V2-47 | Xong | #97 | So từ điển cả chi phí; `_better` gồm công bằng; test "không bị LLF trội" |
| V2-48 | Xong (giới hạn ở cụm lớn ghi bên dưới) | #97 (hai commit) | Tầng cắt theo thời gian chỉ được nhận khi không kém; SCIP dừng theo giới hạn nút (200 nút, không khởi động lại, 1 vòng cắt gốc cho bài trạm/LP_MPC); request giống hệt hoán vị theo tie-break. `test_same_input_same_schedule`, `test_input_order_does_not_change_schedule`, `test_full_milp_finishes_small_cases_by_proof_not_by_clock` xanh khi chạy hai bộ test song song |
| V2-37 | Xong | #97 | `test_master_lp_without_demand_is_not_a_fallback` |
| V2-46 | Xong | `feature/gd3-ngan-sach-giai-thich` #98, #100 | Không hạ ngầm ngân sách; `time_budget_ms` trong phản hồi và `optimization_run` (migration 380); chừa thời gian dựng JSON; Master LP dựng mô hình trong hạn nên ở 10.000 request không còn worker bị giết rồi tính lại LLF (số đo bên dưới) |
| V2-34 + V2-04 | Xong | #98 | `test_explanation_truth.py`; backend gửi `port_code` |
| code_version benchmark | Xong | #98 | Build arg `CODE_VERSION` cho backend/worker, `demo.ps1` tự đặt git SHA |
| T15 | Xong theo Q5 = A | #97 (V2-48), #100 | MASTER_LP là đường mặc định; MILP_MPC chỉ trong Benchmark Lab và bài nhỏ, ghi chú giới hạn kèm số đo trên màn Benchmark Lab; benchmark đầy đủ `docs/benchmark/benchmark_t15.json` |
| V2-18 | Xong | `feature/gd4-on-dinh-lich` #99 | Gửi lịch tương lai đã công bố; AI giữ lịch cũ khi lịch mới không tốt hơn |
| V2-14 | Xong | #99 | Chỉ ghi schedule/run_request cho request đổi; `test_unchanged_schedule_keeps_its_rows_version_and_sends_no_notice` |
| V2-19 | Xong | #99 | `test_schedule_diff_reasons.py` quét mã nguồn |
| V2-58 | Xong | #99 | `dead_unscheduled`, `POST /admin/events/dead/ack` (migration 381), nút "Đã xử lý" |

## Phát hiện mới trong lúc làm

- Bản sửa đầu tiên của vòng giải từ điển khóa tầng thiếu điện bằng dung sai so sánh (1e-3 kWh) nên tầng chi phí đổi một chút điện thiếu lấy chi phí rồi bị bước so sánh loại: MILP_MPC báo OPTIMAL nhưng ca 16.5 ra 6.500 đ. Đã sửa trước khi commit (khóa 1e-7 tương đối khi giá trị lấy từ nghiệm solver); bộ vét cạn 300 bài không bắt được vì toàn cổng bật/tắt, nên đã thêm ca 16.5 vào test.

## Số đo Q5 (chưa phải benchmark công bố)

Máy: Intel Core i5-13420H, Windows 11, venv Python 3.13 + OR-Tools 9.15.6755 (không Docker). Code: #97 + #98 (bản trước rebase 2670e39 + 0e8578e). Kịch bản `data/benchmark/manifest.json`, biểu giá TOU, seed 42, ngân sách 10 s (và 30 s cho MILP). Đơn vị thiếu: kWh.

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

## T15 – benchmark đầy đủ sau Q5 = A (14/12/2026)

Máy: Intel Core i5-13420H (8 nhân/12 luồng), RAM 15,7 GB, Windows 11, Docker Desktop (python:3.13-slim + OR-Tools). Code: `code_version` 38cafb0, seed 42, 22 kịch bản `data/benchmark/manifest.json` × TOU/FLAT, mỗi cụm một lượt `POST /ai/benchmark` không gửi `time_budget_ms` (như `benchmark_before.json`). Chạy hết 1.300 s. 38cafb0 là commit cục bộ lúc đo (chồng GĐ3 + GĐ4 + V2-48, trước khi rebase lên `develop` 01ba572); mã AI giống hệt đỉnh PR #100 trừ phần chặn hạn khi dựng mô hình của `master_budgets` (V2-46 phần 2), phần này chỉ tác động khi dựng mô hình vượt hạn (quy mô 10.000 request). Kết quả: `docs/benchmark/benchmark_t15.json`; trước: `docs/benchmark/benchmark_before.json` (98b307d). Dữ liệu mô phỏng (SIMULATED).

Tổng 22 kịch bản, thiếu kWh (trạng thái 34 cụm):

| Thuật toán | TOU trước | TOU sau | FLAT trước | FLAT sau | solve_ms TOU trước → sau | Vi phạm trần |
|---|---|---|---|---|---|---|
| MASTER_LP | 23.213,6 | 20.898,7 (31 FEASIBLE, 3 FALLBACK) | 21.821,2 | 20.814,3 | 147,6 → 158,9 s | 0 |
| LP_MPC | 31.197,1 | 23.739,1 (24 FEASIBLE, 10 FALLBACK) | 26.701,3 | 20.974,2 | 240,0 → 239,6 s | 0 |
| MILP_MPC | 35.081,5 | 34.672,5 (4 FEASIBLE, 30 FALLBACK) | 34.776,8 | 34.719,8 | 304,7 → 246,6 s | 0 |
| LLF | 36.069,2 | 36.069,2 | 36.076,3 | 36.076,3 | 1,8 → 1,6 s | 0 |
| EDF / FCFS / EQUAL_SHARE | 41.905,0 / 43.031,4 / 43.176,6 | không đổi | – | không đổi | – | 0 |
| ASAP (không điều phối) | 39.110,8 | 39.110,8 | 39.110,8 | 39.110,8 | – | 419 |

- MASTER_LP so với LP_MPC trên 58 lượt cụm ≤ 250 request (cả hai biểu giá): MASTER_LP thiếu ít hơn 26 lượt, LP_MPC 21, chênh < 1 kWh 11; tổng 27.873 so với 30.598 kWh; solve_ms 264 so với 433 s → giữ MASTER_LP làm đường mặc định.
- MILP_MPC tự xếp được 1/34 cụm (hotspot_r050 cụm 1, 59 request); 3 cụm trên 250 request chuyển sang MASTER_LP; 30 cụm trả LLF. Bài 8 request (test hồi quy) giải OPTIMAL mọi tầng; 12 request có chọn cổng thì tầng đầu chỉ duyệt 11–139 nút trong 5,4 s.
- MASTER_LP trả FALLBACK (SEED_NOT_IMPROVED) ở 3 cụm TOU: hotspot_r120 cụm 1, hotspot_r100_s43 cụm 1 (thiếu bằng LLF) và overnight_r100_s43 cụm 1 (303 request; benchmark không gửi `time_budget_ms` nên cụm ≥ 300 request dùng mặc định 2 s, Master LP không vượt được LLF). Trước đây các cụm này mang nhãn FEASIBLE dù lịch không tốt hơn LLF.
- Kịch bản kém đi với MASTER_LP (TOU): workplace_r050 11,0 → 98,0; workplace_r100 965,5 → 1.076,4; workplace_r120 2.550,4 → 2.801,4; lot904_overnight_r100 70,9 → 98,1; hotspot_r050 37,0 → 46,9 kWh. Lượt đo cùng mã nhưng không giới hạn nút (MILP_STAGE_NODE_LIMIT=0) cũng ra workplace_r100 1.075,6 nên phần kém đi này đến từ thay đổi GĐ3 (thứ tự từ điển, công bằng), không phải từ giới hạn nút.

## V2-48 – độ tất định

Đo 5 lần mỗi cụm, ngân sách 10 s (`determinism.py`, Docker, máy trên):

| Cấu hình | overnight_r100_s43 cụm 1 (303 request) | overnight_r120_s42 cụm 1 (344 request) |
|---|---|---|
| Mặc định (giới hạn nút 200) | 4 lịch khác nhau, thiếu 808,0–835,0 kWh | 4 lịch khác nhau, thiếu 1.886,7–1.909,3 kWh |
| `MILP_DISCARD_TIME_CUT=1` | 1 lịch, 1.140,7 kWh | 1 lịch, 1.955,9 kWh |

- Giới hạn: ở cụm lớn, các bài trạm có 1.000–2.600 biến bị cắt theo thời gian ngay ở gốc (13–18/43 tầng), nên lịch còn dao động giữa các lần chạy. Chế độ `MILP_DISCARD_TIME_CUT=1` cho lịch giống hệt nhưng thiếu nhiều hơn 37% (cụm 303 request) nên để tắt mặc định.
- Bài nhỏ (mọi tầng kết thúc bằng chứng minh tối ưu hoặc giới hạn nút) cho lịch giống hệt, kể cả khi chạy hai bộ test song song.
- Đã thử và bỏ: thêm tầng tie-break vào bài trạm làm MASTER_LP kém đi (cụm 303 request 910–1.019 kWh) vì nó đổi biểu đồ công suất của trạm; thay bằng hoán vị lịch giữa các request giống hệt (`order_interchangeable`).

## V2-46 – ngân sách ở 10.000 request

`data/scenario_10000_requests.csv`, cụm 1 có 5.882 và cụm 2 có 4.118 request, qua `POST /ai/optimize` với pool tiến trình đã làm ấm (`budget10k.py`):

| Ngân sách | Trước khi chặn hạn `master_budgets` | Sau (#100) |
|---|---|---|
| 2 s | cụm 2: bước dựng LP 2.012 ms, cả lượt 2.957 ms → worker bị giết ở 2,5 s, API tính lại LLF | 1.669 / 1.223 ms |
| 5 s | 4.331 / 2.810 ms | 2.419 / 2.366 ms |
| 10 s | 4.514 / 2.691 ms | 3.836 / 2.633 ms |

Mọi lượt ở quy mô này trả lịch LLF (FALLBACK, SEED_NOT_IMPROVED): trạm có hơn `STATION_MILP_LIMIT` = 80 request giữ LLF nên Master LP không cải thiện được. Chưa có số đo nào chứng minh tối ưu tốt hơn LLF ở 10.000 request.

## Việc còn lại

- V2-14: đo lại tốc độ phình bảng `schedule` / `run_request` (SOAK) – Giai đoạn 7.
