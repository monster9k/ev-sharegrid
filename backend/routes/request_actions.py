"""Owner-checked lifecycle actions for charging requests."""

from __future__ import annotations

import logging
from collections.abc import Mapping
from datetime import datetime
from typing import Literal, Optional

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, model_validator

from backend import commitment, quote_token, walkin
from backend.clock import vn_iso
from backend.errors import api_error
from backend.jobs import enqueue_optimization, queued_fields
from backend.auth import AuthUser, require_roles
from backend.db import CONFLICT_ATTEMPTS, connect, dict_cursor, lock_conflict, retry_lock_conflicts

logger = logging.getLogger(__name__)


router = APIRouter(prefix="/api/v1/requests", tags=["Request Lifecycle"])


def _row_value(row, key: str, index: int):
    return row[key] if isinstance(row, Mapping) else row[index]


def _not_found():
    raise api_error(404, "REQUEST_NOT_FOUND", "Không tìm thấy yêu cầu sạc.")


@router.post("/{request_id}/confirm")
def confirm_request(
    request_id: int,
    user: AuthUser = Depends(require_roles("USER")),
):
    try:
        connection = connect()
    except Exception as exc:
        raise api_error(503, "DATABASE_UNAVAILABLE", "Không truy cập được dữ liệu yêu cầu sạc. Vui lòng thử lại sau.") from exc
    try:
        with connection:
            with dict_cursor(connection) as cursor:
                cursor.execute(
                    "SELECT status FROM charging_request WHERE request_id = %s AND user_id = %s FOR UPDATE",
                    (request_id, user.user_id),
                )
                row = cursor.fetchone()
                if row is None:
                    _not_found()
                status = _row_value(row, "status", 0)
                if status not in {"SCHEDULED", "CONFIRMED"}:
                    raise api_error(409, "INVALID_REQUEST_STATUS", f"Không thể xác nhận yêu cầu ở trạng thái {status}.",
                                    {"status": status})
                # Cam kết kWh (EV-N06): số kWh lịch hiện tại cấp được cho cả phiên, tới giờ rời.
                # Xác nhận lại không đổi cam kết đang có.
                promised = commitment.confirm(cursor, request_id, user.user_id)
    except HTTPException:
        raise
    except Exception as exc:
        raise api_error(503, "DATABASE_UNAVAILABLE", "Không xác nhận được yêu cầu sạc.") from exc
    finally:
        connection.close()
    return {"request_id": request_id, "status": "CONFIRMED", **promised}


def _cancel_once(connection, request_id: int, user: AuthUser) -> int:
    with connection:
        with dict_cursor(connection) as cursor:
            cursor.execute(
                "SELECT cluster_id, status, station_id, CURRENT_TIMESTAMP AS now FROM charging_request "
                "WHERE request_id = %s AND user_id = %s FOR UPDATE",
                (request_id, user.user_id),
            )
            row = cursor.fetchone()
            if row is None:
                _not_found()
            cluster_id = int(_row_value(row, "cluster_id", 0))
            status = _row_value(row, "status", 1)
            if status not in {"PENDING", "SCHEDULED", "CONFIRMED"}:
                raise api_error(409, "INVALID_REQUEST_STATUS", f"Không thể hủy yêu cầu ở trạng thái {status}.",
                                {"status": status})
            cursor.execute(
                "UPDATE charging_request SET status = 'CANCELLED' WHERE request_id = %s AND user_id = %s",
                (request_id, user.user_id),
            )
            cursor.execute(
                "UPDATE schedule SET is_active = FALSE WHERE request_id = %s AND is_active = TRUE "
                "AND slot_start + INTERVAL '15 minutes' > CURRENT_TIMESTAMP",
                (request_id,),
            )
            # Cùng transaction với việc hủy: cụm vào hàng đợi, worker xếp lại phần còn lại.
            job_id = enqueue_optimization(cursor, cluster_id, "USER_CANCEL", request_ids=[request_id])
            # Cổng có thể vừa rảnh (kể cả cổng walk-in này đang giữ): người chờ kế tiếp được giữ cổng.
            walkin.promote(cursor, int(_row_value(row, "station_id", 2)), at=_row_value(row, "now", 3))
            return job_id


def _write_failed(exc: Exception, message: str) -> HTTPException:
    conflict = lock_conflict(exc)
    if conflict is not None:
        logger.error("%s Vẫn gặp %s sau %d lần thử.", message, conflict, CONFLICT_ATTEMPTS)
        return api_error(
            503, "DATABASE_BUSY",
            "Hệ thống đang bận cập nhật lịch của cụm này. Vui lòng thử lại sau giây lát.",
            headers={"Retry-After": "1"},
        )
    logger.exception(message)
    return api_error(503, "DATABASE_UNAVAILABLE", message)


