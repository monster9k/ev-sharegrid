"""Tối ưu lại một cụm mà không giữ khóa trong lúc AI giải (ticket 08, EV-T07b, NEW-N09).

Interface: ``reoptimize_cluster(cluster_id, trigger_type=...) -> ReoptimizeOutcome``.
Không bao giờ ném lỗi của AI/DB ra ngoài. Từ ticket 10 route không gọi trực tiếp: route xếp
job (``backend.jobs.enqueue_optimization``), worker (``backend.worker``) gọi hàm này với lease.

Một lượt (mỗi lần thử) gồm ba bước, khóa ``pg_advisory_xact_lock(cluster_id)`` chỉ được
giữ trong hai transaction ngắn:

1. Khóa cụm → cấp ``input_version`` mới (``MAX(target_version) + 1``) cho job → dựng snapshot
   → commit (nhả khóa).
2. Gọi AI (không giữ kết nối/khóa).
3. Khóa cụm → nếu có job mới hơn đã COMPLETED hoặc còn RUNNING trong lease thì kết quả này
   cũ: job SUPERSEDED, không ghi gì (lượt mới hơn chứa dữ liệu mới hơn). Nếu job mới hơn
   đều FAILED/hết lease thì dữ liệu mới chưa ai xếp: thử lại từ bước 1 (tối đa
   ``max_attempts`` lần). Không có job mới hơn → ghi version (``save_schedule_version``).
   Input của cụm đổi sau khi chụp snapshot (``grid_cluster.input_seq`` khác, kiểm cả trước
   và sau khi ghi trong savepoint) → kết quả cũ: hoàn tác phần ghi, job SUPERSEDED; job QUEUED
   do route xếp cùng thay đổi đó sẽ giải lại trên dữ liệu mới (Dac_ta_he_thong.md §8).

Worker hàng đợi (ticket 10) truyền ``lease`` (job đã claim): không tạo job mới, mỗi bước
dưới khóa kiểm fencing (job còn RUNNING, đúng ``worker_id`` + ``lease_token``); mất lease →
FAILED ``LEASE_LOST``, không ghi gì và không đụng trạng thái job (worker khác đang giữ).
Ở chế độ này, đánh dấu job FAILED là việc của worker (``backend.jobs.fail_job``).
"""

from __future__ import annotations

import logging
from collections.abc import Callable, Iterable, Mapping
from dataclasses import dataclass
from datetime import datetime, timedelta
from decimal import Decimal
from typing import Any

from pydantic import ValidationError

from ai_engine.schemas import OptimizeResponse
from backend import ai_contract, idle_policy, quote_token
from backend.ai_contract import AIUpstreamError
from backend.db import dict_cursor, retry_lock_conflicts, transaction
from backend.jobs import JobLease, holds_lease, input_seq
from backend.clock import SLOT, SLOT_HOURS, VN_TZ, vn_iso
from backend.money import dec as money_dec, money


logger = logging.getLogger(__name__)

MAX_ATTEMPTS = 3
# Lease của job đồng bộ: hết hạn thì lượt cũ hơn không còn coi job này là "đang chạy".
LEASE_SECONDS = int(ai_contract.AI_TIMEOUT_SECONDS) + 30
WORKER_ID = "api-sync"

Solver = Callable[[Mapping[str, Any]], OptimizeResponse]


