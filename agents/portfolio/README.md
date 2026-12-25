# TradeX Portfolio Agent

Independent Python 3.11+ FastAPI service that turns Risk Agent output, plus Research Agent stock recommendations when applicable, into a final portfolio. The TradeX orchestrator calls this service after the other agents; this service does not make outbound agent calls.

## Run

```bash
cd agents/portfolio
python3.11 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
uvicorn main:app --host 0.0.0.0 --port 8002
```

Swagger UI is at `http://localhost:8002/docs`; OpenAPI JSON is at `/openapi.json`.

## Generate a portfolio

```bash
curl -X POST http://localhost:8002/portfolio/generate \
  -H 'Content-Type: application/json' \
  -d '{"risk_type":"MediumHigh","investment_amount":100000,"investment_tenure":5,"tenure_band":"long","expected_return":"12-18%","allocation":{"stocks":70,"etfs":20,"cash":10},"recommended_stocks":["TCS","INFY","RELIANCE","HDFCBANK"]}'
```

The orchestrator passes `tenure_band`, `expected_return` and `allocation` from the Risk Agent. Integer percentages must total 100.

| Risk type | `allocation` keys | `recommended_stocks` |
|---|---|---|
| `Low` | `mutual_funds`, `etfs`, `debt_funds` | Not accepted |
| `MediumHigh` | `stocks`, `etfs`, `cash` | 2–100 unique symbols from the Research Agent |

The response contains `portfolio` (each holding has a `category`, percentage, amount, and a `reason` for funds), `expected_return`, `summary`, `suggestions`, and `data_status`.

- The stock share is split as evenly as possible across the recommended stocks, with earlier symbols receiving any remainder.
- Each fund asset class uses one fund below ₹10,000 and up to two otherwise.
- Amounts are calculated to cents using the largest-remainder method, so the total always equals the investment amount.
- `suggestions` are general pointers chosen by tenure, amount and risk type.

Invalid requests return HTTP 422. The amount must be a positive JSON number with at most two decimal places; tenure must be a positive whole number. This service does not fetch live prices or estimate security-specific returns.

## Data file

Funds come from [`data/funds.json`](../../data/funds.json) at the repository root. Entries are generic fund types, not specific schemes. Each has a `name`, `asset_class` (`mutual_funds`, `etfs`, `debt_funds` or `cash`), `tenure_bands`, and `about`. Every asset class needs at least one entry for every tenure band; otherwise the service returns HTTP 503. Edits apply without a restart. Set `PORTFOLIO_DATA_FILE` to an absolute path to use a different file.

## Tests

```bash
pytest -q
```

Set `PORTFOLIO_AGENT_LOG_LEVEL` to adjust logging verbosity; the default is `INFO`.
