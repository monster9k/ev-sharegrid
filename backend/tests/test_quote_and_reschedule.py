from __future__ import annotations

import os
from datetime import datetime, timedelta, timezone
from decimal import Decimal
from zoneinfo import ZoneInfo

import pytest
from fastapi.testclient import TestClient

from ai_engine.options import compute_options
from ai_engine.schemas import OptionsRequest
from backend import ai_contract, quote_token, worker
from backend.ai_contract import AIUpstreamError, optimization_horizon
from backend.auth import AuthUser, get_current_user
from backend.db import close_pool
from backend.main import app
from backend.money import dec, money
from backend.tests.test_idempotency import add_user_with_vehicle
from backend.tests.test_reoptimize import ai_answer
from backend.tests.test_tariff_book import add_cluster, add_station_with_port, add_tariffs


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


def _evn_tariffs(cursor, cluster_id: int) -> None:
    for day_type in ("MON_SAT", "SUNDAY"):
        rows = (
            [
                ("OFF_PEAK", "00:00", "04:00", 1620),
                ("NORMAL", "04:00", "09:30", 2700),
                ("PEAK", "09:30", "11:30", 4212),
                ("NORMAL", "11:30", "17:00", 2700),
                ("PEAK", "17:00", "20:00", 4212),
                ("NORMAL", "20:00", "22:00", 2700),
                ("OFF_PEAK", "22:00", "24:00", 1620),
            ]
            if day_type == "MON_SAT"
            else [
                ("OFF_PEAK", "00:00", "04:00", 1620),
                ("NORMAL", "04:00", "22:00", 2700),
                ("OFF_PEAK", "22:00", "24:00", 1620),
            ]
        )
        for band, start, end, price in rows:
            cursor.execute(
                """
                INSERT INTO tariff_window (
                    cluster_id, day_type, band, start_time, end_time, price_vnd_kwh, valid_from, valid_to
                ) VALUES (%s, %s, %s, %s, %s, %s, '2025-01-01', '2099-12-31')
                """,
                (cluster_id, day_type, band, start, end, price),
            )


def _local_options(snapshot, request_input, *, custom_start=None):
    payload = {"snapshot": snapshot, "request": request_input}
    if custom_start is not None:
        payload["custom_start"] = custom_start
    return compute_options(OptionsRequest.model_validate(payload))


@pytest.fixture
def quote_world(db_conn, monkeypatch):
    with db_conn.cursor() as cursor:
        cluster_id = add_cluster(cursor)
        _evn_tariffs(cursor, cluster_id)
        station_id, port_id = add_station_with_port(cursor, cluster_id, port_kw=11)
        cursor.execute(
            "UPDATE charging_station SET name = 'ShareGrid Bạch Đằng', service_fee_vnd = 5000, "
            "station_power_kw = 44 WHERE station_id = %s",
            (station_id,),
        )
        cursor.execute(
            "INSERT INTO port (station_id, port_code, connector_type, control_type, status, min_power_kw, max_power_kw) "
            "VALUES (%s, 'P2', 'Type2', 'CONTINUOUS', 'ACTIVE', 0, 11) RETURNING port_id",
            (station_id,),
        )
        port2_id = cursor.fetchone()[0]
        user_id, vehicle_id = add_user_with_vehicle(cursor, "quote@sharegrid.vn", "43A-555.55")
    db_conn.commit()
    monkeypatch.setattr("backend.services.quote.fetch_schedule_options", _local_options)
    monkeypatch.setattr("backend.routes.requests.check_booking_feasibility", lambda *a, **k: None)
    slot0, _ = optimization_horizon()
    arrival = slot0 + timedelta(hours=1)
    departure = arrival + timedelta(hours=6)
    return {
        "cluster_id": cluster_id,
        "station_id": station_id,
        "port1_id": port_id,
        "port2_id": port2_id,
        "user_id": user_id,
        "vehicle_id": vehicle_id,
        "arrival": arrival,
        "departure": departure,
    }


