import importlib.util
import plistlib
import tempfile
import unittest
from pathlib import Path

MODULE = Path(__file__).resolve().parents[1] / "scripts/release.py"
spec = importlib.util.spec_from_file_location("release", MODULE)
release = importlib.util.module_from_spec(spec)
spec.loader.exec_module(release)


class ReleaseConfigurationTests(unittest.TestCase):
    def test_stable_version_and_build(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "VERSION").write_text("1.10.2\n")
            (root / "BUILD_NUMBER").write_text("21\n")
            self.assertEqual(release.metadata(root), ("1.10.2", "21"))
            for invalid in ["v1.0.0", "1.0.0-beta", "1.2", "01.2.3", "1.0.0/../../bad"]:
                (root / "VERSION").write_text(invalid)
                with self.assertRaises(ValueError):
                    release.metadata(root)
            (root / "VERSION").write_text("1.0.0")
            for invalid in ["0", "-1", "1.0", "2;echo bad"]:
                (root / "BUILD_NUMBER").write_text(invalid)
                with self.assertRaises(ValueError):
                    release.metadata(root)

    def test_metadata_survives_plist_roundtrip(self):
        info = plistlib.loads(plistlib.dumps(release.info_plist("1.2.0", "3")))
        self.assertEqual(info["CFBundleIdentifier"], "local.donnie.MusicPlug")
        self.assertEqual(info["CFBundleShortVersionString"], "1.2.0")
        self.assertEqual(info["CFBundleVersion"], "3")
        self.assertTrue(info["LSUIElement"])
        self.assertEqual(info["LSMinimumSystemVersion"], "26.0")

    def test_cask_requires_exact_archive_digest(self):
        for invalid in ["", ":no_check", "NOT-A-CHECKSUM", "a" * 63]:
            with self.assertRaises(ValueError):
                release.cask_text("1.0.0", invalid)
        cask = release.cask_text("1.0.0", "a" * 64)
        self.assertIn('sha256 "' + "a" * 64 + '"', cask)
        self.assertIn('app "MusicPlug.app"', cask)
        self.assertNotIn("--no-quarantine", cask)
        self.assertNotIn("system_command", cask)


if __name__ == "__main__":
    unittest.main()
