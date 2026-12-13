from __future__ import annotations

from fastapi.testclient import TestClient

from backend.db import close_pool
from backend.main import app
from backend.port_order import port_code_order
from backend.tests.test_tariff_book import add_cluster, add_station_with_port, add_tariffs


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
