from __future__ import annotations

import os
from datetime import datetime, timedelta
from decimal import Decimal
from zoneinfo import ZoneInfo

import pytest
from fastapi.testclient import TestClient

from backend import idle_policy, sessions, worker
from backend.ai_contract import optimization_horizon
from backend.auth import AuthUser, get_current_user
from backend.db import close_pool
from backend.main import app
from backend.money import dec, money
from backend.tests.test_idempotency import add_user_with_vehicle
from backend.tests.test_tariff_book import add_cluster, add_request, add_slots, add_station_with_port, add_tariffs


TZ = ZoneInfo("Asia/Ho_Chi_Minh")
CLIENT = TestClient(app)


@pytest.fixture(autouse=True)
def _fresh_pool():
    close_pool()
    yield
    close_pool()
    app.dependency_overrides.pop(get_current_user, None)


def _as_user(user_id: int) -> None:
    app.dependency_overrides[get_current_user] = lambda: AuthUser(
        user_id, "USER", f"u{user_id}@sharegrid.vn", "Khách"
    )


def _fetch(db_conn, sql: str, params=()):
    with db_conn.cursor() as cursor:
        cursor.execute(sql, params)
        rows = cursor.fetchall()
    db_conn.commit()
    return rows


def test_idle_fee_standard_examples_and_env_override(monkeypatch):
    charge_fee = Decimal("40208")
    assert idle_policy.compute_idle_fee(charge_fee, 0) == (0, Decimal("0"))
    assert idle_policy.compute_idle_fee(charge_fee, 10) == (0, Decimal("0"))
    assert idle_policy.compute_idle_fee(charge_fee, 15) == (0, Decimal("0"))
    assert idle_policy.compute_idle_fee(charge_fee, 25) == (1, Decimal("12062"))
    assert idle_policy.compute_idle_fee(charge_fee, 40) == (2, Decimal("24125"))

    monkeypatch.setenv("IDLE_GRACE_MINUTES", "10")
    monkeypatch.setenv("IDLE_FEE_RATE", "0.25")
    assert idle_policy.compute_idle_fee(Decimal("40000"), 10) == (0, Decimal("0"))
    assert idle_policy.compute_idle_fee(Decimal("40000"), 20) == (1, Decimal("10000"))