@dataclass(frozen=True)
class ReoptimizeOutcome:
    """Kết quả một lần tối ưu lại cụm.

    status: COMPLETED (đã ghi version ``input_version``), SUPERSEDED (kết quả cũ, lượt mới hơn
    lo phần ghi), FAILED (không ghi gì; ``code``/``reason`` nói vì sao).
    """

    status: str
    cluster_id: int
    trigger_type: str
    code: str | None = None
    reason: str | None = None
    job_id: int | None = None
    input_version: int | None = None
    run_id: int | None = None
    attempts: int = 0
    result: OptimizeResponse | None = None
    error: AIUpstreamError | None = None

    @property
    def solver_status(self) -> str | None:
        """OPTIMAL/FEASIBLE/... của lời giải AI (kể cả khi bị lượt mới hơn thay)."""
        return self.result.status.value if self.result is not None else None

    def to_api(self) -> dict[str, Any]:
        return {
            "status": self.status,
            "code": self.code,
            "reason": self.reason,
            "solver_status": self.solver_status if self.status == "COMPLETED" else None,
            "version": self.input_version if self.status == "COMPLETED" else None,
            "job_id": self.job_id,
        }


class _SnapshotFailed(Exception):
    """Snapshot lỗi sau khi job đã được ghi; lỗi gốc ở ``__cause__``."""

    def __init__(self, job: tuple[int, int], version: int) -> None:
        super().__init__("snapshot failed")
        self.job, self.version = job, version


class _LeaseLost(Exception):
    """Job đã được worker khác nhận lại (lease hết hạn) hoặc không còn RUNNING."""


class _Abort(Exception):
    def __init__(self, code: str, reason: str, error: AIUpstreamError) -> None:
        super().__init__(reason)
        self.code, self.reason, self.error = code, reason, error


def _default_solver(snapshot: Mapping[str, Any]) -> OptimizeResponse:
    # Tra thuộc tính lúc gọi để test thay AI giả bằng monkeypatch ai_contract._call_ai.
    return ai_contract._call_ai(snapshot)


def _lock(cursor: Any, cluster_id: int) -> None:
    # Câu lệnh đầu tiên của transaction, trước khi đọc/cấp target_version.
    cursor.execute("SELECT pg_advisory_xact_lock(%s)", (cluster_id,))


def _next_version(cursor: Any, cluster_id: int) -> int:
    cursor.execute(
        "SELECT COALESCE(MAX(target_version), 0) + 1 FROM optimization_job WHERE cluster_id = %s",
        (cluster_id,),
    )
    return int(cursor.fetchone()[0])


def _open_job(cursor: Any, cluster_id: int, trigger_type: str, version: int) -> tuple[int, int]:
    cursor.execute(
        """
        INSERT INTO optimization_job (
            cluster_id, target_version, status, events_count, attempt_count,
            started_at, lease_expires_at, worker_id
        ) VALUES (%s, %s, 'RUNNING', 1, 1, CURRENT_TIMESTAMP,
                  CURRENT_TIMESTAMP + make_interval(secs => %s), %s)
        RETURNING job_id
        """,
        (cluster_id, version, LEASE_SECONDS, WORKER_ID),
    )
    job_id = int(cursor.fetchone()[0])
    cursor.execute(
        """
        INSERT INTO outbox_event (
            cluster_id, aggregate_type, aggregate_id, event_type, payload_json, dedupe_key
        ) VALUES (%s, 'OPTIMIZATION_JOB', %s, 'OPTIMIZATION_REQUESTED', %s::jsonb, %s)
        RETURNING event_id
        """,
        (
            cluster_id,
            job_id,
            ai_contract._json({
                "job_id": job_id, "cluster_id": cluster_id,
                "input_version": version, "trigger_type": trigger_type,
            }),
            f"optimization:{cluster_id}:{version}",
        ),
    )
    return job_id, int(cursor.fetchone()[0])


