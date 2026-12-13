"""Hợp đồng lỗi API dùng chung cho mọi route.

``{"detail": {"code": "<UPPER_SNAKE>", "message": "<tiếng Việt>", "details": {...}, "suggestions": [...]}}``;
FE hiển thị ``detail.message`` và rẽ nhánh theo ``detail.code``.
"""

from __future__ import annotations

import re
from typing import Any

from fastapi import FastAPI, HTTPException, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse


_CODE = re.compile(r"^[A-Z][A-Z0-9_]*$")


def api_error(
    status_code: int,
    code: str,
    message: str,
    details: dict[str, Any] | None = None,
    suggestions: list[Any] | None = None,
    *,
    headers: dict[str, str] | None = None,
    **detail_fields: Any,
) -> HTTPException:
    """Tạo HTTPException theo hợp đồng lỗi; ``raise api_error(...)`` ở route.

    ``details`` có thể truyền dạng dict hoặc từ khóa (``api_error(404, ..., station_id=7)``).
    """
    if not _CODE.match(code):
        raise ValueError(f"Mã lỗi phải dạng UPPER_SNAKE: {code!r}")
    return HTTPException(
        status_code=status_code,
        detail={
            "code": code,
            "message": message,
            "details": {**(details or {}), **detail_fields},
            "suggestions": suggestions or [],
        },
        headers=headers,
    )


def database_unavailable(message: str = "Cơ sở dữ liệu tạm thời không phản hồi. Vui lòng thử lại sau.",
                         exc: Exception | None = None) -> HTTPException:
    """503 DATABASE_UNAVAILABLE; ghi tên lớp ngoại lệ (không lộ chi tiết) khi có."""
    return api_error(503, "DATABASE_UNAVAILABLE", message, {"error": type(exc).__name__} if exc else None)


FIELD_LABELS = {
    "address": "Địa chỉ",
    "algorithm": "Thuật toán",
    "algorithms": "Thuật toán",
    "arrival_time": "Giờ đến",
    "band": "Khung giá",
    "centroid_lat": "Vĩ độ tâm cụm",
    "centroid_lng": "Kinh độ tâm cụm",
    "close_time": "Giờ đóng cửa",
    "cluster_id": "Cụm",
    "connector_type": "Đầu nối",
    "control_type": "Kiểu điều khiển",
    "current_password": "Mật khẩu hiện tại",
    "date": "Ngày",
    "day_type": "Loại ngày",
    "default_soc_target": "Mức pin mục tiêu mặc định",
    "delay_minutes": "Số phút đến trễ",
    "departure_time": "Giờ rời",
    "email": "Email",
    "end_time": "Giờ kết thúc",
    "expected_back_at": "Thời gian dự kiến hoạt động lại",
    "full_name": "Họ tên",
    "grid_limit_kw": "Trần công suất cụm",
    "horizon_hours": "Số giờ dự báo",
    "idempotency_key": "Khóa chống gửi trùng",
    "lat": "Vĩ độ",
    "license_plate": "Biển số",
    "limit": "Số dòng mỗi trang",
    "lng": "Kinh độ",
    "max_power_kw": "Công suất tối đa",
    "min_power_kw": "Công suất tối thiểu",
    "model_id": "Mẫu xe",
    "month": "Tháng",
    "name": "Tên",
    "new_arrival_time": "Giờ đến mới",
    "new_password": "Mật khẩu mới",
    "nickname": "Tên gợi nhớ",
    "offset": "Vị trí bắt đầu",
    "open_time": "Giờ mở cửa",
    "password": "Mật khẩu",
    "phone": "Số điện thoại",
    "plate": "Biển số",
    "plate_number": "Biển số",
    "port_code": "Mã cổng",
    "port_id": "Cổng",
    "price_vnd_kwh": "Giá điện",
    "province": "Tỉnh/thành",
    "radius_km": "Bán kính",
    "reason": "Lý do",
    "repeats": "Số lần lặp",
    "request_id": "Yêu cầu",
    "scenario_id": "Kịch bản",
    "seed": "Seed",
    "service_fee_vnd": "Phí dịch vụ",
    "soc_now": "Mức pin hiện tại",
    "soc_target": "Mức pin mục tiêu",
    "start_time": "Giờ bắt đầu",
    "station_id": "Trạm",
    "station_power_kw": "Công suất trạm",
    "status": "Trạng thái",
    "supported_vehicle_type": "Loại xe",
    "timezone": "Múi giờ",
    "valid_from": "Ngày hiệu lực",
    "vehicle_id": "Xe",
    "vehicle_type": "Loại xe",
}

_NUMBER_BOUNDS = {
    "greater_than": ("gt", "phải lớn hơn {}"),
    "greater_than_equal": ("ge", "phải từ {} trở lên"),
    "less_than": ("lt", "phải nhỏ hơn {}"),
    "less_than_equal": ("le", "không được lớn hơn {}"),
}