@router.post("/{request_id}/cancel")
def cancel_request(
    request_id: int,
    user: AuthUser = Depends(require_roles("USER")),
):
    try:
        connection = connect()
    except Exception as exc:
        raise api_error(503, "DATABASE_UNAVAILABLE", "Không truy cập được dữ liệu yêu cầu sạc. Vui lòng thử lại sau.") from exc
    try:
        job_id = retry_lock_conflicts(
            lambda: _cancel_once(connection, request_id, user), label=f"Hủy request {request_id}",
        )
    except HTTPException:
        raise
    except Exception as exc:
        raise _write_failed(exc, "Không hủy được yêu cầu sạc.") from exc
    finally:
        connection.close()

    return {"request_id": request_id, "status": "CANCELLED", **queued_fields(job_id)}


@router.post("/{request_id}/checkin")
def checkin_request(
    request_id: int,
    user: AuthUser = Depends(require_roles("USER")),
):
    try:
        connection = connect()
    except Exception as exc:
        raise api_error(503, "DATABASE_UNAVAILABLE", "Không truy cập được dữ liệu yêu cầu sạc. Vui lòng thử lại sau.") from exc
    session_id = None
    cluster_id = None
    is_late = False
    try:
        with connection:
            with dict_cursor(connection) as cursor:
                cursor.execute(
                    """
                    SELECT cluster_id, status, arrival_time, departure_time, soc_now,
                           CURRENT_TIMESTAMP AS checked_at
                    FROM charging_request
                    WHERE request_id = %s AND user_id = %s
                    FOR UPDATE
                    """,
                    (request_id, user.user_id),
                )
                row = cursor.fetchone()
                if row is None:
                    _not_found()
                cluster_id = int(_row_value(row, "cluster_id", 0))
                status = _row_value(row, "status", 1)
                arrival_time = _row_value(row, "arrival_time", 2)
                departure_time = _row_value(row, "departure_time", 3)
                soc_now = _row_value(row, "soc_now", 4)
                checked_at = _row_value(row, "checked_at", 5)
                if status not in {"SCHEDULED", "CONFIRMED"}:
                    raise api_error(409, "INVALID_REQUEST_STATUS", f"Không thể check-in yêu cầu ở trạng thái {status}.",
                                    {"status": status})
                if checked_at < arrival_time:
                    raise api_error(409, "CHECKIN_TOO_EARLY", "Chỉ được check-in từ giờ đến đã đặt.")
                if checked_at >= departure_time:
                    raise api_error(409, "DEPARTURE_PASSED", "Đã quá giờ rời của yêu cầu.")

                cursor.execute(
                    "SELECT session_id FROM charging_session WHERE request_id = %s AND status = 'IN_PROGRESS' AND end_time IS NULL FOR UPDATE",
                    (request_id,),
                )
                if cursor.fetchone() is not None:
                    raise api_error(409, "SESSION_ALREADY_ACTIVE", "Yêu cầu đã có phiên sạc đang chạy.")
                cursor.execute(
                    """
                    SELECT port_id FROM schedule
                    WHERE request_id = %s AND is_active = TRUE
                      AND slot_start + INTERVAL '15 minutes' > CURRENT_TIMESTAMP
                    ORDER BY slot_start LIMIT 1
                    FOR UPDATE
                    """,
                    (request_id,),
                )
                schedule = cursor.fetchone()
                if schedule is None:
                    raise api_error(409, "NO_ACTIVE_SLOT", "Chưa có slot sạc nào được xếp cho thời điểm check-in.")
                port_id = int(_row_value(schedule, "port_id", 0))
                cursor.execute(
                    """
                    INSERT INTO charging_session (request_id, port_id, start_time, soc_start, status, is_simulated)
                    VALUES (%s, %s, CURRENT_TIMESTAMP, %s, 'IN_PROGRESS', FALSE)
                    RETURNING session_id
                    """,
                    (request_id, port_id, soc_now),
                )
                session = cursor.fetchone()
                session_id = int(_row_value(session, "session_id", 0))
                # Walk-in đang chờ/giữ cổng đã ngồi vào cổng: rời hàng chờ ảo (ticket 19).
                cursor.execute(
                    """
                    UPDATE charging_request
                    SET status = 'CHARGING',
                        walkin_status = CASE WHEN is_walk_in THEN 'SEATED' END,
                        held_port_id = NULL, hold_expires_at = NULL
                    WHERE request_id = %s AND user_id = %s
                    """,
                    (request_id, user.user_id),
                )
                is_late = checked_at > arrival_time
                if is_late:
                    job_id = enqueue_optimization(cursor, cluster_id, "LATE_CHECKIN", request_ids=[request_id])
    except HTTPException:
        raise
    except Exception as exc:
        raise api_error(503, "DATABASE_UNAVAILABLE", "Không check-in được yêu cầu sạc.") from exc
    finally:
        connection.close()

    response = {"request_id": request_id, "session_id": session_id, "port_id": port_id, "status": "CHARGING"}
    if is_late:
        response.update(queued_fields(job_id))
    return response


