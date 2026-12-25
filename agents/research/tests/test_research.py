import json

import pytest
from fastapi.testclient import TestClient

from main import DEFAULT_DATA_FILE, ResearchResponse, app

client = TestClient(app)

REQUEST = {"risk_type": "MediumHigh", "investment_amount": 100000, "investment_tenure": 5}
DATA = {
    "recommended_stocks": ["WIPRO", "SBIN"],
    "market_sentiment": "Not assessed",
    "data_status": "sample",
    "summary": "Test data.",
}


@pytest.fixture
def data_file(tmp_path, monkeypatch):
    path = tmp_path / "research.json"
    path.write_text(json.dumps(DATA))
    monkeypatch.setenv("RESEARCH_DATA_FILE", str(path))
    return path


def test_repository_data_file_is_served_by_default(monkeypatch):
    monkeypatch.delenv("RESEARCH_DATA_FILE", raising=False)
    response = client.post("/research/analyze", json=REQUEST)
    assert response.status_code == 200
    expected = ResearchResponse.model_validate_json(DEFAULT_DATA_FILE.read_bytes())
    assert response.json() == expected.model_dump()


def test_edits_to_the_data_file_apply_without_restart(data_file):
    assert client.post("/research/analyze", json=REQUEST).json() == DATA
    data_file.write_text(json.dumps({**DATA, "recommended_stocks": [" itc ", "LT"]}))
    assert client.post("/research/analyze", json=REQUEST).json()["recommended_stocks"] == ["ITC", "LT"]


@pytest.mark.parametrize("content", [
    "not json",
    json.dumps({**DATA, "recommended_stocks": ["TCS"]}),
    json.dumps({**DATA, "recommended_stocks": ["TCS", "tcs"]}),
    json.dumps({**DATA, "recommended_stocks": ["TCS", "BAD SYMBOL"]}),
    json.dumps({key: value for key, value in DATA.items() if key != "data_status"}),
])
def test_invalid_data_file_returns_503(data_file, content):
    data_file.write_text(content)
    assert client.post("/research/analyze", json=REQUEST).status_code == 503


def test_missing_data_file_returns_503(data_file):
    data_file.unlink()
    assert client.post("/research/analyze", json=REQUEST).status_code == 503


def test_rejects_low_risk_and_invalid_amount():
    assert client.post("/research/analyze", json={**REQUEST, "risk_type": "Low"}).status_code == 422
    assert client.post("/research/analyze", json={**REQUEST, "investment_amount": 0}).status_code == 422
