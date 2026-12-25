# Tradex - Multi-Agent AI Investment Platform

## Overview

Tradex is a multi-agent AI-powered investment platform designed to provide personalized investment recommendations based on user risk profile, investment amount, and tenure.

The system combines market research, risk assessment, and portfolio management through independent AI agents working together to generate intelligent investment strategies.

---

## Features

### User Management
- User Registration & Login
- Profile Management
- Secure Authentication

### Investment Planning
- Risk-Based Investment Selection
- Investment Amount Analysis
- Tenure-Based Recommendations

### AI-Powered Recommendations
- Market Research Agent
- Risk Profiling Agent
- Portfolio Management Agent

### Portfolio Tracking
- Asset Allocation
- Performance Monitoring
- Profit/Loss Analysis

---

## System Architecture

```text
Flutter app (frontend/app)
      ↓  POST /recommend
Orchestrator :8000
      ↓
Risk Agent :8001
      ├─ Low ─────────────────────────────┐
      └─ MediumHigh → Research Agent :8003 ┤
                                          ↓
                              Portfolio Agent :8002
```

Each agent is an independent FastAPI service. The Research Agent currently
returns clearly labeled sample data from `data/research.json`. There is no database or authentication
service yet.

## Project Structure

```text
agents/
  risk/          Risk strategy and routing
  research/      Stock recommendations (sample data)
  portfolio/     Final allocation
orchestrator/    Public API that coordinates the agents
frontend/app/    Flutter app
data/            Data the Research Agent reads (research.json)
scripts/         Local development scripts
```

## Getting Started

Requires Python 3.11 and Flutter.

```bash
./scripts/start_local_backend.sh   # terminal 1: orchestrator and all agents
cd frontend/app && flutter run     # terminal 2: app
```

See [frontend/app/README.md](frontend/app/README.md) for web and physical-device
setup, and [orchestrator/README.md](orchestrator/README.md) for the API.

## Tests

Run from the repository root after the start script has created `.venv`:

```bash
for agent in risk research portfolio; do
  (cd "agents/$agent" && ../../.venv/bin/python -m pytest -q)
done
.venv/bin/python -m pytest -q orchestrator/tests
(cd frontend/app && flutter test)
```
