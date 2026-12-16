from datetime import datetime, timedelta
from decimal import Decimal

from fastapi import HTTPException

from backend import idle_policy, quote_token, tariff_book
from backend.ai_contract import AIUpstreamError, build_cluster_snapshot, fetch_schedule_options, to_ai_connector
from backend.auth import AuthUser
from backend.booking_validation import check_booking
from backend.clock import SLOT, SLOT_HOURS, VN_TZ, vn_iso
from backend.db import connect, dict_cursor
from backend.errors import api_error
from backend.money import dec as money_dec, money, to_json
from backend.services.booking import check_horizon
from backend.services.booking_schemas import QuoteRequestSchema


def build_quote(req: QuoteRequestSchema, user: AuthUser) -> dict:
    effective_user_id = user.user_id if req.user_id is None else req.user_id
    if effective_user_id != user.user_id:
        raise api_error(403, "FORBIDDEN", "Chỉ được xem báo giá lịch sạc cho tài khoản của chính mình.")
    horizon_end = check_horizon(req)
    try:
        connection = connect()
    except Exception as exc:
        raise api_error(503, "DATABASE_UNAVAILABLE", "Không truy cập được dữ liệu để báo giá. Vui lòng thử lại sau.") from exc
    try:
        with dict_cursor(connection) as cursor:
            if req.exclude_request_id is not None:
                cursor.execute(
                    "SELECT request_id FROM charging_request WHERE request_id = %s AND user_id = %s",
                    (req.exclude_request_id, user.user_id),
                )
                if cursor.fetchone() is None:
                    raise api_error(404, "REQUEST_NOT_FOUND", "Không tìm thấy yêu cầu sạc cần đổi phương án.")
            check_booking(
                cursor,
                user_id=user.user_id,
                vehicle_id=req.vehicle_id,
                station_id=req.station_id,
                arrival=req.arrival_time,
                departure=req.departure_time,
                horizon_end=horizon_end,
            )
            cursor.execute(
                """
                SELECT v.vehicle_id, vm.battery_kwh, vm.max_kw, vm.connector_type
                FROM vehicle v
                JOIN vehicle_model vm ON vm.model_id = v.model_id
                WHERE v.vehicle_id = %s AND v.user_id = %s AND v.archived_at IS NULL
                """,
                (req.vehicle_id, user.user_id),
            )
            vehicle = cursor.fetchone()
            if vehicle is None:
                raise api_error(404, "VEHICLE_NOT_FOUND", "Không tìm thấy xe của tài khoản này.")
            cursor.execute(
                """
                SELECT s.station_id, s.cluster_id, s.name, s.service_fee_vnd
                FROM charging_station s
                JOIN grid_cluster gc ON gc.cluster_id = s.cluster_id
                WHERE s.station_id = %s AND s.status = 'ACTIVE' AND gc.status = 'ACTIVE'
                """,
                (req.station_id,),
            )
            station = cursor.fetchone()
            if station is None:
                raise api_error(404, "STATION_NOT_FOUND", "Không tìm thấy trạm sạc đang hoạt động.")
            cluster_id = int(station["cluster_id"])
            cursor.execute(
                """
                SELECT request_id
                FROM charging_request
                WHERE vehicle_id = %s
                  AND status NOT IN ('DONE', 'CANCELLED', 'NO_SHOW', 'FAILED')
                  AND (%s IS NULL OR request_id <> %s)
                  AND arrival_time < %s
                  AND departure_time > %s
                LIMIT 1
                """,
                (req.vehicle_id, req.exclude_request_id, req.exclude_request_id, req.departure_time, req.arrival_time),
            )
            overlapping = cursor.fetchone()
            if overlapping is not None:
                raise api_error(
                    409,
                    "VEHICLE_REQUEST_OVERLAP",
                    "Xe này đã có yêu cầu sạc trùng khung giờ. Hãy sửa hoặc hủy yêu cầu cũ.",
                    vehicle_id=req.vehicle_id,
                    conflicting_request_id=int(overlapping["request_id"]),
                )
            cursor.execute(
                """
                SELECT port_id, port_code, connector_type, max_power_kw, status
                FROM port
                WHERE station_id = %s
                """,
                (req.station_id,),
            )
            station_ports = cursor.fetchall()
            snapshot = build_cluster_snapshot(cursor, cluster_id, 0)
            soc_now = Decimal(str(req.soc_now))
            soc_target = Decimal(str(req.soc_target))
            battery_kwh = money_dec(vehicle["battery_kwh"])
            eta = Decimal("0.90")
            energy_needed_kwh = ((soc_target - soc_now) / Decimal(100) * battery_kwh) / eta
            connector_ai = to_ai_connector(str(vehicle["connector_type"]))
            compat_max_kw = max(
                (
                    float(p["max_power_kw"])
                    for p in station_ports
                    if p["status"] == "ACTIVE" and to_ai_connector(str(p["connector_type"])) == connector_ai
                ),
                default=0.0,
            )
            ref_kw = tariff_book.charge_now_power(compat_max_kw, vehicle["max_kw"])
            ref_end = tariff_book.charge_now_end(req.arrival_time, ref_kw, float(energy_needed_kwh))
            try:
                intervals = tariff_book.timeline(
                    cursor,
                    cluster_id,
                    req.arrival_time,
                    max(req.departure_time, ref_end, req.arrival_time + SLOT),
                )
                reference_cost_dec = tariff_book.charge_now_cost(
                    intervals, req.arrival_time, ref_kw, float(energy_needed_kwh)
                )
            except tariff_book.TariffUnavailableError:
                reference_cost_dec = None
            connection.rollback()
    except HTTPException:
        raise
    except Exception as exc:
        raise api_error(503, "DATABASE_UNAVAILABLE", "Không tải được dữ liệu cụm để báo giá.") from exc
    finally:
        connection.close()

    request_input: dict[str, object] = {
        "station_id": int(req.station_id),
        "connector_type": connector_ai,
        "arrival_time": req.arrival_time.astimezone(VN_TZ).isoformat(timespec="seconds"),
        "departure_time": req.departure_time.astimezone(VN_TZ).isoformat(timespec="seconds"),
        "energy_needed_kwh": round(float(energy_needed_kwh), 6),
        "vehicle_max_kw": float(vehicle["max_kw"]),
        "battery_capacity_kwh": float(battery_kwh),
        "current_soc_pct": float(soc_now),
        "eta": float(eta),
    }
    custom_start_iso = (
        req.custom_start.astimezone(VN_TZ).isoformat(timespec="seconds")
        if req.custom_start is not None
        else None
    )
    if req.exclude_request_id is not None:
        request_input["exclude_request_id"] = int(req.exclude_request_id)

    try:
        ai_options = fetch_schedule_options(snapshot, request_input, custom_start=custom_start_iso)
    except AIUpstreamError as exc:
        raise api_error(503, "AI_UNAVAILABLE", exc.detail) from exc

    port_by_id = {str(p["port_id"]): p for p in station_ports}
    station_service_fee = money(station.get("service_fee_vnd") or 0)
    enriched: list[dict[str, object]] = []
    ai_recommended_energy_dec: Decimal | None = None
    ai_recommended_total_dec: Decimal | None = None
    charge_now_energy_dec: Decimal | None = None

    for opt in ai_options.options:
        p_info = port_by_id.get(str(opt.port_id)) if opt.port_id is not None else None
        port_id_int = int(opt.port_id) if opt.port_id is not None else None
        port_code = opt.port_code or (p_info.get("port_code") if p_info else None)
        slots_out = []
        for slot in opt.slots:
            s_start = slot.slot_start.astimezone(VN_TZ)
            s_end = s_start + SLOT
            s_energy = money_dec(slot.power_kw) * SLOT_HOURS
            s_unit = money(slot.unit_price_vnd)
            s_cost = money(slot.slot_cost_vnd)
            slots_out.append({
                "slot_start": s_start.isoformat(),
                "slot_end": s_end.isoformat(),
                "port_id": port_id_int,
                "port_code": port_code,
                "power_kw": float(slot.power_kw),
                "energy_kwh": round(float(s_energy), 4),
                "tariff_tier": slot.tariff_tier,
                "unit_price_vnd": float(s_unit),
                "slot_cost_vnd": float(s_cost),
            })
        price_breakdown, energy_cost_dec = idle_policy.build_price_breakdown(slots_out)
        if not slots_out and opt.available:
            energy_cost_dec = money(opt.energy_cost_vnd)
        svc_dec = station_service_fee if (opt.available and slots_out) else Decimal("0")
        total_dec = money(energy_cost_dec + svc_dec) if opt.available else Decimal("0")
        if opt.option_kind.value == "AI_RECOMMENDED" and opt.available:
            ai_recommended_energy_dec = energy_cost_dec
            ai_recommended_total_dec = total_dec
        if opt.option_kind.value == "CHARGE_NOW" and opt.available:
            charge_now_energy_dec = energy_cost_dec
        enriched.append({
            "option_kind": opt.option_kind.value,
            "charge_window_start": vn_iso(opt.charge_window_start),
            "charge_window_end": vn_iso(opt.charge_window_end),
            "port_id": port_id_int,
            "port_code": port_code,
            "slots": slots_out,
            "price_breakdown": price_breakdown,
            "energy_kwh": round(float(opt.energy_kwh), 4),
            "expected_soc": round(float(opt.expected_soc), 1),
            "shortfall_kwh": round(float(opt.shortfall_kwh), 4),
            "energy_cost_vnd": float(energy_cost_dec),
            "service_fee_vnd": float(svc_dec),
            "total_vnd": float(total_dec),
            "idle_policy": idle_policy.policy_summary(total_dec),
            "available": bool(opt.available),
            "unavailable_reason": opt.unavailable_reason,
            "explanation": opt.explanation,
            "also_matches": [kind.value for kind in opt.also_matches],
            "duplicate_of": opt.duplicate_of.value if opt.duplicate_of is not None else None,
        })

    for item in enriched:
        if item["available"] and ai_recommended_total_dec is not None:
            item["delta_vs_ai_vnd"] = float(money(money_dec(item["total_vnd"]) - ai_recommended_total_dec))
        else:
            item["delta_vs_ai_vnd"] = None

    if reference_cost_dec is None and charge_now_energy_dec is not None:
        reference_cost_dec = charge_now_energy_dec

    ttl_seconds = idle_policy.quote_ttl_seconds()
    now_vn = datetime.now(VN_TZ)
    expires_at = now_vn + timedelta(seconds=ttl_seconds)
    signed = quote_token.sign_quote(
        user_id=user.user_id,
        vehicle_id=req.vehicle_id,
        station_id=req.station_id,
        cluster_id=cluster_id,
        arrival_time=req.arrival_time,
        departure_time=req.departure_time,
        soc_now=req.soc_now,
        soc_target=req.soc_target,
        hourly_rounding=req.hourly_rounding,
        expires_at=expires_at,
        options=enriched,
        reference_cost_vnd=reference_cost_dec,
        ai_recommended_cost_vnd=ai_recommended_energy_dec,
        exclude_request_id=req.exclude_request_id,
    )
    alternatives_out = [
        {
            "arrival_time": vn_iso(alt.arrival_time),
            "departure_time": vn_iso(alt.departure_time),
            "charge_window_start": vn_iso(alt.charge_window_start),
            "charge_window_end": vn_iso(alt.charge_window_end),
            "port_id": int(alt.port_id),
            "port_code": alt.port_code,
            "energy_kwh": round(float(alt.energy_kwh), 4),
            "energy_cost_vnd": float(money(alt.energy_cost_vnd)),
            "service_fee_vnd": float(station_service_fee),
            "total_vnd": float(money(money(alt.energy_cost_vnd) + station_service_fee)),
            "saving_vnd": float(money(alt.saving_vnd)),
            "saving_ratio": round(float(alt.saving_ratio), 4),
            "tariff_tier": alt.tariff_tier,
            "unit_price_vnd": float(money(alt.unit_price_vnd)),
            "tariff_summary": alt.tariff_summary,
        }
        for alt in ai_options.alternatives
    ]
    return {
        "quote_id": signed,
        "expires_at": expires_at.isoformat(),
        "ttl_seconds": ttl_seconds,
        "station_id": int(req.station_id),
        "station_name": station["name"],
        "energy_needed_kwh": round(float(energy_needed_kwh), 4),
        "service_fee_vnd": float(station_service_fee),
        "reference_cost_vnd": to_json(reference_cost_dec),
        "ai_recommended_cost_vnd": to_json(ai_recommended_energy_dec),
        "same_price_note": ai_options.same_price_note,
        "alternatives": alternatives_out,
        "options": enriched,
    }
