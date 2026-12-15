from __future__ import annotations

import copy
import json
import random
from dataclasses import replace
from datetime import datetime, timedelta
from pathlib import Path

import pytest

from ai_engine import optimizer_milp
from ai_engine.baselines import solve_llf
from ai_engine.normalizer import NormProblem, Solution, normalize
from ai_engine.optimizer_milp import _better, solve, solve_lp, solve_master_lp, solve_milp
from ai_engine.schemas import Algorithm, FallbackReason, OptimizeRequest, SolverStatus
from ai_engine.tests.bruteforce import H, brute, evaluate, payload, small_case
from ai_engine.validator import STRICT_ALGORITHMS, validate_solution

RECORDED = (16, 18, 23, 28, 51, 53, 57, 60, 72, 162, 201, 223, 281)
SAMPLE = sorted(set(range(0, 30)) | set(RECORDED))
SOLVERS = {"MILP_MPC": solve_milp, "LP_MPC": solve_lp, "MASTER_LP": solve_master_lp, "DEFAULT": solve}
DATA = Path(__file__).parent / "data"


def problem(data: dict) -> NormProblem:
    return normalize(OptimizeRequest.model_validate(data))


def same_objective(found: tuple, best: tuple) -> bool:
    return (abs(found[0] - best[0]) <= 1e-4 and abs(found[1] - best[1]) <= 1e-4
            and abs(found[2] - best[2]) <= 1.0)


def valid(p: NormProblem, sol: Solution) -> bool:
    return validate_solution(p, sol, strict=sol.algorithm in STRICT_ALGORITHMS).ok


def weighted(p: NormProblem, sol: Solution) -> float:
    return sum(r.priority_weight * sol.shortfall[rid] for rid, r in p.requests.items())


def shift(value: str, slots: int) -> str:
    return (datetime.fromisoformat(value) + timedelta(minutes=15 * slots)).isoformat()


@pytest.mark.parametrize("index", SAMPLE)
@pytest.mark.parametrize("name", ["MILP_MPC"])
def test_small_cases_reach_exhaustive_optimum(name: str, index: int) -> None:
    case = small_case(index)
    p = problem(payload(case))
    sol = SOLVERS[name](p)
    assert valid(p, sol)
    assert sol.status == SolverStatus.OPTIMAL
    assert same_objective(evaluate(case, sol.power), brute(case)), (evaluate(case, sol.power), brute(case))


@pytest.mark.parametrize("index", SAMPLE)
@pytest.mark.parametrize("name", ["LP_MPC", "MASTER_LP", "DEFAULT"])
def test_port_fixing_paths_never_claim_false_optimal_nor_lose_to_llf(name: str, index: int) -> None:
    case = small_case(index)
    p = problem(payload(case))
    sol = SOLVERS[name](p)
    assert valid(p, sol)
    if sol.status == SolverStatus.OPTIMAL:
        assert same_objective(evaluate(case, sol.power), brute(case))
    if sol.status != SolverStatus.FALLBACK:
        assert sol.fallback_reason == FallbackReason.NONE
    assert not _better(p, solve_llf(p), sol)


@pytest.mark.parametrize("name", ["LP_MPC", "MASTER_LP"])
def test_port_choice_considers_port_power(name: str) -> None:
    case = small_case(201)
    p = problem(payload(case))
    sol = SOLVERS[name](p)
    assert sol.assign["R0"] == "2"
    assert evaluate(case, sol.power)[0] == pytest.approx(brute(case)[0], abs=1e-4)


def continuous(case: dict) -> dict:
    data = copy.deepcopy(case)
    for station in data["stations"]:
        for port in station["ports"]:
            port.update(control_type="CONTINUOUS", min_power_kw=0)
    return data


