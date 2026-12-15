from __future__ import annotations

import itertools
import random
from collections import defaultdict
from datetime import datetime, timedelta, timezone

from ai_engine import settings

VN = timezone(timedelta(hours=7))
SNAP = datetime(2026, 12, 14, 16, 0, tzinfo=VN)
TOU = [
    {"start_time": "00:00", "end_time": "06:00", "price_vnd_kwh": 1620},
    {"start_time": "06:00", "end_time": "17:30", "price_vnd_kwh": 2700},
    {"start_time": "17:30", "end_time": "22:30", "price_vnd_kwh": 4212},
    {"start_time": "22:30", "end_time": "24:00", "price_vnd_kwh": 2700},
]
H = 8
PRICE = [2700 if (SNAP + timedelta(minutes=15 * t)).hour * 60 + (SNAP + timedelta(minutes=15 * t)).minute
         < 17 * 60 + 30 else 4212 for t in range(H)]


def iso(value: datetime) -> str:
    return value.isoformat()


def small_case(index: int) -> dict:
    rng = random.Random(16100 + index)
    stations, pid = [], 1
    for s in range(rng.randint(1, 2)):
        ports = []
        for _ in range(rng.randint(1, 2)):
            pon = rng.choice([1.0, 1.0, 2.0])
            ports.append({"port_id": str(pid), "connector_type": "AC_HOME", "control_type": "ON_OFF_SWITCH",
                          "min_power_kw": pon, "max_power_kw": pon, "status": "ACTIVE"})
            pid += 1
        tot = sum(p["max_power_kw"] for p in ports)
        cap = rng.choice([tot, max(1.0, tot - 1.0), tot + 1])
        stations.append({"station_id": str(100 + s), "station_power_kw": cap, "ports": ports,
                         "open_intervals": [{"start_time": iso(SNAP - timedelta(days=1)),
                                             "end_time": iso(SNAP + timedelta(days=2))}]})
    reqs = []
    for i in range(rng.randint(2, 3)):
        st = rng.choice(stations)
        a = rng.randint(0, H - 2)
        d = rng.randint(a + 1, H)
        e = round(rng.uniform(0.2, 1.2) * 2.0 * 0.25 * (d - a), 3)
        reqs.append({"request_id": f"R{i}", "station_id": st["station_id"], "connector_type": "AC_HOME",
                     "vehicle_max_kw": 3.3, "arrival_time": iso(SNAP + timedelta(minutes=15 * a)),
                     "departure_time": iso(SNAP + timedelta(minutes=15 * d)), "energy_needed_kwh": e,
                     "energy_delivered_kwh": 0, "priority_weight": rng.choice([1, 1, 2]), "status": "PENDING",
                     "battery_capacity_kwh": 10, "current_soc_pct": 20, "eta": 0.9, "_a": a, "_d": d})
    tot = sum(s["station_power_kw"] for s in stations)
    grid = rng.choice([tot, max(1.0, tot - 1.0), max(1.0, round(tot / 2))])
    return {"cluster_id": 1, "input_version": 1, "snapshot_time": iso(SNAP), "slot_minutes": 15, "horizon_slots": H,
            "grid_limit_kw": grid, "time_budget_ms": 5000, "stations": stations, "tariffs": TOU, "requests": reqs,
            "previous_schedule": []}


def payload(case: dict) -> dict:
    clean = {k: v for k, v in case.items() if k != "requests"}
    clean["requests"] = [{k: v for k, v in r.items() if not k.startswith("_")} for r in case["requests"]]
    return clean


def _options(case: dict, r: dict) -> list:
    st = next(s for s in case["stations"] if s["station_id"] == r["station_id"])
    opts: list = [None]
    for p in st["ports"]:
        if p["status"] != "ACTIVE":
            continue
        q = p["max_power_kw"] * 0.25
        kmax = int((r["energy_needed_kwh"] + 1e-9) // q)
        for s in range(r["_a"], r["_d"]):
            for k in range(1, min(kmax, r["_d"] - s) + 1):
                opts.append((p["port_id"], s, k, p["max_power_kw"], st["station_id"]))
    return opts


def groups(requests: list[dict]) -> list[list[int]]:
    found: dict[tuple, list[int]] = defaultdict(list)
    for i, r in enumerate(requests):
        found[r["priority_weight"], r["station_id"], r["_a"], r["_d"]].append(i)
    return [ids for ids in found.values() if len(ids) > 1]


def objective(case: dict, energy: list[float], cost: float) -> tuple[float, float, float]:
    reqs = case["requests"]
    ws = sum(r["priority_weight"] * (r["energy_needed_kwh"] - e) for r, e in zip(reqs, energy))
    fair = sum(min(energy[i] / reqs[i]["energy_needed_kwh"] for i in ids) for ids in groups(reqs))
    return round(ws, 6), round(-fair, 6), round(cost, 2)


def _score(case: dict, assign) -> tuple[float, float, float] | None:
    buf = settings.TURNOVER_BUFFER_SLOTS
    port_use: dict[tuple[str, int], int] = {}
    st_load: dict = defaultdict(float)
    grid = [0.0] * H
    caps = {s["station_id"]: s["station_power_kw"] for s in case["stations"]}
    energy, cost = [], 0.0
    for idx, o in enumerate(assign):
        if o is None:
            energy.append(0.0)
            continue
        pid, s, k, pw, sid = o
        for t in range(s, s + k):
            if (pid, t) in port_use:
                return None
            port_use[pid, t] = idx
            st_load[sid, t] += pw
            grid[t] += pw
            if st_load[sid, t] > caps[sid] + 1e-9 or grid[t] > case["grid_limit_kw"] + 1e-9:
                return None
            cost += pw * 0.25 * PRICE[t]
        energy.append(pw * 0.25 * k)
    if buf > 0:
        by_port: dict[str, list[tuple[int, int]]] = defaultdict(list)
        for (pid, t), idx in port_use.items():
            by_port[pid].append((t, idx))
        for entries in by_port.values():
            entries.sort()
            for (t1, i1), (t2, i2) in zip(entries, entries[1:]):
                if i1 != i2 and t2 - t1 <= buf:
                    return None
    return objective(case, energy, cost)


def brute(case: dict) -> tuple[float, float, float]:
    best = None
    for combo in itertools.product(*[_options(case, r) for r in case["requests"]]):
        sc = _score(case, combo)
        if sc is not None and (best is None or sc < best):
            best = sc
    assert best is not None
    return best


def evaluate(case: dict, power: dict[tuple[str, str, int], float]) -> tuple[float, float, float]:
    index = {r["request_id"]: i for i, r in enumerate(case["requests"])}
    energy = [0.0] * len(index)
    cost = 0.0
    for (rid, _, t), kw in power.items():
        energy[index[rid]] += kw * 0.25
        cost += kw * 0.25 * PRICE[t]
    return objective(case, energy, cost)
