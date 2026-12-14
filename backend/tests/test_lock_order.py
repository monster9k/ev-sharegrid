from __future__ import annotations

import logging
import threading
import time
from datetime import timedelta

import psycopg2
import psycopg2.errors

from backend import ai_contract
from backend.db import dict_cursor
from backend.jobs import enqueue_optimization
from backend.tests.test_reoptimize import (
    _clear_overrides,
    _client_as,
    _fresh_pool,
    active_slots,
    ai_answer,
    cluster,
    count_runs,
)


def lock_waiters(dsn: str) -> int:
    watcher = psycopg2.connect(dsn)
    watcher.autocommit = True
    try:
        with watcher.cursor() as cursor:
            cursor.execute(
                "SELECT COUNT(*) FROM pg_stat_activity "
                "WHERE datname = current_database() AND wait_event_type = 'Lock'"
            )
            return int(cursor.fetchone()[0])
    finally:
        watcher.close()


def request_status(db_conn, request_id: int) -> str:
    with db_conn.cursor() as cursor:
        cursor.execute("SELECT status FROM charging_request WHERE request_id = %s", (request_id,))
        status = cursor.fetchone()[0]
    db_conn.commit()
    return status


def cancel_events(db_conn, cluster_id: int) -> int:
    with db_conn.cursor() as cursor:
        cursor.execute(
            "SELECT COUNT(*) FROM outbox_event WHERE cluster_id = %s AND event_type = 'USER_CANCEL'", (cluster_id,),
        )
        count = cursor.fetchone()[0]
    db_conn.commit()
    return count


def test_cancel_during_schedule_commit_waits_instead_of_deadlocking(
    db_conn, cluster, monkeypatch, pg_database_url, caplog,
):
    from backend.reoptimize import reoptimize_cluster

    rid, pid, slot0 = cluster["request_id"], cluster["port_id"], cluster["slot0"]
    monkeypatch.setattr(
        ai_contract, "_call_ai", lambda snapshot: ai_answer(snapshot, [(rid, pid, slot0 + timedelta(hours=1), 7)]),
    )
    assert reoptimize_cluster(cluster["cluster_id"], trigger_type="NEW_BOOKING").status == "COMPLETED"
    assert active_slots(db_conn, rid)

    canceller = psycopg2.connect(pg_database_url)
    errors: list[Exception] = []
    finished = threading.Event()

    def finish_cancel():
        try:
            deadline = time.monotonic() + 10
            while lock_waiters(pg_database_url) == 0:
                if time.monotonic() > deadline:
                    raise AssertionError("lượt ghi lịch không chờ khóa request")
                time.sleep(0.05)
            with canceller.cursor() as cursor:
                cursor.execute(
                    "UPDATE schedule SET is_active = FALSE WHERE request_id = %s AND is_active = TRUE", (rid,),
                )
                enqueue_optimization(cursor, cluster["cluster_id"], "USER_CANCEL", request_ids=[rid])
            canceller.commit()
        except Exception as exc:
            canceller.rollback()
            errors.append(exc)
        finally:
            finished.set()

    def solve_while_the_user_cancels(snapshot):
        with canceller.cursor() as cursor:
            cursor.execute("SELECT status FROM charging_request WHERE request_id = %s FOR UPDATE", (rid,))
            cursor.execute("UPDATE charging_request SET status = 'CANCELLED' WHERE request_id = %s", (rid,))
        threading.Thread(target=finish_cancel, daemon=True).start()
        return ai_answer(snapshot, [(rid, pid, slot0 + timedelta(hours=2), 7)])

    monkeypatch.setattr(ai_contract, "_call_ai", solve_while_the_user_cancels)
    try:
        with caplog.at_level(logging.WARNING, logger="backend.db"):
            outcome = reoptimize_cluster(cluster["cluster_id"], trigger_type="PERIODIC")
        assert finished.wait(15)
    finally:
        canceller.close()

    assert errors == []
    assert "deadlock" not in caplog.text
    assert outcome.status == "SUPERSEDED", outcome
    assert request_status(db_conn, rid) == "CANCELLED"
    assert active_slots(db_conn, rid) == []