def relaxations(case: dict) -> list[tuple[str, dict]]:
    out = []
    data = copy.deepcopy(case)
    r = data["requests"][0]
    if r["_d"] < H:
        r["departure_time"] = shift(r["departure_time"], 1)
        r["_d"] += 1
        out.append(("kéo dài giờ rời", data))
    data = copy.deepcopy(case)
    station = data["stations"][0]
    extra = copy.deepcopy(station["ports"][0])
    extra["port_id"] = "99"
    station["ports"].append(extra)
    out.append(("thêm cổng", data))
    data = copy.deepcopy(case)
    data["grid_limit_kw"] += 1
    out.append(("tăng trần cụm", data))
    data = copy.deepcopy(case)
    for s in data["stations"]:
        s["station_power_kw"] += 1
    out.append(("tăng trần trạm", data))
    data = copy.deepcopy(case)
    for r in data["requests"]:
        r["energy_needed_kwh"] = round(r["energy_needed_kwh"] * 0.7, 3)
    out.append(("giảm nhu cầu 30%", data))
    return out


@pytest.mark.parametrize("index", [9, 23, 47, 51, 83, 151, 162, 201])
@pytest.mark.parametrize("name", ["MILP_MPC"])
def test_relaxing_problem_never_increases_weighted_shortfall(name: str, index: int) -> None:
    base = continuous(small_case(index))
    p = problem(payload(base))
    reference = weighted(p, SOLVERS[name](p))
    for label, data in relaxations(base):
        q = problem(payload(data))
        sol = SOLVERS[name](q)
        assert sol.status == SolverStatus.OPTIMAL, label
        assert weighted(q, sol) <= reference + 1e-4, label


def reorder(data: dict, seed: int) -> dict:
    rng = random.Random(seed)
    out = copy.deepcopy(data)
    rng.shuffle(out["requests"])
    rng.shuffle(out["stations"])
    for station in out["stations"]:
        rng.shuffle(station["ports"])
    return out


def scenario(seed: int, n: int = 12) -> dict:
    rng = random.Random(seed)
    t0 = datetime.fromisoformat("2026-12-14T17:00:00+07:00")

    def at(slot: int) -> str:
        return (t0 + timedelta(minutes=15 * slot)).isoformat()

    stations = [{"station_id": str(10 + s), "station_power_kw": 22, "open_time": at(0), "close_time": at(16),
                 "ports": [{"port_id": str(100 + 10 * s + j), "connector_type": "CCS2", "control_type": "CONTINUOUS",
                            "min_power_kw": 0, "max_power_kw": rng.choice([7.4, 11, 22]), "status": "ACTIVE"}
                           for j in range(3)]} for s in range(2)]
    requests = []
    for i in range(n):
        a = rng.randrange(0, 8)
        requests.append({"request_id": str(i + 1), "station_id": str(10 + rng.randrange(2)), "connector_type": "CCS2",
                         "vehicle_max_kw": 11, "arrival_time": at(a), "departure_time": at(rng.randint(a + 2, 16)),
                         "energy_needed_kwh": round(rng.uniform(3, 14), 2), "energy_delivered_kwh": 0,
                         "priority_weight": rng.choice([1, 1, 2]), "status": "PENDING"})
    tariffs = [{"start_time": "00:00", "end_time": "17:30", "price_vnd_kwh": 2700},
               {"start_time": "17:30", "end_time": "22:30", "price_vnd_kwh": 4212},
               {"start_time": "22:30", "end_time": "24:00", "price_vnd_kwh": 2700}]
    return {"cluster_id": 1, "input_version": 1, "snapshot_time": at(0), "slot_minutes": 15, "horizon_slots": 16,
            "grid_limit_kw": 30, "time_budget_ms": 10000, "stations": stations, "tariffs": tariffs,
            "requests": requests}


MILP_SMALL = 8


def test_full_milp_finishes_small_cases_by_proof_not_by_clock(monkeypatch: pytest.MonkeyPatch) -> None:
    solve_stage = optimizer_milp._solve_stage
    stages = []

    def record(model, budget, lp):
        status = solve_stage(model, budget, lp)
        stages.append(status)
        return status

    monkeypatch.setattr(optimizer_milp, "_solve_stage", record)
    for seed in (1, 2, 3, 7):
        stages.clear()
        sol = solve_milp(problem(scenario(seed, n=MILP_SMALL)))
        assert sol.status == SolverStatus.OPTIMAL, seed
        assert stages and all(status == 0 for status in stages), seed


