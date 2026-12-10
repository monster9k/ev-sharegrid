"""Cam kết năng lượng sau khi người dùng xác nhận lịch (ticket 16, EV-T11, D-03).

Khi xác nhận, người dùng được hứa ``committed_kwh`` = kWh của lịch hiện hành trong các slot
kết thúc trước ``commit_until = departure_time − 15 phút``. Lịch hiện hành đã do solver xếp
dưới trần trạm/cụm, nên chỉ hứa phần dư địa thực sự còn (kiểm soát nhận).

Cam kết là ưu tiên mềm: solver không bị ép (không bao giờ nới trần). Khi một lượt tối ưu
làm phần điện đã xếp trước ``commit_until`` giảm xuống dưới cam kết, Backend ghi notification
khẩn ``COMMITMENT_BROKEN`` cho người dùng.
"""

from __future__ import annotations

from collections.abc import Mapping
from dataclasses import dataclass
from datetime import datetime, timedelta
from decimal import Decimal
from typing import Any
from zoneinfo import ZoneInfo


COMMIT_MARGIN = timedelta(minutes=15)
# Sai số so sánh kWh (NUMERIC(14,6)); nhỏ hơn mức này coi như không đổi.
TOLERANCE_KWH = Decimal("0.000001")
VN_TZ = ZoneInfo("Asia/Ho_Chi_Minh")
COMMITMENT_STATUSES = ("CONFIRMED", "CHARGING")

# kWh đã xếp trong lịch hiện hành của request ``cr`` kết thúc trước cr.commit_until.
_PLANNED_KWH_SQL = """
    COALESCE((
        SELECT SUM(sc.power_kw * 0.25)
        FROM schedule sc
        WHERE sc.request_id = cr.request_id
          AND sc.is_active = TRUE
          AND sc.slot_start + INTERVAL '15 minutes' <= {until}
    ), 0)
"""


def confirm(cursor: Any, request_id: int, user_id: int) -> dict[str, Any]:
    """Chuyển request sang CONFIRMED và chốt cam kết từ lịch hiện hành (trong transaction gọi)."""
    cursor.execute(
        f"""
        UPDATE charging_request cr
        SET status = 'CONFIRMED',
            commit_until = cr.departure_time - INTERVAL '15 minutes',
            committed_kwh = {_PLANNED_KWH_SQL.format(until="cr.departure_time - INTERVAL '15 minutes'")}
        WHERE cr.request_id = %s AND cr.user_id = %s
        RETURNING cr.committed_kwh, cr.commit_until
        """,
        (request_id, user_id),
    )
    row = cursor.fetchone()
    return fields(_value(row, "committed_kwh", 0), _value(row, "commit_until", 1))


def fields(committed_kwh: Any, commit_until: datetime | None) -> dict[str, Any]:
    """Hai trường cam kết trong phản hồi API: số kWh (float) và thời điểm ISO +07:00, hoặc None."""
    return {
        "committed_kwh": None if committed_kwh is None else float(committed_kwh),
        "commit_until": None if commit_until is None else commit_until.astimezone(VN_TZ).isoformat(),
    }


@dataclass(frozen=True)
class Progress:
    """Phần điện đã xếp trước ``commit_until`` của một request đang có cam kết."""

    request_id: int
    user_id: int
    committed_kwh: Decimal
    commit_until: datetime
    planned_kwh: Decimal


def progress(cursor: Any, cluster_id: int) -> dict[int, Progress]:
    """Cam kết và kWh đang xếp trước hạn cam kết, theo request còn hiệu lực trong cụm."""
    cursor.execute(
        f"""
        SELECT cr.request_id, cr.user_id, cr.committed_kwh, cr.commit_until,
               {_PLANNED_KWH_SQL.format(until="cr.commit_until")} AS planned_kwh
        FROM charging_request cr
        WHERE cr.cluster_id = %s
          AND cr.committed_kwh IS NOT NULL
          AND cr.status IN {COMMITMENT_STATUSES}
        """,
        (cluster_id,),
    )
    result = {}
    for row in cursor.fetchall():
        item = Progress(
            request_id=int(_value(row, "request_id", 0)),
            user_id=int(_value(row, "user_id", 1)),
            committed_kwh=Decimal(str(_value(row, "committed_kwh", 2))),
            commit_until=_value(row, "commit_until", 3),
            planned_kwh=Decimal(str(_value(row, "planned_kwh", 4))),
        )
        result[item.request_id] = item
    return result


def notify_broken(cursor: Any, before: Mapping[int, Progress], after: Mapping[int, Progress]) -> list[int]:
    """Ghi COMMITMENT_BROKEN cho request mà lượt này làm điện đã xếp giảm xuống dưới cam kết.

    Chỉ báo khi lượt này *làm giảm* (so với lịch trước lượt): request đã thiếu từ trước và
    không thiếu thêm thì không bị báo lại mỗi lượt.
    """
    broken = []
    for request_id, now in after.items():
        if now.planned_kwh >= now.committed_kwh - TOLERANCE_KWH:
            continue
        previous = before.get(request_id)
        if previous is not None and now.planned_kwh >= previous.planned_kwh - TOLERANCE_KWH:
            continue
        until = now.commit_until.astimezone(VN_TZ).strftime("%H:%M %d/%m")
        cursor.execute(
            """
            INSERT INTO notification (user_id, request_id, type, title, body)
            VALUES (%s, %s, 'COMMITMENT_BROKEN', %s, %s)
            """,
            (
                now.user_id,
                request_id,
                "Khẩn: lịch sạc không còn đủ điện đã cam kết",
                (
                    f"Lịch mới chỉ xếp {_kwh(now.planned_kwh)} kWh trước {until}, thấp hơn "
                    f"{_kwh(now.committed_kwh)} kWh đã cam kết khi bạn xác nhận "
                    f"(thiếu {_kwh(now.committed_kwh - now.planned_kwh)} kWh) vì trần công suất "
                    "trạm/cụm hoặc cổng thay đổi."
                ),
            ),
        )
        broken.append(request_id)
    return broken


def _kwh(value: Decimal) -> str:
    return f"{value:.2f}".replace(".", ",")


def _value(row: Any, key: str, index: int) -> Any:
    return row[key] if isinstance(row, Mapping) else row[index]
