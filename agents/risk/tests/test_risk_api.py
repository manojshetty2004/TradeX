"""API contract tests for upstream and downstream integrations."""

import pytest
from fastapi.testclient import TestClient

from main import app

client = TestClient(app)


@pytest.mark.parametrize(
    ("risk_type", "strategy", "allocation", "expected_return", "rationale", "next_agent"),
    [
        ("Low", "Conservative", {"mutual_funds": 60, "etfs": 25, "debt_funds": 15}, "8-10%",
         "A longer horizon allows more in funds, with debt as a cushion.", "portfolio_agent"),
        ("MediumHigh", "Growth", {"stocks": 70, "etfs": 20, "cash": 10}, "12-18%",
         "A longer horizon supports a larger share in stocks.", "research_agent"),
    ],
)
def test_analyze(risk_type, strategy, allocation, expected_return, rationale, next_agent):
    response = client.post("/risk/analyze", json={
        "risk_type": risk_type,
        "investment_amount": 100000,
        "investment_tenure": 5,
    })
    assert response.status_code == 200
    body = response.json()
    assert body == {
        "risk_type": risk_type,
        "investment_amount": 100000,
        "investment_tenure": 5,
        "tenure_band": "long",
        "strategy": strategy,
        "allocation": allocation,
        "expected_return": expected_return,
        "risk_summary": f"{strategy} strategy for a 5-year plan. {rationale}",
        "next_agent": next_agent,
    }
    assert sum(body["allocation"].values()) == 100


@pytest.mark.parametrize(("years", "band"), [
    (1, "short"), (2, "short"), (3, "medium"), (4, "medium"), (5, "long"), (9, "long"), (10, "very_long"), (30, "very_long"),
])
def test_tenure_band_boundaries(years, band):
    payload = {"risk_type": "Low", "investment_amount": 1000, "investment_tenure": years}
    assert client.post("/risk/analyze", json=payload).json()["tenure_band"] == band


@pytest.mark.parametrize(("risk_type", "growth_assets"), [("Low", ("mutual_funds", "etfs")), ("MediumHigh", ("stocks",))])
def test_growth_share_rises_with_tenure(risk_type, growth_assets):
    shares = []
    for years in (1, 3, 5, 10):
        body = client.post("/risk/analyze", json={
            "risk_type": risk_type, "investment_amount": 1000, "investment_tenure": years,
        }).json()
        assert sum(body["allocation"].values()) == 100
        shares.append(sum(body["allocation"][asset] for asset in growth_assets))
    assert shares == sorted(set(shares))


@pytest.mark.parametrize("field,value", [
    ("risk_type", "High"),
    ("risk_type", "low"),
    ("investment_amount", 0),
    ("investment_amount", -1),
    ("investment_amount", "100000"),
    ("investment_amount", True),
    ("investment_tenure", 0),
    ("investment_tenure", -1),
    ("investment_tenure", 1.5),
    ("investment_tenure", True),
])
def test_invalid_input_returns_422(field, value):
    payload = {"risk_type": "Low", "investment_amount": 100000, "investment_tenure": 5}
    payload[field] = value
    assert client.post("/risk/analyze", json=payload).status_code == 422


def test_missing_or_unknown_field_returns_422():
    assert client.post("/risk/analyze", json={}).status_code == 422
    assert client.post("/risk/analyze", json={
        "risk_type": "Low", "investment_amount": 100, "investment_tenure": 1, "extra": 1,
    }).status_code == 422


def test_very_large_amount_returns_422():
    payload = '{"risk_type":"Low","investment_amount":' + ('9' * 400) + ',"investment_tenure":5}'
    assert client.post("/risk/analyze", content=payload, headers={"Content-Type": "application/json"}).status_code == 422


def test_openapi_documents_endpoint():
    response = client.get("/openapi.json")
    assert response.status_code == 200
    assert "/risk/analyze" in response.json()["paths"]
