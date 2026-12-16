from __future__ import annotations

from collections import defaultdict
from dataclasses import dataclass, replace
from datetime import datetime
from decimal import Decimal, ROUND_HALF_UP
from math import ceil
from time import perf_counter

from . import settings
from .baselines import solve_llf
from .normalizer import STEP, NormProblem, iso_to_slot, natural_id, normalize
from .optimizer_milp import previous_plan
from .schemas import (
    AlternativeWindow,
    ControlType,
    OptionKind,
    OptionSlot,
    OptionsRequest,
    OptionsRequestInput,
    OptionsResponse,
    PortStatus,
    ScheduleOption,
)
from .settings import EPS_KW, EPS_KWH, is_leq, minimum_active_power, snap

_CENT = Decimal("0.01")
_SLOT_H = Decimal("0.25")
_TIER_LABELS = {
    "OFF_PEAK": "thấp điểm",
    "NORMAL": "bình thường",
    "PEAK": "cao điểm",
}
_TIER_TITLES = {
    "OFF_PEAK": "Thấp điểm",
    "NORMAL": "Bình thường",
    "PEAK": "Cao điểm",
}
_DEDUP_PRIORITY = (
    OptionKind.AI_RECOMMENDED,
    OptionKind.CHARGE_NOW,
    OptionKind.EARLIEST_FINISH,
)


def _dec(value: float | int | Decimal) -> Decimal:
    return value if isinstance(value, Decimal) else Decimal(str(value))


def _money(value: Decimal) -> Decimal:
    return value.quantize(_CENT, rounding=ROUND_HALF_UP)


def _fmt_num(value: float, digits: int = 2) -> str:
    return f"{value:,.{digits}f}".rstrip("0").rstrip(".").translate(str.maketrans(",.", ".,"))


def _fmt_vnd(value: Decimal | float) -> str:
    rounded = int(_dec(value).quantize(Decimal("1"), rounding=ROUND_HALF_UP))
    return f"{rounded:,}".replace(",", ".")


def _fmt_span(t0: datetime, start_slot: int, end_slot: int) -> str:
    s = t0 + start_slot * STEP
    e = t0 + end_slot * STEP
    if s.date() == e.date():
        return f"{s:%H:%M}–{e:%H:%M}"
    return f"{s:%d/%m %H:%M}–{e:%d/%m %H:%M}"


@dataclass(slots=True)
class _Residual:
    grid: list[float]
    station: dict[str, list[float]]
    port_blocked: dict[str, set[int]]
    buffer_slots: int

    @classmethod
    def build(cls, p: NormProblem, power: dict[tuple[str, str, int], float]) -> _Residual:
        grid = [p.grid_cap(t) for t in range(p.T)]
        station = {sid: [s.station_power_kw] * p.T for sid, s in p.stations.items()}
        buf = p.turnover_buffer_slots
        spans: dict[tuple[str, str], list[int]] = defaultdict(list)
        for (rid, pid, t), kw in power.items():
            if is_leq(kw, 0, EPS_KW):
                continue
            grid[t] = max(0.0, grid[t] - kw)
            sid = p.ports[pid].station_id
            station[sid][t] = max(0.0, station[sid][t] - kw)
            spans[rid, pid].append(t)
        blocked: dict[str, set[int]] = defaultdict(set)
        for (_, pid), ts in spans.items():
            lo = max(0, min(ts) - buf)
            hi = min(p.T, max(ts) + buf + 1)
            blocked[pid].update(range(lo, hi))
        for (rid, pid, t), kw in p.previous_schedule.items():
            if t < p.first_mutable_slot and not is_leq(kw, 0, EPS_KW):
                lo = max(0, t - buf)
                hi = min(p.T, t + buf + 1)
                blocked[pid].update(range(lo, hi))
        for r in p.requests.values():
            if r.locked_port_id and r.locked_window is not None:
                ws, we = r.locked_window
                lo = max(0, ws - buf)
                hi = min(p.T, we + buf)
                blocked[r.locked_port_id].update(range(lo, hi))
        return cls(grid, station, blocked, buf)


@dataclass(slots=True)
class _Candidate:
    port_id: str
    port_code: str
    profile: list[tuple[int, float]]
    slots: list[OptionSlot]
    start_slot: int
    end_slot: int
    energy_kwh: float
    shortfall_kwh: float
    cost_vnd: Decimal


def _tier_at(p: NormProblem, t: int) -> str:
    if t < len(p.tariff_tier):
        return p.tariff_tier[t]
    price = p.price[t]
    if price <= 1800:
        return "OFF_PEAK"
    if price >= 3500:
        return "PEAK"
    return "NORMAL"


