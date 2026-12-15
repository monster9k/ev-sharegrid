"""Thông báo đổi lịch có diff (ticket 15, EV-T10).

``schedule_change_notice(...)`` dựng tiêu đề, nội dung tiếng Việt và ``payload`` có cấu trúc
cho một request có lịch tương lai (cổng/slot) hoặc shortfall thay đổi giữa hai version.
Không đọc/ghi DB: ``ai_contract.save_schedule_version`` gom dữ liệu và ghi notification.
"""

from __future__ import annotations

from collections.abc import Iterable, Mapping, Sequence
from datetime import datetime, tzinfo
from decimal import Decimal
from typing import Any

from backend.clock import SLOT


TITLE = "Lịch sạc đã thay đổi"

TRIGGER_REASONS = {
    "NEW_BOOKING": "có yêu cầu sạc mới trong cụm",
    "USER_CANCEL": "có yêu cầu sạc trong cụm vừa bị hủy",
    "USER_RESCHEDULE": "người dùng đổi sang phương án lịch sạc mới",
    "LATE_CHECKIN": "có xe báo đến trễ",
    "LATE_ARRIVAL": "có xe báo đến trễ",
    "SESSION_STOPPED": "có xe dừng sạc sớm, cổng được giải phóng",
    "USER_STOPPED": "có xe dừng sạc sớm, cổng được giải phóng",
    "SESSION_COMPLETED": "có phiên sạc vừa hoàn tất, cổng được giải phóng",
    "SWEEP": "có yêu cầu quá giờ hoặc không đến được giải phóng chỗ",
    "WALKIN_HELD": "có xe đến trực tiếp được giữ cổng",
    "PORT_FAULT": "một cổng sạc chuyển sang bảo trì hoặc ngừng hoạt động",
    "PORT_OCCUPIED": "có xe trước chưa rời cổng quá thời gian ân hạn",
    "PORT_RESTORED": "một cổng sạc hoạt động trở lại",
    "PORT_STATUS_CHANGED": "trạng thái một cổng sạc thay đổi",
    "GRID_LIMIT_CHANGED": "trần công suất của cụm thay đổi",
    "CLUSTER_UPDATED": "thông tin cụm điều phối thay đổi",
    "STATION_VERIFIED": "có trạm được duyệt vào cụm",
    "STATION_UNVERIFIED": "một trạm trong cụm bị hủy duyệt",
    "STATION_LOCKED": "một trạm trong cụm bị khóa",
    "STATION_FAULT": "một trạm trong cụm tạm ngừng hoạt động",
    "STATION_RESTORED": "một trạm trong cụm hoạt động trở lại",
    "STATION_UPDATED": "thông tin một trạm trong cụm thay đổi",
    "STATION_STATUS_CHANGED": "trạng thái một trạm trong cụm thay đổi",
    "TARIFF_CHANGED": "biểu giá điện của cụm thay đổi",
    "PERIODIC": "tối ưu lại định kỳ mỗi 15 phút",
    "OPTIMIZATION_REQUESTED": "hệ thống tối ưu lại cụm",
}
UNKNOWN_REASON = "có thay đổi khác trong cụm"


def reason_for(trigger_codes: Sequence[str]) -> dict[str, Any]:
    codes = list(dict.fromkeys(code for code in trigger_codes if code))
    parts = list(dict.fromkeys(TRIGGER_REASONS.get(code, UNKNOWN_REASON) for code in codes))
    return {"codes": codes, "message": "; ".join(parts) or "hệ thống tối ưu lại cụm"}


def segments(
    slots: Iterable[tuple[int, datetime]], port_codes: Mapping[int, str], tz: tzinfo,
) -> list[dict[str, Any]]:
    """Gộp slot 15' liền nhau trên cùng cổng thành đoạn ``[start, end)``."""
    result: list[dict[str, Any]] = []
    current: dict[str, Any] | None = None
    for port_id, start in sorted(slots, key=lambda item: (item[1], item[0])):
        start = start.astimezone(tz)
        if current is not None and current["port_id"] == port_id and current["_end"] == start:
            current["_end"] = start + SLOT
            current["slots"] += 1
            continue
        current = {"port_id": port_id, "port_code": port_codes.get(port_id), "_start": start,
                   "_end": start + SLOT, "slots": 1}
        result.append(current)
    return [
        {"port_id": item["port_id"], "port_code": item["port_code"], "slots": item["slots"],
         "start": item["_start"].isoformat(), "end": item["_end"].isoformat()}
        for item in result
    ]


