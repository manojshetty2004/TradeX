# TradeX Research Agent

This standalone FastAPI service completes the MediumHigh workflow. It returns the stock data stored in [`data/research.json`](../../data/research.json) at the repository root. It does not fetch prices, analyze fundamentals, or assess market sentiment. The file currently holds sample symbols marked `data_status: "sample"`; replace them with real, reviewed research before using recommendations as investment guidance.

Run with Python 3.11+:

```bash
cd agents/research
python3.11 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
uvicorn main:app --host 127.0.0.1 --port 8003
```

`POST /research/analyze` accepts `risk_type: "MediumHigh"`, positive numeric `investment_amount`, and positive integer `investment_tenure`. It returns `recommended_stocks`, `market_sentiment`, `data_status`, and `summary`. Swagger UI is at `/docs`.

## Data file

| Field | Meaning |
|---|---|
| `recommended_stocks` | 2–100 unique ticker symbols; order matters to the Portfolio Agent |
| `market_sentiment` | Free text |
| `data_status` | Keep `"sample"` for sample data: the orchestrator uses it to add a disclaimer |
| `summary` | Free text |

The file is read on every request, so edits apply without a restart. If it is missing or invalid, the service returns HTTP 503 and logs the reason. Set `RESEARCH_DATA_FILE` to an absolute path to use a different file.
