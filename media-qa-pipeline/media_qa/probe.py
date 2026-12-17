"""Media inspection wrappers for ffprobe, ffmpeg signal analysis, and Pillow."""

import json
import re
import subprocess
from pathlib import Path
from typing import Any, Dict, List, Optional

from PIL import Image, ImageStat


VIDEO_EXTENSIONS = {".mp4", ".mov", ".mkv", ".webm", ".m4v", ".avi"}
AUDIO_EXTENSIONS = {".mp3", ".wav", ".flac", ".m4a", ".aac", ".ogg", ".opus"}
IMAGE_EXTENSIONS = {".png", ".jpg", ".jpeg", ".webp"}


def _run_cmd(cmd: List[str]) -> subprocess.CompletedProcess:
    return subprocess.run(cmd, capture_output=True, text=True, check=False)


def parse_fps(rate: Optional[str]) -> float:
    """Parse an ffprobe rational frame-rate string like '30000/1001'."""
    if not rate or rate in ("0/0", "N/A"):
        return 0.0
    if "/" in rate:
        num, den = rate.split("/", 1)
        den_val = float(den)
        return float(num) / den_val if den_val else 0.0
    return float(rate)


def ffprobe_metadata(path: Path) -> Dict[str, Any]:
    """Return full JSON metadata from ffprobe for a media file."""
    cmd = [
        "ffprobe",
        "-v", "error",
        "-print_format", "json",
        "-show_format",
        "-show_streams",
        str(path),
    ]
    proc = _run_cmd(cmd)
    if proc.returncode != 0:
        raise RuntimeError(f"ffprobe failed on {path.name}: {proc.stderr.strip()}")
    return json.loads(proc.stdout)


def analyze_audio_levels(path: Path) -> Dict[str, Optional[float]]:
    """Run ffmpeg volumedetect filter and parse mean/max volume in dB."""
    cmd = [
        "ffmpeg",
        "-hide_banner",
        "-nostats",
        "-i", str(path),
        "-af", "volumedetect",
        "-f", "null",
        "-",
    ]
    proc = _run_cmd(cmd)
    stderr = proc.stderr

    mean_match = re.search(r"mean_volume:\s*(-?\d+(?:\.\d+)?|-inf)\s*dB", stderr)
    max_match = re.search(r"max_volume:\s*(-?\d+(?:\.\d+)?|-inf)\s*dB", stderr)

    def _to_float(match: Optional[re.Match]) -> Optional[float]:
        if not match:
            return None
        val = match.group(1)
        return float("-inf") if val == "-inf" else float(val)

    return {
        "mean_volume_db": _to_float(mean_match),
        "max_volume_db": _to_float(max_match),
    }


def detect_black_ratio(path: Path, duration_s: float, min_black_s: float = 0.2) -> float:
    """Measure total black-screen duration ratio using ffmpeg blackdetect."""
    if duration_s <= 0:
        return 0.0
    cmd = [
        "ffmpeg",
        "-hide_banner",
        "-nostats",
        "-i", str(path),
        "-vf", f"blackdetect=d={min_black_s}:pix_th=0.10",
        "-an",
        "-f", "null",
        "-",
    ]
    proc = _run_cmd(cmd)
    black_total = sum(
        float(m.group(1))
        for m in re.finditer(r"black_duration:(\d+(?:\.\d+)?)", proc.stderr)
    )
    return min(black_total / duration_s, 1.0)


def inspect_image(path: Path) -> Dict[str, Any]:
    """Extract technical and basic visual quality metrics from an image via Pillow."""
    size_mb = path.stat().st_size / (1024 * 1024)
    with Image.open(path) as img:
        width, height = img.size
        img_format = img.format or ""
        mode = img.mode
        gray = img.convert("L")
        stat = ImageStat.Stat(gray)
        luma_stddev = float(stat.stddev[0])
        luma_mean = float(stat.mean[0])

    return {
        "width": width,
        "height": height,
        "format": img_format.upper(),
        "mode": mode,
        "file_size_mb": round(size_mb, 3),
        "luma_mean": round(luma_mean, 2),
        "luma_stddev": round(luma_stddev, 2),
    }


def extract_contact_frame(video_path: Path, out_path: Path, timestamp_s: float = 0.5) -> Path:
    """Extract a single preview JPEG frame from a video for visual review."""
    out_path.parent.mkdir(parents=True, exist_ok=True)
    cmd = [
        "ffmpeg",
        "-y",
        "-hide_banner",
        "-loglevel", "error",
        "-ss", str(max(timestamp_s, 0.0)),
        "-i", str(video_path),
        "-frames:v", "1",
        str(out_path),
    ]
    proc = _run_cmd(cmd)
    if proc.returncode != 0:
        raise RuntimeError(f"Frame extraction failed for {video_path.name}: {proc.stderr.strip()}")
    return out_path
