from datetime import datetime
from decimal import Decimal

from backend import commitment, idle_policy, schedule_scope, tariff_book
from backend.ai_contract import snapshot_soc_pct
from backend.clock import SLOT, SLOT_HOURS, VN_TZ, vn_iso
from backend.db import connect, dict_cursor
from backend.errors import api_error
from backend.money import dec as money_dec, money, to_json


def list_my_requests(user_id: int, limit: int) -> dict:
    try:
        connection = connect()
    except Exception as exc:
        raise api_error(503, "DATABASE_UNAVAILABLE", "Không truy cập được dữ liệu yêu cầu sạc. Vui lòng thử lại sau.") from exc
    try:
        with dict_cursor(connection) as cursor:
            cursor.execute(
                """
                SELECT r.request_id, r.station_id, s.name AS station_name, r.vehicle_id,
                       r.arrival_time, r.departure_time, r.status, r.created_at,
                       r.committed_kwh, r.commit_until,
                       r.option_kind, r.window_locked,
                       COALESCE(sched.charge_start, r.charge_window_start) AS charge_start,
                       COALESCE(sched.charge_end, r.charge_window_end) AS charge_end,
                       sched.port_code,
                       CASE
                           WHEN r.status = 'DONE' AND sess.total_vnd IS NOT NULL THEN sess.total_vnd
                           WHEN sched.slot_cost_vnd IS NOT NULL
                               THEN sched.slot_cost_vnd + COALESCE(s.service_fee_vnd, 0)
                           WHEN latest_rr.estimated_cost_vnd IS NOT NULL
                               THEN latest_rr.estimated_cost_vnd + COALESCE(s.service_fee_vnd, 0)
                           ELSE NULL
                       END AS total_vnd
                FROM charging_request r
                LEFT JOIN charging_station s ON s.station_id = r.station_id
                LEFT JOIN LATERAL (
                    SELECT MIN(sc.slot_start) AS charge_start,
                           MAX(sc.slot_start) + INTERVAL '15 minutes' AS charge_end,
                           (ARRAY_AGG(p.port_code ORDER BY sc.slot_start, sc.schedule_id))[1] AS port_code,
                           SUM(ROUND((sc.power_kw * 0.25 * COALESCE(sc.unit_price_vnd, 0))::numeric, 2)) AS slot_cost_vnd
                    FROM schedule sc
                    LEFT JOIN port p ON p.port_id = sc.port_id
                    WHERE sc.request_id = r.request_id AND sc.is_active = TRUE
                ) sched ON TRUE
                LEFT JOIN LATERAL (
                    SELECT rr.estimated_cost_vnd
                    FROM run_request rr
                    JOIN optimization_run run ON run.run_id = rr.run_id
                    WHERE rr.request_id = r.request_id
                    ORDER BY run.started_at DESC, run.run_id DESC
                    LIMIT 1
                ) latest_rr ON TRUE
                LEFT JOIN LATERAL (
                    SELECT SUM(COALESCE(cs.total_vnd, cs.cost_energy_vnd + COALESCE(cs.cost_service_vnd, 0) + COALESCE(cs.idle_fee_vnd, 0))) AS total_vnd
                    FROM charging_session cs
                    WHERE cs.request_id = r.request_id
                ) sess ON TRUE
                WHERE r.user_id = %s
                ORDER BY r.created_at DESC, r.request_id DESC
                LIMIT %s
                """,
                (user_id, limit),
            )
            rows = cursor.fetchall()
            return {"count": len(rows), "data": rows}
    except Exception as exc:
        raise api_error(503, "DATABASE_UNAVAILABLE", "Không tải được danh sách yêu cầu sạc.") from exc
    finally:
        connection.close()