def _build_candidate(
    p: NormProblem,
    req: OptionsRequestInput,
    port_id: str,
    profile: list[tuple[int, float]],
) -> _Candidate:
    port = p.ports[port_id]
    slots: list[OptionSlot] = []
    total_energy = Decimal("0")
    total_cost = Decimal("0.00")
    for t, kw in profile:
        energy_slot = _dec(kw) * _SLOT_H
        unit = _dec(p.price[t])
        slot_cost = _money(energy_slot * unit)
        total_energy += energy_slot
        total_cost += slot_cost
        slots.append(
            OptionSlot(
                slot_start=p.t0_time + t * STEP,
                power_kw=round(kw, 6),
                tariff_tier=_tier_at(p, t),
                unit_price_vnd=float(unit),
                slot_cost_vnd=float(slot_cost),
            )
        )
    energy_kwh = snap(float(total_energy))
    shortfall = snap(max(0.0, req.energy_needed_kwh - energy_kwh))
    return _Candidate(
        port_id=port_id,
        port_code=port.label,
        profile=profile,
        slots=slots,
        start_slot=profile[0][0],
        end_slot=profile[-1][0] + 1,
        energy_kwh=energy_kwh,
        shortfall_kwh=shortfall,
        cost_vnd=total_cost,
    )


def _slot_cap(
    p: NormProblem,
    res: _Residual,
    req: OptionsRequestInput,
    port_id: str,
    t: int,
) -> tuple[float, float]:
    port = p.ports[port_id]
    on_off = port.control_type == ControlType.ON_OFF_SWITCH
    floor = port.max_power_kw if on_off else minimum_active_power(port.min_power_kw, port.max_power_kw)
    cap = min(res.station[req.station_id][t], res.grid[t], req.vehicle_max_kw, port.max_power_kw)
    return floor, cap


def _simulate_max(
    p: NormProblem,
    res: _Residual,
    req: OptionsRequestInput,
    active_set: set[int],
    departure_slot: int,
    port_id: str,
    start_slot: int,
) -> _Candidate | None:
    port = p.ports[port_id]
    on_off = port.control_type == ControlType.ON_OFF_SWITCH
    blocked = res.port_blocked.get(port_id, set())
    need = req.energy_needed_kwh
    dt = p.dt
    profile: list[tuple[int, float]] = []
    t = start_slot
    stop = min(departure_slot, p.T)
    while t < stop and t in active_set and not is_leq(need, 0):
        if t in blocked:
            break
        floor, cap = _slot_cap(p, res, req, port_id, t)
        cap = min(cap, need / dt)
        if is_leq(cap, 0, EPS_KW) or not is_leq(floor, cap, EPS_KW):
            break
        kw = port.max_power_kw if on_off else max(floor, cap)
        if on_off and not is_leq(kw * dt, need, EPS_KWH):
            break
        profile.append((t, kw))
        need = max(0.0, need - kw * dt)
        t += 1
    if not profile:
        return None
    return _build_candidate(p, req, port_id, profile)


def _optimize_span_cost(
    p: NormProblem,
    res: _Residual,
    req: OptionsRequestInput,
    active_set: set[int],
    port_id: str,
    start_slot: int,
    end_slot: int,
) -> _Candidate | None:
    port = p.ports[port_id]
    if port.control_type == ControlType.ON_OFF_SWITCH or end_slot <= start_slot:
        return None
    blocked = res.port_blocked.get(port_id, set())
    dt = p.dt
    bounds: list[tuple[int, float, float]] = []
    min_sum = 0.0
    max_sum = 0.0
    for t in range(start_slot, end_slot):
        if t not in active_set or t in blocked:
            return None
        floor, cap = _slot_cap(p, res, req, port_id, t)
        if is_leq(cap, 0, EPS_KW) or not is_leq(floor, cap, EPS_KW):
            return None
        bounds.append((t, floor, cap))
        min_sum += floor * dt
        max_sum += cap * dt
    need = req.energy_needed_kwh
    if min_sum > need + EPS_KWH or max_sum + EPS_KWH < need:
        return None
    alloc = {t: floor for t, floor, _ in bounds}
    extra = max(0.0, need - min_sum)
    for t, floor, cap in sorted(bounds, key=lambda item: (p.price[item[0]], item[0])):
        if is_leq(extra, 0, EPS_KWH):
            break
        room = cap - floor
        add = min(room, extra / dt)
        alloc[t] += add
        extra = max(0.0, extra - add * dt)
    profile = [(t, alloc[t]) for t, _, _ in bounds]
    return _build_candidate(p, req, port_id, profile)


