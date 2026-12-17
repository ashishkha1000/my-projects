# Media QA Pipeline — Automated Audio, Video & Image Validator

A lightweight, CI-ready Python pipeline that inspects media deliverables using **FFprobe**, **FFmpeg** signal filters, and **Pillow**, evaluates them against declarative spec presets, and emits structured **JSON** and **Markdown** QA reports.

Built for reproducible validation of YouTube videos, vertical Shorts/Reels, UGC assets, audio masters, and thumbnails.

## Checks Covered

- **Video (`ffprobe` + `ffmpeg`):** resolution floor, aspect-ratio tolerance, codec (`h264`/`hevc`/`vp9`), pixel format (`yuv420p`), frame rate bounds, duration bounds, and `blackdetect` blank-screen ratio.
- **Audio (`ffprobe` + `volumedetect`):** required stream presence, codec, sample rate, channel count, duration, mean volume (catches near-silent exports), and peak volume (flags clipping).
- **Images (`Pillow`):** dimensions, aspect ratio, format (`PNG`/`JPEG`/`WEBP`), color mode, file size limit, and luminance variance (catches flat/blank renders).
- **Review Artifacts:** optional JPEG contact-frame extraction (`--extract-frames`) plus `qa_report.json` and `qa_report.md`.

## Requirements

- Python 3.10+
- `ffmpeg` and `ffprobe` on `PATH`
- Python packages: `pip install -r requirements.txt`

## Usage

```bash
# Validate a folder of assets against default presets and write reports
python -m media_qa.cli ../samples --out reports --extract-frames

# Validate a vertical Short / UGC reel
python -m media_qa.cli ../samples/ugc-serum-sample.mp4 --video-preset ugc_reel --out reports
```

Exit codes: `0` when all assets pass/warn, `1` when any check fails, `2` for invalid input paths.

## Built-in Presets

- **Video:** `youtube_16x9`, `shorts_9x16`, `ugc_reel`
- **Audio:** `audio_master`
- **Image:** `thumbnail_16x9`, `image_any`

## Automated Tests

The test suite programmatically generates synthetic test videos, WAV audio, and PNG thumbnails using `ffmpeg` and `Pillow`, then asserts pass/fail detection, report generation, and CLI exit codes:

```bash
pytest -v
# or with zero extra test dependencies:
python3 -m unittest discover -s tests -v
```
