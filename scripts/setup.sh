#!/usr/bin/env bash
# 安装/更新 ACE-Step 1.5 运行环境。
#   ./scripts/setup.sh              仅安装代码与依赖
#   ./scripts/setup.sh --download   同时下载模型（约 10 GB，可续传）
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ACE_STEP_DIR="${ACE_STEP_DIR:-$ROOT/vendor/ACE-Step-1.5}"
ACE_STEP_REPO="${ACE_STEP_REPO:-https://github.com/ACE-Music/ACE-Step-1.5.git}"
DOWNLOAD=0
[[ "${1:-}" == "--download" || "${1:-}" == "-d" ]] && DOWNLOAD=1

if [[ ! -d "$ACE_STEP_DIR/.git" ]]; then
  echo "==> 克隆 ACE-Step 1.5 到 $ACE_STEP_DIR"
  git clone --depth 1 "$ACE_STEP_REPO" "$ACE_STEP_DIR"
else
  echo "==> 已存在源码：$ACE_STEP_DIR（如需更新：git -C \"$ACE_STEP_DIR\" pull）"
fi

if ! command -v uv >/dev/null 2>&1; then
  echo "==> 安装 uv"
  curl -LsSf https://astral.sh/uv/install.sh | sh
  export PATH="$HOME/.local/bin:$PATH"
fi

echo "==> 同步 Python 依赖（首次约 5–10 分钟）"
cd "$ACE_STEP_DIR"
uv sync

if [[ -n "${ACE_CHECKPOINTS_DIR:-}" ]]; then
  echo "==> 使用外部模型目录：$ACE_CHECKPOINTS_DIR"
  export ACESTEP_CHECKPOINTS_DIR="$ACE_CHECKPOINTS_DIR"
fi

if [[ "$DOWNLOAD" == "1" ]]; then
  echo "==> 下载模型（中断后重跑本命令即可续传）"
  uv run acestep-download
  echo "==> 模型就绪：${ACESTEP_CHECKPOINTS_DIR:-$ACE_STEP_DIR/checkpoints}"
else
  echo "==> 跳过模型下载。首次生成前执行：./scripts/setup.sh --download"
fi

echo
echo "完成。下一步："
echo "  cp config/cover.example.toml config/my-cover.toml"
echo "  ./scripts/cover.sh config/my-cover.toml"
