"""Independent negative controls for AF00 A01; never alter the actual project."""
import importlib.util
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

HERE = Path(__file__).resolve().parent
SPEC = importlib.util.spec_from_file_location("environment_audit", HERE / "audit_environment.py")
AUDIT = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(AUDIT)
POLICY = json.loads((HERE / "environment_asset_disposition.json").read_text(encoding="utf-8"))
OPTIONAL = POLICY["optional_recordings"][0]


class AuditControls(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        (self.root / "assets/crossroads_kit").mkdir(parents=True)
        self.write("tests/environment_asset_disposition.json", json.dumps(POLICY))
        self.write("project.godot", 'run/main_scene="res://scenes/levels/ashfall_startup.tscn"\nrenderer/rendering_method="gl_compatibility"\n')
        self.write("scenes/levels/ashfall_startup.tscn", "[gd_scene format=3]\n")
        for path in POLICY["retained"]["household_draft_scenes"] + POLICY["retained"]["reusable_props"]:
            self.write(path, "[gd_scene format=3]\n")
        self.write(POLICY["retained"]["household_catalog"], "# Fixture catalog\n")
        self.write(POLICY["retained"]["household_gallery"], '[gd_scene format=3]\n[ext_resource type="PackedScene" path="res://' + POLICY["retained"]["household_draft_scenes"][0] + '" id="1"]\n')
        self.write(OPTIONAL["source"], 'func _ready():\n    var path := "res://' + OPTIONAL["target"] + '"\n    if ResourceLoader.exists(path):\n        var stream := ResourceLoader.load(path) as AudioStreamOggVorbis\n')
        self.write("assets/required.txt", "fixture")
        self.write("scripts/required.gd", 'const REQUIRED = preload("res://assets/required.txt")\n')

    def write(self, rel, content):
        path = self.root / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content, encoding="utf-8")

    def cli(self):
        return subprocess.run([sys.executable, str(HERE / "audit_environment.py"), "--root", str(self.root)], capture_output=True, text=True)

    def test_clean_retained_library_and_optional_absence(self):
        run = self.cli()
        self.assertEqual(run.returncode, 0, run.stderr)
        self.assertIn("optional recording absent", run.stdout)
        self.assertIn("PASS:", run.stdout)

    def test_required_asset_missing_fails_cli(self):
        (self.root / "assets/required.txt").unlink()
        run = self.cli()
        self.assertEqual(run.returncode, 1)
        self.assertIn("scripts/required.gd: missing resource assets/required.txt", run.stderr)
        print("NEGATIVE CONTROL: missing required asset rejected (exit 1)")

    def test_removed_dependency_even_when_present(self):
        self.write("scenes/workshop/obsolete.tscn", "[gd_scene format=3]\n")
        self.write("scenes/levels/ashfall_startup.tscn", '[gd_scene format=3]\n[ext_resource type="PackedScene" path="res://scenes/workshop/obsolete.tscn" id="1"]\n')
        run = self.cli()
        self.assertEqual(run.returncode, 1)
        self.assertIn("removed prop dependency res://scenes/workshop/obsolete.tscn", run.stderr)

    def test_unlisted_legacy_path_rejected(self):
        self.write("scenes/props/unreviewed.tscn", "[gd_scene format=3]\n")
        run = self.cli()
        self.assertEqual(run.returncode, 1)
        self.assertIn("Excluded legacy content: scenes/props/unreviewed.tscn", run.stderr)

    def test_draft_scene_is_not_live_permission(self):
        target = POLICY["retained"]["household_draft_scenes"][0]
        self.write("scenes/levels/ashfall_startup.tscn", '[gd_scene format=3]\n[ext_resource type="PackedScene" path="res://' + target + '" id="1"]\n')
        run = self.cli()
        self.assertEqual(run.returncode, 1)
        self.assertIn("removed prop dependency res://" + target, run.stderr)

    def test_optional_scope_is_exact(self):
        self.write("scripts/unrelated.gd", 'const REQUIRED = preload("res://' + OPTIONAL["target"] + '")\n')
        run = self.cli()
        self.assertEqual(run.returncode, 1)
        self.assertIn("scripts/unrelated.gd: missing resource " + OPTIONAL["target"], run.stderr)

    def test_optional_guard_required(self):
        self.write(OPTIONAL["source"], 'const REQUIRED = preload("res://' + OPTIONAL["target"] + '")\n')
        run = self.cli()
        self.assertEqual(run.returncode, 1)
        self.assertIn("optional resource guard invalid", run.stderr)

    def test_retained_asset_cannot_disappear(self):
        target = POLICY["retained"]["reusable_props"][0]
        (self.root / target).unlink()
        run = self.cli()
        self.assertEqual(run.returncode, 1)
        self.assertIn("Retained library resource missing: " + target, run.stderr)

    def test_undefined_scene_resource_still_fails(self):
        self.write("scenes/levels/ashfall_startup.tscn", '[gd_scene format=3]\n[node name="Root" instance=ExtResource("missing")]\n')
        run = self.cli()
        self.assertEqual(run.returncode, 1)
        self.assertIn("undefined ExtResource missing", run.stderr)

    def test_optional_present_is_not_reported_absent(self):
        self.write(OPTIONAL["target"], "fixture existence only, not playable audio")
        run = self.cli()
        self.assertEqual(run.returncode, 0, run.stderr)
        self.assertNotIn("optional recording absent", run.stdout)


if __name__ == "__main__":
    unittest.main(verbosity=2)
