"""Strategy response schema shared with downstream consumers."""

from pydantic import BaseModel, Field

from app.models.request import RiskType


class RiskAnalysisResponse(BaseModel):
    risk_type: RiskType
    investment_amount: float
    investment_tenure: int
    tenure_band: str = Field(description="short (1-2 years), medium (3-4), long (5-9) or very_long (10+)")
    strategy: str
    allocation: dict[str, int] = Field(description="Percentages totaling 100")
    expected_return: str = Field(description="Illustrative annual range, not guaranteed")
    risk_summary: str
    next_agent: str = Field(description="portfolio_agent or research_agent")
