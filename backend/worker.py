"""Worker tối ưu lại cụm (ticket 10): ``python -m backend.worker``.

Mỗi vòng (``run_once``): xếp lại outbox event FAILED đã tới hạn → claim một job
(``FOR UPDATE SKIP LOCKED``) → ``reoptimize_cluster`` với lease của job (không giữ
transaction/khóa khi AI giải; fencing khi commit) → job lỗi thì FAILED + hẹn thử lại event.

Env: ``WORKER_ID`` (mặc định ``<hostname>:<pid>``), ``WORKER_POLL_SECONDS`` (1.0) — thời gian
nghỉ khi hàng đợi trống. Dừng sạch khi nhận SIGTERM/SIGINT (xong job đang chạy rồi thoát).
"""

from __future__ import annotations

import logging
import os
import signal
import socket
import threading
from typing import Any

from backend import jobs
from backend.reoptimize import Solver, reoptimize_cluster


logger = logging.getLogger(__name__)


def run_once(
    worker_id: str,
    *,
    solve: Solver | None = None,
    lease_seconds: float = jobs.LEASE_SECONDS,
) -> bool:
    """Một vòng worker. Trả True nếu đã xử lý một job (gọi lại ngay), False nếu hàng đợi trống."""
    jobs.requeue_due_events()
    claimed = jobs.claim_job(worker_id, lease_seconds=lease_seconds)
    if claimed is None:
        return False
    outcome = reoptimize_cluster(
        claimed.cluster_id,
        trigger_type=claimed.trigger_type,
        new_request_ids=claimed.request_ids,
        trigger_event_ids=claimed.event_ids,
        lease=claimed.lease,
        solve=solve,
    )
    if outcome.status == "SUPERSEDED":
        jobs.mark_superseded_by_newer(claimed.job_id)
    elif outcome.status == "FAILED" and outcome.code != "LEASE_LOST":
        jobs.fail_job(claimed.lease, outcome.code, outcome.reason)
    logger.info(
        "Worker %s: job %s cụm %s → %s %s",
        worker_id, claimed.job_id, claimed.cluster_id, outcome.status, outcome.code or "",
    )
    return True


def run_until_idle(worker_id: str, *, solve: Solver | None = None, max_rounds: int = 100) -> int:
    """Chạy ``run_once`` tới khi hàng đợi trống (dùng cho test/demo). Trả số job đã xử lý."""
    handled = 0
    for _ in range(max_rounds):
        if not run_once(worker_id, solve=solve):
            break
        handled += 1
    return handled


def serve(worker_id: str, *, poll_seconds: float, stop: threading.Event) -> None:
    logger.info("Worker %s bắt đầu (poll %.1fs)", worker_id, poll_seconds)
    while not stop.is_set():
        try:
            busy = run_once(worker_id)
        except Exception:  # noqa: BLE001 - DB tạm mất: ghi log, nghỉ rồi thử lại
            logger.exception("Worker %s: vòng xử lý lỗi", worker_id)
            busy = False
        if not busy:
            stop.wait(poll_seconds)
    logger.info("Worker %s dừng", worker_id)


def main() -> None:
    logging.basicConfig(
        level=os.getenv("LOG_LEVEL", "INFO").upper(),
        format="%(asctime)s %(levelname)s %(name)s: %(message)s",
    )
    worker_id = os.getenv("WORKER_ID") or f"{socket.gethostname()}:{os.getpid()}"
    poll_seconds = float(os.getenv("WORKER_POLL_SECONDS", "1.0"))
    stop = threading.Event()

    def _stop(_signum: int, _frame: Any) -> None:
        stop.set()

    signal.signal(signal.SIGTERM, _stop)
    signal.signal(signal.SIGINT, _stop)
    serve(worker_id[:50], poll_seconds=poll_seconds, stop=stop)


if __name__ == "__main__":
    main()
