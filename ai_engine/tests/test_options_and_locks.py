from __future__ import annotations

import json
from datetime import datetime, timedelta
from decimal import Decimal
from pathlib import Path
from typing import Any

import pytest
from fastapi.testclient import TestClient
from pydantic import ValidationError

from ai_engine import settings
from ai_engine.baselines import compute_kpi, solve_llf
from ai_engine.main import app
from ai_engine.normalizer import STEP, Solution, normalize
from ai_engine.optimizer_milp import solve, solve_lp, solve_master_lp, solve_milp
from ai_engine.options import compute_options
from ai_engine.schemas import (
    Algorithm,
    OptionKind,
    OptimizeRequest,
    OptionsRequest,
    SolverStatus,
)
from ai_engine.validator import validate_solution

T0 = datetime.fromisoformat("2026-12-16T17:00:00+07:00")
EVN_TOU = [
    {"start_time": "00:00", "end_time": "06:00", "price_vnd_kwh": 1620, "tariff_tier": "OFF_PEAK"},
    {"start_time": "06:00", "end_time": "17:30", "price_vnd_kwh": 2700, "tariff_tier": "NORMAL"},
    {"start_time": "17:30", "end_time": "22:30", "price_vnd_kwh": 4212, "tariff_tier": "PEAK"},
    {"start_time": "22:30", "end_time": "24:00", "price_vnd_kwh": 2700, "tariff_tier": "NORMAL"},
]
PAGE20 = Path(__file__).resolve().parents[1] / "samples/page20_input.json"


def _at(slot: int) -> str:
    return (T0 + slot * STEP).isoformat()


def _port(
    pid: str,
    code: str | None = None,
    kw: float = 22.0,
    status: str = "ACTIVE",
    control: str = "CONTINUOUS",
) -> dict[str, Any]:
    data: dict[str, Any] = {
        "port_id": pid,
        "connector_type": "CCS2",
        "control_type": control,
        "min_power_kw": kw if control == "ON_OFF_SWITCH" else 0.0,
        "max_power_kw": kw,
        "status": status,
    }
    if code is not None:
        data["port_code"] = code
    return data


def _snap(
    requests: list[dict[str, Any]],
    *,
    ports: list[dict[str, Any]] | None = None,
    station_kw: float = 100.0,
    grid_kw: float = 500.0,
    slots: int = 56,
    tariffs: list[dict[str, Any]] | None = None,
    previous_schedule: list[dict[str, Any]] | None = None,
    snapshot_time: str | None = None,
) -> dict[str, Any]:
    return {
        "cluster_id": "1",
        "input_version": 1,
        "snapshot_time": snapshot_time or T0.isoformat(),
        "slot_minutes": 15,
        "horizon_slots": slots,
        "grid_limit_kw": grid_kw,
        "time_budget_ms": 5000,
        "stations": [
            {
                "station_id": "10",
                "station_power_kw": station_kw,
                "open_time": _at(0),
                "close_time": _at(slots),
                "ports": ports or [_port("101", "P1"), _port("102", "P2")],
            }
        ],
        "tariffs": tariffs or EVN_TOU,
        "requests": requests,
        "previous_schedule": previous_schedule or [],
    }


def _car(
    rid: str,
    need: float,
    a: int,
    d: int,
    *,
    status: str = "PENDING",
    max_kw: float = 22.0,
    priority: float = 1.0,
    **extra: Any,
) -> dict[str, Any]:
    row: dict[str, Any] = {
        "request_id": rid,
        "station_id": "10",
        "connector_type": "CCS2",
        "vehicle_max_kw": max_kw,
        "arrival_time": _at(a),
        "departure_time": _at(d),
        "energy_needed_kwh": need,
        "energy_delivered_kwh": 0.0,
        "priority_weight": priority,
        "status": status,
        "battery_capacity_kwh": 60.0,
        "current_soc_pct": 20.0,
        "eta": 0.9,
    }
    row.update(extra)
    return row


