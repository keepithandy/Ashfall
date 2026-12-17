#!/usr/bin/env python3
"""Regression tests for the A05 package verifier, with synthetic payloads."""

import hashlib
import json
from pathlib import Path
import stat
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest
import warnings
from zipfile import ZipFile, ZipInfo


TOOL = Path(__file__).resolve().parents[1] / "tools" / "verify_windows_candidate.py"
REVISION = "0123456789abcdef0123456789abcdef01234567"


class PackageTests(unittest.TestCase):
    def setUp(self):
        scratch = TemporaryDirectory()
        self.addCleanup(scratch.cleanup)
        self.root = Path(scratch.name)
        self.package = self.root / "build"
        self.package.mkdir()
        self.payloads = {
            "Ashfall.exe": b"fake executable",
            "Ashfall.pck": b"pck fixture",
            "FIELD-FOLEY-CREDITS.txt": b"credits fixture",
        }
        for name, payload in self.payloads.items():
            (self.package / name).write_bytes(payload)
        self.manifest = {
            "project": "Ashfall", "revision": REVISION,
            "engine": "4.7.2.stable.official.fixture", "mode": "debug",
            "platform": "Windows x86_64", "buildHost": "Linux",
            "releaseApproved": False, "windowsLaunchVerified": False,
            "audioPackIncluded": False,
            "files": [
                {"name": name, "bytes": len(data), "sha256": hashlib.sha256(data).hexdigest()}
                for name, data in self.payloads.items()
            ],
        }
        self.write_manifest()

    def write_manifest(self):
        (self.package / "build-manifest.json").write_text(json.dumps(self.manifest), encoding="utf-8")

    def zip_package(self, duplicate=None):
        path = self.root / "candidate.zip"
        with ZipFile(path, "w") as zip_file:
            for entry in self.package.iterdir():
                zip_file.write(entry, entry.name)
            if duplicate:
                with warnings.catch_warnings():
                    warnings.simplefilter("ignore", UserWarning)
                    zip_file.writestr(duplicate, self.payloads[duplicate])
        return path

    def run_tool(self, path=None, revision=REVISION):
        result = subprocess.run(
            [sys.executable, str(TOOL), str(path or self.package), "--revision", revision],
            text=True, capture_output=True, check=False,
        )
        return result

    def assert_rejected(self, result, reason):
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        self.assertIn(reason, result.stderr)
        self.assertEqual(result.stdout, "")

    def test_extracted_directory(self):
        result = self.run_tool()
        self.assertEqual(result.returncode, 0, result.stderr)
        report = json.loads(result.stdout)
        self.assertEqual(report["revision"], REVISION)
        self.assertEqual(len(report["files"]), 3)
        self.assertFalse(report["windowsLaunchVerified"])
        self.assertEqual(report["humanAcceptance"], "not assessed")

    def test_zip_is_checked_without_extraction(self):
        path = self.zip_package()
        before = set(self.root.iterdir())
        result = self.run_tool(path)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(json.loads(result.stdout)["packageIntegrity"], "verified")
        self.assertEqual(set(self.root.iterdir()), before)

    def test_wrong_revision(self):
        self.assert_rejected(self.run_tool(revision="0" * 40), "Revision mismatch")

    def test_abbreviated_revision(self):
        self.assert_rejected(self.run_tool(revision=REVISION[:7]), "full 40-character Git SHA")

    def test_required_member_missing_from_manifest(self):
        self.manifest["files"].pop(1)
        self.write_manifest()
        self.assert_rejected(self.run_tool(), "both Ashfall.exe and Ashfall.pck")

    def test_missing_payload(self):
        (self.package / "Ashfall.pck").unlink()
        self.assert_rejected(self.run_tool(), "Missing or incorrect size")

    def test_same_length_corruption(self):
        path = self.package / "Ashfall.pck"
        path.write_bytes(b"X" * path.stat().st_size)
        self.assert_rejected(self.run_tool(), "Content does not match manifest")

    def test_unlisted_file(self):
        (self.package / "unlisted.txt").write_text("extra", encoding="utf-8")
        self.assert_rejected(self.run_tool(self.zip_package()), "unlisted or unexpected")

    def test_duplicate_zip_member(self):
        self.assert_rejected(self.run_tool(self.zip_package("Ashfall.exe")), "duplicate member")

    def test_manifest_cannot_claim_windows_acceptance(self):
        self.manifest["windowsLaunchVerified"] = True
        self.write_manifest()
        self.assert_rejected(self.run_tool(), "windowsLaunchVerified")

    def test_wrong_engine(self):
        self.manifest["engine"] = "4.7.1.stable.official.fixture"
        self.write_manifest()
        self.assert_rejected(self.run_tool(), "not pinned Godot 4.7.2")

    def test_zip_symlink_rejected(self):
        path = self.root / "symlink.zip"
        with ZipFile(path, "w") as archive:
            for entry in self.package.iterdir():
                if entry.name == "Ashfall.exe":
                    info = ZipInfo(entry.name)
                    info.create_system = 3
                    info.external_attr = (stat.S_IFLNK | 0o777) << 16
                    archive.writestr(info, entry.read_bytes())
                else:
                    archive.write(entry, entry.name)
        self.assert_rejected(self.run_tool(path), "not a regular file")

    def test_non_zip(self):
        path = self.root / "bad.zip"
        path.write_text("not an archive", encoding="utf-8")
        self.assert_rejected(self.run_tool(path), "not a zip")

    def test_truncated_manifest(self):
        (self.package / "build-manifest.json").write_text("{", encoding="utf-8")
        self.assert_rejected(self.run_tool(), "Package verification failed")


if __name__ == "__main__":
    unittest.main()
