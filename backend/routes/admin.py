"""Administrative cluster, tariff, benchmark, and forecast endpoints."""

from __future__ import annotations

import json
import os
import re
from datetime import date, datetime, timedelta, timezone
from pathlib import Path
from typing import Literal
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

import httpx
from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import AwareDatetime, BaseModel, Field, field_validator, model_validator

from ai_engine.schemas import (
    Algorithm, BenchmarkRequest, BenchmarkResponse, ForecastModel, ForecastRequest, ForecastResponse,
)
from backend.ai_contract import AI_TIMEOUT_SECONDS
from backend.station_lifecycle import (
    StationEdit, dry_run_cluster_snapshot, edit_station, fail_requests_at_station, notify_station_owner,
)
from backend.jobs import enqueue_optimization, queued_fields
from backend import audit, sessions, tariff_book
from backend.auth import AuthUser, require_roles
from backend.db import connect, dict_cursor, transaction


router = APIRouter(prefix="/api/v1/admin", tags=["Admin Portal"])
VN_TZ = tariff_book.VN_TZ
DEFAULT_BENCHMARK_REPORT_PATH = "/app/ai_engine/benchmark_real.json"
CLOCK_PATTERN = re.compile(r"^(?:(?:[01]\d|2[0-3]):[0-5]\d|24:00)$")


class ClusterPatch(BaseModel):
    """Sửa một phần cụm: chỉ trường có trong body được đổi (h3_index/centroid gửi null để xóa)."""

    name: str | None = Field(default=None, min_length=1, max_length=100)
    province: str | None = Field(default=None, min_length=1, max_length=50)
    grid_limit_kw: float | None = Field(default=None, gt=0, le=1_000_000)
    timezone: str | None = Field(default=None, max_length=50)
    status: Literal["ACTIVE", "INACTIVE"] | None = None
    h3_index: str | None = Field(default=None, max_length=20)
    centroid_lat: float | None = Field(default=None, ge=-90, le=90)
    centroid_lng: float | None = Field(default=None, ge=-180, le=180)

    @field_validator("name", "province")
    @classmethod
    def _nonblank(cls, value: str | None) -> str | None:
        if value is None:
            return None
        value = value.strip()
        if not value:
            raise ValueError("value must not be blank")
        return value

    @field_validator("timezone")
    @classmethod
    def _timezone(cls, value: str | None) -> str | None:
        return None if value is None else _valid_timezone(value)

    @model_validator(mode="after")
    def _consistent(self):
        given = self.model_fields_set
        if not given:
            raise ValueError("gửi ít nhất một trường cần sửa")
        for name in ("name", "province", "grid_limit_kw", "timezone", "status"):
            if name in given and getattr(self, name) is None:
                raise ValueError(f"{name} không được null")
        if ("centroid_lat" in given) != ("centroid_lng" in given) or (
            (self.centroid_lat is None) != (self.centroid_lng is None)
        ):
            raise ValueError("centroid_lat and centroid_lng must be supplied together")
        return self


class StationVerifyPatch(BaseModel):
    verified: bool


class AdminForecastRun(BaseModel):
    cluster_id: int = Field(gt=0)
    horizon_hours: int = Field(default=24, ge=1, le=168)
    model: ForecastModel = ForecastModel.BEST


class AdminBenchmarkRequest(BenchmarkRequest):
    algorithms: list[Algorithm] = Field(min_length=1, max_length=11)
    repeats: int = Field(default=1, ge=1, le=5)


class TariffWindowInput(BaseModel):
    day_type: Literal["MON_SAT", "SUNDAY", "HOLIDAY", "WEEKDAY", "WEEKEND"]
    band: Literal["OFF_PEAK", "NORMAL", "PEAK"]
    start_time: str
    end_time: str
    price_vnd_kwh: float = Field(ge=0, le=10_000_000)

    @field_validator("start_time", "end_time")
    @classmethod
    def validate_clock(cls, value: str) -> str:
        if not CLOCK_PATTERN.fullmatch(value):
            raise ValueError("time must use HH:MM from 00:00 through 24:00")
        return value


class TariffSet(BaseModel):
    tariffs: list[TariffWindowInput] = Field(min_length=2, max_length=100)
    # Ngày bắt đầu hiệu lực (giờ Việt Nam); bỏ trống = hôm nay. Không cho sửa quá khứ.
    valid_from: date | None = None


