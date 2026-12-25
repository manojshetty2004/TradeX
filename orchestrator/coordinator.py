"""Route a validated request through the required agent sequence."""

import httpx

from orchestrator.models.recommendation import RecommendRequest, RecommendResponse
from orchestrator.services import portfolio_client, research_client, risk_client
from orchestrator.services.base import AgentError


async def coordinate(request: RecommendRequest, client: httpx.AsyncClient) -> RecommendResponse:
    base = {
        "risk_type": request.risk_type,
        "investment_amount": float(request.investment_amount),
        "investment_tenure": request.investment_tenure,
    }
    risk = await risk_client.analyze(client, base)
    if risk.get("risk_type") != request.risk_type or risk.get("next_agent") != ("portfolio_agent" if request.risk_type == "Low" else "research_agent"):
        raise AgentError("risk_agent", "inconsistent routing response")

    allocation, tenure_band, expected_return = (risk.get(key) for key in ("allocation", "tenure_band", "expected_return"))
    if not isinstance(allocation, dict) or not isinstance(tenure_band, str) or not isinstance(expected_return, str):
        raise AgentError("risk_agent", "missing allocation, tenure band or expected return")

    research = None
    base["tenure_band"] = tenure_band
    portfolio_payload = {**base, "allocation": allocation, "expected_return": expected_return}
    if request.risk_type == "MediumHigh":
        research = await research_client.research(client, base)
        stocks = research.get("recommended_stocks")
        if not isinstance(stocks, list) or len(stocks) < 2:
            raise AgentError("research_agent", "missing stock recommendations")
        portfolio_payload["recommended_stocks"] = stocks

    portfolio = await portfolio_client.generate(client, portfolio_payload)
    positions = portfolio.get("portfolio")
    if not isinstance(positions, list) or not isinstance(portfolio.get("expected_return"), str):
        raise AgentError("portfolio_agent", "invalid portfolio response")
    final_recommendation = portfolio.get("summary", "Portfolio generated.")
    if "sample" in (portfolio.get("data_status"), (research or {}).get("data_status")):
        final_recommendation += " Based on sample data only; no live market research was performed."
    return RecommendResponse(
        risk_analysis=risk,
        research_results=research,
        portfolio_allocation=positions,
        expected_return=portfolio["expected_return"],
        final_recommendation=final_recommendation,
        portfolio=portfolio,
    )
