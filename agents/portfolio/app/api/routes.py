"""Portfolio generation route."""

import logging

from fastapi import APIRouter, HTTPException

from app.core.config import load_funds
from app.models.request import PortfolioRequest
from app.models.response import PortfolioResponse
from app.services.portfolio_service import build_portfolio

logger = logging.getLogger(__name__)
router = APIRouter(prefix="/portfolio", tags=["Portfolio"])


@router.post(
    "/generate",
    response_model=PortfolioResponse,
    summary="Generate final investment portfolio",
    responses={422: {"description": "Invalid risk allocation or stock recommendations"}},
)
async def generate(request: PortfolioRequest) -> PortfolioResponse:
    """Build the final recommendation for the selected risk route."""
    try:
        funds = load_funds()
    except (OSError, ValueError) as exc:
        logger.error("Could not load fund data: %s", exc)
        raise HTTPException(status_code=503, detail="Fund data is missing or invalid") from exc
    return build_portfolio(request, funds)
