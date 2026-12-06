# AI Song Cover

本地运行的 AI 翻唱（AI cover）工具链：给定**伴奏 + 歌词 + 风格描述**，用开源模型
[ACE-Step 1.5](https://github.com/ACE-Music/ACE-Step-1.5) 的 `cover` 任务重新生成一版人声演唱，
再用 ffmpeg 与伴奏混音，得到"换人唱 / 换唱法 / 换编曲"的成品。

仓库本身不含模型权重和音频素材，只包含：

- 一条可复现的本地流水线（安装 → 生成 → 混音）
- 任务配置模板（`config/cover.example.toml`）
- 参数与踩坑说明

## 两种翻唱路线（先选路线，再动手）

| 目标 | 推荐方案 | 特点 |
| --- | --- | --- |
| "听起来就是某个人在唱"（音色克隆） | **RVC / so-vits-svc / Seed-VC** | 人声分离 + 目标歌手素材训练或零样本转换，咬字情感最像；本仓库的下游混音脚本同样适用 |
| "重新编曲 / 换唱法 / 整首重制" | **ACE-Step 1.5（本仓库）**、Suno Cover、Mureka | 用伴奏做参考重新生成人声，风格可控；音色不是精准克隆 |
| 直接商用、不想折腾 | Suno / ElevenLabs Music 等 | 最省事，代价是订阅成本与版权约束 |

本仓库走第二条路线的本地开源实现。

## 流程

```
伴奏 (instrumental.wav)
        │
        ├─ 可选：UVR 分离出人声/和声，只对干声做 cover，质感更稳
        ▼
ace step cover 任务 ──► 生成结果 output/*.wav
        │
        ▼
ffmpeg 混音（人声 + 原伴奏）──► 成品
```

## 环境要求

- Python 3.11–3.12（`uv` 会自动管理）
- 推荐 CUDA GPU；Apple Silicon 走 MPS 可跑（turbo 模型约 4.8 GB 权重，内存 16 GB 起更稳）
- 磁盘：模型约 10–18 GB，音频输出另计
- 首次运行会自动下载模型（`acestep-download`）

## 快速开始

```bash
# 1) 安装：克隆 ACE-Step 1.5 到 vendor/ 并同步依赖（约 5–10 分钟，不含模型）
./scripts/setup.sh

# 2) 下载模型（约 10 GB；已有 checkpoints 可跳过）
./scripts/setup.sh --download

# 3) 准备素材
#    - 伴奏：44.1kHz 立体声 wav/mp3
#    - 歌词：纯文本，一行一句，见 lyrics/example.txt
#    - 复制并修改任务配置
cp config/cover.example.toml config/my-cover.toml

# 4) 生成
./scripts/cover.sh config/my-cover.toml

# 5) 混音（把生成人声压回原伴奏）
./scripts/mix.sh output/<generated>.wav path/to/instrumental.wav -o out/final.wav
```

`scripts/setup.sh` 支持以下环境变量：

| 变量 | 默认值 | 说明 |
| --- | --- | --- |
| `ACE_STEP_DIR` | `vendor/ACE-Step-1.5` | ACE-Step 源码目录 |
| `ACE_STEP_REPO` | `https://github.com/ACE-Music/ACE-Step-1.5.git` | 上游仓库 |
| `ACE_CHECKPOINTS_DIR` | `$ACE_STEP_DIR/checkpoints` | 模型目录，可指向已有权重复用 |

`scripts/cover.sh` 的环境变量：

| 变量 | 默认值 | 说明 |
| --- | --- | --- |
| `ACE_STEP_DIR` | `vendor/ACE-Step-1.5` | 同上 |
| `ACE_PYTHON` | `$ACE_STEP_DIR/.venv/bin/python` | 解释器路径（已有 conda/venv 可直接指定） |

## 任务配置说明

`config/cover.example.toml` 的每一项都对应 ACE-Step `GenerationParams`：

| 键 | 作用 |
| --- | --- |
| `task_type` | 固定为 `cover` |
| `src_audio` | 伴奏/参考音频路径，支持 `~`，相对路径按执行目录解析 |
| `caption` | 风格描述：曲风、人声性别、情绪、BPM，例如 `Mandarin pop ballad, male vocal, emotional, 72 BPM` |
| `lyrics` | 歌词文件路径（相对配置文件目录）或直接写歌词文本 |
| `audio_cover_strength` | 对参考音频的保留强度。0.2–0.3 偏风格迁移，0.4–0.6 更贴近原曲结构，过高会"糊" |
| `duration` | 目标时长（秒），建议与伴奏一致；-1 由模型决定 |
| `vocal_language` | `zh` / `en` / `ja` / `unknown` |
| `inference_steps` | turbo 模型 8 步即可；越高越慢 |
| `seed` | 固定种子便于对比，-1 为随机 |
| `save_dir` | 输出目录（相对 ACE-Step 项目根） |

调参经验：

1. 先固定 `seed` 和 `inference_steps`，只调 `audio_cover_strength`，听结构是否跑偏。
2. 结构对了但人声不好听，改 `caption` 里的人声描述（性别、音色、唱法）比调强度更有效。
3. 副歌爆音或齿音重，输出后做一次响度归一（ACE-Step 默认开启 `enable_normalization`，目标 -1 dB）。

## 目录结构

```
ai-song-cover/
├── config/cover.example.toml   # 任务模板
├── lyrics/example.txt          # 歌词格式示例
├── scripts/setup.sh            # 安装 ACE-Step + 模型
├── scripts/cover.sh            # 执行一次 cover 任务
├── scripts/mix.sh              # ffmpeg 混音
└── vendor/ACE-Step-1.5/        # setup.sh 克隆，已 gitignore
```

## 常见问题

- **模型下载中断**：重新执行 `./scripts/setup.sh --download`，已下载分片会续传；`cover` 任务不需要 5Hz LM，LM 未下完不影响生成。
- **`--src_audio is required`**：`task_type = "cover"` 必须提供 `src_audio`，且 `caption` 不能为空。
- **生成结果和原曲结构不一致**：降低 `audio_cover_strength`，或先确认伴奏长度与 `duration` 一致。
- **MPS 上很慢/OOM**：把 `inference_steps` 降到 8，关闭 LM 相关选项（`cover` 本来就不走 LM），或改用 CUDA 机器。

## 版权

只处理你拥有使用权或已获授权的音乐素材。生成的翻唱是否可发布，取决于原曲的词曲版权、伴奏授权与平台规则。

## License

MIT（本仓库脚本与文档）。上游 ACE-Step 1.5 遵循其自身许可证。
