import os
from datetime import date as date_type, datetime, timedelta
from typing import Literal, Optional

import pandas as pd
from fastapi import HTTPException

from backend import tariff_book
from backend.clock import SLOT_MINUTES, VN_TZ, vn_iso
from backend.db import connect, dict_cursor
from backend.errors import api_error
from backend.port_order import port_code_order

BASE_DIR = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DATA_DIR = os.path.join(BASE_DIR, "data")


def list_vehicle_models():
    """Lấy danh mục 19 mẫu xe điện thực tế từ khảo sát của Ánh"""
    try:
        conn = connect()
        cur = dict_cursor(conn)
        cur.execute("""
            SELECT model_id, brand, model_name, vehicle_type, connector_type,
                   battery_kwh, max_kw, max_ac_kw, max_dc_kw, standard_charger_kw, source_ref, data_note
            FROM vehicle_model
            ORDER BY model_id ASC;
        """)
        models = cur.fetchall()
        cur.close()
        conn.close()
        return {"status": "success", "count": len(models), "data": models}
    except Exception:
        # Fallback đọc từ file CSV đã làm sạch
        csv_path = os.path.join(DATA_DIR, "vehicle_model_cleaned.csv")
        if os.path.exists(csv_path):
            df = pd.read_csv(csv_path)
            return {"status": "success", "count": len(df), "data": df.to_dict("records")}
        raise api_error(500, "CATALOG_UNAVAILABLE", "Không thể truy vấn danh mục mẫu xe điện.")


def tariff_day(cluster_id: Optional[int], date: Optional[date_type]):
    """Biểu giá 24 giờ của một cụm trong một ngày, đọc từ tariff_window (TariffBook).

    Không có ``cluster_id`` thì dùng cụm ACTIVE có id nhỏ nhất; không có ``date`` thì
    dùng hôm nay theo giờ Việt Nam. ``data`` giữ dạng 24 dòng theo giờ (giá lấy ở HH:30),
    ``intervals`` là các khoảng giá liên tục chính xác tới từng phút.
    """
    day = date or datetime.now(VN_TZ).date()
    try:
        connection = connect()
    except Exception as exc:
        raise api_error(503, "DATABASE_UNAVAILABLE", "Không kết nối được cơ sở dữ liệu biểu giá") from exc
    try:
        with dict_cursor(connection) as cursor:
            if cluster_id is None:
                cluster_id = tariff_book.default_cluster_id(cursor)
                if cluster_id is None:
                    raise api_error(404, "CLUSTER_NOT_FOUND", "Chưa có cụm điều phối nào đang hoạt động")
            elif not tariff_book.cluster_exists(cursor, cluster_id):
                raise api_error(404, "CLUSTER_NOT_FOUND", "Không tìm thấy cụm điều phối", cluster_id=cluster_id)
            start = datetime.combine(day, datetime.min.time(), VN_TZ)
            intervals = tariff_book.timeline(cursor, cluster_id, start, start + timedelta(days=1))
    except tariff_book.TariffUnavailableError as exc:
        raise api_error(409, "TARIFF_UNAVAILABLE", str(exc), cluster_id=cluster_id, date=day.isoformat()) from exc
    except HTTPException:
        raise
    except Exception as exc:
        raise api_error(503, "DATABASE_UNAVAILABLE", "Không đọc được biểu giá") from exc
    finally:
        connection.close()

    hourly = []
    for hour in range(24):
        sample = tariff_book.find(intervals, start + timedelta(hours=hour, minutes=30))
        hourly.append({
            "hour": hour,
            "start_time": f"{hour:02d}:00",
            "end_time": f"{hour + 1:02d}:00",
            "tariff_tier": sample.band,
            "vnd_per_kwh": float(sample.price_vnd_kwh),
        })
    rates: dict[str, float] = {}
    for interval in intervals:
        if interval.band is not None:
            rates.setdefault(interval.band, float(interval.price_vnd_kwh))
    return {
        "status": "success",
        "cluster_id": cluster_id,
        "date": day.isoformat(),
        "count": len(hourly),
        "data": hourly,
        "rates": rates,
        "intervals": [
            {
                "start_time": interval.start.isoformat(),
                "end_time": interval.end.isoformat(),
                "tariff_tier": interval.band,
                "vnd_per_kwh": float(interval.price_vnd_kwh),
            }
            for interval in intervals
        ],
    }


