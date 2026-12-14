from __future__ import annotations

import re
from pathlib import Path

from backend.schedule_diff import TRIGGER_REASONS, UNKNOWN_REASON, reason_for
from backend.sessions import TRIGGERS

BACKEND = Path(__file__).resolve().parents[1]
CODE = re.compile(r"[\"']([A-Z][A-Z_]{3,})[\"']")


def calls(text: str, name: str):
    for match in re.finditer(re.escape(name) + r"\(", text):
        depth, start = 1, match.end()
        for index in range(start, len(text)):
            depth += {"(": 1, ")": -1}.get(text[index], 0)
            if depth == 0:
                yield text[start:index]
                break


def emitted_codes() -> set[str]:
    found = set(TRIGGERS.values())
    for path in BACKEND.rglob("*.py"):
        if "tests" in path.parts:
            continue
        text = path.read_text(encoding="utf-8")
        for args in calls(text, "enqueue_optimization"):
            found.update(code for code in CODE.findall(args) if code != "ACTIVE")
        found.update(re.findall(r"'([A-Z][A-Z_]{3,})', %s::jsonb", text))
        for match in re.finditer(r"trigger = (.+)", text):
            found.update(CODE.findall(match.group(1)))
    return found


def test_every_emitted_event_code_has_a_vietnamese_reason() -> None:
    codes = emitted_codes()
    assert {"NEW_BOOKING", "STATION_LOCKED", "STATION_FAULT", "SWEEP", "SESSION_STOPPED"} <= codes
    missing = sorted(codes - TRIGGER_REASONS.keys())
    assert not missing


def test_reason_never_shows_technical_code() -> None:
    for code in [*TRIGGER_REASONS, "SOMETHING_NEW"]:
        message = reason_for([code])["message"]
        assert code not in message
        assert "sự kiện" not in message
    assert reason_for(["SOMETHING_NEW"])["message"] == UNKNOWN_REASON


def test_duplicate_reasons_are_merged() -> None:
    message = reason_for(["LATE_CHECKIN", "LATE_ARRIVAL", "PERIODIC"])["message"]
    assert message == "có xe báo đến trễ; tối ưu lại định kỳ mỗi 15 phút"
