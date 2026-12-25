"""Research Agent that selects stocks from the data folder to suit the plan."""

import logging
import os
from collections import Counter
from decimal import Decimal
from enum import Enum
from pathlib import Path
from typing import Literal

from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, ConfigDict, Field, field_validator

logging.basicConfig(level=os.getenv("RESEARCH_AGENT_LOG_LEVEL", "INFO").upper())
logger = logging.getLogger(__name__)
DEFAULT_DATA_FILE = Path(__file__).resolve().parents[2] / "data" / "stocks.json"
ALTERNATIVE_COUNT = 3

Volatility = Literal["lower", "moderate", "higher"]
TenureBand = Literal["short", "medium", "long", "very_long"]

# Percentage of picks from each volatility group. Longer plans can hold more volatile stocks.
VOLATILITY_MIX: dict[TenureBand, dict[Volatility, int]] = {
    "short": {"lower": 100, "moderate": 0, "higher": 0},
    "medium": {"lower": 50, "moderate": 40, "higher": 10},
    "long": {"lower": 20, "moderate": 50, "higher": 30},
    "very_long": {"lower": 10, "moderate": 40, "higher": 50},
}
FIT: dict[Volatility, str] = {
    "lower": "Grouped as lower volatility, to steady the plan.",
    "moderate": "Grouped as moderate volatility, balancing growth and stability.",
    "higher": "Grouped as higher volatility, so it needs time to recover from falls.",
}


class RiskType(str, Enum):
    MEDIUM_HIGH = "MediumHigh"


class ResearchRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")
    risk_type: RiskType
    investment_amount: Decimal = Field(gt=0, allow_inf_nan=False)
    investment_tenure: int = Field(gt=0, strict=True)
    tenure_band: TenureBand = Field(description="Tenure band from the Risk Agent response")

    @field_validator("investment_amount", mode="before")
    @classmethod
    def numeric_amount(cls, value: object) -> object:
        if isinstance(value, bool) or not isinstance(value, (int, float, Decimal)):
            raise ValueError("investment_amount must be a JSON number")
        return value


class Stock(BaseModel):
    symbol: str
    name: str = Field(min_length=1)
    sector: str = Field(min_length=1)
    volatility: Volatility
    about: str = Field(min_length=1)

    @field_validator("symbol")
    @classmethod
    def validate_symbol(cls, value: str) -> str:
        symbol = value.strip().upper()
        if not symbol or len(symbol) > 20 or not symbol.isascii() or not all(c.isalnum() or c in ".-" for c in symbol):
            raise ValueError("symbol must be a valid ticker")
        return symbol


class StockData(BaseModel):
    data_status: str = Field(min_length=1)
    market_sentiment: str
    stocks: list[Stock] = Field(min_length=2)

    @field_validator("stocks")
    @classmethod
    def unique_symbols(cls, stocks: list[Stock]) -> list[Stock]:
        if len({stock.symbol for stock in stocks}) != len(stocks):
            raise ValueError("stock symbols must be unique")
        return stocks


class StockPick(BaseModel):
    symbol: str
    name: str
    sector: str
    volatility: Volatility
    reason: str


class ResearchResponse(BaseModel):
    recommended_stocks: list[str] = Field(min_length=2)
    stock_details: list[StockPick]
    alternatives: list[StockPick] = Field(description="Similar stocks that were not selected")
    market_sentiment: str
    data_status: str = Field(description="Identifies whether recommendations use live or sample data")
    summary: str


def load_stocks() -> StockData:
    """Read the data file on every request, so edits apply without a restart."""
    path = Path(os.getenv("RESEARCH_DATA_FILE") or DEFAULT_DATA_FILE)
    return StockData.model_validate_json(path.read_bytes())


def stock_count(amount: Decimal) -> int:
    """Spread larger amounts across more stocks."""
    if amount < 10_000:
        return 3
    if amount < 100_000:
        return 5
    if amount < 500_000:
        return 6
    return 8


def quotas(count: int, band: TenureBand) -> dict[Volatility, int]:
    """Turn the percentage mix into whole stocks using largest remainders."""
    mix = VOLATILITY_MIX[band]
    result: dict[Volatility, int] = {group: count * share // 100 for group, share in mix.items()}
    by_remainder = sorted(mix, key=lambda group: -(count * mix[group] % 100))
    for group in by_remainder[:count - sum(result.values())]:
        result[group] += 1
    return result


def pick(stocks: list[Stock], count: int, band: TenureBand, chosen: list[Stock]) -> list[Stock]:
    """Pick by volatility group, preferring sectors not already chosen, then file order."""
    picks: list[Stock] = []
    sectors = Counter(stock.sector for stock in chosen)
    for group, quota in quotas(count, band).items():
        candidates = [stock for stock in stocks if stock.volatility == group and stock not in chosen]
        for _ in range(min(quota, len(candidates))):
            best = min(candidates, key=lambda stock: sectors[stock.sector])
            candidates.remove(best)
            sectors[best.sector] += 1
            picks.append(best)
    return picks


def describe(stock: Stock) -> StockPick:
    return StockPick(
        symbol=stock.symbol,
        name=stock.name,
        sector=stock.sector,
        volatility=stock.volatility,
        reason=f"{stock.about}. {FIT[stock.volatility]}",
    )


def research(request: ResearchRequest, data: StockData) -> ResearchResponse:
    picks = pick(data.stocks, stock_count(request.investment_amount), request.tenure_band, [])
    alternatives = pick(data.stocks, ALTERNATIVE_COUNT, request.tenure_band, picks)
    sectors = len({stock.sector for stock in picks})
    return ResearchResponse(
        recommended_stocks=[stock.symbol for stock in picks],
        stock_details=[describe(stock) for stock in picks],
        alternatives=[describe(stock) for stock in alternatives],
        market_sentiment=data.market_sentiment,
        data_status=data.data_status,
        summary=(
            f"Selected {len(picks)} of {len(data.stocks)} stocks across {sectors} sectors, "
            f"based on your amount and {request.investment_tenure}-year tenure."
        ),
    )


app = FastAPI(
    title="TradeX Research Agent",
    description="Selects stocks from a local data file by tenure and amount; no live market analysis.",
    version="0.2.0",
)


@app.post("/research/analyze", response_model=ResearchResponse, tags=["Research"])
async def analyze(request: ResearchRequest) -> ResearchResponse:
    try:
        result = research(request, load_stocks())
    except (OSError, ValueError) as exc:
        logger.error("Could not use research data: %s", exc)
        raise HTTPException(status_code=503, detail="Research data is missing or invalid") from exc
    logger.info(
        "Selected stocks=%s data_status=%s tenure=%s",
        len(result.recommended_stocks), result.data_status, request.investment_tenure,
    )
    return result