# Cột công khai của trạm (không lộ owner_id, ocpp_id, phone, osm_id, qa_notes, location).
_PUBLIC_STATION_COLUMNS = """
    s.station_id, s.cluster_id, s.name, s.address, s.province, s.area_label,
    s.supported_vehicle_type, s.status, s.verified, s.lat, s.lng,
    s.open_time, s.close_time, s.is_24h, s.station_power_kw, s.service_fee_vnd,
    s.price_override_vnd_kwh, s.max_session_minutes, s.rating, s.listed_network,
    s.listed_port_count, s.source_type, s.field_sources
"""

# Cổng theo trạm tại slot hiện tại: tổng, ACTIVE, ACTIVE và chưa có slot lịch active nào ở
# slot hiện tại (``free_ports``; có lọc đầu nối thì chỉ đếm cổng đúng đầu nối), đầu nối ACTIVE.
_PORT_SUMMARY = """
    LEFT JOIN LATERAL (
        SELECT count(*) AS port_count,
               count(*) FILTER (WHERE p.status = 'ACTIVE') AS active_ports,
               count(*) FILTER (
                   WHERE p.status = 'ACTIVE'
                     AND (%(connector)s IS NULL OR p.connector_type = %(connector)s)
                     AND NOT EXISTS (
                         SELECT 1 FROM schedule sc
                         JOIN charging_request busy ON busy.request_id = sc.request_id
                         WHERE sc.port_id = p.port_id AND sc.is_active AND sc.slot_start = %(slot)s
                           AND busy.status IN ('PENDING', 'SCHEDULED', 'CONFIRMED', 'CHARGING')
                     )
               ) AS free_ports,
               COALESCE(
                   array_agg(DISTINCT p.connector_type ORDER BY p.connector_type)
                       FILTER (WHERE p.status = 'ACTIVE'),
                   ARRAY[]::varchar[]
               ) AS connector_types
        FROM port p WHERE p.station_id = s.station_id
    ) ports ON TRUE
"""

ConnectorFilter = Literal["CCS2", "Type2", "CHAdeMO", "AC_HOME"]
VehicleTypeFilter = Literal["CAR", "MOTORBIKE"]


def _current_slot(now: datetime) -> datetime:
    return now.replace(second=0, microsecond=0) - timedelta(minutes=now.minute % SLOT_MINUTES)


def _add_current_price(cursor, stations: list[dict], now: datetime) -> None:
    """``current_price_vnd``: giá ghi đè của trạm nếu có, không thì giá biểu giá của cụm lúc này
    (TariffBook); biểu giá hở → ``None``. ``current_tariff_tier`` là bậc giá (``None`` khi ghi đè)."""
    by_cluster: dict[int, Optional[tariff_book.TariffInterval]] = {}
    for station in stations:
        override = station.get("price_override_vnd_kwh")
        cluster_id = station.get("cluster_id")
        interval = None
        if override is None and cluster_id is not None:
            if cluster_id not in by_cluster:
                try:
                    by_cluster[cluster_id] = tariff_book.price_at(cursor, int(cluster_id), now)
                except tariff_book.TariffUnavailableError:
                    by_cluster[cluster_id] = None
            interval = by_cluster[cluster_id]
        if override is not None:
            station["current_price_vnd"] = float(override)
            station["current_tariff_tier"] = None
        else:
            station["current_price_vnd"] = None if interval is None else float(interval.price_vnd_kwh)
            station["current_tariff_tier"] = None if interval is None else interval.band
        for name in ("port_count", "active_ports", "free_ports"):
            if name in station:
                station[name] = int(station[name] or 0)


