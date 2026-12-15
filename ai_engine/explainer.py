"""Diễn giải lịch đã kiểm tra bằng số liệu của từng xe và từng slot."""

from collections import defaultdict
from dataclasses import dataclass, field
from itertools import groupby

from .normalizer import STEP, NormProblem, NormRequest, Solution, hour_slot
from .schemas import PortStatus, RequestResult
from .settings import COMMIT_EPS_KWH, EPS_KW, HOURLY_BLOCK_SLOTS, HOURLY_HOLD_SLOTS, is_leq, is_zero, snap


@dataclass(slots=True)
class _Usage:
    """Các tổng dùng chung để chỉ quét lịch một lần khi dựng toàn bộ kết quả."""
    rows: dict[str, dict[int, float]] = field(default_factory=lambda: defaultdict(dict))
    occupied: dict[tuple[str, int], str] = field(default_factory=dict)
    grid: dict[int, float] = field(default_factory=lambda: defaultdict(float))
    station: dict[tuple[str, int], float] = field(default_factory=lambda: defaultdict(float))


def _index(problem: NormProblem, solution: Solution) -> _Usage:
    """Lập chỉ mục lịch thưa đã qua validator."""
    usage = _Usage()
    for (rid, pid, t), kw in solution.power.items():
        if not is_leq(kw, 0, EPS_KW):
            usage.rows[rid][t] = kw
            usage.occupied[pid, t] = rid
            usage.grid[t] += kw
            usage.station[problem.ports[pid].station_id, t] += kw
    return usage


def _number(value: float) -> str:
    """Định dạng số theo cách ghi phần nghìn và phần lẻ tiếng Việt."""
    return f"{value:,.3f}".rstrip("0").rstrip(".").translate(str.maketrans(",.", ".,"))


def _intervals(problem: NormProblem, slots: list[int]) -> str:
    """Gộp các slot liền nhau, hiện ngày khi lịch đi qua nửa đêm."""
    fmt = "%H:%M" if (problem.t0_time + (slots[-1]+1)*STEP).date() == problem.t0_time.date() else "%d/%m %H:%M"
    spans = []
    for _, group in groupby(enumerate(slots), key=lambda pair: pair[1]-pair[0]):
        times = [t for _, t in group]
        start = problem.t0_time + times[0]*STEP
        stop = problem.t0_time + (times[-1]+1)*STEP
        spans.append(f"{start:{fmt}}-{stop:{fmt}}")
    return ", ".join(spans)


def _label(p: NormProblem, pid: str | None) -> str:
    port = p.ports.get(pid) if pid else None
    return port.label if port else str(pid)


def _reason(p: NormProblem, r: NormRequest, use: _Usage, slots: list[int], pid: str | None) -> str:
    if r.port_lost and not pid:
        lost_port = p.ports.get(r.locked_port_id) if r.locked_port_id else None
        if lost_port is not None and lost_port.status == PortStatus.OCCUPIED:
            return f"cổng khóa {_label(p, r.locked_port_id)} đang bị xe khác chiếm"
        return f"cổng khóa {_label(p, r.locked_port_id)} không hoạt động"
    if not r.candidate_ports:
        if any(
            p.ports[port_id].connector_type == r.connector_type and p.ports[port_id].status == PortStatus.OCCUPIED
            for port_id in p.stations[r.station_id].port_ids
        ):
            return "các cổng tương thích tại trạm đang bị xe khác chiếm"
        return "không có cổng hoạt động tương thích tại trạm"
    if not slots:
        return "không còn slot 15 phút trọn vẹn trong giờ đỗ và giờ mở cửa của kỳ lập lịch"
    limit = min(r.vehicle_max_kw, p.ports[pid].max_power_kw) if pid else r.feasible_max_kw
    candidates = (pid,) if pid else r.candidate_ports
    compatible = [p.ports[port] for port in candidates if is_leq(p.ports[port].min_power_kw, r.vehicle_max_kw, EPS_KW)]
    if not compatible:
        return f"công suất tối thiểu của cổng vượt mức xe nhận được ({_number(r.vehicle_max_kw)} kW)"
    quantum = min(port.min_power_kw for port in compatible) * p.dt
    gap = r.remaining_kwh - sum(use.rows[r.request_id].values()) * p.dt
    if not use.rows[r.request_id] and not is_leq(quantum, gap):
        return f"một slot cần ít nhất {_number(quantum)} kWh, vượt nhu cầu còn lại"
    if not use.rows[r.request_id] and all((port.port_id,t) in use.occupied for port in compatible for t in slots):
        return "các cổng tương thích đều đang cấp điện cho xe khác trong toàn bộ thời gian khả dụng"
    switch = p.ports[pid] if pid and p.ports[pid].control_type == "ON_OFF_SWITCH" else None
    if switch is not None and use.rows[r.request_id] and gap > 0 and not is_leq(switch.max_power_kw * p.dt, gap):
        step = switch.max_power_kw * p.dt
        return (f"cổng bật/tắt {_label(p, pid)} chỉ cấp theo bước {_number(switch.max_power_kw)} kW × 15 phút"
                f" ({_number(step)} kWh), không thể khớp chính xác nhu cầu còn lại nên để thiếu thay vì sạc dư")
    local = p.stations[r.station_id].station_power_kw
    for label, cap, loads in (("cụm", p.grid_limit_kw, use.grid), ("trạm", local, None)):
        for t in slots:
            if is_leq(limit, use.rows[r.request_id].get(t, 0), EPS_KW):
                continue
            load = loads.get(t, 0) if loads is not None else use.station.get((r.station_id, t), 0)
            if is_leq(cap, load, EPS_KW):
                at = p.t0_time + t*STEP
                return f"{label} chạm trần {_number(cap)} kW lúc {at:%H:%M} trước giờ rời"
    if not is_leq(r.remaining_kwh, len(slots)*p.dt*limit):
        return f"chỉ có {len(slots)} slot có thể sạc trong kỳ với công suất tối đa {_number(limit)} kW"
    return "lịch hiện tại chưa phân bổ đủ điện trong các slot khả dụng"