def _tariff_invalid(errors: list[str]) -> HTTPException:
    return HTTPException(
        status_code=422,
        detail={
            "code": "TARIFF_INVALID",
            "message": "Biểu giá không hợp lệ: " + "; ".join(errors),
            "details": {"errors": errors},
            "suggestions": [],
        },
    )


def _admin_rows(sql, params=()):
    try:
        connection = connect()
    except Exception as exc:
        raise HTTPException(status_code=503, detail="Admin database is unavailable") from exc
    try:
        with dict_cursor(connection) as cursor:
            cursor.execute(sql, params)
            return cursor.fetchall()
    except Exception as exc:
        raise HTTPException(status_code=503, detail="Could not load admin data") from exc
    finally:
        connection.close()


@router.get("/clusters")
def get_clusters(_admin: AuthUser = Depends(require_roles("ADMIN"))):
    rows = _admin_rows("""
        SELECT c.cluster_id, c.name, c.province, c.timezone, c.status, c.grid_limit_kw,
               COALESCE(t.tariffs, '[]') AS tariffs
        FROM grid_cluster c
        LEFT JOIN LATERAL (
            SELECT jsonb_agg(jsonb_build_object(
                'day_type', day_type, 'band', band, 'source_ref', source_ref,
                'start_time', left(start_time::text, 5), 'end_time', left(end_time::text, 5),
                'price_vnd_kwh', price_vnd_kwh
            ) ORDER BY day_type, start_time) AS tariffs
            FROM tariff_window
            WHERE cluster_id = c.cluster_id AND CURRENT_DATE BETWEEN valid_from AND valid_to
        ) t ON TRUE
        ORDER BY c.cluster_id
    """)
    return {"count": len(rows), "data": rows}


@router.get("/stations")
def get_admin_stations(
    status: Literal["PENDING", "ACTIVE", "MAINTENANCE", "OFFLINE"] | None = None,
    _admin: AuthUser = Depends(require_roles("ADMIN")),
):
    rows = _admin_rows("""
        SELECT station_id, cluster_id, name, address, province, lat, lng,
               status, verified, station_power_kw
        FROM charging_station
        WHERE (%s IS NULL OR status = %s)
        ORDER BY station_id
    """, (status, status))
    return {"count": len(rows), "data": rows}


@router.patch("/clusters/{cluster_id}")
def update_cluster(
    cluster_id: int,
    body: ClusterPatch,
    admin: AuthUser = Depends(require_roles("ADMIN")),
):
    """Sửa một phần thông tin cụm. Đổi trần cụm hoặc múi giờ của cụm ACTIVE → xếp job tối ưu lại;
    đổi tên/tỉnh/tọa độ thì không. Không cho ngừng cụm còn trạm ACTIVE hoặc request đang mở."""
    changes = body.model_dump(exclude_unset=True)
    job_id = None
    try:
        with transaction() as connection, dict_cursor(connection) as cursor:
            cursor.execute(
                f"SELECT {', '.join(CLUSTER_COLUMNS)} FROM grid_cluster WHERE cluster_id = %s FOR UPDATE",
                (cluster_id,),
            )
            row = cursor.fetchone()
            if row is None:
                raise _error(404, "CLUSTER_NOT_FOUND", "Không tìm thấy cụm điều phối.", {"cluster_id": cluster_id})
            before = _cluster_json(row)
            if "name" in changes and _cluster_name_taken(cursor, changes["name"], cluster_id):
                raise _cluster_name_conflict(changes["name"])
            if changes.get("status") == "INACTIVE" and before["status"] != "INACTIVE":
                _ensure_cluster_can_stop(cursor, cluster_id)
            assignments = ", ".join(f"{column} = %({column})s" for column in changes)
            cursor.execute(
                f"UPDATE grid_cluster SET {assignments} WHERE cluster_id = %(cluster_id)s "
                f"RETURNING {', '.join(CLUSTER_COLUMNS)}",
                {**changes, "cluster_id": cluster_id},
            )
            after = _cluster_json(cursor.fetchone())
            old, new = audit.changed(before, after)
            audit.record(cursor, admin, "CLUSTER_UPDATED", "grid_cluster", cluster_id, old=old, new=new)
            if after["status"] == "ACTIVE" and {"grid_limit_kw", "timezone"} & set(new):
                trigger = "GRID_LIMIT_CHANGED" if "grid_limit_kw" in new else "CLUSTER_UPDATED"
                job_id = enqueue_optimization(cursor, cluster_id, trigger)
    except HTTPException:
        raise
    except Exception as exc:
        raise HTTPException(status_code=503, detail="Could not update grid cluster") from exc
    if job_id is None:
        return {**after, "optimization_status": None, "job_id": None, "reoptimize": None}
    return {**after, **queued_fields(job_id)}