def _has_ortools() -> bool:
    try:
        from ortools.linear_solver import pywraplp

        return pywraplp.Solver.CreateSolver("SCIP") is not None
    except (ImportError, OSError):
        return False


def _solvers() -> list:
    solvers = [solve_llf]
    if _has_ortools():
        solvers.extend([solve_milp, solve_lp, solve_master_lp, solve])
    return solvers


def test_options_ranking_ai_first_cheapest_and_decimal_sum() -> None:
    snap = _snap([], ports=[_port("101", "P1", 50.0)], station_kw=100.0, grid_kw=500.0, slots=48)
    body = OptionsRequest.model_validate(
        {
            "snapshot": snap,
            "request": {
                "station_id": "10",
                "connector_type": "CCS2",
                "arrival_time": _at(2),
                "departure_time": _at(40),
                "energy_needed_kwh": 24.82,
                "vehicle_max_kw": 50.0,
                "battery_capacity_kwh": 40.0,
                "current_soc_pct": 20.0,
                "eta": 0.9,
            },
            "custom_start": _at(10),
        }
    )
    resp = compute_options(body)
    assert len(resp.options) == 4
    assert resp.options[0].option_kind == OptionKind.AI_RECOMMENDED
    ai = resp.options[0]
    assert ai.available is True
    assert ai.shortfall_kwh == 0.0
    assert ai.charge_window_start == datetime.fromisoformat("2026-12-17T00:00:00+07:00")
    assert ai.charge_window_end == datetime.fromisoformat("2026-12-17T00:30:00+07:00")
    assert ai.port_code == "P1"
    assert all(slot.tariff_tier == "OFF_PEAK" for slot in ai.slots)
    assert ai.energy_cost_vnd == pytest.approx(40208.4, abs=0.05)
    for opt in resp.options:
        assert opt.available is True
        assert "AI chọn vậy" not in opt.explanation
        slot_sum = sum(Decimal(str(s.slot_cost_vnd)) for s in opt.slots)
        assert Decimal(str(opt.energy_cost_vnd)) == slot_sum
        assert ai.energy_cost_vnd <= opt.energy_cost_vnd + 1e-6
    others = resp.options[1:]
    for left, right in zip(others, others[1:]):
        assert (left.shortfall_kwh, left.energy_cost_vnd) <= (right.shortfall_kwh, right.energy_cost_vnd)


def test_options_congested_window_marked_unavailable_with_reason() -> None:
    blocker = _car(
        "EXIST",
        250.0,
        2,
        4,
        status="CONFIRMED",
        max_kw=500.0,
        committed_kwh=250.0,
        charge_window_start=_at(2),
        charge_window_end=_at(4),
        window_locked=True,
    )
    snap = _snap(
        [blocker],
        ports=[_port("101", "P1", 500.0), _port("102", "P2", 50.0)],
        station_kw=500.0,
        grid_kw=500.0,
        slots=48,
    )
    body = OptionsRequest.model_validate(
        {
            "snapshot": snap,
            "request": {
                "station_id": "10",
                "connector_type": "CCS2",
                "arrival_time": _at(2),
                "departure_time": _at(40),
                "energy_needed_kwh": 20.0,
                "vehicle_max_kw": 50.0,
            },
            "custom_start": _at(2),
        }
    )
    resp = compute_options(body)
    by_kind = {o.option_kind: o for o in resp.options}
    assert by_kind[OptionKind.AI_RECOMMENDED].available is True
    assert by_kind[OptionKind.CHARGE_NOW].available is False
    assert by_kind[OptionKind.CHARGE_NOW].unavailable_reason is not None
    assert "500 kW" in by_kind[OptionKind.CHARGE_NOW].unavailable_reason
    assert "17:30–18:00" in by_kind[OptionKind.CHARGE_NOW].unavailable_reason
    assert by_kind[OptionKind.CUSTOM].available is False
    assert "500 kW" in (by_kind[OptionKind.CUSTOM].unavailable_reason or "")
    assert by_kind[OptionKind.EARLIEST_FINISH].available is True
    assert by_kind[OptionKind.EARLIEST_FINISH].charge_window_start == datetime.fromisoformat(_at(4))