def _quote_body(world, **extra):
    body = {
        "user_id": world["user_id"],
        "vehicle_id": world["vehicle_id"],
        "station_id": world["station_id"],
        "arrival_time": world["arrival"].isoformat(),
        "departure_time": world["departure"].isoformat(),
        "soc_now": 40,
        "soc_target": 60,
    }
    body.update(extra)
    return body


def test_quote_returns_options_and_does_not_write_to_db(db_conn, quote_world):
    _as_user(quote_world["user_id"])
    response = CLIENT.post("/api/v1/requests/quote", json=_quote_body(quote_world))

    assert response.status_code == 200, response.text
    body = response.json()
    assert body["quote_id"].startswith("q1.")
    assert body["expires_at"]
    assert body["ttl_seconds"] == 120
    assert body["station_name"] == "ShareGrid Bạch Đằng"
    assert body["service_fee_vnd"] == 5000.0
    assert body["reference_cost_vnd"] is not None
    assert len(body["options"]) >= 3
    assert body["options"][0]["option_kind"] == "AI_RECOMMENDED"
    ai_opt = body["options"][0]
    assert ai_opt["available"] is True
    assert ai_opt["service_fee_vnd"] == 5000.0
    breakdown_sum = sum(dec(item["cost_vnd"]) for item in ai_opt["price_breakdown"])
    assert money(breakdown_sum + dec(ai_opt["service_fee_vnd"])) == money(ai_opt["total_vnd"])
    assert ai_opt["idle_policy"]["grace_minutes"] == 15
    assert ai_opt["idle_policy"]["rate"] == pytest.approx(0.3)
    assert ai_opt["idle_policy"]["fee_per_block_vnd"] > 0

    with db_conn.cursor() as cursor:
        for table in ("charging_request", "outbox_event", "optimization_job", "schedule"):
            cursor.execute(f"SELECT COUNT(*) FROM {table}")
            assert cursor.fetchone()[0] == 0, table
    db_conn.commit()


def test_quote_returns_503_vietnamese_when_ai_fails(quote_world, monkeypatch):
    def broken(_snapshot, _req, **_kw):
        raise AIUpstreamError(503, "Bộ lập lịch AI phản hồi quá chậm khi báo giá.")

    monkeypatch.setattr("backend.services.quote.fetch_schedule_options", broken)
    _as_user(quote_world["user_id"])
    response = CLIENT.post("/api/v1/requests/quote", json=_quote_body(quote_world))

    assert response.status_code == 503
    detail = response.json()["detail"]
    assert detail["code"] == "AI_UNAVAILABLE"
    assert "AI" in detail["message"]


def test_booking_with_expired_quote_returns_409_quote_expired(quote_world, monkeypatch):
    _as_user(quote_world["user_id"])
    monkeypatch.setenv("QUOTE_TTL_SECONDS", "1")
    quote_resp = CLIENT.post("/api/v1/requests/quote", json=_quote_body(quote_world))
    assert quote_resp.status_code == 200
    quote_id = quote_resp.json()["quote_id"]

    future = datetime.now(timezone.utc) + timedelta(seconds=10)
    orig_verify = quote_token.verify_quote
    monkeypatch.setattr(
        quote_token,
        "verify_quote",
        lambda *a, **kw: orig_verify(*a, **{**kw, "now": future}),
    )

    book_resp = CLIENT.post(
        "/api/v1/requests",
        json={
            **_quote_body(quote_world),
            "idempotency_key": "exp-1",
            "quote_id": quote_id,
            "option_kind": "AI_RECOMMENDED",
        },
    )
    assert book_resp.status_code == 409, book_resp.text
    assert book_resp.json()["detail"]["code"] == "QUOTE_EXPIRED"


