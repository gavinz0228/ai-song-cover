#!/usr/bin/env bash
# Install or update the ACE-Step 1.5 runtime.
#   ./scripts/setup.sh              install code and dependencies only
#   ./scripts/setup.sh --download   also download models (~10 GB, resumable)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ACE_STEP_DIR="${ACE_STEP_DIR:-$ROOT/vendor/ACE-Step-1.5}"
ACE_STEP_REPO="${ACE_STEP_REPO:-https://github.com/ACE-Music/ACE-Step-1.5.git}"
DOWNLOAD=0
[[ "${1:-}" == "--download" || "${1:-}" == "-d" ]] && DOWNLOAD=1

if [[ ! -d "$ACE_STEP_DIR/.git" ]]; then
  echo "==> Cloning ACE-Step 1.5 into $ACE_STEP_DIR"
  git clone --depth 1 "$ACE_STEP_REPO" "$ACE_STEP_DIR"
else
  echo "==> Source already present: $ACE_STEP_DIR (update with: git -C \"$ACE_STEP_DIR\" pull)"
fi

if ! command -v uv >/dev/null 2>&1; then
  echo "==> Installing uv"
  curl -LsSf https://astral.sh/uv/install.sh | sh
  export PATH="$HOME/.local/bin:$PATH"
fi

echo "==> Syncing Python dependencies (first run takes ~5-10 min)"
cd "$ACE_STEP_DIR"
uv sync

if [[ -n "${ACE_CHECKPOINTS_DIR:-}" ]]; then
  echo "==> Using external model directory: $ACE_CHECKPOINTS_DIR"
  export ACESTEP_CHECKPOINTS_DIR="$ACE_CHECKPOINTS_DIR"
fi

if [[ "$DOWNLOAD" == "1" ]]; then
  echo "==> Downloading models (rerun this command to resume after an interruption)"
  uv run acestep-download
  echo "==> Models ready: ${ACESTEP_CHECKPOINTS_DIR:-$ACE_STEP_DIR/checkpoints}"
else
  echo "==> Skipping model download. Before the first run: ./scripts/setup.sh --download"
fi

echo
echo "Done. Next steps:"
echo "  cp config/cover.example.toml config/my-cover.toml"
echo "  ./scripts/cover.sh config/my-cover.toml"
