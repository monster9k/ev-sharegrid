# EV ShareGrid AI Engine

Service HTTP JSON điều phối sạc theo slot 15 phút và dự báo lượt xe theo giờ. Chạy các lệnh từ thư mục **chứa** `ai_engine/`. Kiểm thử ngoài Docker dùng Python 3.12. Image Docker dùng Python 3.13.

## Cài và chạy

```sh
python -m venv .venv
# Bash: source .venv/bin/activate
# PowerShell: .\.venv\Scripts\Activate.ps1
python -m pip install -r ai_engine/requirements.txt
python -m uvicorn ai_engine.main:app --port 8001
```

Swagger ở `http://localhost:8001/docs`. `GET /health` trả phiên bản và danh sách các backend phát hiện được. CORS tắt mặc định. Thời gian JSON dùng múi giờ +07:00.

## Gọi API bằng curl (Bash)

```sh
curl -sS http://localhost:8001/ai/optimize \
  -H 'Content-Type: application/json' -H 'X-Request-ID: demo-001' \
  --data-binary @ai_engine/samples/input_snapshot.json

curl -sS http://localhost:8001/ai/benchmark \
  -H 'Content-Type: application/json' \
  -d '{"scenario_id":"demo","algorithms":["MILP_MPC","LP_MPC","LLF","EDF","FCFS","EQUAL_SHARE","ASAP"],"seed":42,"repeats":2}'

curl -sS http://localhost:8001/ai/forecast \
  -H 'Content-Type: application/json' \
  -d '{"cluster_id":"demo","history":[{"hour_start":"2026-11-18T08:00:00+07:00","arrivals":7}],"horizon_hours":24,"model":"BEST"}'
```

Optimize trả 422 khi payload sai schema. Với payload hợp lệ, đọc `status` trong body HTTP 200. Bộ giải chạy trong pool `SOLVER_PROCESSES` tiến trình (mặc định 2) đã nạp sẵn OR-Tools, nên mỗi lượt không phải khởi động Python và import lại thư viện. Trên máy Windows của nhóm, snapshot 1 xe giảm từ trung vị 716 ms (mở tiến trình mỗi lượt) xuống 72 ms (đo 10/12/2026, 5 lượt). Khi hết hạn `time_budget_ms + 500` ms tính từ lúc handler bắt đầu, service kill đúng worker đó, sinh worker thay thế ở nền, rồi chạy LLF ngay trong tiến trình phục vụ API. Nếu kết quả qua Validator, API trả lịch với `status=FALLBACK`, `algorithm=LLF` và `fallback_reason=TIME_BUDGET_EXHAUSTED`. Trong trường hợp hết hạn, API chỉ trả `ERROR` nếu LLF thất bại hoặc lịch không qua Validator. Khi đó `algorithm=null` và KPI là giá trị giữ chỗ. Trường `fallback_reason` có các giá trị `THRESHOLD_EXCEEDED`, `TIME_BUDGET_EXHAUSTED`, `SEED_NOT_IMPROVED`, `SOLVER_ERROR` và `NONE`. `solve_ms` là tổng thời gian thực AI Engine xử lý lượt gọi, gồm cả thời gian chờ worker và LLF dự phòng. Vì vậy khi hết hạn, `solve_ms` phản ánh đúng khoảng đã chờ, không còn báo vài ms của riêng LLF. `stage_ms` tách từng phần: `normalize`, `solve`, `build`; bên trong MILP có `llf_seed`, `model_build` và `milp_<tầng>` (`shortfall`, `fairness_w…`, `cost`, `peak_stability`); ở tầng API có `worker`, `dispatch`, hoặc `worker_timeout` và `fallback_llf`. Lịch FALLBACK có thêm câu nêu lý do thật trong `explanation` của từng xe. Độ trễ HTTP phía Backend còn thêm mã hóa phản hồi và truyền mạng. Header `X-Request-ID` dùng để đối chiếu với log.

Solver dùng SCIP khi tính liền mạch cần biến nhị phân. GLOP vẫn dùng được với cửa sổ sạc tối đa hai slot, một cổng liên tục có sàn bằng 0, không có tranh cổng và không có bằng chứng phiên sạc nối từ trước. Trường `algorithm` phản ánh solver thực tế. Mỗi yêu cầu có tối đa một cổng và một khối slot cấp điện. Cổng `CONTINUOUS` dùng `min_power_kw` của cổng. Để phân biệt slot bật với công suất 0, mô hình nhị phân dùng sàn số 0,001 kW khi đầu vào khai báo sàn bằng 0, giới hạn theo công suất cho phép. Cổng `ON_OFF_SWITCH` cấp đúng công suất định mức khi bật. Nhu cầu không thể cấp hết được ghi thành điện thiếu.

MPC giữ slot đóng băng đã nhận trong `previous_schedule`; điện năng còn lại phải bao gồm toàn bộ điện của slot đó. Khi `CHARGING` có dòng công suất dương ở slot trước horizon cùng cổng đã khóa, lịch nối từ slot lập được đầu tiên. Nếu snapshot nằm giữa slot và chưa có dòng slot đang chạy, solver bắt đầu từ slot có thể sửa kế tiếp. Chỉ có trạng thái `CHARGING` và cổng khóa thì chưa đủ dữ liệu để kết luận slot trước đang cấp điện. Solver giữ cổng khóa cho xe đang sạc kể cả khi cổng được báo bảo trì, khi đó có thể trả thiếu điện.

### LLF xét giá điện (EV-N04)

LLF chạy hai bước, vẫn giữ mỗi xe một khối sạc liền và quy ước giữ cổng từ lúc khối bắt đầu đến giờ rời:

1. **LLF theo thời gian**: duyệt từng slot; xe đang sạc trước, rồi `priority_weight` giảm dần → slack → deadline → giờ đến → `request_id` (trước đây LLF bỏ qua priority).
2. **Dời khối theo giá** (`stage_ms.llf_price_shift`): lần lượt theo cùng thứ tự, mỗi xe chưa sạc được nhấc khối của mình ra rồi chọn giờ bắt đầu rẻ nhất trong phần công suất trạm/cụm/cổng còn trống. Ứng viên giờ bắt đầu gồm đầu cửa sổ, giờ bắt đầu muộn nhất, các mốc đổi giá, mốc đổi giá trừ độ dài khối, và slot đầu tiên còn công suất phía sau mỗi ứng viên. Xe chỉ đổi khối khi khối mới nạp nhiều điện hơn, hoặc nạp bằng mà rẻ hơn. Vì vậy LLF mới **không bao giờ thiếu điện hơn** bước 1 và chỉ lùi giờ khi vẫn kịp giờ rời. Tối đa 3 lượt quét, dừng ở 80% ngân sách thời gian.