def test_sweep_accrues_idle_fee_and_notifies_per_block(db_conn):
    base = datetime(2026, 12, 16, 10, 0, tzinfo=TZ)
    win_end = base + timedelta(minutes=30)
    with db_conn.cursor() as cursor:
        cluster_id = add_cluster(cursor)
        add_tariffs(cursor, cluster_id)
        station_id, port_id = add_station_with_port(cursor, cluster_id, port_kw=11)
        cursor.execute(
            "UPDATE charging_station SET service_fee_vnd = 40208 WHERE station_id = %s",
            (station_id,),
        )
        user_id, request_id = add_request(
            cursor, cluster_id, station_id,
            arrival=base, departure=base + timedelta(hours=3),
            energy_kwh=5.5, status="CHARGING",
        )
        cursor.execute(
            "UPDATE charging_request SET charge_window_start = %s, charge_window_end = %s, "
            "window_locked = TRUE WHERE request_id = %s",
            (base, win_end, request_id),
        )
        add_slots(cursor, request_id, port_id, base, 2, power_kw=11)
        cursor.execute("UPDATE schedule SET unit_price_vnd = 0 WHERE request_id = %s", (request_id,))
        cursor.execute(
            "INSERT INTO charging_session (request_id, port_id, start_time, soc_start, "
            "cost_energy_vnd, cost_service_vnd, status, is_simulated) "
            "VALUES (%s, %s, %s, 20, 0, 40208, 'IN_PROGRESS', TRUE) RETURNING session_id",
            (request_id, port_id, base),
        )
        session_id = cursor.fetchone()[0]
    db_conn.commit()

    r10 = sessions.sweep(now=win_end + timedelta(minutes=10))
    assert request_id in r10.idle_updated
    assert r10.done == []
    [(m10, f10, t10)] = _fetch(
        db_conn,
        "SELECT idle_minutes, idle_fee_vnd, total_vnd FROM charging_session WHERE session_id = %s",
        (session_id,),
    )
    assert (m10, money(f10), money(t10)) == (10, Decimal("0.00"), Decimal("40208.00"))
    assert _fetch(db_conn, "SELECT COUNT(*) FROM notification WHERE request_id = %s AND type = 'IDLE_FEE'", (request_id,)) == [(0,)]

    sessions.sweep(now=win_end + timedelta(minutes=25))
    [(m25, f25, t25)] = _fetch(
        db_conn,
        "SELECT idle_minutes, idle_fee_vnd, total_vnd FROM charging_session WHERE session_id = %s",
        (session_id,),
    )
    assert (m25, money(f25), money(t25)) == (25, Decimal("12062.00"), Decimal("52270.00"))
    notes25 = _fetch(
        db_conn,
        "SELECT title, body, payload_json FROM notification WHERE request_id = %s AND type = 'IDLE_FEE' ORDER BY notif_id",
        (request_id,),
    )
    assert len(notes25) == 1
    assert "Bạn đang chiếm cổng P1, phí 12.062 đ mỗi 15 phút" in notes25[0][1]
    assert notes25[0][2]["idle_blocks"] == 1

    sessions.sweep(now=win_end + timedelta(minutes=28))
    assert _fetch(db_conn, "SELECT COUNT(*) FROM notification WHERE request_id = %s AND type = 'IDLE_FEE'", (request_id,)) == [(1,)]

    sessions.sweep(now=win_end + timedelta(minutes=40))
    [(m40, f40, t40)] = _fetch(
        db_conn,
        "SELECT idle_minutes, idle_fee_vnd, total_vnd FROM charging_session WHERE session_id = %s",
        (session_id,),
    )
    assert (m40, money(f40), money(t40)) == (40, Decimal("24125.00"), Decimal("64333.00"))
    notes40 = _fetch(
        db_conn,
        "SELECT body, payload_json FROM notification WHERE request_id = %s AND type = 'IDLE_FEE' ORDER BY notif_id",
        (request_id,),
    )
    assert len(notes40) == 2
    assert notes40[1][1]["idle_blocks"] == 2
    assert "24.125" in notes40[1][0]

    _as_user(user_id)
    sched = CLIENT.get(f"/api/v1/requests/{request_id}/schedule").json()
    assert sched["idle_fee_vnd"] == 24125.0
    breakdown_sum = sum(dec(item["cost_vnd"]) for item in sched["price_breakdown"])
    assert money(breakdown_sum + dec(sched["service_fee_vnd"]) + dec(sched["idle_fee_vnd"])) == money(sched["total_vnd"])


def test_demo_simulate_overstay_endpoint(db_conn):
    slot0, _ = optimization_horizon()
    start = slot0 - timedelta(minutes=30)
    win_end = slot0
    with db_conn.cursor() as cursor:
        cluster_id = add_cluster(cursor)
        add_tariffs(cursor, cluster_id)
        station_id, port_id = add_station_with_port(cursor, cluster_id, port_kw=11)
        cursor.execute("UPDATE charging_station SET service_fee_vnd = 40208 WHERE station_id = %s", (station_id,))
        user_id, request_id = add_request(
            cursor, cluster_id, station_id,
            arrival=start, departure=start + timedelta(hours=3),
            energy_kwh=5.5, status="CHARGING",
        )
        cursor.execute(
            "UPDATE charging_request SET charge_window_start = %s, charge_window_end = %s, "
            "window_locked = TRUE WHERE request_id = %s",
            (start, win_end, request_id),
        )
        add_slots(cursor, request_id, port_id, start, 2, power_kw=11)
        cursor.execute("UPDATE schedule SET unit_price_vnd = 0 WHERE request_id = %s", (request_id,))
        cursor.execute(
            "INSERT INTO charging_session (request_id, port_id, start_time, soc_start, "
            "cost_energy_vnd, cost_service_vnd, status, is_simulated) "
            "VALUES (%s, %s, %s, 20, 0, 40208, 'IN_PROGRESS', TRUE)",
            (request_id, port_id, start),
        )
    db_conn.commit()

    _as_user(user_id)
    r20 = CLIENT.post(f"/api/v1/requests/{request_id}/simulate-overstay", json={"overstay_minutes": 20})
    assert r20.status_code == 200, r20.text
    b20 = r20.json()
    assert b20["is_simulated"] is True
    assert b20["idle_minutes"] == 20
    assert b20["idle_blocks"] == 1
    assert b20["idle_fee_vnd"] == 12062.0
    assert b20["total_vnd"] == 52270.0

    r40 = CLIENT.post(f"/api/v1/requests/{request_id}/simulate-overstay", json={"overstay_minutes": 40})
    assert r40.status_code == 200, r40.text
    b40 = r40.json()
    assert b40["idle_minutes"] == 40
    assert b40["idle_blocks"] == 2
    assert b40["idle_fee_vnd"] == 24125.0
    assert b40["total_vnd"] == 64333.0