def _begin_attempt(
    cluster_id: int,
    trigger_type: str,
    job: tuple[int, int | None] | None,
    snapshot_time: datetime | None,
    lease: JobLease | None = None,
) -> tuple[tuple[int, int | None], int, dict[str, Any], int]:
    """Bước 1: dưới khóa cụm cấp version, dựng snapshot; commit nhả khóa.

    Trả thêm ``input_seq`` đọc **trước** khi dựng snapshot (thay đổi commit sau đó đều làm
    nó tăng). Snapshot lỗi vẫn commit job (để ``_mark_failed`` đánh dấu đúng job) rồi ném lại lỗi.
    """
    failure: Exception | None = None
    snapshot: dict[str, Any] = {}
    with transaction() as connection, connection.cursor() as cursor:
        _lock(cursor, cluster_id)
        if lease is not None and not holds_lease(cursor, lease):
            raise _LeaseLost()
        version = _next_version(cursor, cluster_id)
        if job is None:
            job = _open_job(cursor, cluster_id, trigger_type, version)
        else:
            cursor.execute(
                """
                UPDATE optimization_job
                SET target_version = %s, attempt_count = attempt_count + 1,
                    lease_expires_at = CURRENT_TIMESTAMP + make_interval(secs => %s)
                WHERE job_id = %s
                """,
                (version, LEASE_SECONDS, job[0]),
            )
        seq = input_seq(cursor, cluster_id)
        cursor.execute("SAVEPOINT reoptimize_snapshot")
        try:
            snapshot = ai_contract.build_cluster_snapshot(
                cursor, cluster_id, version, snapshot_time=snapshot_time or datetime.now(VN_TZ),
            )
        except Exception as exc:  # noqa: BLE001 - ném lại sau khi commit job
            cursor.execute("ROLLBACK TO SAVEPOINT reoptimize_snapshot")
            failure = exc
    if failure is not None:
        raise _SnapshotFailed(job, version) from failure
    return job, version, snapshot, seq


def _newer_jobs(cursor: Any, cluster_id: int, job_id: int, version: int) -> list[tuple[str, bool]]:
    cursor.execute(
        """
        SELECT status, COALESCE(lease_expires_at > CURRENT_TIMESTAMP, FALSE)
        FROM optimization_job
        WHERE cluster_id = %s AND job_id <> %s AND target_version > %s AND status <> 'QUEUED'
        """,
        (cluster_id, job_id, version),
    )
    return [(str(row[0]), bool(row[1])) for row in cursor.fetchall()]


def _finish_job(cursor: Any, job: tuple[int, int | None], status: str, event_status: str) -> None:
    cursor.execute(
        """
        UPDATE optimization_job
        SET status = %s, finished_at = CURRENT_TIMESTAMP, lease_expires_at = NULL
        WHERE job_id = %s
        """,
        (status, job[0]),
    )
    if job[1] is None:  # job của hàng đợi: event do route ghi, công bố qua trigger_event_ids
        return
    cursor.execute(
        """
        UPDATE outbox_event
        SET status = %s,
            published_at = CASE WHEN %s = 'PUBLISHED' THEN CURRENT_TIMESTAMP ELSE published_at END,
            attempts = attempts + 1
        WHERE event_id = %s
        """,
        (event_status, event_status, job[1]),
    )


def _publish_trigger(cursor: Any, trigger_event_ids: Iterable[int]) -> None:
    event_ids = [int(item) for item in trigger_event_ids]
    if event_ids:
        cursor.execute(
            """
            UPDATE outbox_event
            SET status = 'PUBLISHED', published_at = CURRENT_TIMESTAMP, next_attempt_at = NULL
            WHERE event_id = ANY(%s)
            """,
            (event_ids,),
        )