def _rank_ai(cand: _Candidate) -> tuple:
    return (round(cand.shortfall_kwh, 6), cand.cost_vnd, cand.end_slot, cand.start_slot, natural_id(cand.port_id))


def _rank_earliest(cand: _Candidate) -> tuple:
    return (round(cand.shortfall_kwh, 6), cand.end_slot, cand.cost_vnd, cand.start_slot, natural_id(cand.port_id))


def _expected_soc(req: OptionsRequestInput, energy_kwh: float) -> float | None:
    if req.current_soc_pct is None or not req.battery_capacity_kwh:
        return None
    eta = req.eta if req.eta is not None else 1.0
    soc = min(100.0, req.current_soc_pct + 100.0 * energy_kwh * eta / req.battery_capacity_kwh)
    return round(soc, 2)


def _diagnose_unavailable(
    p: NormProblem,
    res: _Residual,
    req: OptionsRequestInput,
    candidate_ports: list[str],
    active_set: set[int],
    arrival_slot: int,
    departure_slot: int,
    start_slot: int | None,
) -> str:
    station = p.stations[req.station_id]
    if not candidate_ports:
        matching = [
            p.ports[pid]
            for pid in station.port_ids
            if p.ports[pid].connector_type == req.connector_type
        ]
        if matching and all(port.status == PortStatus.OCCUPIED for port in matching):
            return f"Tất cả cổng {req.connector_type.value} tại trạm đang bị xe khác chiếm."
        if matching:
            return f"Tất cả cổng {req.connector_type.value} tại trạm đang bảo trì hoặc ngoại tuyến."
        return f"Trạm không có cổng {req.connector_type.value} hoạt động."
    if start_slot is not None:
        if start_slot < arrival_slot or start_slot >= departure_slot:
            return "Khung giờ đã chọn nằm ngoài khoảng đỗ xe."
        if start_slot < p.first_mutable_slot:
            return "Khung giờ bắt đầu đã qua hoặc đang diễn ra."
        if start_slot not in station.open_slots:
            return "Khung giờ đã chọn nằm ngoài giờ mở cửa của trạm."
    if not active_set:
        return "Không có slot 15 phút trọn vẹn trong khoảng đỗ và giờ mở cửa của trạm."
    max_port_kw = max(min(req.vehicle_max_kw, p.ports[pid].max_power_kw) for pid in candidate_ports)
    min_floor = min(
        p.ports[pid].max_power_kw
        if p.ports[pid].control_type == ControlType.ON_OFF_SWITCH
        else minimum_active_power(p.ports[pid].min_power_kw, p.ports[pid].max_power_kw)
        for pid in candidate_ports
    )
    est_slots = max(1, ceil(req.energy_needed_kwh / max(max_port_kw * p.dt, EPS_KWH) - 1e-9))
    win_start = start_slot if start_slot is not None else min(active_set)
    win_end = min(departure_slot, p.T, win_start + est_slots)
    span_label = _fmt_span(p.t0_time, win_start, max(win_start + 1, win_end))
    probe = [t for t in range(win_start, max(win_start + 1, win_end)) if t in active_set]
    if not probe:
        return f"Khung {span_label} nằm ngoài giờ mở cửa của trạm."
    for t in probe:
        if res.grid[t] + EPS_KW < min_floor:
            return f"Khung {span_label} đã kín trần cụm {_fmt_num(p.grid_limit_kw)} kW."
    for t in probe:
        if res.station[req.station_id][t] + EPS_KW < min_floor:
            return f"Khung {span_label} đã kín trần trạm {_fmt_num(station.station_power_kw)} kW."
    for t in probe:
        if all(t in res.port_blocked.get(pid, set()) for pid in candidate_ports):
            if res.buffer_slots > 0:
                return (
                    f"Khung {span_label} không còn cổng {req.connector_type.value} trống "
                    f"(đã gồm đệm chuyển xe {res.buffer_slots * 15} phút)."
                )
            return f"Khung {span_label} không còn cổng {req.connector_type.value} trống."
    total_grid = sum(min(res.grid[t], res.station[req.station_id][t], max_port_kw) * p.dt for t in probe)
    if total_grid + EPS_KWH < req.energy_needed_kwh:
        grid_tight = any(res.grid[t] < min(res.station[req.station_id][t], max_port_kw) - EPS_KW for t in probe)
        station_tight = any(res.station[req.station_id][t] < max_port_kw - EPS_KW for t in probe)
        if grid_tight:
            return f"Khung {span_label} đã kín trần cụm {_fmt_num(p.grid_limit_kw)} kW."
        if station_tight:
            return f"Khung {span_label} đã kín trần trạm {_fmt_num(station.station_power_kw)} kW."
    return f"Khung {span_label} không đủ thời gian nạp đủ {_fmt_num(req.energy_needed_kwh)} kWh trước giờ rời."