def _ensure_cluster_can_stop(cursor, cluster_id: int) -> None:
    cursor.execute(
        "SELECT station_id FROM charging_station WHERE cluster_id = %s AND status = 'ACTIVE' ORDER BY station_id",
        (cluster_id,),
    )
    station_ids = [int(row["station_id"]) for row in cursor.fetchall()]
    cursor.execute(
        """
        SELECT request_id FROM charging_request
        WHERE cluster_id = %s AND status IN ('PENDING', 'SCHEDULED', 'CONFIRMED', 'CHARGING')
        ORDER BY request_id
        """,
        (cluster_id,),
    )
    request_ids = [int(row["request_id"]) for row in cursor.fetchall()]
    if station_ids or request_ids:
        raise _error(
            409, "CLUSTER_IN_USE",
            "Không thể ngừng cụm khi còn trạm đang hoạt động hoặc yêu cầu sạc đang mở.",
            {"cluster_id": cluster_id, "active_station_ids": station_ids, "open_request_ids": request_ids},
            ["Khóa hoặc đưa các trạm về bảo trì trước", "Chờ các yêu cầu đang mở kết thúc"],
        )


@router.patch("/stations/{station_id}/verify")
def verify_station(
    station_id: int,
    body: StationVerifyPatch,
    admin: AuthUser = Depends(require_roles("ADMIN")),
):
    try:
        connection = connect()
    except Exception as exc:
        raise HTTPException(status_code=503, detail="Admin database is unavailable") from exc
    cluster_id = None
    affected: list[int] = []
    stopped: list[int] = []
    try:
        with connection:
            with dict_cursor(connection) as cursor:
                cursor.execute(
                    "SELECT station_id, cluster_id, lat, lng, name, status, verified "
                    "FROM charging_station WHERE station_id = %s FOR UPDATE",
                    (station_id,),
                )
                station = cursor.fetchone()
                if station is None:
                    raise HTTPException(status_code=404, detail="Charging station not found")
                if body.verified and (station["lat"] is None or station["lng"] is None):
                    raise HTTPException(status_code=409, detail="A station needs both latitude and longitude before verification")
                cursor.execute(
                    "UPDATE charging_station SET verified = %s, status = %s, expected_back_at = NULL "
                    "WHERE station_id = %s RETURNING status",
                    (body.verified, "ACTIVE" if body.verified else "PENDING", station_id),
                )
                row = cursor.fetchone()
                cluster_id = int(station["cluster_id"])
                status = row["status"]
                if body.verified:
                    dry_run_cluster_snapshot(cursor, cluster_id, station_id, "duyệt trạm")
                else:
                    affected = fail_requests_at_station(
                        cursor, station_id, station["name"], "bị quản trị viên hủy duyệt",
                    )
                    stopped = sessions.stop_sessions_at_station(cursor, station_id)
                new_state = {"status": status, "verified": body.verified}
                if not body.verified:
                    new_state["affected_request_ids"] = affected
                    new_state["stopped_request_ids"] = stopped
                audit.record(
                    cursor, admin, "STATION_VERIFIED" if body.verified else "STATION_UNVERIFIED",
                    "charging_station", station_id,
                    old={"status": station.get("status"), "verified": station.get("verified")}, new=new_state,
                )
                job_id = enqueue_optimization(
                    cursor, cluster_id, "STATION_VERIFIED" if body.verified else "STATION_UNVERIFIED",
                )
    except HTTPException:
        raise
    except Exception as exc:
        raise HTTPException(status_code=503, detail="Could not update station verification") from exc
    finally:
        connection.close()
    return {
        "station_id": station_id,
        "verified": body.verified,
        "status": status,
        "affected_request_ids": affected,
        "stopped_request_ids": stopped,
        **queued_fields(job_id),
    }


@router.patch("/stations/{station_id}")
def edit_any_station(
    station_id: int,
    body: StationEdit,
    admin: AuthUser = Depends(require_roles("ADMIN")),
):
    """ADMIN sửa thông tin trạm bất kỳ (ví dụ chỉnh trần công suất khi kiểm duyệt)."""
    try:
        with transaction() as connection, dict_cursor(connection) as cursor:
            station, job_id = edit_station(cursor, admin, station_id, body)
    except HTTPException:
        raise
    except Exception as exc:
        raise HTTPException(status_code=503, detail="Could not update station") from exc
    if job_id is None:
        return {**station, "optimization_status": None, "job_id": None, "reoptimize": None}
    return {**station, **queued_fields(job_id)}