def test_booking_with_quote_stores_window_and_idempotency_replays(db_conn, quote_world, monkeypatch):
    _as_user(quote_world["user_id"])
    quote_resp = CLIENT.post("/api/v1/requests/quote", json=_quote_body(quote_world))
    assert quote_resp.status_code == 200
    quote_data = quote_resp.json()
    charge_now_opt = next(opt for opt in quote_data["options"] if opt["option_kind"] == "CHARGE_NOW")

    seen_snapshots = []

    def fake_ai(snapshot):
        seen_snapshots.append(snapshot)
        slots = [
            (
                int(snapshot["requests"][0]["request_id"]),
                int(charge_now_opt["port_id"]),
                datetime.fromisoformat(s["slot_start"]),
                float(s["power_kw"]),
            )
            for s in charge_now_opt["slots"]
        ]
        return ai_answer(snapshot, slots)

    monkeypatch.setattr(ai_contract, "_call_ai", fake_ai)

    payload = {
        **_quote_body(quote_world),
        "idempotency_key": "quoted-key-1",
        "quote_id": quote_data["quote_id"],
        "option_kind": "CHARGE_NOW",
    }
    first = CLIENT.post("/api/v1/requests", json=payload)
    assert first.status_code == 202, first.text
    request_id = first.json()["request_id"]

    worker.run_until_idle("test-worker")
    assert len(seen_snapshots) == 1
    req_snap = seen_snapshots[0]["requests"][0]
    assert req_snap["option_kind"] == "CHARGE_NOW"
    assert req_snap["window_locked"] is False
    assert req_snap["charge_window_start"] == charge_now_opt["charge_window_start"]
    assert req_snap["charge_window_end"] == charge_now_opt["charge_window_end"]

    replay = CLIENT.post("/api/v1/requests", json=payload)
    assert replay.status_code == 202
    assert replay.json()["request_id"] == request_id

    mismatch = CLIENT.post("/api/v1/requests", json={**payload, "option_kind": "AI_RECOMMENDED"})
    assert mismatch.status_code == 422
    assert mismatch.json()["detail"]["code"] == "IDEMPOTENCY_KEY_REUSED"

    sched_resp = CLIENT.get(f"/api/v1/requests/{request_id}/schedule")
    assert sched_resp.status_code == 200, sched_resp.text
    sched = sched_resp.json()
    assert sched["station_name"] == "ShareGrid Bạch Đằng"
    assert sched["port_code"] in ("P1", "P2")
    assert sched["option_kind"] == "CHARGE_NOW"
    assert sched["window_locked"] is False
    assert sched["charge_start"] == charge_now_opt["charge_window_start"]
    assert sched["charge_end"] == charge_now_opt["charge_window_end"]
    assert sched["service_fee_vnd"] == 5000.0
    assert sched["idle_fee_vnd"] == 0.0
    assert sched["ai_recommended_cost_vnd"] == pytest.approx(quote_data["ai_recommended_cost_vnd"])
    breakdown_sum = sum(dec(item["cost_vnd"]) for item in sched["price_breakdown"])
    assert money(breakdown_sum + dec(sched["service_fee_vnd"]) + dec(sched["idle_fee_vnd"])) == money(
        sched["total_vnd"]
    )
    assert sched["idle_policy"]["grace_minutes"] == 15
    assert sched["idle_policy"]["rate"] == pytest.approx(0.3)

    confirm_resp = CLIENT.post(f"/api/v1/requests/{request_id}/confirm")
    assert confirm_resp.status_code == 200, confirm_resp.text
    confirm_body = confirm_resp.json()
    assert confirm_body["window_locked"] is True
    assert "không đổi giờ" in confirm_body["commitment_text"]
    assert "dời giờ" not in confirm_body["commitment_text"]

    after_confirm = CLIENT.get(f"/api/v1/requests/{request_id}/schedule").json()
    assert after_confirm["window_locked"] is True


