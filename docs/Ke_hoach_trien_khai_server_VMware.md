# Kế hoạch triển khai server EV ShareGrid trên VMware

Ngày lập: 15/12/2026. Phạm vi: dựng toàn bộ backend của EV ShareGrid trên một máy ảo Ubuntu chạy bằng VMware trên máy Windows ở nhà, cấp một địa chỉ HTTPS cố định miễn phí để app Android trên điện thoại thật dùng được ở mọi mạng (Wi-Fi bất kỳ, 4G).

## 1. Mục tiêu và điều kiện hoàn thành

- Điện thoại cài APK release, dùng 4G hoặc Wi-Fi khác nhà, đăng nhập và chạy đủ luồng USER, HOST, ADMIN.
- Địa chỉ server cố định, có HTTPS, không cần mua tên miền, không cần mở cổng router.
- Máy Windows khởi động lại thì VM, các container và đường hầm tự chạy lại, không cần thao tác tay.
- DB không mở ra Internet; chỉ cổng 80 của nginx đi qua đường hầm.
- Có sao lưu DB hằng ngày.

Giới hạn đã chấp nhận: máy Windows phải luôn bật và có mạng. Tắt máy, mất điện hoặc mất mạng thì app trên mọi điện thoại mất kết nối cho đến khi máy chạy lại.

## 2. Kiến trúc

```
Điện thoại (Wi-Fi / 4G bất kỳ)
   │  https://evsg.<tailnet>.ts.net
   ▼
Tailscale Funnel (đường hầm ra ngoài, HTTPS, chứng chỉ tự cấp)
   ▼
Máy Windows ── VMware ── VM Ubuntu Server 24.04
                           └─ Docker Compose
                               ├─ web (nginx, cổng 80) ── /api/ ──► backend :8000
                               ├─ backend :8000 ──► ai-engine :8001
                               ├─ worker
                               ├─ catalog-seed (chạy một lần mỗi lần up)
                               └─ postgres/PostGIS :5432 (chỉ trong VM)
```

Vì sao chọn Tailscale Funnel:

| Cách | Tên miền | Địa chỉ cố định | Ghi chú |
|---|---|---|---|
| **Tailscale Funnel** | Không cần | Có (`*.ts.net`) | Miễn phí cho cá nhân, có HTTPS, không mở cổng router |
| Cloudflare Tunnel | Cần tên miền riêng đặt DNS ở Cloudflare | Có | Chuyển sang sau này nếu có tên miền, chỉ cần build lại APK |
| Cloudflare quick tunnel | Không cần | Không (đổi mỗi lần chạy) | Không dùng được cho APK vì địa chỉ ghi cứng lúc build |
| ngrok miễn phí | Không cần | Có | Giới hạn khoảng 1 GB và 20.000 request mỗi tháng, không đủ |
| Mở cổng router + DDNS | Không cần | Có | Nhà mạng hay dùng CGNAT nên dễ không làm được, phải tự lo HTTPS |

Funnel tự kết nối ra ngoài nên card mạng của VM để NAT là đủ. Máy Windows vẫn SSH được vào VM qua mạng NAT của VMware.

## 3. Hiện trạng repo liên quan

Đã kiểm tra trên main `0d12616`:

| Mục | Hiện trạng | Việc cần làm |
|---|---|---|
| Cổng mở ra ngoài | Chỉ `web` mở `80:80`; backend, ai-engine, postgres chỉ nghe `127.0.0.1` | Giữ nguyên, Funnel trỏ vào cổng 80 |
| Proxy API | `nginx/default.conf` chuyển `/api/` vào `backend:8000`; luồng SSE `/api/v1/notifications/stream` đã tắt đệm, timeout 1 giờ | Kiểm tra SSE qua Funnel |
| Địa chỉ API trong app | `lib/data/api.dart` đọc `API_BASE_URL` lúc build; không truyền thì mặc định `http://10.0.2.2:8000` (chỉ dùng được trên máy ảo Android) | Build APK với `--dart-define=API_BASE_URL=https://evsg.<tailnet>.ts.net` |
| Bản web | `Dockerfile.web` build với `API_BASE_URL` rỗng, gọi API cùng nguồn | Giữ nguyên |
| Quyền mạng Android | `INTERNET` chỉ có trong manifest `debug` và `profile`, **không có** trong `android/app/src/main/AndroidManifest.xml` | Đã thêm ở giai đoạn 1; thiếu quyền này APK release không gọi được mạng |
| Nút "Đăng nhập nhanh (Demo)" | `_selectDemo` chỉ điền email, xóa ô mật khẩu | Không lộ mật khẩu; chỉ lộ email demo, chấp nhận được |
| Biến môi trường | `scripts/check-env.sh` bắt buộc `POSTGRES_PASSWORD`, `JWT_SECRET`, `AUTH_PASSWORD_HASHES_JSON`; `ENV` mặc định `production`; production từ chối `DEV_AUTH_BYPASS=1` | Tạo `.env` mới cho server |
| Seed dữ liệu | `catalog-seed` chạy migration, nạp catalog, lịch sử check-in 90 ngày, kịch bản benchmark; chỉ thêm hoặc upsert | Chạy lại mỗi lần `up` là an toàn |

## 4. Các giai đoạn

### Giai đoạn 1. Chỉnh repo (Claude làm, PR vào develop)

1. Thêm `<uses-permission android:name="android.permission.INTERNET"/>` vào `android/app/src/main/AndroidManifest.xml`.
2. Đưa tài liệu này vào repo cùng PR.
3. Chạy `flutter test` và `flutter analyze`; mở PR vào develop; squash khi đủ 3 check xanh; sau đó PR develop → main.

Kết quả: main có đủ thay đổi để build APK release dùng mạng thật.

### Giai đoạn 2. Tạo máy ảo (người dùng làm trên VMware)

| Thông số | Giá trị |
|---|---|
| Hệ điều hành | Ubuntu Server 24.04 LTS, không cài giao diện |
| CPU | 4 vCPU, nên 6 nếu máy còn dư (OR-Tools và benchmark ngốn CPU) |
| RAM | 6–8 GB; máy Windows 16 GB RAM thì cấp 6 GB và tắt Docker Desktop khi chạy server |
| Ổ đĩa | 60 GB |
| Card mạng | NAT |
| Lúc cài | Tick "Install OpenSSH server"; tạo user thường có quyền sudo |

Sau khi cài xong, lấy IP của VM bằng `ip -4 addr` và thử từ Windows: `ssh <user>@<ip-vm>`. Nên đăng nhập bằng SSH key thay cho mật khẩu.

### Giai đoạn 3. Cài stack trên VM (Claude chạy lệnh qua SSH)

1. Cập nhật hệ thống: `sudo apt update && sudo apt full-upgrade -y`.
2. Cài Docker Engine và plugin compose theo hướng dẫn chính thức của Docker cho Ubuntu; thêm user vào nhóm `docker`; bật `sudo systemctl enable --now docker`.
3. Cài `git`, clone repo, checkout `main`.
4. Tạo `.env` mới, **không chép `.env` từ máy Windows**:
   - `POSTGRES_PASSWORD`, `JWT_SECRET`: chuỗi ngẫu nhiên dài.
   - `AUTH_PASSWORD_HASHES_JSON`: sinh bằng `scripts/make_demo_env.py --generate-passwords` (cần cài `backend/requirements.txt` trong một venv, hoặc chạy trong container backend). Mật khẩu in ra một lần, người dùng tự cất giữ.
   - `ENV=production`, `DEV_AUTH_BYPASS=0`.
5. `sh scripts/check-env.sh` phải báo OK.
6. `docker compose up -d --build`. Lần đầu lâu vì image web tải Flutter.
7. Kiểm tra trong VM:
   - `docker compose ps`: các service `healthy`, `catalog-seed` thoát mã 0.
   - `curl -s -o /dev/null -w '%{http_code}' 'http://localhost/api/v1/stations?lat=16.06&lng=108.22'` trả `200`.