def _price_schedule(cursor, request_row, slot_rows, delivered_kwh):
    """Giá từng slot và tiền "sạc ngay" (mốc tham chiếu) theo biểu giá của cụm.

    Mốc tham chiếu: bắt đầu từ ``arrival_time``, công suất min(cổng được gán, xe),
    sạc liên tục tới khi đủ lượng điện thực sự được cấp (``energy_needed − shortfall``).
    Không có slot → không có mốc (``None``).
    """
    if not slot_rows:
        return [], Decimal(0), None
    cluster_id = int(request_row["cluster_id"])
    first_slot = slot_rows[0]["slot_start"]
    last_slot_end = slot_rows[-1]["slot_start"] + SLOT
    arrival = request_row.get("arrival_time") or first_slot
    reference_kw = tariff_book.charge_now_power(
        slot_rows[0].get("port_max_kw"), request_row.get("max_kw_snapshot"),
    )
    delivered_kwh = max(0.0, delivered_kwh)
    reference_end = tariff_book.charge_now_end(arrival, reference_kw, delivered_kwh)
    intervals = tariff_book.timeline(
        cursor,
        cluster_id,
        min(arrival, first_slot),
        max(last_slot_end, reference_end, arrival + SLOT),
    )

    slots = []
    total_cost = Decimal(0)
    now = datetime.now(VN_TZ)
    for row in slot_rows:
        slot_start = row["slot_start"].astimezone(VN_TZ)
        energy = money_dec(row["power_kw"]) * SLOT_HOURS
        price = tariff_book.find(intervals, slot_start)
        unit_price = price.price_vnd_kwh
        # Slot đã qua/đang chạy tính theo đơn giá chốt khi commit; slot tương lai theo giá hiện hành.
        if slot_start < now and row.get("unit_price_vnd") is not None:
            unit_price = money_dec(row["unit_price_vnd"])
        slot_cost = money(energy * unit_price)
        total_cost += slot_cost
        slots.append({
            "slot_start": slot_start.isoformat(),
            "slot_end": (slot_start + SLOT).isoformat(),
            "port_id": int(row["port_id"]),
            "port_code": row.get("port_code"),
            "power_kw": float(row["power_kw"]),
            "energy_kwh": round(float(energy), 4),
            "tariff_tier": price.band,
            "unit_price_vnd": float(unit_price),
            "slot_cost_vnd": float(slot_cost),
            "version": int(row["version"]),
        })

    reference_cost = tariff_book.charge_now_cost(intervals, arrival, reference_kw, delivered_kwh)
    return slots, total_cost, reference_cost


def _float_or_none(value):
    return None if value is None else float(value)


def load_request_schedule(request_id: int, user_id: int) -> dict:
    try:
        connection = connect()
    except Exception as exc:
        raise api_error(503, "DATABASE_UNAVAILABLE", "Không truy cập được dữ liệu yêu cầu sạc. Vui lòng thử lại sau.") from exc
    try:
        with dict_cursor(connection) as cursor:
            cursor.execute(
                """
                SELECT cr.request_id, cr.status, cr.energy_needed_kwh, cr.shortfall_kwh,
                       cr.soc_now, cr.soc_target, cr.battery_kwh_snapshot, cr.eta,
                       cr.arrival_time, cr.departure_time, cr.max_kw_snapshot,
                       cr.station_id, cr.vehicle_id, cr.committed_kwh, cr.commit_until, cr.hourly_rounding,
                       cr.option_kind, cr.charge_window_start, cr.charge_window_end,
                       cr.window_locked, cr.ai_recommended_cost_vnd,
                       st.name AS station_name, st.service_fee_vnd,
                       COALESCE(cr.cluster_id, st.cluster_id) AS cluster_id,
                       solver.solver_status, solver.algorithm, solver.solve_ms,
                       solver.explanation, solver.expected_soc, solver.estimated_cost_vnd
                FROM charging_request cr
                LEFT JOIN charging_station st ON st.station_id = cr.station_id
                LEFT JOIN LATERAL (
                    SELECT run.status AS solver_status, run.algorithm, run.solve_ms,
                           rr.explanation, rr.expected_soc, rr.estimated_cost_vnd
                    FROM run_request rr
                    JOIN optimization_run run ON run.run_id = rr.run_id
                    WHERE rr.request_id = cr.request_id
                    ORDER BY run.started_at DESC, run.run_id DESC
                    LIMIT 1
                ) solver ON TRUE
                WHERE cr.request_id = %s AND cr.user_id = %s
                """,
                (request_id, user_id),
            )
            first = cursor.fetchone()
            if first is None:
                raise api_error(404, "REQUEST_NOT_FOUND", "Không tìm thấy yêu cầu sạc.")
            status = str(first["status"])
            if not schedule_scope.schedule_active(status):
                return _released_schedule(first)
            cursor.execute(
                f"""
                SELECT sc.port_id, sc.slot_start, sc.power_kw, sc.version, sc.unit_price_vnd,
                       p.max_power_kw AS port_max_kw, p.port_code
                FROM schedule sc
                JOIN charging_request cr ON cr.request_id = sc.request_id
                LEFT JOIN port p ON p.port_id = sc.port_id
                WHERE sc.request_id = %s AND sc.is_active = TRUE
                  AND {schedule_scope.effective_slot("sc", "cr")}
                ORDER BY sc.slot_start, sc.schedule_id
                """,
                (request_id,),
            )
            slot_rows = cursor.fetchall()
            if status == "DONE":
                return _done_schedule(cursor, first, slot_rows)
            return _planned_schedule(cursor, first, slot_rows)
    finally:
        connection.close()