def test_options_respects_turnover_buffer_on_single_port() -> None:
    existing = _car(
        "OLD",
        11.0,
        2,
        4,
        status="CONFIRMED",
        max_kw=22.0,
        committed_kwh=11.0,
        charge_window_start=_at(2),
        charge_window_end=_at(4),
        window_locked=True,
    )
    snap = _snap([existing], ports=[_port("101", "P1", 22.0)], station_kw=50.0, grid_kw=100.0, slots=20)
    body = OptionsRequest.model_validate(
        {
            "snapshot": snap,
            "request": {
                "station_id": "10",
                "connector_type": "CCS2",
                "arrival_time": _at(4),
                "departure_time": _at(12),
                "energy_needed_kwh": 11.0,
                "vehicle_max_kw": 22.0,
            },
            "custom_start": _at(4),
        }
    )
    resp = compute_options(body)
    by_kind = {o.option_kind: o for o in resp.options}
    assert by_kind[OptionKind.CHARGE_NOW].available is False
    assert "đệm chuyển xe 15 phút" in (by_kind[OptionKind.CHARGE_NOW].unavailable_reason or "")
    assert by_kind[OptionKind.CUSTOM].available is False
    assert by_kind[OptionKind.EARLIEST_FINISH].available is True
    assert by_kind[OptionKind.EARLIEST_FINISH].charge_window_start == datetime.fromisoformat(_at(5))


def test_options_http_endpoint_and_exclude_request_id() -> None:
    existing = _car(
        "SELF",
        11.0,
        2,
        4,
        status="SCHEDULED",
        max_kw=22.0,
        charge_window_start=_at(2),
        charge_window_end=_at(4),
    )
    snap = _snap([existing], ports=[_port("101", "P1", 22.0)], station_kw=50.0, grid_kw=100.0, slots=20)
    client = TestClient(app)
    resp = client.post(
        "/ai/options",
        json={
            "snapshot": snap,
            "request": {
                "station": "10",
                "connector": "CCS2",
                "arrival": _at(2),
                "departure": _at(12),
                "energy_needed_kwh": 11.0,
                "max_kw": 22.0,
                "exclude_request_id": "SELF",
            },
        },
    )
    assert resp.status_code == 200, resp.text
    data = resp.json()
    assert len(data["options"]) == 3
    assert data["options"][0]["option_kind"] == "AI_RECOMMENDED"
    assert all(o["available"] for o in data["options"])
    bad = client.post(
        "/ai/options",
        json={
            "snapshot": snap,
            "request": {
                "station_id": "999",
                "connector_type": "CCS2",
                "arrival_time": _at(2),
                "departure_time": _at(12),
                "energy_needed_kwh": 11.0,
                "vehicle_max_kw": 22.0,
            },
        },
    )
    assert bad.status_code == 422
    assert client.get("/health").json()["turnover_buffer_slots"] == settings.TURNOVER_BUFFER_SLOTS


def test_options_occupied_port_unavailable() -> None:
    snap = _snap([], ports=[_port("101", "P1", 22.0, status="OCCUPIED")], slots=20)
    body = OptionsRequest.model_validate(
        {
            "snapshot": snap,
            "request": {
                "station_id": "10",
                "connector_type": "CCS2",
                "arrival_time": _at(2),
                "departure_time": _at(10),
                "energy_needed_kwh": 11.0,
                "vehicle_max_kw": 22.0,
            },
        }
    )
    resp = compute_options(body)
    assert all(not o.available for o in resp.options)
    assert "chiếm" in (resp.options[0].unavailable_reason or "")


def test_locked_window_schema_validation() -> None:
    with pytest.raises(ValidationError):
        OptimizeRequest.model_validate(_snap([_car("A", 5, 0, 8, window_locked=True)]))
    with pytest.raises(ValidationError):
        OptimizeRequest.model_validate(_snap([_car("A", 5, 2, 8, charge_window_start=_at(2))]))
    with pytest.raises(ValidationError):
        OptimizeRequest.model_validate(
            _snap([_car("A", 5, 2, 8, charge_window_start=_at(1), charge_window_end=_at(4), window_locked=True)])
        )
    with pytest.raises(ValidationError):
        OptimizeRequest.model_validate(
            _snap([_car("A", 5, 2, 8, charge_window_start=_at(5), charge_window_end=_at(4), window_locked=True)])
        )