Xếp thẳng từng xe vào giờ rẻ nhất mà không qua bước 1 có thể làm tăng thiếu điện: xe xếp trước chiếm giờ rẻ mà xe đến muộn chỉ có đúng khung đó. Thiết kế hai bước tránh được trường hợp này (có test ngẫu nhiên 8 seed trong `tests/test_price_aware_llf.py`).

Số đo ngày 10/12/2026 trên laptop Intel Core i5-13420H, 16 GB RAM, Windows 11, Python 3.12. Dữ liệu CSV ở `0a8d419`, biểu giá TOU từ `data/tariff_window_cleaned.csv`, mỗi cụm một snapshot, `solve_ms` là trung vị 3 lượt của riêng bước giải. "LLF cũ" là code `develop` tại `0a8d419`. Kịch bản qua đêm là dữ liệu tổng hợp: catalog cụm 1 thật, 50 xe về 17:00–21:00, rời 05:30–08:00 hôm sau, 8–40 kWh, seed 42.

| Kịch bản | Chi phí LLF cũ (đ) | Chi phí LLF mới (đ) | Giảm | Thiếu cũ → mới (kWh) | Vượt trần | Gián đoạn | Giải cũ → mới (ms) |
|---|---:|---:|---:|---:|---:|---:|---:|
| Qua đêm 50 xe, cụm 1 | 5.024.196 | 2.018.407 | 59,83% | 88,660 → 88,660 | 0 | 0 | 4 → 17 |
| 100 request, cụm 1 | 5.108.003 | 3.959.222 | 22,49% | 0,797 → 0,797 | 0 | 0 | 6 → 9 |
| 100 request, cụm 2 | 3.168.430 | 2.413.418 | 23,83% | 16,775 → 16,775 | 0 | 0 | 4 → 7 |
| 500 request, cụm 1 | 26.041.176 | 23.111.391 | 11,25% | 1.066,565 → 1.066,565 | 0 | 0 | 43 → 52 |
| 500 request, cụm 2 | 16.264.880 | 15.260.439 | 6,18% | 1.482,862 → 1.482,468 | 0 | 0 | 24 → 28 |
| 1.000 request, cụm 1 | 20.778.413 | 18.932.907 | 8,88% | 2.767,397 → 2.767,069 | 0 | 0 | 90 → 129 |
| 1.000 request, cụm 2 | 13.347.325 | 12.230.250 | 8,37% | 2.420,328 → 2.420,150 | 0 | 0 | 46 → 85 |
| 10.000 request, cụm 1 | 37.034.232 | 37.034.811 | 0,00% | 130.981,135 → 130.980,778 | 0 | 0 | 761 → 1.222 |
| 10.000 request, cụm 2 | 25.494.254 | 25.494.254 | 0,00% | 91.751,948 → 91.751,948 | 0 | 0 | 500 → 847 |

Ở mốc 10.000 cụm đã quá tải (trần cụm bị dùng hết gần như mọi slot) nên không còn chỗ để dời khối; chi phí giữ nguyên, thiếu điện giảm nhẹ vì bước 2 xếp thêm vài xe vào phần công suất còn sót.

### Chẩn đoán MILP và gộp thời gian (EV-N04)

Đo bằng `stage_ms` trên kịch bản 100 request (TOU, ngân sách 10 s): tầng `milp_cost` **có chạy** (khoảng 2,1–2,3 s mỗi cụm) nhưng SCIP không tìm được nghiệm rẻ hơn nghiệm khởi đầu trong phần thời gian của tầng. Mô hình có biến nhị phân cho từng cặp xe–cổng–slot (cụm 1: 59 xe, 61 cổng, cửa sổ trung vị 32 slot) và mỗi tầng presolve lại từ đầu. Với nghiệm khởi đầu LLF mới, SCIP thường hết giờ ngay trong presolve. Trên Windows, OR-Tools báo trường hợp này là `ABNORMAL` nên trước đây bị ghi `SOLVER_ERROR`; nay được phân loại đúng là hết ngân sách (`TIME_BUDGET_EXHAUSTED`) và trả nghiệm LLF.

Gộp thời gian theo MPC là tham số cấu hình: `MPC_BLOCK_MINUTES` (15 = không gộp, 30 hoặc 60) và `MPC_FINE_HOURS` (số giờ đầu giữ slot 15 phút, mặc định 2). Trong vùng gộp, mọi slot 15 phút của một khối dùng chung biến bật và công suất; lịch trả về vẫn theo slot 15 phút. Nếu lưới gộp không đạt được mức thiếu điện của nghiệm LLF, solver trả LLF với `SEED_NOT_IMPROVED`. Trên kịch bản 100 request, chỉ cấu hình 60 phút/2 giờ có lúc ra nghiệm MILP (cụm 1 thiếu điện 0,797 → 0 kWh), các cấu hình 15, 30 phút và 60 phút với 0/1/4 giờ đều có cụm hết giờ trong presolve. Kết quả khi đó chưa ổn định nên mặc định giữ 15 phút; EV-N07 đo lại trên catalog mới và đổi mặc định thành **30 phút / 2 giờ** (xem mục Benchmark EV-N07). `/health` trả hai tham số này.

### Gán cổng cố định và Master LP (EV-N05)

- **`LP_MPC`** (nghĩa mới):
  1. Gán cổng: mỗi xe giữ đúng cổng mà LLF chọn. Xe chưa có cổng nhận cổng ứng viên bận ít nhất trong cửa sổ của xe.
  2. Giải công suất với cổng đã cố định. Dùng GLOP khi không cần biến nhị phân; vẫn là MILP (SCIP) khi có cổng ON_OFF hoặc cần giữ khối sạc liền.

  Mô hình nhỏ hơn MILP đầy đủ khoảng số cổng ứng viên lần. Trước EV-N07 đây là đường mặc định của `/ai/optimize` cho cụm dưới ngưỡng; từ EV-N07 đường mặc định là `MASTER_LP` theo số đo.
