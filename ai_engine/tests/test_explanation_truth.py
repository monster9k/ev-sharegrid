from __future__ import annotations

from ai_engine.schemas import OptimizeRequest
from ai_engine.service import evaluate

T0 = "2026-12-14T16:00:00+07:00"
END = "2026-12-14T18:00:00+07:00"


def snapshot(port: dict, requests: list[dict], station_kw: float = 10) -> OptimizeRequest:
    return OptimizeRequest.model_validate({
        "cluster_id": 1, "input_version": 1, "snapshot_time": T0, "slot_minutes": 15, "horizon_slots": 8,
        "grid_limit_kw": 10, "time_budget_ms": 5000,
        "stations": [{"station_id": "906", "station_power_kw": station_kw, "open_time": T0, "close_time": END,
                      "ports": [port]}],
        "tariffs": [{"start_time": "00:00", "end_time": "24:00", "price_vnd_kwh": 2700}],
        "requests": requests})


def request(rid: str, kwh: float, connector: str = "AC_HOME", vmax: float = 3.3) -> dict:
    return {"request_id": rid, "station_id": "906", "connector_type": connector, "vehicle_max_kw": vmax,
            "arrival_time": T0, "departure_time": END, "energy_needed_kwh": kwh, "energy_delivered_kwh": 0,
            "priority_weight": 1, "status": "PENDING"}


def explanations(body: OptimizeRequest) -> dict[str, str]:
    response = evaluate(body)
    return {r.request_id: r.explanation for r in response.request_results}


def test_on_off_port_says_step_cannot_match_need_exactly() -> None:
    port = {"port_id": "1004047", "port_code": "P1", "connector_type": "AC_HOME", "control_type": "ON_OFF_SWITCH",
            "min_power_kw": 1, "max_power_kw": 1, "status": "ACTIVE"}
    text = explanations(snapshot(port, [request("1", 1.8)]))["1"]
    assert "không thể khớp chính xác" in text
    assert "chỉ có" not in text
    assert "Cổng P1" in text
    assert "1004047" not in text


def test_explanation_names_port_code_and_says_why_start_is_delayed() -> None:
    port = {"port_id": "1004050", "port_code": "P3", "connector_type": "CCS2", "control_type": "CONTINUOUS",
            "min_power_kw": 0, "max_power_kw": 7.4, "status": "ACTIVE"}
    texts = explanations(snapshot(port, [request("1", 7.4, "CCS2", 7.4), request("2", 7.4, "CCS2", 7.4)]))
    assert all("Cổng P3" in text and "1004050" not in text for text in texts.values())
    assert sum("đang cấp điện cho xe khác" in text for text in texts.values()) == 1


def test_port_id_is_used_when_backend_sends_no_port_code() -> None:
    port = {"port_id": "7", "connector_type": "CCS2", "control_type": "CONTINUOUS",
            "min_power_kw": 0, "max_power_kw": 7.4, "status": "ACTIVE"}
    assert "Cổng 7 " in explanations(snapshot(port, [request("1", 3, "CCS2", 7.4)]))["1"]