def _commit_attempt(
    *,
    cluster_id: int,
    job: tuple[int, int | None],
    version: int,
    snapshot: Mapping[str, Any],
    result: OptimizeResponse,
    trigger_type: str,
    new_request_ids: Iterable[int],
    trigger_event_ids: tuple[int, ...],
    seq: int,
    lease: JobLease | None = None,
) -> tuple[str, int | None]:
    """Bước 3: ghi kết quả nếu còn mới nhất.

    Trả ("COMPLETED", run_id) / ("SUPERSEDED"|"STALE"|"LEASE_LOST", None).
    """
    with transaction() as connection, connection.cursor() as cursor:
        _lock(cursor, cluster_id)
        if lease is not None and not holds_lease(cursor, lease):
            return "LEASE_LOST", None

        def superseded() -> tuple[str, None]:
            _finish_job(cursor, job, "SUPERSEDED", "PUBLISHED")
            _publish_trigger(cursor, trigger_event_ids)
            return "SUPERSEDED", None

        newer = _newer_jobs(cursor, cluster_id, job[0], version)
        if any(status == "COMPLETED" or (status == "RUNNING" and alive) for status, alive in newer):
            return superseded()
        if newer:
            return "STALE", None
        if input_seq(cursor, cluster_id) != seq:
            return superseded()
        cursor.execute("SAVEPOINT reoptimize_commit")
        run_id = ai_contract.save_schedule_version(
            cursor,
            cluster_id=cluster_id,
            job_id=job[0],
            input_version=version,
            snapshot=snapshot,
            ai_response=result,
            # NEW-N09: cùng mốc đã căn 15' của snapshot, không phải giờ thật.
            snapshot_time=datetime.fromisoformat(str(snapshot["snapshot_time"])),
            trigger_type=trigger_type,
            new_request_ids=new_request_ids,
        )
        cursor.execute(
            "UPDATE optimization_run SET input_json = input_json || %s::jsonb WHERE run_id = %s",
            (ai_contract._json({"job_id": job[0], "input_version": version, "input_seq": seq}), run_id),
        )
        # Route đổi input (hủy request…) commit trong lúc lượt này chờ khóa hàng: kiểm lại.
        if input_seq(cursor, cluster_id) != seq:
            cursor.execute("ROLLBACK TO SAVEPOINT reoptimize_commit")
            return superseded()
        _finish_job(cursor, job, "COMPLETED", "PUBLISHED")
        _publish_trigger(cursor, trigger_event_ids)
        return "COMPLETED", run_id


def _mark_failed(job: tuple[int, int | None] | None) -> None:
    if job is None:
        return
    try:
        with transaction() as connection, connection.cursor() as cursor:
            _finish_job(cursor, job, "FAILED", "FAILED")
    except Exception:  # noqa: BLE001 - lỗi ghi trạng thái job không được làm hỏng phản hồi
        logger.exception("Không ghi được trạng thái FAILED cho optimization_job %s", job[0])


def _classify(exc: Exception, stage: str) -> _Abort:
    if isinstance(exc, AIUpstreamError):
        code = "AI_UNAVAILABLE" if stage == "solve" and exc.status_code == 503 else (
            "AI_REJECTED" if stage == "solve" else "AI_RESULT_INVALID"
        )
        return _Abort(code, f"Bộ lập lịch AI chưa trả được lịch dùng được: {exc.detail}.", exc)
    if isinstance(exc, (ValueError, ValidationError)):
        if stage == "snapshot":
            return _Abort(
                "SNAPSHOT_INVALID",
                f"Không dựng được dữ liệu cụm để tối ưu: {exc}",
                AIUpstreamError(502, f"Could not build or save the AI schedule: {exc}"),
            )
        return _Abort(
            "SAVE_FAILED",
            f"Không lưu được lịch AI trả về: {exc}",
            AIUpstreamError(502, f"Could not build or save the AI schedule: {exc}"),
        )
    return _Abort(
        "INTERNAL_ERROR",
        f"Tối ưu lại cụm gặp lỗi {type(exc).__name__}.",
        AIUpstreamError(503, f"Optimization failed: {type(exc).__name__}"),
    )


_LEASE_LOST = {
    "code": "LEASE_LOST",
    "reason": "Job đã hết lease và được worker khác nhận lại; kết quả lượt này không được ghi.",
    "error": AIUpstreamError(503, "Optimization job lease was lost"),
}


_PORT_INCIDENT_TRIGGERS = frozenset({"PORT_OCCUPIED", "PORT_FAULT", "PORT_STATUS_CHANGED", "STATION_FAULT"})


