"""Portfolio API and accounting tests."""

import json
from decimal import Decimal

import pytest
from fastapi.testclient import TestClient

from app.core.config import DEFAULT_DATA_FILE
from app.services.portfolio_service import calculate_allocation_amounts, split_evenly
from main import app

client = TestClient(app)
BANDS = ["short", "medium", "long", "very_long"]

LOW = {
    "risk_type": "Low", "investment_amount": 100000, "investment_tenure": 5,
    "tenure_band": "long", "expected_return": "8-10%",
    "allocation": {"mutual_funds": 60, "etfs": 25, "debt_funds": 15},
}
MEDIUM_HIGH = {
    "risk_type": "MediumHigh", "investment_amount": 100000, "investment_tenure": 5,
    "tenure_band": "long", "expected_return": "12-18%",
    "allocation": {"stocks": 70, "etfs": 20, "cash": 10},
    "recommended_stocks": ["TCS", "INFY", "RELIANCE", "HDFCBANK"],
}


@pytest.fixture(autouse=True)
def repository_data(monkeypatch):
    monkeypatch.delenv("PORTFOLIO_DATA_FILE", raising=False)


def generate(payload):
    response = client.post("/portfolio/generate", json=payload)
    assert response.status_code == 200, response.text
    return response.json()


def totals_by_category(body):
    totals = {}
    for position in body["portfolio"]:
        totals[position["category"]] = totals.get(position["category"], 0) + position["allocation_percentage"]
    return totals


def test_low_risk_contract():
    body = generate(LOW)
    assert totals_by_category(body) == {"Mutual fund": 60, "ETF": 25, "Debt fund": 15}
    assert all(position["instrument"] and position["reason"] for position in body["portfolio"])
    assert body["expected_return"] == "8-10%"
    assert body["summary"] == "6 holdings for 5 years: 60% mutual funds, 25% ETFs, 15% debt funds."
    assert body["data_status"] == "sample"


def test_medium_high_follows_risk_agent_allocation():
    body = generate(MEDIUM_HIGH)
    assert totals_by_category(body) == {"Stock": 70, "ETF": 20, "Cash buffer": 10}
    stocks = [position for position in body["portfolio"] if "stock" in position]
    assert [position["stock"] for position in stocks] == MEDIUM_HIGH["recommended_stocks"]
    assert [position["allocation_percentage"] for position in stocks] == [18, 18, 17, 17]
    assert body["expected_return"] == "12-18%"


@pytest.mark.parametrize("base", [LOW, MEDIUM_HIGH])
@pytest.mark.parametrize("band", BANDS)
@pytest.mark.parametrize("amount", [500, 10.01, 99999.99, 500000])
def test_every_band_and_amount_is_fully_allocated(base, band, amount):
    positions = generate({**base, "tenure_band": band, "investment_amount": amount})["portfolio"]
    assert sum(position["allocation_percentage"] for position in positions) == 100
    assert sum(Decimal(str(position["allocation_amount"])) for position in positions) == Decimal(str(amount))
    names = [(position.get("stock") or position["instrument"], position["category"]) for position in positions]
    assert len(set(names)) == len(names)


def test_funds_and_suggestions_change_with_input():
    results = [generate({**LOW, "tenure_band": band}) for band in BANDS]
    assert len({tuple(p["instrument"] for p in body["portfolio"]) for body in results}) == len(BANDS)
    assert len({tuple(body["suggestions"]) for body in results}) == len(BANDS)
    small, large = (generate({**MEDIUM_HIGH, "investment_amount": amount}) for amount in (5000, 500000))
    assert len(small["portfolio"]) < len(large["portfolio"])
    assert "whole units" in " ".join(small["suggestions"])
    assert "instalments" in " ".join(large["suggestions"])


def test_zero_share_assets_are_left_out():
    body = generate({**LOW, "allocation": {"mutual_funds": 100, "etfs": 0, "debt_funds": 0}})
    assert totals_by_category(body) == {"Mutual fund": 100}


@pytest.mark.parametrize("payload", [
    {**LOW, "investment_amount": 0},
    {**LOW, "investment_amount": -1},
    {**LOW, "investment_amount": 1.001},
    {**LOW, "investment_amount": "100"},
    {**LOW, "investment_tenure": 0},
    {**LOW, "investment_tenure": 1.5},
    {**LOW, "tenure_band": "forever"},
    {**LOW, "expected_return": ""},
    {**LOW, "allocation": {"mutual_funds": 60, "etfs": 25, "debt_funds": 14}},
    {**LOW, "allocation": {"mutual_funds": 60, "etfs": 25, "debt_funds": -1}},
    {**LOW, "allocation": MEDIUM_HIGH["allocation"]},
    {**LOW, "recommended_stocks": ["TCS", "INFY"]},
    {**MEDIUM_HIGH, "recommended_stocks": []},
    {**MEDIUM_HIGH, "recommended_stocks": ["TCS", "TCS"]},
    {**MEDIUM_HIGH, "recommended_stocks": ["TCS"]},
    {**MEDIUM_HIGH, "allocation": LOW["allocation"]},
    {**MEDIUM_HIGH, "allocation": {"stocks": 70, "etfs": 20, "cash": 9}},
    {**MEDIUM_HIGH, "risk_type": "High"},
])
def test_invalid_requests_return_422(payload):
    assert client.post("/portfolio/generate", json=payload).status_code == 422


def test_missing_fields_return_422():
    assert client.post("/portfolio/generate", json={}).status_code == 422


def test_invalid_or_incomplete_fund_data_returns_503(tmp_path, monkeypatch):
    path = tmp_path / "funds.json"
    monkeypatch.setenv("PORTFOLIO_DATA_FILE", str(path))
    assert client.post("/portfolio/generate", json=LOW).status_code == 503
    data = json.loads(DEFAULT_DATA_FILE.read_text())
    data["instruments"] = [item for item in data["instruments"] if item["asset_class"] != "cash"]
    path.write_text(json.dumps(data))
    assert client.post("/portfolio/generate", json=LOW).status_code == 503


def test_allocation_math():
    assert calculate_allocation_amounts(Decimal("0.01"), [50, 30, 20]) == [Decimal("0.01"), Decimal("0.00"), Decimal("0.00")]
    tiny_positions = calculate_allocation_amounts(Decimal("0.50"), [1] * 100)
    assert sum(tiny_positions) == Decimal("0.50")
    assert all(value >= 0 for value in tiny_positions)
    assert split_evenly(100, 3) == [34, 33, 33]
    assert split_evenly(2, 3) == [1, 1, 0]


def test_openapi_exposes_portfolio_route():
    response = client.get("/openapi.json")
    assert response.status_code == 200
    assert "/portfolio/generate" in response.json()["paths"]
