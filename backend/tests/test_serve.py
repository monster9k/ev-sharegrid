import os
import socket
import subprocess
import sys
import time
from pathlib import Path
from urllib.request import urlopen

import pytest
import yaml

from backend import serve
from backend.routes.auth import FixedWindowLimiter

ROOT = Path(__file__).resolve().parents[2]


@pytest.mark.parametrize(
    ("env", "cpus", "expected"),
    [({}, 4, 4), ({}, 1, 1), ({}, 32, serve.MAX_DEFAULT_PROCESSES), ({"WEB_CONCURRENCY": "3"}, 16, 3),
     ({"WEB_CONCURRENCY": ""}, 2, 2), ({"WEB_CONCURRENCY": "0"}, 4, 1)],
)
def test_process_count_follows_cpus_with_cap_and_override(env, cpus, expected):
    assert serve.process_count(env, cpus) == expected


def test_db_pool_budget_is_split_across_processes():
    assert serve.pool_per_process({}, 1) == serve.DEFAULT_POOL_TOTAL
    assert serve.pool_per_process({"DB_POOL_TOTAL": "64"}, 8) == 8
    assert serve.pool_per_process({"DB_POOL_TOTAL": "10"}, 8) == serve.MIN_POOL_PER_PROCESS
    assert serve.pool_per_process({"DB_POOL_TOTAL": "64", "DB_POOL_MAXCONN": "5"}, 8) == 5
    for processes in range(1, 9):
        assert processes * serve.pool_per_process({}, processes) <= serve.DEFAULT_POOL_TOTAL


def test_server_env_hands_process_count_and_pool_size_to_every_worker():
    env = serve.server_env({"DB_POOL_TOTAL": "40", "FORWARDED_ALLOW_IPS": "10.0.0.1"}, 4)
    command = serve.uvicorn_command(env)

    assert env["WEB_CONCURRENCY"] == "4"
    assert env["DB_POOL_MAXCONN"] == "10"
    assert command[command.index("--workers") + 1] == "4"
    assert "--proxy-headers" in command
    assert command[command.index("--forwarded-allow-ips") + 1] == "10.0.0.1"


def test_login_limits_never_add_up_past_the_total_across_processes():
    for processes in (1, 2, 3, 4, 8):
        limiter = FixedWindowLimiter(20, processes=processes)
        assert limiter.total == 20
        assert limiter.limit * processes >= 20
        assert limiter.limit * processes < 20 + processes


def test_login_limiter_reads_process_count_from_environment(monkeypatch):
    monkeypatch.setenv("WEB_CONCURRENCY", "4")
    assert FixedWindowLimiter(20).limit == 5
    monkeypatch.delenv("WEB_CONCURRENCY")
    assert FixedWindowLimiter(20).limit == 20


def test_image_starts_through_launcher_and_postgres_has_room_for_the_pool():
    dockerfile = (ROOT / "backend" / "Dockerfile").read_text(encoding="utf-8")
    compose = yaml.safe_load((ROOT / "docker-compose.yml").read_text(encoding="utf-8"))["services"]
    backend_env = compose["backend"]["environment"]
    postgres_command = " ".join(compose["postgres"]["command"])

    assert 'CMD ["python", "-m", "backend.serve"]' in dockerfile
    assert "WEB_CONCURRENCY" in backend_env
    assert backend_env["DB_POOL_TOTAL"] == "${BACKEND_DB_POOL_TOTAL:-64}"
    assert "max_connections=${POSTGRES_MAX_CONNECTIONS:-200}" in postgres_command
    listeners = serve.MAX_DEFAULT_PROCESSES
    worker_pool = 10
    assert serve.DEFAULT_POOL_TOTAL + listeners + 3 * worker_pool < 200


def free_port() -> int:
    with socket.socket() as probe:
        probe.bind(("127.0.0.1", 0))
        return probe.getsockname()[1]


def child_pids(parent: int) -> list[int]:
    children = []
    for stat in Path("/proc").glob("[0-9]*/stat"):
        try:
            fields = stat.read_text().rsplit(")", 1)[1].split()
        except OSError:
            continue
        if int(fields[1]) == parent:
            children.append(int(stat.parent.name))
    return children


def test_launcher_really_starts_several_worker_processes():
    port = free_port()
    env = {**os.environ, "WEB_CONCURRENCY": "3", "HOST": "127.0.0.1", "PORT": str(port)}
    process = subprocess.Popen(
        [sys.executable, "-m", "backend.serve"], cwd=ROOT, env=env,
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
    )
    try:
        deadline = time.monotonic() + 60
        while time.monotonic() < deadline:
            try:
                urlopen(f"http://127.0.0.1:{port}/", timeout=1).close()
                break
            except OSError:
                time.sleep(0.3)
        else:
            pytest.fail("backend không lên trong 60 s")
        assert len(child_pids(process.pid)) >= 3
    finally:
        process.terminate()
        output, _ = process.communicate(timeout=30)
    assert "backend: 3 tiến trình" in output
