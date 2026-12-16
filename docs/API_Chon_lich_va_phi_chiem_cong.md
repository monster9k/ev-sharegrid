# Hợp đồng API – Chọn lịch sạc, Khóa khung giờ & Phí chiếm cổng

Tài liệu bổ sung hợp đồng API cho các endpoint mới và trường mở rộng (áp dụng cho AI Engine, Backend FastAPI và Flutter App). Tất cả giá trị tiền dùng `NUMERIC` / `Decimal`, đơn vị đồng (VND); mốc thời gian dùng ISO 8601 múi giờ `+07:00`, slot 15 phút căn `:00/:15/:30/:45`.

## 1. AI Engine – `POST /ai/options`

- **Mục đích**: Dựng 3–4 phương án lịch sạc cho 1 yêu cầu trên công suất dư hiện tại của cụm (tôn trọng trần trạm, trần cụm, cổng tương thích, cổng `OCCUPIED` và đệm chuyển xe `TURNOVER_BUFFER_SLOTS=1`).
- **Input**:
  - `snapshot`: giống `POST /ai/optimize` (`cluster_id`, `grid_limit_kw`, `snapshot_time`, `stations[]`, `requests[]`, `tariffs[]` có thêm `tariff_tier`).
  - `request`: `station_id`, `arrival_time`, `departure_time`, `energy_needed_kwh`, `max_kw`, `connector_type`, `soc_now`, `soc_target`, `battery_kwh`, `eta`, tùy chọn `exclude_request_id`.
  - `custom_start` (tùy chọn, top-level): ISO 8601 bước 15 phút trong `[arrival_time, departure_time)`.
- **Output**: `{options: ScheduleOption[], reference_cost_vnd, same_price_note, alternatives: AlternativeWindow[], solve_ms}`.
  - Mỗi `ScheduleOption`: `option_kind` (`AI_RECOMMENDED` | `CHARGE_NOW` | `EARLIEST_FINISH` | `CUSTOM`), `available`, `unavailable_reason`, `charge_window_start`, `charge_window_end`, `port_id`, `port_code`, `slots[]` (`slot_start`, `power_kw`, `tariff_tier`, `unit_price_vnd`, `slot_cost_vnd`), `energy_kwh`, `expected_soc`, `shortfall_kwh`, `energy_cost_vnd`, `explanation`, `also_matches` (`OptionKind[]`, mặc định `[]`), `duplicate_of` (`OptionKind | null`, mặc định `null`).
  - Gộp phương án trùng: hai phương án khả dụng có cùng `port_id` và cùng danh sách slot `(slot_start, power_kw)` được coi là trùng. Thứ tự ưu tiên giữ phương án gốc: `AI_RECOMMENDED` → `CHARGE_NOW` → `EARLIEST_FINISH`. Phương án gốc ghi các loại trùng vào `also_matches`; phương án trùng vẫn được trả về kèm `duplicate_of` trỏ tới loại gốc.
  - `same_price_note` (`string | null`): câu giải thích dựa trên khung giờ, tên mức giá và đơn giá thật khi mọi slot hợp lệ trong khoảng đỗ có cùng một mức giá; `null` khi khoảng đỗ đi qua nhiều mức giá hoặc không có phương án khả dụng.
  - `alternatives` (`AlternativeWindow[]`, mặc định `[]`): tối đa 3 khung giờ đến khác cùng trạm trong 24 giờ tới, giữ nguyên thời lượng đỗ, không chồng lấn nhau, thỏa giờ mở cửa và công suất dư (`_Residual`), rẻ hơn phương án `AI_RECOMMENDED` trong khoảng đỗ hiện tại ít nhất `ALT_MIN_SAVING_VND` (10.000 đ) hoặc `ALT_MIN_SAVING_RATIO` (10%). Mỗi phần tử gồm `arrival_time`, `departure_time`, `charge_window_start`, `charge_window_end`, `port_id`, `port_code`, `energy_kwh`, `energy_cost_vnd`, `saving_vnd`, `saving_ratio`, `tariff_tier`, `unit_price_vnd`, `tariff_summary`.
  - Xếp hạng: `shortfall_kwh` tăng dần → `energy_cost_vnd` tăng dần → kết thúc sớm hơn. `AI_RECOMMENDED` luôn đứng đầu.

## 2. Backend – Báo giá không ghi DB: `POST /api/v1/requests/quote`

- **Quyền**: `USER`.
- **Validate**: kiểm tra đủ 4 điều kiện như `POST /api/v1/requests` (trạm hoạt động, đầu nối tương thích, giờ mở cửa & horizon 24 h, SOC hợp lệ, không trùng lịch xe; bỏ qua `exclude_request_id` khi đổi phương án).
- **Hành vi**: đọc snapshot cụm, gọi `POST /ai/options`, rollback không ghi DB, ký `quote_id` (HMAC-SHA256, `QUOTE_TTL_SECONDS=120`).
- **Response 200**: `{quote_id, expires_at, reference_cost_vnd, same_price_note, alternatives[], options[]}` (mỗi phương án chuyển tiếp `also_matches`, `duplicate_of` và bổ sung `service_fee_vnd`, `total_vnd`, `idle_policy: {grace_minutes, rate, fee_per_block_vnd}`; mỗi phần tử `alternatives` bổ sung `service_fee_vnd`, `total_vnd`). Đặt lịch bằng `option_kind` của phương án gốc hoặc báo giá lại theo một khung trong `alternatives` (có kiểm tra trùng lịch xe) rồi đặt lịch đều hợp lệ.
- **Lỗi**: `422` kèm `suggestions` nếu vi phạm 4 điều kiện; `409 VEHICLE_REQUEST_OVERLAP` nếu trùng xe; `503` tiếng Việt nếu AI lỗi/timeout (App hiện lựa chọn đặt lịch để hệ thống tự xếp).

