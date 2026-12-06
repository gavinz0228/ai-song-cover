# AI Song Cover

A local AI song-cover pipeline. Give it an **instrumental, lyrics, and a style description**, and it renders a
new vocal take with the open-source [ACE-Step 1.5](https://github.com/ACE-Music/ACE-Step-1.5) `cover` task, then
mixes the result back against the instrumental with ffmpeg.

This repo contains no model weights and no audio assets — only:

- a reproducible local pipeline (install → generate → mix)
- a job config template (`config/cover.example.toml`)
- notes on parameters and pitfalls

## Two routes: pick one first

| Goal | Recommended | Notes |
| --- | --- | --- |
| "Sounds exactly like a specific singer" (voice cloning) | **RVC / so-vits-svc / Seed-VC** | Source separation plus a trained or zero-shot target voice; best phrasing and emotion. `mix.sh` here works for that workflow too |
| "Rearrange the song / change the delivery / full remake" | **ACE-Step 1.5 (this repo)**, Suno Cover, Mureka | Regenerates vocals with the instrumental as reference; style is controllable, voice is not a precise clone |
| Commercial delivery, minimal effort | Suno / ElevenLabs Music | Easiest, at the cost of subscription and licensing constraints |

This repo implements the second route, fully local and open source.

## Pipeline

```
instrumental.wav
        │
        ├─ optional: UVR separation, cover only the dry vocal for a more stable result
        ▼
ACE-Step cover task ──► output/*.wav
        │
        ▼
ffmpeg mix (vocal + original instrumental) ──► final track
```

## Requirements

- Python 3.11–3.12 (managed by `uv`)
- A CUDA GPU is recommended; Apple Silicon works via MPS (turbo weights are ~4.8 GB, 16 GB RAM is comfortable)
- Disk: ~10–18 GB for models, plus outputs
- Models download on first run (`acestep-download`)

## Quick start

```bash
# 1) Install: clone ACE-Step 1.5 into vendor/ and sync deps (~5–10 min, models excluded)
./scripts/setup.sh

# 2) Download models (~10 GB; skip if you already have checkpoints)
./scripts/setup.sh --download

# 3) Prepare inputs
#    - instrumental: 44.1 kHz stereo wav/mp3
#    - lyrics: plain text, one line per phrase, see lyrics/example.txt
#    - copy and edit the job config
cp config/cover.example.toml config/my-cover.toml

# 4) Generate
./scripts/cover.sh config/my-cover.toml

# 5) Mix (fold the generated vocal back into the instrumental)
./scripts/mix.sh output/<generated>.wav path/to/instrumental.wav -o out/final.wav
```

Environment variables for `scripts/setup.sh`:

| Variable | Default | Purpose |
| --- | --- | --- |
| `ACE_STEP_DIR` | `vendor/ACE-Step-1.5` | ACE-Step source checkout |
| `ACE_STEP_REPO` | `https://github.com/ACE-Music/ACE-Step-1.5.git` | Upstream repo |
| `ACE_CHECKPOINTS_DIR` | `$ACE_STEP_DIR/checkpoints` | Model directory; point it at existing weights to reuse them |

Environment variables for `scripts/cover.sh`:

| Variable | Default | Purpose |
| --- | --- | --- |
| `ACE_STEP_DIR` | `vendor/ACE-Step-1.5` | Same as above |
| `ACE_PYTHON` | `$ACE_STEP_DIR/.venv/bin/python` | Interpreter path; set this to reuse an existing venv/conda env |

## Job config

Every key in `config/cover.example.toml` maps to an ACE-Step `GenerationParams` field:

| Key | Meaning |
| --- | --- |
| `task_type` | Always `cover` |
| `src_audio` | Reference audio path. `~` is expanded; relative paths resolve from the working directory |
| `caption` | Style description: genre, vocal gender, mood, BPM — e.g. `Mandarin pop ballad, male vocal, emotional, 72 BPM` |
| `lyrics` | Lyrics file path (relative to the config file) or inline lyrics text |
| `audio_cover_strength` | How strongly to keep the reference. 0.2–0.3 leans to style transfer, 0.4–0.6 keeps the original structure, too high sounds smeared |
| `duration` | Target length in seconds; match the instrumental, or -1 to let the model decide |
| `vocal_language` | `zh` / `en` / `ja` / `unknown` |
| `inference_steps` | 8 is enough for turbo; higher is slower |
| `seed` | Fix it for A/B comparisons, -1 for random |
| `save_dir` | Output directory, relative to the ACE-Step project root |

Tuning notes:

1. Fix `seed` and `inference_steps` first; vary only `audio_cover_strength` and listen for structural drift.
2. If the structure is right but the voice is not, change the vocal description in `caption` (gender, timbre, delivery) — more effective than tweaking strength.
3. For harsh choruses or sibilance, normalize loudness after generation (ACE-Step enables `enable_normalization` by default, target -1 dB).

## Layout

```
ai-song-cover/
├── config/cover.example.toml   # job template
├── lyrics/example.txt          # lyric format example
├── scripts/setup.sh            # install ACE-Step + models
├── scripts/cover.sh            # run one cover job
├── scripts/mix.sh              # ffmpeg mixdown
└── vendor/ACE-Step-1.5/        # cloned by setup.sh, gitignored
```

## FAQ

- **Model download interrupted**: rerun `./scripts/setup.sh --download`; partial shards resume. `cover` does not use the 5Hz LM, so an incomplete LM does not block generation.
- **`--src_audio is required`**: `task_type = "cover"` requires `src_audio`, and `caption` must not be empty.
- **Structure drifts from the original**: lower `audio_cover_strength`, and make sure `duration` matches the instrumental length.
- **Slow or OOM on MPS**: keep `inference_steps` at 8, avoid LM options (`cover` never uses the LM), or move to a CUDA machine.

## Licensing and copyright

Only use material you own or are licensed to use. Whether a generated cover can be published depends on the
underlying composition rights, the instrumental license, and platform rules.

## License

MIT for the scripts and docs in this repo. ACE-Step 1.5 is governed by its own license.