- **`MASTER_LP`**:
  1. Gán cổng như trên.
  2. Master LP (GLOP) giải bài toán liên tục trên toàn cụm, bỏ khối liền và độc quyền cổng, để biết trạm nào cần thêm công suất ở slot nào.
  3. Ngân sách trạm = tải của trạm trong nghiệm LLF + phần trần cụm còn dư chia theo nhu cầu đó. Luôn có Σ ngân sách ≤ trần cụm và ngân sách ≤ trần trạm.
  4. Các trạm giải song song bằng `MASTER_LP_THREADS` luồng (mặc định tối đa 4; SCIP nhả GIL khi giải, đo 2 lời giải: tuần tự 4,80 s → 2 luồng 2,70 s). Trạm có tối đa `STATION_MILP_LIMIT=80` request giải bằng MILP cổng cố định, một tầng duy nhất M·thiếu điện có trọng số + chi phí (M = 1000 × giá cao nhất + 1), khởi đầu từ phần LLF của trạm. Trạm lớn hơn giữ LLF.
  5. Cân bằng lại theo giá nghẽn: phần trần cụm còn trống được cấp thêm cho các trạm còn thiếu điện theo tỷ lệ điện thiếu, rồi giải lại các trạm đó.
  6. Validator kiểm tra nghiệm ghép; nghiệm lỗi hoặc không tốt hơn LLF thì trả LLF với `SOLVER_ERROR` hoặc `SEED_NOT_IMPROVED`.

  `stage_ms` có `llf_seed`, `master_lp`, `stations`, `rebalance`, `total`.
- **Ổn định số học**: SCIP chấp nhận vi phạm ràng buộc cỡ 1e-6 tương đối, còn Validator chỉ cho 1e-6 tuyệt đối. Sau khi trích nghiệm, các vi phạm trần nhỏ hơn 1e-3 kW được sửa bằng cách **giảm** công suất (không bao giờ nới trần), và điện thiếu được tính lại từ chính các dòng công suất. MILP chừa 10% ngân sách vì SCIP trên Windows có thể dừng trễ vài trăm ms sau khi bị ngắt.

Số đo ngày 10/12/2026, cùng máy và dữ liệu với bảng EV-N04 (CSV `0a8d419`, TOU). **Dữ liệu này là catalog cũ: 97 cổng cho 15 trạm ACTIVE, giả định mở 24h; đã đo lại trên catalog mới ở mục Benchmark EV-N07.** "Thiếu" là kWh điện thiếu; thời gian là `solve_ms` toàn lượt, 1 lượt chạy.

| Kịch bản | LLF | MILP_MPC (đầy đủ) | LP_MPC | MASTER_LP |
|---|---|---|---|---|
| 100, cụm 1 (59 xe) | thiếu 0,797; 3.959.222 đ | hết giờ → LLF | **thiếu 0**; 3.960.857 đ; 4,4 s | **thiếu 0**; 3.960.857 đ; 0,33 s |
| 100, cụm 2 (41 xe) | thiếu 16,775; 2.413.418 đ | không cải thiện; 10,2 s | **thiếu 0**; 2.458.710 đ; 3,1 s | **thiếu 0**; 2.458.710 đ; 0,47 s |
| 500, cụm 1 (294 xe) | thiếu 1.066,565; 23.111.391 đ | → MASTER_LP | → MASTER_LP | **thiếu 998,148**; 23.233.033 đ; 7,5 s |
| 500, cụm 2 (206 xe) | thiếu 1.482,468; 15.260.439 đ | thiếu như LLF, 15.282.148 đ; 11,2 s | | không tốt hơn → LLF; 7,2 s |
| 1.000, hai cụm (ngân sách 2 s) | | | | không kịp cải thiện → LLF; 2,1–2,2 s |

Chi phí tăng nhẹ khi thiếu điện giảm vì giao thêm điện. Ở 100 request, MASTER_LP cho cùng kết quả với LP_MPC nhưng nhanh hơn khoảng 7–13 lần. Ở 500 cụm 2, một lần đo trước trong ngày cho thiếu điện 1.238,7 kWh, nên kết quả còn dao động theo thời gian giải và tải máy. Bảng chỉ là đo chẩn đoán trên catalog cũ; benchmark chính thức ở mục EV-N07.

Ngân sách mặc định là `DEFAULT_TIME_BUDGET_MS=10000` cho snapshot dưới 300 request. Từ 300 request, mặc định là `LARGE_SCENARIO_TIME_BUDGET_MS=2000`, đồng thời đây là giới hạn trên cho ngân sách người gọi gửi vào. Khi số request cần giải sau chuẩn hóa vượt `DECOMPOSE_THRESHOLD=250`, `MILP_MPC` và `LP_MPC` chuyển sang `MASTER_LP` (đường mặc định của API luôn là `MASTER_LP` từ EV-N07) (tách theo trạm, xem bên dưới) thay vì đổ cả cụm về LLF như trước EV-N05. Giá trị `THRESHOLD_EXCEEDED` vẫn giữ trong enum để tương thích nhưng không còn được sinh ra.

Benchmark nhận một trong hai nguồn dữ liệu: snapshot inline hoặc scenario_id tương ứng với `ai_engine/data/scenarios/<id>.json`. Ví dụ demo đã có sẵn. Các lượt chạy tuần tự trên cùng snapshot và cùng seed. Bảng `summary` có KPI trung bình, số lần vượt trần lớn nhất, thời gian trung bình và độ lệch chuẩn tổng thể. `kpi.interruptions` đếm số lần bật lại sau khi ngừng sạc, bằng 0 ở lịch hợp lệ. Trường này có thể là `null` khi thiếu phép đo. `actual_algorithms` cho biết nếu MILP đã rơi về LLF. ASAP được phép vượt giới hạn trạm và cụm để đo tác dụng của điều phối. Danh mục `Algorithm` chỉ gồm thuật toán chạy được thật (`MILP_MPC`, `LP_MPC`, `MASTER_LP`, `LLF`, `FCFS`, `EDF`, `EQUAL_SHARE`, `ASAP`), khớp với `GET /health`; tên lạ bị từ chối bằng HTTP 422. NSGA-II và CP-SAT nằm ngoài phạm vi prototype.