def test_reschedule_increments_version_and_deactivates_old_slots(db_conn, quote_world, monkeypatch):
    _as_user(quote_world["user_id"])
    q1 = CLIENT.post("/api/v1/requests/quote", json=_quote_body(quote_world)).json()
    opt1 = next(opt for opt in q1["options"] if opt["option_kind"] == "CHARGE_NOW")

    def fake_ai(snapshot):
        slots = [
            (
                int(snapshot["requests"][0]["request_id"]),
                int(opt1["port_id"]),
                datetime.fromisoformat(s["slot_start"]),
                float(s["power_kw"]),
            )
            for s in opt1["slots"]
        ]
        return ai_answer(snapshot, slots)

    monkeypatch.setattr(ai_contract, "_call_ai", fake_ai)
    booked = CLIENT.post(
        "/api/v1/requests",
        json={
            **_quote_body(quote_world),
            "idempotency_key": "resched-1",
            "quote_id": q1["quote_id"],
            "option_kind": "CHARGE_NOW",
        },
    )
    assert booked.status_code == 202
    request_id = booked.json()["request_id"]
    worker.run_until_idle("test-worker")

    CLIENT.post(f"/api/v1/requests/{request_id}/confirm")
    before = CLIENT.get(f"/api/v1/requests/{request_id}/schedule").json()
    old_version = before["slots"][0]["version"]

    custom_start = quote_world["arrival"] + timedelta(hours=2)
    q2 = CLIENT.post(
        "/api/v1/requests/quote",
        json=_quote_body(
            quote_world,
            custom_start=custom_start.isoformat(),
            exclude_request_id=request_id,
        ),
    )
    assert q2.status_code == 200, q2.text
    q2_data = q2.json()
    custom_opt = next(opt for opt in q2_data["options"] if opt["option_kind"] == "CUSTOM")
    assert custom_opt["available"] is True

    resched = CLIENT.post(
        f"/api/v1/requests/{request_id}/reschedule",
        json={
            "quote_id": q2_data["quote_id"],
            "option_kind": "CUSTOM",
            "custom_start": custom_start.isoformat(),
        },
    )
    assert resched.status_code == 200, resched.text
    resched_body = resched.json()
    assert resched_body["version"] == old_version + 1
    assert resched_body["option_kind"] == "CUSTOM"
    assert resched_body["window_locked"] is True
    assert resched_body["charge_start"] == custom_opt["charge_window_start"]

    after = CLIENT.get(f"/api/v1/requests/{request_id}/schedule").json()
    assert after["option_kind"] == "CUSTOM"
    assert after["window_locked"] is True
    assert after["charge_start"] == custom_opt["charge_window_start"]
    assert all(slot["version"] == old_version + 1 for slot in after["slots"])

    with db_conn.cursor() as cursor:
        cursor.execute(
            "SELECT version, is_active FROM schedule WHERE request_id = %s ORDER BY version, slot_start",
            (request_id,),
        )
        rows = cursor.fetchall()
    db_conn.commit()
    assert any(v == old_version and active is False for v, active in rows)
    assert all(active is False for v, active in rows if v == old_version)
    assert all(active is True for v, active in rows if v == old_version + 1)


def test_reschedule_rejects_charging_status(db_conn, quote_world):
    _as_user(quote_world["user_id"])
    q = CLIENT.post("/api/v1/requests/quote", json=_quote_body(quote_world)).json()
    with db_conn.cursor() as cursor:
        cursor.execute(
            """
            INSERT INTO charging_request (
                user_id, vehicle_id, cluster_id, station_id, arrival_time, departure_time,
                soc_now, soc_target, battery_kwh_snapshot, max_kw_snapshot, eta, energy_needed_kwh, status
            ) VALUES (%s, %s, %s, %s, %s, %s, 40, 60, 37.23, 11, 0.9, 8.273333, 'CHARGING')
            RETURNING request_id
            """,
            (
                quote_world["user_id"],
                quote_world["vehicle_id"],
                quote_world["cluster_id"],
                quote_world["station_id"],
                quote_world["arrival"],
                quote_world["departure"],
            ),
        )
        request_id = cursor.fetchone()[0]
    db_conn.commit()

    resp = CLIENT.post(
        f"/api/v1/requests/{request_id}/reschedule",
        json={"quote_id": q["quote_id"], "option_kind": "AI_RECOMMENDED"},
    )
    assert resp.status_code == 409
    assert resp.json()["detail"]["code"] == "INVALID_REQUEST_STATUS"