def _request_fields(first) -> dict:
    return {
        "request_id": int(first["request_id"]),
        "status": first["status"],
        "cluster_id": int(first["cluster_id"]) if first.get("cluster_id") is not None else None,
        "station_id": first.get("station_id"),
        "station_name": first.get("station_name"),
        "vehicle_id": first.get("vehicle_id"),
        "arrival_time": vn_iso(first.get("arrival_time")),
        "departure_time": vn_iso(first.get("departure_time")),
        "soc_now": _float_or_none(first.get("soc_now")),
        "soc_target": _float_or_none(first.get("soc_target")),
        "slot_minutes": 15,
        "energy_needed_kwh": float(first.get("energy_needed_kwh") or 0.0),
        **commitment.fields(first.get("committed_kwh"), first.get("commit_until")),
        "hourly_rounding": bool(first.get("hourly_rounding") or False),
        "option_kind": first.get("option_kind"),
        "window_locked": bool(first.get("window_locked") or False),
    }


def _ai_recommended_cost(first, energy_cost: Decimal, has_slots: bool) -> float | None:
    stored = first.get("ai_recommended_cost_vnd")
    if stored is not None:
        return float(money(stored))
    if first.get("option_kind") in (None, "AI_RECOMMENDED") and has_slots:
        return float(money(energy_cost))
    return None


def _figures(response: dict, summary: dict) -> dict:
    response.update(summary)
    response["summary"] = {**summary, "energy_needed_kwh": response["energy_needed_kwh"]}
    return response


def _fulfillment(energy_needed: float, shortfall: float) -> float:
    if energy_needed <= 0:
        return 100.0
    return round(max(0.0, min(100.0, (energy_needed - shortfall) / energy_needed * 100.0)), 1)


def _released_schedule(first) -> dict:
    response = _request_fields(first)
    response.update({
        "schedule_active": False,
        "figures_source": None,
        "slots": [],
        "port_code": None,
        "charge_start": None,
        "charge_end": None,
        "commitment_text": commitment.commitment_text(None, None, first.get("station_name")),
        "price_breakdown": [],
        "service_fee_vnd": 0.0,
        "idle_fee_vnd": 0.0,
        "total_vnd": 0.0,
        "ai_recommended_cost_vnd": None,
        "idle_policy": idle_policy.policy_summary(Decimal("0")),
    })
    return _figures(response, {
        "estimated_cost_vnd": None,
        "reference_cost_vnd": None,
        "savings_vnd": None,
        "fulfillment_pct": None,
        "expected_soc": None,
        "shortfall_kwh": None,
    })


def _priced(cursor, first, slot_rows, delivered_kwh):
    try:
        return _price_schedule(cursor, first, slot_rows, delivered_kwh)
    except tariff_book.TariffUnavailableError as exc:
        raise api_error(409, "TARIFF_UNAVAILABLE", str(exc), request_id=int(first["request_id"])) from exc


