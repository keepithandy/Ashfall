"""Independent negative controls for AF00 A01; never alter the actual project."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

HERE = Path(__file__).resolve().parent
POLICY = json.loads((HERE / "environment_asset_disposition.json").read_text(encoding="utf-8"))


class AuditControls(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.write("tests/environment_asset_disposition.json", json.dumps(POLICY))
        self.write("project.godot", 'run/main_scene="res://scenes/levels/ashfall_startup.tscn"\nrenderer/rendering_method="gl_compatibility"\n')
        self.write("scenes/levels/ashfall_startup.tscn", "[gd_scene format=3]\n")
        for path in POLICY["retained"]["reusable_props"]:
            self.write(path, "[gd_scene format=3]\n")
        self.write(POLICY["retained"]["kit_material"], '[gd_resource type="StandardMaterial3D" format=3]\n')
        self.write("assets/required.txt", "fixture")
        self.write("scripts/required.gd", 'const REQUIRED = preload("res://assets/required.txt")\n')

    def write(self, rel, content):
        path = self.root / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content, encoding="utf-8")

    def cli(self):
        return subprocess.run([sys.executable, str(HERE / "audit_environment.py"), "--root", str(self.root)], capture_output=True, text=True)

    def test_comment_period_and_json_source_anchor(self):
        self.write("tests/example.gd", "## Run --script res://tests/menu.gd.\n")
        self.write("tests/index.json", json.dumps({"anchor": 'preload("res://tests/my scene.tscn")'}))
        run = self.cli()
        self.assertEqual(run.returncode, 1)
        self.assertEqual(set(run.stderr.splitlines()), {
            "tests/example.gd: missing resource tests/menu.gd",
            "tests/index.json: missing resource tests/my scene.tscn",
        })
        self.write("tests/menu.gd", "extends Node\n")
        self.write("tests/my scene.tscn", "[gd_scene format=3]\n")
        run = self.cli()
        self.assertEqual(run.returncode, 0, run.stderr)

    def test_clean_retained_library(self):
        run = self.cli()
        self.assertEqual(run.returncode, 0, run.stderr)
        self.assertIn("PASS:", run.stdout)

    def test_required_asset_missing_fails_cli(self):
        (self.root / "assets/required.txt").unlink()
        run = self.cli()
        self.assertEqual(run.returncode, 1)
        self.assertIn("scripts/required.gd: missing resource assets/required.txt", run.stderr)
        print("NEGATIVE CONTROL: missing required asset rejected (exit 1)")

    def test_import_filename_with_spaces_requires_complete_path(self):
        self.write("assets/Grip grain.png.import", 'source_file="res://assets/Grip grain.png"\n')
        self.write("assets/Grip", "a prefix is not the complete source file")
        self.assertIn("missing resource assets/Grip grain.png", self.cli().stderr)
        self.write("assets/Grip grain.png", "fixture")
        self.write("scripts/fixture.gd", "var file = 'res://assets/Grip grain.png'\n")
        run = self.cli()
        self.assertEqual(run.returncode, 0, run.stderr)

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
        target = POLICY["baseline"]["household_draft_scenes"][0]
        self.write(target, "[gd_scene format=3]\n")
        self.write("scenes/levels/ashfall_startup.tscn", '[gd_scene format=3]\n[ext_resource type="PackedScene" path="res://' + target + '" id="1"]\n')
        run = self.cli()
        self.assertEqual(run.returncode, 1)
        self.assertIn("removed prop dependency res://" + target, run.stderr)

    def test_retired_assets_are_not_allowed_by_the_baseline(self):
        targets = (
            POLICY["baseline"]["household_gallery"], "scenes/props/cardboard_box.tscn",
            "dev/reviews/props/household_30_gallery.tscn", "dev/reviews/legacy/safehouse_audio.gd",
            "assets/crossroads_kit/wall_solid_4m.glb", "assets/crossroads_kit/sidecar.png",
            "assets/models/household/refrigerator.glb",
        )
        for target in targets:
            self.write(target, "fixture")
        run = self.cli()
        self.assertEqual(run.returncode, 1)
        for target in targets:
            self.assertIn("Excluded legacy content: " + target, run.stderr)

    def test_manifest_cannot_allow_another_prop(self):
        policy = json.loads((self.root / "tests/environment_asset_disposition.json").read_text())
        policy["retained"]["reusable_props"].append("scenes/props/cardboard_box.tscn")
        self.write("tests/environment_asset_disposition.json", json.dumps(policy))
        self.assertIn("unreviewed prop disposition", self.cli().stderr)

    def test_production_cannot_load_present_dev_scene(self):
        target = "dev/labs/sample.tscn"
        self.write(target, "[gd_scene format=3]\n")
        reference = 'const LAB = preload("res://' + target + '")\n'
        self.write("tests/example.gd", reference)
        self.assertEqual(self.cli().returncode, 0)
        self.write("scripts/example.gd", reference)
        self.assertIn("production depends on development content res://" + target, self.cli().stderr)

    def test_no_recording_exception_survives_its_retired_host(self):
        recording = POLICY["baseline"]["missing_recordings"][0]
        self.write(recording["source"], 'const FILE = "res://' + recording["target"] + '"\n')
        self.assertIn("missing resource " + recording["target"], self.cli().stderr)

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


if __name__ == "__main__":
    unittest.main(verbosity=2)
