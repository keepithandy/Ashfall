#!/usr/bin/env python3
"""Run the headless Phase 1 fixtures and report their actual exit status."""
import argparse
import json
import os
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parent.parent
FIXTURES = ("smoke_player_movement", "smoke_interaction_motion", "smoke_settings",
            "smoke_anchor_physics", "smoke_anchor_surface_routing", "smoke_police_reception")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--timeout", type=int, default=180)
    args = parser.parse_args()
    try:
        version = subprocess.check_output([args.godot, "--version"], text=True).strip()
    except (OSError, subprocess.CalledProcessError) as exc:
        print(str(exc), file=sys.stderr)
        return 2
    if not version.startswith("4.7.2."):
        print("Expected Godot 4.7.2; got " + version, file=sys.stderr)
        return 2
    env = dict(os.environ, ASHFALL_HEADLESS_ACCEPTANCE="1", ASHFALL_EPHEMERAL_PROFILE="1")
    results = []
    for fixture in FIXTURES:
        command = [args.godot, "--headless", "--rendering-method", "gl_compatibility",
                   "--fixed-fps", "60", "--path", str(ROOT), "--script", "res://tests/" + fixture + ".gd"]
        try:
            run = subprocess.run(command, cwd=ROOT, env=env, text=True,
                                 stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=args.timeout)
            results.append({"fixture": fixture, "exit_code": run.returncode, "output": run.stdout})
        except subprocess.TimeoutExpired:
            results.append({"fixture": fixture, "exit_code": None, "output": "Timed out"})
    print(json.dumps({"godot_version": version, "fixtures": results}, indent=2))
    return 0 if all(r["exit_code"] == 0 for r in results) else 1


if __name__ == "__main__":
    sys.exit(main())
