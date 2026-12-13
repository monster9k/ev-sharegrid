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

| Giai đoạn | Trạng thái | Commit | Kiểm chứng |
|---|---|---|---|
| 0 – Dọn việc đang dở | Xong | `d6016ad`, `071f2f6` | Nút giọt kính + test đã commit; `devtools_options.yaml` vào `.gitignore`; trạm #911 + cổng 1004061 đã xóa khỏi DB (không có schedule/request liên quan) |
| 1 – Lỗi chặn chức năng | Xong | `6845d59`, nhánh `fix/gd1-web-build-sac-ngay` | Xem chi tiết dưới |
| 2 – Số liệu đúng | Xong, chờ merge | PR #89 `fix/gd2-so-lieu-theo-trang-thai` | Mọi mã xong (N1+V2-33, V2-07, V2-02, V2-09, V2-05); backend 424, flutter 270 đạt; CI xanh, trạng thái CLEAN. Chưa thử lại #10–#12 trên máy ảo |
| 3 – Thuật toán | Gần xong | nhánh `feature/gd3-thuat-toan` (2670e39), `feature/gd3-ngan-sach-giai-thich` (0e8578e), chưa có PR | Bộ test hồi quy (vét cạn 300 bài, 81 ca đỏ trước sửa); xong V2-45, V2-36, V2-35/42, V2-15/43, V2-47, V2-37, V2-46, V2-34+V2-04, code_version benchmark; V2-48 xong một phần. Còn T15 (đo lại toàn bộ benchmark) – **Q5 đã chốt A**, xem dưới |
| 4 – Lịch ổn định | Xong code, chưa có PR | nhánh `feature/gd4-on-dinh-lich` (40c983b, xếp trên 2 nhánh GĐ3) | V2-18, V2-14, V2-19, V2-58 xong kèm test; migration 380, 381. Còn đo phình bảng `schedule`/`run_request` (SOAK) |
| 5 – Thông báo lỗi, nhãn | Xong, chờ merge | PR #92 `fix/gd5-thong-bao-nhan-dinh-dang` | V2-01, T1, T2, T11, G12, T4, G11, G10, T6, V2-23, V2-28 (ngôn ngữ) xong; flutter 276, backend 422 đạt |
| 6 – Cổng Chủ trạm/Quản trị | Xong, chờ merge | PR #95 `feature/gd6-cong-chu-tram-quan-tri` (xếp trên nhánh GĐ2) | T13+V2-31, T10, T12, V2-03, T14 (app), T16, V2-17 (code, migration 360), V2-28 (cổng quản lý) xong; flutter 285 đạt. Merge sau #89 rồi rebase |
| 8 – Bảo mật, vận hành | Xong, đã merge | #90, #93, #94 | V2-08/44, V2-38 (migration 370), V2-06, V2-11, V2-29, V2-41, V2-30, V2-16 (migration 371), V2-10 phần GĐ8 xong. V2-12 (README) để bước cuối |
| 9 – Giao diện, trợ năng | Đang làm dở | `docs/tien_do/gd9_dang_lam.patch` (áp lên nhánh `fix/gd5-thong-bao-nhan-dinh-dang`) | Chưa đẩy được thành nhánh vì code dở làm hỏng vài test Flutter (hook pre-push chặn). Gồm `backend/port_order.py` sắp cổng P1, P2, …, P10 theo số + test, sửa màn đăng nhập, garage, bản đồ, đặt lịch, thông báo, cổng quản lý, `test/gd9_ui_test.dart`. Tạo lại: `git switch -c fix/gd9-giao-dien-tro-nang monster9k/fix/gd5-thong-bao-nhan-dinh-dang && git am docs/tien_do/gd9_dang_lam.patch` (lấy patch từ `develop`) |
| 7, 10, bước cuối | Chưa làm | | Làm sau khi 2–6, 8, 9 đã merge (Giai đoạn 7 chạm cùng file với nhiều giai đoạn) |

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

## Đang mở (14/12/2026)

| PR / nhánh | Việc cần làm tiếp |
|---|---|
| #89 (GĐ2) | CI xanh, CLEAN → squash-merge vào `develop` |
| #95 (GĐ6) | Sau khi #89 merge: rebase lên `develop`, chờ CI, squash-merge |
| #92 (GĐ5) | Rebase lên `develop` mới nhất, chờ CI, squash-merge |
| `feature/gd3-thuat-toan` → `feature/gd3-ngan-sach-giai-thich` → `feature/gd4-on-dinh-lich` | Mở PR (theo thứ tự, mỗi nhánh xếp trên nhánh trước), làm T15 theo Q5 = A. Tiến độ chi tiết + số đo Q5: `docs/tien_do/gd3_gd4.md` trong `feature/gd4-on-dinh-lich` |

## Bước tiếp theo

1. Merge các PR đang mở theo bảng trên.
2. Giai đoạn 3: T15 – đo lại toàn bộ `ai_engine/scripts/benchmark_real.py` (seed 42, code_version, cấu hình máy), so với `docs/benchmark/benchmark_before.json`; bảng Benchmark trong app định dạng số, cuộn ngang; chạy lại ma trận 9 case (F-5) và ca 16.5. V2-48: thêm giới hạn nút SCIP tất định, đo lặp 5 lần ở snapshot ≥ 248 request. V2-46: đo thời gian thật ở 10.000 request với ngân sách 2/5/10 s.
3. Giai đoạn 9 (giao diện nhẹ, trợ năng): tạo lại nhánh từ patch (xem bảng trên), sửa cho test xanh, làm nốt các mã mục 12 của kế hoạch.
4. Sau khi 2–6, 8, 9 đã merge: Giai đoạn 7 (hiệu năng, đo lại E2/E3/SOAK), rồi Giai đoạn 10 (dữ liệu trạm cần người dùng duyệt theo Q4).
5. Bước cuối: chạy lại toàn bộ test + benchmark, so trước/sau, báo cáo, viết lại README (V2-12), rà soát code, gộp `develop` → `main`.
