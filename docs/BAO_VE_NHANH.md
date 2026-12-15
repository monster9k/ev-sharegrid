# Bảo vệ nhánh `main` và `develop`

Thiết lập cần quyền **admin** của repo `monster9k/ev-sharegrid`. Chủ repo chạy một lần:

```sh
sh scripts/protect_branches.sh
```

Script làm ba việc:

1. `main` và `develop`: bắt buộc qua PR, branch phải cập nhật với base, phải pass cả 3 job của `pr-check.yml` (`Quy ước Git`, `Format, analyze, test`, `Python test (backend + AI, PostGIS)`), áp dụng cả với admin, cấm force-push và xóa nhánh.
2. Bật **tự động xóa nhánh sau khi merge**.
3. In lại cấu hình để kiểm tra.

Không bắt buộc số người duyệt (nhóm nhỏ, tự merge PR của mình); muốn bắt buộc thì đổi `required_approving_review_count` trong script.