class StationModeration(BaseModel):
    reason: str = Field(min_length=3, max_length=500)

    @field_validator("reason")
    @classmethod
    def _nonblank(cls, value: str) -> str:
        value = value.strip()
        if len(value) < 3:
            raise ValueError("reason phải có ít nhất 3 ký tự")
        return value


def _lock_station_row(cursor, station_id: int):
    cursor.execute(
        """
        SELECT station_id, cluster_id, owner_id, name, status, verified
        FROM charging_station WHERE station_id = %s FOR UPDATE
        """,
        (station_id,),
    )
    station = cursor.fetchone()
    if station is None:
        raise _error(404, "STATION_NOT_FOUND", "Không tìm thấy trạm sạc.", {"station_id": station_id})
    return station


@router.patch("/stations/{station_id}/reject")
def reject_station(
    station_id: int,
    body: StationModeration,
    admin: AuthUser = Depends(require_roles("ADMIN")),
):
    """Từ chối trạm đang chờ duyệt (PENDING → REJECTED) và báo HOST lý do. HOST sửa trạm
    (``PATCH /host/stations/{id}``) thì trạm quay lại PENDING để duyệt lại."""
    try:
        with transaction() as connection, dict_cursor(connection) as cursor:
            station = _lock_station_row(cursor, station_id)
            if station["status"] != "PENDING":
                raise _error(
                    409, "STATION_NOT_PENDING",
                    "Chỉ từ chối được trạm đang chờ duyệt; trạm đã hoạt động thì dùng khóa trạm.",
                    {"station_id": station_id, "status": station["status"]},
                )
            cursor.execute(
                "UPDATE charging_station SET status = 'REJECTED', verified = FALSE WHERE station_id = %s",
                (station_id,),
            )
            notify_station_owner(
                cursor, station["owner_id"], "STATION_REJECTED", "Trạm sạc chưa được duyệt",
                f"Trạm {station['name']} bị từ chối: {body.reason}. "
                "Hãy sửa thông tin trạm rồi gửi lại để quản trị viên duyệt.",
            )
            audit.record(
                cursor, admin, "STATION_REJECTED", "charging_station", station_id,
                old={"status": station["status"]}, new={"status": "REJECTED", "reason": body.reason},
            )
    except HTTPException:
        raise
    except Exception as exc:
        raise HTTPException(status_code=503, detail="Could not reject station") from exc
    return {"station_id": station_id, "status": "REJECTED", "verified": False, "reason": body.reason}


@router.patch("/stations/{station_id}/lock")
def lock_station(
    station_id: int,
    body: StationModeration,
    admin: AuthUser = Depends(require_roles("ADMIN")),
):
    """Khóa trạm (mọi trạng thái → LOCKED): rút khỏi lập lịch, request đã đặt FAILED kèm
    thông báo, báo HOST lý do. Mở khóa = ``PATCH /admin/stations/{id}/verify`` ``verified=true``."""
    affected: list[int] = []
    job_id = None
    try:
        with transaction() as connection, dict_cursor(connection) as cursor:
            station = _lock_station_row(cursor, station_id)
            if station["status"] == "LOCKED":
                raise _error(409, "STATION_ALREADY_LOCKED", "Trạm đã bị khóa.", {"station_id": station_id})
            cursor.execute(
                """
                UPDATE charging_station SET status = 'LOCKED', verified = FALSE, expected_back_at = NULL
                WHERE station_id = %s
                """,
                (station_id,),
            )
            affected = fail_requests_at_station(cursor, station_id, station["name"], "bị quản trị viên khóa")
            notify_station_owner(
                cursor, station["owner_id"], "STATION_LOCKED", "Trạm sạc bị khóa",
                f"Trạm {station['name']} bị quản trị viên khóa: {body.reason}. "
                "Trạm ngừng nhận đặt lịch cho tới khi được duyệt lại.",
            )
            audit.record(
                cursor, admin, "STATION_LOCKED", "charging_station", station_id,
                old={"status": station["status"], "verified": station["verified"]},
                new={"status": "LOCKED", "verified": False, "reason": body.reason,
                     "affected_request_ids": affected},
            )
            if station["status"] == "ACTIVE":
                job_id = enqueue_optimization(cursor, int(station["cluster_id"]), "STATION_LOCKED")
    except HTTPException:
        raise
    except Exception as exc:
        raise HTTPException(status_code=503, detail="Could not lock station") from exc
    result = {
        "station_id": station_id, "status": "LOCKED", "verified": False, "reason": body.reason,
        "affected_request_ids": affected,
    }
    if job_id is None:
        return {**result, "optimization_status": None, "job_id": None, "reoptimize": None}
    return {**result, **queued_fields(job_id)}