@pytest.mark.parametrize("seed", [1, 2, 3])
@pytest.mark.parametrize("name", ["MILP_MPC", "MASTER_LP", "DEFAULT"])
def test_input_order_does_not_change_schedule(name: str, seed: int) -> None:
    data = scenario(seed, n=MILP_SMALL if name == "MILP_MPC" else 12)
    first = SOLVERS[name](problem(data))
    second = SOLVERS[name](problem(reorder(data, seed)))
    assert first.status == second.status
    assert first.assign == second.assign
    assert first.power.keys() == second.power.keys()
    assert all(abs(first.power[k] - second.power[k]) <= 1e-6 for k in first.power)


@pytest.mark.parametrize("name", ["MILP_MPC", "LP_MPC", "MASTER_LP", "DEFAULT"])
def test_same_input_same_schedule(name: str) -> None:
    data = scenario(7, n=MILP_SMALL if name == "MILP_MPC" else 16)
    runs = [SOLVERS[name](problem(data)) for _ in range(2)]
    assert runs[0].status == runs[1].status
    assert runs[0].power == runs[1].power


@pytest.mark.parametrize("name", ["MILP_MPC", "DEFAULT"])
def test_scaling_prices_and_shifting_week_keep_allocation(name: str) -> None:
    from ai_engine.baselines import compute_kpi

    data = scenario(4, n=MILP_SMALL if name == "MILP_MPC" else 12)
    base_problem = problem(data)
    base = SOLVERS[name](base_problem)
    base_kpi = compute_kpi(base_problem, base)
    pricey = copy.deepcopy(data)
    pricey["tariffs"] = [dict(t, price_vnd_kwh=t["price_vnd_kwh"] * 3) for t in pricey["tariffs"]]
    later = copy.deepcopy(data)
    later["snapshot_time"] = shift(later["snapshot_time"], 7 * 96)
    for station in later["stations"]:
        station["open_time"] = shift(station["open_time"], 7 * 96)
        station["close_time"] = shift(station["close_time"], 7 * 96)
    for r in later["requests"]:
        r["arrival_time"] = shift(r["arrival_time"], 7 * 96)
        r["departure_time"] = shift(r["departure_time"], 7 * 96)
    for variant, scale in ((pricey, 3), (later, 1)):
        q = problem(variant)
        sol = SOLVERS[name](q)
        kpi = compute_kpi(q, sol)
        assert sol.shortfall == pytest.approx(base.shortfall, abs=1e-4)
        assert kpi.total_cost_vnd == pytest.approx(base_kpi.total_cost_vnd * scale, rel=1e-6, abs=1)
        assert kpi.peak_power_kw == pytest.approx(base_kpi.peak_power_kw, abs=1e-4)


@pytest.mark.parametrize("name", ["MILP_MPC", "LP_MPC", "MASTER_LP", "DEFAULT"])
def test_identical_requests_share_shortfall_evenly(name: str) -> None:
    data = json.loads((DATA / "f5_pool_snapshot.json").read_text(encoding="utf-8"))
    p = problem(data)
    sol = SOLVERS[name](p)
    assert valid(p, sol)
    assert sol.shortfall["40"] > 0.5
    assert sol.shortfall["40"] == pytest.approx(sol.shortfall["41"], abs=1e-3)