def _done_schedule(cursor, first, slot_rows) -> dict:
    cursor.execute(
        """
        SELECT COUNT(*) AS sessions,
               COALESCE(SUM(energy_kwh), 0) AS energy_kwh,
               COALESCE(SUM(cost_energy_vnd), 0) AS cost_vnd,
               COALESCE(SUM(cost_service_vnd), 0) AS cost_service_vnd,
               COALESCE(SUM(idle_minutes), 0) AS idle_minutes,
               COALESCE(SUM(idle_fee_vnd), 0) AS idle_fee_vnd,
               BOOL_OR(is_simulated) AS is_simulated,
               MIN(start_time) AS start_time,
               MAX(end_time) AS end_time,
               (ARRAY_AGG(soc_end ORDER BY end_time DESC NULLS LAST, session_id DESC))[1] AS soc_end,
               (ARRAY_AGG(stop_reason ORDER BY end_time DESC NULLS LAST, session_id DESC))[1] AS stop_reason
        FROM charging_session WHERE request_id = %s
        """,
        (int(first["request_id"]),),
    )
    session = cursor.fetchone()
    energy_needed = float(first.get("energy_needed_kwh") or 0.0)
    response = _request_fields(first)
    response.update({"schedule_active": False, "figures_source": "SESSION"})
    if not session or int(session["sessions"]) == 0:
        response.update({
            "slots": [],
            "actual": None,
            "port_code": None,
            "charge_start": vn_iso(first.get("charge_window_start")),
            "charge_end": vn_iso(first.get("charge_window_end")),
            "commitment_text": commitment.commitment_text(
                first.get("charge_window_start"), first.get("charge_window_end"), first.get("station_name")
            ),
            "price_breakdown": [],
            "service_fee_vnd": 0.0,
            "idle_fee_vnd": 0.0,
            "total_vnd": 0.0,
            "ai_recommended_cost_vnd": _ai_recommended_cost(first, Decimal("0"), False),
            "idle_policy": idle_policy.policy_summary(Decimal("0")),
        })
        return _figures(response, {
            "estimated_cost_vnd": None,
            "reference_cost_vnd": None,
            "savings_vnd": None,
            "fulfillment_pct": None,
            "expected_soc": None,
            "shortfall_kwh": _float_or_none(first.get("shortfall_kwh")),
        })
    delivered = float(session["energy_kwh"])
    cost = money(session["cost_vnd"])
    service_fee = money(session.get("cost_service_vnd") or 0)
    idle_fee = money(session.get("idle_fee_vnd") or 0)
    total_vnd = money(cost + service_fee + idle_fee)
    slots, _plan_cost, reference_cost = _priced(cursor, first, slot_rows, delivered)
    price_breakdown, _ = idle_policy.build_price_breakdown(slots)
    shortfall = max(0.0, energy_needed - delivered)
    charge_start = slots[0]["slot_start"] if slots else vn_iso(first.get("charge_window_start"))
    charge_end = slots[-1]["slot_end"] if slots else vn_iso(first.get("charge_window_end"))
    port_code = slots[0].get("port_code") if slots else None
    response.update({
        "slots": slots,
        "port_code": port_code,
        "charge_start": charge_start,
        "charge_end": charge_end,
        "commitment_text": commitment.commitment_text(charge_start, charge_end, first.get("station_name")),
        "price_breakdown": price_breakdown,
        "service_fee_vnd": float(service_fee),
        "idle_fee_vnd": float(idle_fee),
        "total_vnd": float(total_vnd),
        "ai_recommended_cost_vnd": _ai_recommended_cost(first, cost, bool(slots)),
        "idle_policy": idle_policy.policy_summary(cost + service_fee),
    })
    response["actual"] = {
        "sessions": int(session["sessions"]),
        "energy_delivered_kwh": round(delivered, 4),
        "soc_end": _float_or_none(session["soc_end"]),
        "cost_energy_vnd": float(cost),
        "cost_service_vnd": float(service_fee),
        "idle_fee_vnd": float(idle_fee),
        "total_vnd": float(total_vnd),
        "start_time": vn_iso(session["start_time"]),
        "end_time": vn_iso(session["end_time"]),
        "stop_reason": session["stop_reason"],
        "is_simulated": bool(session["is_simulated"]),
    }
    if first.get("solver_status") is not None:
        response["solver_status"] = first["solver_status"]
        response["algorithm"] = first.get("algorithm")
    return _figures(response, {
        "estimated_cost_vnd": None,
        "actual_cost_vnd": float(cost),
        "reference_cost_vnd": to_json(reference_cost),
        "savings_vnd": None if reference_cost is None else float(reference_cost - cost),
        "fulfillment_pct": _fulfillment(energy_needed, shortfall),
        "expected_soc": None,
        "soc_end": _float_or_none(session["soc_end"]),
        "energy_delivered_kwh": round(delivered, 4),
        "shortfall_kwh": round(shortfall, 4),
    })