# --- Ticket 17: tạo cụm, nhật ký thao tác ----------------------------------------------------


def _error(status_code: int, code: str, message: str, details: dict | None = None,
           suggestions: list | None = None) -> HTTPException:
    return HTTPException(
        status_code=status_code,
        detail={"code": code, "message": message, "details": details or {}, "suggestions": suggestions or []},
    )


def _valid_timezone(value: str) -> str:
    try:
        ZoneInfo(value)
    except (ZoneInfoNotFoundError, ValueError) as exc:
        raise ValueError("timezone phải là tên múi giờ IANA, ví dụ Asia/Ho_Chi_Minh") from exc
    return value


class ClusterCreate(BaseModel):
    name: str = Field(min_length=1, max_length=100)
    province: str = Field(min_length=1, max_length=50)
    grid_limit_kw: float = Field(gt=0, le=1_000_000)
    timezone: str = Field(default="Asia/Ho_Chi_Minh", max_length=50)
    status: Literal["ACTIVE", "INACTIVE"] = "ACTIVE"
    h3_index: str | None = Field(default=None, max_length=20)
    centroid_lat: float | None = Field(default=None, ge=-90, le=90)
    centroid_lng: float | None = Field(default=None, ge=-180, le=180)

    @field_validator("name", "province")
    @classmethod
    def _nonblank(cls, value: str) -> str:
        value = value.strip()
        if not value:
            raise ValueError("value must not be blank")
        return value

    @field_validator("timezone")
    @classmethod
    def _timezone(cls, value: str) -> str:
        return _valid_timezone(value)

    @model_validator(mode="after")
    def _centroid_pair(self):
        if (self.centroid_lat is None) != (self.centroid_lng is None):
            raise ValueError("centroid_lat and centroid_lng must be supplied together")
        return self


CLUSTER_COLUMNS = (
    "cluster_id", "name", "province", "timezone", "status", "h3_index",
    "centroid_lat", "centroid_lng", "grid_limit_kw",
)


def _cluster_json(row) -> dict:
    result = {column: row[column] for column in CLUSTER_COLUMNS}
    result["cluster_id"] = int(result["cluster_id"])
    for column in ("centroid_lat", "centroid_lng", "grid_limit_kw"):
        if result[column] is not None:
            result[column] = float(result[column])
    return result


def _cluster_name_taken(cursor, name: str, except_id: int | None = None) -> bool:
    cursor.execute(
        "SELECT 1 FROM grid_cluster WHERE lower(name) = lower(%s) AND cluster_id IS DISTINCT FROM %s",
        (name, except_id),
    )
    return cursor.fetchone() is not None


def _cluster_name_conflict(name: str) -> HTTPException:
    return _error(409, "CLUSTER_NAME_TAKEN", f"Đã có cụm tên \"{name}\".", {"name": name},
                  ["Đặt tên khác cho cụm"])


@router.post("/clusters", status_code=201)
def create_cluster(body: ClusterCreate, admin: AuthUser = Depends(require_roles("ADMIN"))):
    """Tạo cụm điều phối; ID lấy từ sequence (không đụng ID seed). Cụm mới chưa có biểu giá:
    đặt bằng ``PUT /admin/clusters/{id}/tariffs`` trước khi duyệt trạm trong cụm."""
    try:
        with transaction() as connection, dict_cursor(connection) as cursor:
            if _cluster_name_taken(cursor, body.name):
                raise _cluster_name_conflict(body.name)
            cursor.execute(
                f"""
                INSERT INTO grid_cluster (name, province, timezone, status, h3_index,
                                          centroid_lat, centroid_lng, grid_limit_kw)
                VALUES (%s, %s, %s, %s, %s, %s, %s, %s)
                RETURNING {", ".join(CLUSTER_COLUMNS)}
                """,
                (body.name, body.province, body.timezone, body.status, body.h3_index,
                 body.centroid_lat, body.centroid_lng, body.grid_limit_kw),
            )
            created = _cluster_json(cursor.fetchone())
            audit.record(cursor, admin, "CLUSTER_CREATED", "grid_cluster", created["cluster_id"], new=created)
    except HTTPException:
        raise
    except Exception as exc:
        raise HTTPException(status_code=503, detail="Could not create grid cluster") from exc
    return {**created, "tariff_configured": False}


