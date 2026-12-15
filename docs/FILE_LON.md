# File lớn ngoài Git

Các file dưới đây không còn nằm trong Git để kho không phình thêm. Bản gốc (đúng từng byte) nằm ở
GitHub Release [`data-assets-v1`](https://github.com/monster9k/ev-sharegrid/releases/tag/data-assets-v1);
danh sách và SHA-256 ở [`scripts/large_files.sha256`](../scripts/large_files.sha256).

| Nhóm | File |
|---|---|
| Dữ liệu giả lập (SIMULATED) | `data/app_user_100k.csv`, `data/vehicle_100k.csv`, `data/scenario_{1000,2500,5000,10000}_requests.csv` |
| PDF báo cáo | `docs/Danh_gia_*_2026-12-13.pdf`, `docs/luu_tru/*.pdf`, `docs/source/QD_963_QD-BCT_2026-04-22_khung_gio.pdf` |
| JSON benchmark | `docs/benchmark/benchmark_{before,final,t15}.json`, `docs/benchmark/lap_44886ed/lap1–5.json`, `ai_engine/benchmark_mpc_sweep.json` |

`ai_engine/benchmark_real.json` vẫn ở trong Git vì `docker-compose.yml` mount file này làm nguồn dự phòng cho Benchmark Lab.

## Tải về

```sh
sh scripts/fetch_large_files.sh          # tất cả
sh scripts/fetch_large_files.sh data/    # chỉ CSV
```

```powershell
.\scripts\fetch_large_files.ps1 data/
```

Script bỏ qua file đã đúng SHA-256 và từ chối file tải về sai SHA-256. `scripts/test.sh` / `scripts/test.ps1` tự gọi bước `data/` trước khi chạy test backend (CI dùng cùng lệnh).

`app_user_100k.csv` và `vehicle_100k.csv` cũng sinh lại được bằng `python scripts/generate_100k_data.py` (seed 42, khớp byte sau khi bỏ CRLF). Các file `scenario_*` **không** sinh lại khớp với catalog hiện tại (trạm đã đổi ở #83, #103), nên benchmark và test dùng bản trên Release.

## Thêm hoặc đổi một file lớn

1. Tải file mới lên Release mới (`data-assets-v2`, tên asset = đường dẫn thay `/` bằng `__`).
2. Cập nhật SHA-256 trong `scripts/large_files.sha256`, thêm đường dẫn vào `.gitignore`.
3. Đổi tag mặc định trong hai script `fetch_large_files`.

Lưu ý: gỡ khỏi Git chỉ chặn phình thêm; lịch sử cũ vẫn chứa các file này. Viết lại lịch sử (`git filter-repo`) cần force-push lên `main`/`develop` và mọi người clone lại, nên chưa làm.
