"""Ticket 16 (EV-T11, D-03): cam kết năng lượng khi xác nhận lịch, chạy trên PostgreSQL thật.

Cam kết = kWh đã xếp trong các slot kết thúc trước ``departure − 15'`` (``commit_until``).
Lượt tối ưu sau làm phần điện đó giảm dưới cam kết → notification khẩn ``COMMITMENT_BROKEN``.
"""

from __future__ import annotations

from datetime import datetime, timedelta
from zoneinfo import ZoneInfo

import pytest
from fastapi.testclient import TestClient

from backend.auth import AuthUser, get_current_user
from backend.db import close_pool
from backend.main import app
from backend.tests.test_tariff_book import add_cluster, add_request, add_slots, add_station_with_port, add_tariffs


TZ = ZoneInfo("Asia/Ho_Chi_Minh")
CLIENT = TestClient(app)


@pytest.fixture(autouse=True)
def _fresh_pool():
    close_pool()
    yield
    close_pool()
    app.dependency_overrides.pop(get_current_user, None)


def as_user(user_id):
    app.dependency_overrides[get_current_user] = lambda: AuthUser(user_id, "USER", "u@sharegrid.vn", "U")


def test_confirm_promises_the_energy_scheduled_to_finish_fifteen_minutes_before_departure(db_conn):
    # Rời 22:00 → hứa tới 21:45. Lịch: 20:00–21:00 ở 7 kW (7 kWh) + 21:30–21:45 (1,75 kWh)
    # + 21:45–22:00 (1,75 kWh, kết thúc sau 21:45 nên không nằm trong cam kết) → 8,75 kWh.
    arrival = datetime(2026, 12, 20, 19, 0, tzinfo=TZ)
    with db_conn.cursor() as cursor:
        cluster_id = add_cluster(cursor)
        station_id, port_id = add_station_with_port(cursor, cluster_id)
        user_id, request_id = add_request(
            cursor, cluster_id, station_id, arrival=arrival, departure=arrival + timedelta(hours=3),
            energy_kwh=12,
        )
        add_slots(cursor, request_id, port_id, datetime(2026, 12, 20, 20, 0, tzinfo=TZ), 4)
        add_slots(cursor, request_id, port_id, datetime(2026, 12, 20, 21, 30, tzinfo=TZ), 2)
    db_conn.commit()
    as_user(user_id)

    response = CLIENT.post(f"/api/v1/requests/{request_id}/confirm")

    assert response.status_code == 200, response.text
    assert response.json() == {
        "request_id": request_id,
        "status": "CONFIRMED",
        "committed_kwh": 8.75,
        "commit_until": "2026-12-20T21:45:00+07:00",
    }
    with db_conn.cursor() as cursor:
        cursor.execute(
            "SELECT status, committed_kwh, commit_until FROM charging_request WHERE request_id = %s",
            (request_id,),
        )
        status, committed_kwh, commit_until = cursor.fetchone()
    db_conn.commit()
    assert status == "CONFIRMED"
    assert float(committed_kwh) == 8.75
    assert commit_until == datetime(2026, 12, 20, 21, 45, tzinfo=TZ)


@pytest.fixture
def confirmed(db_conn):
    """Request đã xác nhận trong horizon: lịch 4 slot 7 kW từ slot hiện tại, hứa 7 kWh."""
    from backend.ai_contract import optimization_horizon

    slot0, _ = optimization_horizon()
    with db_conn.cursor() as cursor:
        cluster_id = add_cluster(cursor)
        add_tariffs(cursor, cluster_id)
        station_id, port_id = add_station_with_port(cursor, cluster_id)
        user_id, request_id = add_request(
            cursor, cluster_id, station_id, arrival=slot0, departure=slot0 + timedelta(hours=3),
            energy_kwh=7,
        )
        add_slots(cursor, request_id, port_id, slot0, 4)
    db_conn.commit()
    as_user(user_id)
    response = CLIENT.post(f"/api/v1/requests/{request_id}/confirm")
    assert response.status_code == 200, response.text
    assert response.json()["committed_kwh"] == 7.0
    return {"cluster_id": cluster_id, "port_id": port_id, "user_id": user_id,
            "request_id": request_id, "slot0": slot0}


def plan(confirmed, count, start=0):
    """Slot (request, cổng, giờ, 7 kW) cho AI giả, từ slot ``start`` sau slot hiện tại."""
    return [
        (confirmed["request_id"], confirmed["port_id"],
         confirmed["slot0"] + timedelta(minutes=15 * (start + index)), 7)
        for index in range(count)
    ]


def test_snapshot_carries_the_commitment_of_a_confirmed_request(confirmed):
    from backend.reoptimize import reoptimize_cluster
    from backend.tests.test_reoptimize import ai_answer

    seen = []

    def ai(snapshot):
        seen.append(snapshot)
        return ai_answer(snapshot, plan(confirmed, 4))

    outcome = reoptimize_cluster(confirmed["cluster_id"], solve=ai)

    assert outcome.status == "COMPLETED", outcome
    (request,) = seen[0]["requests"]
    assert request["committed_kwh"] == 7.0
    until = confirmed["slot0"] + timedelta(hours=3) - timedelta(minutes=15)
    assert request["commit_until"] == until.astimezone(TZ).isoformat()


def notifications(db_conn, user_id):
    with db_conn.cursor() as cursor:
        cursor.execute(
            "SELECT type, title, body FROM notification WHERE user_id = %s ORDER BY notif_id",
            (user_id,),
        )
        rows = cursor.fetchall()
    db_conn.commit()
    return rows


def test_a_run_that_cuts_energy_below_the_commitment_sends_one_urgent_notification(db_conn, confirmed):
    from backend.reoptimize import reoptimize_cluster
    from backend.tests.test_reoptimize import ai_answer

    # Hứa 7 kWh; lượt mới chỉ còn 2 slot 7 kW = 3,5 kWh trước hạn cam kết.
    cut = reoptimize_cluster(confirmed["cluster_id"], solve=lambda s: ai_answer(s, plan(confirmed, 2)))
    again = reoptimize_cluster(confirmed["cluster_id"], solve=lambda s: ai_answer(s, plan(confirmed, 2)))

    assert cut.status == again.status == "COMPLETED"
    broken = [row for row in notifications(db_conn, confirmed["user_id"]) if row[0] == "COMMITMENT_BROKEN"]
    assert len(broken) == 1  # lượt sau không thiếu thêm → không báo lại
    _, title, body = broken[0]
    assert title.startswith("Khẩn")
    assert "3,50 kWh" in body and "7,00 kWh" in body


def test_a_run_that_keeps_the_promised_energy_sends_no_urgent_notification(db_conn, confirmed):
    from backend.reoptimize import reoptimize_cluster
    from backend.tests.test_reoptimize import ai_answer

    # Dời sang slot khác nhưng vẫn đủ 7 kWh trước hạn cam kết.
    outcome = reoptimize_cluster(confirmed["cluster_id"], solve=lambda s: ai_answer(s, plan(confirmed, 4, start=2)))

    assert outcome.status == "COMPLETED"
    assert [row[0] for row in notifications(db_conn, confirmed["user_id"])] == ["SCHEDULE_CHANGED"]


def test_schedule_response_shows_the_commitment(confirmed):
    response = CLIENT.get(f"/api/v1/requests/{confirmed['request_id']}/schedule")

    assert response.status_code == 200, response.text
    until = confirmed["slot0"] + timedelta(hours=3) - timedelta(minutes=15)
    assert response.json()["committed_kwh"] == 7.0
    assert response.json()["commit_until"] == until.astimezone(TZ).isoformat()
