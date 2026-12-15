"""Cam kết năng lượng và khóa khung giờ sau khi người dùng xác nhận lịch (EV-N06, ticket 16)."""

from __future__ import annotations

from collections.abc import Mapping
from datetime import datetime
from typing import Any

from backend.clock import VN_TZ


COMMITMENT_STATUSES = ("CONFIRMED", "CHARGING")


def _to_dt(value: Any) -> datetime | None:
    if value is None:
        return None
    if isinstance(value, datetime):
        return value.astimezone(VN_TZ)
    return datetime.fromisoformat(str(value)).astimezone(VN_TZ)


def commitment_text(
    charge_start: Any,
    charge_end: Any,
    station_name: str | None = None,
) -> str:
    start_dt = _to_dt(charge_start)
    end_dt = _to_dt(charge_end)
    station_part = f" tại trạm {station_name}" if station_name else ""
    if start_dt is not None and end_dt is not None:
        return (
            f"Giữ khung {start_dt:%H:%M}–{end_dt:%H:%M} ngày {start_dt:%d/%m}{station_part}. "
            "Hệ thống chỉ có thể đổi cổng, không đổi giờ."
        )
    return f"Giữ cố định khung giờ sạc sau khi xác nhận{station_part}. Hệ thống chỉ có thể đổi cổng, không đổi giờ."


def confirm(cursor: Any, request_id: int, user_id: int) -> dict[str, Any]:
    cursor.execute(
        """
        WITH active_win AS (
            SELECT MIN(slot_start) AS win_start,
                   MAX(slot_start) + INTERVAL '15 minutes' AS win_end
            FROM schedule
            WHERE request_id = %s AND is_active = TRUE
        )
        UPDATE charging_request cr
        SET committed_kwh = CASE WHEN cr.status = 'CONFIRMED' AND cr.committed_kwh IS NOT NULL
                                 THEN cr.committed_kwh
                                 ELSE GREATEST(0, energy_needed_kwh - COALESCE(shortfall_kwh, 0)) END,
            commit_until = CASE WHEN cr.status = 'CONFIRMED' AND cr.commit_until IS NOT NULL
                                THEN cr.commit_until ELSE departure_time END,
            charge_window_start = CASE
                WHEN cr.status = 'CONFIRMED' AND cr.window_locked AND cr.charge_window_start IS NOT NULL
                    THEN cr.charge_window_start
                WHEN aw.win_start IS NOT NULL AND aw.win_start >= cr.arrival_time AND aw.win_end <= cr.departure_time
                    THEN aw.win_start
                ELSE cr.charge_window_start
            END,
            charge_window_end = CASE
                WHEN cr.status = 'CONFIRMED' AND cr.window_locked AND cr.charge_window_end IS NOT NULL
                    THEN cr.charge_window_end
                WHEN aw.win_start IS NOT NULL AND aw.win_start >= cr.arrival_time AND aw.win_end <= cr.departure_time
                    THEN aw.win_end
                ELSE cr.charge_window_end
            END,
            window_locked = TRUE,
            status = 'CONFIRMED'
        FROM active_win aw
        WHERE cr.request_id = %s AND cr.user_id = %s
        RETURNING cr.committed_kwh, cr.commit_until, cr.charge_window_start, cr.charge_window_end,
                  cr.window_locked,
                  (SELECT s.name FROM charging_station s WHERE s.station_id = cr.station_id) AS station_name
        """,
        (request_id, request_id, user_id),
    )
    row = cursor.fetchone()
    if row is None:
        return fields(None, None)
    committed_kwh = _value(row, "committed_kwh", 0)
    commit_until = _value(row, "commit_until", 1)
    win_start = _value_opt(row, "charge_window_start", 2)
    win_end = _value_opt(row, "charge_window_end", 3)
    locked = _value_opt(row, "window_locked", 4)
    station_name = _value_opt(row, "station_name", 5)
    result = fields(committed_kwh, commit_until)
    result.update({
        "window_locked": True if locked is None else bool(locked),
        "charge_window_start": None if win_start is None else _to_dt(win_start).isoformat(),
        "charge_window_end": None if win_end is None else _to_dt(win_end).isoformat(),
        "commitment_text": commitment_text(win_start, win_end, station_name),
    })
    return result


def fields(committed_kwh: Any, commit_until: datetime | None) -> dict[str, Any]:
    return {
        "committed_kwh": None if committed_kwh is None else float(committed_kwh),
        "commit_until": None if commit_until is None else commit_until.astimezone(VN_TZ).isoformat(),
    }


def _value(row: Any, key: str, index: int) -> Any:
    return row[key] if isinstance(row, Mapping) else row[index]


def _value_opt(row: Any, key: str, index: int) -> Any:
    if isinstance(row, Mapping):
        return row.get(key)
    return row[index] if len(row) > index else None
