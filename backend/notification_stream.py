"""Đẩy thông báo qua SSE bằng PostgreSQL LISTEN/NOTIFY (ticket 19, EV-T13).

Trigger ``trg_notification_notify`` (migration 191) phát ``pg_notify('evsg_notification',
{"user_id", "notif_id"})`` khi notification được commit. Mỗi tiến trình backend giữ **một** kết
nối LISTEN riêng (ngoài pool) trong một thread; tín hiệu chỉ đánh thức luồng SSE của đúng người
dùng, nội dung luôn đọc lại từ bảng ``notification`` (``notif_id > id đã gửi``). Vì vậy:

- nhiều worker uvicorn / nhiều máy: mỗi tiến trình nhận NOTIFY từ PostgreSQL, không fan-out
  trong bộ nhớ;
- mất tín hiệu (listener đang kết nối lại) không mất thông báo: LISTEN lại xong thì đánh thức
  mọi luồng để đọc lại bảng; client kết nối lại gửi ``Last-Event-ID`` để nhận phần bị lỡ;
- nhịp ``: ping`` mỗi ``NOTIFICATION_STREAM_HEARTBEAT_SECONDS`` (15) không truy vấn DB; các luồng
  được đánh thức cùng lúc trong một tiến trình đọc chung một truy vấn (V2-52).
"""

from __future__ import annotations

import asyncio
import json
import logging
import os
import select
import threading
import weakref
from collections import defaultdict
from collections.abc import AsyncIterator
from typing import Any

import psycopg2
from starlette.concurrency import run_in_threadpool

from backend import db
from backend.db import dict_cursor
from backend.clock import vn_iso


logger = logging.getLogger(__name__)

CHANNEL = "evsg_notification"
DEFAULT_HEARTBEAT_SECONDS = 15
RETRY_MILLISECONDS = 3000
BATCH_LIMIT = 100
FETCH_WINDOW_SECONDS = 0.05


class NotificationHub:
    """Một kết nối LISTEN mỗi tiến trình; ``subscribe`` trả ``asyncio.Event`` được set khi có tin."""

    def __init__(self) -> None:
        self._lock = threading.Lock()
        self._start_lock = threading.Lock()
        self._subscribers: dict[int, set[tuple[asyncio.AbstractEventLoop, asyncio.Event]]] = {}
        self._thread: threading.Thread | None = None
        self._stopping = threading.Event()
        self._listening = threading.Event()
        self._kwargs: dict[str, Any] | None = None

    def subscribe(self, user_id: int) -> asyncio.Event:
        wake = asyncio.Event()
        entry = (asyncio.get_running_loop(), wake)
        self._ensure_started()
        with self._lock:
            self._subscribers.setdefault(int(user_id), set()).add(entry)
        return wake

    def unsubscribe(self, user_id: int, wake: asyncio.Event) -> None:
        with self._lock:
            entries = self._subscribers.get(int(user_id), set())
            for entry in [item for item in entries if item[1] is wake]:
                entries.discard(entry)
            if not entries:
                self._subscribers.pop(int(user_id), None)

    def wait_listening(self, timeout: float) -> bool:
        return self._listening.wait(timeout)

    def stop(self) -> None:
        thread = self._thread
        self._stopping.set()
        if thread is not None:
            thread.join(timeout=5)
        self._thread = None
        self._listening.clear()

    def _ensure_started(self) -> None:
        kwargs = db._connection_kwargs()
        with self._start_lock:
            if self._thread is not None and self._thread.is_alive() and kwargs == self._kwargs:
                return
            if self._thread is not None:  # DATABASE_URL đổi (test) hoặc thread đã chết
                self.stop()
            self._kwargs = kwargs
            self._stopping = threading.Event()
            self._listening.clear()
            self._thread = threading.Thread(target=self._run, name="notification-listener", daemon=True)
            self._thread.start()

    def _wake(self, user_id: int | None) -> None:
        with self._lock:
            if user_id is None:
                entries = [entry for group in self._subscribers.values() for entry in group]
            else:
                entries = list(self._subscribers.get(user_id, ()))
        for loop, wake in entries:
            try:
                loop.call_soon_threadsafe(wake.set)
            except RuntimeError:  # vòng lặp đã đóng
                pass

    def _run(self) -> None:
        stopping, backoff = self._stopping, 0.5
        while not stopping.is_set():
            connection = None
            try:
                connection = psycopg2.connect(**(self._kwargs or {}))
                connection.autocommit = True
                with connection.cursor() as cursor:
                    cursor.execute(f"LISTEN {CHANNEL}")
                self._listening.set()
                backoff = 0.5
                self._wake(None)  # sau khi (kết nối lại) LISTEN: mọi luồng đọc lại phần có thể bị lỡ
                while not stopping.is_set():
                    if select.select([connection], [], [], 0.5) == ([], [], []):
                        continue
                    connection.poll()
                    while connection.notifies:
                        notify = connection.notifies.pop(0)
                        try:
                            user_id = int(json.loads(notify.payload)["user_id"])
                        except (ValueError, KeyError, TypeError):
                            continue
                        self._wake(user_id)
            except Exception:  # noqa: BLE001 - listener tự kết nối lại
                self._listening.clear()
                logger.warning("Notification listener mất kết nối, thử lại sau %.1fs", backoff, exc_info=True)
                stopping.wait(backoff)
                backoff = min(backoff * 2, 10.0)
            finally:
                if connection is not None:
                    try:
                        connection.close()
                    except Exception:  # noqa: BLE001
                        pass
        self._listening.clear()