def _delay_text(p: NormProblem, r: NormRequest, use: _Usage, slots: list[int], ts: list[int], pid: str) -> str:
    earlier = [t for t in slots if t < ts[0]]
    if not earlier or ts[0] < p.first_mutable_slot or r.request_id in p.prior_on_slot:
        return ""
    start = p.t0_time + ts[0] * STEP
    buf = p.turnover_buffer_slots
    if all(
        any(
            use.occupied.get((pid, u), r.request_id) != r.request_id
            for u in range(max(0, t - buf), t + 1)
        )
        for t in earlier
    ):
        return f"; bắt đầu lúc {start:%H:%M} vì cổng {_label(p, pid)} đang cấp điện cho xe khác trước đó"
    local = p.stations[r.station_id].station_power_kw
    if all(is_leq(p.grid_limit_kw, use.grid.get(t, 0.0), EPS_KW)
           or is_leq(local, use.station.get((r.station_id, t), 0.0), EPS_KW) for t in earlier):
        return f"; bắt đầu lúc {start:%H:%M} vì trần trạm hoặc trần cụm đã dùng hết trước đó"
    if min(p.price[t] for t in ts) < min(p.price[t] for t in earlier):
        return f"; dời đến {start:%H:%M} vì giá điện từ lúc đó thấp hơn"
    return ""


def _fault(p: NormProblem, r: NormRequest) -> bool:
    """Cổng khóa hỏng hoặc trạm có cổng cùng đầu nối đang bảo trì/ngừng."""
    return r.port_lost or any(
        p.ports[pid].status != "ACTIVE" and p.ports[pid].connector_type == r.connector_type
        for pid in p.stations[r.station_id].port_ids)


def _commitment_text(p: NormProblem, r: NormRequest, use: _Usage, slots: list[int],
                     pid: str | None, allocated: float) -> tuple[str, bool]:
    """Câu về cam kết kWh (EV-N06) và cờ đã giữ đủ hay chưa."""
    if allocated + COMMIT_EPS_KWH >= r.commit_kwh:
        return f" Giữ đủ {_number(r.commit_kwh)} kWh đã cam kết khi xác nhận lịch.", True
    why = ("cổng hoặc trạm gặp sự cố" if _fault(p, r) else _reason(p, r, use, slots, pid))
    return (f" Không giữ được cam kết {_number(r.commit_kwh)} kWh (thiếu "
            f"{_number(r.commit_kwh - allocated)} kWh) vì {why}; đã báo khẩn cho người dùng.", False)


def _rounding_text(p: NormProblem, r: NormRequest, ts: list[int]) -> str:
    """Khối làm tròn theo giờ và giờ phải rời cổng."""
    if ts[0] < p.first_mutable_slot or r.request_id in p.prior_on_slot:
        return ""
    idle = -len(ts) % HOURLY_BLOCK_SLOTS
    if not hour_slot(p, ts[0]) or idle > HOURLY_HOLD_SLOTS:
        return " Chưa làm tròn được theo giờ vì cổng hoặc công suất trạm/cụm không còn trống."
    end = p.t0_time + (ts[-1] + 1 + idle) * STEP
    return (f" Khối làm tròn theo giờ {p.t0_time + ts[0] * STEP:%H:%M}-{end:%H:%M},"
            f" vui lòng rời cổng trước {end:%H:%M}.")