### Cam kết kWh, kiểm tra khả thi, làm tròn theo giờ (EV-N06)

**Cam kết kWh.** Khi người dùng xác nhận lịch (CONFIRMED), Backend ghi `committed_kwh` = số kWh lịch đang cấp cho cả phiên và `commit_until` = giờ rời. Snapshot gửi hai trường này cho request CONFIRMED/CHARGING. Chỉ cam kết số kWh: solver vẫn được dời giờ và cổng. Cam kết hết hiệu lực khi tới giờ rời hoặc `commit_until`, khi NO_SHOW, hoặc khi người dùng sửa giờ/SOC (trigger DB xóa hai trường).

- `MILP_MPC`, `LP_MPC`, `MASTER_LP` (cả Master LP lẫn bài toán con trạm): ràng buộc cứng `cấp ≥ cam kết còn lại`. Validator chế độ strict loại nghiệm phá cam kết cứng.
- Cổng khóa hỏng, trạm có cổng cùng đầu nối đang MAINTENANCE/OFFLINE, hoặc xe không còn đủ slot về mặt vật lý: cam kết hạ thành phạt rất nặng (tầng tối ưu đầu tiên; ở bài toán con một tầng thì hệ số lớn hơn mọi priority).
- Không lịch nào giữ đủ mọi cam kết cứng: trả LLF với `fallback_reason = COMMITMENT_INFEASIBLE`.
- LLF không bảo đảm cứng được: xe còn thiếu so với cam kết đứng đầu thứ tự mỗi slot; lượt thường phá cam kết của xe nào thì chạy lại, giữ chỗ cổng cho đúng những xe đó.
- Mỗi `request_results[]` có `committed_kwh` và `commitment_met`; `kpi.commitment_breaches` đếm số xe không giữ được. Backend gửi thông báo khẩn `COMMITMENT_BROKEN` khi một cam kết vừa bị phá (lượt trước còn giữ đủ).

**Kiểm tra khả thi: `POST /ai/feasibility`.** Body `{snapshot, request_id, max_alternatives ≤ 3}`. LLF xếp các xe hiện có, rồi đặt xe mới vào phần trần trạm/cụm và cổng còn trống, nên xe mới không lấy điện của xe đã đặt. Trả `status` (FULL/PARTIAL/NONE), ước lượng cho đúng yêu cầu và tối đa 3 phương án nạp được nhiều hơn khi chưa đủ: dời giờ ±1–2 giờ, ở lại thêm 1–2 giờ, trạm khác cùng cụm và đầu nối. Backend gọi đồng bộ khi đặt lịch với timeout 3 s (`FEASIBILITY_TIME_BUDGET_MS=1500` cho LLF); AI lỗi thì `feasibility = null` và đơn vẫn được nhận.

**Làm tròn theo giờ** (`hourly_rounding`, mặc định tắt): khối bắt đầu lúc :00, số slot sạc L thỏa L = 4q − e với e ∈ {0, 1}, tức sạc xong xe giữ cổng tối đa 1 slot (15 phút) trong giới hạn 15–20 phút đã chốt. MILP ràng buộc cứng và chặn xe khác dùng cổng trong slot giữ đó. LLF chỉ bắt đầu lúc :00 rồi kéo dài khối ở công suất sàn khi còn chỗ; không được thì Validator ghi vào `rounding_misses` và lời giải thích nói rõ.

**Số đo chẩn đoán** (i5-13420H, Python 3.13, kịch bản tổng hợp seed 42: 6 trạm, trần trạm 30 kW, trần cụm 108 kW, giá TOU; khoảng 30% xe được xác nhận với cam kết = phần lịch đang cấp; **dữ liệu mô phỏng, không phải benchmark**):

| Đo | Kết quả |
|---|---|
| `/ai/feasibility`, 100 / 500 / 1.000 request (5 lượt) | trung vị 18 / 47 / 243 ms |
| Đường mặc định 100 request, không / có cam kết | thiếu 75,75 / 116,32 kWh; 0 phá cam kết; 0 vượt trần; 0 gián đoạn |
| Đường mặc định 300 request (MASTER_LP), không / có cam kết | thiếu 2.134,93 kWh ở cả hai; 0 phá cam kết |

Ở 100 request, cam kết lấy từ chính lịch không cam kết (thiếu 75,75 kWh), nên vẫn có lịch giữ đủ cam kết mà thiếu bằng mức đó. Solver chỉ đạt 116,32 kWh vì LLF khởi đầu phải giữ chỗ cổng (thiếu 127,93 kWh so với 85,52 kWh khi không giữ) và SCIP không hội tụ trong ngân sách 10 s. Cần warm-start từ lịch cũ (Backend gửi cả phần tương lai của lịch đang hiệu lực) để thu hẹp khoảng này.

### Benchmark EV-N07 trên kịch bản tỷ lệ cầu/cung R (số đo thật, dữ liệu MÔ PHỎNG)

Đo ngày 14/12/2026 bằng `ai_engine/scripts/benchmark_real.py` tại `code_version` `68503e4`, tức `develop` sau đợt hoàn thiện. Kết quả đầy đủ trong [benchmark_real.json](benchmark_real.json), quét tham số MPC trong [benchmark_mpc_sweep.json](benchmark_mpc_sweep.json).