HUB = NotificationHub()


def heartbeat_seconds() -> float:
    return max(1.0, float(os.getenv("NOTIFICATION_STREAM_HEARTBEAT_SECONDS", str(DEFAULT_HEARTBEAT_SECONDS))))


def _latest_id(user_id: int) -> int:
    connection = db.connect()
    try:
        with dict_cursor(connection) as cursor:
            cursor.execute("SELECT COALESCE(MAX(notif_id), 0) AS last_id FROM notification WHERE user_id = %s",
                           (user_id,))
            return int(cursor.fetchone()["last_id"])
    finally:
        connection.close()


def _fetch_many(pairs: list[tuple[int, int]]) -> list[dict[str, Any]]:
    connection = db.connect()
    try:
        with dict_cursor(connection) as cursor:
            cursor.execute(
                """
                SELECT w.user_id AS wake_user_id, w.last_id AS wake_last_id,
                       n.notif_id, n.request_id, n.type, n.title, n.body, n.channel, n.created_at,
                       n.read_at, n.payload_json AS payload
                FROM unnest(%s::bigint[], %s::bigint[]) AS w(user_id, last_id)
                CROSS JOIN LATERAL (
                    SELECT * FROM notification
                    WHERE user_id = w.user_id AND notif_id > w.last_id
                    ORDER BY notif_id
                    LIMIT %s
                ) n
                ORDER BY w.user_id, w.last_id, n.notif_id
                """,
                ([user_id for user_id, _ in pairs], [last_id for _, last_id in pairs], BATCH_LIMIT),
            )
            return [dict(row) for row in cursor.fetchall()]
    finally:
        connection.close()


class _BatchFetcher:
    def __init__(self) -> None:
        self._pending: dict[tuple[int, int], list[asyncio.Future]] = {}
        self._task: asyncio.Task | None = None

    async def fetch(self, user_id: int, last_id: int) -> list[dict[str, Any]]:
        loop = asyncio.get_running_loop()
        future = loop.create_future()
        self._pending.setdefault((int(user_id), int(last_id)), []).append(future)
        if self._task is None or self._task.done():
            self._task = loop.create_task(self._drain())
        return await future

    async def _drain(self) -> None:
        while self._pending:
            await asyncio.sleep(FETCH_WINDOW_SECONDS)
            batch, self._pending = self._pending, {}
            try:
                rows = await run_in_threadpool(_fetch_many, list(batch))
            except Exception as exc:
                for futures in batch.values():
                    for future in futures:
                        if not future.done():
                            future.set_exception(exc)
                continue
            grouped: dict[tuple[int, int], list[dict[str, Any]]] = defaultdict(list)
            for row in rows:
                key = (int(row.pop("wake_user_id")), int(row.pop("wake_last_id")))
                grouped[key].append(row)
            for key, futures in batch.items():
                for future in futures:
                    if not future.done():
                        future.set_result(list(grouped.get(key, ())))


_FETCHERS: weakref.WeakKeyDictionary[asyncio.AbstractEventLoop, _BatchFetcher] = weakref.WeakKeyDictionary()


def _fetcher() -> _BatchFetcher:
    loop = asyncio.get_running_loop()
    fetcher = _FETCHERS.get(loop)
    if fetcher is None:
        fetcher = _FETCHERS[loop] = _BatchFetcher()
    return fetcher


def format_event(row: dict[str, Any]) -> str:
    data = {
        "notif_id": int(row["notif_id"]),
        "request_id": int(row["request_id"]) if row["request_id"] is not None else None,
        "type": row["type"],
        "title": row["title"],
        "body": row["body"],
        "channel": row["channel"],
        "created_at": vn_iso(row["created_at"]),
        "read_at": vn_iso(row["read_at"]),
        "payload": row["payload"],
    }
    encoded = json.dumps(data, ensure_ascii=False, separators=(",", ":"))
    return f"id: {data['notif_id']}\nevent: notification\ndata: {encoded}\n\n"


async def event_stream(user_id: int, last_event_id: int | None, is_disconnected) -> AsyncIterator[str]:
    """Luồng SSE của một người dùng: thông báo mới (``event: notification``) và ``: ping``."""
    yield f"retry: {RETRY_MILLISECONDS}\n\n"
    wake = HUB.subscribe(user_id)
    try:
        await run_in_threadpool(HUB.wait_listening, 2.0)
        last_id = last_event_id if last_event_id is not None else await run_in_threadpool(_latest_id, user_id)
        interval = heartbeat_seconds()
        fetch = True
        while not await is_disconnected():
            if fetch:
                wake.clear()
                rows = await _fetcher().fetch(user_id, last_id)
                for row in rows:
                    last_id = int(row["notif_id"])
                    yield format_event(row)
                if len(rows) >= BATCH_LIMIT:
                    continue
            try:
                await asyncio.wait_for(wake.wait(), timeout=interval)
                fetch = True
            except asyncio.TimeoutError:
                fetch = False
                yield ": ping\n\n"
    except Exception:  # noqa: BLE001 - DB lỗi: đóng luồng, client tự kết nối lại với Last-Event-ID
        logger.warning("Luồng SSE của user %s dừng vì lỗi", user_id, exc_info=True)
    finally:
        HUB.unsubscribe(user_id, wake)