def _notify_locked_shortfall_options(
    cluster_id: int,
    snapshot: Mapping[str, Any],
    result: OptimizeResponse,
    trigger_type: str,
) -> None:
    station_has_blocked_port = {
        str(st["station_id"]): any(
            str(port.get("status")) in ("OCCUPIED", "OFFLINE", "MAINTENANCE")
            for port in st.get("ports", [])
        )
        for st in snapshot.get("stations", [])
    }
    snap_by_id = {str(item["request_id"]): item for item in snapshot.get("requests", [])}
    affected: list[tuple[int, Mapping[str, Any]]] = []
    for rr in result.request_results:
        rid_str = str(rr.request_id)
        item = snap_by_id.get(rid_str)
        if item is None or not item.get("window_locked"):
            continue
        if float(rr.shortfall_kwh) <= 0.001:
            continue
        st_id = str(item["station_id"])
        if trigger_type not in _PORT_INCIDENT_TRIGGERS and not station_has_blocked_port.get(st_id):
            continue
        affected.append((int(rid_str), item))
    if not affected:
        return

    for request_id, snap_item in affected:
        try:
            with transaction() as connection, dict_cursor(connection) as cursor:
                cursor.execute(
                    """
                    SELECT 1 FROM notification
                    WHERE request_id = %s AND type = 'PORT_OCCUPIED_OPTIONS'
                      AND created_at > CURRENT_TIMESTAMP - INTERVAL '10 minutes'
                    LIMIT 1
                    """,
                    (request_id,),
                )
                if cursor.fetchone() is not None:
                    continue
                cursor.execute(
                    """
                    SELECT cr.user_id, cr.vehicle_id, cr.station_id, cr.arrival_time, cr.departure_time,
                           cr.soc_now, cr.soc_target, cr.hourly_rounding, cr.energy_needed_kwh,
                           cr.battery_kwh_snapshot, cr.max_kw_snapshot, cr.eta,
                           st.name AS station_name, st.service_fee_vnd
                    FROM charging_request cr
                    LEFT JOIN charging_station st ON st.station_id = cr.station_id
                    WHERE cr.request_id = %s
                    """,
                    (request_id,),
                )
                req_row = cursor.fetchone()
                if req_row is None:
                    continue
            opt_req = {
                "station_id": int(req_row["station_id"]),
                "connector_type": snap_item["connector_type"],
                "arrival_time": snap_item["arrival_time"],
                "departure_time": snap_item["departure_time"],
                "energy_needed_kwh": float(snap_item["energy_needed_kwh"]),
                "vehicle_max_kw": float(snap_item["vehicle_max_kw"]),
                "battery_capacity_kwh": snap_item.get("battery_capacity_kwh"),
                "current_soc_pct": snap_item.get("current_soc_pct"),
                "eta": snap_item.get("eta"),
                "exclude_request_id": request_id,
            }
            options_resp = ai_contract.fetch_schedule_options(snapshot, opt_req)
            station_service_fee = money(req_row.get("service_fee_vnd") or 0)
            enriched = []
            ai_energy_dec: Decimal | None = None
            for opt in options_resp.options:
                port_id_int = int(opt.port_id) if opt.port_id is not None else None
                slots_out = []
                for s in opt.slots:
                    s_start = s.slot_start.astimezone(VN_TZ)
                    slots_out.append({
                        "slot_start": s_start.isoformat(),
                        "slot_end": (s_start + SLOT).isoformat(),
                        "port_id": port_id_int,
                        "port_code": opt.port_code,
                        "power_kw": float(s.power_kw),
                        "energy_kwh": round(float(money_dec(s.power_kw) * SLOT_HOURS), 4),
                        "tariff_tier": s.tariff_tier,
                        "unit_price_vnd": float(money(s.unit_price_vnd)),
                        "slot_cost_vnd": float(money(s.slot_cost_vnd)),
                    })
                breakdown, energy_cost_dec = idle_policy.build_price_breakdown(slots_out)
                svc_dec = station_service_fee if (opt.available and slots_out) else Decimal("0")
                total_dec = money(energy_cost_dec + svc_dec) if opt.available else Decimal("0")
                if opt.option_kind.value == "AI_RECOMMENDED" and opt.available:
                    ai_energy_dec = energy_cost_dec
                enriched.append({
                    "option_kind": opt.option_kind.value,
                    "charge_window_start": vn_iso(opt.charge_window_start),
                    "charge_window_end": vn_iso(opt.charge_window_end),
                    "port_id": port_id_int,
                    "port_code": opt.port_code,
                    "slots": slots_out,
                    "price_breakdown": breakdown,
                    "energy_kwh": round(float(opt.energy_kwh), 4),
                    "expected_soc": round(float(opt.expected_soc), 1),
                    "shortfall_kwh": round(float(opt.shortfall_kwh), 4),
                    "energy_cost_vnd": float(energy_cost_dec),
                    "service_fee_vnd": float(svc_dec),
                    "total_vnd": float(total_dec),
                    "idle_policy": idle_policy.policy_summary(total_dec),
                    "available": bool(opt.available),
                    "unavailable_reason": opt.unavailable_reason,
                    "explanation": opt.explanation,
                    "also_matches": [kind.value for kind in opt.also_matches],
                    "duplicate_of": opt.duplicate_of.value if opt.duplicate_of is not None else None,
                })
            avail_opts = [item for item in enriched if item["available"]][:3]
            now_vn = datetime.now(VN_TZ)
            expires_at = now_vn + timedelta(seconds=idle_policy.quote_ttl_seconds())
            signed_quote = quote_token.sign_quote(
                user_id=int(req_row["user_id"]),
                vehicle_id=int(req_row["vehicle_id"]),
                station_id=int(req_row["station_id"]),
                cluster_id=cluster_id,
                arrival_time=req_row["arrival_time"],
                departure_time=req_row["departure_time"],
                soc_now=req_row["soc_now"],
                soc_target=req_row["soc_target"],
                hourly_rounding=bool(req_row.get("hourly_rounding") or False),
                expires_at=expires_at,
                options=enriched,
                reference_cost_vnd=money(options_resp.reference_cost_vnd) if options_resp.reference_cost_vnd is not None else None,
                ai_recommended_cost_vnd=ai_energy_dec,
                exclude_request_id=request_id,
            )
            station_name = req_row.get("station_name") or f"trạm #{req_row['station_id']}"
            title = "Khẩn: cổng đang bị chiếm, hãy chọn phương án mới"
            body = (
                f"Cổng đã xếp tại {station_name} hiện không khả dụng và không còn cổng trống trong khung giờ đã xác nhận. "
                f"Hệ thống không tự dời giờ — vui lòng chọn một trong {len(avail_opts)} phương án mới."
                if avail_opts
                else f"Cổng đã xếp tại {station_name} hiện không khả dụng và không còn cổng trống trong khung giờ đã xác nhận. "
                "Hệ thống không tự dời giờ; bạn có thể đổi khung giờ hoặc hủy lịch."
            )
            payload = {
                "kind": "PORT_OCCUPIED_OPTIONS",
                "request_id": request_id,
                "quote_id": signed_quote,
                "expires_at": expires_at.isoformat(),
                "same_price_note": options_resp.same_price_note,
                "options": avail_opts,
            }
            with transaction() as connection, connection.cursor() as cursor:
                cursor.execute(
                    """
                    INSERT INTO notification (user_id, request_id, type, title, body, payload_json)
                    VALUES (%s, %s, 'PORT_OCCUPIED_OPTIONS', %s, %s, %s::jsonb)
                    """,
                    (int(req_row["user_id"]), request_id, title, body, ai_contract._json(payload)),
                )
        except Exception:
            logger.exception("Không gửi được phương án thay thế cho request %s", request_id)


