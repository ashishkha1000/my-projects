"""Command-line interface for Media Transcode Pipeline."""

import argparse
import json
import sys
from pathlib import Path

from .pipeline import run_mastering_job


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(
        prog="media_transcode",
        description="Generate loudness-normalized 16:9, 9:16, audio stem, and contact-sheet deliverables.",
    )
    parser.add_argument("source", type=Path, help="Input video file")
    parser.add_argument("--out", type=Path, default=Path("dist_media"), help="Output directory")
    parser.add_argument(
        "--vertical-mode",
        choices=("blur", "crop"),
        default="blur",
        help="How to frame vertical 9:16 output",
    )
    parser.add_argument("--skip-audio-stem", action="store_true", help="Do not export WAV audio stem")
    args = parser.parse_args(argv)

    if not args.source.is_file():
        print(f"Error: source file not found: {args.source}", file=sys.stderr)
        return 2

    manifest = run_mastering_job(
        src=args.source,
        out_dir=args.out,
        vertical_mode=args.vertical_mode,
        include_audio_stem=not args.skip_audio_stem,
    )
    print(json.dumps({"outputs": list(manifest["outputs"].keys())}, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
