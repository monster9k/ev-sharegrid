# Tiến độ triển khai kế hoạch hoàn thiện sản phẩm

- **Kế hoạch:** `docs/Ke_hoach_sua_loi_2026-12-13.md` (v3, người dùng duyệt toàn bộ Q1–Q13 theo đề xuất ngày 13/12/2026).
- **Nhánh làm việc:** Giai đoạn 0–1 phần 1 ở `feature/hoan-thien-san-pham` (đã merge: monster9k #87; develop → main: monster9k #88). Từ 13/12 tối mỗi phần việc một nhánh tách từ `monster9k/develop`, PR vào `develop` rồi squash-merge khi CI xanh.
- **Repo:** từ 14/12/2026 **chỉ làm trên `monster9k/ev-sharegrid`**. Repo NNA (`NNA11111111/EV-ShareGrid`) tạm để yên: lần đồng bộ cuối là Giai đoạn 1 (NNA #24); các PR NNA còn mở (#25, #26, #27) để nguyên, không merge, không đóng.
- **Hook push:** tên nhánh phải là `feature/`, `fix/`, `hotfix/`, `chore/`, `docs/`, `refactor/`, `release/x.y.z` (không nhận `feat/`); pre-push chạy `flutter test`.
- **Quy tắc:** không thêm comment vào code; không commit `pubspec.lock` (4 gói bị hạ), `.env*`; commit message không có dòng ghi công AI; hook commit đòi `dart format` sạch; không đánh dấu xong nếu chưa có kết quả kiểm chứng.

## Cách khôi phục khi bị gián đoạn

1. `git fetch monster9k` rồi xem bảng "Trạng thái giai đoạn" và mục "Đang mở"; mỗi giai đoạn có file tiến độ chi tiết `docs/tien_do/<giai đoạn>.md` **nằm trong nhánh của giai đoạn đó** (lên `develop` khi PR merge).
2. Làm tiếp từ "Bước tiếp theo", không làm lại mục đã "Xong". Trước khi sửa một nhánh đang mở, rebase lên `monster9k/develop` mới nhất.

## Đo nền (trước khi sửa)

| Hạng mục | Trạng thái | Ghi chú |
|---|---|---|
| Benchmark trước (`benchmark_real.py` trên mã `98b307d`) | Xong | `docs/benchmark/benchmark_before.json` (22 kịch bản × 8 thuật toán × TOU/FLAT, seed 42). Chạy trên bản chụp `git archive 98b307d` trong container ai-tests với `PYTHONPATH=/app` |
| Test trước | Chưa chạy | Có thể chạy `scripts/test.sh all` trên bản chụp `git archive 98b307d` để so số test |

## Trạng thái giai đoạn

Cập nhật 14/12/2026. Mọi giai đoạn đã merge vào `develop` qua PR (squash, đủ 3 check CI). Chi tiết từng mã ở `docs/tien_do/*.md`.

| Giai đoạn | Trạng thái | PR | Kiểm chứng / ghi chú |
|---|---|---|---|
| 0 – Dọn việc đang dở | Xong | #87 | Nút giọt kính + test; trạm #911 + cổng 1004061 đã xóa khỏi DB |
| 1 – Lỗi chặn chức năng | Xong | #87, #91 | Xem chi tiết dưới |
| 2 – Số liệu đúng | Xong | #89 | N1+V2-33, V2-07, V2-02, V2-09, V2-05 (`docs/tien_do/gd2_gd6.md`) |
| 3 – Thuật toán | Xong | #97, #98 | Bộ test hồi quy vét cạn; V2-45, V2-36, V2-35/42, V2-15/43, V2-47, V2-37, V2-48 (giới hạn nút SCIP tất định), V2-46, V2-34+V2-04, `code_version` (`docs/tien_do/gd3_gd4.md`) |
| 4 – Lịch ổn định | Xong | #99 | V2-18, V2-14, V2-19, V2-58; migration 380, 381 |
| T15 – Benchmark sau Q5 = A | Xong | #100 | MASTER_LP là đường mặc định; MILP_MPC chỉ trong Benchmark Lab và bài nhỏ, ghi rõ giới hạn kèm số đo; `docs/benchmark/benchmark_t15.json` |
| 5 – Thông báo lỗi, nhãn | Xong | #92 | V2-01, T1, T2, T11, G12, T4, G11, G10, T6, V2-23, V2-28 (`docs/tien_do/gd5_gd9.md`) |
| 6 – Cổng Chủ trạm/Quản trị | Xong | #95 | T13+V2-31, T10, T12, V2-03, T14, T16, V2-17 (code, migration 360), V2-28 |
| 7 – Hiệu năng | Xong phần giữ lại | #102 | V2-39/40 (chỉ mục), V2-52 (SSE), V2-57 (web không CDN), V2-50 (nhiều tiến trình), V2-53 (deadlock hủy ↔ ghi lịch). Phần chịu tải 10k **bỏ khỏi phạm vi theo quyết định người dùng 14/12** (`docs/tien_do/gd7.md`) |
| 8 – Bảo mật, vận hành | Xong | #90, #93, #94 | V2-08/44, V2-38, V2-06, V2-11, V2-29, V2-41, V2-30, V2-16, V2-10 (`docs/tien_do/gd8.md`) |
| 9 – Giao diện, trợ năng | Xong | #101 | T3, T5, T7, G1, G3–G9, G13, V2-24, V2-28, V2-27 |
| 10 – Dữ liệu trạm | Xong | #103 | Q4 người dùng duyệt 14/12: bỏ 6 trạm khác tỉnh (#81, #103–#107), trần 11 trạm về 1.000 kW giữ nhãn ASSUMED, migration 400 |
| Bước cuối | Xem mục dưới | | Test toàn bộ, benchmark so trước/sau, README (V2-12), develop → main |

### Giai đoạn 1 – chi tiết

| Mã | Trạng thái | Kiểm chứng / việc còn lại |
|---|---|---|
| N3 | Xong | Migration 350 + 409 `BENCHMARK_ID_CONFLICT`; test xanh; đã áp lên DB thật |
| N2 | Xong | Widget test bấm điểm trạm ở 360 px, không tràn |
| T9 + V2-26 | Xong | Stack thật 13/12: sửa thêm lỗi seed (6 kịch bản chỉ được đăng ký khi chạy `generate_100k_data.py`, và ghi theo mã cố định 1..6 nên đè `active_requests` của `FORECAST_HISTORY_SIM`). Nay bước `catalog-seed` gọi `scripts/register_benchmark_scenarios.py` (theo tên). Sau build lại: danh sách có 6 kịch bản #2–#7 `SCENARIO_FILE` chạy được; chạy kịch bản 100 request với MASTER_LP/LLF/FCFS → 200, lưu `benchmark_result`. Thuật toán lấy từ AI Engine (8, không còn NSGA_II/CP_SAT). Còn: `code_version` ghi `unknown` vì container backend không có git/`CODE_VERSION` (chuyển Giai đoạn 3, T15) |
| N4 + V2-32 | Xong | Stack thật 13/12: seed nạp 22.286 request / 20.536 phiên mô phỏng. `POST /admin/forecast/train` cụm 1: không bật mô phỏng → 409 `FORECAST_NO_HISTORY`; bật → 200, 672 giờ gần nhất, XGBOOST tốt nhất (MAE 1,71; RMSE 4,24 – số trên dữ liệu MÔ PHỎNG); `POST /admin/forecast` trả 24 giờ `pred_arrivals` |
| T14 | Xong | Stack thật 13/12 (DB máy này không có event kẹt): tạo event PENDING mồ côi #20 lùi 20 phút → worker nhặt, tạo job #11, COMPLETED, event thành PUBLISHED |
| V2-22 | Xong | Router test mới xanh |
| V2-20 | Xong | Ảnh cirruslabs chỉ tới 3.44.0. `Dockerfile.web` cài Flutter 3.47.6 chính thức (`storage.googleapis.com`, kiểm SHA-256) trên `debian:bookworm-slim`. `docker build -f Dockerfile.web` đạt; `docker compose up -d --build` chạy đủ 5 service. Test `test/build_config_test.dart` so phiên bản với mọi workflow CI |
| G2 | Xong | Nút hiện 2 dòng "Sạc ngay / Rời HH:MM · cần N%" (slot kế tiếp + 2 giờ; N = mức sạc mặc định của xe mặc định, 80% nếu chưa đặt), dùng chung hàm với màn Đặt lịch nhanh. Widget test 360 px kiểm nhãn có giá trị và màn Đặt lịch nhận đúng giờ rời, mức %. Chưa xem tận mắt trên web/máy ảo |

Test 13/12 (nhánh `fix/gd1-web-build-sac-ngay`): `flutter test` 264 đạt, `flutter analyze` sạch; `scripts/test.sh all`: backend 404 đạt, AI 280 đạt + 1 lỗi `test_acceptance.py::test_page20` (chi phí 5.700 thay vì 5.500 đ) khi máy đang build image; chạy riêng 3 lần đều đạt → biểu hiện của V2-48 (solver dừng theo đồng hồ thực), đã chuyển cho phiên Giai đoạn 3.

## Người làm tiếp

Prompt mẫu để giao cho Claude Code: `docs/tien_do/prompt_lam_tiep.md`.

## Quyết định thêm

- **Q5 (14/12/2026): chọn A.** MILP_MPC đầy đủ đúng tối ưu trên bài nhỏ (300/300) nhưng không giải được cụm thật 47–142 request trong 10 s hay 30 s (rơi về LLF). Giữ **MASTER_LP làm đường mặc định cho mọi cụm**; MILP_MPC chỉ dùng trong Benchmark Lab và kiểm chứng bài nhỏ; báo cáo phải ghi rõ giới hạn này kèm số đo. Số đo tạm (chưa phải benchmark công bố, máy i5-13420H, seed 42, TOU): xem `docs/tien_do/gd3_gd4.md` trong nhánh `feature/gd4-on-dinh-lich`.

## Phạm vi đã bỏ

- Phần chịu tải 10.000 người dùng (quyết định người dùng 14/12/2026): V2-49, V2-13, V2-51, V2-56, V2-55 và việc đo E2/E3/E2-02/SOAK. Chưa có số đo nào cho 10.000 người dùng đồng thời; con số 10.000 chỉ là yêu cầu thiết kế chưa kiểm chứng.

## Bước cuối

Xem `docs/tien_do/buoc_cuoi.md`: kết quả test toàn bộ trên `develop`, benchmark so với `docs/benchmark/benchmark_before.json`, README, gộp `develop` → `main`.