def _local_iso(value: datetime | None) -> str | None:
    return value.astimezone(VN_TZ).isoformat() if value is not None else None


@router.get("/audit-logs")
def get_audit_logs(
    actor_user_id: int | None = Query(default=None, gt=0),
    actor_role: Literal["ADMIN", "HOST"] | None = None,
    action: str | None = Query(default=None, max_length=50),
    entity_type: str | None = Query(default=None, max_length=50),
    entity_id: int | None = Query(default=None, gt=0),
    since: AwareDatetime | None = None,
    until: AwareDatetime | None = None,
    limit: int = Query(default=50, ge=1, le=200),
    offset: int = Query(default=0, ge=0, le=1_000_000),
    _admin: AuthUser = Depends(require_roles("ADMIN")),
):
    """Nhật ký thao tác, mới nhất trước; lọc theo người làm, hành động, đối tượng, thời gian."""
    where = """
        (%(actor_user_id)s::bigint IS NULL OR a.actor_user_id = %(actor_user_id)s)
        AND (%(actor_role)s::text IS NULL OR a.actor_role = %(actor_role)s)
        AND (%(action)s::text IS NULL OR a.action = %(action)s)
        AND (%(entity_type)s::text IS NULL OR a.entity_type = %(entity_type)s)
        AND (%(entity_id)s::bigint IS NULL OR a.entity_id = %(entity_id)s)
        AND (%(since)s::timestamptz IS NULL OR a.created_at >= %(since)s)
        AND (%(until)s::timestamptz IS NULL OR a.created_at < %(until)s)
    """
    params = {
        "actor_user_id": actor_user_id, "actor_role": actor_role, "action": action,
        "entity_type": entity_type, "entity_id": entity_id, "since": since, "until": until,
        "limit": limit, "offset": offset,
    }
    try:
        with transaction() as connection, dict_cursor(connection) as cursor:
            cursor.execute(f"SELECT count(*) AS total FROM audit_log a WHERE {where}", params)
            total = int(cursor.fetchone()["total"])
            cursor.execute(
                f"""
                SELECT a.audit_id, a.created_at, a.actor_user_id, a.actor_role, a.actor_email,
                       u.full_name AS actor_name, a.action, a.entity_type, a.entity_id,
                       a.old_value, a.new_value
                FROM audit_log a
                LEFT JOIN app_user u ON u.user_id = a.actor_user_id
                WHERE {where}
                ORDER BY a.created_at DESC, a.audit_id DESC
                LIMIT %(limit)s OFFSET %(offset)s
                """,
                params,
            )
            rows = cursor.fetchall()
    except Exception as exc:
        raise HTTPException(status_code=503, detail="Could not load audit log") from exc
    data = [
        {
            **row,
            "audit_id": int(row["audit_id"]),
            "actor_user_id": int(row["actor_user_id"]),
            "entity_id": int(row["entity_id"]) if row["entity_id"] is not None else None,
            "created_at": _local_iso(row["created_at"]),
        }
        for row in rows
    ]
    return {"count": len(data), "total": total, "limit": limit, "offset": offset, "data": data}


def _tariffs_in_force(cursor, cluster_id: int, day: date) -> list[dict]:
    """Bộ khung giá của cụm đang hiệu lực vào ``day`` (để ghi "cũ" vào audit_log)."""
    cursor.execute(
        """
        SELECT day_type, band, left(start_time::text, 5) AS start_time,
               left(end_time::text, 5) AS end_time, price_vnd_kwh
        FROM tariff_window
        WHERE cluster_id = %s AND %s::date BETWEEN valid_from AND valid_to
        ORDER BY day_type, start_time
        """,
        (cluster_id, day),
    )
    return [{**row, "price_vnd_kwh": float(row["price_vnd_kwh"])} for row in cursor.fetchall()]


