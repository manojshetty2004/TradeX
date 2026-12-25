# TradeX Research Agent

This standalone FastAPI service completes the MediumHigh workflow. It selects stocks from [`data/stocks.json`](../../data/stocks.json) at the repository root to suit the investor's tenure and amount. It does not fetch prices, analyze fundamentals, or assess market sentiment. The file holds sample data: real company names with hand-assigned volatility groups that are not measured from prices. Replace it with real, reviewed research before using the output as investment guidance.

Run with Python 3.11+:

```bash
cd agents/research
python3.11 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
uvicorn main:app --host 127.0.0.1 --port 8003
```

`POST /research/analyze` accepts `risk_type: "MediumHigh"`, positive numeric `investment_amount`, positive integer `investment_tenure`, and the Risk Agent's `tenure_band`. It returns `recommended_stocks`, `stock_details` (name, sector, volatility, reason), `alternatives`, `market_sentiment`, `data_status`, and `summary`. Swagger UI is at `/docs`.

## How stocks are selected

The amount sets how many stocks are picked:

| Amount | Stocks |
|---|---|
| Under ₹10,000 | 3 |
| Under ₹1,00,000 | 5 |
| Under ₹5,00,000 | 6 |
| ₹5,00,000 or more | 8 |

The tenure sets the mix of volatility groups:

| Tenure band | Lower | Moderate | Higher |
|---|---|---|---|
| `short` (1–2 years) | 100% | 0% | 0% |
| `medium` (3–4 years) | 50% | 40% | 10% |
| `long` (5–9 years) | 20% | 50% | 30% |
| `very_long` (10+ years) | 10% | 40% | 50% |

Within a group, sectors not yet used come first, then file order. The same input always gives the same result.

## Data file

Each entry in `stocks` needs a unique `symbol`, plus `name`, `sector`, `volatility` (`lower`, `moderate` or `higher`), and `about`. Keep `data_status` as `"sample"` for sample data: the orchestrator uses it to add a disclaimer.

The file is read on every request, so edits apply without a restart. If it is missing, invalid, or has too few suitable stocks, the service returns HTTP 503 and logs the reason. Set `RESEARCH_DATA_FILE` to an absolute path to use a different file.
