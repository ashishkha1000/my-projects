"""Deterministic media validation engine producing structured QA reports."""

from dataclasses import asdict, dataclass, field
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

from .probe import (
    analyze_audio_levels,
    detect_black_ratio,
    ffprobe_metadata,
    inspect_image,
    parse_fps,
)
from .specs import AudioSpec, ImageSpec, VideoSpec


@dataclass
class CheckResult:
    name: str
    status: str  # "PASS" | "WARN" | "FAIL"
    actual: Any
    expected: str
    message: str = ""


@dataclass
class AssetReport:
    file: str
    media_type: str
    spec: str
    status: str
    checks: List[CheckResult] = field(default_factory=list)
    metrics: Dict[str, Any] = field(default_factory=dict)

    def to_dict(self) -> Dict[str, Any]:
        return {
            "file": self.file,
            "media_type": self.media_type,
            "spec": self.spec,
            "status": self.status,
            "metrics": self.metrics,
            "checks": [asdict(c) for c in self.checks],
        }


def _compute_overall(checks: List[CheckResult]) -> str:
    if any(c.status == "FAIL" for c in checks):
        return "FAIL"
    if any(c.status == "WARN" for c in checks):
        return "WARN"
    return "PASS"


def _check_aspect(width: int, height: int, expected: Optional[Tuple[int, int]], tol: float) -> CheckResult:
    if expected is None or height <= 0:
        return CheckResult("aspect_ratio", "PASS", f"{width}:{height}", "any", "No target aspect enforced")
    target = expected[0] / expected[1]
    actual = width / height
    rel_err = abs(actual - target) / target
    status = "PASS" if rel_err <= tol else "FAIL"
    msg = "" if status == "PASS" else f"Aspect drift {rel_err * 100:.1f}% exceeds {tol * 100:.1f}% tolerance"
    return CheckResult("aspect_ratio", status, round(actual, 4), f"{expected[0]}:{expected[1]} (±{tol*100:.0f}%)", msg)


def validate_video(path: Path, spec: VideoSpec) -> AssetReport:
    checks: List[CheckResult] = []
    meta = ffprobe_metadata(path)
    streams = meta.get("streams", [])
    fmt = meta.get("format", {})

    v_stream = next((s for s in streams if s.get("codec_type") == "video"), None)
    a_stream = next((s for s in streams if s.get("codec_type") == "audio"), None)

    if v_stream is None:
        checks.append(CheckResult("video_stream", "FAIL", None, "present", "No video stream found"))
        return AssetReport(path.name, "video", spec.name, "FAIL", checks)

    width = int(v_stream.get("width", 0))
    height = int(v_stream.get("height", 0))
    codec = (v_stream.get("codec_name") or "").lower()
    pix_fmt = (v_stream.get("pix_fmt") or "").lower()
    fps = round(parse_fps(v_stream.get("avg_frame_rate") or v_stream.get("r_frame_rate")), 3)
    duration = round(float(fmt.get("duration") or v_stream.get("duration") or 0.0), 3)

    checks.append(CheckResult(
        "resolution",
        "PASS" if (width >= spec.min_width and height >= spec.min_height) else "FAIL",
        f"{width}x{height}",
        f">={spec.min_width}x{spec.min_height}",
    ))
    checks.append(_check_aspect(width, height, spec.expected_aspect, spec.aspect_tolerance))
    checks.append(CheckResult(
        "video_codec",
        "PASS" if codec in spec.allowed_codecs else "FAIL",
        codec,
        "/".join(spec.allowed_codecs),
    ))
    checks.append(CheckResult(
        "pixel_format",
        "PASS" if pix_fmt in spec.allowed_pix_fmts else "WARN",
        pix_fmt,
        "/".join(spec.allowed_pix_fmts),
    ))
    checks.append(CheckResult(
        "frame_rate",
        "PASS" if (spec.min_fps <= fps <= spec.max_fps) else "FAIL",
        fps,
        f"{spec.min_fps}-{spec.max_fps} fps",
    ))
    checks.append(CheckResult(
        "duration",
        "PASS" if (spec.min_duration_s <= duration <= spec.max_duration_s) else "FAIL",
        duration,
        f"{spec.min_duration_s}-{spec.max_duration_s} s",
    ))

    black_ratio = round(detect_black_ratio(path, duration), 4)
    checks.append(CheckResult(
        "black_frame_ratio",
        "PASS" if black_ratio <= spec.max_black_ratio else "FAIL",
        black_ratio,
        f"<={spec.max_black_ratio}",
        "" if black_ratio <= spec.max_black_ratio else "Excessive black/blank frames detected",
    ))

    metrics: Dict[str, Any] = {
        "width": width,
        "height": height,
        "video_codec": codec,
        "pix_fmt": pix_fmt,
        "fps": fps,
        "duration_s": duration,
        "black_frame_ratio": black_ratio,
    }

    if a_stream is None:
        if spec.require_audio:
            checks.append(CheckResult("audio_stream", "FAIL", None, "present", "Required audio stream missing"))
    else:
        a_codec = (a_stream.get("codec_name") or "").lower()
        sample_rate = int(a_stream.get("sample_rate") or 0)
        levels = analyze_audio_levels(path)
        mean_db = levels["mean_volume_db"]
        peak_db = levels["max_volume_db"]
        metrics.update({
            "audio_codec": a_codec,
            "sample_rate": sample_rate,
            "mean_volume_db": mean_db,
            "max_volume_db": peak_db,
        })
        checks.append(CheckResult(
            "audio_codec",
            "PASS" if a_codec in spec.allowed_audio_codecs else "FAIL",
            a_codec,
            "/".join(spec.allowed_audio_codecs),
        ))
        checks.append(CheckResult(
            "audio_sample_rate",
            "PASS" if sample_rate >= spec.min_audio_sample_rate else "FAIL",
            sample_rate,
            f">={spec.min_audio_sample_rate} Hz",
        ))
        if mean_db is not None:
            checks.append(CheckResult(
                "audio_mean_volume",
                "PASS" if mean_db >= spec.min_mean_volume_db else "FAIL",
                mean_db,
                f">={spec.min_mean_volume_db} dB",
                "" if mean_db >= spec.min_mean_volume_db else "Audio track appears near-silent",
            ))
        if peak_db is not None:
            checks.append(CheckResult(
                "audio_peak_volume",
                "PASS" if peak_db <= spec.max_peak_volume_db else "WARN",
                peak_db,
                f"<={spec.max_peak_volume_db} dB",
                "" if peak_db <= spec.max_peak_volume_db else "Audio peaks close to clipping",
            ))

    return AssetReport(path.name, "video", spec.name, _compute_overall(checks), checks, metrics)