class RescheduleRequestSchema(BaseModel):
    quote_id: str
    option_kind: Literal["AI_RECOMMENDED", "CHARGE_NOW", "EARLIEST_FINISH", "CUSTOM"]
    custom_start: Optional[datetime] = None

    @model_validator(mode="after")
    def validate_reschedule(self):
        if self.custom_start is not None and self.custom_start.tzinfo is None:
            raise ValueError("Giờ tự chọn phải kèm múi giờ")
        return self


def _reschedule_once(
    connection,
    request_id: int,
    body: RescheduleRequestSchema,
    user: AuthUser,
) -> dict:
    with connection:
        with dict_cursor(connection) as cursor:
            cursor.execute(
                "SELECT cluster_id FROM charging_request WHERE request_id = %s AND user_id = %s",
                (request_id, user.user_id),
            )
            found = cursor.fetchone()
            if found is None:
                _not_found()
            cluster_id = int(_row_value(found, "cluster_id", 0))
            cursor.execute("SELECT pg_advisory_xact_lock(%s)", (cluster_id,))
            cursor.execute(
                """
                SELECT cr.cluster_id, cr.station_id, cr.vehicle_id, cr.arrival_time, cr.departure_time,
                       cr.soc_now, cr.soc_target, cr.energy_needed_kwh, cr.hourly_rounding, cr.status,
                       st.name AS station_name
                FROM charging_request cr
                LEFT JOIN charging_station st ON st.station_id = cr.station_id
                WHERE cr.request_id = %s AND cr.user_id = %s
                FOR UPDATE OF cr
                """,
                (request_id, user.user_id),
            )
            row = cursor.fetchone()
            if row is None:
                _not_found()
            status = str(_row_value(row, "status", 9))
            if status not in {"SCHEDULED", "CONFIRMED"}:
                raise api_error(
                    409,
                    "INVALID_REQUEST_STATUS",
                    f"Không thể đổi phương án khi yêu cầu đang ở trạng thái {status}.",
                    {"status": status},
                )
            cursor.execute(
                "SELECT session_id FROM charging_session WHERE request_id = %s AND status = 'IN_PROGRESS' AND end_time IS NULL",
                (request_id,),
            )
            if cursor.fetchone() is not None:
                raise api_error(409, "SESSION_ALREADY_ACTIVE", "Không thể đổi phương án khi phiên sạc đã bắt đầu.")
            try:
                quoted = quote_token.verify_quote(
                    body.quote_id,
                    user_id=user.user_id,
                    vehicle_id=int(_row_value(row, "vehicle_id", 2)),
                    station_id=int(_row_value(row, "station_id", 1)),
                    arrival_time=_row_value(row, "arrival_time", 3),
                    departure_time=_row_value(row, "departure_time", 4),
                    soc_now=_row_value(row, "soc_now", 5),
                    soc_target=_row_value(row, "soc_target", 6),
                    hourly_rounding=bool(_row_value(row, "hourly_rounding", 8) or False),
                    option_kind=body.option_kind,
                    custom_start=body.custom_start,
                    exclude_request_id=request_id,
                )
            except quote_token.QuoteError as exc:
                raise api_error(exc.status_code, exc.code, exc.message) from exc

            cursor.execute(
                "SELECT COALESCE(MAX(version), 0) AS max_version FROM schedule WHERE request_id = %s",
                (request_id,),
            )
            max_ver_row = cursor.fetchone()
            new_version = int(_row_value(max_ver_row, "max_version", 0)) + 1

            cursor.execute(
                "UPDATE schedule SET is_active = FALSE WHERE request_id = %s AND is_active = TRUE",
                (request_id,),
            )

            quoted_slots = quoted["slots"]
            for slot_port_id, slot_start_iso, _kw, _unit in quoted_slots:
                slot_dt = datetime.fromisoformat(str(slot_start_iso))
                cursor.execute(
                    """
                    SELECT request_id FROM schedule
                    WHERE port_id = %s AND slot_start = %s AND is_active = TRUE
                    LIMIT 1
                    """,
                    (int(slot_port_id), slot_dt),
                )
                if cursor.fetchone() is not None:
                    raise api_error(
                        409,
                        "SLOT_NO_LONGER_AVAILABLE",
                        "Khung giờ này vừa được xe khác đặt trước. Vui lòng làm mới báo giá.",
                    )

            cursor.execute(
                """
                INSERT INTO optimization_run (
                    cluster_id, algorithm, trigger_type, status, solve_ms, seed, slot_minutes, n_requests
                ) VALUES (%s, 'USER_RESCHEDULE', 'USER_RESCHEDULE', 'FEASIBLE', 0, 42, 15, 1)
                RETURNING run_id
                """,
                (cluster_id,),
            )
            run_id = int(_row_value(cursor.fetchone(), "run_id", 0))
            cursor.execute(
                """
                INSERT INTO run_request (
                    run_id, request_id, allocated_kwh, shortfall_kwh,
                    expected_soc, estimated_cost_vnd, explanation
                ) VALUES (%s, %s, %s, %s, %s, %s, %s)
                """,
                (
                    run_id,
                    request_id,
                    quoted["energy_kwh"],
                    quoted["shortfall_kwh"],
                    quoted["expected_soc"],
                    quoted["energy_cost_vnd"],
                    quoted["explanation"],
                ),
            )
            for slot_port_id, slot_start_iso, slot_kw, slot_unit in quoted_slots:
                cursor.execute(
                    """
                    INSERT INTO schedule (
                        run_id, request_id, port_id, slot_start, power_kw, version, is_active, unit_price_vnd
                    ) VALUES (%s, %s, %s, %s, %s, %s, TRUE, %s)
                    """,
                    (
                        run_id,
                        request_id,
                        int(slot_port_id),
                        datetime.fromisoformat(str(slot_start_iso)),
                        slot_kw,
                        new_version,
                        slot_unit,
                    ),
                )

            keep_locked = status == "CONFIRMED"
            cursor.execute(
                """
                UPDATE charging_request
                SET option_kind = %s,
                    charge_window_start = %s,
                    charge_window_end = %s,
                    window_locked = %s,
                    shortfall_kwh = %s,
                    ai_recommended_cost_vnd = %s,
                    committed_kwh = CASE
                        WHEN status = 'CONFIRMED'
                            THEN GREATEST(0, energy_needed_kwh - %s)
                        ELSE committed_kwh
                    END
                WHERE request_id = %s AND user_id = %s
                """,
                (
                    quoted["option_kind"],
                    quoted["charge_window_start"],
                    quoted["charge_window_end"],
                    keep_locked,
                    quoted["shortfall_kwh"],
                    quoted["ai_recommended_cost_vnd"],
                    quoted["shortfall_kwh"],
                    request_id,
                    user.user_id,
                ),
            )
            job_id = enqueue_optimization(cursor, cluster_id, "USER_RESCHEDULE", request_ids=[request_id])
            station_name = _row_value(row, "station_name", 10)
            return {
                "request_id": request_id,
                "status": status,
                "version": new_version,
                "option_kind": quoted["option_kind"],
                "window_locked": keep_locked,
                "charge_start": vn_iso(quoted["charge_window_start"]),
                "charge_end": vn_iso(quoted["charge_window_end"]),
                "port_code": quoted["port_code"],
                "commitment_text": commitment.commitment_text(
                    quoted["charge_window_start"], quoted["charge_window_end"], station_name
                ),
                **queued_fields(job_id),
            }


@router.post("/{request_id}/reschedule")
def reschedule_request(
    request_id: int,
    body: RescheduleRequestSchema,
    user: AuthUser = Depends(require_roles("USER")),
):
    try:
        connection = connect()
    except Exception as exc:
        raise api_error(503, "DATABASE_UNAVAILABLE", "Không truy cập được dữ liệu yêu cầu sạc. Vui lòng thử lại sau.") from exc
    try:
        return retry_lock_conflicts(
            lambda: _reschedule_once(connection, request_id, body, user),
            label=f"Đổi phương án request {request_id}",
        )
    except HTTPException:
        raise
    except Exception as exc:
        raise _write_failed(exc, "Không đổi được phương án sạc.") from exc
    finally:
        connection.close()
