#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
venv="$repo_root/.venv"
log_dir="${TMPDIR:-/tmp}/tradex-backend-logs"

if ! command -v python3.11 >/dev/null 2>&1; then
  echo "Python 3.11 is required to run the TradeX backend." >&2
  exit 1
fi

if [[ ! -x "$venv/bin/python" ]]; then
  python3.11 -m venv "$venv"
fi

"$venv/bin/python" -m pip install -q \
  -r "$repo_root/orchestrator/requirements.txt" \
  -r "$repo_root/agents/risk/requirements.txt" \
  -r "$repo_root/agents/portfolio/requirements.txt" \
  -r "$repo_root/agents/research/requirements.txt"

mkdir -p "$log_dir"
pids=()
stop_services() {
  for pid in "${pids[@]}"; do
    kill "$pid" 2>/dev/null || true
  done
  wait 2>/dev/null || true
}
trap stop_services EXIT INT TERM

start_service() {
  local name="$1"
  local directory="$2"
  local module="$3"
  local port="$4"
  (
    cd "$repo_root/$directory"
    exec "$venv/bin/python" -m uvicorn "$module" --host 0.0.0.0 --port "$port"
  ) >"$log_dir/$name.log" 2>&1 &
  pids+=("$!")
}

start_service risk-agent agents/risk main:app 8001
start_service portfolio-agent agents/portfolio main:app 8002
start_service research-agent agents/research main:app 8003
start_service orchestrator . orchestrator.main:app 8000

echo "TradeX backend services are starting. Logs: $log_dir"
echo "Keep this process open while using the app. Press Ctrl+C to stop all services."
wait