def _side(items: list[dict[str, Any]]) -> dict[str, Any]:
    return {
        "segments": items,
        "port_codes": list(dict.fromkeys(item["port_code"] for item in items)),
        "start": items[0]["start"] if items else None,
        "end": items[-1]["end"] if items else None,
    }


def _describe(items: list[dict[str, Any]]) -> str:
    if not items:
        return "không còn slot sạc"
    texts = []
    for item in items:
        start, end = datetime.fromisoformat(item["start"]), datetime.fromisoformat(item["end"])
        texts.append(f"cổng {item['port_code'] or item['port_id']} {start:%H:%M}–{end:%H:%M} ({start:%d/%m})")
    return ", ".join(texts)


def _kwh(value: Decimal) -> str:
    text = f"{value.normalize():f}" if value else "0"
    return text.replace(".", ",")


def schedule_change_notice(
    *,
    version: int,
    previous_version: int | None,
    run_id: int,
    job_id: int,
    cluster_id: int,
    trigger_codes: Sequence[str],
    old_slots: Iterable[tuple[int, datetime]],
    new_slots: Iterable[tuple[int, datetime]],
    port_codes: Mapping[int, str],
    old_shortfall_kwh: Decimal,
    new_shortfall_kwh: Decimal,
    tz: tzinfo,
) -> tuple[str, str, dict[str, Any]]:
    """Trả ``(title, body, payload)`` của notification SCHEDULE_CHANGED."""
    old = segments(old_slots, port_codes, tz)
    new = segments(new_slots, port_codes, tz)
    reason = reason_for(trigger_codes)
    old_short = old_shortfall_kwh.quantize(Decimal("0.001"))
    new_short = new_shortfall_kwh.quantize(Decimal("0.001"))
    old_side = _side(old)
    new_side = _side(new)
    port_only = bool(
        old
        and new
        and old_side["start"] == new_side["start"]
        and old_side["end"] == new_side["end"]
        and old_side["port_codes"] != new_side["port_codes"]
        and old_short == new_short
    )
    if port_only:
        ports_text = ", ".join(str(code) for code in new_side["port_codes"] if code) or "cổng mới"
        start_dt = datetime.fromisoformat(str(new_side["start"]))
        end_dt = datetime.fromisoformat(str(new_side["end"]))
        title = f"Đổi sang cổng {ports_text}, giờ giữ nguyên"
        body = (
            f"Đổi sang cổng {ports_text}, giờ giữ nguyên ({start_dt:%H:%M}–{end_dt:%H:%M} ngày {start_dt:%d/%m}). "
            f"Phiên bản lịch {version}. Lý do: {reason['message']}."
        )
    else:
        title = TITLE
        body = (
            f"Lịch sạc đã chuyển sang phiên bản {version}. "
            f"Trước: {_describe(old)}. Sau: {_describe(new)}."
        )
        if old_short != new_short:
            body += f" Điện còn thiếu: {_kwh(old_short)} → {_kwh(new_short)} kWh."
        body += f" Lý do: {reason['message']}."
    payload = {
        "kind": "SCHEDULE_DIFF",
        "version": version,
        "previous_version": previous_version,
        "run_id": run_id,
        "job_id": job_id,
        "cluster_id": cluster_id,
        "reason": reason,
        "old": old_side,
        "new": new_side,
        "port_only_change": port_only,
        "shortfall_kwh": {"old": float(old_short), "new": float(new_short)},
    }
    return title, body, payload


__all__ = ["TRIGGER_REASONS", "UNKNOWN_REASON", "reason_for", "schedule_change_notice", "segments"]