def test_locked_window_kept_against_cheaper_slot_and_new_request() -> None:
    confirmed = _car(
        "CONF",
        11.0,
        2,
        40,
        status="CONFIRMED",
        priority=1.0,
        committed_kwh=11.0,
        option_kind="CHARGE_NOW",
        charge_window_start=_at(2),
        charge_window_end=_at(4),
        window_locked=True,
    )
    newcomer = _car("NEW", 11.0, 2, 4, status="PENDING", priority=5.0)
    data = _snap([confirmed, newcomer], ports=[_port("101", "P1", 22.0)], station_kw=22.0, grid_kw=22.0, slots=44)
    p = normalize(OptimizeRequest.model_validate(data))
    for solver in _solvers():
        sol = solver(p)
        report = validate_solution(p, sol, strict=sol.algorithm != Algorithm.LLF)
        assert report.ok, (solver.__name__, report.violations)
        conf_slots = sorted(t for (rid, _, t) in sol.power if rid == "CONF")
        assert conf_slots == [2, 3], (solver.__name__, conf_slots)
        assert sol.shortfall["CONF"] <= 1e-3


def test_locked_window_switches_port_when_original_port_occupied() -> None:
    confirmed = _car(
        "CONF",
        11.0,
        2,
        40,
        status="CONFIRMED",
        locked_port_id="101",
        committed_kwh=11.0,
        charge_window_start=_at(2),
        charge_window_end=_at(4),
        window_locked=True,
    )
    data = _snap(
        [confirmed],
        ports=[_port("101", "P1", 22.0, status="OCCUPIED"), _port("102", "P2", 22.0, status="ACTIVE")],
        station_kw=44.0,
        grid_kw=44.0,
        slots=44,
    )
    p = normalize(OptimizeRequest.model_validate(data))
    sol = solve(p) if _has_ortools() else solve_llf(p)
    assert validate_solution(p, sol).ok
    if _has_ortools():
        assert sol.assign["CONF"] == "102"
        conf_slots = sorted(t for (rid, _, t) in sol.power if rid == "CONF")
        assert conf_slots == [2, 3]
        assert sol.shortfall["CONF"] <= 1e-6


def test_turnover_buffer_respected_by_all_solvers() -> None:
    cars = [
        _car("A", 11.0, 0, 12, status="PENDING", max_kw=22.0),
        _car("B", 11.0, 0, 12, status="PENDING", max_kw=22.0),
        _car("C", 11.0, 0, 12, status="PENDING", max_kw=22.0),
    ]
    data = _snap(cars, ports=[_port("101", "P1", 22.0)], station_kw=22.0, grid_kw=22.0, slots=12)
    p = normalize(OptimizeRequest.model_validate(data))
    assert p.turnover_buffer_slots == 1
    for solver in _solvers():
        sol = solver(p)
        report = validate_solution(p, sol, strict=sol.algorithm != Algorithm.LLF)
        assert report.ok, (solver.__name__, report.violations)
        entries = sorted((t, rid) for (rid, pid, t) in sol.power if pid == "101")
        for (t1, r1), (t2, r2) in zip(entries, entries[1:]):
            if r1 != r2:
                assert t2 - t1 >= 2, (solver.__name__, entries)