def reoptimize_cluster(
    cluster_id: int,
    *,
    trigger_type: str = "NEW_BOOKING",
    new_request_ids: Iterable[int] = (),
    trigger_event_id: int | None = None,
    trigger_event_ids: Iterable[int] = (),
    snapshot_time: datetime | None = None,
    max_attempts: int = MAX_ATTEMPTS,
    solve: Solver | None = None,
    lease: JobLease | None = None,
) -> ReoptimizeOutcome:
    """Tối ưu lại cụm theo ba bước ở docstring module; không ném lỗi AI/DB.

    ``trigger_event_ids``: outbox event được PUBLISHED cùng transaction ghi lịch.
    ``lease``: job đã claim của worker (xem docstring module).
    """
    cluster_id = int(cluster_id)
    new_request_ids = tuple(int(item) for item in new_request_ids)
    event_ids = tuple(int(item) for item in trigger_event_ids) + (
        (int(trigger_event_id),) if trigger_event_id is not None else ()
    )
    solver = solve or _default_solver
    job: tuple[int, int | None] | None = (lease.job_id, None) if lease is not None else None
    version: int | None = None
    result: OptimizeResponse | None = None

    def outcome(status: str, attempts: int, **extra: Any) -> ReoptimizeOutcome:
        return ReoptimizeOutcome(
            status=status, cluster_id=cluster_id, trigger_type=trigger_type,
            job_id=job[0] if job else None, input_version=version, attempts=attempts,
            result=result, **extra,
        )

    attempt = 0
    while attempt < max(1, max_attempts):
        attempt += 1
        stage = "snapshot"
        try:
            job, version, snapshot, seq = _begin_attempt(cluster_id, trigger_type, job, snapshot_time, lease)
            stage = "solve"
            result = solver(snapshot)
            stage = "commit"
            verdict, run_id = retry_lock_conflicts(
                lambda: _commit_attempt(
                    cluster_id=cluster_id, job=job, version=version, snapshot=snapshot, result=result,
                    trigger_type=trigger_type, new_request_ids=new_request_ids,
                    trigger_event_ids=event_ids, seq=seq, lease=lease,
                ),
                label=f"Ghi lịch cụm {cluster_id}",
            )
        except _LeaseLost:
            return outcome("FAILED", attempt, **_LEASE_LOST)
        except Exception as exc:  # noqa: BLE001 - mọi lỗi thành outcome FAILED
            if isinstance(exc, _SnapshotFailed):
                job, version = exc.job, exc.version
                exc = exc.__cause__ or exc
            abort = _classify(exc, stage)
            if not isinstance(exc, (AIUpstreamError, ValueError, ValidationError)):
                logger.exception("Tối ưu lại cụm %s lỗi ở bước %s", cluster_id, stage)
            if lease is None:
                _mark_failed(job)
            return outcome("FAILED", attempt, code=abort.code, reason=abort.reason, error=abort.error)
        if verdict == "LEASE_LOST":
            return outcome("FAILED", attempt, **_LEASE_LOST)
        if verdict == "COMPLETED":
            _notify_locked_shortfall_options(cluster_id, snapshot, result, trigger_type)
            return outcome("COMPLETED", attempt, run_id=run_id)
        if verdict == "SUPERSEDED":
            return outcome(
                "SUPERSEDED", attempt, code="SUPERSEDED",
                reason="Một lượt tối ưu mới hơn của cụm đã/đang cập nhật lịch; kết quả cũ không được ghi.",
            )
    if lease is None:
        _mark_failed(job)
    return outcome(
        "FAILED", attempt, code="STALE_RETRIES_EXHAUSTED",
        reason=f"Dữ liệu cụm thay đổi liên tục, đã thử {attempt} lần mà kết quả vẫn cũ.",
        error=AIUpstreamError(503, "Cluster input kept changing during optimization"),
    )


__all__ = [
    "MAX_ATTEMPTS",
    "ReoptimizeOutcome",
    "reoptimize_cluster",
]
