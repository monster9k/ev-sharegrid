from __future__ import annotations

import os
from collections.abc import Mapping, Sequence
from datetime import datetime
from decimal import Decimal, ROUND_HALF_UP
from typing import Any

from backend.clock import SLOT, VN_TZ
from backend.money import dec, money


WHOLE_VND = Decimal("1")
BLOCK_MINUTES = Decimal("15")


def idle_grace_minutes() -> int:
    raw = os.getenv("IDLE_GRACE_MINUTES", "15")
    value = int(raw)
    if value < 0:
        raise ValueError("IDLE_GRACE_MINUTES phải không âm")
    return value


def idle_fee_rate() -> Decimal:
    raw = os.getenv("IDLE_FEE_RATE", "0.30")
    value = dec(raw)
    if value < 0:
        raise ValueError("IDLE_FEE_RATE phải không âm")
    return value


def quote_ttl_seconds() -> int:
    raw = os.getenv("QUOTE_TTL_SECONDS", "120")
    value = int(raw)
    if value < 1:
        raise ValueError("QUOTE_TTL_SECONDS phải dương")
    return value


def round_vnd(value: Any) -> Decimal:
    return dec(value).quantize(WHOLE_VND, rounding=ROUND_HALF_UP)


def compute_idle_fee(charge_fee_vnd: Any, overstay_minutes: Any) -> tuple[int, Decimal]:
    grace = Decimal(idle_grace_minutes())
    over = dec(overstay_minutes)
    billable = over - grace
    if billable <= 0:
        return 0, Decimal("0")
    quotient, remainder = divmod(billable, BLOCK_MINUTES)
    blocks = int(quotient) + (1 if remainder > 0 else 0)
    fee = round_vnd(Decimal(blocks) * idle_fee_rate() * dec(charge_fee_vnd))
    return blocks, fee


def policy_summary(charge_fee_vnd: Any) -> dict[str, Any]:
    rate = idle_fee_rate()
    per_block = round_vnd(rate * dec(charge_fee_vnd))
    return {
        "grace_minutes": idle_grace_minutes(),
        "rate": float(rate),
        "fee_per_block_vnd": float(per_block),
    }


def _iso_dt(value: Any) -> datetime:
    if isinstance(value, datetime):
        return value.astimezone(VN_TZ)
    return datetime.fromisoformat(str(value)).astimezone(VN_TZ)


def build_price_breakdown(slots: Sequence[Mapping[str, Any]]) -> tuple[list[dict[str, Any]], Decimal]:
    if not slots:
        return [], Decimal("0")
    groups: list[dict[str, Any]] = []
    total = Decimal("0")
    for slot in slots:
        start = _iso_dt(slot["slot_start"])
        end = _iso_dt(slot["slot_end"]) if slot.get("slot_end") is not None else start + SLOT
        tier = slot.get("tariff_tier")
        unit_price = money(slot["unit_price_vnd"])
        energy = dec(slot["energy_kwh"])
        cost = money(slot["slot_cost_vnd"])
        total += cost
        if (
            groups
            and groups[-1]["_end"] == start
            and groups[-1]["tariff_tier"] == tier
            and groups[-1]["_unit_price"] == unit_price
        ):
            groups[-1]["_end"] = end
            groups[-1]["_energy"] += energy
            groups[-1]["_cost"] += cost
        else:
            groups.append({
                "_start": start,
                "_end": end,
                "tariff_tier": tier,
                "_unit_price": unit_price,
                "_energy": energy,
                "_cost": cost,
            })
    result = [
        {
            "from": item["_start"].isoformat(),
            "to": item["_end"].isoformat(),
            "tariff_tier": item["tariff_tier"],
            "unit_price_vnd": float(item["_unit_price"]),
            "energy_kwh": round(float(item["_energy"]), 4),
            "cost_vnd": float(money(item["_cost"])),
        }
        for item in groups
    ]
    return result, money(total)