@router.put("/clusters/{cluster_id}/tariffs")
def replace_cluster_tariffs(
    cluster_id: int,
    body: TariffSet,
    admin: AuthUser = Depends(require_roles("ADMIN")),
):
    """Thay biểu giá của cụm từ ``valid_from`` (mặc định hôm nay) mà không xóa lịch sử.

    Dòng đã có hiệu lực trước ``valid_from`` được đóng ``valid_to = valid_from − 1`` (giữ
    lịch sử). Dòng có ``valid_from`` từ ngày đó trở đi (sửa lần hai trong ngày, bộ tương lai
    chưa từng áp dụng) bị xóa và thay bằng bộ mới.
    """
    today = datetime.now(VN_TZ).date()
    valid_from = body.valid_from or today
    errors = tariff_book.validate([item.model_dump() for item in body.tariffs])
    if valid_from < today:
        errors.append("Ngày hiệu lực không được ở quá khứ")
    if errors:
        raise _tariff_invalid(errors)
    try:
        connection = connect()
    except Exception as exc:
        raise HTTPException(status_code=503, detail="Admin database is unavailable") from exc
    try:
        with connection:
            with dict_cursor(connection) as cursor:
                cursor.execute("SELECT cluster_id FROM grid_cluster WHERE cluster_id = %s FOR UPDATE", (cluster_id,))
                if cursor.fetchone() is None:
                    raise HTTPException(status_code=404, detail="Grid cluster not found")
                previous = _tariffs_in_force(cursor, cluster_id, valid_from)
                # Bộ có valid_from >= ngày hiệu lực mới (sửa lần hai cùng ngày, hoặc bộ
                # tương lai) bị thay hẳn: đóng nó sẽ để lại hàng valid_to < valid_from.
                cursor.execute(
                    "DELETE FROM tariff_window WHERE cluster_id = %s AND valid_from >= %s::date",
                    (cluster_id, valid_from),
                )
                replaced = cursor.rowcount
                cursor.execute(
                    """
                    UPDATE tariff_window SET valid_to = %s::date - 1
                    WHERE cluster_id = %s AND valid_to >= %s::date
                    """,
                    (valid_from, cluster_id, valid_from),
                )
                closed = cursor.rowcount
                for tariff in body.tariffs:
                    cursor.execute(
                        """
                        INSERT INTO tariff_window (
                            cluster_id, day_type, band, source_ref, start_time, end_time,
                            price_vnd_kwh, valid_from, valid_to
                        ) VALUES (%s, %s, %s, 'ADMIN_CONFIGURED', %s, %s, %s, %s, DATE '2099-12-31')
                        """,
                        (cluster_id, tariff.day_type, tariff.band, tariff.start_time, tariff.end_time,
                         tariff.price_vnd_kwh, valid_from),
                    )
                audit.record(
                    cursor, admin, "TARIFFS_REPLACED", "grid_cluster", cluster_id,
                    old={"tariffs": previous},
                    new={"valid_from": valid_from, "tariffs": [item.model_dump() for item in body.tariffs]},
                )
                job_id = enqueue_optimization(cursor, cluster_id, "TARIFF_CHANGED")
    except HTTPException:
        raise
    except Exception as exc:
        raise HTTPException(status_code=503, detail="Could not replace cluster tariffs") from exc
    finally:
        connection.close()
    return {
        "cluster_id": cluster_id,
        "count": len(body.tariffs),
        "valid_from": valid_from.isoformat(),
        "closed_rows": closed,
        "replaced_rows": replaced,
        **queued_fields(job_id),
    }


@router.get("/benchmark")
def get_benchmark(_admin: AuthUser = Depends(require_roles("ADMIN"))):
    report_path = Path(os.getenv("BENCHMARK_REPORT_PATH") or DEFAULT_BENCHMARK_REPORT_PATH)
    if report_path.is_file():
        try:
            payload = json.loads(report_path.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError) as exc:
            raise HTTPException(status_code=503, detail="benchmark_real.json could not be read") from exc
        return {"source": "benchmark_real.json", "data": payload}

    try:
        connection = connect()
    except Exception as exc:
        raise HTTPException(status_code=503, detail="Admin database is unavailable") from exc
    try:
        with dict_cursor(connection) as cursor:
            cursor.execute(
                """
                SELECT benchmark_id, scenario_id, run_id, algorithm, repeat_no,
                       metrics_json, measured_at
                FROM benchmark_result
                ORDER BY measured_at DESC, benchmark_id DESC
                LIMIT 1000
                """
            )
            rows = cursor.fetchall()
    except Exception as exc:
        raise HTTPException(status_code=503, detail="Could not load benchmark results") from exc
    finally:
        connection.close()
    return {"source": "benchmark_result", "count": len(rows), "results": rows}


