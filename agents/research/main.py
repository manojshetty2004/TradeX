"""Research Agent that serves the stock data stored in the data folder."""

import logging
import os
from decimal import Decimal
from enum import Enum
from pathlib import Path

from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, ConfigDict, Field, field_validator

logging.basicConfig(level=os.getenv("RESEARCH_AGENT_LOG_LEVEL", "INFO").upper())
logger = logging.getLogger(__name__)
DEFAULT_DATA_FILE = Path(__file__).resolve().parents[2] / "data" / "research.json"


class RiskType(str, Enum):
    MEDIUM_HIGH = "MediumHigh"


class ResearchRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")
    risk_type: RiskType
    investment_amount: Decimal = Field(gt=0, allow_inf_nan=False)
    investment_tenure: int = Field(gt=0, strict=True)

    @field_validator("investment_amount", mode="before")
    @classmethod
    def numeric_amount(cls, value: object) -> object:
        if isinstance(value, bool) or not isinstance(value, (int, float, Decimal)):
            raise ValueError("investment_amount must be a JSON number")
        return value


class ResearchResponse(BaseModel):
    recommended_stocks: list[str] = Field(min_length=2, max_length=100)
    market_sentiment: str
    data_status: str = Field(description="Identifies whether recommendations use live or sample data")
    summary: str

    @field_validator("recommended_stocks")
    @classmethod
    def validate_stocks(cls, stocks: list[str]) -> list[str]:
        cleaned = [stock.strip().upper() for stock in stocks]
        if any(not stock or len(stock) > 20 or not stock.isascii() or not all(c.isalnum() or c in ".-" for c in stock) for stock in cleaned):
            raise ValueError("recommended_stocks must contain valid ticker symbols")
        if len(set(cleaned)) != len(cleaned):
            raise ValueError("recommended_stocks must be unique")
        return cleaned


def load_research() -> ResearchResponse:
    """Read the data file on every request, so edits apply without a restart."""
    path = Path(os.getenv("RESEARCH_DATA_FILE") or DEFAULT_DATA_FILE)
    return ResearchResponse.model_validate_json(path.read_bytes())


app = FastAPI(
    title="TradeX Research Agent",
    description="Serves stock recommendations from a local data file; no live market analysis.",
    version="0.1.0",
)


@app.post("/research/analyze", response_model=ResearchResponse, tags=["Research"])
async def analyze(request: ResearchRequest) -> ResearchResponse:
    try:
        research = load_research()
    except (OSError, ValueError) as exc:
        logger.error("Could not load research data: %s", exc)
        raise HTTPException(status_code=503, detail="Research data is missing or invalid") from exc
    logger.info("Served research data_status=%s tenure=%s", research.data_status, request.investment_tenure)
    return research