def test_port_occupied_switches_next_car_to_free_port_keeping_same_window(db_conn, monkeypatch):
    live_ai = os.getenv("TEST_AI_URL", "").strip()
    if not live_ai:
        pytest.skip("Cần TEST_AI_URL")
    monkeypatch.setenv("AI_URL", live_ai)
    slot0, _ = optimization_horizon()
    a_start = slot0 - timedelta(minutes=60)
    a_end = slot0 - timedelta(minutes=30)
    b_start = slot0 + timedelta(minutes=15)
    b_end = slot0 + timedelta(minutes=45)

    with db_conn.cursor() as cursor:
        cluster_id = add_cluster(cursor)
        add_tariffs(cursor, cluster_id)
        station_id, p1_id = add_station_with_port(cursor, cluster_id, port_kw=11)
        cursor.execute(
            "INSERT INTO port (station_id, port_code, connector_type, control_type, status, min_power_kw, max_power_kw) "
            "VALUES (%s, 'P2', 'Type2', 'CONTINUOUS', 'ACTIVE', 0, 11) RETURNING port_id",
            (station_id,),
        )
        p2_id = cursor.fetchone()[0]
        user_a, veh_a = add_user_with_vehicle(cursor, "overstay-a@sharegrid.vn", "43A-801.01")
        user_b, veh_b = add_user_with_vehicle(cursor, "next-b@sharegrid.vn", "43A-802.02")

        cursor.execute(
            """
            INSERT INTO charging_request (
                user_id, vehicle_id, cluster_id, station_id, arrival_time, departure_time,
                soc_now, soc_target, battery_kwh_snapshot, max_kw_snapshot, eta, energy_needed_kwh,
                status, charge_window_start, charge_window_end, window_locked
            ) VALUES (%s, %s, %s, %s, %s, %s, 20, 35, 37.23, 11, 0.9, 5.5, 'CHARGING', %s, %s, TRUE)
            RETURNING request_id
            """,
            (user_a, veh_a, cluster_id, station_id, a_start, slot0 + timedelta(hours=2), a_start, a_end),
        )
        req_a = cursor.fetchone()[0]
        add_slots(cursor, req_a, p1_id, a_start, 2, power_kw=11)
        cursor.execute(
            "INSERT INTO charging_session (request_id, port_id, start_time, soc_start, energy_kwh, "
            "cost_energy_vnd, status, is_simulated) VALUES (%s, %s, %s, 20, 5.5, 14850, 'IN_PROGRESS', TRUE)",
            (req_a, p1_id, a_start),
        )

        cursor.execute(
            """
            INSERT INTO charging_request (
                user_id, vehicle_id, cluster_id, station_id, arrival_time, departure_time,
                soc_now, soc_target, battery_kwh_snapshot, max_kw_snapshot, eta, energy_needed_kwh,
                status, committed_kwh, commit_until, charge_window_start, charge_window_end, window_locked
            ) VALUES (%s, %s, %s, %s, %s, %s, 20, 35, 37.23, 11, 0.9, 5.5, 'CONFIRMED', 5.5, %s, %s, %s, TRUE)
            RETURNING request_id
            """,
            (user_b, veh_b, cluster_id, station_id, b_start, slot0 + timedelta(hours=4), slot0 + timedelta(hours=4), b_start, b_end),
        )
        req_b = cursor.fetchone()[0]
        add_slots(cursor, req_b, p1_id, b_start, 2, power_kw=11)
    db_conn.commit()

    report = sessions.sweep(now=slot0)
    assert p1_id in report.port_occupied
    assert cluster_id in report.job_ids

    handled = worker.run_until_idle("test-port-occupied-worker")
    assert handled >= 1

    slots_b = _fetch(
        db_conn,
        "SELECT port_id, slot_start FROM schedule WHERE request_id = %s AND is_active = TRUE ORDER BY slot_start",
        (req_b,),
    )
    assert len(slots_b) == 2
    assert {pid for pid, _ in slots_b} == {p2_id}
    assert slots_b[0][1] == b_start
    assert slots_b[-1][1] + timedelta(minutes=15) == b_end

    notes_b = _fetch(
        db_conn,
        "SELECT type, title, body, payload_json FROM notification WHERE request_id = %s ORDER BY notif_id",
        (req_b,),
    )
    assert any(
        kind == "SCHEDULE_CHANGED" and "Đổi sang cổng P2, giờ giữ nguyên" in body
        for kind, _title, body, _payload in notes_b
    ), notes_b


