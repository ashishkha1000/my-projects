"""End-to-end mastering job runner producing multi-format deliverables and a JSON manifest."""

import json
from pathlib import Path
from typing import Any, Dict

from .transforms import (
    build_contact_sheet,
    extract_audio_master,
    probe_summary,
    render_landscape_master,
    render_vertical_reel,
)


def run_mastering_job(
    src: Path,
    out_dir: Path,
    vertical_mode: str = "blur",
    include_audio_stem: bool = True,
) -> Dict[str, Any]:
    """Generate landscape master, 9:16 vertical reel, contact sheet, and optional WAV stem."""
    out_dir.mkdir(parents=True, exist_ok=True)
    stem = src.stem
    src_info = probe_summary(src)

    landscape_path = render_landscape_master(src, out_dir / f"{stem}_master_16x9.mp4")
    vertical_path = render_vertical_reel(src, out_dir / f"{stem}_reel_9x16.mp4", mode=vertical_mode)
    sheet_path = build_contact_sheet(src, out_dir / f"{stem}_contact_sheet.png")

    outputs: Dict[str, Any] = {
        "landscape_16x9": probe_summary(landscape_path),
        "vertical_9x16": probe_summary(vertical_path),
        "contact_sheet": {
            "file": sheet_path.name,
            "size_bytes": sheet_path.stat().st_size,
        },
    }

    if include_audio_stem and src_info["audio_codec"] is not None:
        audio_path = extract_audio_master(src, out_dir / f"{stem}_audio_master.wav")
        outputs["audio_master"] = probe_summary(audio_path)

    manifest = {
        "source": src_info,
        "vertical_mode": vertical_mode,
        "outputs": outputs,
    }
    (out_dir / "manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    return manifest
