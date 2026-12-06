#!/usr/bin/env bash
# Run one cover job.
#   ./scripts/cover.sh config/my-cover.toml
#
# Environment variables:
#   ACE_STEP_DIR   ACE-Step source directory, default vendor/ACE-Step-1.5
#   ACE_PYTHON     interpreter to use (existing venv/conda env)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ACE_STEP_DIR="${ACE_STEP_DIR:-$ROOT/vendor/ACE-Step-1.5}"
CONFIG="${1:-$ROOT/config/cover.example.toml}"

if [[ ! -d "$ACE_STEP_DIR" ]]; then
  echo "ACE-Step not found: $ACE_STEP_DIR" >&2
  echo "Run ./scripts/setup.sh first." >&2
  exit 1
fi

if [[ ! -f "$CONFIG" ]]; then
  echo "Config not found: $CONFIG" >&2
  exit 1
fi
CONFIG="$(cd "$(dirname "$CONFIG")" && pwd)/$(basename "$CONFIG")"

cd "$ACE_STEP_DIR"

echo "==> Config: $CONFIG"
if [[ -n "${ACE_PYTHON:-}" ]]; then
  echo "==> Interpreter: $ACE_PYTHON"
  exec "$ACE_PYTHON" -m acestep.acestep_v15_pipeline -c "$CONFIG"
elif [[ -x .venv/bin/python ]]; then
  echo "==> Interpreter: $ACE_STEP_DIR/.venv/bin/python"
  exec .venv/bin/python -m acestep.acestep_v15_pipeline -c "$CONFIG"
else
  echo "==> Interpreter: uv run"
  exec uv run acestep -c "$CONFIG"
fi
