"""Command-line interface for Media QA Pipeline."""

import argparse
import json
import sys
from pathlib import Path

from .pipeline import run_pipeline
from .specs import PRESETS, AudioSpec, ImageSpec, VideoSpec


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="media_qa",
        description="Automated technical QA checks for audio, video, and image deliverables.",
    )
    parser.add_argument("target", type=Path, help="Media file or directory to inspect")
    parser.add_argument(
        "--video-preset",
        choices=[k for k, v in PRESETS.items() if isinstance(v, VideoSpec)],
        default="youtube_16x9",
        help="Validation preset for video files",
    )
    parser.add_argument(
        "--audio-preset",
        choices=[k for k, v in PRESETS.items() if isinstance(v, AudioSpec)],
        default="audio_master",
        help="Validation preset for audio files",
    )
    parser.add_argument(
        "--image-preset",
        choices=[k for k, v in PRESETS.items() if isinstance(v, ImageSpec)],
        default="thumbnail_16x9",
        help="Validation preset for image files",
    )
    parser.add_argument("--out", type=Path, default=None, help="Output directory for JSON/MD reports")
    parser.add_argument("--extract-frames", action="store_true", help="Extract preview frame per video")
    return parser


def main(argv=None) -> int:
    args = build_parser().parse_args(argv)
    if not args.target.exists():
        print(f"Error: target does not exist: {args.target}", file=sys.stderr)
        return 2

    summary = run_pipeline(
        target=args.target,
        video_spec=PRESETS[args.video_preset],
        audio_spec=PRESETS[args.audio_preset],
        image_spec=PRESETS[args.image_preset],
        out_dir=args.out,
        extract_frames=args.extract_frames,
    )
    print(json.dumps({k: summary[k] for k in ("total", "passed", "warned", "failed")}, indent=2))
    return 0 if summary["failed"] == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