def test_validator_detects_locked_window_and_turnover_buffer() -> None:
    cars = [
        _car("A", 5.5, 0, 8, status="CONFIRMED", charge_window_start=_at(0), charge_window_end=_at(2), window_locked=True),
        _car("B", 5.5, 0, 8, status="PENDING"),
    ]
    p = normalize(OptimizeRequest.model_validate(_snap(cars, ports=[_port("101", "P1", 22.0)], slots=8)))
    bad_window = Solution(
        {"A": "101"},
        {("A", "101", 3): 22.0},
        SolverStatus.FEASIBLE,
        Algorithm.MILP_MPC,
        {"A": 0.0, "B": 5.5},
    )
    report_w = validate_solution(p, bad_window)
    assert not report_w.ok
    assert "LOCKED_WINDOW" in {v.code for v in report_w.violations}

    bad_buffer = Solution(
        {"A": "101", "B": "101"},
        {("A", "101", 1): 22.0, ("B", "101", 2): 22.0},
        SolverStatus.FEASIBLE,
        Algorithm.MILP_MPC,
        {"A": 0.0, "B": 0.0},
    )
    report_b = validate_solution(p, bad_buffer)
    assert not report_b.ok
    assert "TURNOVER_BUFFER" in {v.code for v in report_b.violations}


@pytest.mark.parametrize("buf", [0, 1])
def test_page20_hand_example_with_and_without_turnover_buffer(monkeypatch: pytest.MonkeyPatch, buf: int) -> None:
    if not _has_ortools():
        pytest.skip("OR-Tools unavailable")
    monkeypatch.setattr(settings, "TURNOVER_BUFFER_SLOTS", buf)
    data = json.loads(PAGE20.read_bytes())
    p = normalize(OptimizeRequest.model_validate(data))
    sol = solve(p)
    report = validate_solution(p, sol, strict=True)
    assert report.ok, report.violations
    assert sum(sol.power.values()) * p.dt == pytest.approx(2.5)
    assert all(abs(v) <= 1e-6 for v in sol.shortfall.values())
    assert compute_kpi(p, sol).total_cost_vnd == pytest.approx(5500, abs=1)


def test_preferred_window_honored_before_confirm_and_flexible_on_conflict() -> None:
    chosen = _car(
        "USER1",
        11.0,
        2,
        40,
        status="PENDING",
        option_kind="CUSTOM",
        charge_window_start=_at(10),
        charge_window_end=_at(12),
        window_locked=False,
    )
    free_data = _snap([chosen], ports=[_port("101", "P1", 22.0)], station_kw=22.0, grid_kw=22.0, slots=44)
    p_free = normalize(OptimizeRequest.model_validate(free_data))
    for solver in _solvers():
        sol = solver(p_free)
        assert validate_solution(p_free, sol, strict=sol.algorithm != Algorithm.LLF).ok
        slots = sorted(t for (rid, _, t) in sol.power if rid == "USER1")
        assert slots == [10, 11], (solver.__name__, slots)

    blocker = _car(
        "CONF",
        11.0,
        10,
        12,
        status="CONFIRMED",
        priority=2.0,
        committed_kwh=11.0,
        charge_window_start=_at(10),
        charge_window_end=_at(12),
        window_locked=True,
    )
    busy_data = _snap([chosen, blocker], ports=[_port("101", "P1", 22.0)], station_kw=22.0, grid_kw=22.0, slots=44)
    p_busy = normalize(OptimizeRequest.model_validate(busy_data))
    for solver in _solvers():
        sol = solver(p_busy)
        assert validate_solution(p_busy, sol, strict=sol.algorithm != Algorithm.LLF).ok
        assert sol.shortfall["CONF"] <= 1e-3
        assert sol.shortfall["USER1"] <= 1e-3
        conf_slots = sorted(t for (rid, _, t) in sol.power if rid == "CONF")
        assert conf_slots == [10, 11]