def test_port_occupied_no_free_port_sends_urgent_options_without_shifting_window(db_conn, monkeypatch):
    live_ai = os.getenv("TEST_AI_URL", "").strip()
    if not live_ai:
        pytest.skip("Cần TEST_AI_URL")
    monkeypatch.setenv("AI_URL", live_ai)
    slot0, _ = optimization_horizon()
    a_start = slot0 - timedelta(minutes=60)
    a_end = slot0 - timedelta(minutes=30)
    b_start = slot0 + timedelta(minutes=15)
    b_end = slot0 + timedelta(minutes=45)

    with db_conn.cursor() as cursor:
        cluster_id = add_cluster(cursor)
        add_tariffs(cursor, cluster_id)
        station_id, p1_id = add_station_with_port(cursor, cluster_id, port_kw=11)
        cursor.execute(
            "INSERT INTO port (station_id, port_code, connector_type, control_type, status, min_power_kw, max_power_kw) "
            "VALUES (%s, 'P2', 'Type2', 'CONTINUOUS', 'ACTIVE', 0, 11) RETURNING port_id",
            (station_id,),
        )
        p2_id = cursor.fetchone()[0]
        user_a, veh_a = add_user_with_vehicle(cursor, "occ-a@sharegrid.vn", "43A-901.01")
        user_b, veh_b = add_user_with_vehicle(cursor, "occ-b@sharegrid.vn", "43A-902.02")
        user_c, veh_c = add_user_with_vehicle(cursor, "occ-c@sharegrid.vn", "43A-903.03")

        cursor.execute(
            """
            INSERT INTO charging_request (
                user_id, vehicle_id, cluster_id, station_id, arrival_time, departure_time,
                soc_now, soc_target, battery_kwh_snapshot, max_kw_snapshot, eta, energy_needed_kwh,
                status, charge_window_start, charge_window_end, window_locked
            ) VALUES (%s, %s, %s, %s, %s, %s, 20, 35, 37.23, 11, 0.9, 5.5, 'CHARGING', %s, %s, TRUE)
            RETURNING request_id
            """,
            (user_a, veh_a, cluster_id, station_id, a_start, slot0 + timedelta(hours=2), a_start, a_end),
        )
        req_a = cursor.fetchone()[0]
        add_slots(cursor, req_a, p1_id, a_start, 2, power_kw=11)
        cursor.execute(
            "INSERT INTO charging_session (request_id, port_id, start_time, soc_start, energy_kwh, "
            "cost_energy_vnd, status, is_simulated) VALUES (%s, %s, %s, 20, 5.5, 14850, 'IN_PROGRESS', TRUE)",
            (req_a, p1_id, a_start),
        )

        cursor.execute(
            """
            INSERT INTO charging_request (
                user_id, vehicle_id, cluster_id, station_id, arrival_time, departure_time,
                soc_now, soc_target, battery_kwh_snapshot, max_kw_snapshot, eta, energy_needed_kwh,
                status, committed_kwh, commit_until, charge_window_start, charge_window_end, window_locked
            ) VALUES (%s, %s, %s, %s, %s, %s, 20, 35, 37.23, 11, 0.9, 5.5, 'CONFIRMED', 5.5, %s, %s, %s, TRUE)
            RETURNING request_id
            """,
            (user_c, veh_c, cluster_id, station_id, slot0, b_end, b_end, slot0, b_end),
        )
        req_c = cursor.fetchone()[0]
        add_slots(cursor, req_c, p2_id, slot0, 3, power_kw=11)
        cursor.execute(
            "INSERT INTO charging_session (request_id, port_id, start_time, soc_start, status, is_simulated) "
            "VALUES (%s, %s, %s, 20, 'IN_PROGRESS', TRUE)",
            (req_c, p2_id, slot0),
        )
        cursor.execute("UPDATE charging_request SET status = 'CHARGING' WHERE request_id = %s", (req_c,))

        cursor.execute(
            """
            INSERT INTO charging_request (
                user_id, vehicle_id, cluster_id, station_id, arrival_time, departure_time,
                soc_now, soc_target, battery_kwh_snapshot, max_kw_snapshot, eta, energy_needed_kwh,
                status, committed_kwh, commit_until, charge_window_start, charge_window_end, window_locked
            ) VALUES (%s, %s, %s, %s, %s, %s, 20, 35, 37.23, 11, 0.9, 5.5, 'CONFIRMED', 5.5, %s, %s, %s, TRUE)
            RETURNING request_id
            """,
            (user_b, veh_b, cluster_id, station_id, b_start, slot0 + timedelta(hours=4), slot0 + timedelta(hours=4), b_start, b_end),
        )
        req_b = cursor.fetchone()[0]
        add_slots(cursor, req_b, p1_id, b_start, 2, power_kw=11)
    db_conn.commit()

    report = sessions.sweep(now=slot0)
    assert p1_id in report.port_occupied
    worker.run_until_idle("test-port-occupied-no-port")

    [(win_s, win_e, shortfall_b)] = _fetch(
        db_conn,
        "SELECT charge_window_start, charge_window_end, shortfall_kwh FROM charging_request WHERE request_id = %s",
        (req_b,),
    )
    assert win_s == b_start
    assert win_e == b_end
    assert float(shortfall_b) > 0

    active_b = _fetch(
        db_conn,
        "SELECT slot_start FROM schedule WHERE request_id = %s AND is_active = TRUE",
        (req_b,),
    )
    assert all(b_start <= row[0] < b_end for row in active_b)

    urgent_notes = _fetch(
        db_conn,
        "SELECT title, body, payload_json FROM notification WHERE request_id = %s AND type = 'PORT_OCCUPIED_OPTIONS'",
        (req_b,),
    )
    assert len(urgent_notes) == 1
    payload = urgent_notes[0][2]
    assert payload["kind"] == "PORT_OCCUPIED_OPTIONS"
    assert payload["quote_id"].startswith("q1.")
    assert len(payload["options"]) >= 1
    assert all(opt["available"] is True for opt in payload["options"])


def test_no_show_15_minutes_still_works_with_idle_fee_sweep(db_conn):
    now = datetime(2026, 12, 16, 11, 0, tzinfo=TZ)
    arrival = now - timedelta(minutes=30)
    with db_conn.cursor() as cursor:
        cluster_id = add_cluster(cursor)
        add_tariffs(cursor, cluster_id)
        station_id, port_id = add_station_with_port(cursor, cluster_id, port_kw=11)
        _user_id, request_id = add_request(
            cursor, cluster_id, station_id,
            arrival=arrival, departure=arrival + timedelta(hours=3),
            status="CONFIRMED",
        )
        add_slots(cursor, request_id, port_id, arrival, 4, power_kw=11)
    db_conn.commit()

    report = sessions.sweep(now=now, grace_minutes=15)
    assert report.no_show == [request_id]
    assert _fetch(db_conn, "SELECT status FROM charging_request WHERE request_id = %s", (request_id,)) == [("NO_SHOW",)]