### Giai đoạn 4. Chọn nguồn dữ liệu (người dùng quyết định)

| Phương án | Cách làm | Khi nào chọn |
|---|---|---|
| A. Dữ liệu sạch | Để `catalog-seed` tự nạp ở giai đoạn 3 | Muốn server gọn, không mang dữ liệu thử nghiệm |
| B. Chuyển DB hiện tại | Trên Windows: dọn dữ liệu QA trước, rồi `docker compose exec -T postgres sh -c 'pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" -Fc' > evsg.dump`; `scp` lên VM; trên VM chỉ bật `postgres`, rồi `pg_restore --clean --if-exists --no-owner`; sau đó `docker compose up -d` | Muốn giữ nguyên dữ liệu đang demo |

Với phương án B, tài khoản demo dùng mật khẩu theo `AUTH_PASSWORD_HASHES_JSON` của `.env` mới trên server.

### Giai đoạn 5. Địa chỉ công khai bằng Tailscale Funnel

1. Người dùng tạo tài khoản Tailscale (gói Personal miễn phí).
2. Trên VM: cài Tailscale theo hướng dẫn chính thức, `sudo tailscale up`, đặt tên máy `evsg` trong trang quản trị.
3. Trong trang quản trị Tailscale: bật **MagicDNS** và **HTTPS certificates**; cho phép Funnel cho máy này (thuộc tính `funnel` trong policy, CLI sẽ hướng dẫn khi chạy lần đầu).
4. `sudo tailscale funnel --bg 80`. Cú pháp có thể đổi theo phiên bản, kiểm tra `tailscale funnel --help`.
5. `tailscale funnel status` cho địa chỉ dạng `https://evsg.<tailnet>.ts.net`. Bản ghi DNS công khai có thể mất tới khoảng 10 phút.
6. Kiểm tra bằng điện thoại **tắt Wi-Fi, dùng 4G**: mở địa chỉ trên trình duyệt, thấy bản web là thông.

Địa chỉ giữ nguyên chừng nào không đổi tên máy hoặc tên tailnet.

### Giai đoạn 6. Tự chạy lại sau khi khởi động

| Lớp | Cấu hình |
|---|---|
| Container | Đã có `restart: unless-stopped`; dịch vụ `docker` bật cùng hệ thống |
| Đường hầm | `tailscaled` là dịch vụ systemd; Funnel chạy `--bg` được lưu lại sau khởi động lại |
| VM | VMware Workstation: dùng "Configure Auto Start VMs" nếu phiên bản có; nếu không, tạo tác vụ Task Scheduler "At startup" chạy `vmrun -T ws start "<đường dẫn>.vmx" nogui` |
| Windows | Tắt Sleep và Hibernate khi cắm điện; đặt Active hours để Windows Update không khởi động lại giữa giờ dùng |

Kiểm tra: khởi động lại Windows, không đăng nhập thao tác gì, sau vài phút điện thoại dùng 4G vẫn vào được.

### Giai đoạn 7. Build và cài app

```powershell
flutter build apk --release --dart-define=API_BASE_URL=https://evsg.ten-tailnet.ts.net
```

- Sau lệnh flutter, chạy `git checkout -- pubspec.lock` để không mang lệch lockfile vào commit.
- File APK: `build/app/outputs/flutter-apk/app-release.apk`. Gửi file này sang điện thoại và cài.
- Đổi địa chỉ server về sau thì phải build lại và cài lại APK.

### Giai đoạn 8. Nghiệm thu trên điện thoại thật

Thực hiện trên 4G, máy tính ở nhà vẫn bật:

- [ ] USER: đăng ký, thêm xe, bản đồ, đặt lịch, xem kết quả lịch, xác nhận.
- [ ] HOST: đăng ký trạm, thêm cổng, bảo trì cổng, xem lịch và báo cáo.
- [ ] ADMIN: duyệt trạm, biểu giá, giám sát solver, chạy một ca Benchmark Lab nhỏ, dự báo, Audit log.
- [ ] USER: check-in, dừng sạc, nhận thông báo realtime (SSE). Nếu thông báo chỉ đến chậm theo chu kỳ, ghi nhận app đang dùng polling dự phòng.
- [ ] Đổi sang Wi-Fi khác, app vẫn chạy.
- [ ] Khởi động lại Windows, app chạy lại không cần thao tác.