def test_cancel_retries_a_deadlock_and_cancels_exactly_once(
    db_conn, cluster, monkeypatch, _clear_overrides, caplog,
):
    from backend.routes import request_actions

    real_enqueue = request_actions.enqueue_optimization
    calls = []

    def deadlock_once(cursor, *args, **kwargs):
        calls.append(1)
        if len(calls) == 1:
            raise psycopg2.errors.DeadlockDetected("deadlock detected")
        return real_enqueue(cursor, *args, **kwargs)

    monkeypatch.setattr(request_actions, "enqueue_optimization", deadlock_once)
    client = _client_as("USER", cluster["user_id"])

    with caplog.at_level(logging.WARNING, logger="backend.db"):
        response = client.post(f"/api/v1/requests/{cluster['request_id']}/cancel")

    assert response.status_code == 200, response.text
    assert len(calls) == 2
    assert "deadlock (40P01)" in caplog.text
    assert request_status(db_conn, cluster["request_id"]) == "CANCELLED"
    assert cancel_events(db_conn, cluster["cluster_id"]) == 1


def test_cancel_that_keeps_deadlocking_says_busy_with_retry_after_and_changes_nothing(
    db_conn, cluster, monkeypatch, _clear_overrides, caplog,
):
    from backend.routes import request_actions

    def always_deadlocks(cursor, *args, **kwargs):
        raise psycopg2.errors.DeadlockDetected("deadlock detected")

    monkeypatch.setattr(request_actions, "enqueue_optimization", always_deadlocks)
    client = _client_as("USER", cluster["user_id"])

    with caplog.at_level(logging.ERROR, logger="backend.routes.request_actions"):
        response = client.post(f"/api/v1/requests/{cluster['request_id']}/cancel")

    assert response.status_code == 503
    assert response.json()["detail"]["code"] == "DATABASE_BUSY"
    assert response.headers["Retry-After"] == "1"
    assert "deadlock (40P01) sau 3 lần thử" in caplog.text
    assert request_status(db_conn, cluster["request_id"]) == "PENDING"
    assert cancel_events(db_conn, cluster["cluster_id"]) == 0


def test_schedule_commit_retries_a_deadlock_instead_of_failing_the_job(db_conn, cluster, monkeypatch, caplog):
    from backend.reoptimize import reoptimize_cluster

    rid, pid, slot0 = cluster["request_id"], cluster["port_id"], cluster["slot0"]
    real_save = ai_contract.save_schedule_version
    calls = []

    def deadlock_once(*args, **kwargs):
        calls.append(1)
        if len(calls) == 1:
            raise psycopg2.errors.DeadlockDetected("deadlock detected")
        return real_save(*args, **kwargs)

    monkeypatch.setattr(ai_contract, "save_schedule_version", deadlock_once)
    monkeypatch.setattr(
        ai_contract, "_call_ai", lambda snapshot: ai_answer(snapshot, [(rid, pid, slot0 + timedelta(hours=1), 7)]),
    )

    with caplog.at_level(logging.WARNING, logger="backend.db"):
        outcome = reoptimize_cluster(cluster["cluster_id"], trigger_type="NEW_BOOKING")

    assert outcome.status == "COMPLETED", outcome
    assert len(calls) == 2
    assert "Ghi lịch cụm" in caplog.text
    assert count_runs(db_conn, cluster["cluster_id"]) == 1
    assert len(active_slots(db_conn, rid)) == 1


class RecordingCursor:
    def __init__(self, cursor):
        self._cursor = cursor
        self.statements: list[str] = []

    def execute(self, sql, params=None):
        self.statements.append(" ".join(str(sql).split()))
        return self._cursor.execute(sql, params)

    def __getattr__(self, name):
        return getattr(self._cursor, name)


def test_failing_a_station_locks_its_requests_in_request_id_order_first(db_conn, cluster):
    from backend.station_lifecycle import fail_requests_at_station

    with dict_cursor(db_conn) as cursor:
        recorder = RecordingCursor(cursor)
        failed = fail_requests_at_station(recorder, cluster["station_id"], "Trạm thử", "bị tạm dừng")
    db_conn.rollback()

    touching_requests = [sql for sql in recorder.statements if "charging_request" in sql]
    assert failed == [cluster["request_id"]]
    assert touching_requests[0].startswith("SELECT request_id FROM charging_request")
    assert touching_requests[0].endswith("ORDER BY request_id FOR UPDATE")
    assert touching_requests[1].startswith("UPDATE charging_request SET status = 'FAILED'")
