# Tiến độ triển khai kế hoạch hoàn thiện sản phẩm

- **Kế hoạch:** `docs/Ke_hoach_sua_loi_2026-12-13.md` (v3, người dùng duyệt toàn bộ Q1–Q13 theo đề xuất ngày 13/12/2026).
- **Nhánh làm việc:** `feature/hoan-thien-san-pham` (tách từ `feature/mobile-map-nav-location` @ `98b307d`). Commit cục bộ theo từng giai đoạn; push một lần ở cuối khi mọi kiểm thử bắt buộc đã đạt.
- **Quy tắc:** không thêm comment vào code; không commit `pubspec.lock` (4 gói bị hạ), `.env*`; commit message không có dòng ghi công AI; không đánh dấu xong nếu chưa có kết quả kiểm chứng.

## Cách khôi phục khi bị gián đoạn

1. `git switch feature/hoan-thien-san-pham` và xem `git log --oneline` để biết giai đoạn nào đã commit.
2. Đọc bảng "Trạng thái giai đoạn" và mục "Bước tiếp theo" dưới đây; làm tiếp từ đó, không làm lại mục đã "Xong".
3. Số đo nền (trước khi sửa) nằm ở `docs/benchmark/` sau khi chép từ thư mục tạm.

## Đo nền (trước khi sửa)

| Hạng mục | Trạng thái | Ghi chú |
|---|---|---|
| Benchmark trước (`benchmark_real.py`, mã `98b307d`) | Đang chạy | Chạy trên bản chụp mã `git archive 98b307d` trong container ai-tests; kết quả → `docs/benchmark/benchmark_before.json` |
| Test trước (`scripts/test.sh`, `flutter test`) | Chưa chạy | Chạy sau khi benchmark xong để không tranh CPU |

## Trạng thái giai đoạn

| Giai đoạn | Trạng thái | Commit | Kiểm chứng |
|---|---|---|---|
| 0 – Dọn việc đang dở | Chưa làm | | |
| 1 – Lỗi chặn chức năng | Chưa làm | | |
| 2 – Số liệu đúng | Chưa làm | | |
| 3 – Thuật toán | Chưa làm | | |
| 4 – Lịch ổn định, thông báo | Chưa làm | | |
| 5 – Thông báo lỗi, nhãn | Chưa làm | | |
| 6 – Cổng Chủ trạm, Quản trị | Chưa làm | | |
| 7 – Hiệu năng | Chưa làm | | |
| 8 – Bảo mật, vận hành | Chưa làm | | |
| 9 – Giao diện, trợ năng | Chưa làm | | |
| 10 – Dữ liệu trạm, test còn thiếu, web | Chưa làm | | |
| Cuối – test, benchmark sau, báo cáo, README, push | Chưa làm | | |

## Nhật ký

- 13/12/2026: tạo nhánh, chụp mã `98b307d`, bắt đầu benchmark nền.

## Bước tiếp theo

- Giai đoạn 0: commit nút giọt kính + test, `.gitignore` cho `devtools_options.yaml`, xóa trạm test #911 và cổng P1, commit tài liệu.
