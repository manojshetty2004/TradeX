"""Final portfolio response contract."""

from typing import Literal, Union

from pydantic import BaseModel, Field


class FundPosition(BaseModel):
    instrument: str
    category: str
    reason: str
    allocation_percentage: int = Field(ge=0, le=100)
    allocation_amount: float = Field(ge=0)


class StockPosition(BaseModel):
    stock: str
    category: str
    allocation_percentage: int = Field(ge=0, le=100)
    allocation_amount: float = Field(ge=0)


class PortfolioResponse(BaseModel):
    risk_type: Literal["Low", "MediumHigh"]
    investment_amount: float
    investment_tenure: int
    portfolio: list[Union[FundPosition, StockPosition]]
    expected_return: str = Field(description="Illustrative annual range, not guaranteed")
    summary: str
    suggestions: list[str] = Field(description="General pointers for this tenure and amount")
    data_status: str = Field(description="Identifies whether fund data is live or sample")
