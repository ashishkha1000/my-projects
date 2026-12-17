# Media Transcode Pipeline — Automated Video/Audio Mastering & Reframing

A companion Python pipeline to `media-qa-pipeline` that **transforms and masters** raw video/audio assets into platform-ready deliverables using **FFmpeg** filtergraphs and **Pillow**, emitting a reproducible `manifest.json` with verified stream metrics.

## Deliverables Produced per Input Video

- **Landscape 16:9 Master (`*_master_16x9.mp4`):** letterbox-safe scale/pad, H.264 `yuv420p`, `+faststart`, EBU R128 loudness normalization (`loudnorm` to `-16 LUFS`), 48 kHz AAC.
- **Vertical 9:16 Reel/Short (`*_reel_9x16.mp4`):** smart reframing in either **`blur`** (blurred background pillarbox) or **`crop`** (center-crop) mode, `-14 LUFS` loudness normalization.
- **Audio Master Stem (`*_audio_master.wav`):** 48 kHz stereo `pcm_s16le` loudness-normalized audio extract (automatically skipped on video-only clips).
- **Timestamped Contact Sheet (`*_contact_sheet.png`):** evenly sampled frames stitched with Pillow for fast visual QA.
- **Build Manifest (`manifest.json`):** `ffprobe`-verified specs and byte sizes for source and all outputs.

## Usage

```bash
python -m media_transcode.cli ../samples/ugc-serum-sample.mp4 --out dist_media --vertical-mode blur
```

## Automated Tests

Tests programmatically synthesize AV and video-only fixtures via FFmpeg `lavfi`, run every transform, and verify codecs, pixel formats, dimensions, sample rates, contact sheets, and manifest output:

```bash
pytest -v
# or zero extra dependencies:
python3 -m unittest discover -s tests -v
```
