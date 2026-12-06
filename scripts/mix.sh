#!/usr/bin/env bash
# Mix the generated vocal with the instrumental.
#   ./scripts/mix.sh <generated.wav> <instrumental.wav> [-o out.wav]
#                    [--vocal-gain -3dB] [--inst-gain -3dB]
#
# Note: ACE-Step cover output is usually a full mix already. This script is for
# the "UVR separation -> cover the dry vocal -> mix back" workflow.
set -euo pipefail

if [[ $# -lt 2 ]]; then
  sed -n '2,6p' "${BASH_SOURCE[0]}" >&2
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
    *) echo "Unknown option: $1" >&2; exit 1 ;;
  esac
done

for f in "$VOCAL" "$INST"; do
  [[ -f "$f" ]] || { echo "File not found: $f" >&2; exit 1; }
done

command -v ffmpeg >/dev/null 2>&1 || { echo "ffmpeg is required: brew install ffmpeg" >&2; exit 1; }

mkdir -p "$(dirname "$OUT")"

ffmpeg -hide_banner -loglevel warning -y \
  -i "$VOCAL" -i "$INST" \
  -filter_complex "[0:a]volume=${VOCAL_GAIN},aformat=sample_rates=44100:channel_layouts=stereo[v]; \
                   [1:a]volume=${INST_GAIN},aformat=sample_rates=44100:channel_layouts=stereo[i]; \
                   [v][i]amix=inputs=2:duration=longest:normalize=0,alimiter=limit=0.97[out]" \
  -map "[out]" -c:a pcm_s16le "$OUT"

echo "==> Output: $OUT"
