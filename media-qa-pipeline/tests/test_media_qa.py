"""End-to-end automated tests for media_qa using synthetic ffmpeg and Pillow assets."""

import json
import subprocess
import tempfile
import unittest
from pathlib import Path

from PIL import Image, ImageDraw

from media_qa.cli import main as cli_main
from media_qa.pipeline import run_pipeline
from media_qa.probe import parse_fps
from media_qa.specs import PRESETS
from media_qa.validator import validate_audio, validate_image, validate_video


def _ffmpeg(args):
    proc = subprocess.run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", *args], capture_output=True, text=True)
    if proc.returncode != 0:
        raise RuntimeError(f"ffmpeg failed: {proc.stderr}")


class TestMediaQAPipeline(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        cls.root = Path(cls.tmp.name)

        # 1. Valid 16:9 H.264/AAC video with 440Hz tone
        cls.good_video = cls.root / "good_16x9.mp4"
        _ffmpeg([
            "-f", "lavfi", "-i", "testsrc=duration=2:size=1280x720:rate=30",
            "-f", "lavfi", "-i", "sine=frequency=440:duration=2:sample_rate=44100",
            "-c:v", "libx264", "-pix_fmt", "yuv420p",
            "-c:a", "aac", "-shortest",
            str(cls.good_video),
        ])

        # 2. Video missing required audio stream
        cls.no_audio_video = cls.root / "silent_no_audio.mp4"
        _ffmpeg([
            "-f", "lavfi", "-i", "testsrc=duration=2:size=1280x720:rate=30",
            "-c:v", "libx264", "-pix_fmt", "yuv420p",
            "-an",
            str(cls.no_audio_video),
        ])

        # 3. Solid black video (should fail black_frame_ratio)
        cls.black_video = cls.root / "black_frames.mp4"
        _ffmpeg([
            "-f", "lavfi", "-i", "color=c=black:s=1280x720:r=30:d=2",
            "-f", "lavfi", "-i", "sine=frequency=440:duration=2:sample_rate=44100",
            "-c:v", "libx264", "-pix_fmt", "yuv420p",
            "-c:a", "aac", "-shortest",
            str(cls.black_video),
        ])

        # 4. Valid audio master (WAV)
        cls.good_audio = cls.root / "tone_44k.wav"
        _ffmpeg([
            "-f", "lavfi", "-i", "sine=frequency=440:duration=2:sample_rate=44100",
            "-c:a", "pcm_s16le",
            str(cls.good_audio),
        ])

        # 5. Valid 16:9 thumbnail PNG
        cls.good_thumb = cls.root / "thumb_16x9.png"
        img = Image.new("RGB", (1280, 720), (24, 34, 60))
        draw = ImageDraw.Draw(img)
        draw.rectangle([100, 100, 1180, 620], fill=(245, 190, 50))
        img.save(cls.good_thumb)

        # 6. Blank flat image (should fail non_blank_variance)
        cls.blank_thumb = cls.root / "blank.png"
        Image.new("RGB", (1280, 720), (128, 128, 128)).save(cls.blank_thumb)

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def test_parse_fps(self):
        self.assertAlmostEqual(parse_fps("30000/1001"), 29.97, places=2)
        self.assertEqual(parse_fps("24/1"), 24.0)
        self.assertEqual(parse_fps("0/0"), 0.0)
        self.assertEqual(parse_fps(None), 0.0)

    def test_valid_video_passes_all_checks(self):
        report = validate_video(self.good_video, PRESETS["youtube_16x9"])
        self.assertEqual(report.status, "PASS", report.to_dict())
        self.assertEqual(report.metrics["video_codec"], "h264")
        self.assertEqual(report.metrics["audio_codec"], "aac")

    def test_missing_audio_fails(self):
        report = validate_video(self.no_audio_video, PRESETS["youtube_16x9"])
        self.assertEqual(report.status, "FAIL")
        failed = {c.name for c in report.checks if c.status == "FAIL"}
        self.assertIn("audio_stream", failed)

    def test_wrong_aspect_ratio_fails_shorts_preset(self):
        report = validate_video(self.good_video, PRESETS["shorts_9x16"])
        self.assertEqual(report.status, "FAIL")
        failed = {c.name for c in report.checks if c.status == "FAIL"}
        self.assertIn("aspect_ratio", failed)
        self.assertIn("resolution", failed)

    def test_black_video_fails_black_frame_check(self):
        report = validate_video(self.black_video, PRESETS["youtube_16x9"])
        self.assertEqual(report.status, "FAIL")
        failed = {c.name for c in report.checks if c.status == "FAIL"}
        self.assertIn("black_frame_ratio", failed)

    def test_valid_audio_master_passes(self):
        report = validate_audio(self.good_audio, PRESETS["audio_master"])
        self.assertEqual(report.status, "PASS", report.to_dict())

    def test_valid_and_blank_thumbnails(self):
        good = validate_image(self.good_thumb, PRESETS["thumbnail_16x9"])
        self.assertEqual(good.status, "PASS", good.to_dict())

        blank = validate_image(self.blank_thumb, PRESETS["thumbnail_16x9"])
        self.assertEqual(blank.status, "FAIL")
        failed = {c.name for c in blank.checks if c.status == "FAIL"}
        self.assertIn("non_blank_variance", failed)

    def test_pipeline_reports_and_cli_exit_codes(self):
        out_dir = self.root / "reports"
        summary = run_pipeline(self.root, out_dir=out_dir, extract_frames=True)
        self.assertEqual(summary["total"], 6)
        self.assertEqual(summary["passed"], 3)
        self.assertEqual(summary["failed"], 3)
        self.assertTrue((out_dir / "qa_report.json").exists())
        self.assertTrue((out_dir / "qa_report.md").exists())
        self.assertTrue((out_dir / "frames" / "good_16x9.jpg").exists())

        loaded = json.loads((out_dir / "qa_report.json").read_text(encoding="utf-8"))
        self.assertEqual(loaded["total"], 6)

        self.assertEqual(cli_main([str(self.good_video), "--video-preset", "youtube_16x9"]), 0)
        self.assertEqual(cli_main([str(self.no_audio_video), "--video-preset", "youtube_16x9"]), 1)


if __name__ == "__main__":
    unittest.main()
