from __future__ import annotations

import os
import sys
from collections.abc import Mapping

MAX_DEFAULT_PROCESSES = 8
DEFAULT_POOL_TOTAL = 64
MIN_POOL_PER_PROCESS = 2


def usable_cpus() -> int:
    try:
        return len(os.sched_getaffinity(0))
    except AttributeError:
        return os.cpu_count() or 1


def _positive(env: Mapping[str, str], name: str) -> int | None:
    raw = env.get(name, "").strip()
    return max(1, int(raw)) if raw else None


def process_count(env: Mapping[str, str], cpus: int) -> int:
    return _positive(env, "WEB_CONCURRENCY") or max(1, min(cpus, MAX_DEFAULT_PROCESSES))


def pool_per_process(env: Mapping[str, str], processes: int) -> int:
    explicit = _positive(env, "DB_POOL_MAXCONN")
    if explicit:
        return explicit
    total = _positive(env, "DB_POOL_TOTAL") or DEFAULT_POOL_TOTAL
    return max(MIN_POOL_PER_PROCESS, total // processes)


def server_env(env: Mapping[str, str], cpus: int) -> dict[str, str]:
    result = dict(env)
    processes = process_count(env, cpus)
    result["WEB_CONCURRENCY"] = str(processes)
    result["DB_POOL_MAXCONN"] = str(pool_per_process(env, processes))
    return result


def uvicorn_command(env: Mapping[str, str]) -> list[str]:
    return [
        sys.executable, "-m", "uvicorn", "backend.main:app",
        "--host", env.get("HOST", "0.0.0.0"),
        "--port", env.get("PORT", "8000"),
        "--workers", env["WEB_CONCURRENCY"],
        "--proxy-headers",
        "--forwarded-allow-ips", env.get("FORWARDED_ALLOW_IPS", ""),
    ]


def main() -> None:
    env = server_env(os.environ, usable_cpus())
    command = uvicorn_command(env)
    print(
        f"backend: {env['WEB_CONCURRENCY']} tiến trình, pool DB {env['DB_POOL_MAXCONN']} kết nối/tiến trình",
        flush=True,
    )
    os.execve(command[0], command, env)


if __name__ == "__main__":
    main()
