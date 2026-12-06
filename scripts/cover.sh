#!/usr/bin/env bash
# 执行一次 cover 任务。
#   ./scripts/cover.sh config/my-cover.toml
#
# 可用环境变量：
#   ACE_STEP_DIR   ACE-Step 源码目录，默认 vendor/ACE-Step-1.5
#   ACE_PYTHON     指定解释器（已有 venv/conda 时使用）
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ACE_STEP_DIR="${ACE_STEP_DIR:-$ROOT/vendor/ACE-Step-1.5}"
CONFIG="${1:-$ROOT/config/cover.example.toml}"

if [[ ! -d "$ACE_STEP_DIR" ]]; then
  echo "找不到 ACE-Step：$ACE_STEP_DIR" >&2
  echo "先执行 ./scripts/setup.sh" >&2
  exit 1
fi

if [[ ! -f "$CONFIG" ]]; then
  echo "找不到配置：$CONFIG" >&2
  exit 1
fi
CONFIG="$(cd "$(dirname "$CONFIG")" && pwd)/$(basename "$CONFIG")"

cd "$ACE_STEP_DIR"

echo "==> 配置：$CONFIG"
if [[ -n "${ACE_PYTHON:-}" ]]; then
  echo "==> 解释器：$ACE_PYTHON"
  exec "$ACE_PYTHON" -m acestep.acestep_v15_pipeline -c "$CONFIG"
elif [[ -x .venv/bin/python ]]; then
  echo "==> 解释器：$ACE_STEP_DIR/.venv/bin/python"
  exec .venv/bin/python -m acestep.acestep_v15_pipeline -c "$CONFIG"
else
  echo "==> 解释器：uv run"
  exec uv run acestep -c "$CONFIG"
fi
