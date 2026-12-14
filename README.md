# EV ShareGrid

EV ShareGrid là nguyên mẫu điều phối sạc xe điện tại Đà Nẵng cho Smart Campus 2026 – ISSCEI. Hệ thống xếp lịch sạc theo cửa sổ đỗ xe, công suất cổng, trần công suất cụm và biểu giá.

Lĩnh vực dự thi là **b) Năng lượng xanh & Giao thông thông minh**. Việc điều phối giờ sạc giúp đánh giá khả năng giảm đỉnh tải và tận dụng khung giờ giá thấp hơn trên hạ tầng hiện có. Ràng buộc công suất chỉ gồm trần cố định của trạm và cụm. Điện mặt trời, tải thiết yếu và thời tiết nằm ngoài phạm vi.

## Trạng thái tích hợp

| Thành phần | Trạng thái hiện tại |
|---|---|
| Flutter | Mọi màn USER, HOST, ADMIN đều gọi API; không còn file dữ liệu mẫu trong `lib/`. Màn dự báo của ADMIN đọc dự báo đã lưu, có nút huấn luyện lại, hiện MAE/RMSE và nhãn REAL/SIMULATED. Phần mô phỏng, ước tính và chưa làm được liệt kê ở mục [Tính năng thật và mô phỏng](#tính-năng-thật-và-mô-phỏng). |
| Backend FastAPI | JWT và phân quyền USER/HOST/ADMIN. `POST /api/v1/requests` ghi request, `outbox_event` và job tối ưu của cụm trong cùng một transaction, rồi trả **202** `{request_id, job_id, status: "QUEUED", feasibility}`. App poll `GET /api/v1/jobs/{job_id}` tới khi job `COMPLETED`, sau đó đọc lịch ở `GET /api/v1/requests/{id}/schedule`. Gửi lại cùng `idempotency_key` và cùng nội dung trả lại đúng phản hồi đầu. Cùng khóa nhưng nội dung khác trả 422 `IDEMPOTENCY_KEY_REUSED`. Khung sạc vượt cửa sổ tối ưu 24 giờ trả 422. Lỗi nghiệp vụ mới có dạng `{"detail": {"code", "message", "details", "suggestions"}}`. CORS mặc định cho hai domain Firebase của dự án, localhost và 127.0.0.1. Dùng `CORS_ORIGINS` cho domain riêng và `CORS_ORIGIN_REGEX` cho mẫu origin bổ sung. |
| Worker | Service `worker` (`python -m backend.worker`) dùng bảng `optimization_job` làm hàng đợi, không dùng Kafka. Worker nhận job bằng `FOR UPDATE SKIP LOCKED` với lease và fencing token, gọi AI Engine rồi commit lịch version mới. Event lỗi được thử lại theo backoff. Mỗi phút worker chạy bảo trì: simulator ghi kWh ước tính của phiên đang mở (`is_simulated`), rồi đóng request DONE, NO_SHOW hoặc hết hạn. Mỗi slot 15 phút worker xếp một job `PERIODIC` cho cụm còn request hoạt động. |
| AI Engine FastAPI | Worker gửi snapshot cụm qua `/ai/optimize`, chạy trong pool tiến trình nạp sẵn OR-Tools. Đường mặc định (từ EV-N07, theo số đo): `MASTER_LP` cố định cổng theo LLF, chia trần cụm thành ngân sách từng trạm, giải các trạm song song (gộp thời gian 30 phút sau 2 giờ đầu). `LP_MPC` (cố định cổng rồi giải công suất bằng GLOP/SCIP) và `MILP_MPC` vẫn chạy được qua `/ai/benchmark`. LLF xét giá điện là nghiệm khởi đầu và đường dự phòng. Danh mục thuật toán: `MILP_MPC`, `LP_MPC`, `MASTER_LP`, `LLF`, `FCFS`, `EDF`, `EQUAL_SHARE`, `ASAP`. `solve_ms` là thời gian thực, `stage_ms` tách từng giai đoạn. Khi đặt lịch, backend gọi `/ai/feasibility` (chờ tối đa 3 giây, lỗi thì bỏ qua) để ước lượng phần xe mới nhận được từ công suất dư và 2–3 phương án khác; request CONFIRMED mang `committed_kwh` để solver ưu tiên giữ cam kết. Dự báo lượt check-in qua `/ai/forecast` và `/ai/forecast/train` (Hourly Mean, Random Forest, XGBoost; MAE/RMSE). [Ca kiểm chuẩn Trang 20](ai_engine/samples/page20_input.json) qua `/ai/optimize` trả `MASTER_LP / FEASIBLE`, chi phí 5.500 đ, thiếu điện 0 kWh, đỉnh 3 kW, ba lần gọi cùng một lịch. `MILP_MPC` chỉ dùng trong Benchmark Lab và bài nhỏ: trên cụm thật 47–142 request nó không giải xong trong 10 s và rơi về LLF (số đo ở [tiến độ GĐ3/GĐ4](docs/tien_do/gd3_gd4.md)). |
| PostgreSQL/PostGIS | [Schema](database/schema_19_tables.sql) gồm 20 bảng: 19 bảng gốc và `audit_log`. Runner migration tạo thêm bảng hạ tầng `schema_migrations`. Thông báo mới phát `pg_notify` để đẩy qua SSE `GET /api/v1/notifications/stream`. |
| Admin Benchmark | `GET /api/v1/admin/benchmark` đọc bảng `benchmark_result`. `POST /api/v1/admin/benchmark/run` chạy kịch bản có `runnable = true` rồi lưu kết quả thật của AI kèm `code_version` và nhãn mô phỏng. Khi bảng còn rỗng, backend trả [báo cáo benchmark](ai_engine/benchmark_real.json) (mount chỉ đọc) với `source = benchmark_real.json`. |

Khi worker tối ưu của AI Engine hết hạn, AI Engine dừng worker đó nếu còn chạy và thử LLF trong tiến trình phục vụ API. Nếu lịch qua kiểm tra, API trả `FALLBACK` kèm `TIME_BUDGET_EXHAUSTED`. Trường hợp này chỉ trả `ERROR` nếu LLF thất bại hoặc lịch không qua kiểm tra. [Hành vi của AI Engine](ai_engine/README.md#gọi-api-bằng-curl-bash)

```mermaid
flowchart LR
    U["Flutter Web / Mobile"] -->|"JWT, REST, SSE"| B["Backend FastAPI · 8000"]
    B <-->|"Request, outbox, job QUEUED, lịch 15 phút"| D[("PostgreSQL / PostGIS · 20 bảng")]
    W["Worker · SKIP LOCKED"] <-->|"Claim job, commit lịch version mới"| D
    W -->|"POST /ai/optimize · snapshot cụm"| A["AI Engine FastAPI · 8001"]
    A -->|"Lịch, KPI, trạng thái solver"| W
    D -->|"pg_notify → SSE thông báo"| B
    R["benchmark_real.json"] -->|"Mount chỉ đọc"| B
```

### Tính năng thật và mô phỏng

Cột "Thật" nghĩa là màn hình đọc và ghi dữ liệu qua API vào PostgreSQL. Cột "Mô phỏng / ước tính" là phần giao diện gắn nhãn **Mô phỏng**, **Ước tính** hoặc **Thử nghiệm**.

| Vai trò | Thật | Mô phỏng / ước tính | Chưa có |
|---|---|---|---|
| USER | Đăng nhập email, garage (biển số chuẩn hóa), bản đồ lọc loại xe/đầu nối/giờ mở/khoảng cách, chi tiết trạm và biểu giá cụm, đặt lịch 202 + polling job, gợi ý giờ/trạm khi 422, kết quả lịch (trạng thái solver, cổng, Gantt 15 phút, shortfall, chi phí, tiết kiệm so với Sạc ngay, version), xác nhận lịch kèm cam kết năng lượng, hủy và đặt lại, thông báo SSE (rơi về polling) có diff lịch cũ → mới, sạc không đặt trước bằng mã trạm | Tiến độ phiên sạc (kWh và % pin do simulator tính), các nút Check-in / Báo trễ / Dừng / Hoàn tất (không điều khiển trạm thật), ETA hàng chờ walk-in, khoảng cách tính từ trung tâm Đà Nẵng | Đăng nhập Google, quét QR, GPS |
| HOST | Đăng ký và sửa trạm (chờ ADMIN duyệt), quản lý cổng, bảo trì cổng hoặc cả trạm kèm giờ dự kiến (tái tối ưu cụm), lịch tại trạm, báo cáo tháng và tải CSV | Đỉnh kW trong báo cáo lấy từ lịch, không phải số đo | Phí dịch vụ trong báo cáo (`null` cho tới khi chốt cách tính) |
| ADMIN | Tạo/sửa cụm và trần công suất, duyệt/gỡ duyệt/từ chối/khóa/mở khóa trạm, sửa biểu giá (kiểm tra không hở, không chồng), giám sát `optimization_job` và `optimization_run`, audit log có lọc và phân trang, Benchmark Lab chạy kịch bản và lưu `benchmark_result` | Dữ liệu benchmark là kịch bản mô phỏng; màn Dự báo dùng `HOURLY_MEAN` gắn nhãn Thử nghiệm | Áp giá ngày lễ (`HOLIDAY` lưu được nhưng chưa dùng), 6 kịch bản seed chỉ có mô tả nên chưa chạy được, biểu đồ hàng đợi theo thời gian |

Chưa có phép đo nào cho 10.000 người dùng đồng thời. Phần chịu tải 10.000 người dùng đã được bỏ khỏi phạm vi đợt hoàn thiện này (quyết định ngày 14/12/2026); con số 10.000 trong báo cáo thiết kế là yêu cầu chưa kiểm chứng. Không có adapter OCPP, nên hệ thống không gửi lệnh tới trạm thật.

## Deployment

### A. Ubuntu + Nginx + Cloudflare Quick Tunnel

Trên server mới, từ thư mục gốc repo:

```sh
cp .env.example .env
# Điền POSTGRES_PASSWORD, JWT_SECRET và AUTH_PASSWORD_HASHES_JSON theo .env.example.
./scripts/check-env.sh
CODE_VERSION=$(git rev-parse --short=12 HEAD) docker compose up -d --build
docker compose ps -a
```

Stack gồm `postgres`, `ai-engine`, `catalog-seed` (áp migration rồi nạp catalog, thoát mã 0), `backend`, `worker` và `web`. Nếu thiếu `worker`, đặt lịch vẫn nhận 202 nhưng job đứng ở `QUEUED`. Chạy nhiều bản worker bằng `docker compose up -d --scale worker=2`.

Backend chạy qua `python -m backend.serve`: số tiến trình uvicorn bằng số nhân CPU dùng được (tối đa 8), đặt riêng bằng biến `BACKEND_PROCESSES` trong `.env`. Các tiến trình chia đều ngân sách kết nối `BACKEND_DB_POOL_TOTAL` (mặc định 64); PostgreSQL mở tối đa `POSTGRES_MAX_CONNECTIONS` (mặc định 200). Giới hạn thử đăng nhập chia theo số tiến trình nên tổng vẫn 20 lần/tài khoản/IP/phút. Khi hủy request đụng khóa với lượt ghi lịch, backend thử lại tối đa 3 lần; vẫn không được thì trả 503 `DATABASE_BUSY` kèm `Retry-After: 1`.

File `ai_engine/benchmark_real.json` đã có trong Git và được backend mount chỉ đọc. Với server đã cấu hình, giữ `.env` hiện tại. Mở `http://localhost` và chạy trên cùng máy Ubuntu (đã cài `cloudflared`):

```sh
cloudflared tunnel --url http://127.0.0.1:80
```

Mở URL HTTPS mà tunnel in ra. Để trống `API_BASE_URL` khi build để trình duyệt gọi `/api/v1/...` cùng origin. Nginx phục vụ Flutter và chuyển nguyên đường dẫn API tới FastAPI. Cổng 8000, 8001 và 5432 chỉ bind vào loopback cho công cụ local.

### B. Firebase Hosting + API_BASE_URL

Triển khai backend qua một origin HTTPS mà trình duyệt truy cập được. Trong GitHub Settings → Secrets and variables → Actions, đặt hai repository variables `FIREBASE_PROJECT_ID` và `API_BASE_URL` (chỉ origin, không thêm `/api`), cùng repository secret `FIREBASE_SERVICE_ACCOUNT`. Hosting site trong `firebase.json` phải thuộc project này. Push vào `main` hoặc chạy workflow **Deploy Firebase Hosting** thủ công. Khi thiếu một trong ba mục cấu hình, workflow ghi thông báo và bỏ qua build/deploy. Nếu URL backend thay đổi, build và deploy lại. Để deploy thủ công:

```sh
flutter pub get
flutter build web --release --dart-define="API_BASE_URL=$API_BASE_URL"
firebase deploy --only hosting --project "$FIREBASE_PROJECT_ID"
```

Đặt hai biến trong shell trước khi chạy. Firebase rewrite các đường dẫn giao diện về `index.html`; các request API đi trực tiếp đến origin HTTPS đã cấu hình.

## Chạy demo cục bộ bằng Docker Compose

Bản chấm chạy **cục bộ trên Windows** với Docker Desktop, Flutter, Chrome và file `.env`. Nginx và Firebase không cần cho bản demo này.

Nếu Python local chưa có [thư viện backend](backend/requirements.txt), cài bằng `python -m pip install -r backend/requirements.txt`. Mở terminal tại thư mục gốc rồi chạy [script tạo môi trường](scripts/make_demo_env.py):

```sh
python scripts/make_demo_env.py
```

Script sinh cấu hình PostgreSQL và JWT, hỏi mật khẩu ẩn rồi ghi hash vào `.env`. Dùng `--generate-passwords` nếu muốn script sinh và in mật khẩu demo một lần. Đổi mật khẩu một tài khoản demo bằng `python scripts/make_demo_env.py --set-password user1@sharegrid.vn` (script sao lưu `.env` cũ ra `.env.bak`). Git bỏ qua `.env`. Giữ `.env` đã dùng để khởi tạo volume PostgreSQL hiện có vì tạo mật khẩu mới trong file không đổi mật khẩu của DB.

Script nạp catalog tạo các tài khoản sau. Dùng mật khẩu đã chọn hoặc do script tạo lúc chuẩn bị `.env`.

| Vai trò | Email demo |
|---|---|
| USER | `user1@sharegrid.vn` |
| HOST | `host1@sharegrid.vn` |
| ADMIN | `admin@sharegrid.vn` |

Nút demo chỉ điền email. Nhập mật khẩu bằng tay trên màn đăng nhập. Trình duyệt khôi phục JWT và xác thực lại qua `/api/v1/auth/me` khi tải lại trang. Đăng xuất hoặc HTTP 401 sẽ xóa phiên đã lưu.

- Chạy `.\scripts\demo.ps1` trong PowerShell và mở [http://localhost:7357](http://localhost:7357) khi Flutter sẵn sàng.
- Script chờ PostgreSQL, AI Engine và backend healthy, kiểm tra worker đang chạy và catalog nạp xong, rồi lấy cổng backend từ Compose.
- Nếu đã build image, dùng `.\scripts\demo.ps1 -SkipBuild`. Nếu cổng Flutter đang bận, dùng `.\scripts\demo.ps1 -Port 7358`.
- Sau `git pull` hoặc khi đổi nhánh, chạy `.\scripts\demo.ps1` để Compose build lại image. Image backend cũ có thể thiếu `/api/v1/requests/me` và làm các màn lịch sạc báo 404.
- Để dừng, nhấn `q` trong terminal Flutter và chạy `.\scripts\demo-stop.ps1`. Dữ liệu PostgreSQL được giữ nguyên.

### Migration trên volume PostgreSQL cũ

`schema_19_tables.sql` (tên file giữ nguyên, nay gồm 20 bảng) chỉ chạy khi volume còn trống. Thay đổi schema về sau nằm trong `database/migrations/NNN_<mô tả>.sql` và được runner `backend/migrations.py` áp tự động: service `catalog-seed` chạy `python -m backend.migrations` trước khi nạp catalog, nên `docker compose up` (hoặc `.\scripts\demo.ps1`) cập nhật volume cũ mà không cần xóa dữ liệu. Runner ghi file đã áp vào bảng `schema_migrations`; chạy lại không đổi gì.

Chạy tay sau khi build lại image: `docker compose run --rm catalog-seed python -m backend.migrations`.

Thêm migration mới: sửa `schema_19_tables.sql` cho DB mới và thêm file kế tiếp trong `database/migrations/`. File không chứa `BEGIN`/`COMMIT` (runner bọc cả lượt trong một transaction) và phải chạy được trên DB đã có sẵn thay đổi (`IF NOT EXISTS`…). Harness test áp migration vào DB mẫu trước khi clone cho từng test.

Từ EV-N06, volume cũ cũng cần [migration 003](database/migrations/003_booking_guarantee.sql): thêm `committed_kwh`, `commit_until`, `hourly_rounding` vào `charging_request` và trigger xóa cam kết khi sửa giờ/SOC. Thiếu migration này thì đặt lịch và tối ưu cụm báo lỗi cột không tồn tại. Runner ở trên tự áp file này như mọi migration khác; chạy lại được nhiều lần.

### Cập nhật biểu giá trên volume PostgreSQL cũ

Schema mới được nạp tự động khi tạo DB trống. Với volume đã có dữ liệu, chạy đoạn SQL sau trong DB `ev_sharegrid` trước khi seed lại.

```sql
BEGIN;
ALTER TABLE tariff_window
  DROP CONSTRAINT IF EXISTS tariff_window_day_type_check,
  ADD CONSTRAINT tariff_window_day_type_check
    CHECK (day_type IN ('WEEKDAY', 'WEEKEND', 'HOLIDAY', 'MON_SAT', 'SUNDAY'));
COMMIT;
```

Sau đó dùng hai lệnh dưới đây nếu chỉ muốn nạp biểu giá. Các khung cũ được giữ làm lịch sử và phục vụ fallback. Để hoàn tác trên DB đã có lịch sử, gỡ các dòng `MON_SAT` và `SUNDAY` của cụm demo 1–4 có `valid_from = '2026-11-01'` và `source_ref` đúng giá trị trong [script seed](scripts/import_catalog.py).

```sh
docker compose build catalog-seed
docker compose run --rm --no-deps catalog-seed python scripts/import_catalog.py --tariffs-only
```

Đăng nhập bằng tài khoản USER để đặt lịch và xem các slot sạc. Đăng nhập bằng ADMIN để xem báo cáo tại `/admin/benchmark`. API đọc lịch trả trạng thái yêu cầu, các slot sạc và, khi đã có kết quả tối ưu, các trường `solver_status`, `algorithm`, `solve_ms` và `explanation`.

## Benchmark thực đo

Benchmark EV-N07 đo lại ngày 14/12/2026 tại `code_version` `68503e4`, tức `develop` sau đợt hoàn thiện, cùng cây mã đang chạy. Lượt đo gồm 22 kịch bản **mô phỏng** theo tỷ lệ cầu/cung R trong `data/benchmark/manifest.json`: R 0,5–1,2 × Overnight/Workplace/Hot-spot, seed 42–44, bãi Hướng B 901/904, mỗi kịch bản 47–583 request. Biểu giá TOU EVN (1.620/2.700/4.212 đ/kWh) là kịch bản chính, FLAT 2.700 đ/kWh chỉ để so độ nhạy. Kết quả đầy đủ nằm trong [benchmark_real.json](ai_engine/benchmark_real.json), cũng là file màn Benchmark Lab hiển thị khi bảng `benchmark_result` còn trống. Bảng chi tiết và cách chạy lại: [README AI Engine](ai_engine/README.md#benchmark-ev-n07-trên-kịch-bản-tỷ-lệ-cầucung-r-số-đo-thật-dữ-liệu-mô-phỏng). Máy đo: Intel Core i5-13420H, Docker Desktop 8 CPU/7,5 GiB, có máy ảo Android chạy nền.

Tổng 22 kịch bản, TOU:

| Thuật toán | Thiếu (kWh) | Cấp (kWh) | Giá bình quân (đ/kWh) | Vượt trần | FALLBACK (lượt cụm) |
|---|---:|---:|---:|---:|---:|
| MASTER_LP (mặc định) | 21.884,7 | 114.334,2 | 2.813 | 0 | 4/34 |
| LP_MPC | 22.023,6 | 114.195,2 | 2.863 | 0 | 9/34 |
| MILP_MPC | 34.750,1 | 101.468,8 | 2.770 | 0 | 30/34 |
| LLF (xét giá, EV-N04) | 36.069,2 | 100.149,7 | 2.750 | 0 | 0/34 |
| LLF cũ (trước EV-N04) | 36.077,6 | 100.141,3 | 3.159 | 0 | 0/34 |
| EDF | 41.905,0 | 94.313,9 | 3.199 | 0 | 0/34 |
| FCFS | 43.031,4 | 93.187,5 | 3.157 | 0 | 0/34 |
| EQUAL_SHARE | 43.176,6 | 93.042,2 | 3.148 | 0 | 0/34 |
| ASAP (mốc, không điều phối) | 39.110,8 | 97.108,1 | 3.411 | 419 | 0/34 |

- So với ASAP (Sạc ngay), MASTER_LP thiếu ít hơn 44,0 % (21.885 so với 39.111 kWh) và trả giá bình quân thấp hơn 17,5 %. MASTER_LP không vượt trần, còn ASAP vượt ở 419 slot. MASTER_LP cũng cấp nhiều hơn FCFS 22,7 %.
- MASTER_LP và LP_MPC ngang nhau về thiếu hụt. Trên 68 lượt cụm (TOU và FLAT), MASTER_LP thiếu ít hơn ở 26 lượt, LP_MPC ít hơn ở 23 lượt, còn 19 lượt chênh dưới 1 kWh. MASTER_LP giải nhanh hơn (309 so với 488 s tổng) và ít FALLBACK hơn, nên vẫn là đường mặc định. Đo lặp 5 lần cho cùng kết luận: [báo cáo bước cuối](docs/tien_do/buoc_cuoi.md#đo-lặp-master_lp-và-lp_mpc--chốt-đường-mặc-định).
- MILP_MPC rơi về LLF ở 30/34 lượt cụm TOU, trong đó 26 lượt vì hết thời gian giải (`TIME_BUDGET_EXHAUSTED`). MASTER_LP chỉ trả `FALLBACK` (`SEED_NOT_IMPROVED`) ở 4/34 lượt; cụm chậm nhất của nó mất 8,3 s.
- Số của MILP/LP thay đổi giữa các lần đo vì phụ thuộc thời gian giải. Ví dụ, lượt đo trên `0ffd392` cùng ngày (mục dưới) cho thiếu 20.809 kWh với MASTER_LP và 20.108 kWh với LP_MPC.
- Thông lượng: với 10.000 request (`LLF_THROUGHPUT_ONLY`, đo lại 14/12), LLF giải trong 1.279 ms tổng hai cụm, 0 vượt trần. **Chưa có số đo nào chứng minh đạt 10.000 người dùng đồng thời.**

### Benchmark sau đợt hoàn thiện (14/12/2026)

Mục này so lượt đo trên `0ffd392` với lượt đo trước đợt sửa, hai lượt chạy cùng điều kiện. Cây mã `0ffd392` giống `develop` 58c4db8. Lượt đo trước đợt sửa nằm trong `docs/benchmark/benchmark_before.json` (98b307d). Cả hai lượt dùng 22 kịch bản `data/benchmark/manifest.json` × TOU/FLAT, seed 42, cùng máy i5-13420H. Kết quả đầy đủ: [benchmark_final.json](docs/benchmark/benchmark_final.json). Phân tích: [báo cáo bước cuối](docs/tien_do/buoc_cuoi.md). Dữ liệu **mô phỏng**.

Tổng 22 kịch bản, TOU:

| Thuật toán | Thiếu trước (kWh) | Thiếu sau (kWh) | Giá bình quân sau (đ/kWh) | Vượt trần |
|---|---:|---:|---:|---:|
| MASTER_LP (mặc định) | 23.213,6 | 20.809,4 | 2.818 | 0 |
| LP_MPC | 31.197,1 | 20.108,2 | 2.877 | 0 |
| MILP_MPC | 35.081,5 | 34.547,7 | 2.772 | 0 |
| LLF | 36.069,2 | 36.069,2 | 2.750 | 0 |
| FCFS | 43.031,4 | 43.031,4 | 3.157 | 0 |
| ASAP (mốc, không điều phối) | 39.110,8 | 39.110,8 | 3.411 | 419 |

- Bảng trên là lượt chạy chung 8 thuật toán. Đo lặp 5 lần riêng MASTER_LP và LP_MPC (điều kiện như vận hành thật): thiếu 19.835 ± 92 so với 19.880 ± 26 kWh, tức ngang nhau. MASTER_LP giải nhanh hơn 40 % (144 so với 238 s), rẻ hơn (2.821 so với 2.873 đ/kWh) và ít FALLBACK hơn, nên vẫn là đường mặc định. Chi tiết: [báo cáo bước cuối](docs/tien_do/buoc_cuoi.md#đo-lặp-master_lp-và-lp_mpc--chốt-đường-mặc-định).
- MASTER_LP trả `FALLBACK` ở 5/34 lượt cụm, ở những cụm không vượt được nghiệm LLF; trước đợt sửa các cụm này vẫn mang nhãn FEASIBLE. MILP_MPC rơi về LLF ở 28/34 lượt cụm.

## Liên hệ chủ đề WEFE (Smart Campus 2026)

Trong trụ cột **Năng lượng xanh và Giao thông thông minh**, lịch sạc là một phụ tải có thể điều phối dưới trần công suất cố định. Trên cùng 22 kịch bản mô phỏng (TOU, lượt đo `68503e4`):

- **Dời giờ sạc theo giá**: LLF xét giá trả bình quân 2.750 đ/kWh, còn LLF cũ trả 3.159 đ/kWh (−12,9 %), với cùng lượng điện thiếu (36.069 so với 36.078 kWh). Ngày 11/12/2026 người dùng xác nhận bãi tính tiền theo biểu giá sạc xe điện theo khung giờ của EVN, nên đây là khoản tiết kiệm của kịch bản chính. Với giá phẳng, chỉ dùng để so độ nhạy, mọi thuật toán trả như nhau.
- **Chia trần cụm/trạm**: MASTER_LP cấp nhiều hơn FCFS 22,7 % (114.334 so với 93.188 kWh) mà không vượt trần, còn ASAP vượt trần ở 419 slot.

Đây là kết quả **mô phỏng** trên catalog trạm khảo sát + bãi mẫu SIMULATED ở Đà Nẵng. Chưa có dữ liệu phát điện theo giờ hoặc hệ số phát thải xác minh, nên không quy đổi sang lượng phát thải.

## Kiểm thử tự động

### Test Python trong Docker (một lệnh)

Chạy toàn bộ test backend + AI Engine trong container, kèm PostgreSQL/PostGIS thật (`postgis/postgis:15-3.3` áp `database/schema_19_tables.sql` và mọi migration). Chỉ cần Docker, không cài package Python lên máy.

| Hệ điều hành | Lệnh tại thư mục gốc |
|---|---|
| Windows (PowerShell) | `.\scripts\test.ps1` |
| Linux/macOS/Git Bash | `sh scripts/test.sh` |

- Chạy riêng một phần: `sh scripts/test.sh backend backend/tests -q` hoặc `sh scripts/test.sh ai`. Tham số pytest đặt sau tên phần, ví dụ `sh scripts/test.sh backend backend/tests/test_db_harness.py -q`. Khi chỉ truyền `-q` sau `backend`, pytest gom cả `ai_engine/tests`, nên luôn ghi rõ `backend/tests`.
- Harness dùng [docker-compose.test.yml](docker-compose.test.yml): không publish cổng ra host, tên project compose suy từ tên thư mục (`evsg-test-<thư mục>`, ghi đè bằng `EVSG_TEST_PROJECT`), nên nhiều worktree chạy song song được. Dữ liệu DB nằm trên tmpfs và bị xóa khi lệnh kết thúc.
- 9 case kiểm chứng (CLAUDE.md §9) trong [test_verification_cases.py](backend/tests/test_verification_cases.py) gọi AI Engine thật qua service `ai-engine` của harness.
- Test tích hợp DB dùng fixture `pg_database_url` hoặc `db_conn` trong [backend/tests/conftest.py](backend/tests/conftest.py): mỗi test nhận một database sạch clone từ schema, `backend.db.connect()` trỏ vào database đó. Ngoài harness (không có `TEST_DATABASE_URL`), các test này được bỏ qua.
- CI: job `python` trong [pr-check.yml](.github/workflows/pr-check.yml) chạy cùng lệnh `sh scripts/test.sh`.

### Flutter

```sh
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

Luồng ba vai trò có widget test qua toàn bộ app (router + màn hình, HTTP giả):

| Luồng | File test |
|---|---|
| USER đặt lịch, polling job, 422 có gợi ý, gửi lại cùng khóa | [booking_flow_test.dart](test/booking_flow_test.dart) |
| USER check-in, báo trễ, dừng sạc | [session_lifecycle_test.dart](test/session_lifecycle_test.dart) |
| HOST đăng ký trạm, bảo trì cổng | [portal_flow_test.dart](test/portal_flow_test.dart) |
| HOST sửa trạm, bảo trì cả trạm, báo cáo tháng | [host_portal_test.dart](test/host_portal_test.dart) |
| ADMIN từ chối/khóa/mở khóa trạm, tạo cụm, audit log | [admin_portal_test.dart](test/admin_portal_test.dart) |
| ADMIN sửa biểu giá, USER thấy giá mới | [admin_tariff_editor_test.dart](test/admin_tariff_editor_test.dart) |
| HOST đăng ký trạm → ADMIN duyệt → USER thấy trạm trên bản đồ; gỡ duyệt; trạm thiếu tọa độ không duyệt được | [three_role_flow_test.dart](test/three_role_flow_test.dart) |

### Kết quả chạy ngày 14/12/2026

Chạy trên Windows 11, Docker Desktop, cây mã `develop` 58c4db8. Chi tiết ở [báo cáo bước cuối](docs/tien_do/buoc_cuoi.md).

| Thành phần | Lệnh | Kết quả |
|---|---|---:|
| Backend | `sh scripts/test.sh` hoặc `.\scripts\test.ps1` (phần `backend-tests`) | 501 đạt |
| AI Engine | `sh scripts/test.sh` hoặc `.\scripts\test.ps1` (phần `ai-tests`) | 496 đạt |
| Flutter | `flutter test` | 323 đạt |

9 case kiểm chứng (CLAUDE.md §9) đạt 9/9, kể cả `test_solver_timeout` (đỏ ở lần chạy 11/12/2026). `dart format` không đổi file nào và `flutter analyze` báo `No issues found!` (hook pre-commit).

### Lệnh trong README đã chạy thử (11/12/2026)

| Lệnh | Kết quả |
|---|---|
| `python scripts/make_demo_env.py --generate-passwords`, `./scripts/check-env.sh` | Tạo `.env`, kiểm tra đạt |
| `docker compose up -d --build` (các service `postgres ai-engine catalog-seed backend worker`, volume mới) | Đủ service healthy/running, `catalog-seed` thoát mã 0. Chạy kèm file override bỏ cổng cố định vì máy đang chạy một demo khác. |
| Đặt lịch qua API trên stack đó (`POST /requests` → 202, `GET /jobs/{id}` → `COMPLETED`, `GET /requests/{id}/schedule` → `SCHEDULED`) | Đạt. Gửi lại cùng khóa trả cùng `request_id`. |
| `docker compose up -d --scale worker=2` | Hai worker chạy |
| `docker compose run --rm catalog-seed python -m backend.migrations` | "Schema đã cập nhật, không có migration mới." |
| `docker compose run --rm --no-deps catalog-seed python scripts/import_catalog.py --tariffs-only` | Nạp 24 khung biểu giá |
| `sh scripts/test.sh`, `.\scripts\test.ps1`, các lệnh Flutter ở trên | Lúc 11/12 cả hai script thoát mã 1 vì một test đỏ; lần chạy 14/12 xem bảng kết quả ở trên (thoát mã 0). |
| `flutter build web --release --dart-define=API_BASE_URL=…` | Build xong `build/web` |

Chưa chạy thử: `.\scripts\demo.ps1` và `.\scripts\demo-stop.ps1` (cần cổng cố định 8000/8001/5432 đang bận, mới kiểm cú pháp PowerShell), service `web` (Nginx, cổng 80), `cloudflared`, `firebase deploy` (cần tài khoản Firebase), `python -m ai_engine.scripts.benchmark_real` (bảng benchmark giữ nguyên số đo cũ).

## Giới hạn đã biết và nguồn dữ liệu

- Catalog có **19 mẫu xe** và hai lớp dữ liệu trạm (EV-A02, 11/12/2026), nạp bằng `scripts/import_catalog.py`:
  - **`SURVEY_RAW`** ([trạm](data/catalog/survey_raw_stations.csv), [cổng niêm yết](data/catalog/survey_raw_ports.csv)): 107 trạm khảo sát, ô không có căn cứ để trống. 15 trạm Đợt 1 và 76 trạm Đợt 2–3 đã tra lại từng trang nguồn ngày 11/12/2026 (Đợt 2–3: [kết quả tra](data/catalog/tra_cuu_dot2_dot3_2026-12-11.csv), 8 trạm không tra được vì link Google Maps không có dữ liệu hoặc không có trên trang); mức tin cậy hiện là **niêm yết**, chưa có trạm nào xác nhận tại chỗ hoặc qua nhà vận hành.
  - **`DEMO_SEED`**, mọi dòng `SIMULATED`: (1) [cổng giả định](data/catalog/demo_seed_ports.csv) cho 15 trạm Đợt 1 và 10 trạm Đợt 2–3 đủ điều kiện, [phân chủ trạm và duyệt demo](data/catalog/demo_seed_station_overrides.csv), 4 [bãi mẫu](data/catalog/demo_seed_stations.csv) có trong CSV để benchmark dùng (3 bãi giờ hành chính 06:00–22:00, 1 bãi chung cư 24h, trong đó có "Bãi xe Campus mẫu (Mô phỏng)" cho định vị điều phối bãi dùng chung), mỗi dòng có cột `ly_do_gia_dinh`; (2) trạm demo chỉ nạp vào DB và HOST demo `host2`–`host4` trong [`scripts/demo_seed.py`](scripts/demo_seed.py).
  - Một cổng = **một chỗ sạc được một xe cùng lúc**. Nguồn niêm yết chỉ đếm "cổng sạc", chưa cho biết số xe sạc cùng lúc, nên cổng của 25 trạm khảo sát đang hoạt động là cấu hình `SIMULATED` theo số niêm yết; trang chỉ ghi kW (EV MAP) thì giả định 1 cổng CCS2. Ổ cắm thông thường 3,5 kW được giả định là ổ xe máy (`AC_HOME`, bật/tắt 1,0 kW). Benchmark EV-N07 dùng giả định: mỗi cổng được tính đủ công suất niêm yết; trụ 2 cổng ngoài thực tế có thể chia công suất giữa 2 xe. Trụ VinFast thường sạc được 2 xe cùng lúc, nhưng nguồn đếm theo cổng (đầu sạc) nên vẫn là 1 cổng = 1 xe.
  - Catalog CSV có **29 trạm `ACTIVE`** (15 Đợt 1 + 10 Đợt 2–3 kích hoạt ngày 12/12/2026 + 4 bãi mẫu), **642 cổng** (cụm 1: 442, cụm 2: 200), trong đó 270 cổng `AC_HOME` cho xe máy. 25 trạm khảo sát này có `verified=True` theo nghĩa **ADMIN duyệt cho demo**; độ tin cậy thật nằm ở cột `field_sources`. 82 trạm còn lại `PENDING`, chưa có cổng. Trạm Hội An/Điện Bàn (16–19, 24) đang thuộc cụm 1 theo quy tắc gán cụm hiện tại.
  - `station_power_kw` không suy từ kW một cổng: thiếu số liệu toàn trạm thì bằng tổng kW cổng (nhãn `ASSUMED`), trần cụm vẫn giới hạn. Trạm thiếu giờ mở cửa được giả định 24h (nhãn `ASSUMED`).
  - Nhãn nguồn từng thông số ([migration 340](database/migrations/340_field_sources.sql)): cột `charging_station.field_sources` (ví dụ `{"station_power_kw": "ASSUMED", "open_hours": "NIEM_YET", "ports": "SIMULATED"}`), `port.source_type` (REAL/SURVEY/SIMULATED) và `grid_cluster.grid_limit_source` (`CONFIG`: trần cụm do dự án cấu hình). API trạm trả các nhãn này; web ADMIN (duyệt trạm, cụm) và HOST (trạm, cổng) hiện huy hiệu **Xác nhận / Niêm yết / Giả định / Mô phỏng** và **Cấu hình** cho trần cụm. Trạm HOST tự đăng ký mang nhãn Xác nhận (chủ trạm khai).
  - Dựng lại hai bảng nguồn: `python scripts/build_catalog_sources.py`. Chỉ xuất CSV không nạp DB: `python scripts/import_catalog.py --csv-only`. Ô kiểu ngày trong cột số (lỗi 7.2 → 07/02 khi dán vào Excel) làm import dừng và báo dòng lỗi.
- Tọa độ tham khảo chưa được xác minh thực địa. Cột `qa_notes` trong Excel vẫn giữ ghi chú cũ về tọa độ thiếu và có thể khác dữ liệu hiện tại.
- Cửa sổ tối ưu dài **24 giờ**, gồm 96 slot 15 phút tính từ mốc 15 phút ngay trước hoặc bằng thời điểm lập snapshot. Toàn bộ khung sạc phải nằm trong cửa sổ này. Lịch vượt mốc kết thúc nhận HTTP 422 trước bước ghi yêu cầu.
- Cụm demo **1–4** dùng giả định hạ áp `UP_TO_1KV`. Giá trước VAT từ 01/11/2026 là **1.620 / 2.700 / 4.212 đ/kWh** theo thứ tự thấp điểm, bình thường và cao điểm. Theo giờ Việt Nam, thấp điểm là 00:00–06:00 mỗi ngày. `MON_SAT` (thứ Hai đến thứ Bảy) có cao điểm từ 17:30 đến 22:30, các giờ còn lại là bình thường. `SUNDAY` (Chủ nhật) dùng giá bình thường từ 06:00 đến 24:00. Backend dùng `WEEKDAY` hoặc `WEEKEND` khi thiếu biểu giá EVN có hiệu lực cho ngày cần tính. Cấp điện áp và hợp đồng tại điểm đo cần được xác minh trước khi áp dụng ngoài demo. Theo [EV-A01](docs/EV_A01_xac_minh.md): khung giờ đã đối chiếu bản gốc QĐ 963/QĐ-BCT; đơn giá theo QĐ 2892/QĐ-BCT mới có nguồn báo chí, chưa đối chiếu phụ lục gốc. [Biểu giá đã nạp](data/tariff_window_cleaned.csv) · [Khung giờ của EVN](https://evn.com.vn/d/vi-VN/news/Ap-dung-bieu-gia-ban-le-dien-rieng-cho-sac-xe-dien-60-3557-510231)
- AI Engine mặc định dùng `HOURLY_MEAN` cho cụm có dưới 336 giờ quan sát (14 ngày) hoặc chưa có mô hình đã huấn luyện phù hợp.
- Bảng KPI ở mục Benchmark thực đo lấy từ báo cáo JSON của AI Engine. Kết quả chạy từ Benchmark Lab được lưu riêng trong bảng `benchmark_result`.
- Cụm 3 (Hà Nội) và cụm 4 (TP.HCM) chưa có trạm khảo sát nào đủ điều kiện nhận sạc; trạm đặt được ở hai cụm này là trạm demo `SIMULATED` của `scripts/demo_seed.py`.
- Dự báo đếm **lượt check-in thực tế** (mỗi request một lần theo giờ phiên sạc đầu tiên, giờ trống điền 0). Chưa có MAE/RMSE trên lượt check-in thật; số đo hiện có là trên dữ liệu mô phỏng và mang nhãn SIMULATED.

## Ảnh chụp màn hình

| Màn hình | Ảnh |
|---|---|
| Đăng nhập | Chờ bổ sung |
| Bản đồ trạm sạc | Chờ bổ sung |
| Đặt lịch bằng AI | Chờ bổ sung |
| Admin Benchmark | Chờ bổ sung |

**Video demo** — TODO(demo) thêm URL video sau khi quay.

## Checklist nộp Smart Campus 2026

- [x] Có báo cáo benchmark tái lập, ghi rõ thuật toán thực chạy, fallback và phạm vi so sánh.
- [x] Ghi số lượng test đã chạy và cách chạy demo cục bộ.
- [ ] Đối chiếu biểu mẫu, hạn nộp và trường bắt buộc trên cổng ISSCEI.
- [ ] Chuẩn bị slide, ảnh màn hình và video demo dự phòng.
- [ ] Đối chiếu tọa độ tham khảo ngoài thực địa.

## Tài liệu và quy trình

- [CLAUDE.md](CLAUDE.md) mô tả nghiệp vụ và phạm vi hệ thống.
- [AGENTS.md](AGENTS.md) và [git.md](git.md) mô tả cấu trúc repo và quy ước Git.
- [README của AI Engine](ai_engine/README.md) có hướng dẫn chạy riêng và phân tích benchmark theo cụm.
- [Workflow kiểm tra PR](.github/workflows/pr-check.yml) mô tả các bước kiểm tra tự động.
