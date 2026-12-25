import json

import pytest
from fastapi.testclient import TestClient

from main import app

client = TestClient(app)

BANDS = {1: "short", 3: "medium", 5: "long", 10: "very_long"}


def stock(symbol, volatility="lower", sector="Banking"):
    return {"symbol": symbol, "name": symbol, "sector": sector, "volatility": volatility, "about": "Test company"}


DATA = {"data_status": "sample", "market_sentiment": "Not assessed", "stocks": [stock("AAA"), stock("BBB"), stock("CCC", sector="Energy")]}


def analyze(amount=50000, years=5, **changes):
    return client.post("/research/analyze", json={
        "risk_type": "MediumHigh", "investment_amount": amount, "investment_tenure": years,
        "tenure_band": BANDS.get(years, "long"), **changes,
    })


@pytest.fixture
def data_file(tmp_path, monkeypatch):
    path = tmp_path / "stocks.json"
    path.write_text(json.dumps(DATA))
    monkeypatch.setenv("RESEARCH_DATA_FILE", str(path))
    return path


@pytest.fixture
def repository_data(monkeypatch):
    monkeypatch.delenv("RESEARCH_DATA_FILE", raising=False)


@pytest.mark.parametrize("years", BANDS)
@pytest.mark.parametrize(("amount", "count"), [(500, 3), (9999.99, 3), (10000, 5), (100000, 6), (500000, 8)])
def test_repository_data_covers_every_tenure_and_amount(repository_data, amount, count, years):
    response = analyze(amount, years)
    assert response.status_code == 200
    body = response.json()
    picks, alternatives = body["recommended_stocks"], [item["symbol"] for item in body["alternatives"]]
    assert len(picks) == count and len(alternatives) == 3
    assert len(set(picks + alternatives)) == count + 3
    assert [item["symbol"] for item in body["stock_details"]] == picks
    assert body["data_status"] == "sample"


@pytest.mark.parametrize("amount", [500, 50000, 100000, 500000])
def test_each_tenure_gets_a_different_selection(repository_data, amount):
    selections = {tuple(sorted(analyze(amount, years).json()["recommended_stocks"])) for years in BANDS}
    assert len(selections) == len(BANDS)


def test_volatility_follows_tenure(repository_data):
    def groups(years):
        return [item["volatility"] for item in analyze(500000, years).json()["stock_details"]]

    assert set(groups(1)) == {"lower"}
    assert groups(10).count("higher") > groups(5).count("higher") > groups(3).count("higher")


def test_sectors_are_spread_before_repeating(data_file):
    assert analyze(500, 1).json()["recommended_stocks"][:2] == ["AAA", "CCC"]


def test_edits_to_the_data_file_apply_without_restart(data_file):
    data_file.write_text(json.dumps({**DATA, "stocks": [stock(" itc "), stock("LT")]}))
    assert analyze(500, 1).json()["recommended_stocks"] == ["ITC", "LT"]


@pytest.mark.parametrize("content", [
    "not json",
    json.dumps({**DATA, "stocks": [stock("AAA")]}),
    json.dumps({**DATA, "stocks": [stock("AAA"), stock("aaa")]}),
    json.dumps({**DATA, "stocks": [stock("AAA"), stock("BAD SYMBOL")]}),
    json.dumps({**DATA, "stocks": [stock("AAA"), stock("BBB", volatility="extreme")]}),
    json.dumps({key: value for key, value in DATA.items() if key != "data_status"}),
])
def test_invalid_data_file_returns_503(data_file, content):
    data_file.write_text(content)
    assert analyze().status_code == 503


def test_too_few_suitable_stocks_returns_503(data_file):
    data_file.write_text(json.dumps({**DATA, "stocks": [stock("AAA", "higher"), stock("BBB", "higher")]}))
    assert analyze(500, 1).status_code == 503


def test_missing_data_file_returns_503(data_file):
    data_file.unlink()
    assert analyze().status_code == 503


@pytest.mark.parametrize("changes", [
    {"risk_type": "Low"}, {"investment_amount": 0}, {"investment_amount": "100"}, {"tenure_band": "forever"},
])
def test_invalid_requests_return_422(changes):
    assert analyze(**changes).status_code == 422