@router.post("/benchmark/run")
def run_benchmark(
    body: AdminBenchmarkRequest,
    _admin: AuthUser = Depends(require_roles("ADMIN")),
):
    if body.snapshot is None and body.scenario_id == "inline":
        raise HTTPException(status_code=422, detail="Provide a benchmark snapshot or an existing scenario_id")
    ai_url = os.getenv("AI_URL", "").strip().rstrip("/")
    if not ai_url:
        raise HTTPException(status_code=503, detail="AI_URL is not configured")
    try:
        response = httpx.post(f"{ai_url}/ai/benchmark", json=body.model_dump(mode="json"), timeout=120.0)
    except httpx.TimeoutException as exc:
        raise HTTPException(status_code=503, detail="AI Engine benchmark timed out") from exc
    except httpx.RequestError as exc:
        raise HTTPException(status_code=503, detail="AI Engine is unavailable") from exc
    if response.status_code >= 400:
        raise HTTPException(status_code=502, detail=f"AI Engine benchmark returned HTTP {response.status_code}")
    try:
        result = BenchmarkResponse.model_validate(response.json())
    except Exception as exc:
        raise HTTPException(status_code=502, detail="AI Engine returned an invalid benchmark response") from exc
    return result


@router.post("/forecast", response_model=ForecastResponse)
def run_forecast(
    body: AdminForecastRun,
    _admin: AuthUser = Depends(require_roles("ADMIN")),
):
    ai_url = os.getenv("AI_URL", "").strip().rstrip("/")
    if not ai_url:
        raise HTTPException(status_code=503, detail="AI_URL is not configured")
    history = _admin_rows("""
        SELECT date_trunc('hour', s.start_time) AS hour_start, count(*) AS arrivals
        FROM charging_session s JOIN charging_request r ON r.request_id = s.request_id
        WHERE r.cluster_id = %s AND s.is_simulated IS FALSE AND s.start_time <= CURRENT_TIMESTAMP
        GROUP BY 1
        ORDER BY 1 DESC
        LIMIT 672
    """, (body.cluster_id,))
    if not history:
        raise HTTPException(status_code=409, detail="Cụm chưa có lịch sử check-in để dự báo.")
    vietnam = timezone(timedelta(hours=7))
    request = ForecastRequest(
        cluster_id=str(body.cluster_id),
        history=[
            {"hour_start": row["hour_start"].astimezone(vietnam), "arrivals": row["arrivals"]}
            for row in reversed(history)
        ],
        horizon_hours=body.horizon_hours,
        model=body.model,
    )
    try:
        response = httpx.post(
            f"{ai_url}/ai/forecast", json=request.model_dump(mode="json"),
            timeout=AI_TIMEOUT_SECONDS,
        )
    except httpx.TimeoutException as exc:
        raise HTTPException(status_code=503, detail="AI Engine forecast timed out") from exc
    except httpx.RequestError as exc:
        raise HTTPException(status_code=503, detail="AI Engine is unavailable") from exc
    if response.status_code >= 500 or response.status_code == 429:
        raise HTTPException(status_code=503, detail=f"AI Engine returned HTTP {response.status_code}")
    if response.status_code >= 400:
        raise HTTPException(status_code=502, detail=f"AI Engine forecast returned HTTP {response.status_code}")
    try:
        return ForecastResponse.model_validate(response.json())
    except ValueError as exc:
        raise HTTPException(status_code=502, detail="AI Engine returned an invalid forecast response") from exc


@router.get("/forecast")
def get_forecast(
    cluster_id: int | None = None,
    limit: int = 168,
    _admin: AuthUser = Depends(require_roles("ADMIN")),
):
    if not 1 <= limit <= 1000:
        raise HTTPException(status_code=422, detail="limit must be between 1 and 1000")
    try:
        connection = connect()
    except Exception as exc:
        raise HTTPException(status_code=503, detail="Admin database is unavailable") from exc
    try:
        with dict_cursor(connection) as cursor:
            cursor.execute(
                """
                SELECT df.forecast_id, df.cluster_id, df.generated_at, df.hour_start,
                       df.pred_arrivals, fm.model_id, fm.name AS model_name,
                       fm.version AS model_version, fm.algorithm, fm.metrics_json
                FROM demand_forecast df
                LEFT JOIN forecast_model fm ON fm.model_id = df.model_id
                WHERE (%s IS NULL OR df.cluster_id = %s)
                ORDER BY df.hour_start DESC, df.forecast_id DESC
                LIMIT %s
                """,
                (cluster_id, cluster_id, limit),
            )
            rows = cursor.fetchall()
    except Exception as exc:
        raise HTTPException(status_code=503, detail="Could not load forecast data") from exc
    finally:
        connection.close()
    return {"count": len(rows), "forecasts": rows}
