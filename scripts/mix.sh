#!/usr/bin/env bash
# 把生成的人声与伴奏混合成成品。
#   ./scripts/mix.sh <generated.wav> <instrumental.wav> [-o out.wav]
#                    [--vocal-gain -3] [--inst-gain -3]
#
# 说明：ACE-Step 的 cover 输出通常已经是完整混音，只有在
#       "UVR 分离 → 只对干声做 cover" 的工作流下才需要本脚本把人声压回原伴奏。
set -euo pipefail

if [[ $# -lt 2 ]]; then
  sed -n '2,8p' "${BASH_SOURCE[0]}" >&2
  exit 1
fi

VOCAL="$1"; INST="$2"; shift 2
OUT="out/mix.wav"
VOCAL_GAIN="-3dB"
INST_GAIN="-3dB"

while [[ $# -gt 0 ]]; do
  case "$1" in
    -o|--out) OUT="$2"; shift 2 ;;
    --vocal-gain) VOCAL_GAIN="$2"; shift 2 ;;
    --inst-gain) INST_GAIN="$2"; shift 2 ;;
    *) echo "未知参数：$1" >&2; exit 1 ;;
  esac
done

for f in "$VOCAL" "$INST"; do
  [[ -f "$f" ]] || { echo "找不到文件：$f" >&2; exit 1; }
done

command -v ffmpeg >/dev/null 2>&1 || { echo "需要 ffmpeg：brew install ffmpeg" >&2; exit 1; }

mkdir -p "$(dirname "$OUT")"

ffmpeg -hide_banner -loglevel warning -y \
  -i "$VOCAL" -i "$INST" \
  -filter_complex "[0:a]volume=${VOCAL_GAIN},aformat=sample_rates=44100:channel_layouts=stereo[v]; \
                   [1:a]volume=${INST_GAIN},aformat=sample_rates=44100:channel_layouts=stereo[i]; \
                   [v][i]amix=inputs=2:duration=longest:normalize=0,alimiter=limit=0.97[out]" \
  -map "[out]" -c:a pcm_s16le "$OUT"

echo "==> 输出：$OUT"
