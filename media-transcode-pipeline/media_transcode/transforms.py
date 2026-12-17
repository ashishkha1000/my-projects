"""FFmpeg and Pillow media transformation utilities with reproducible outputs."""

import json
import math
import subprocess
from pathlib import Path
from typing import Any, Dict, List

from PIL import Image, ImageDraw


def _run(cmd: List[str]) -> subprocess.CompletedProcess:
    proc = subprocess.run(cmd, capture_output=True, text=True, check=False)
    if proc.returncode != 0:
        raise RuntimeError(f"Command failed ({' '.join(cmd[:4])}): {proc.stderr.strip()}")
    return proc


def probe_summary(path: Path) -> Dict[str, Any]:
    """Return concise container and stream metrics via ffprobe."""
    proc = _run([
        "ffprobe", "-v", "error", "-print_format", "json",
        "-show_format", "-show_streams", str(path),
    ])
    data = json.loads(proc.stdout)
    streams = data.get("streams", [])
    fmt = data.get("format", {})
    v = next((s for s in streams if s.get("codec_type") == "video"), None)
    a = next((s for s in streams if s.get("codec_type") == "audio"), None)
    return {
        "file": path.name,
        "size_bytes": int(fmt.get("size") or path.stat().st_size),
        "duration_s": round(float(fmt.get("duration") or 0.0), 3),
        "video_codec": (v.get("codec_name") if v else None),
        "pix_fmt": (v.get("pix_fmt") if v else None),
        "width": (int(v["width"]) if v and v.get("width") else None),
        "height": (int(v["height"]) if v and v.get("height") else None),
        "audio_codec": (a.get("codec_name") if a else None),
        "sample_rate": (int(a["sample_rate"]) if a and a.get("sample_rate") else None),
    }


def _has_audio_stream(path: Path) -> bool:
    return probe_summary(path)["audio_codec"] is not None


def render_landscape_master(
    src: Path,
    dst: Path,
    width: int = 1280,
    height: int = 720,
    fps: int = 30,
    target_lufs: float = -16.0,
) -> Path:
    """Normalize a clip into a web-ready H.264/AAC yuv420p landscape master."""
    dst.parent.mkdir(parents=True, exist_ok=True)
    vf = (
        f"scale={width}:{height}:force_original_aspect_ratio=decrease,"
        f"pad={width}:{height}:(ow-iw)/2:(oh-ih)/2,fps={fps},format=yuv420p"
    )
    cmd = [
        "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
        "-i", str(src),
        "-vf", vf,
        "-c:v", "libx264", "-preset", "veryfast", "-crf", "22",
        "-movflags", "+faststart",
    ]
    if _has_audio_stream(src):
        cmd += ["-af", f"loudnorm=I={target_lufs}:TP=-1.5:LRA=11", "-c:a", "aac", "-ar", "48000", "-b:a", "160k"]
    else:
        cmd += ["-an"]
    cmd.append(str(dst))
    _run(cmd)
    return dst


def render_vertical_reel(
    src: Path,
    dst: Path,
    width: int = 720,
    height: int = 1280,
    fps: int = 30,
    mode: str = "blur",
    target_lufs: float = -14.0,
) -> Path:
    """Reframe video into 9:16 vertical format using center-crop or blurred background."""
    dst.parent.mkdir(parents=True, exist_ok=True)
    if mode == "crop":
        vf = (
            f"scale=-2:{height},crop={width}:{height},fps={fps},format=yuv420p"
        )
        cmd = [
            "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
            "-i", str(src), "-vf", vf,
        ]
    else:
        fc = (
            f"[0:v]scale={width}:{height}:force_original_aspect_ratio=increase,"
            f"crop={width}:{height},boxblur=18:2[bg];"
            f"[0:v]scale={width}:{height}:force_original_aspect_ratio=decrease[fg];"
            f"[bg][fg]overlay=(W-w)/2:(H-h)/2,fps={fps},format=yuv420p[outv]"
        )
        cmd = [
            "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
            "-i", str(src), "-filter_complex", fc, "-map", "[outv]",
        ]
        if _has_audio_stream(src):
            cmd += ["-map", "0:a:0"]

    cmd += ["-c:v", "libx264", "-preset", "veryfast", "-crf", "22", "-movflags", "+faststart"]
    if _has_audio_stream(src):
        cmd += ["-af", f"loudnorm=I={target_lufs}:TP=-1.5:LRA=11", "-c:a", "aac", "-ar", "48000", "-b:a", "160k"]
    else:
        cmd += ["-an"]
    cmd.append(str(dst))
    _run(cmd)
    return dst


def extract_audio_master(
    src: Path,
    dst: Path,
    sample_rate: int = 48000,
    target_lufs: float = -16.0,
) -> Path:
    """Extract loudness-normalized WAV/PCM audio stem from a media file."""
    if not _has_audio_stream(src):
        raise ValueError(f"Source file has no audio stream: {src.name}")
    dst.parent.mkdir(parents=True, exist_ok=True)
    _run([
        "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
        "-i", str(src),
        "-vn",
        "-af", f"loudnorm=I={target_lufs}:TP=-1.5:LRA=11",
        "-ar", str(sample_rate),
        "-ac", "2",
        "-c:a", "pcm_s16le",
        str(dst),
    ])
    return dst


def build_contact_sheet(
    src: Path,
    dst: Path,
    cols: int = 2,
    rows: int = 2,
    thumb_width: int = 480,
) -> Path:
    """Sample evenly spaced frames and stitch them into a labeled PNG contact sheet."""
    dst.parent.mkdir(parents=True, exist_ok=True)
    duration = max(probe_summary(src)["duration_s"], 0.1)
    total = cols * rows
    tmp_dir = dst.parent / f".tmp_frames_{dst.stem}"
    tmp_dir.mkdir(parents=True, exist_ok=True)

    tiles: List[Image.Image] = []
    timestamps: List[float] = []
    try:
        for i in range(total):
            ts = round((i + 0.5) * duration / total, 2)
            timestamps.append(ts)
            frame_path = tmp_dir / f"frame_{i}.png"
            _run([
                "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
                "-ss", str(ts), "-i", str(src), "-frames:v", "1", str(frame_path),
            ])
            with Image.open(frame_path) as img:
                rgb = img.convert("RGB")
                ratio = thumb_width / max(rgb.width, 1)
                resized = rgb.resize((thumb_width, max(1, int(rgb.height * ratio))))
                draw = ImageDraw.Draw(resized)
                draw.rectangle([6, 6, 94, 28], fill=(15, 23, 42))
                draw.text((12, 11), f"{ts:05.2f}s", fill=(255, 255, 255))
                tiles.append(resized)
    finally:
        for f in tmp_dir.glob("*"):
            f.unlink(missing_ok=True)
        tmp_dir.rmdir()

    tile_h = max(t.height for t in tiles)
    gutter = 8
    sheet = Image.new(
        "RGB",
        (cols * thumb_width + (cols + 1) * gutter, rows * tile_h + (rows + 1) * gutter),
        (17, 24, 39),
    )
    for idx, tile in enumerate(tiles):
        r, c = divmod(idx, cols)
        sheet.paste(tile, (gutter + c * (thumb_width + gutter), gutter + r * (tile_h + gutter)))
    sheet.save(dst, format="PNG")
    return dst