def _result(p: NormProblem, sol: Solution, rid: str, use: _Usage) -> RequestResult:
    """Dựng kết quả một xe từ chỉ mục lịch và dữ liệu snapshot."""
    src = p.source_requests.get(rid)
    delivered = src.energy_delivered_kwh if src else 0.0
    rows = use.rows.get(rid, {})
    allocated = snap(sum(rows.values())*p.dt)
    cost = sum(kw*p.dt*p.price[t] for t, kw in rows.items())
    committed: float | None = None
    met: bool | None = None
    if rid in p.skipped_results:
        allocated, missing = p.skipped_results[rid]
        text = (f"Xe đã nạp {_number(delivered)} kWh và không cần sạc thêm."
                if src and is_leq(src.energy_needed_kwh, delivered) else
                f"Phiên {src.status.value if src else rid} đã đóng, lịch cấp thêm 0 kWh.")
    else:
        r = p.requests[rid]
        missing = snap(sol.shortfall.get(rid, max(0.0, r.remaining_kwh - allocated)))
        pid = sol.assign.get(rid)
        slots = [t for t in r.active_slots if p.first_mutable_slot <= t < p.T]
        if rows:
            ts = sorted(rows)
            text = f"Cổng {_label(p, pid)} cấp {_number(allocated)} kWh trong {_intervals(p, ts)}"
            if r.port_lost and pid in r.replacement_ports:
                lost_port = p.ports.get(r.locked_port_id) if r.locked_port_id else None
                if lost_port is not None and lost_port.status == PortStatus.OCCUPIED:
                    text += f", thay cổng {_label(p, r.locked_port_id)} đang bị xe khác chiếm"
                else:
                    text += f", thay cổng {_label(p, r.locked_port_id)} không hoạt động"
            if src and src.previous_port_id and src.previous_port_id != pid:
                old = p.ports.get(src.previous_port_id)
                if old and old.status == PortStatus.OCCUPIED:
                    text += f", thay cổng {old.label} đang bị xe khác chiếm"
                elif old and old.status == "MAINTENANCE":
                    text += f", thay cổng {old.label} đang bảo trì"
            text += _delay_text(p, r, use, slots, ts, pid)
            cheapest = min((p.price[t] for t in slots), default=None)
            if cheapest is not None and all(p.price[t] == cheapest for t in ts):
                variable = any(p.price[t] > cheapest for t in slots)
                text += f", giá {'thấp nhất ' if variable else ''}{_number(cheapest)}đ/kWh"
        else:
            text = "Xe được cấp 0 kWh trong kỳ này"
        if not is_zero(delivered):
            text += f", giữ nguyên {_number(delivered)} kWh đã nạp"
        if not is_zero(missing):
            text += f". Còn thiếu {_number(missing)} kWh; {_reason(p, r, use, slots, pid)}."
        else:
            text += f", đủ nhu cầu trước giờ rời {r.departure_time:%H:%M}."
        if r.hourly_rounding and rows:
            text += _rounding_text(p, r, sorted(rows))
        if r.commit_kwh:
            committed = snap(r.commit_kwh)
            note, met = _commitment_text(p, r, use, slots, pid, allocated)
            text += note
    if src and src.current_soc_pct is not None and src.battery_capacity_kwh is not None:
        eta = src.eta if src.eta is not None else 1.0
        soc = min(100.0, src.current_soc_pct + 100 * (allocated*eta/src.battery_capacity_kwh))
    else:
        need = src.energy_needed_kwh if src else (p.requests[rid].remaining_kwh if rid in p.requests else 0)
        soc = min(100.0, 100*((allocated + delivered)/need)) if not is_zero(need) else 100.0
    return RequestResult(request_id=rid, allocated_kwh=allocated, shortfall_kwh=missing,
                         expected_soc=soc, estimated_cost_vnd=cost, explanation=text,
                         committed_kwh=committed, commitment_met=met)


def build_explanation(problem: NormProblem, solution: Solution, request_id: str) -> str:
    """Giải thích bằng tiếng Việt cho một yêu cầu trong snapshot."""
    return _result(problem, solution, request_id, _index(problem, solution)).explanation


def build_all_results(problem: NormProblem, solution: Solution) -> list[RequestResult]:
    """SOC = SOC tại snapshot + điện lưới cấp thêm × eta / dung lượng pin.

    eta là hiệu suất sạc Backend gửi kèm (thiếu thì coi là 1), khớp công thức
    energy_needed = (soc_target − soc_now)/100 × pin / eta, nên xe đủ nhu cầu đạt đúng soc_target.
    Khi thiếu dữ liệu pin, expected_soc là phần trăm đáp ứng nhu cầu toàn phiên:
    (đã nạp + cấp thêm) / nhu cầu, tối đa 100%; nhu cầu bằng 0 coi là 100%.
    """
    use = _index(problem, solution)
    return [_result(problem, solution, rid, use)
            for group in (problem.requests, problem.skipped_results) for rid in group]
