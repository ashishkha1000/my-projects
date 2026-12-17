"""End-to-end automated tests for media_transcode using synthetic FFmpeg sources."""

import json
import subprocess
import tempfile
import unittest
from pathlib import Path

from PIL import Image

from media_transcode.cli import main as cli_main
from media_transcode.pipeline import run_mastering_job
from media_transcode.transforms import (
    build_contact_sheet,
    extract_audio_master,
    probe_summary,
    render_landscape_master,
    render_vertical_reel,
)


def _ffmpeg(args):
    proc = subprocess.run(
        ["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", *args],
        capture_output=True, text=True,
    )
    if proc.returncode != 0:
        raise RuntimeError(f"ffmpeg failed: {proc.stderr}")


class TestMediaTranscodePipeline(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        cls.root = Path(cls.tmp.name)

        cls.sample_av = cls.root / "input_av.mp4"
        _ffmpeg([
            "-f", "lavfi", "-i", "testsrc=duration=2:size=960x540:rate=25",
            "-f", "lavfi", "-i", "sine=frequency=440:duration=2:sample_rate=44100",
            "-c:v", "libx264", "-pix_fmt", "yuv420p",
            "-c:a", "aac", "-shortest",
            str(cls.sample_av),
        ])

        cls.silent_v = cls.root / "input_silent.mp4"
        _ffmpeg([
            "-f", "lavfi", "-i", "testsrc=duration=2:size=960x540:rate=25",
            "-c:v", "libx264", "-pix_fmt", "yuv420p", "-an",
            str(cls.silent_v),
        ])

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def test_landscape_master_normalizes_specs(self):
        out = render_landscape_master(self.sample_av, self.root / "out_16x9.mp4")
        info = probe_summary(out)
        self.assertEqual((info["width"], info["height"]), (1280, 720))
        self.assertEqual(info["video_codec"], "h264")
        self.assertEqual(info["pix_fmt"], "yuv420p")
        self.assertEqual(info["audio_codec"], "aac")
        self.assertEqual(info["sample_rate"], 48000)

    def test_vertical_reel_blur_and_crop(self):
        blur_out = render_vertical_reel(self.sample_av, self.root / "out_blur.mp4", mode="blur")
        blur_info = probe_summary(blur_out)
        self.assertEqual((blur_info["width"], blur_info["height"]), (720, 1280))
        self.assertEqual(blur_info["pix_fmt"], "yuv420p")

        crop_out = render_vertical_reel(self.sample_av, self.root / "out_crop.mp4", mode="crop")
        crop_info = probe_summary(crop_out)
        self.assertEqual((crop_info["width"], crop_info["height"]), (720, 1280))

    def test_audio_master_extraction_and_silent_guard(self):
        wav = extract_audio_master(self.sample_av, self.root / "stem.wav")
        info = probe_summary(wav)
        self.assertEqual(info["audio_codec"], "pcm_s16le")
        self.assertEqual(info["sample_rate"], 48000)

        with self.assertRaises(ValueError):
            extract_audio_master(self.silent_v, self.root / "should_fail.wav")

    def test_contact_sheet_dimensions(self):
        sheet = build_contact_sheet(self.sample_av, self.root / "sheet.png", cols=2, rows=2, thumb_width=320)
        with Image.open(sheet) as img:
            self.assertEqual(img.format, "PNG")
            self.assertGreater(img.width, 640)
            self.assertGreater(img.height, 360)

    def test_full_mastering_job_and_cli(self):
        out_dir = self.root / "dist"
        manifest = run_mastering_job(self.sample_av, out_dir, vertical_mode="blur")
        self.assertIn("landscape_16x9", manifest["outputs"])
        self.assertIn("vertical_9x16", manifest["outputs"])
        self.assertIn("contact_sheet", manifest["outputs"])
        self.assertIn("audio_master", manifest["outputs"])
        saved = json.loads((out_dir / "manifest.json").read_text(encoding="utf-8"))
        self.assertEqual(saved["vertical_mode"], "blur")

        self.assertEqual(cli_main([str(self.silent_v), "--out", str(self.root / "dist_silent")]), 0)
        silent_manifest = json.loads((self.root / "dist_silent" / "manifest.json").read_text(encoding="utf-8"))
        self.assertNotIn("audio_master", silent_manifest["outputs"])


if __name__ == "__main__":
    unittest.main()
