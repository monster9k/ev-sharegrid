"""Regression checks for the lexicographic MILP time budget."""

import json
from dataclasses import replace
from pathlib import Path

from ai_engine import optimizer_milp
from ai_engine.baselines import compute_kpi, solve_llf
from ai_engine.normalizer import normalize
from ai_engine.schemas import OptimizeRequest
from ai_engine.settings import EPS_KW, EPS_KWH
from ai_engine.validator import validate_solution


def _page20():
    path = Path(__file__).resolve().parents[1] / "samples" / "page20_input.json"
    return normalize(OptimizeRequest.model_validate(json.loads(path.read_text(encoding="utf-8"))))


def test_feasible_shortfall_tie_still_optimizes_cost_and_peak(monkeypatch):
    problem = _page20()
    seed = compute_kpi(problem, solve_llf(problem))
    assert seed.total_shortfall_kwh <= EPS_KWH
    solve_stage = optimizer_milp._solve_stage
    stages = []

    def first_stage_without_proof(model, budget, lp):
        result = solve_stage(model, budget, lp)
        stages.append(result)
        if len(stages) == 1:
            assert result == model.OPTIMAL
            return model.FEASIBLE
        return result

    monkeypatch.setattr(optimizer_milp, "_solve_stage", first_stage_without_proof)
    result = optimizer_milp.solve_milp(problem)
    kpi = compute_kpi(problem, result)
    assert len(stages) == 4
    assert result.algorithm == "MILP_MPC"
    assert result.status == "FEASIBLE"
    assert result.fallback_reason == "NONE"
    assert validate_solution(problem, result).ok
    assert kpi.total_shortfall_kwh <= seed.total_shortfall_kwh + EPS_KWH
    assert kpi.total_cost_vnd <= seed.total_cost_vnd + EPS_KWH
    assert kpi.peak_power_kw <= seed.peak_power_kw + EPS_KW


def test_budget_exhausted_after_first_stage_keeps_milp_incumbent(monkeypatch):
    problem = _page20()
    solve_stage, clock = optimizer_milp._solve_stage, optimizer_milp.perf_counter
    stages = []

    def finish_first_stage(model, budget, lp):
        result = solve_stage(model, budget, lp)
        assert result == model.OPTIMAL
        stages.append(result)
        return result

    monkeypatch.setattr(optimizer_milp, "_solve_stage", finish_first_stage)
    monkeypatch.setattr(optimizer_milp, "perf_counter", lambda: clock() + (60 if stages else 0))
    result = optimizer_milp.solve_milp(problem)
    assert len(stages) == 1
    assert result.algorithm == "MILP_MPC"
    assert result.status == "FEASIBLE"
    assert result.fallback_reason == "NONE"
    assert validate_solution(problem, result).ok
    seed = solve_llf(problem)
    assert sum(result.shortfall.values()) <= sum(seed.shortfall.values()) + EPS_KWH


def test_scip_stages_have_a_node_limit_so_small_runs_do_not_depend_on_the_clock(monkeypatch):
    from ai_engine import settings

    parameters = optimizer_milp.scip_parameters(42).splitlines()
    assert "randomization/randomseedshift = 42" in parameters
    assert f"limits/nodes = {settings.MILP_STAGE_NODE_LIMIT}" in parameters
    assert "presolving/maxrestarts = 0" in parameters
    assert not any(line.startswith("separating/") for line in parameters)
    station = optimizer_milp.scip_parameters(42, limit_root_cuts=True).splitlines()
    assert f"separating/maxroundsroot = {settings.MILP_ROOT_CUT_ROUNDS}" in station
    assert settings.MILP_STAGE_NODE_LIMIT == 200 and settings.MILP_ROOT_CUT_ROUNDS == 1

    monkeypatch.setattr(settings, "MILP_STAGE_NODE_LIMIT", 0)
    assert not any(line.startswith(("limits/nodes", "separating/", "presolving/"))
                   for line in optimizer_milp.scip_parameters(42, limit_root_cuts=True).splitlines())