def _explain_available(
    p: NormProblem,
    kind: OptionKind,
    cand: _Candidate,
    reference_cost: Decimal | None,
) -> str:
    span = _fmt_span(p.t0_time, cand.start_slot, cand.end_slot)
    tiers = list(dict.fromkeys(_TIER_LABELS[s.tariff_tier] for s in cand.slots))
    prices = list(dict.fromkeys(_fmt_vnd(s.unit_price_vnd) for s in cand.slots))
    tariff_note = (
        f"{tiers[0]} {prices[0]} đ/kWh"
        if len(tiers) == 1 and len(prices) == 1
        else ", ".join(tiers)
    )
    need_note = (
        f"nạp đủ {_fmt_num(cand.energy_kwh)} kWh"
        if cand.shortfall_kwh <= EPS_KWH
        else f"nạp {_fmt_num(cand.energy_kwh)} kWh (còn thiếu {_fmt_num(cand.shortfall_kwh)} kWh)"
    )
    cost_note = f"{_fmt_vnd(cand.cost_vnd)} đ"
    if kind == OptionKind.AI_RECOMMENDED:
        text = f"Khung {span} tại cổng {cand.port_code} ({tariff_note}), {need_note}, chi phí {cost_note} — rẻ nhất trong khoảng đỗ"
        if reference_cost is not None and reference_cost > cand.cost_vnd + Decimal("1"):
            diff = reference_cost - cand.cost_vnd
            text += f" (tiết kiệm {_fmt_vnd(diff)} đ so với Sạc ngay)"
        return text + "."
    if kind == OptionKind.CHARGE_NOW:
        return f"Sạc ngay khi cắm khung {span} tại cổng {cand.port_code} ({tariff_note}), {need_note}, chi phí {cost_note}."
    if kind == OptionKind.EARLIEST_FINISH:
        end_str = (p.t0_time + cand.end_slot * STEP).strftime("%H:%M")
        peak_kw = max(s.power_kw for s in cand.slots)
        return (
            f"Hoàn tất sớm nhất lúc {end_str} (khung {span} tại cổng {cand.port_code}, "
            f"công suất tới {_fmt_num(peak_kw)} kW, {tariff_note}), {need_note}, chi phí {cost_note}."
        )
    return f"Khung tự chọn {span} tại cổng {cand.port_code} ({tariff_note}), {need_note}, chi phí {cost_note}."


def _to_option(
    p: NormProblem,
    req: OptionsRequestInput,
    kind: OptionKind,
    cand: _Candidate | None,
    *,
    available: bool,
    unavailable_reason: str | None = None,
    reference_cost: Decimal | None = None,
) -> ScheduleOption:
    if not available or cand is None:
        reason = unavailable_reason or "Khung giờ không còn đủ công suất hoặc cổng khả dụng."
        return ScheduleOption(
            option_kind=kind,
            charge_window_start=None,
            charge_window_end=None,
            port_id=None,
            port_code=None,
            slots=[],
            energy_kwh=0.0,
            expected_soc=_expected_soc(req, 0.0),
            shortfall_kwh=snap(req.energy_needed_kwh),
            energy_cost_vnd=0.0,
            available=False,
            unavailable_reason=reason,
            explanation=reason,
        )
    return ScheduleOption(
        option_kind=kind,
        charge_window_start=p.t0_time + cand.start_slot * STEP,
        charge_window_end=p.t0_time + cand.end_slot * STEP,
        port_id=cand.port_id,
        port_code=cand.port_code,
        slots=cand.slots,
        energy_kwh=cand.energy_kwh,
        expected_soc=_expected_soc(req, cand.energy_kwh),
        shortfall_kwh=cand.shortfall_kwh,
        energy_cost_vnd=float(cand.cost_vnd),
        available=True,
        unavailable_reason=None,
        explanation=_explain_available(p, kind, cand, reference_cost),
    )