def test_quote_end_to_end_with_live_ai_engine(db_conn, monkeypatch):
    live_ai = os.getenv("TEST_AI_URL", "").strip()
    if not live_ai:
        pytest.skip("Cần TEST_AI_URL")
    monkeypatch.setenv("AI_URL", live_ai)
    with db_conn.cursor() as cursor:
        cluster_id = add_cluster(cursor)
        _evn_tariffs(cursor, cluster_id)
        station_id, _port_id = add_station_with_port(cursor, cluster_id, port_kw=11)
        user_id, vehicle_id = add_user_with_vehicle(cursor, "e2e@sharegrid.vn", "43A-777.77")
    db_conn.commit()

    _as_user(user_id)
    slot0, _ = optimization_horizon()
    arrival = slot0 + timedelta(hours=1)
    departure = arrival + timedelta(hours=6)
    quote_resp = CLIENT.post(
        "/api/v1/requests/quote",
        json={
            "user_id": user_id,
            "vehicle_id": vehicle_id,
            "station_id": station_id,
            "arrival_time": arrival.isoformat(),
            "departure_time": departure.isoformat(),
            "soc_now": 30,
            "soc_target": 50,
        },
    )
    assert quote_resp.status_code == 200, quote_resp.text
    q = quote_resp.json()
    assert q["options"][0]["option_kind"] == "AI_RECOMMENDED"
    assert q["options"][0]["available"] is True

    book = CLIENT.post(
        "/api/v1/requests",
        json={
            "user_id": user_id,
            "vehicle_id": vehicle_id,
            "station_id": station_id,
            "arrival_time": arrival.isoformat(),
            "departure_time": departure.isoformat(),
            "soc_now": 30,
            "soc_target": 50,
            "idempotency_key": "e2e-live-1",
            "quote_id": q["quote_id"],
            "option_kind": "AI_RECOMMENDED",
        },
    )
    assert book.status_code == 202, book.text
    request_id = book.json()["request_id"]
    worker.run_until_idle("e2e-worker")

    confirmed = CLIENT.post(f"/api/v1/requests/{request_id}/confirm")
    assert confirmed.status_code == 200, confirmed.text
    assert confirmed.json()["window_locked"] is True

    sched = CLIENT.get(f"/api/v1/requests/{request_id}/schedule")
    assert sched.status_code == 200, sched.text
    s = sched.json()
    assert s["window_locked"] is True
    assert s["option_kind"] == "AI_RECOMMENDED"
    breakdown_sum = sum(dec(item["cost_vnd"]) for item in s["price_breakdown"])
    assert money(breakdown_sum + dec(s["service_fee_vnd"]) + dec(s["idle_fee_vnd"])) == money(s["total_vnd"])


def test_quote_forwards_duplicate_metadata_and_same_price_note_and_books_merged_option(
    db_conn, quote_world
):
    with db_conn.cursor() as cursor:
        cursor.execute("DELETE FROM tariff_window WHERE cluster_id = %s", (quote_world["cluster_id"],))
        for day_type in ("MON_SAT", "SUNDAY"):
            cursor.execute(
                """
                INSERT INTO tariff_window (
                    cluster_id, day_type, band, start_time, end_time, price_vnd_kwh, valid_from, valid_to
                ) VALUES (%s, %s, 'PEAK', '00:00', '24:00', 4212, '2025-01-01', '2099-12-31')
                """,
                (quote_world["cluster_id"], day_type),
            )
    db_conn.commit()

    _as_user(quote_world["user_id"])
    quote_resp = CLIENT.post("/api/v1/requests/quote", json=_quote_body(quote_world))
    assert quote_resp.status_code == 200, quote_resp.text
    quote_data = quote_resp.json()
    assert quote_data["same_price_note"] is not None
    assert "4.212 đ/kWh" in quote_data["same_price_note"]
    assert "AI chọn vậy" not in quote_data["same_price_note"]

    by_kind = {opt["option_kind"]: opt for opt in quote_data["options"]}
    ai_opt = by_kind["AI_RECOMMENDED"]
    assert ai_opt["duplicate_of"] is None
    assert set(ai_opt["also_matches"]) == {"CHARGE_NOW", "EARLIEST_FINISH"}
    assert by_kind["CHARGE_NOW"]["duplicate_of"] == "AI_RECOMMENDED"
    assert by_kind["EARLIEST_FINISH"]["duplicate_of"] == "AI_RECOMMENDED"

    book_resp = CLIENT.post(
        "/api/v1/requests",
        json={
            **_quote_body(quote_world),
            "idempotency_key": "merged-option-booking-1",
            "quote_id": quote_data["quote_id"],
            "option_kind": ai_opt["option_kind"],
        },
    )
    assert book_resp.status_code == 202, book_resp.text


