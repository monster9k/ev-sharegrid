# Bước cuối – kiểm thử toàn bộ, benchmark trước/sau (14/12/2026)

## Kiểm thử trên `develop` 58c4db8

Cây mã của `develop` 58c4db8 (sau PR #103) trùng từng byte với commit 0ffd392 của nhánh `fix/gd10-du-lieu-tram`. `git diff 0ffd392 58c4db8` rỗng, nên kết quả dưới đây áp cho chính `develop`. Máy chạy: Windows 11, Docker Desktop.

| Thành phần | Lệnh | Kết quả |
|---|---|---:|
| Backend | `sh scripts/test.sh all` (phần backend) | 501 passed |
| AI Engine | `sh scripts/test.sh all` (phần AI) | 496 passed |
| Flutter | `flutter test` (hook pre-push khi đẩy 0ffd392) | 323 passed |

- **9 case kiểm chứng** (CLAUDE.md §9, `backend/tests/test_verification_cases.py`, AI Engine thật): 9/9 đạt. Gồm new joins old, old charging, terminal excluded, cross-cluster, tie-break, capacity conflict, concurrent booking, solver timeout, schedule change.
- **Ca tính tay mục 16.5 / Trang 20** (`ai_engine/samples/page20_input.json`), gửi qua `POST /ai/optimize` 3 lần:
  - lần nào cũng `FEASIBLE MASTER_LP`, chi phí 5.500 đ, thiếu 0 kWh, đỉnh 3 kW;
  - ba lần cho cùng một lịch.

  `ai_engine/tests/test_acceptance.py` kiểm cùng con số 5.500 đ.
- So với README ngày 11/12/2026: backend 318 đạt + 1 lỗi → 501, AI 208 → 496, Flutter 197 → 323. Test `test_solver_timeout` từng đỏ nay đạt.

## Benchmark trước / sau

- **Lệnh đo:** `ai_engine/scripts/benchmark_real.py` trong container `ai-tests` của `docker-compose.test.yml`.
- **Cấu hình:** `code_version` 0ffd392 (= cây `develop` 58c4db8), seed 42, 22 kịch bản `data/benchmark/manifest.json` × TOU/FLAT, mỗi cụm một lượt `POST /ai/benchmark` không gửi `time_budget_ms`.
- **Máy:** Intel Core i5-13420H (8 nhân/12 luồng), RAM 15,7 GB, Windows 11, Docker Desktop (python:3.13-slim + OR-Tools).
- **Kết quả:**
  - sau: `docs/benchmark/benchmark_final.json`;
  - trước: `docs/benchmark/benchmark_before.json` (98b307d, 13/12/2026);
  - mốc giữa: `docs/benchmark/benchmark_t15.json` (38cafb0).

Dữ liệu là kịch bản **mô phỏng** (SIMULATED).

Tổng 22 kịch bản, TOU (biểu giá chính):

| Thuật toán | Thiếu trước (kWh) | Thiếu sau (kWh) | Đổi | Cấp sau (kWh) | Giá bình quân sau (đ/kWh) | solve_ms trước → sau | Trạng thái 34 lượt cụm sau | Vượt trần |
|---|---:|---:|---:|---:|---:|---|---|---:|
| MASTER_LP (mặc định) | 23.213,6 | 20.809,4 | −10,4 % | 115.409 | 2.818 | 147,6 → 149,0 s | 29 FEASIBLE, 5 FALLBACK | 0 |
| LP_MPC | 31.197,1 | 20.108,2 | −35,5 % | 116.111 | 2.877 | 240,0 → 239,6 s | 28 FEASIBLE, 6 FALLBACK | 0 |
| MILP_MPC | 35.081,5 | 34.547,7 | −1,5 % | 101.671 | 2.772 | 304,7 → 233,2 s | 6 FEASIBLE, 28 FALLBACK | 0 |
| LLF | 36.069,2 | 36.069,2 | 0 | 100.150 | 2.750 | 1,8 → 1,3 s | 34 FEASIBLE | 0 |
| EDF | 41.905,0 | 41.905,0 | 0 | 94.314 | 3.199 | – | 34 FEASIBLE | 0 |
| FCFS | 43.031,4 | 43.031,4 | 0 | 93.188 | 3.157 | – | 34 FEASIBLE | 0 |
| EQUAL_SHARE | 43.176,6 | 43.176,6 | 0 | 93.042 | 3.148 | – | 34 FEASIBLE | 0 |
| ASAP (không điều phối) | 39.110,8 | 39.110,8 | 0 | 97.108 | 3.411 | – | 34 FEASIBLE | 419 slot |

FLAT (chỉ để so độ nhạy):
- MASTER_LP thiếu 21.821,2 → 19.947,8 kWh (−8,6 %);
- LP_MPC thiếu 26.701,3 → 19.848,6 kWh (−25,7 %);
- MILP_MPC thiếu 34.776,8 → 34.478,3 kWh;
- các baseline không đổi;
- vượt trần vẫn chỉ có ở ASAP (419).

Nhận xét:

- Thuật toán điều phối không vượt trần trạm/cụm ở bất kỳ lượt nào, trước cũng như sau. ASAP là mốc "sạc ngay" để đối chiếu nên được phép vượt trần.
- **Trước/sau:**
  - Thiếu điện giảm ở cả ba bộ giải tối ưu.
  - LLF và các baseline không đổi từng kWh, vì các thay đổi chỉ nằm ở bộ giải và ở cách gắn nhãn.
  - MASTER_LP cấp nhiều hơn FCFS 23,8 % (115.409 so với 93.188 kWh) với giá bình quân thấp hơn (2.818 so với 3.157 đ/kWh).
- **Nhãn trạng thái giờ trung thực.** Trước đây MASTER_LP luôn mang nhãn FEASIBLE. Nay 5/34 lượt TOU trả `FALLBACK` (`SEED_NOT_IMPROVED`), vì lịch tối ưu không tốt hơn LLF:
  - hotspot_r120 và hotspot_r100_s43 cụm 1;
  - overnight_r100_s43 và overnight_r120 cụm 1, là cụm trên 300 request dùng ngân sách mặc định 2 s;
  - lot901_workplace_r100 cụm 1.
- **MASTER_LP so với LP_MPC:**
  - Lượt đo này LP_MPC thiếu ít hơn MASTER_LP 701 kWh tổng (3,4 %), nhưng chi phí cao hơn và giải chậm hơn.
  - Trên 58 lượt cụm ≤ 250 request: MASTER_LP thiếu ít hơn 24 lượt, LP_MPC 23 lượt, chênh < 1 kWh 11 lượt. Tổng thiếu 26.461 so với 26.059 kWh; solve_ms 244 so với 443 s.
  - Ở T15 (38cafb0) MASTER_LP còn hơn rõ (27.873 so với 30.598 kWh). Hai bộ giải đều chạy theo ngân sách thời gian, nên kết quả từng lượt dao động giữa các lần đo.
  - Đường mặc định giữ MASTER_LP, vì nó giải nhanh hơn khoảng 45 % mà thiếu điện tương đương. Nếu muốn đổi đường mặc định, cần đo lặp nhiều lần để tách phần dao động.
- **MILP_MPC** vẫn rơi về LLF ở phần lớn cụm thật (28/34), đúng giới hạn đã ghi ở T15 (Q5 = A). Nó chỉ dùng trong Benchmark Lab và bài nhỏ.
- **Chưa có số đo nào cho 10.000 người dùng đồng thời.** Phần chịu tải 10k đã bỏ khỏi phạm vi theo quyết định người dùng 14/12/2026.