def _planned_schedule(cursor, first, slot_rows) -> dict:
    energy_needed = float(first.get("energy_needed_kwh") or 0.0)
    shortfall = float(first.get("shortfall_kwh") or 0.0)
    slots, total_slot_cost, reference_cost = _priced(cursor, first, slot_rows, energy_needed - shortfall)
    price_breakdown, breakdown_total = idle_policy.build_price_breakdown(slots)

    expected_soc = None
    if first.get("expected_soc") is not None:
        expected_soc = float(first["expected_soc"])
    elif first.get("soc_target") is not None:
        soc_now = float(first.get("soc_now") or 0.0)
        soc_target = float(first["soc_target"])
        battery_kwh = float(first.get("battery_kwh_snapshot") or 0.0)
        if shortfall <= 0:
            expected_soc = soc_target
        elif battery_kwh > 0:
            delivered = max(0.0, energy_needed - shortfall)
            expected_soc = snapshot_soc_pct(soc_now, delivered, battery_kwh, first.get("eta"))

    estimated_cost = money(breakdown_total if slots else total_slot_cost)
    if not slots and first.get("estimated_cost_vnd") is not None:
        estimated_cost = money(first["estimated_cost_vnd"])
    service_fee = money(first.get("service_fee_vnd") or 0) if slots else Decimal("0")
    idle_fee = Decimal("0")
    if str(first.get("status")) == "CHARGING":
        cursor.execute(
            "SELECT COALESCE(SUM(idle_fee_vnd), 0) AS idle_fee_vnd FROM charging_session WHERE request_id = %s",
            (int(first["request_id"]),),
        )
        sess_idle = cursor.fetchone()
        if sess_idle is not None:
            idle_fee = money(sess_idle.get("idle_fee_vnd") or 0)
    total_vnd = money(estimated_cost + service_fee + idle_fee)
    charge_start = slots[0]["slot_start"] if slots else vn_iso(first.get("charge_window_start"))
    charge_end = slots[-1]["slot_end"] if slots else vn_iso(first.get("charge_window_end"))
    port_code = slots[0].get("port_code") if slots else None
    response = _request_fields(first)
    response.update({
        "schedule_active": True,
        "figures_source": "SCHEDULE",
        "slots": slots,
        "port_code": port_code,
        "charge_start": charge_start,
        "charge_end": charge_end,
        "commitment_text": commitment.commitment_text(charge_start, charge_end, first.get("station_name")),
        "price_breakdown": price_breakdown,
        "service_fee_vnd": float(service_fee),
        "idle_fee_vnd": float(idle_fee),
        "total_vnd": float(total_vnd),
        "ai_recommended_cost_vnd": _ai_recommended_cost(first, estimated_cost, bool(slots)),
        "idle_policy": idle_policy.policy_summary(estimated_cost + service_fee),
    })
    for field in ("solver_status", "algorithm", "solve_ms", "explanation"):
        if first.get(field) is not None:
            response[field] = first[field]
    return _figures(response, {
        "estimated_cost_vnd": float(estimated_cost),
        "reference_cost_vnd": to_json(reference_cost),
        "savings_vnd": None if reference_cost is None else float(reference_cost - estimated_cost),
        "fulfillment_pct": _fulfillment(energy_needed, shortfall),
        "expected_soc": round(expected_soc, 1) if expected_soc is not None else None,
        "shortfall_kwh": shortfall,
    })
