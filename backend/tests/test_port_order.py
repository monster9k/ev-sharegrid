from __future__ import annotations

from datetime import datetime, timedelta
from zoneinfo import ZoneInfo

from fastapi.testclient import TestClient

from backend.auth import get_current_user
from backend.db import close_pool
from backend.main import app
from backend.port_order import port_code_order
from backend.tests.test_host_report import add_host, add_port
from backend.tests.test_tariff_book import (
    add_cluster, add_request, add_slots, add_station_with_port, add_tariffs,
)


CODES = ["P10", "P2", "A1", "P11", "P9", "P3", "B"]
EXPECTED = ["A1", "B", "P1", "P2", "P3", "P9", "P10", "P11"]


def _station_with_ports(db_conn):
    with db_conn.cursor() as cursor:
        cluster_id = add_cluster(cursor)
        add_tariffs(cursor, cluster_id)
        station_id, _ = add_station_with_port(cursor, cluster_id)
        for code in CODES:
            cursor.execute(
                "INSERT INTO port (station_id, port_code, connector_type, control_type, min_power_kw, "
                "max_power_kw) VALUES (%s, %s, 'Type2', 'CONTINUOUS', 0, 7)",
                (station_id, code),
            )
    db_conn.commit()
    return station_id


def test_port_codes_sort_by_number_not_by_text(db_conn):
    station_id = _station_with_ports(db_conn)
    with db_conn.cursor() as cursor:
        cursor.execute(
            f"SELECT port_code FROM port WHERE station_id = %s ORDER BY {port_code_order()}, port_id",
            (station_id,),
        )
        codes = [row[0] for row in cursor.fetchall()]
    db_conn.commit()

    assert codes == EXPECTED


def test_station_detail_lists_ports_in_number_order(db_conn):
    station_id = _station_with_ports(db_conn)
    close_pool()
    try:
        response = TestClient(app).get(f"/api/v1/stations/{station_id}")
    finally:
        close_pool()

    assert response.status_code == 200, response.text
    body = response.json()
    station = body.get("data", body)
    assert [port["port_code"] for port in station["ports"]] == EXPECTED


def test_host_station_schedule_lists_ports_of_one_slot_in_number_order(db_conn):
    start = datetime(2026, 11, 20, 1, tzinfo=ZoneInfo("Asia/Ho_Chi_Minh"))
    with db_conn.cursor() as cursor:
        cluster_id = add_cluster(cursor)
        add_tariffs(cursor, cluster_id)
        host = add_host(cursor, "host-port-order@sharegrid.vn")
        station_id, _ = add_station_with_port(cursor, cluster_id)
        cursor.execute("UPDATE charging_station SET owner_id = %s WHERE station_id = %s",
                       (host.user_id, station_id))
        for minutes, code in enumerate(("P10", "P2")):
            port_id = add_port(cursor, station_id, code)
            _, request_id = add_request(cursor, cluster_id, station_id,
                                        arrival=start - timedelta(minutes=minutes),
                                        departure=start + timedelta(hours=5))
            add_slots(cursor, request_id, port_id, start, 1)
    db_conn.commit()
    app.dependency_overrides[get_current_user] = lambda: host
    close_pool()
    try:
        response = TestClient(app).get(f"/api/v1/host/stations/{station_id}/schedule")
    finally:
        close_pool()
        app.dependency_overrides.pop(get_current_user, None)

    assert response.status_code == 200, response.text
    assert [slot["port_code"] for slot in response.json()["slots"]] == ["P2", "P10"]
