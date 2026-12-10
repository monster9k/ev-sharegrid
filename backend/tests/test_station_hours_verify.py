"""Ticket 07: trạm không 24h không làm sập snapshot cụm; duyệt trạm dựng thử snapshot;
hủy duyệt trạm thông báo cho request bị ảnh hưởng. Chạy trên PostgreSQL thật."""

from __future__ import annotations

from datetime import datetime, time, timedelta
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


def set_hours(cursor, station_id, opens, closes, *, status=None):
    cursor.execute(
        "UPDATE charging_station SET is_24h = FALSE, open_time = %s, close_time = %s WHERE station_id = %s",
        (opens, closes, station_id),
    )
    if status is not None:
        cursor.execute(
            "UPDATE charging_station SET status = %s, verified = %s WHERE station_id = %s",
            (status, status == "ACTIVE", station_id),
        )


@pytest.mark.parametrize(
    ("opens", "closes", "snapshot_at", "expected_open", "expected_close"),
    [
        # Đang mở: cửa sổ bắt đầu ở mốc slot của snapshot, đóng 22:00 cùng ngày.
        ("06:00", "22:00", datetime(2026, 12, 10, 10, 7, tzinfo=TZ),
         datetime(2026, 12, 10, 10, 0, tzinfo=TZ), datetime(2026, 12, 10, 22, 0, tzinfo=TZ)),
        # Đã đóng: lấy cửa sổ mở cửa kế tiếp (sáng hôm sau).
        ("06:00", "22:00", datetime(2026, 12, 10, 23, 0, tzinfo=TZ),
         datetime(2026, 12, 11, 6, 0, tzinfo=TZ), datetime(2026, 12, 11, 22, 0, tzinfo=TZ)),
        # Chưa mở: cửa sổ sáng nay.
        ("06:00", "22:00", datetime(2026, 12, 10, 4, 30, tzinfo=TZ),
         datetime(2026, 12, 10, 6, 0, tzinfo=TZ), datetime(2026, 12, 10, 22, 0, tzinfo=TZ)),
        # Cửa sổ qua đêm đang mở từ hôm qua.
        ("18:00", "02:00", datetime(2026, 12, 10, 1, 0, tzinfo=TZ),
         datetime(2026, 12, 10, 1, 0, tzinfo=TZ), datetime(2026, 12, 10, 2, 0, tzinfo=TZ)),
    ],
)
def test_snapshot_cuts_a_non_24h_station_to_its_nearest_opening_window(
    db_conn, opens, closes, snapshot_at, expected_open, expected_close
):
    from backend.ai_contract import build_cluster_snapshot

    with db_conn.cursor() as cursor:
        cluster_id = add_cluster(cursor)
        add_tariffs(cursor, cluster_id)
        station_id, _port_id = add_station_with_port(cursor, cluster_id)
        set_hours(cursor, station_id, opens, closes)
        snapshot = build_cluster_snapshot(cursor, cluster_id, 1, snapshot_time=snapshot_at)
    db_conn.rollback()

    station = snapshot["stations"][0]
    assert datetime.fromisoformat(station["open_time"]) == expected_open
    assert datetime.fromisoformat(station["close_time"]) == expected_close


@pytest.fixture
def real_llf(monkeypatch):
    """Giải bằng LLF thật của AI Engine trong tiến trình (không cần OR-Tools/HTTP)."""
    from ai_engine.baselines import solve_llf
    from ai_engine.schemas import OptimizeRequest
    from ai_engine.service import evaluate
    from backend import ai_contract

    snapshots = []

    def call_ai(snapshot):
        snapshots.append(snapshot)
        return evaluate(OptimizeRequest.model_validate(snapshot), solve_llf)

    monkeypatch.setattr(ai_contract, "_call_ai", call_ai)
    return snapshots


def as_admin():
    app.dependency_overrides[get_current_user] = lambda: AuthUser(1, "ADMIN", "admin@sharegrid.vn", "Admin")


def test_verifying_a_06_22_station_then_booking_in_the_cluster_keeps_slots_inside_opening_hours(
    db_conn, real_llf
):
    from backend.ai_contract import optimization_horizon, trigger_cluster_reoptimize

    horizon_start, horizon_end = optimization_horizon()
    with db_conn.cursor() as cursor:
        cluster_id = add_cluster(cursor)
        add_tariffs(cursor, cluster_id)
        add_station_with_port(cursor, cluster_id)  # trạm 24h đang chạy trong cụm
        station_id, _port_id = add_station_with_port(cursor, cluster_id)
        set_hours(cursor, station_id, "06:00", "22:00", status="PENDING")
    db_conn.commit()
    as_admin()

    verified = CLIENT.patch(f"/api/v1/admin/stations/{station_id}/verify", json={"verified": True})

    assert verified.status_code == 200, verified.text
    assert verified.json()["status"] == "ACTIVE"
    assert verified.json()["optimization_status"] in {"OPTIMAL", "FEASIBLE", "FALLBACK"}
    with db_conn.cursor() as cursor:
        _user_id, request_id = add_request(
            cursor, cluster_id, station_id, arrival=horizon_start, departure=horizon_end,
            energy_kwh=60, status="PENDING",
        )
    db_conn.commit()

    trigger_cluster_reoptimize(cluster_id, new_request_ids=[request_id])

    with db_conn.cursor() as cursor:
        cursor.execute(
            "SELECT slot_start FROM schedule WHERE request_id = %s AND is_active", (request_id,)
        )
        slots = [row[0].astimezone(TZ) for row in cursor.fetchall()]
    db_conn.commit()
    assert all(time(6) <= slot.time() < time(22) for slot in slots), slots
    if not time(21, 45) <= horizon_start.time() < time(22):
        assert slots, "trạm mở trong horizon nên request phải có slot"


