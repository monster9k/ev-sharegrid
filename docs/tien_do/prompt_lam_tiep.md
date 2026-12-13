# Prompt làm tiếp (dán vào Claude Code)

```
Dự án EV ShareGrid, repo monster9k/ev-sharegrid (remote monster9k). Chỉ làm trên repo này; repo NNA để yên, không push/PR/merge bên đó.

1. git fetch monster9k, rồi đọc docs/Tien_do_trien_khai.md trên monster9k/develop (bảng "Trạng thái giai đoạn", "Đang mở", "Bước tiếp theo") và kế hoạch docs/Ke_hoach_sua_loi_2026-12-13.md. Tiến độ chi tiết từng giai đoạn nằm ở docs/tien_do/*.md trong nhánh của giai đoạn đó. Không làm lại mục đã "Xong".
2. Làm theo "Bước tiếp theo" theo thứ tự:
   a. Merge các PR đang mở: #89 (GĐ2) trước, rồi rebase + merge #95 (GĐ6); rebase + merge #92 (GĐ5). Mỗi PR: rebase lên monster9k/develop mới nhất, chờ 3 check xanh (Quy ước Git, Format/analyze/test, Python test), squash-merge.
   b. Mở PR cho 3 nhánh xếp chồng feature/gd3-thuat-toan → feature/gd3-ngan-sach-giai-thich → feature/gd4-on-dinh-lich; làm T15 theo quyết định Q5 = A (MASTER_LP là đường mặc định, MILP_MPC chỉ dùng trong Benchmark Lab và bài nhỏ, ghi rõ giới hạn kèm số đo).
   c. Giai đoạn 9: tạo lại nhánh fix/gd9-giao-dien-tro-nang từ docs/tien_do/gd9_dang_lam.patch (cách làm ghi trong bảng), sửa cho flutter test xanh, làm nốt mục 12 của kế hoạch.
   d. Sau khi 2–6, 8, 9 đã merge: Giai đoạn 7 (hiệu năng, đo lại), Giai đoạn 10 (dữ liệu trạm – phải hỏi tôi duyệt theo Q4), bước cuối (chạy lại toàn bộ test + benchmark so với docs/benchmark/benchmark_before.json, README, gộp develop → main).
3. Quy tắc:
   - Trả lời tôi bằng tiếng Việt. Không thêm comment vào code; lý do ghi trong commit message/PR.
   - Nhánh: feature/…, fix/…, chore/…, docs/…, refactor/… (hook không nhận feat/). Commit dạng <type>(<scope>): <mô tả tiếng Việt>, không có dòng Co-Authored-By hay ghi công AI, không đổi user.name/email.
   - Không commit/push thẳng lên main hay develop; mỗi thay đổi một PR vào develop. Không commit pubspec.lock (nếu bị đổi gói), .env*.
   - Test: scripts/test.sh all (backend + AI, PostGIS trong Docker), flutter test, flutter analyze. Không bỏ qua hook (--no-verify).
   - Không bịa số: benchmark/số đo chỉ ghi khi đo thật, kèm scenario, seed, code_version, cấu hình máy; dữ liệu mô phỏng gắn nhãn.
   - Ngoài phạm vi: solar, tải thiết yếu, thời tiết, NSGA-II, CP-SAT.
   - Xong mỗi phần: cập nhật docs/Tien_do_trien_khai.md (trạng thái, PR, test, việc còn lại).
```