## 5. Vận hành

**Sao lưu hằng ngày** (cron trên VM, giữ 7 bản):

```sh
0 3 * * * cd ~/EV_ShareGrid && docker compose exec -T postgres sh -c 'pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" -Fc' > ~/backup/evsg_$(date +\%F).dump && find ~/backup -name 'evsg_*.dump' -mtime +7 -delete
```

Định kỳ chép thư mục `~/backup` về máy Windows hoặc ổ ngoài; bản sao lưu nằm cùng VM thì mất VM là mất luôn.

**Cập nhật code:** `git pull` rồi `docker compose up -d --build`. `catalog-seed` chạy lại là bình thường. Nếu có thay đổi phía app thì build lại APK.

**Theo dõi:** `docker compose ps`, `docker compose logs --tail 100 backend worker`, màn "Giám sát solver & hàng đợi" của ADMIN.

## 6. Bảo mật

- Chỉ cổng 80 đi qua Funnel. Không mở 5432, 8000, 8001 ra ngoài, không đổi `127.0.0.1:` trong `docker-compose.yml`.
- Bật `ufw` trên VM: mặc định chặn vào, chỉ cho SSH từ mạng nội bộ VMware.
- `.env` của server có bí mật riêng, không commit, không gửi qua chat.
- Muốn xem DB trực tiếp: SSH vào VM rồi `docker compose exec postgres psql`, hoặc cài Tailscale lên máy cá nhân và kết nối qua mạng riêng Tailscale kèm SSH tunnel. Không công khai DB.
- Lộ mật khẩu tài khoản demo thì đổi bằng `scripts/make_demo_env.py --set-password <email>` rồi khởi động lại backend.

## 7. Rủi ro

| Rủi ro | Ảnh hưởng | Cách giảm |
|---|---|---|
| Máy Windows tắt, ngủ, mất điện, mất mạng | App ngừng hoạt động | Tắt Sleep, tự khởi động VM; chấp nhận vì đây là giới hạn của phương án |
| Windows Update tự khởi động lại | Gián đoạn vài phút | Active hours; giai đoạn 6 bảo đảm tự chạy lại |
| SSE bị cắt qua Funnel | Thông báo đến chậm | App có polling dự phòng; kiểm tra ở giai đoạn 8 |
| Tailscale đổi chính sách gói miễn phí | Mất địa chỉ | Chuyển sang Cloudflare Tunnel với tên miền riêng, build lại APK |
| VM hỏng ổ đĩa | Mất dữ liệu | Sao lưu hằng ngày và chép ra ngoài VM |
| Benchmark lớn chiếm CPU | App chậm khi đang chạy Lab | Chạy benchmark lớn ngoài giờ dùng; tăng vCPU nếu cần |

## 8. Phân công và thời gian

Quỹ thời gian khoảng 1 giờ mỗi ngày.

| Giai đoạn | Người làm | Ước lượng |
|---|---|---|
| 1. Chỉnh repo, PR | Claude | 1 buổi |
| 2. Tạo VM, cài Ubuntu | Người dùng | 1 buổi |
| 3–4. Cài stack, dữ liệu | Claude qua SSH; người dùng chọn phương án dữ liệu | 1 buổi |
| 5–6. Tailscale Funnel, tự khởi động | Người dùng tạo tài khoản và bật cấu hình; Claude chạy lệnh | 1 buổi |
| 7–8. Build APK, nghiệm thu | Cả hai | 1 buổi |
| Sao lưu, bảo mật | Claude | Gộp vào buổi cuối |

Tổng khoảng 5 buổi.

## 9. Quay lui

Stack trên Windows giữ nguyên, không bị ảnh hưởng. Nếu server VM có sự cố, build APK debug trỏ lại `http://10.0.2.2:8000` để demo trên máy ảo Android như trước.