def test_quote_returns_cheaper_alternatives_and_requote_can_book(db_conn, quote_world):
    slot0, _ = optimization_horizon()
    with db_conn.cursor() as cursor:
        cursor.execute("DELETE FROM tariff_window WHERE cluster_id = %s", (quote_world["cluster_id"],))
        peak_start = slot0.strftime("%H:%M")
        peak_end_dt = slot0 + timedelta(hours=4)
        peak_end = peak_end_dt.strftime("%H:%M")
        for day_type in ("MON_SAT", "SUNDAY"):
            if peak_start < peak_end:
                windows = [
                    ("OFF_PEAK", "00:00", peak_start, 1620),
                    ("PEAK", peak_start, peak_end, 4212),
                    ("OFF_PEAK", peak_end, "24:00", 1620),
                ]
            else:
                windows = [
                    ("PEAK", "00:00", peak_end, 4212),
                    ("OFF_PEAK", peak_end, peak_start, 1620),
                    ("PEAK", peak_start, "24:00", 4212),
                ]
            for band, s_t, e_t, price in windows:
                if s_t == e_t:
                    continue
                cursor.execute(
                    """
                    INSERT INTO tariff_window (
                        cluster_id, day_type, band, start_time, end_time, price_vnd_kwh, valid_from, valid_to
                    ) VALUES (%s, %s, %s, %s, %s, %s, '2025-01-01', '2099-12-31')
                    """,
                    (quote_world["cluster_id"], day_type, band, s_t, e_t, price),
                )
    db_conn.commit()

    peak_arrival = slot0 + timedelta(minutes=15)
    peak_departure = peak_arrival + timedelta(hours=3)
    _as_user(quote_world["user_id"])
    first_quote = CLIENT.post(
        "/api/v1/requests/quote",
        json=_quote_body(
            quote_world,
            arrival_time=peak_arrival.isoformat(),
            departure_time=peak_departure.isoformat(),
            soc_now=20,
            soc_target=80,
        ),
    )
    assert first_quote.status_code == 200, first_quote.text
    first_data = first_quote.json()
    alts = first_data["alternatives"]
    assert len(alts) >= 1
    alt = alts[0]
    assert alt["saving_vnd"] >= 10000 or alt["saving_ratio"] >= 0.10
    assert alt["total_vnd"] == pytest.approx(alt["energy_cost_vnd"] + first_data["service_fee_vnd"], abs=1.0)
    assert datetime.fromisoformat(alt["departure_time"]) - datetime.fromisoformat(alt["arrival_time"]) == timedelta(hours=3)

    with db_conn.cursor() as cursor:
        cursor.execute("SELECT COUNT(*) FROM charging_request")
        assert cursor.fetchone()[0] == 0
    db_conn.commit()

    requote = CLIENT.post(
        "/api/v1/requests/quote",
        json=_quote_body(
            quote_world,
            arrival_time=alt["arrival_time"],
            departure_time=alt["departure_time"],
            soc_now=20,
            soc_target=80,
        ),
    )
    assert requote.status_code == 200, requote.text
    requote_data = requote.json()
    assert requote_data["ai_recommended_cost_vnd"] < first_data["ai_recommended_cost_vnd"]

    booked = CLIENT.post(
        "/api/v1/requests",
        json=_quote_body(
            quote_world,
            arrival_time=alt["arrival_time"],
            departure_time=alt["departure_time"],
            soc_now=20,
            soc_target=80,
            idempotency_key="alt-window-booking-1",
            quote_id=requote_data["quote_id"],
            option_kind="AI_RECOMMENDED",
        ),
    )
    assert booked.status_code == 202, booked.text


