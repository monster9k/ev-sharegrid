import hashlib
import json
from collections.abc import Mapping
from datetime import datetime, timezone
from decimal import Decimal

from fastapi import HTTPException

from backend import quote_token, walkin
from backend.ai_contract import optimization_horizon
from backend.auth import AuthUser
from backend.booking_validation import check_booking
from backend.clock import VN_TZ
from backend.db import connect, dict_cursor
from backend.errors import api_error
from backend.jobs import enqueue_optimization, job_for_request
from backend.services.booking_schemas import BookingRequestSchema, WalkInSchema


def booking_hash(req: BookingRequestSchema) -> str:
    """SHA-256 hex của payload đặt lịch đã chuẩn hóa (không gồm idempotency_key).

    Cùng thời điểm viết ở múi giờ khác nhau, hay SOC 20 và 20.0, cho cùng một hash.
    """
    canonical = {
        "user_id": req.user_id,
        "vehicle_id": req.vehicle_id,
        "station_id": req.station_id,
        "arrival_time": req.arrival_time.astimezone(timezone.utc).isoformat(),
        "departure_time": req.departure_time.astimezone(timezone.utc).isoformat(),
        "soc_now": f"{Decimal(str(req.soc_now)):.2f}",
        "soc_target": f"{Decimal(str(req.soc_target)):.2f}",
    }
    if req.hourly_rounding:  # Chỉ thêm khi bật để hash của request cũ (chưa có tùy chọn) không đổi.
        canonical["hourly_rounding"] = True
    if req.quote_id is not None:
        canonical["quote_id"] = req.quote_id
    if req.option_kind is not None:
        canonical["option_kind"] = req.option_kind
    if req.custom_start is not None:
        canonical["custom_start"] = req.custom_start.astimezone(timezone.utc).isoformat()
    encoded = json.dumps(canonical, sort_keys=True, separators=(",", ":")).encode("utf-8")
    return hashlib.sha256(encoded).hexdigest()


def _column(row, name: str, index: int):
    return row[name] if isinstance(row, Mapping) else row[index]


def _find_idempotent_request(cursor, user_id: int, idempotency_key: str):
    """Khóa theo (user_id, khóa) tới hết transaction rồi tìm request đã tạo bằng khóa này.

    Khóa advisory hai tham số (không gian khóa tách với khóa cụm một tham số) làm hai lần
    bấm đồng thời cùng khóa chạy tuần tự: lần sau thấy request của lần trước.
    """
    cursor.execute(
        "SELECT pg_advisory_xact_lock(hashtext('charging_request.idempotency'), hashtext(%s))",
        (f"{user_id}:{idempotency_key}",),
    )
    cursor.execute(
        """
        SELECT request_id, cluster_id, energy_needed_kwh, request_hash
        FROM charging_request
        WHERE user_id = %s AND idempotency_key = %s
        """,
        (user_id, idempotency_key),
    )
    return cursor.fetchone()


def check_horizon(req: BookingRequestSchema) -> datetime:
    """422 nếu khung sạc ra ngoài horizon 24 giờ; trả ``horizon_end``."""
    horizon_start, horizon_end = optimization_horizon()
    if (
        req.arrival_time < horizon_start
        or req.arrival_time >= horizon_end
        or req.departure_time > horizon_end
    ):
        raise api_error(
            422, "OUTSIDE_HORIZON",
            "Chỉ nhận đặt lịch có toàn bộ khung sạc trong vòng 24 giờ tới; "
            f"horizon tối ưu hiện tại kết thúc lúc {horizon_end.isoformat(timespec='minutes')}.",
            horizon_start=horizon_start.isoformat(), horizon_end=horizon_end.isoformat(),
        )
    return horizon_end


def _validate_new_booking(connection, req: BookingRequestSchema, horizon_end: datetime) -> None:
    """Bốn điều kiện đầu nối/loại xe/giờ mở cửa/thời gian đỗ (422 có gợi ý, ticket 13).

    Chạy trong cùng transaction với việc lưu (không mượn thêm kết nối từ pool), trước khi ghi
    request và xếp job: lỗi trả đồng bộ, không có 202.
    """
    with dict_cursor(connection) as cursor:
        check_booking(
            cursor,
            user_id=req.user_id,
            vehicle_id=req.vehicle_id,
            station_id=req.station_id,
            arrival=req.arrival_time,
            departure=req.departure_time,
            horizon_end=horizon_end,
        )


def walk_in_hash(body: WalkInSchema) -> str:
    """Hash payload walk-in không gồm giờ đến: gửi lại muộn hơn vẫn là cùng một yêu cầu."""
    canonical = {
        "walk_in": True,
        "user_id": body.user_id,
        "vehicle_id": body.vehicle_id,
        "station_id": body.station_id,
        "departure_time": body.departure_time.astimezone(timezone.utc).isoformat(),
        "soc_now": f"{Decimal(str(body.soc_now)):.2f}",
        "soc_target": f"{Decimal(str(body.soc_target)):.2f}",
    }
    encoded = json.dumps(canonical, sort_keys=True, separators=(",", ":")).encode("utf-8")
    return hashlib.sha256(encoded).hexdigest()