def test_tie_break_gives_discrete_shortfall_to_larger_request_id() -> None:
    t0 = "2026-12-14T16:00:00+07:00"
    end = "2026-12-14T17:00:00+07:00"
    port = {"port_id": "1", "connector_type": "AC_HOME", "control_type": "ON_OFF_SWITCH",
            "min_power_kw": 1, "max_power_kw": 1, "status": "ACTIVE"}
    requests = [{"request_id": rid, "station_id": "1", "connector_type": "AC_HOME", "vehicle_max_kw": 1,
                 "arrival_time": t0, "departure_time": end, "energy_needed_kwh": 0.5, "energy_delivered_kwh": 0,
                 "priority_weight": 1, "status": "PENDING"} for rid in ("12", "9", "10")]
    data = {"cluster_id": 1, "input_version": 1, "snapshot_time": t0, "slot_minutes": 15, "horizon_slots": 4,
            "grid_limit_kw": 5, "stations": [{"station_id": "1", "station_power_kw": 5, "open_time": t0,
                                              "close_time": end, "ports": [port]}],
            "tariffs": [{"start_time": "00:00", "end_time": "24:00", "price_vnd_kwh": 2700}], "requests": requests}
    for name in ("MILP_MPC", "DEFAULT"):
        p_buf = problem(data)
        sol = SOLVERS[name](p_buf)
        assert sol.shortfall == pytest.approx({"9": 0.0, "10": 0.25, "12": 0.5}), name
        sol_no_buf = SOLVERS[name](replace(p_buf, turnover_buffer_slots=0))
        assert sol_no_buf.shortfall == pytest.approx({"9": 0.0, "10": 0.25, "12": 0.25}), name


def test_master_lp_without_demand_is_not_a_fallback() -> None:
    data = payload(small_case(0))
    for r in data["requests"]:
        r["energy_delivered_kwh"] = r["energy_needed_kwh"]
    sol = solve_master_lp(problem(data))
    assert sol.status == SolverStatus.OPTIMAL
    assert sol.algorithm == Algorithm.MASTER_LP
    assert sol.fallback_reason == FallbackReason.NONE
    assert sol.power == {}


def hotspot(n: int, seed: int) -> dict:
    rng = random.Random(seed)
    t0 = datetime.fromisoformat("2026-12-14T17:00:00+07:00")

    def at(slot: int) -> str:
        return (t0 + timedelta(minutes=15 * slot)).isoformat()

    stations = [{"station_id": str(s), "station_power_kw": 132, "open_time": at(0), "close_time": at(24),
                 "ports": [{"port_id": f"{s}{j:02d}", "connector_type": "CCS2", "control_type": "CONTINUOUS",
                            "min_power_kw": 0, "max_power_kw": 22, "status": "ACTIVE"} for j in range(6)]}
                for s in range(1, 9)]
    requests = []
    for i in range(n):
        a = rng.randrange(0, 8)
        requests.append({"request_id": str(i + 1), "station_id": str(rng.randint(1, 8)), "connector_type": "CCS2",
                         "vehicle_max_kw": rng.choice([11, 22, 50]), "arrival_time": at(a),
                         "departure_time": at(rng.randint(a + 4, 24)),
                         "energy_needed_kwh": round(rng.uniform(10, 40), 3), "energy_delivered_kwh": 0,
                         "priority_weight": 1, "status": "PENDING"})
    return {"cluster_id": 1, "input_version": 1, "snapshot_time": at(0), "slot_minutes": 15, "horizon_slots": 24,
            "grid_limit_kw": 150, "time_budget_ms": 10000, "stations": stations,
            "tariffs": [{"start_time": "00:00", "end_time": "17:30", "price_vnd_kwh": 2700},
                        {"start_time": "17:30", "end_time": "22:30", "price_vnd_kwh": 4212},
                        {"start_time": "22:30", "end_time": "24:00", "price_vnd_kwh": 2700}],
            "requests": requests}


@pytest.mark.parametrize("seed", [1, 2, 3])
@pytest.mark.parametrize("name", ["LP_MPC", "MASTER_LP", "DEFAULT"])
def test_hotspot_is_not_a_solver_error_nor_dominated_by_llf(name: str, seed: int) -> None:
    p = problem(hotspot(25, seed))
    sol = SOLVERS[name](p)
    assert valid(p, sol)
    assert sol.fallback_reason != FallbackReason.SOLVER_ERROR
    assert not _better(p, solve_llf(p), sol)


def page20() -> NormProblem:
    path = Path(__file__).resolve().parents[1] / "samples" / "page20_input.json"
    return problem(json.loads(path.read_text(encoding="utf-8")))