def search_stations(
    lat: Optional[float],
    lng: Optional[float],
    radius_km: float,
    connector_type: Optional[str],
    vehicle_type: Optional[str],
):
    """Trạm ACTIVE + verified (cụm ACTIVE) để đặt lịch, kèm số cổng trống và giá hiện tại.

    ``connector_type``: chỉ trạm có cổng ACTIVE đúng đầu nối; ``vehicle_type``: trạm nhận
    loại xe đó (ALL hoặc đúng loại). Có ``lat``/``lng`` thì lọc trong ``radius_km`` (PostGIS)
    và sắp theo ``distance_km``. Trạm PENDING/chưa xác minh không bao giờ được trả.
    DB lỗi → 503 ``DATABASE_UNAVAILABLE`` (không còn đọc CSV thay thế).
    """
    now = datetime.now(VN_TZ)
    params = {
        "connector": connector_type,
        "vehicle_type": vehicle_type,
        "slot": _current_slot(now),
        "lat": lat,
        "lng": lng,
        "radius_m": radius_km * 1000,
    }
    nearby = lat is not None and lng is not None
    distance = (
        ", ST_Distance(s.location, ST_SetSRID(ST_MakePoint(%(lng)s, %(lat)s), 4326)::geography)"
        " / 1000.0 AS distance_km"
        if nearby else ""
    )
    query = f"""
        SELECT {_PUBLIC_STATION_COLUMNS}, ports.port_count, ports.active_ports,
               ports.free_ports, ports.connector_types {distance}
        FROM charging_station s
        JOIN grid_cluster gc ON gc.cluster_id = s.cluster_id AND gc.status = 'ACTIVE'
        {_PORT_SUMMARY}
        WHERE s.status = 'ACTIVE' AND s.verified
          AND (%(connector)s IS NULL OR EXISTS (
              SELECT 1 FROM port p
              WHERE p.station_id = s.station_id AND p.status = 'ACTIVE' AND p.connector_type = %(connector)s
          ))
          AND (%(vehicle_type)s IS NULL
               OR COALESCE(s.supported_vehicle_type, 'ALL') IN ('ALL', %(vehicle_type)s))
    """
    if nearby:
        query += """
          AND s.location IS NOT NULL
          AND ST_DWithin(s.location, ST_SetSRID(ST_MakePoint(%(lng)s, %(lat)s), 4326)::geography, %(radius_m)s)
        ORDER BY distance_km ASC, s.station_id ASC
        """
    else:
        query += " ORDER BY s.station_id ASC"
    try:
        connection = connect()
    except Exception as exc:
        raise api_error(503, "DATABASE_UNAVAILABLE", "Không kết nối được cơ sở dữ liệu trạm sạc") from exc
    try:
        with dict_cursor(connection) as cursor:
            cursor.execute(query, params)
            stations = [dict(row) for row in cursor.fetchall()]
            _add_current_price(cursor, stations, now)
    except Exception as exc:
        raise api_error(503, "DATABASE_UNAVAILABLE", "Không đọc được danh sách trạm sạc") from exc
    finally:
        connection.close()
    return {"status": "success", "as_of": now.isoformat(), "count": len(stations), "data": stations}


def station_detail(station_id: int):
    """Chi tiết công khai của một trạm đã xác minh (cột tường minh) và danh sách cổng.

    Trạm chưa xác minh (PENDING, bị khóa) → 404 ``STATION_NOT_FOUND``.
    """
    now = datetime.now(VN_TZ)
    try:
        connection = connect()
    except Exception as exc:
        raise api_error(503, "DATABASE_UNAVAILABLE", "Không kết nối được cơ sở dữ liệu trạm sạc") from exc
    try:
        with dict_cursor(connection) as cursor:
            cursor.execute(
                f"""
                SELECT {_PUBLIC_STATION_COLUMNS}, s.listed_max_port_kw, s.source_ref,
                       ports.port_count, ports.active_ports, ports.free_ports, ports.connector_types
                FROM charging_station s
                {_PORT_SUMMARY}
                WHERE s.station_id = %(station_id)s AND s.verified
                """,
                {"station_id": station_id, "connector": None, "slot": _current_slot(now)},
            )
            station = cursor.fetchone()
            if station is None:
                raise api_error(404, "STATION_NOT_FOUND", "Không tìm thấy trạm sạc", station_id=station_id)
            station = dict(station)
            cursor.execute(
                f"""
                SELECT port_id, port_code, connector_type, control_type, status,
                       min_power_kw, max_power_kw, expected_back_at, source_type
                FROM port WHERE station_id = %s ORDER BY {port_code_order()}, port_id
                """,
                (station_id,),
            )
            station["ports"] = [dict(row) for row in cursor.fetchall()]
            _add_current_price(cursor, [station], now)
    except HTTPException:
        raise
    except Exception as exc:
        raise api_error(503, "DATABASE_UNAVAILABLE", "Không tải được chi tiết trạm sạc") from exc
    finally:
        connection.close()
    for port in station["ports"]:
        port["expected_back_at"] = vn_iso(port["expected_back_at"])
    return {"status": "success", "data": station}
