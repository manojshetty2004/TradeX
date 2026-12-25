"""Generate a strategy based on the selected risk type."""

import logging

from app.core.config import STRATEGIES, tenure_band
from app.models.request import RiskAnalysisRequest
from app.models.response import RiskAnalysisResponse

logger = logging.getLogger(__name__)


def analyze_risk(request: RiskAnalysisRequest) -> RiskAnalysisResponse:
    config = STRATEGIES[request.risk_type]
    band = tenure_band(request.investment_tenure)
    plan = config.plans[band]
    summary = f"{config.name} strategy for a {request.investment_tenure}-year plan. {plan.rationale}"
    logger.info(
        "Generated risk strategy risk_type=%s tenure=%s next_agent=%s",
        request.risk_type.value,
        request.investment_tenure,
        config.next_agent,
    )
    return RiskAnalysisResponse(
        risk_type=request.risk_type,
        investment_amount=request.investment_amount,
        investment_tenure=request.investment_tenure,
        tenure_band=band.value,
        strategy=config.name,
        allocation=dict(plan.allocation),
        expected_return=plan.expected_return,
        risk_summary=summary,
        next_agent=config.next_agent,
    )