def test_verify_is_refused_with_409_and_station_stays_pending_when_the_cluster_snapshot_breaks(
    db_conn, real_llf
):
    with db_conn.cursor() as cursor:
        cluster_id = add_cluster(cursor)  # cụm mới, chưa có biểu giá: snapshot không dựng được
        station_id, _port_id = add_station_with_port(cursor, cluster_id)
        set_hours(cursor, station_id, "06:00", "22:00", status="PENDING")
    db_conn.commit()
    as_admin()

    response = CLIENT.patch(f"/api/v1/admin/stations/{station_id}/verify", json={"verified": True})

    assert response.status_code == 409, response.text
    detail = response.json()["detail"]
    assert detail["code"] == "STATION_SNAPSHOT_INVALID"
    assert detail["message"]
    assert detail["details"]["station_id"] == station_id
    assert real_llf == []
    pending = CLIENT.get("/api/v1/admin/stations", params={"status": "PENDING"}).json()["data"]
    assert [(row["station_id"], row["verified"]) for row in pending] == [(station_id, False)]


def as_user(user_id):
    app.dependency_overrides[get_current_user] = lambda: AuthUser(user_id, "USER", f"u{user_id}@sharegrid.vn", "Người dùng")


def test_unverifying_a_station_fails_its_booked_requests_and_notifies_each_owner_once(db_conn, real_llf):
    from backend.ai_contract import optimization_horizon

    horizon_start, horizon_end = optimization_horizon()
    with db_conn.cursor() as cursor:
        cluster_id = add_cluster(cursor)
        add_tariffs(cursor, cluster_id)
        other_station, _ = add_station_with_port(cursor, cluster_id)
        station_id, port_id = add_station_with_port(cursor, cluster_id)
        booked = []
        for offset, status in ((0, "SCHEDULED"), (1, "CONFIRMED")):
            user_id, request_id = add_request(
                cursor, cluster_id, station_id, arrival=horizon_start + timedelta(minutes=offset),
                departure=horizon_end, energy_kwh=3, status=status,
            )
            add_slots(cursor, request_id, port_id, horizon_start + timedelta(hours=1 + offset), 2)
            booked.append((user_id, request_id))
        done_user, _done_request = add_request(
            cursor, cluster_id, station_id, arrival=horizon_start - timedelta(hours=3),
            departure=horizon_start - timedelta(hours=1), status="DONE",
        )
        bystander, _ = add_request(
            cursor, cluster_id, other_station, arrival=horizon_start + timedelta(minutes=2),
            departure=horizon_end, energy_kwh=3, status="SCHEDULED",
        )
    db_conn.commit()
    as_admin()

    response = CLIENT.patch(f"/api/v1/admin/stations/{station_id}/verify", json={"verified": False})

    assert response.status_code == 200, response.text
    assert response.json()["status"] == "PENDING"
    assert response.json()["affected_request_ids"] == sorted(request_id for _, request_id in booked)
    for user_id, request_id in booked:
        as_user(user_id)
        inbox = CLIENT.get("/api/v1/notifications").json()["notifications"]
        assert [(item["request_id"], item["type"]) for item in inbox] == [(request_id, "STATION_UNAVAILABLE")]
        assert "ShareGrid Bạch Đằng" in inbox[0]["body"]
        assert "ngừng nhận" in inbox[0]["body"]
        mine = CLIENT.get("/api/v1/requests/me").json()["data"]
        assert [(row["request_id"], row["status"]) for row in mine] == [(request_id, "FAILED")]
        schedule = CLIENT.get(f"/api/v1/requests/{request_id}/schedule")
        assert schedule.status_code == 200, schedule.text
        assert schedule.json()["slots"] == []
    as_user(done_user)
    assert CLIENT.get("/api/v1/notifications").json()["notifications"] == []
    as_user(bystander)
    assert all(item["type"] != "STATION_UNAVAILABLE" for item in CLIENT.get("/api/v1/notifications").json()["notifications"])
