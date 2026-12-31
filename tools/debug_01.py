"""Run DEBUG-01 from a Git checkout with Python 3.10+ and Godot 4.7.2."""
import argparse
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
DIAGNOSTIC = re.compile(r"^\s*(?:(?:SCRIPT |SHADER )?ERROR:|WARNING:|Leaked instance:)", re.M)
SMOKES = {
    "production_geometry": r"ASHFALL_PRODUCTION_GEOMETRY: PASS",
    "verbove_startup": r"VERBOVE STARTUP [1-9]\d* passed, 0 failed",
    "verbove": r"VERBOVE PLAY [1-9]\d* passed, 0 failed",
    "anchor_live_registry": r"AF00_A03_ACCEPTANCE: PASS",
    "anchor_physics": r"AF00_A04_PHYSICS: PASS",
}


def run(godot, data, do_import):
    # Launch the engine directly so a timeout also stops it on Windows.
    if os.name == "nt" and godot.lower().endswith("_console.exe"):
        godot = godot[:-len("_console.exe")] + ".exe"
    logs = ROOT / "receipts/debug-01" / data.name
    logs.mkdir(parents=True)
    print(f"DEBUG-01 logs in {logs}", flush=True)
    env = {k: v for k, v in os.environ.items() if not k.startswith("ASHFALL_")}
    env.update(APPDATA=str(data), XDG_DATA_HOME=str(data), ASHFALL_EPHEMERAL_PROFILE="1",
               ASHFALL_HEADLESS_ACCEPTANCE="1")
    user = data / ("Godot" if os.name == "nt" else "godot") / "app_userdata/Ashfall"
    user.mkdir(parents=True)

    def check(name, marker, *args):
        log = logs / f"{name}.log"
        print(f"Running {name} ...", flush=True)
        console = logs / f"{name}.out"
        with console.open("wb") as stream:
            result = subprocess.run([godot, "--headless", "--log-file", log, *args],
                                    cwd=ROOT, env=env, stdout=stream, stderr=subprocess.STDOUT,
                                    timeout=600)
        output = console.read_text(encoding="utf-8", errors="replace")
        output += "\n" + log.read_text(encoding="utf-8", errors="replace")
        if not re.search(r"^Godot Engine v4\.7\.2\.stable\b", output, re.M):
            raise SystemExit(f"Expected Godot 4.7.2 stable. See {console}")
        diagnostic = DIAGNOSTIC.search(output)
        if result.returncode or diagnostic or not re.search("^" + marker, output, re.M):
            print(output[diagnostic.start():][:1200] if diagnostic else output[-1200:])
            raise SystemExit(f"{name} failed (exit {result.returncode}). See {console} and {log}")
        print(f"PASS {name}", flush=True)

    for script in ("audit_environment", "test_environment_audit", "check_test_disposition"):
        subprocess.run([sys.executable, f"tests/{script}.py"], cwd=ROOT, check=True)
    if do_import:
        check("import", r"Godot Engine v4\.7\.2\.stable\b", "--import")
    patterns = ("*.gd", "*.tscn", "*.scn", "*.tres", "*.res", "*.gdshader", "*.gdshaderinc")
    paths = subprocess.check_output(["git", "ls-files", "-z", "--", *patterns], cwd=ROOT)
    resources = paths.decode("utf-8").split("\0")[:-1]
    if not resources or any("\n" in path for path in resources):
        raise SystemExit("Invalid Git resource manifest")
    manifest = data / "resources.txt"
    manifest.write_text("\n".join(resources), encoding="utf-8", newline="\n")
    check("resources", rf"DEBUG-01 resources={len(resources)} failures=0$",
          "--script", "res://tools/check_resources.gd", "--", manifest, user.as_posix())
    for name, marker in SMOKES.items():
        extra = ["--", "--verbove"] if name == "verbove" else []
        check(name, marker, "--fixed-fps", "60", "--script", f"res://tests/smoke_{name}.gd", *extra)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=os.environ.get("GODOT_EXE", "godot"))
    parser.add_argument("--import", dest="do_import", action="store_true", help="Import a fresh checkout")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="ashfall-debug-01-") as temp:
        run(args.godot, Path(temp), args.do_import)
