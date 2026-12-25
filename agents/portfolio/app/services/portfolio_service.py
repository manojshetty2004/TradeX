"""Deterministic portfolio construction and currency allocation."""

import logging
from decimal import Decimal, ROUND_DOWN

from app.core.config import CATEGORIES, AssetClass, FundData
from app.models.request import LowPortfolioRequest, PortfolioRequest
from app.models.response import FundPosition, PortfolioResponse, StockPosition

logger = logging.getLogger(__name__)
CENT = Decimal("0.01")
SMALL_AMOUNT = 10_000
LARGE_AMOUNT = 500_000
ASSET_LABELS = {"stocks": "stocks", "mutual_funds": "mutual funds", "etfs": "ETFs", "debt_funds": "debt funds", "cash": "cash"}


def calculate_allocation_amounts(amount: Decimal, percentages: list[int]) -> list[Decimal]:
    """Distribute whole cents by largest fractional remainder, preserving the total."""
    if not percentages or sum(percentages) != 100 or any(p < 0 for p in percentages):
        raise ValueError("percentages must be nonnegative and sum to 100")
    if amount <= 0 or amount != amount.quantize(CENT):
        raise ValueError("amount must be positive with at most two decimal places")
    exact_cents = [amount * percentage / 100 / CENT for percentage in percentages]
    whole_cents = [int(value.to_integral_value(rounding=ROUND_DOWN)) for value in exact_cents]
    remaining = int(amount / CENT) - sum(whole_cents)
    order = sorted(range(len(percentages)), key=lambda index: (-(exact_cents[index] - whole_cents[index]), index))
    for index in order[:remaining]:
        whole_cents[index] += 1
    return [Decimal(cents) * CENT for cents in whole_cents]


def split_evenly(total: int, count: int) -> list[int]:
    """Split a whole percentage as evenly as possible, giving earlier items any remainder."""
    if count < 1 or total < 0:
        raise ValueError("count must be positive and total nonnegative")
    base, remainder = divmod(total, count)
    return [base + (1 if index < remainder else 0) for index in range(count)]


def fund_positions(request: PortfolioRequest, funds: FundData, asset_class: AssetClass, share: int) -> list[tuple[dict, int]]:
    """Use one fund per asset class for small amounts and up to two otherwise."""
    limit = 1 if request.investment_amount < SMALL_AMOUNT else 2
    instruments = funds.matching(asset_class, request.tenure_band)[:limit]
    return [
        ({"instrument": item.name, "category": CATEGORIES[asset_class], "reason": f"{item.about}."}, weight)
        for item, weight in zip(instruments, split_evenly(share, len(instruments)))
    ]


def suggestions(request: PortfolioRequest) -> list[str]:
    """General pointers that depend on tenure, amount and risk type."""
    by_tenure = {
        "short": "Keep money you will need within the year out of this plan; a short horizon leaves little time to recover from a fall.",
        "medium": "As your goal gets closer, move gradually from growth assets into debt or liquid funds.",
        "long": "Review the mix once a year and rebalance if it has drifted from the plan.",
        "very_long": "Rebalance yearly, and start shifting towards debt funds about three years before you need the money.",
    }
    result = [by_tenure[request.tenure_band]]
    if request.investment_amount >= LARGE_AMOUNT:
        result.append("Consider investing in several instalments instead of all at once to reduce timing risk.")
    elif request.investment_amount < SMALL_AMOUNT and request.risk_type == "MediumHigh":
        result.append("Shares are bought in whole units, so some of these amounts may not cover one share. An index fund is a simpler start.")
    elif request.investment_amount < SMALL_AMOUNT:
        result.append("A monthly SIP lets you add to this plan in small, regular amounts.")
    if request.risk_type == "MediumHigh" and request.tenure_band == "short":
        result.append("Compare this with the Low Risk plan, which usually suits a horizon of one or two years better.")
    else:
        result.append("Keep an emergency fund separate from this plan before you invest.")
    return result


def build_portfolio(request: PortfolioRequest, funds: FundData) -> PortfolioResponse:
    planned: list[tuple[dict, int]] = []
    if isinstance(request, LowPortfolioRequest):
        shares: list[tuple[AssetClass, int]] = [
            ("mutual_funds", request.allocation.mutual_funds),
            ("etfs", request.allocation.etfs),
            ("debt_funds", request.allocation.debt_funds),
        ]
    else:
        weights = split_evenly(request.allocation.stocks, len(request.recommended_stocks))
        planned += [({"stock": stock, "category": "Stock"}, weight) for stock, weight in zip(request.recommended_stocks, weights)]
        shares = [("etfs", request.allocation.etfs), ("cash", request.allocation.cash)]
    for asset_class, share in shares:
        planned += fund_positions(request, funds, asset_class, share)
    planned = [(details, weight) for details, weight in planned if weight > 0]

    percentages = [weight for _, weight in planned]
    amounts = calculate_allocation_amounts(request.investment_amount, percentages)
    positions: list[FundPosition | StockPosition] = [
        (StockPosition if "stock" in details else FundPosition)(
            **details, allocation_percentage=percentage, allocation_amount=float(amount),
        )
        for (details, percentage), amount in zip(planned, amounts)
    ]
    split = ", ".join(f"{share}% {ASSET_LABELS[name]}" for name, share in request.allocation.model_dump().items() if share)
    years = f"{request.investment_tenure} year{'' if request.investment_tenure == 1 else 's'}"

    logger.info("Generated portfolio risk_type=%s tenure=%s positions=%s", request.risk_type, request.investment_tenure, len(positions))
    return PortfolioResponse(
        risk_type=request.risk_type,
        investment_amount=float(request.investment_amount),
        investment_tenure=request.investment_tenure,
        portfolio=positions,
        expected_return=request.expected_return,
        summary=f"{len(positions)} holdings for {years}: {split}.",
        suggestions=suggestions(request),
        data_status=funds.data_status,
    )
