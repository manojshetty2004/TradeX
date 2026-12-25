"""Immutable, auditable allocation policy by risk type and tenure."""

from dataclasses import dataclass
from enum import Enum
from types import MappingProxyType
from typing import Mapping

from app.models.request import RiskType


class TenureBand(str, Enum):
    SHORT = "short"
    MEDIUM = "medium"
    LONG = "long"
    VERY_LONG = "very_long"


def tenure_band(years: int) -> TenureBand:
    if years <= 2:
        return TenureBand.SHORT
    if years <= 4:
        return TenureBand.MEDIUM
    if years <= 9:
        return TenureBand.LONG
    return TenureBand.VERY_LONG


@dataclass(frozen=True)
class Plan:
    allocation: Mapping[str, int]
    expected_return: str
    rationale: str


@dataclass(frozen=True)
class StrategyConfig:
    name: str
    next_agent: str
    plans: Mapping[TenureBand, Plan]


def _low(mutual_funds: int, etfs: int, debt_funds: int, expected_return: str, rationale: str) -> Plan:
    allocation = {"mutual_funds": mutual_funds, "etfs": etfs, "debt_funds": debt_funds}
    return Plan(MappingProxyType(allocation), expected_return, rationale)


def _growth(stocks: int, etfs: int, cash: int, expected_return: str, rationale: str) -> Plan:
    allocation = {"stocks": stocks, "etfs": etfs, "cash": cash}
    return Plan(MappingProxyType(allocation), expected_return, rationale)


STRATEGIES: Mapping[RiskType, StrategyConfig] = MappingProxyType({
    RiskType.LOW: StrategyConfig(
        name="Conservative",
        next_agent="portfolio_agent",
        plans=MappingProxyType({
            TenureBand.SHORT: _low(30, 10, 60, "5-7%", "Most of the money stays in debt funds because there is little time to recover from a fall."),
            TenureBand.MEDIUM: _low(50, 20, 30, "7-9%", "Funds and debt are balanced to allow some growth while limiting swings."),
            TenureBand.LONG: _low(60, 25, 15, "8-10%", "A longer horizon allows more in funds, with debt as a cushion."),
            TenureBand.VERY_LONG: _low(60, 30, 10, "9-11%", "There is time to ride out market falls, so only a small debt cushion is kept."),
        }),
    ),
    RiskType.MEDIUM_HIGH: StrategyConfig(
        name="Growth",
        next_agent="research_agent",
        plans=MappingProxyType({
            TenureBand.SHORT: _growth(40, 30, 30, "8-12%", "Stocks are capped because a short horizon leaves little time to recover from a fall."),
            TenureBand.MEDIUM: _growth(60, 25, 15, "10-15%", "Stocks lead, with ETFs and cash to soften swings."),
            TenureBand.LONG: _growth(70, 20, 10, "12-18%", "A longer horizon supports a larger share in stocks."),
            TenureBand.VERY_LONG: _growth(80, 15, 5, "12-18%", "The long horizon supports the highest share in stocks."),
        }),
    ),
})

assert all(
    set(config.plans) == set(TenureBand) and all(sum(plan.allocation.values()) == 100 for plan in config.plans.values())
    for config in STRATEGIES.values()
)