def test_earliest_finish_beats_charge_now_with_faster_port() -> None:
    blocker = _car(
        "OLD",
        5.5,
        2,
        3,
        status="CONFIRMED",
        locked_port_id="102",
        committed_kwh=5.5,
        charge_window_start=_at(2),
        charge_window_end=_at(3),
        window_locked=True,
    )
    snap = _snap(
        [blocker],
        ports=[_port("101", "P1", 7.4), _port("102", "P2", 50.0)],
        station_kw=100.0,
        grid_kw=500.0,
        slots=20,
    )
    body = OptionsRequest.model_validate(
        {
            "snapshot": snap,
            "request": {
                "station_id": "10",
                "connector_type": "CCS2",
                "arrival_time": _at(2),
                "departure_time": _at(14),
                "energy_needed_kwh": 11.1,
                "vehicle_max_kw": 50.0,
            },
        }
    )
    resp = compute_options(body)
    by_kind = {o.option_kind: o for o in resp.options}
    assert by_kind[OptionKind.CHARGE_NOW].available is True
    assert by_kind[OptionKind.CHARGE_NOW].port_code == "P1"
    assert by_kind[OptionKind.CHARGE_NOW].charge_window_start == datetime.fromisoformat(_at(2))
    assert by_kind[OptionKind.CHARGE_NOW].charge_window_end == datetime.fromisoformat(_at(8))
    assert by_kind[OptionKind.EARLIEST_FINISH].available is True
    assert by_kind[OptionKind.EARLIEST_FINISH].port_code == "P2"
    assert by_kind[OptionKind.EARLIEST_FINISH].charge_window_start == datetime.fromisoformat(_at(4))
    assert by_kind[OptionKind.EARLIEST_FINISH].charge_window_end == datetime.fromisoformat(_at(5))
    assert by_kind[OptionKind.EARLIEST_FINISH].charge_window_end < by_kind[OptionKind.CHARGE_NOW].charge_window_end


def test_custom_start_outside_window_is_unavailable() -> None:
    snap = _snap([], ports=[_port("101", "P1", 22.0)], slots=20)
    body = OptionsRequest.model_validate(
        {
            "snapshot": snap,
            "request": {
                "station_id": "10",
                "connector_type": "CCS2",
                "arrival_time": _at(4),
                "departure_time": _at(10),
                "energy_needed_kwh": 11.0,
                "vehicle_max_kw": 22.0,
            },
            "custom_start": _at(2),
        }
    )
    resp = compute_options(body)
    by_kind = {o.option_kind: o for o in resp.options}
    assert by_kind[OptionKind.CUSTOM].available is False
    assert "ngoài khoảng đỗ" in (by_kind[OptionKind.CUSTOM].unavailable_reason or "")


def test_options_single_tariff_merges_duplicates_and_explains_same_price() -> None:
    snap = _snap([], ports=[_port("101", "P1", 50.0)], station_kw=100.0, grid_kw=500.0, slots=48)
    body = OptionsRequest.model_validate(
        {
            "snapshot": snap,
            "request": {
                "station_id": "10",
                "connector_type": "CCS2",
                "arrival_time": _at(4),
                "departure_time": _at(20),
                "energy_needed_kwh": 31.02,
                "vehicle_max_kw": 50.0,
                "battery_capacity_kwh": 60.0,
                "current_soc_pct": 25.0,
                "eta": 0.9,
            },
        }
    )
    resp = compute_options(body)
    by_kind = {o.option_kind: o for o in resp.options}
    ai = by_kind[OptionKind.AI_RECOMMENDED]
    charge_now = by_kind[OptionKind.CHARGE_NOW]
    earliest = by_kind[OptionKind.EARLIEST_FINISH]

    assert ai.duplicate_of is None
    assert ai.also_matches == [OptionKind.CHARGE_NOW, OptionKind.EARLIEST_FINISH]
    assert charge_now.duplicate_of == OptionKind.AI_RECOMMENDED
    assert charge_now.also_matches == []
    assert earliest.duplicate_of == OptionKind.AI_RECOMMENDED
    assert earliest.also_matches == []
    assert ai.charge_window_start == datetime.fromisoformat("2026-12-16T18:00:00+07:00")
    assert ai.charge_window_end == datetime.fromisoformat("2026-12-16T18:45:00+07:00")
    assert resp.same_price_note is not None
    assert "18:00–22:00" in resp.same_price_note
    assert "Cao điểm" in resp.same_price_note
    assert "4.212 đ/kWh" in resp.same_price_note
    assert "AI chọn vậy" not in resp.same_price_note


