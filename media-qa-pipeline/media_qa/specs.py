"""Declarative technical specifications for automated media QA."""

from dataclasses import dataclass
from typing import Optional, Tuple


@dataclass(frozen=True)
class VideoSpec:
    name: str
    min_width: int = 1280
    min_height: int = 720
    expected_aspect: Optional[Tuple[int, int]] = (16, 9)
    aspect_tolerance: float = 0.03
    allowed_codecs: Tuple[str, ...] = ("h264", "hevc", "vp9")
    allowed_pix_fmts: Tuple[str, ...] = ("yuv420p",)
    min_fps: float = 23.5
    max_fps: float = 60.5
    min_duration_s: float = 1.0
    max_duration_s: float = 3600.0
    require_audio: bool = True
    allowed_audio_codecs: Tuple[str, ...] = ("aac", "opus", "mp3")
    min_audio_sample_rate: int = 44100
    min_mean_volume_db: float = -45.0
    max_peak_volume_db: float = -0.1
    max_black_ratio: float = 0.25


@dataclass(frozen=True)
class AudioSpec:
    name: str
    allowed_codecs: Tuple[str, ...] = ("aac", "mp3", "flac", "pcm_s16le", "opus")
    min_sample_rate: int = 44100
    min_channels: int = 1
    min_duration_s: float = 1.0
    max_duration_s: float = 7200.0
    min_mean_volume_db: float = -45.0
    max_peak_volume_db: float = -0.1


@dataclass(frozen=True)
class ImageSpec:
    name: str
    min_width: int = 1280
    min_height: int = 720
    expected_aspect: Optional[Tuple[int, int]] = (16, 9)
    aspect_tolerance: float = 0.03
    allowed_formats: Tuple[str, ...] = ("PNG", "JPEG", "WEBP")
    allowed_modes: Tuple[str, ...] = ("RGB", "RGBA")
    min_luma_stddev: float = 5.0
    max_file_size_mb: float = 10.0


PRESETS = {
    "youtube_16x9": VideoSpec(
        name="youtube_16x9",
        min_width=1280,
        min_height=720,
        expected_aspect=(16, 9),
        require_audio=True,
    ),
    "shorts_9x16": VideoSpec(
        name="shorts_9x16",
        min_width=720,
        min_height=1280,
        expected_aspect=(9, 16),
        min_duration_s=1.0,
        max_duration_s=180.0,
        require_audio=True,
    ),
    "ugc_reel": VideoSpec(
        name="ugc_reel",
        min_width=720,
        min_height=1280,
        expected_aspect=(9, 16),
        min_duration_s=3.0,
        max_duration_s=90.0,
        require_audio=True,
    ),
    "audio_master": AudioSpec(name="audio_master"),
    "thumbnail_16x9": ImageSpec(
        name="thumbnail_16x9",
        min_width=1280,
        min_height=720,
        expected_aspect=(16, 9),
        max_file_size_mb=2.0,
    ),
    "image_any": ImageSpec(
        name="image_any",
        min_width=512,
        min_height=512,
        expected_aspect=None,
        max_file_size_mb=10.0,
    ),
}