def _theoretical_charge_now_cost(
    p: NormProblem,
    req: OptionsRequestInput,
    candidate_ports: list[str],
    active_slots: list[int],
) -> Decimal | None:
    if not candidate_ports or not active_slots or req.energy_needed_kwh <= EPS_KWH:
        return None
    station = p.stations[req.station_id]
    max_kw = min(
        req.vehicle_max_kw,
        station.station_power_kw,
        p.grid_limit_kw,
        max(p.ports[pid].max_power_kw for pid in candidate_ports),
    )
    if max_kw <= EPS_KW:
        return None
    need = _dec(req.energy_needed_kwh)
    cost = Decimal("0.00")
    for t in active_slots:
        if need <= Decimal("0"):
            break
        energy = min(need, _dec(max_kw) * _SLOT_H)
        cost += _money(energy * _dec(p.price[t]))
        need -= energy
    return cost


def _empty_max_energy(
    p: NormProblem,
    req: OptionsRequestInput,
    candidate_ports: list[str],
    active_slots: list[int],
) -> float:
    if not candidate_ports or not active_slots:
        return 0.0
    station = p.stations[req.station_id]
    best = 0.0
    runs: list[list[int]] = []
    for t in active_slots:
        if runs and runs[-1][-1] + 1 == t:
            runs[-1].append(t)
        else:
            runs.append([t])
    for pid in candidate_ports:
        port = p.ports[pid]
        on_off = port.control_type == ControlType.ON_OFF_SWITCH
        kw = min(req.vehicle_max_kw, port.max_power_kw, station.station_power_kw, p.grid_limit_kw)
        if on_off and kw + EPS_KW < port.max_power_kw:
            continue
        for run in runs:
            if on_off:
                step = port.max_power_kw * p.dt
                delivered = min(len(run), int((req.energy_needed_kwh + EPS_KWH) // step)) * step
            else:
                delivered = min(req.energy_needed_kwh, len(run) * kw * p.dt)
            if delivered > best:
                best = delivered
    return best


def _option_signature(opt: ScheduleOption) -> tuple[str, tuple[tuple[datetime, float], ...]] | None:
    if not opt.available or opt.port_id is None or not opt.slots:
        return None
    return (
        opt.port_id,
        tuple((slot.slot_start, round(slot.power_kw, 4)) for slot in opt.slots),
    )


def _mark_duplicate_options(options_by_kind: dict[OptionKind, ScheduleOption]) -> None:
    seen: dict[tuple[str, tuple[tuple[datetime, float], ...]], OptionKind] = {}
    for kind in _DEDUP_PRIORITY:
        opt = options_by_kind.get(kind)
        if opt is None:
            continue
        sig = _option_signature(opt)
        if sig is None:
            continue
        primary_kind = seen.get(sig)
        if primary_kind is None:
            seen[sig] = kind
        else:
            primary_opt = options_by_kind[primary_kind]
            if kind not in primary_opt.also_matches:
                primary_opt.also_matches.append(kind)
            opt.duplicate_of = primary_kind


def _build_same_price_note(
    p: NormProblem,
    active_slots: list[int],
    first_allowed: int,
    best_ai: _Candidate | None,
) -> str | None:
    if not active_slots or best_ai is None or best_ai.energy_kwh <= EPS_KWH:
        return None
    price_keys = {(_tier_at(p, t), _money(_dec(p.price[t]))) for t in active_slots}
    if len(price_keys) != 1:
        return None
    tier, unit_price = next(iter(price_keys))
    span = _fmt_span(p.t0_time, active_slots[0], active_slots[-1] + 1)
    tier_title = _TIER_TITLES.get(tier, tier)
    price_str = _fmt_vnd(unit_price)
    if best_ai.start_slot == first_allowed:
        return (
            f"Khung {span} cùng giá {tier_title} {price_str} đ/kWh nên giờ bắt đầu không làm đổi chi phí; "
            "lịch bắt đầu ngay để xong sớm."
        )
    return (
        f"Khung {span} cùng giá {tier_title} {price_str} đ/kWh nên giờ bắt đầu không làm đổi chi phí; "
        "lịch được xếp ở khung sớm nhất còn công suất để xong sớm."
    )


def _candidate_tariff_meta(cand: _Candidate) -> tuple[str, float, str]:
    kwh_by_tier: dict[str, Decimal] = defaultdict(lambda: Decimal("0"))
    for slot in cand.slots:
        kwh_by_tier[slot.tariff_tier] += _dec(slot.power_kw) * _SLOT_H
    primary_tier = max(kwh_by_tier.items(), key=lambda item: (item[1], item[0]))[0]
    unique_pairs = list(dict.fromkeys((s.tariff_tier, _money(_dec(s.unit_price_vnd))) for s in cand.slots))
    if len(unique_pairs) == 1:
        tier, unit_price = unique_pairs[0]
        summary = f"{_TIER_TITLES.get(tier, tier)} {_fmt_vnd(unit_price)} đ/kWh"
        return primary_tier, float(unit_price), summary
    avg_unit = _money(cand.cost_vnd / _dec(cand.energy_kwh)) if cand.energy_kwh > EPS_KWH else Decimal("0.00")
    tier_names = list(dict.fromkeys(_TIER_TITLES.get(s.tariff_tier, s.tariff_tier) for s in cand.slots))
    return primary_tier, float(avg_unit), " · ".join(tier_names)


def _find_cheaper_alternatives(
    p: NormProblem,
    res: _Residual,
    req: OptionsRequestInput,
    candidate_ports: list[str],
    arrival_slot: int,
    departure_slot: int,
    best_ai: _Candidate | None,
) -> list[AlternativeWindow]:
    if not candidate_ports or best_ai is None or best_ai.energy_kwh <= EPS_KWH or best_ai.cost_vnd <= Decimal("0"):
        return []
    duration_slots = departure_slot - arrival_slot
    if duration_slots <= 0 or p.first_mutable_slot + duration_slots > p.T:
        return []
    station = p.stations[req.station_id]
    open_future = [t for t in station.open_slots if p.first_mutable_slot <= t < p.T]
    open_set = set(open_future)
    if not open_future:
        return []

    max_shortfall = best_ai.shortfall_kwh + EPS_KWH
    tariff_drops = [t for t in open_future if t > p.first_mutable_slot and p.price[t] < p.price[t - 1]]
    cands_by_start: dict[int, list[_Candidate]] = defaultdict(list)

    for pid in candidate_ports:
        port = p.ports[pid]
        for s in open_future:
            cand = _simulate_max(p, res, req, open_set, p.T, pid, s)
            if cand is None or cand.energy_kwh <= EPS_KWH:
                continue
            if cand.shortfall_kwh <= max_shortfall and cand.end_slot - s <= duration_slots:
                cands_by_start[s].append(cand)
            if port.control_type == ControlType.CONTINUOUS and cand.shortfall_kwh <= EPS_KWH:
                prices_in = {p.price[t] for t, _ in cand.profile}
                if len(prices_in) > 1 and cand.end_slot - s <= duration_slots:
                    opt_same = _optimize_span_cost(p, res, req, open_set, pid, s, cand.end_slot)
                    if opt_same is not None and opt_same.shortfall_kwh <= max_shortfall:
                        cands_by_start[s].append(opt_same)
                for drop in tariff_drops:
                    if s < drop < min(p.T, s + duration_slots):
                        target_end = min(p.T, s + duration_slots, drop + len(cand.profile))
                        if target_end > cand.end_slot:
                            opt_ext = _optimize_span_cost(p, res, req, open_set, pid, s, target_end)
                            if opt_ext is not None and opt_ext.shortfall_kwh <= max_shortfall:
                                cands_by_start[s].append(opt_ext)

    if not cands_by_start:
        return []

    min_saving_vnd = _dec(settings.ALT_MIN_SAVING_VND)
    min_saving_ratio = settings.ALT_MIN_SAVING_RATIO
    max_suggestions = settings.ALT_MAX_SUGGESTIONS

    ranked: list[tuple[int, int, _Candidate, Decimal, float]] = []
    for alt_arr in range(p.first_mutable_slot, p.T - duration_slots + 1):
        if alt_arr == arrival_slot:
            continue
        alt_dep = alt_arr + duration_slots
        if not all(t in open_set for t in range(alt_arr, alt_dep)):
            continue
        window_cands = [
            c
            for s in range(alt_arr, alt_dep)
            for c in cands_by_start.get(s, ())
            if c.end_slot <= alt_dep
        ]
        if not window_cands:
            continue
        best_cand = min(window_cands, key=_rank_ai)
        saving_vnd = _money(best_ai.cost_vnd - best_cand.cost_vnd)
        if saving_vnd < Decimal("1"):
            continue
        saving_ratio = min(1.0, float(saving_vnd / best_ai.cost_vnd))
        if saving_vnd < min_saving_vnd and saving_ratio < min_saving_ratio:
            continue
        ranked.append((alt_arr, alt_dep, best_cand, saving_vnd, saving_ratio))

    if not ranked:
        return []

    ranked.sort(
        key=lambda item: (
            item[2].cost_vnd,
            item[2].start_slot - item[0],
            abs(item[0] - arrival_slot),
            item[0],
        )
    )

    chosen: list[tuple[int, int, _Candidate, Decimal, float]] = []
    for item in ranked:
        alt_arr, alt_dep = item[0], item[1]
        if any(alt_arr < existing[1] and existing[0] < alt_dep for existing in chosen):
            continue
        chosen.append(item)
        if len(chosen) >= max_suggestions:
            break

    chosen.sort(key=lambda item: (item[2].cost_vnd, item[0]))

    alternatives: list[AlternativeWindow] = []
    for alt_arr, alt_dep, cand, saving_vnd, saving_ratio in chosen:
        primary_tier, unit_price_vnd, tariff_summary = _candidate_tariff_meta(cand)
        alternatives.append(
            AlternativeWindow(
                arrival_time=p.t0_time + alt_arr * STEP,
                departure_time=p.t0_time + alt_dep * STEP,
                charge_window_start=p.t0_time + cand.start_slot * STEP,
                charge_window_end=p.t0_time + cand.end_slot * STEP,
                port_id=cand.port_id,
                port_code=cand.port_code,
                energy_kwh=cand.energy_kwh,
                energy_cost_vnd=float(cand.cost_vnd),
                saving_vnd=float(saving_vnd),
                saving_ratio=round(saving_ratio, 4),
                tariff_tier=primary_tier,
                unit_price_vnd=unit_price_vnd,
                tariff_summary=tariff_summary,
            )
        )
    return alternatives


def compute_options(body: OptionsRequest) -> OptionsResponse:
    start = perf_counter()
    snapshot = body.snapshot
    req = body.request
    if req.exclude_request_id is not None:
        excluded = req.exclude_request_id
        snapshot = snapshot.model_copy(
            update={
                "requests": [r for r in snapshot.requests if r.request_id != excluded],
                "previous_schedule": [s for s in snapshot.previous_schedule if s.request_id != excluded],
            }
        )
    base = normalize(snapshot)
    if not base.requests:
        power: dict[tuple[str, str, int], float] = {}
    else:
        existing_ids = {rid for rid, _, _ in base.previous_schedule}
        plan = previous_plan(base) if set(base.requests).issubset(existing_ids) else None
        if plan is not None:
            power = plan.power
        else:
            budget = max(1, min(snapshot.time_budget_ms, settings.FEASIBILITY_TIME_BUDGET_MS))
            power = solve_llf(replace(base, time_budget_ms=budget)).power
    res = _Residual.build(base, power)
    station = base.stations[req.station_id]
    arrival_slot = max(0, min(base.T, iso_to_slot(req.arrival_time, base.t0_time, "ceil")))
    departure_slot = max(0, min(base.T, iso_to_slot(req.departure_time, base.t0_time, "floor")))
    first_allowed = max(arrival_slot, base.first_mutable_slot)
    active_slots = [t for t in station.open_slots if first_allowed <= t < departure_slot]
    active_set = set(active_slots)
    candidate_ports = sorted(
        (
            pid
            for pid in station.port_ids
            if base.ports[pid].status == PortStatus.ACTIVE
            and base.ports[pid].connector_type == req.connector_type
        ),
        key=natural_id,
    )
    empty_cap = _empty_max_energy(base, req, candidate_ports, active_slots)
    acceptable_shortfall = max(0.0, req.energy_needed_kwh - empty_cap)

    all_candidates: list[_Candidate] = []
    by_start: dict[int, list[_Candidate]] = defaultdict(list)
    tariff_drops = [t for t in active_slots if t > first_allowed and base.price[t] < base.price[t - 1]]
    for pid in candidate_ports:
        port = base.ports[pid]
        for s in active_slots:
            cand = _simulate_max(base, res, req, active_set, departure_slot, pid, s)
            if cand is None:
                continue
            all_candidates.append(cand)
            by_start[s].append(cand)
            if port.control_type == ControlType.CONTINUOUS and cand.shortfall_kwh <= EPS_KWH:
                prices_in = {base.price[t] for t, _ in cand.profile}
                if len(prices_in) > 1:
                    opt_same = _optimize_span_cost(base, res, req, active_set, pid, s, cand.end_slot)
                    if opt_same is not None:
                        all_candidates.append(opt_same)
                for drop in tariff_drops:
                    if s < drop < departure_slot:
                        target_end = min(departure_slot, base.T, drop + len(cand.profile))
                        if target_end > cand.end_slot:
                            opt_ext = _optimize_span_cost(base, res, req, active_set, pid, s, target_end)
                            if opt_ext is not None:
                                all_candidates.append(opt_ext)

    full_candidates = [c for c in all_candidates if c.shortfall_kwh <= acceptable_shortfall + EPS_KWH]
    any_full = bool(full_candidates)

    best_ai = min(full_candidates, key=_rank_ai) if any_full else (
        min(all_candidates, key=_rank_ai) if all_candidates else None
    )
    best_earliest = min(full_candidates, key=_rank_earliest) if any_full else (
        min(all_candidates, key=_rank_earliest) if all_candidates else None
    )

    now_cands = by_start.get(first_allowed, [])
    best_now = min(now_cands, key=_rank_ai) if now_cands else None
    now_ok = best_now is not None and (
        best_now.shortfall_kwh <= acceptable_shortfall + EPS_KWH
        or (not any_full and best_now.energy_kwh > EPS_KWH)
    )

    reference_cost = (
        best_now.cost_vnd
        if now_ok and best_now is not None and best_now.shortfall_kwh <= acceptable_shortfall + EPS_KWH
        else _theoretical_charge_now_cost(base, req, candidate_ports, active_slots)
    )

    ai_ok = best_ai is not None and best_ai.energy_kwh > EPS_KWH
    earliest_ok = best_earliest is not None and best_earliest.energy_kwh > EPS_KWH

    ai_option = _to_option(
        base,
        req,
        OptionKind.AI_RECOMMENDED,
        best_ai,
        available=ai_ok,
        unavailable_reason=None
        if ai_ok
        else _diagnose_unavailable(base, res, req, candidate_ports, active_set, arrival_slot, departure_slot, None),
        reference_cost=reference_cost,
    )
    charge_now_option = _to_option(
        base,
        req,
        OptionKind.CHARGE_NOW,
        best_now if now_ok else None,
        available=now_ok,
        unavailable_reason=None
        if now_ok
        else _diagnose_unavailable(
            base, res, req, candidate_ports, active_set, arrival_slot, departure_slot, first_allowed
        ),
        reference_cost=reference_cost,
    )
    earliest_option = _to_option(
        base,
        req,
        OptionKind.EARLIEST_FINISH,
        best_earliest if earliest_ok else None,
        available=earliest_ok,
        unavailable_reason=None
        if earliest_ok
        else _diagnose_unavailable(base, res, req, candidate_ports, active_set, arrival_slot, departure_slot, None),
        reference_cost=reference_cost,
    )

    _mark_duplicate_options(
        {
            OptionKind.AI_RECOMMENDED: ai_option,
            OptionKind.CHARGE_NOW: charge_now_option,
            OptionKind.EARLIEST_FINISH: earliest_option,
        }
    )
    same_price_note = _build_same_price_note(base, active_slots, first_allowed, best_ai)

    others: list[ScheduleOption] = [charge_now_option, earliest_option]

    if body.custom_start is not None:
        custom_slot = iso_to_slot(body.custom_start, base.t0_time, "floor")
        custom_cands = by_start.get(custom_slot, []) if custom_slot in active_set else []
        best_custom = min(custom_cands, key=_rank_ai) if custom_cands else None
        custom_ok = best_custom is not None and (
            best_custom.shortfall_kwh <= acceptable_shortfall + EPS_KWH
            or (not any_full and best_custom.energy_kwh > EPS_KWH)
        )
        others.append(
            _to_option(
                base,
                req,
                OptionKind.CUSTOM,
                best_custom if custom_ok else None,
                available=custom_ok,
                unavailable_reason=None
                if custom_ok
                else _diagnose_unavailable(
                    base, res, req, candidate_ports, active_set, arrival_slot, departure_slot, custom_slot
                ),
                reference_cost=reference_cost,
            )
        )

    kind_order = {
        OptionKind.CHARGE_NOW: 0,
        OptionKind.EARLIEST_FINISH: 1,
        OptionKind.CUSTOM: 2,
    }
    max_dt = datetime.max.replace(tzinfo=base.t0_time.tzinfo)
    others.sort(
        key=lambda opt: (
            not opt.available,
            round(opt.shortfall_kwh, 6),
            opt.energy_cost_vnd,
            opt.charge_window_end or max_dt,
            kind_order[opt.option_kind],
        )
    )
    alternatives = _find_cheaper_alternatives(
        base,
        res,
        req,
        candidate_ports,
        arrival_slot,
        departure_slot,
        best_ai if ai_ok else None,
    )
    return OptionsResponse(
        options=[ai_option, *others],
        reference_cost_vnd=float(reference_cost) if reference_cost is not None else None,
        same_price_note=same_price_note,
        alternatives=alternatives,
        solve_ms=(perf_counter() - start) * 1000,
    )