def test_options_across_multiple_tariffs_do_not_merge_distinct_options() -> None:
    blocker = _car(
        "OLD",
        5.5,
        2,
        3,
        status="CONFIRMED",
        locked_port_id="102",
        committed_kwh=5.5,
        charge_window_start=_at(2),
        charge_window_end=_at(3),
        window_locked=True,
    )
    snap = _snap(
        [blocker],
        ports=[_port("101", "P1", 7.4), _port("102", "P2", 50.0)],
        station_kw=100.0,
        grid_kw=500.0,
        slots=48,
    )
    body = OptionsRequest.model_validate(
        {
            "snapshot": snap,
            "request": {
                "station_id": "10",
                "connector_type": "CCS2",
                "arrival_time": _at(2),
                "departure_time": _at(40),
                "energy_needed_kwh": 11.1,
                "vehicle_max_kw": 50.0,
            },
        }
    )
    resp = compute_options(body)
    by_kind = {o.option_kind: o for o in resp.options}
    assert resp.same_price_note is None
    for kind in (OptionKind.AI_RECOMMENDED, OptionKind.CHARGE_NOW, OptionKind.EARLIEST_FINISH):
        assert by_kind[kind].available is True
        assert by_kind[kind].duplicate_of is None
        assert by_kind[kind].also_matches == []


def test_alternatives_suggest_cheaper_non_overlapping_windows_for_peak_parking() -> None:
    snap = _snap([], ports=[_port("101", "P1", 50.0)], station_kw=100.0, grid_kw=500.0, slots=96)
    body = OptionsRequest.model_validate(
        {
            "snapshot": snap,
            "request": {
                "station_id": "10",
                "connector_type": "CCS2",
                "arrival_time": _at(4),
                "departure_time": _at(20),
                "energy_needed_kwh": 31.02,
                "vehicle_max_kw": 50.0,
                "battery_capacity_kwh": 60.0,
                "current_soc_pct": 25.0,
                "eta": 0.9,
            },
        }
    )
    resp = compute_options(body)
    ai = next(o for o in resp.options if o.option_kind == OptionKind.AI_RECOMMENDED)
    alts = resp.alternatives
    assert 2 <= len(alts) <= 3
    for alt in alts:
        assert alt.departure_time - alt.arrival_time == timedelta(hours=4)
        assert alt.saving_vnd == pytest.approx(ai.energy_cost_vnd - alt.energy_cost_vnd, abs=1.0)
        assert alt.saving_vnd >= 10000 or alt.saving_ratio >= 0.10
    ordered = sorted(alts, key=lambda a: a.arrival_time)
    for left, right in zip(ordered, ordered[1:]):
        assert left.departure_time <= right.arrival_time
    best = alts[0]
    assert best.tariff_tier == "OFF_PEAK"
    assert best.unit_price_vnd == pytest.approx(1620.0)
    assert best.saving_vnd == pytest.approx(31.02 * (4212 - 1620), abs=1.0)