def submit_booking(req: BookingRequestSchema, request_hash: str, user: AuthUser, *,
                    walk_in_at: datetime | None = None):
    """Đường đặt lịch duy nhất cho ``POST /requests`` và walk-in; trả (request_id, cluster_id, job_id, walk_in).

    ``walk_in_at``: giờ đến của walk-in; request mới được đưa vào hàng chờ của trạm trong cùng
    transaction, gửi lại cùng khóa trả trạng thái hàng chờ hiện tại.
    """
    if req.user_id != user.user_id:
        raise api_error(403, "FORBIDDEN", "Chỉ được tạo yêu cầu sạc cho tài khoản của chính mình.")
    try:
        connection = connect()
    except Exception as exc:
        raise api_error(503, "DATABASE_UNAVAILABLE", "Không truy cập được dữ liệu yêu cầu sạc. Vui lòng thử lại sau.") from exc
    walk_in_state = None
    try:
        with connection:
            with connection.cursor() as cursor:
                # Tra khóa trước khi kiểm horizon: gửi lại muộn vẫn nhận lại phản hồi cũ.
                existing = _find_idempotent_request(cursor, req.user_id, req.idempotency_key)
                if existing is not None:
                    if _column(existing, "request_hash", 3) != request_hash:
                        raise api_error(
                            422,
                            "IDEMPOTENCY_KEY_REUSED",
                            "Khóa idempotency này đã dùng cho một yêu cầu đặt lịch khác. "
                            "Hãy tạo khóa mới cho yêu cầu mới.",
                            idempotency_key=req.idempotency_key,
                        )
                    request_id = int(_column(existing, "request_id", 0))
                    cluster_id = int(_column(existing, "cluster_id", 1))
                    job_id = job_for_request(cursor, request_id)
                    if job_id is None:  # request tạo trước hàng đợi (ticket 10): xếp job mới
                        job_id = enqueue_optimization(
                            cursor, cluster_id, "NEW_BOOKING",
                            request_ids=[request_id],
                        )
                    if walk_in_at is not None:
                        walk_in_state = walkin.state(cursor, request_id, at=walk_in_at)
                else:
                    quoted = None
                    if req.quote_id is not None:
                        try:
                            quoted = quote_token.verify_quote(
                                req.quote_id,
                                user_id=req.user_id,
                                vehicle_id=req.vehicle_id,
                                station_id=req.station_id,
                                arrival_time=req.arrival_time,
                                departure_time=req.departure_time,
                                soc_now=req.soc_now,
                                soc_target=req.soc_target,
                                hourly_rounding=req.hourly_rounding,
                                option_kind=str(req.option_kind),
                                custom_start=req.custom_start,
                            )
                        except quote_token.QuoteError as exc:
                            raise api_error(exc.status_code, exc.code, exc.message) from exc
                    horizon_end = check_horizon(req)
                    _validate_new_booking(connection, req, horizon_end)
                    request_id, cluster_id, _energy_needed_kwh, outbox_event_id = _insert_booking(
                        cursor, req, request_hash, quoted=quoted
                    )
                    job_id = enqueue_optimization(
                        cursor, cluster_id, "NEW_BOOKING",
                        request_ids=[request_id], event_id=outbox_event_id,
                    )
                    if walk_in_at is not None:
                        walk_in_state = walkin.enter(cursor, request_id, at=walk_in_at)
    except HTTPException:
        raise
    except Exception as exc:
        raise api_error(500, "REQUEST_CREATE_FAILED", "Không tạo được yêu cầu sạc.") from exc
    finally:
        connection.close()
    return request_id, cluster_id, job_id, walk_in_state