def slow_clock(monkeypatch: pytest.MonkeyPatch, factor: float) -> None:
    from time import perf_counter

    from ai_engine import baselines, optimizer_milp

    start = perf_counter()

    def clock() -> float:
        return start + (perf_counter() - start) * factor

    monkeypatch.setattr(optimizer_milp, "perf_counter", clock)
    monkeypatch.setattr(baselines, "perf_counter", clock)


@pytest.mark.parametrize("factor", [1, 20])
@pytest.mark.parametrize("name", ["MILP_MPC", "DEFAULT"])
def test_hand_case_16_5_costs_5500_even_on_a_slow_machine(monkeypatch: pytest.MonkeyPatch,
                                                         name: str, factor: int) -> None:
    from ai_engine.baselines import compute_kpi

    slow_clock(monkeypatch, factor)
    p = page20()
    runs = [SOLVERS[name](p) for _ in range(2)]
    for sol in runs:
        assert valid(p, sol)
        assert sol.status != SolverStatus.FALLBACK
        assert all(v <= 1e-6 for v in sol.shortfall.values())
        assert compute_kpi(p, sol).total_cost_vnd == pytest.approx(5500, abs=1)
    if factor == 1:
        assert runs[0].power == runs[1].power


def twins(previous: list[dict] | None = None, extra_kwh: float = 0.0) -> dict:
    t0 = datetime.fromisoformat("2026-12-14T16:00:00+07:00")

    def at(slot: int) -> str:
        return (t0 + timedelta(minutes=15 * slot)).isoformat()

    port = {"port_id": "1", "port_code": "P1", "connector_type": "CCS2", "control_type": "CONTINUOUS",
            "min_power_kw": 0, "max_power_kw": 7.4, "status": "ACTIVE"}
    requests = [{"request_id": rid, "station_id": "906", "connector_type": "CCS2", "vehicle_max_kw": 7.4,
                 "arrival_time": at(1), "departure_time": at(13), "energy_needed_kwh": 9.25 + extra_kwh,
                 "energy_delivered_kwh": 0, "priority_weight": 1, "status": "SCHEDULED"} for rid in ("1", "2")]
    return {"cluster_id": 1, "input_version": 2, "snapshot_time": at(0), "slot_minutes": 15, "horizon_slots": 13,
            "grid_limit_kw": 22, "stations": [{"station_id": "906", "station_power_kw": 22, "open_time": at(0),
                                               "close_time": at(13), "ports": [port]}],
            "tariffs": [{"start_time": "00:00", "end_time": "24:00", "price_vnd_kwh": 2700}],
            "requests": requests, "previous_schedule": previous or []}


def published(sol: Solution, p: NormProblem) -> list[dict]:
    return [{"request_id": rid, "port_id": pid, "slot_start": (p.t0_time + timedelta(minutes=15 * t)).isoformat(),
             "power_kw": kw} for (rid, pid, t), kw in sorted(sol.power.items()) if t >= 1]


def test_published_future_schedule_is_kept_when_new_one_is_not_better() -> None:
    first_problem = problem(twins())
    first = solve(first_problem)
    assert all(v <= 1e-6 for v in first.shortfall.values())
    swapped = [dict(row, request_id={"1": "2", "2": "1"}[row["request_id"]]) for row in published(first, first_problem)]
    p = problem(twins(swapped))
    again = solve(p)
    assert valid(p, again)
    assert {k: v for k, v in again.power.items() if k[2] >= 1} == {
        (row["request_id"], row["port_id"], (datetime.fromisoformat(row["slot_start"]) - p.t0_time) // timedelta(minutes=15)):
        row["power_kw"] for row in swapped}


def test_published_schedule_is_replaced_when_new_one_is_better() -> None:
    first_problem = problem(twins())
    stale = published(solve(first_problem), first_problem)
    stale = [row for row in stale if row["request_id"] == "1"]
    p = problem(twins(stale))
    sol = solve(p)
    assert valid(p, sol)
    assert sol.shortfall["2"] <= 1e-6
    assert "kept_previous" not in sol.stage_ms
