from pathlib import Path

import pandas as pd

from backend.migrations import MIGRATIONS_DIR
from backend.station_lifecycle import MAX_STATION_POWER_KW
from backend.tests.test_tariff_book import add_cluster, add_request, add_station_with_port
from scripts import import_catalog

ROOT = Path(__file__).resolve().parents[2]
OUT_OF_REGION = {81, 103, 104, 105, 106, 107}
CAPPED = {2, 3, 5, 6, 7, 8, 9, 11, 13, 14, 17}
KEPT_AS_SUM = {4, 10, 12, 15, 16, 18, 19, 20, 21, 22, 23, 24, 25, 26}
MIGRATION = Path(MIGRATIONS_DIR) / "400_station_data_cleanup.sql"


def stations():
    return pd.read_csv(ROOT / "data" / "charging_station_cleaned.csv", dtype=str, keep_default_na=False)


def ports():
    return pd.read_csv(ROOT / "data" / "port_cleaned.csv", dtype=str, keep_default_na=False)


def test_seed_keeps_only_provinces_that_have_a_cluster():
    frame = stations()
    assert not OUT_OF_REGION & set(frame.station_id.astype(int))
    assert set(frame.province) <= {"Đà Nẵng", "Hà Nội", "TP. Hồ Chí Minh"}
    assert import_catalog.assign_cluster("Cần Thơ", "1A Lộ Vòng Cung") is None
    assert import_catalog.assign_cluster("Hải Phòng", "90 Tư Thủy") is None
    assert import_catalog.assign_cluster("Đà Nẵng", "Sơn Trà") == 2
    assert import_catalog.assign_cluster("Đà Nẵng", "Hải Châu") == 1


def test_no_station_cap_exceeds_what_the_api_lets_anyone_enter():
    frame = stations()
    assert import_catalog.MAX_STATION_POWER_KW == MAX_STATION_POWER_KW
    assert frame.station_power_kw.astype(float).max() <= MAX_STATION_POWER_KW


def test_capped_stations_keep_the_assumed_label_and_say_the_real_cap_is_unknown():
    frame = stations().set_index("station_id")
    nameplate = ports().assign(kw=lambda p: p.max_power_kw.astype(float)).groupby("station_id").kw.sum()
    for sid in CAPPED:
        row = frame.loc[str(sid)]
        assert float(row.station_power_kw) == MAX_STATION_POWER_KW
        assert nameplate[str(sid)] > MAX_STATION_POWER_KW
        assert '"station_power_kw": "ASSUMED"' in row.field_sources
        assert "trần thật chưa có nguồn" in row.qa_notes
    for sid in KEPT_AS_SUM:
        row = frame.loc[str(sid)]
        assert float(row.station_power_kw) == round(nameplate[str(sid)], 3) <= MAX_STATION_POWER_KW


def test_committed_seed_matches_what_the_builder_produces():
    built, _ = import_catalog.build_station_catalog(*import_catalog.load_catalog_sources())
    committed = stations()
    assert sorted(built.station_id.astype(int)) == sorted(committed.station_id.astype(int))
    by_id = committed.set_index("station_id")
    for row in built.itertuples():
        assert float(by_id.loc[str(row.station_id)].station_power_kw) == float(row.station_power_kw)


def insert_station(cursor, station_id, cluster_id, province, status, power_kw, power_source="ASSUMED"):
    cursor.execute(
        "INSERT INTO charging_station (station_id, cluster_id, name, address, province, status, verified, "
        "station_power_kw, lat, lng, field_sources) VALUES (%s, %s, %s, 'x', %s, %s, FALSE, %s, 16.0, 108.2, "
        "jsonb_build_object('station_power_kw', %s::text))",
        (station_id, cluster_id, f"Trạm {station_id}", province, status, power_kw, power_source),
    )


def station_rows(db_conn):
    with db_conn.cursor() as cursor:
        cursor.execute("SELECT station_id, station_power_kw FROM charging_station ORDER BY station_id")
        rows = {int(sid): float(kw) for sid, kw in cursor.fetchall()}
    db_conn.commit()
    return rows


def test_migration_cleans_an_old_volume_without_breaking_foreign_keys(db_conn):
    from datetime import datetime, timedelta, timezone

    with db_conn.cursor() as cursor:
        cluster_id = add_cluster(cursor)
        insert_station(cursor, 81, cluster_id, "Cần Thơ", "PENDING", 0)
        insert_station(cursor, 103, cluster_id, "Hải Phòng", "PENDING", 0)
        insert_station(cursor, 104, cluster_id, "Hải Phòng", "PENDING", 0)
        insert_station(cursor, 2, cluster_id, "Đà Nẵng", "ACTIVE", 2871)
        insert_station(cursor, 4, cluster_id, "Đà Nẵng", "ACTIVE", 1200)
        insert_station(cursor, 5, cluster_id, "Đà Nẵng", "ACTIVE", 1500, power_source="TAI_CHO")
        cursor.execute(
            "INSERT INTO port (station_id, port_code, connector_type, control_type, min_power_kw, max_power_kw) "
            "VALUES (103, 'P1', 'CCS2', 'CONTINUOUS', 0, 60)"
        )
        start = datetime.now(timezone.utc) + timedelta(hours=1)
        add_request(cursor, cluster_id, 104, arrival=start, departure=start + timedelta(hours=2))
        cursor.execute("SELECT setval(pg_get_serial_sequence('charging_station', 'station_id'), 1000)")
        add_station_with_port(cursor, cluster_id)
        cursor.execute(MIGRATION.read_text(encoding="utf-8"))
    db_conn.commit()

    rows = station_rows(db_conn)
    assert 81 not in rows and 103 not in rows
    assert rows[104] == 0
    assert rows[2] == MAX_STATION_POWER_KW
    assert rows[4] == 1200
    assert rows[5] == 1500
    with db_conn.cursor() as cursor:
        cursor.execute("SELECT COUNT(*) FROM port WHERE station_id = 103")
        assert cursor.fetchone()[0] == 0
    db_conn.commit()
