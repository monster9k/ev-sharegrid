from __future__ import annotations

import base64
import hashlib
import hmac
import json
import os
import secrets
import zlib
from collections.abc import Mapping
from datetime import datetime, timezone
from decimal import Decimal
from typing import Any


_EPHEMERAL_SECRET = secrets.token_bytes(32)


class QuoteError(ValueError):
    def __init__(self, status_code: int, code: str, message: str) -> None:
        super().__init__(message)
        self.status_code = status_code
        self.code = code
        self.message = message


def _secret() -> bytes:
    raw = os.getenv("QUOTE_SECRET") or os.getenv("JWT_SECRET") or ""
    encoded = raw.encode("utf-8")
    if len(encoded) >= 16:
        return encoded
    return _EPHEMERAL_SECRET


def _b64encode(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode("ascii")


def _b64decode(text: str) -> bytes:
    return base64.urlsafe_b64decode(text + "=" * (-len(text) % 4))


def _utc_iso(value: datetime | str) -> str:
    dt = value if isinstance(value, datetime) else datetime.fromisoformat(str(value))
    return dt.astimezone(timezone.utc).isoformat(timespec="seconds")


def _soc_str(value: Any) -> str:
    return f"{Decimal(str(value)):.2f}"


def sign_quote(
    *,
    user_id: int,
    vehicle_id: int,
    station_id: int,
    cluster_id: int,
    arrival_time: datetime,
    departure_time: datetime,
    soc_now: Any,
    soc_target: Any,
    hourly_rounding: bool,
    expires_at: datetime,
    options: list[Mapping[str, Any]],
    reference_cost_vnd: Decimal | None,
    ai_recommended_cost_vnd: Decimal | None,
    exclude_request_id: int | None = None,
) -> str:
    compact_options: dict[str, dict[str, Any]] = {}
    for opt in options:
        kind = str(opt["option_kind"])
        compact_options[kind] = {
            "ok": bool(opt.get("available")),
            "ws": opt.get("charge_window_start"),
            "we": opt.get("charge_window_end"),
            "pid": opt.get("port_id"),
            "pc": opt.get("port_code"),
            "ec": str(opt.get("energy_cost_vnd", 0)),
            "sf": str(opt.get("service_fee_vnd", 0)),
            "ek": str(opt.get("energy_kwh", 0)),
            "sh": str(opt.get("shortfall_kwh", 0)),
            "es": str(opt.get("expected_soc", 0)),
            "ex": str(opt.get("explanation") or ""),
            "ur": opt.get("unavailable_reason"),
            "sl": [
                [
                    slot.get("port_id") or opt.get("port_id"),
                    slot["slot_start"],
                    float(slot["power_kw"]),
                    float(slot["unit_price_vnd"]),
                ]
                for slot in opt.get("slots", [])
            ],
        }
    payload = {
        "v": 1,
        "u": int(user_id),
        "vh": int(vehicle_id),
        "st": int(station_id),
        "cl": int(cluster_id),
        "arr": _utc_iso(arrival_time),
        "dep": _utc_iso(departure_time),
        "sn": _soc_str(soc_now),
        "sg": _soc_str(soc_target),
        "hr": bool(hourly_rounding),
        "ex": int(exclude_request_id) if exclude_request_id is not None else None,
        "exp": int(expires_at.astimezone(timezone.utc).timestamp()),
        "ref": str(reference_cost_vnd) if reference_cost_vnd is not None else None,
        "ai": str(ai_recommended_cost_vnd) if ai_recommended_cost_vnd is not None else None,
        "opts": compact_options,
    }
    raw = zlib.compress(json.dumps(payload, ensure_ascii=False, separators=(",", ":")).encode("utf-8"), level=6)
    body = _b64encode(raw)
    sig = hmac.new(_secret(), body.encode("ascii"), hashlib.sha256).digest()
    return f"q1.{body}.{_b64encode(sig)}"


def verify_quote(
    quote_id: str,
    *,
    user_id: int,
    vehicle_id: int,
    station_id: int,
    arrival_time: datetime,
    departure_time: datetime,
    soc_now: Any,
    soc_target: Any,
    hourly_rounding: bool,
    option_kind: str,
    custom_start: datetime | None = None,
    now: datetime | None = None,
    exclude_request_id: int | None = None,
) -> dict[str, Any]:
    try:
        prefix, body, encoded_sig = quote_id.split(".", 2)
        if prefix != "q1":
            raise ValueError("prefix")
        expected = hmac.new(_secret(), body.encode("ascii"), hashlib.sha256).digest()
        if not hmac.compare_digest(expected, _b64decode(encoded_sig)):
            raise ValueError("sig")
        payload = json.loads(zlib.decompress(_b64decode(body)).decode("utf-8"))
        if payload.get("v") != 1:
            raise ValueError("version")
    except Exception as exc:
        raise QuoteError(422, "INVALID_QUOTE", "Mã báo giá không hợp lệ. Vui lòng báo giá lại.") from exc

    current = (now or datetime.now(timezone.utc)).astimezone(timezone.utc)
    if int(current.timestamp()) > int(payload["exp"]):
        raise QuoteError(
            409,
            "QUOTE_EXPIRED",
            "Báo giá đã hết hiệu lực sau 2 phút. Vui lòng làm mới báo giá để chọn lại lịch sạc.",
        )

    expected_fields = {
        "u": int(user_id),
        "vh": int(vehicle_id),
        "st": int(station_id),
        "arr": _utc_iso(arrival_time),
        "dep": _utc_iso(departure_time),
        "sn": _soc_str(soc_now),
        "sg": _soc_str(soc_target),
        "hr": bool(hourly_rounding),
    }
    for key, val in expected_fields.items():
        if payload.get(key) != val:
            raise QuoteError(
                422,
                "QUOTE_MISMATCH",
                "Thông tin đặt lịch không khớp với báo giá đã chọn. Vui lòng báo giá lại.",
            )
    if exclude_request_id is not None and payload.get("ex") not in (None, int(exclude_request_id)):
        raise QuoteError(
            422,
            "QUOTE_MISMATCH",
            "Báo giá không áp dụng cho yêu cầu sạc này. Vui lòng báo giá lại.",
        )

    options = payload.get("opts") or {}
    chosen = options.get(option_kind)
    if chosen is None:
        raise QuoteError(
            422,
            "OPTION_NOT_IN_QUOTE",
            "Phương án đã chọn không có trong báo giá. Vui lòng báo giá lại.",
        )
    if not chosen.get("ok"):
        reason = chosen.get("ur") or "Khung giờ này hiện không còn khả dụng."
        raise QuoteError(409, "OPTION_UNAVAILABLE", str(reason))
    if not chosen.get("ws") or not chosen.get("we"):
        raise QuoteError(409, "OPTION_UNAVAILABLE", "Phương án không có khung giờ sạc hợp lệ.")
    if option_kind == "CUSTOM" and custom_start is not None:
        if _utc_iso(custom_start) != _utc_iso(chosen["ws"]):
            raise QuoteError(
                422,
                "QUOTE_MISMATCH",
                "Giờ bắt đầu tự chọn không khớp với báo giá. Vui lòng báo giá lại.",
            )

    return {
        "cluster_id": int(payload["cl"]),
        "option_kind": option_kind,
        "charge_window_start": datetime.fromisoformat(str(chosen["ws"])),
        "charge_window_end": datetime.fromisoformat(str(chosen["we"])),
        "port_id": int(chosen["pid"]) if chosen.get("pid") is not None else None,
        "port_code": chosen.get("pc"),
        "energy_cost_vnd": Decimal(str(chosen["ec"])),
        "service_fee_vnd": Decimal(str(chosen["sf"])),
        "energy_kwh": Decimal(str(chosen["ek"])),
        "shortfall_kwh": Decimal(str(chosen["sh"])),
        "expected_soc": Decimal(str(chosen["es"])),
        "explanation": str(chosen.get("ex") or ""),
        "slots": chosen.get("sl") or [],
        "reference_cost_vnd": Decimal(str(payload["ref"])) if payload.get("ref") is not None else None,
        "ai_recommended_cost_vnd": Decimal(str(payload["ai"])) if payload.get("ai") is not None else None,
    }