- **Dữ liệu**: 22 kịch bản trong `data/benchmark/manifest.json` (SHA-256 `2a8da60704f8…`, sinh bởi generator `921ae3e`). Gồm R ∈ {0,5; 0,8; 1,0; 1,2} × Overnight/Workplace/Hot-spot với seed 42; seed 43–44 ở R = 1,0; bãi Hướng B 901 (Workplace) và 904 (Overnight) ở R 0,8/1,0. Mỗi kịch bản có 47–583 request, tất cả là **mô phỏng**. SHA-256 của từng file catalog ghi trong `source.catalog_sha256`. Trạm không mở 24h gửi `open_intervals`.
- **Biểu giá**: TOU (`data/tariff_window_cleaned.csv`, 1.620/2.700/4.212 đ/kWh) là **kịch bản chính**. Kịch bản giả định bãi tính tiền theo biểu giá sạc xe điện theo khung giờ của EVN (chưa có hóa đơn đối chiếu). FLAT 2.700 đ/kWh chỉ chạy để so độ nhạy.
- **Giả định cổng**: mỗi cổng được tính đủ công suất niêm yết. Ngoài thực tế, trụ 2 cổng có thể chia công suất giữa 2 xe. Trụ VinFast thường sạc được 2 xe cùng lúc, nhưng nguồn dữ liệu đếm theo cổng (đầu sạc) nên vẫn tính 1 cổng = 1 xe.
- **Cách chạy**: mỗi cụm một lượt `POST /ai/benchmark` qua FastAPI TestClient, không gửi `time_budget_ms` (mặc định 10 s). LLF cũ là mã ở `0a8d419` (trước EV-N04), chạy trong tiến trình riêng trên cùng snapshot. Thiếu hụt, chi phí, vượt trần và `solve_ms` được cộng theo cụm; `solve_ms` là tổng các cụm chạy tuần tự.
- **Máy đo**: Intel Core i5-13420H, RAM 15,7 GB, Windows 11; Docker Desktop (8 CPU, 7,5 GiB), container `python:3.13-slim` + OR-Tools. Stack demo được dừng trong lúc đo, máy ảo Android chạy nền.
- Các bảng dưới đây là **một lượt đo** (`68503e4`). Số của MILP/LP thay đổi giữa các lần đo vì phụ thuộc thời gian giải, nên bộ số chính thức của MASTER_LP/LP_MPC là trung bình 5 lần đo (`docs/benchmark/lap_44886ed/`), ghi ở [README gốc](../README.md#benchmark-thực-đo).

#### Thiếu hụt theo kịch bản (kWh, TOU, seed 42)

| Kịch bản | Request | Cần (kWh) | MASTER_LP | LP_MPC | MILP_MPC | LLF | LLF cũ | ASAP (vượt trần) | EQUAL_SHARE | EDF | FCFS |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| overnight_r050_s42 | 246 | 5.950 | **74** | 170 | 1.570 | 1.570 | 1.570 | 1.757 (10) | 1.758 | 1.803 | 1.851 |
| overnight_r080_s42 | 399 | 9.520 | 1.196 | **1.088** | 2.260 | 2.260 | 2.261 | 2.821 (31) | 2.866 | 2.767 | 2.970 |
| overnight_r100_s42 | 492 | 11.900 | **2.522** | 3.361 | 3.205 | 3.838 | 3.838 | 4.162 (31) | 4.302 | 4.218 | 4.314 |
| overnight_r120_s42 | 583 | 14.280 | 4.515 | **3.813** | 5.571 | 5.571 | 5.573 | 5.225 (36) | 5.825 | 6.111 | 5.849 |
| workplace_r050_s42 | 180 | 4.675 | **24** | 328 | 915 | 915 | 916 | 1.066 (16) | 1.072 | 1.153 | 1.046 |
| workplace_r080_s42 | 303 | 7.480 | **282** | 655 | 1.424 | 1.424 | 1.424 | 1.939 (18) | 1.947 | 1.779 | 1.953 |
| workplace_r100_s42 | 389 | 9.350 | **894** | 1.306 | 1.978 | 1.978 | 1.978 | 2.613 (21) | 2.656 | 2.285 | 2.663 |
| workplace_r120_s42 | 459 | 11.220 | 2.533 | **2.189** | 3.262 | 3.326 | 3.326 | 3.451 (24) | 3.760 | 3.646 | 3.790 |
| hotspot_r050_s42 | 59 | 1.500 | 47 | **28** | 162 | 211 | 211 | 220 (3) | 220 | 227 | 216 |
| hotspot_r080_s42 | 93 | 2.400 | 282 | **31** | 282 | 282 | 282 | 437 (9) | 495 | 399 | 427 |
| hotspot_r100_s42 | 119 | 3.000 | **561** | **561** | **561** | **561** | **561** | 539 (10) | 875 | 563 | 726 |
| hotspot_r120_s42 | 142 | 3.600 | **1.048** | **1.048** | **1.048** | **1.048** | **1.048** | 681 (12) | 1.458 | 1.062 | 1.236 |
| lot901_workplace_r080_s42 | 62 | 704 | **8** | **8** | 9 | 9 | 10 | 11 (15) | 44 | 234 | 64 |
| lot901_workplace_r100_s42 | 79 | 880 | 61 | **57** | 77 | 77 | 77 | 208 (15) | 216 | 315 | 217 |
| lot904_overnight_r080_s42 | 47 | 560 | **6** | 7 | 14 | 14 | 14 | 11 (23) | 34 | 225 | 51 |
| lot904_overnight_r100_s42 | 58 | 700 | 98 | **70** | 101 | 101 | 102 | 119 (21) | 144 | 299 | 163 |

ASAP được phép vượt trần (số trong ngoặc là số slot vượt trần trạm/cụm) nên chỉ dùng làm mốc. Số in đậm là mức thiếu thấp nhất trong các thuật toán tuân thủ trần. Bảng FLAT có cùng xu hướng (xem JSON).

#### Tổng 16 kịch bản seed 42

| Thuật toán | Thiếu TOU (kWh) | Cấp TOU (kWh) | Chi phí TOU (triệu đ) | Giá BQ TOU (đ/kWh) | Thiếu FLAT (kWh) | Chi phí FLAT (triệu đ) | Vượt trần |
|---|---:|---:|---:|---:|---:|---:|---:|
| MASTER_LP | 14.149 | 73.570 | 204,22 | 2.776 | 13.036 | 201,64 | 0 |
| LP_MPC | 14.719 | 72.999 | 208,05 | 2.850 | 13.111 | 201,44 | 0 |
| MILP_MPC | 22.437 | 65.282 | 179,18 | 2.745 | 22.583 | 175,87 | 0 |
| LLF | 23.183 | 64.536 | 177,04 | 2.743 | 23.188 | 174,23 | 0 |
| LLF cũ (0a8d419) | 23.189 | 64.530 | 203,77 | 3.158 | 23.189 | 174,23 | 0 |
| ASAP | 25.260 | 62.459 | 211,73 | 3.390 | 25.260 | 168,64 | 295 |
| EQUAL_SHARE | 27.673 | 60.046 | 189,25 | 3.152 | 27.673 | 162,12 | 0 |
| EDF | 27.085 | 60.633 | 193,59 | 3.193 | 27.085 | 163,71 | 0 |
| FCFS | 27.535 | 60.184 | 190,27 | 3.161 | 27.535 | 162,50 | 0 |

- **Phần do chia trần**: MASTER_LP cấp 73.570 kWh, nhiều hơn EQUAL_SHARE 22,5 % và LLF 14,0 %, mà không vượt trần. ASAP cấp 62.459 kWh nhưng vượt trần ở 295 slot.
- **Phần do TOU**: LLF xét giá (EV-N04) trả bình quân 2.743 đ/kWh, LLF cũ trả 3.158 đ/kWh (−13,1 %). Thiếu hụt của hai bản gần như bằng nhau (23.183 so với 23.189 kWh). ASAP trả 3.390 đ/kWh. Với giá FLAT (chỉ so độ nhạy), mọi thuật toán trả 2.700 đ/kWh.
- MASTER_LP trả bình quân 2.776 đ/kWh vì cấp thêm điện cả ở giờ đắt: mục tiêu thiếu hụt đứng trước chi phí.

#### LP_MPC so với MASTER_LP

Có 68 lượt cụm (22 kịch bản × TOU/FLAT). MASTER_LP thiếu ít hơn ở 26 lượt, LP_MPC ít hơn ở 23 lượt, còn 19 lượt chênh dưới 1 kWh. Trong lượt đo này, tổng thiếu (TOU + FLAT) là 42.968 kWh với MASTER_LP và 42.197 kWh với LP_MPC (+1,8 %). Tổng `solve_ms` là 309 s với MASTER_LP và 488 s với LP_MPC. LP_MPC trả `FALLBACK` ở 9/34 lượt cụm TOU (8 vì `SEED_NOT_IMPROVED`, 1 vì hết thời gian), MASTER_LP ở 4/34 lượt (`SEED_NOT_IMPROVED`). Đo lặp 5 lần cho thiếu 19.835 ± 92 kWh với MASTER_LP và 19.880 ± 26 kWh với LP_MPC, tức ngang nhau. Vì MASTER_LP nhanh hơn và ít FALLBACK hơn, **đường mặc định của `/ai/optimize` vẫn là `MASTER_LP`** cho mọi cỡ cụm (`optimizer_milp.solve`). `LP_MPC` và `MILP_MPC` vẫn chạy được qua `/ai/benchmark`.

#### Dao động theo seed (R = 1,0, TOU): solve_ms tổng các cụm (s) / thiếu (kWh)

| Hồ sơ | Thuật toán | seed 42 | seed 43 | seed 44 | TB ± độ lệch (s) |
|---|---|---:|---:|---:|---:|
| overnight | MASTER_LP | 14,5 / 2.522 | 9,8 / 2.606 | 14,4 / 1.938 | 12,9 ± 2,2 |
| overnight | LP_MPC | 13,7 / 3.361 | 11,0 / 2.217 | 16,1 / 1.657 | 13,6 ± 2,1 |
| overnight | MILP_MPC | 16,8 / 3.205 | 10,5 / 3.679 | 15,8 / 3.260 | 14,4 ± 2,8 |
| overnight | LLF | 0,2 / 3.838 | 0,2 / 3.679 | 0,2 / 3.833 | 0,2 ± 0,0 |
| workplace | MASTER_LP | 8,9 / 894 | 10,6 / 1.298 | 9,1 / 1.093 | 9,5 ± 0,8 |
| workplace | LP_MPC | 18,8 / 1.306 | 15,2 / 1.577 | 18,2 / 1.052 | 17,4 ± 1,6 |
| workplace | MILP_MPC | 16,2 / 1.978 | 21,7 / 2.390 | 15,3 / 2.182 | 17,7 ± 2,9 |
| workplace | LLF | 0,1 / 1.978 | 0,1 / 2.390 | 0,1 / 2.182 | 0,1 ± 0,0 |
| hotspot | MASTER_LP | 0,4 / 561 | 0,4 / 400 | 0,5 / 402 | 0,5 ± 0,0 |
| hotspot | LP_MPC | 2,5 / 561 | 1,2 / 400 | 1,0 / 402 | 1,5 ± 0,7 |
| hotspot | MILP_MPC | 5,8 / 561 | 5,9 / 400 | 5,8 / 402 | 5,8 ± 0,0 |
| hotspot | LLF | 0,0 / 561 | 0,0 / 400 | 0,0 / 402 | 0,0 ± 0,0 |

`MILP_MPC` vượt ngân sách 10 s ở 8/68 lượt cụm (tối đa +2.189 ms) và rơi về LLF ở 30/34 lượt cụm TOU, 26 lượt trong số đó vì `TIME_BUDGET_EXHAUSTED`. `MASTER_LP` và `LP_MPC` luôn nằm trong ngân sách; cụm chậm nhất mất 8,3 s và 9,7 s.

#### Quét gộp thời gian MPC (TOU, R = 1,0 seed 42: 3 hồ sơ + 2 bãi)

Đo lại ngày 14/12/2026 tại `68503e4`, mỗi cấu hình chạy một lượt `benchmark_real.py --scenarios … --algorithms MILP_MPC,LP_MPC,MASTER_LP --tariffs TOU` với biến môi trường `MPC_BLOCK_MINUTES`/`MPC_FINE_HOURS` tương ứng. Thứ tự kịch bản trong cột trạng thái: overnight, workplace, hotspot, bãi 901, bãi 904.

| MPC_BLOCK_MINUTES / MPC_FINE_HOURS | Thuật toán | Thiếu (kWh) | Chi phí (triệu đ) | solve_ms tổng (s) | Trạng thái theo kịch bản |
|---|---|---:|---:|---:|---|
| 15 / 2 | MILP_MPC | 6.023 | 55,59 | 69,9 | MIXE MIXE FEAS FALL FEAS |
| 15 / 2 | LP_MPC | 4.527 | 61,15 | 62,2 | FEAS FEAS FEAS FALL FEAS |
| 15 / 2 | MASTER_LP | 3.895 | 61,77 | 43,7 | FEAS FEAS FEAS FALL FEAS |
| 30 / 1 | MILP_MPC | 5.926 | 55,82 | 48,3 | MIXE FALL FALL FALL FALL |
| 30 / 1 | LP_MPC | 3.460 | 63,91 | 50,8 | FEAS FEAS FALL FEAS FEAS |
| 30 / 1 | MASTER_LP | 3.308 | 64,41 | 35,9 | FEAS FEAS FEAS FEAS FEAS |
| 30 / 2 | MILP_MPC | 5.921 | 55,88 | 47,6 | MIXE FALL FALL FALL FALL |
| 30 / 2 | LP_MPC | 3.712 | 63,43 | 52,1 | FEAS FEAS FALL FEAS FEAS |
| 30 / 2 | MASTER_LP | 3.363 | 64,45 | 36,3 | FEAS FEAS FEAS FEAS FEAS |
| 30 / 4 | MILP_MPC | 5.914 | 55,96 | 50,6 | MIXE FALL FALL FALL FALL |
| 30 / 4 | LP_MPC | 4.148 | 62,20 | 43,6 | FEAS MIXE FALL FALL FALL |
| 30 / 4 | MASTER_LP | 3.371 | 64,05 | 35,7 | FEAS FEAS FEAS FALL FEAS |
| 60 / 2 | MILP_MPC | 6.330 | 54,89 | 42,2 | MIXE FALL FALL FALL FALL |
| 60 / 2 | LP_MPC | 4.362 | 62,05 | 48,0 | FEAS FEAS FALL FEAS FEAS |
| 60 / 2 | MASTER_LP | 5.040 | 59,12 | 24,8 | FEAS FEAS FEAS FEAS FEAS |

Với `MASTER_LP`, gộp khối 30 phút sau 2 giờ đầu giảm tổng thiếu từ 3.895 xuống 3.363 kWh (−13,7 %; Overnight −20 %, Workplace −8 %, bãi 901 −26 %; Hot-spot giữ 560 kWh). Cấu hình này cũng nhanh hơn: 36,3 so với 43,7 s. Cấu hình 30/1 và 30/4 cho mức thiếu gần bằng 30/2 (3.308 và 3.371 kWh). Cấu hình 60/2 nhanh nhất (24,8 s) nhưng thiếu nhiều hơn (5.040 kWh). Vì vậy mặc định vẫn giữ **`MPC_BLOCK_MINUTES=30`, `MPC_FINE_HOURS=2`**; đặt biến môi trường `MPC_BLOCK_MINUTES=15` để tắt gộp. Mỗi cấu hình mới quét một lượt trên 5 kịch bản, và số thay đổi giữa các lượt đo. Ví dụ, với MASTER_LP, `overnight_r100_s42` thiếu 1.751 kWh ở lượt quét 30/2 nhưng 2.522 kWh ở lượt đo chính. Vì vậy cần đo lặp trước khi đổi mặc định.

Thông lượng (`LLF_THROUGHPUT_ONLY`, `data/scenario_10000_llf_measurement.json`, đo lại 14/12/2026 bằng `scripts/measure_llf_throughput.py`, giá cố định 2.000 đ/kWh của script cũ): 10.000 request trên hai cụm, LLF giải trong `solve_ms` 1.279 ms tổng, cụm chậm nhất 804 ms, 0 vượt trần. Nhu cầu là 245.364 kWh, trong khi 24 giờ chỉ cấp được 20.400 kWh, nên tỷ lệ đúng hạn là 2,11 %. Đây không phải số đo cho 10.000 người dùng đồng thời.

Chạy lại từ thư mục gốc (cần OR-Tools, ví dụ trong image ai-engine):

```sh
git archive 0a8d419 ai_engine | tar -x -C /tmp/legacy
python ai_engine/scripts/benchmark_real.py --legacy-dir /tmp/legacy --code-version "$(git rev-parse --short HEAD)" --machine "<CPU, RAM, Docker>"
MPC_BLOCK_MINUTES=30 MPC_FINE_HOURS=2 python ai_engine/scripts/benchmark_real.py --scenarios overnight_r100_s42,workplace_r100_s42 --algorithms MILP_MPC,LP_MPC,MASTER_LP --tariffs TOU --code-version <SHA> --machine "<máy>" --output /tmp/sweep.json
```

JSON giữ cấu trúc `milestones → tariffs → algorithms` (màn Benchmark của ADMIN đọc khi bảng `benchmark_result` rỗng); mỗi milestone có `name`, `kind`, `profile`, `target_ratio`, `clusters`; LLF cũ có `variant` "LLF cũ (trước EV-N04), 0a8d419".

## Huấn luyện dự báo

```sh
python -m ai_engine.scripts.make_fake_history --months 4 --seed 42 --output history.csv
```

```python
import pandas as pd
from ai_engine.forecast import train, predict

history = pd.read_csv("history.csv")
for name in ("HOURLY_MEAN", "RANDOM_FOREST", "XGBOOST"):
    result = train(history, name, cluster_id="demo", holidays=["2025-01-01"])
    print(name, result["metrics"], result["artifact"])
points = predict("demo", history, horizon_hours=24, model="BEST")
```

Dùng lịch sử của từng cụm để huấn luyện và lưu artifact trước khi chọn mô hình đã huấn luyện.

Có thể truyền lịch sử dưới dạng list hoặc DataFrame. Nếu có cột cluster_id, huấn luyện/lấy dự báo theo đúng cụm. Tính feature theo giờ Việt Nam: giờ trong ngày, thứ, cuối tuần, lễ, số lượt đúng 24/168 giờ trước và trung bình 24 giờ trước. Lag thiếu dùng -1, giờ thiếu trong lịch sử không được coi là 0 lượt. Danh sách ngày lễ cấu hình qua tham số holidays hoặc biến môi trường EV_VN_HOLIDAYS (YYYY-MM-DD phân cách bằng dấu phẩy). Mặc định danh sách rỗng. Cần truyền ngày nghỉ thực tế cho từng năm.

Giữ 20% quan sát cuối làm tập đánh giá. Mỗi khối tối đa 24 quan sát dùng dự báo trước đó trong cùng khối để tính lag. Sau đánh giá, fit lại trên toàn bộ lịch sử và lưu artifact tại `ai_engine/models/<mã băm cụm>/<MODEL>.joblib`. BEST so MAE trên cùng dữ liệu đánh giá. API trả model thực tế, metrics gồm MAE/RMSE theo đơn vị lượt/giờ, warnings và predictions. Khi có dưới 336 giờ quan sát hoặc thiếu artifact phù hợp, API tính Hourly Mean từ lịch sử gửi lên, đồng thời vẫn đo MAE/RMSE holdout của Hourly Mean khi có từ 24 giờ lịch sử; dưới 24 giờ thì metrics là null.

`POST /ai/forecast/train` nhận `cluster_id`, `history` (đã điền 0 cho giờ trống) và `models` (mặc định RANDOM_FOREST, XGBOOST), luôn huấn luyện kèm Hourly Mean làm mốc, lưu artifact và trả MAE/RMSE từng model cùng `best_model`.

Phía Backend, `backend/forecast_pipeline.py` dựng lịch sử theo **lượt check-in thực tế**: mỗi request có phiên sạc đếm một lần theo giờ bắt đầu phiên đầu tiên, giờ không có lượt điền 0, mặc định bỏ phiên mô phỏng. `POST /api/v1/admin/forecast` và `POST /api/v1/admin/forecast/train` gọi AI rồi lưu vào `forecast_model`/`demand_forecast`, với `metrics_json` có `data_label` REAL/SIMULATED. `GET /api/v1/admin/forecast` trả bản mới nhất cho mỗi giờ. Chạy định kỳ bằng cron: `python -m backend.forecast_pipeline --all --train` mỗi ngày và `python -m backend.forecast_pipeline --all` mỗi giờ. Forecast chỉ trả số lượt đến, độc lập với ngân sách công suất và lịch sạc.

## Kiểm thử

```sh
# TestClient của FastAPI cần httpx trong môi trường kiểm thử.
python -m pip install httpx
python -m pytest ai_engine/tests -q
python -m ai_engine.schemas
```

## Các file

| File hoặc thư mục | Chức năng |
|---|---|
| schemas.py | Hợp đồng Pydantic, enum, JSON Schema cho Backend |
| normalizer.py | Chuyển timestamp, giá và cửa sổ sạc thành dữ liệu theo slot |
| baselines.py | Năm thuật toán đối chứng (LLF có bước dời khối theo giá) và tính KPI |
| optimizer_milp.py | Bộ giải SCIP/GLOP, warm start LLF, mục tiêu nhiều lượt, gán cổng cố định và Master LP |
| validator.py | Kiểm tra độc lập ràng buộc và điều hành fallback |
| explainer.py | Tính kết quả từng xe, diễn giải theo slot thực tế |
| forecast.py | Huấn luyện, chọn model, lưu artifact và dự báo theo giờ |
| service.py | Chạy pipeline optimize trong worker và chuyển kết quả sang JSON |
| main.py | FastAPI, timeout tiến trình, benchmark, forecast và health |
| scripts/make_fake_history.py | Sinh 3–6 tháng dữ liệu giả có chu kỳ và nhiễu |
| scripts/benchmark_real.py | Gọi `/ai/benchmark` trên CSV theo Git ref và xuất kết quả đo |
| data/scenarios/demo.json | Snapshot ví dụ cho benchmark theo ID |
| benchmark_real.json | KPI đo thật trên 22 kịch bản tỷ lệ cầu/cung R (MÔ PHỎNG), TOU/FLAT, 8 thuật toán + LLF cũ (EV-N07) |
| benchmark_mpc_sweep.json | Quét `MPC_BLOCK_MINUTES`/`MPC_FINE_HOURS` cho MILP_MPC, LP_MPC, MASTER_LP (EV-N07, đo lại 14/12/2026) |
| samples/ | Snapshot, lịch và bộ JSON Schema mẫu |
| tests/ | Test solver, dữ liệu, forecast và HTTP |
| requirements.txt | Các phụ thuộc chạy service |

## Xuất mẫu cho FE/BE

Chạy từ thư mục cha của `ai_engine/`, trong cùng môi trường đã cài requirements và httpx:

```sh
python -m ai_engine.scripts.export_samples
python -m uvicorn ai_engine.main:app --port 8001
```

Lệnh đầu dùng FastAPI TestClient, không cần bật server. Script ghi nguyên body request và response vào `ai_engine/handover/` sau khi kiểm tra bốn ca và xuất OpenAPI. Mẫu shortfall có cả request để Khoa tái hiện. Đối chiếu các cột DB và ý nghĩa expected_soc trong `handover/FIELD_MAPPING.md`. Lệnh thứ hai mở server thật; gọi `GET http://127.0.0.1:8001/health` để kiểm tra.

## Chạy bằng Docker

Từ thư mục cha của `ai_engine`, chạy:

```sh
cd ai_engine
docker compose -f docker-compose.ai.yml up -d --build
curl -fsS http://localhost:8001/health
curl -fsS -H "Content-Type: application/json" --data-binary @samples/page20_input.json http://localhost:8001/ai/optimize
docker compose -f docker-compose.ai.yml down
```

Compose gắn thư mục `./models` vào container. Trên Linux, cấp quyền ghi thư mục này cho UID 10001 để lưu mô hình. Có thể đặt `WORKERS` (1), `LOG_LEVEL` (info), `DEFAULT_TIME_BUDGET_MS` (10000), `LARGE_SCENARIO_TIME_BUDGET_MS` (2000), `DECOMPOSE_THRESHOLD` (250), `MPC_BLOCK_MINUTES` (15), `MPC_FINE_HOURS` (2), `MASTER_LP_THREADS` (tối đa 4) và `STATION_MILP_LIMIT` (80) trước khi khởi động. `/health` trả các giá trị này cùng ngưỡng request nhỏ 300. Để kiểm thử ngoài Docker, cài `python -m pip install -r ai_engine/requirements-dev.txt` từ thư mục cha.

## Chạy trên Windows

Các script và pytest tự cấu hình đầu ra UTF-8. Có thể chạy từ thư mục gốc bằng `python -m ai_engine.scripts.acceptance_check`. Trong PowerShell, khuyến nghị đặt `$env:PYTHONUTF8 = "1"` để các công cụ Python khác cũng dùng UTF-8. Biến này là tùy chọn.