def validate_audio(path: Path, spec: AudioSpec) -> AssetReport:
    checks: List[CheckResult] = []
    meta = ffprobe_metadata(path)
    streams = meta.get("streams", [])
    fmt = meta.get("format", {})
    a_stream = next((s for s in streams if s.get("codec_type") == "audio"), None)

    if a_stream is None:
        checks.append(CheckResult("audio_stream", "FAIL", None, "present", "No audio stream found"))
        return AssetReport(path.name, "audio", spec.name, "FAIL", checks)

    codec = (a_stream.get("codec_name") or "").lower()
    sample_rate = int(a_stream.get("sample_rate") or 0)
    channels = int(a_stream.get("channels") or 0)
    duration = round(float(fmt.get("duration") or a_stream.get("duration") or 0.0), 3)
    levels = analyze_audio_levels(path)
    mean_db = levels["mean_volume_db"]
    peak_db = levels["max_volume_db"]

    checks.append(CheckResult("audio_codec", "PASS" if codec in spec.allowed_codecs else "FAIL", codec, "/".join(spec.allowed_codecs)))
    checks.append(CheckResult("sample_rate", "PASS" if sample_rate >= spec.min_sample_rate else "FAIL", sample_rate, f">={spec.min_sample_rate} Hz"))
    checks.append(CheckResult("channels", "PASS" if channels >= spec.min_channels else "FAIL", channels, f">={spec.min_channels}"))
    checks.append(CheckResult("duration", "PASS" if (spec.min_duration_s <= duration <= spec.max_duration_s) else "FAIL", duration, f"{spec.min_duration_s}-{spec.max_duration_s} s"))
    if mean_db is not None:
        checks.append(CheckResult("mean_volume_db", "PASS" if mean_db >= spec.min_mean_volume_db else "FAIL", mean_db, f">={spec.min_mean_volume_db} dB"))
    if peak_db is not None:
        checks.append(CheckResult("peak_volume_db", "PASS" if peak_db <= spec.max_peak_volume_db else "WARN", peak_db, f"<={spec.max_peak_volume_db} dB"))

    metrics = {
        "audio_codec": codec,
        "sample_rate": sample_rate,
        "channels": channels,
        "duration_s": duration,
        "mean_volume_db": mean_db,
        "max_volume_db": peak_db,
    }
    return AssetReport(path.name, "audio", spec.name, _compute_overall(checks), checks, metrics)


def validate_image(path: Path, spec: ImageSpec) -> AssetReport:
    info = inspect_image(path)
    checks: List[CheckResult] = [
        CheckResult(
            "resolution",
            "PASS" if (info["width"] >= spec.min_width and info["height"] >= spec.min_height) else "FAIL",
            f"{info['width']}x{info['height']}",
            f">={spec.min_width}x{spec.min_height}",
        ),
        _check_aspect(info["width"], info["height"], spec.expected_aspect, spec.aspect_tolerance),
        CheckResult(
            "image_format",
            "PASS" if info["format"] in spec.allowed_formats else "FAIL",
            info["format"],
            "/".join(spec.allowed_formats),
        ),
        CheckResult(
            "color_mode",
            "PASS" if info["mode"] in spec.allowed_modes else "WARN",
            info["mode"],
            "/".join(spec.allowed_modes),
        ),
        CheckResult(
            "file_size_mb",
            "PASS" if info["file_size_mb"] <= spec.max_file_size_mb else "FAIL",
            info["file_size_mb"],
            f"<={spec.max_file_size_mb} MB",
        ),
        CheckResult(
            "non_blank_variance",
            "PASS" if info["luma_stddev"] >= spec.min_luma_stddev else "FAIL",
            info["luma_stddev"],
            f">={spec.min_luma_stddev}",
            "" if info["luma_stddev"] >= spec.min_luma_stddev else "Image appears flat or blank",
        ),
    ]
    return AssetReport(path.name, "image", spec.name, _compute_overall(checks), checks, info)