def _insert_booking(cursor, req: BookingRequestSchema, request_hash: str, *, quoted: dict | None = None):
    """Kiểm tra xe/trạm/trùng giờ rồi ghi request PENDING + outbox NEW_BOOKING (cùng transaction)."""
    cursor.execute(
        """
        SELECT v.vehicle_id, v.user_id, vm.battery_kwh, vm.max_kw
        FROM vehicle v
        JOIN vehicle_model vm ON vm.model_id = v.model_id
        WHERE v.vehicle_id = %s AND v.user_id = %s AND v.archived_at IS NULL
        FOR UPDATE OF v
        """,
        (req.vehicle_id, req.user_id),
    )
    vehicle = cursor.fetchone()
    if vehicle is None:
        raise api_error(404, "VEHICLE_NOT_FOUND", "Không tìm thấy xe của tài khoản này.")
    battery_kwh = _column(vehicle, "battery_kwh", 2)
    max_kw = _column(vehicle, "max_kw", 3)

    cursor.execute(
        """
        SELECT s.station_id, s.cluster_id
        FROM charging_station s
        JOIN grid_cluster gc ON gc.cluster_id = s.cluster_id
        WHERE s.station_id = %s AND s.status = 'ACTIVE' AND gc.status = 'ACTIVE'
        """,
        (req.station_id,),
    )
    station = cursor.fetchone()
    if station is None:
        raise api_error(404, "STATION_NOT_FOUND", "Không tìm thấy trạm sạc đang hoạt động.")
    cluster_id = int(_column(station, "cluster_id", 1))

    cursor.execute(
        """
        SELECT request_id
        FROM charging_request
        WHERE vehicle_id = %s
          AND status NOT IN ('DONE', 'CANCELLED', 'NO_SHOW', 'FAILED')
          AND arrival_time < %s
          AND departure_time > %s
        LIMIT 1
        """,
        (req.vehicle_id, req.departure_time, req.arrival_time),
    )
    overlapping = cursor.fetchone()
    if overlapping is not None:
        raise api_error(
            409, "VEHICLE_REQUEST_OVERLAP", "Xe này đã có yêu cầu sạc trùng khung giờ. Hãy sửa hoặc hủy yêu cầu cũ.",
            vehicle_id=req.vehicle_id,
            conflicting_request_id=int(_column(overlapping, "request_id", 0)),
        )

    soc_now = Decimal(str(req.soc_now))
    soc_target = Decimal(str(req.soc_target))
    eta = Decimal("0.90")
    option_kind = quoted["option_kind"] if quoted is not None else None
    window_start = quoted["charge_window_start"] if quoted is not None else None
    window_end = quoted["charge_window_end"] if quoted is not None else None
    ai_rec_cost = quoted["ai_recommended_cost_vnd"] if quoted is not None else None
    cursor.execute(
        """
        INSERT INTO charging_request (
            user_id, vehicle_id, cluster_id, station_id, idempotency_key, request_hash,
            arrival_time, departure_time, soc_now, soc_target,
            battery_kwh_snapshot, max_kw_snapshot, eta, energy_needed_kwh, status,
            option_kind, charge_window_start, charge_window_end, window_locked, ai_recommended_cost_vnd,
            hourly_rounding
        ) VALUES (
            %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s,
            ((%s::numeric - %s::numeric) / 100 * %s::numeric) / %s::numeric,
            'PENDING', %s, %s, %s, FALSE, %s, %s
        )
        RETURNING request_id, cluster_id, energy_needed_kwh
        """,
        (
            req.user_id,
            req.vehicle_id,
            cluster_id,
            req.station_id,
            req.idempotency_key,
            request_hash,
            req.arrival_time,
            req.departure_time,
            soc_now,
            soc_target,
            battery_kwh,
            max_kw,
            eta,
            soc_target,
            soc_now,
            battery_kwh,
            eta,
            option_kind,
            window_start,
            window_end,
            ai_rec_cost,
            req.hourly_rounding,
        ),
    )
    inserted = cursor.fetchone()
    request_id = int(_column(inserted, "request_id", 0))
    cluster_id = int(_column(inserted, "cluster_id", 1))
    energy_needed_kwh = _column(inserted, "energy_needed_kwh", 2)

    # dedupe_key UNIQUE toàn cục: gắn user_id để hai người dùng cùng khóa không đụng nhau.
    dedupe = "booking:" + hashlib.sha256(
        f"{req.user_id}:{req.idempotency_key}".encode("utf-8")
    ).hexdigest()
    cursor.execute(
        """
        INSERT INTO outbox_event (
            cluster_id, aggregate_type, aggregate_id, event_type, payload_json, dedupe_key
        ) VALUES (%s, 'CHARGING_REQUEST', %s, 'NEW_BOOKING', %s::jsonb, %s)
        RETURNING event_id
        """,
        (cluster_id, request_id, json.dumps({"request_id": request_id}), dedupe),
    )
    event_row = cursor.fetchone()
    return request_id, cluster_id, energy_needed_kwh, int(_column(event_row, "event_id", 0))


def walk_in_status(request_id: int, user_id: int) -> dict:
    """Vị trí trong hàng chờ ảo, ETA ước tính, hoặc cổng đang được giữ của một walk-in."""
    try:
        connection = connect()
    except Exception as exc:
        raise api_error(503, "DATABASE_UNAVAILABLE", "Cơ sở dữ liệu tạm thời không phản hồi.") from exc
    try:
        with connection:
            with dict_cursor(connection) as cursor:
                cursor.execute(
                    "SELECT 1 FROM charging_request WHERE request_id = %s AND user_id = %s AND is_walk_in",
                    (request_id, user_id),
                )
                if cursor.fetchone() is None:
                    raise api_error(404, "WALK_IN_NOT_FOUND", "Không tìm thấy yêu cầu walk-in.",
                                    request_id=request_id)
                result = walkin.state(cursor, request_id, at=datetime.now(VN_TZ))
    except HTTPException:
        raise
    except Exception as exc:
        raise api_error(503, "DATABASE_UNAVAILABLE", "Cơ sở dữ liệu tạm thời không phản hồi.") from exc
    finally:
        connection.close()
    return result