_TYPE_MESSAGES = {
    "missing": "chưa được nhập",
    "int_parsing": "phải là số nguyên",
    "int_type": "phải là số nguyên",
    "int_from_float": "phải là số nguyên",
    "float_parsing": "phải là số",
    "float_type": "phải là số",
    "decimal_parsing": "phải là số",
    "decimal_type": "phải là số",
    "finite_number": "phải là số hữu hạn",
    "bool_parsing": "phải là có hoặc không",
    "bool_type": "phải là có hoặc không",
    "string_type": "phải là chuỗi ký tự",
    "string_pattern_mismatch": "không đúng định dạng",
    "datetime_parsing": "không đúng định dạng ngày giờ",
    "datetime_from_date_parsing": "không đúng định dạng ngày giờ",
    "datetime_type": "không đúng định dạng ngày giờ",
    "timezone_aware": "phải kèm múi giờ",
    "date_parsing": "không đúng định dạng ngày",
    "date_from_datetime_parsing": "không đúng định dạng ngày",
    "date_type": "không đúng định dạng ngày",
    "time_parsing": "không đúng định dạng giờ (HH:MM)",
    "time_type": "không đúng định dạng giờ (HH:MM)",
    "list_type": "phải là danh sách",
    "dict_type": "phải là đối tượng JSON",
    "model_type": "phải là đối tượng JSON",
    "model_attributes_type": "phải là đối tượng JSON",
    "json_invalid": "không phải JSON hợp lệ",
    "json_type": "không phải JSON hợp lệ",
    "extra_forbidden": "không được chấp nhận",
    "uuid_parsing": "không đúng định dạng mã",
}


def _plain(value: Any) -> str:
    if isinstance(value, float) and value.is_integer():
        value = int(value)
    if isinstance(value, float):
        return f"{value:g}".replace(".", ",")
    return str(value)


def _field_name(loc: Any) -> tuple[str, str]:
    parts = list(loc or ())
    location = str(parts[0]) if parts and parts[0] in ("body", "query", "path", "header", "cookie") else ""
    if location:
        parts = parts[1:]
    names = [str(part) for part in parts if not isinstance(part, int)]
    path = ".".join(str(part) for part in parts)
    return location, (names[-1] if names else path)


_VIETNAMESE = re.compile(r"[àáảãạăằắẳẵặâầấẩẫậèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵđ]", re.I)


def _own_message(error: dict[str, Any]) -> str | None:
    text = str(error.get("msg", ""))
    for prefix in ("Value error, ", "Assertion failed, "):
        if text.startswith(prefix):
            return text[len(prefix):].strip().rstrip(".") or None
    return text.strip().rstrip(".") if _VIETNAMESE.search(text) else None


def _type_message(error: dict[str, Any]) -> str:
    kind = str(error.get("type", ""))
    ctx = error.get("ctx") or {}
    if kind in _NUMBER_BOUNDS:
        key, template = _NUMBER_BOUNDS[kind]
        return template.format(_plain(ctx[key])) if key in ctx else "nằm ngoài khoảng cho phép"
    if kind == "string_too_short":
        return f"cần ít nhất {ctx['min_length']} ký tự" if "min_length" in ctx else "quá ngắn"
    if kind == "string_too_long":
        return f"tối đa {ctx['max_length']} ký tự" if "max_length" in ctx else "quá dài"
    if kind == "too_short":
        return f"cần ít nhất {ctx['min_length']} mục" if "min_length" in ctx else "quá ít mục"
    if kind == "too_long":
        return f"tối đa {ctx['max_length']} mục" if "max_length" in ctx else "quá nhiều mục"
    if kind in ("literal_error", "enum"):
        expected = ctx.get("expected")
        return f"phải là một trong: {expected}" if expected else "không nằm trong danh sách cho phép"
    return _TYPE_MESSAGES.get(kind, "không hợp lệ")


def _sentence(text: str) -> str:
    return text[:1].upper() + text[1:]


def validation_failed(errors: list[dict[str, Any]]) -> HTTPException:
    items = []
    sentences = []
    for error in errors:
        location, field = _field_name(error.get("loc"))
        label = FIELD_LABELS.get(field, field) if field else None
        own = _own_message(error)
        text = own or _type_message(error)
        items.append({
            "field": field or None,
            "location": location or None,
            "label": label,
            "type": str(error.get("type", "")) or None,
            "message": _sentence(text),
        })
        prefixed = label and not (own and own[:1].isupper())
        sentences.append(_sentence(f"{label} {text}" if prefixed else text))
    message = "; ".join(sentences[:3]) or "Dữ liệu gửi lên không hợp lệ"
    if len(sentences) > 3:
        message += f" (và {len(sentences) - 3} lỗi khác)"
    return api_error(422, "VALIDATION_ERROR", message + ".", {"errors": items})


async def request_validation_handler(_request: Request, exc: RequestValidationError) -> JSONResponse:
    error = validation_failed(list(exc.errors()))
    return JSONResponse(status_code=error.status_code, content={"detail": error.detail})


def register_error_handlers(app: FastAPI) -> None:
    app.add_exception_handler(RequestValidationError, request_validation_handler)