def test_alternatives_skip_closed_hours_and_full_cluster_cap() -> None:
    snap_closed = _snap([], ports=[_port("101", "P1", 50.0)], station_kw=100.0, grid_kw=500.0, slots=96)
    station_closed = snap_closed["stations"][0]
    station_closed.pop("open_time")
    station_closed.pop("close_time")
    station_closed["open_intervals"] = [
        {"start_time": _at(0), "end_time": _at(20)},
        {"start_time": _at(52), "end_time": _at(96)},
    ]
    resp_closed = compute_options(
        OptionsRequest.model_validate(
            {
                "snapshot": snap_closed,
                "request": {
                    "station_id": "10",
                    "connector_type": "CCS2",
                    "arrival_time": _at(4),
                    "departure_time": _at(20),
                    "energy_needed_kwh": 31.02,
                    "vehicle_max_kw": 50.0,
                },
            }
        )
    )
    assert resp_closed.alternatives
    closed_start = datetime.fromisoformat(_at(20))
    closed_end = datetime.fromisoformat(_at(52))
    for alt in resp_closed.alternatives:
        assert alt.departure_time <= closed_start or alt.arrival_time >= closed_end
        assert alt.tariff_tier != "OFF_PEAK"
    assert resp_closed.alternatives[0].arrival_time >= closed_end
    assert resp_closed.alternatives[0].unit_price_vnd == pytest.approx(2700.0)

    offpeak_blocker = _car(
        "BLK",
        300.0,
        28,
        52,
        status="CONFIRMED",
        locked_port_id="102",
        max_kw=50.0,
        committed_kwh=300.0,
        charge_window_start=_at(28),
        charge_window_end=_at(52),
        window_locked=True,
    )
    prev = [
        {"request_id": "BLK", "port_id": "102", "slot_start": _at(t), "power_kw": 50.0}
        for t in range(28, 52)
    ]
    snap_full = _snap(
        [offpeak_blocker],
        ports=[_port("101", "P1", 50.0), _port("102", "P2", 50.0)],
        station_kw=100.0,
        grid_kw=50.0,
        slots=96,
        previous_schedule=prev,
    )
    resp_full = compute_options(
        OptionsRequest.model_validate(
            {
                "snapshot": snap_full,
                "request": {
                    "station_id": "10",
                    "connector_type": "CCS2",
                    "arrival_time": _at(4),
                    "departure_time": _at(20),
                    "energy_needed_kwh": 31.02,
                    "vehicle_max_kw": 50.0,
                },
            }
        )
    )
    assert resp_full.alternatives
    for alt in resp_full.alternatives:
        assert alt.tariff_tier != "OFF_PEAK"
        assert alt.charge_window_end <= datetime.fromisoformat(_at(28)) or alt.charge_window_start >= datetime.fromisoformat(_at(52))


def test_alternatives_empty_when_current_window_already_cheapest() -> None:
    snap = _snap([], ports=[_port("101", "P1", 50.0)], station_kw=100.0, grid_kw=500.0, slots=96)
    resp = compute_options(
        OptionsRequest.model_validate(
            {
                "snapshot": snap,
                "request": {
                    "station_id": "10",
                    "connector_type": "CCS2",
                    "arrival_time": _at(28),
                    "departure_time": _at(44),
                    "energy_needed_kwh": 31.02,
                    "vehicle_max_kw": 50.0,
                },
            }
        )
    )
    assert resp.alternatives == []


def test_alternatives_respect_saving_thresholds(monkeypatch: pytest.MonkeyPatch) -> None:
    mild_tariffs = [
        {"start_time": "00:00", "end_time": "12:00", "price_vnd_kwh": 2600, "tariff_tier": "NORMAL"},
        {"start_time": "12:00", "end_time": "24:00", "price_vnd_kwh": 2700, "tariff_tier": "NORMAL"},
    ]
    snap = _snap([], ports=[_port("101", "P1", 50.0)], station_kw=100.0, grid_kw=500.0, slots=96, tariffs=mild_tariffs)
    resp = compute_options(
        OptionsRequest.model_validate(
            {
                "snapshot": snap,
                "request": {
                    "station_id": "10",
                    "connector_type": "CCS2",
                    "arrival_time": _at(4),
                    "departure_time": _at(20),
                    "energy_needed_kwh": 31.02,
                    "vehicle_max_kw": 50.0,
                },
            }
        )
    )
    assert resp.alternatives == []

    monkeypatch.setattr(settings, "ALT_MIN_SAVING_VND", 200000)
    monkeypatch.setattr(settings, "ALT_MIN_SAVING_RATIO", 0.90)
    snap_tou = _snap([], ports=[_port("101", "P1", 50.0)], station_kw=100.0, grid_kw=500.0, slots=96)
    resp_high_threshold = compute_options(
        OptionsRequest.model_validate(
            {
                "snapshot": snap_tou,
                "request": {
                    "station_id": "10",
                    "connector_type": "CCS2",
                    "arrival_time": _at(4),
                    "departure_time": _at(20),
                    "energy_needed_kwh": 31.02,
                    "vehicle_max_kw": 50.0,
                },
            }
        )
    )
    assert resp_high_threshold.alternatives == []



