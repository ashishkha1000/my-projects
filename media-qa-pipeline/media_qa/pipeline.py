"""Batch media QA pipeline runner with JSON and Markdown reporting."""

import json
from pathlib import Path
from typing import Any, Dict, List, Optional

from .probe import (
    AUDIO_EXTENSIONS,
    IMAGE_EXTENSIONS,
    VIDEO_EXTENSIONS,
    extract_contact_frame,
)
from .specs import PRESETS, AudioSpec, ImageSpec, VideoSpec
from .validator import AssetReport, validate_audio, validate_image, validate_video


def _render_markdown(summary: Dict[str, Any]) -> str:
    lines = [
        "# Media QA Report",
        "",
        f"- **Assets scanned:** {summary['total']}",
        f"- **PASS:** {summary['passed']} | **WARN:** {summary['warned']} | **FAIL:** {summary['failed']}",
        "",
        "| File | Type | Spec | Status | Failed/Warn Checks |",
        "|---|---|---|---|---|",
    ]
    for asset in summary["assets"]:
        issues = [
            f"{c['name']} ({c['actual']} vs {c['expected']})"
            for c in asset["checks"]
            if c["status"] != "PASS"
        ]
        issue_str = "; ".join(issues) if issues else "—"
        lines.append(
            f"| `{asset['file']}` | {asset['media_type']} | {asset['spec']} | **{asset['status']}** | {issue_str} |"
        )
    return "\n".join(lines) + "\n"


def run_pipeline(
    target: Path,
    video_spec: Optional[VideoSpec] = None,
    audio_spec: Optional[AudioSpec] = None,
    image_spec: Optional[ImageSpec] = None,
    out_dir: Optional[Path] = None,
    extract_frames: bool = False,
) -> Dict[str, Any]:
    """Validate a single media file or all supported media files inside a directory."""
    v_spec = video_spec or PRESETS["youtube_16x9"]
    a_spec = audio_spec or PRESETS["audio_master"]
    i_spec = image_spec or PRESETS["thumbnail_16x9"]

    files = [target] if target.is_file() else sorted(p for p in target.iterdir() if p.is_file())
    reports: List[AssetReport] = []

    for path in files:
        ext = path.suffix.lower()
        if ext in VIDEO_EXTENSIONS:
            reports.append(validate_video(path, v_spec))
            if extract_frames and out_dir is not None:
                extract_contact_frame(path, out_dir / "frames" / f"{path.stem}.jpg")
        elif ext in AUDIO_EXTENSIONS:
            reports.append(validate_audio(path, a_spec))
        elif ext in IMAGE_EXTENSIONS:
            reports.append(validate_image(path, i_spec))

    summary = {
        "total": len(reports),
        "passed": sum(1 for r in reports if r.status == "PASS"),
        "warned": sum(1 for r in reports if r.status == "WARN"),
        "failed": sum(1 for r in reports if r.status == "FAIL"),
        "assets": [r.to_dict() for r in reports],
    }

    if out_dir is not None:
        out_dir.mkdir(parents=True, exist_ok=True)
        (out_dir / "qa_report.json").write_text(json.dumps(summary, indent=2), encoding="utf-8")
        (out_dir / "qa_report.md").write_text(_render_markdown(summary), encoding="utf-8")

    return summary