def _every_stage_reported_as_cut(monkeypatch):
    solve_stage = optimizer_milp._solve_stage

    def cut(model, budget, lp):
        solve_stage(model, budget, lp)
        return model.FEASIBLE

    monkeypatch.setattr(optimizer_milp, "_solve_stage", cut)
    monkeypatch.setattr(optimizer_milp.settings, "MILP_STAGE_NODE_LIMIT", 10**9)


def test_strict_mode_drops_stages_stopped_by_the_clock_and_keeps_the_seed(monkeypatch):
    problem = _page20()
    _every_stage_reported_as_cut(monkeypatch)
    monkeypatch.setattr(optimizer_milp.settings, "MILP_DISCARD_TIME_CUT", True)

    result = optimizer_milp.solve_milp(problem)
    seed = solve_llf(problem)

    assert result.status == "FALLBACK"
    assert result.power == seed.power


def test_default_mode_keeps_an_improving_stage_stopped_by_the_clock(monkeypatch):
    problem = _page20()
    _every_stage_reported_as_cut(monkeypatch)

    result = optimizer_milp.solve_milp(problem)

    assert result.algorithm == "MILP_MPC"
    assert result.status == "FEASIBLE"


def _identical_requests(ids, energy=0.5):
    t0 = "2026-12-14T16:00:00+07:00"
    end = "2026-12-14T17:00:00+07:00"
    port = {"port_id": "1", "connector_type": "AC_HOME", "control_type": "ON_OFF_SWITCH",
            "min_power_kw": 1, "max_power_kw": 1, "status": "ACTIVE"}
    return normalize(OptimizeRequest.model_validate({
        "cluster_id": 1, "input_version": 1, "snapshot_time": t0, "slot_minutes": 15, "horizon_slots": 4,
        "grid_limit_kw": 5,
        "stations": [{"station_id": "1", "station_power_kw": 5, "open_time": t0, "close_time": end,
                      "ports": [port]}],
        "tariffs": [{"start_time": "00:00", "end_time": "24:00", "price_vnd_kwh": 2700}],
        "requests": [{"request_id": rid, "station_id": "1", "connector_type": "AC_HOME", "vehicle_max_kw": 1,
                      "arrival_time": t0, "departure_time": end, "energy_needed_kwh": energy,
                      "energy_delivered_kwh": 0, "priority_weight": 1, "status": "PENDING"} for rid in ids],
    }))


def test_identical_requests_take_shortfall_in_tie_break_order_without_changing_station_load():
    from ai_engine.normalizer import Solution
    from ai_engine.schemas import Algorithm, SolverStatus

    problem = replace(_identical_requests(("12", "9", "10")), turnover_buffer_slots=0)
    solution = Solution({"12": "1", "10": "1"}, {("12", "1", 0): 1.0, ("12", "1", 1): 1.0,
                                                 ("10", "1", 2): 1.0, ("10", "1", 3): 1.0},
                        SolverStatus.FEASIBLE, Algorithm.MASTER_LP, {"12": 0.0, "10": 0.0, "9": 0.5})

    ordered = optimizer_milp.order_interchangeable(problem, solution)

    assert ordered.shortfall == {"9": 0.0, "10": 0.0, "12": 0.5}
    assert sorted(ordered.power.values()) == sorted(solution.power.values())
    assert {t for (_, _, t) in ordered.power} == {0, 1, 2, 3}
    assert validate_solution(problem, ordered).ok
    assert optimizer_milp.order_interchangeable(problem, ordered) is ordered


def test_requests_that_differ_are_not_swapped():
    from ai_engine.normalizer import Solution
    from ai_engine.schemas import Algorithm, SolverStatus

    problem = _identical_requests(("12", "9"))
    problem = replace(problem, requests={**problem.requests,
                                         "12": replace(problem.requests["12"], remaining_kwh=0.25)})
    solution = Solution({"12": "1"}, {("12", "1", 0): 1.0}, SolverStatus.FEASIBLE, Algorithm.MASTER_LP,
                        {"12": 0.0, "9": 0.5})

    assert optimizer_milp.order_interchangeable(problem, solution) is solution