## 3. Backend – Tạo yêu cầu: `POST /api/v1/requests`

- Nhận thêm trường tùy chọn `quote_id`, `option_kind`, `custom_start`.
- Khi có `quote_id`: kiểm chữ ký HMAC, hạn 2 phút (`409 QUOTE_EXPIRED`), khớp payload (`422 QUOTE_MISMATCH`), và phương án khả dụng (`409 OPTION_UNAVAILABLE`). Lưu `option_kind`, `charge_window_start`, `charge_window_end`, `ai_recommended_cost_vnd` vào `charging_request` (`window_locked = FALSE` cho tới khi xác nhận).
- Giữ nguyên hash idempotency với payload cũ khi không truyền `quote_id`.

## 4. Backend – Xác nhận & Khóa cứng: `POST /api/v1/requests/{id}/confirm`

- Đặt `window_locked = TRUE` và chốt `charge_window_start/end` theo lịch hiện hành.
- Trả thêm `window_locked`, `charge_window_start`, `charge_window_end`, `commitment_text`:
  `"Giữ khung HH:MM–HH:MM ngày DD/MM tại <Tên trạm>. Hệ thống chỉ có thể đổi cổng, không đổi giờ."`

## 5. Backend – Kết quả lịch: `GET /api/v1/requests/{id}/schedule`

- Bổ sung các trường: `station_name`, `port_code`, `arrival_time`, `departure_time`, `charge_start`, `charge_end`, `option_kind`, `window_locked`, `commitment_text`, `price_breakdown[]` (gộp slot liền nhau cùng khung giá: `from`, `to`, `tariff_tier`, `unit_price_vnd`, `energy_kwh`, `cost_vnd`), `service_fee_vnd`, `idle_fee_vnd`, `total_vnd`, `ai_recommended_cost_vnd`, `idle_policy` (`grace_minutes`, `rate`, `fee_per_block_vnd`).
- Bất biến kế toán (`Decimal`): `total_vnd == Σ price_breakdown.cost_vnd + service_fee_vnd + idle_fee_vnd`.

## 6. Backend – Đổi phương án không cần hủy: `POST /api/v1/requests/{id}/reschedule`

- **Quyền**: `USER` chủ sở hữu; chỉ cho phép khi trạng thái là `SCHEDULED` hoặc `CONFIRMED` và chưa có phiên `IN_PROGRESS`.
- **Body**: `{quote_id, option_kind, custom_start?}`.
- **Hành vi**: xác thực báo giá (`409 QUOTE_EXPIRED` nếu hết hạn), khóa cụm, kiểm xung đột cổng/slot (`409`), tăng `version`, đánh dấu slot cũ `is_active = FALSE`, ghi slot mới, cập nhật khung giờ & cam kết, xếp job `USER_RESCHEDULE`.

## 7. Backend – Trình diễn rời trễ & phí chiếm cổng: `POST /api/v1/requests/{id}/simulate-overstay`

- **Quyền**: `USER` chủ sở hữu, phiên ở trạng thái `CHARGING`.
- **Body**: `{overstay_minutes: int, close_session?: bool}` (dữ liệu trả về gắn `"is_simulated": true`).
- **Công thức phí chiếm cổng (`Decimal`, làm tròn half-up tới đồng)**:
  - `idle_blocks = ceil(max(0, overstay_minutes - 15) / 15)`
  - `idle_fee_vnd = round(idle_blocks × 0.30 × (cost_energy_vnd + cost_service_vnd))`
  - Ví dụ kiểm chứng (phí sạc `40.208 đ`): `10 phút → 0 đ`, `25 phút → 12.062 đ`, `40 phút → 24.125 đ`.
- **Thông báo & sự kiện**:
  - `IDLE_FEE`: gửi khi hết ân hạn và mỗi khi tăng block (`"Bạn đang chiếm cổng P1, phí 12.062 đ mỗi 15 phút"`).
  - `PORT_OCCUPIED`: phát outbox event & tối ưu lại cụm khi xe kế tiếp bị ảnh hưởng:
    - Còn cổng tương thích cùng khung: đổi cổng giữ nguyên giờ, thông báo `SCHEDULE_CHANGED` (`port_only_change: true`, `"Đổi sang cổng P2, giờ giữ nguyên"`).
    - Không còn cổng tương thích: không tự dời giờ; gửi thông báo khẩn `PORT_OCCUPIED_OPTIONS` kèm `quote_id`, `expires_at`, và 2–3 phương án mới từ `/ai/options`.
