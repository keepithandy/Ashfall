"""Bind the pass-01 review to actual Godot logs and tested source bytes."""
import argparse
import hashlib
import json
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BASE = "58a91448a1faf18265ee9d6bd593dd3c9b3f8106"
OUT = ROOT / "docs/production-assets/pass-01"
RECEIPTS = ROOT / "receipts/overhaul"
ART = {"crossroads_interiors.gd", "crossroads_living_trees.gd",
       "crossroads_scene.gd", "crossroads_vehicles.gd"}


def digest(path):
    data = path.read_bytes()
    if path.suffix in {".gd", ".gdshader", ".tres", ".tscn", ".import", ".json", ".py", ".ps1"}:
        data = data.replace(b"\r\n", b"\n")
    return hashlib.sha256(data).hexdigest()


def collect():
    logs = OUT / "validation"
    logs.mkdir(parents=True, exist_ok=True)
    gates = {}
    expected = {"physics": "ASHFALL_CROSSROADS_PHYSICS: PASS",
                "library": "Environment assets checked: 39",
                "startup": "ASHFALL_STARTUP_FRAME: PASS",
                "sky": "ASHFALL_SKY_PROBE: PASS",
                "ledger": "1732/1732 passed",
                "progress": "103/103 passed", "threat": "54/54 passed",
                "editor-import": "Godot Engine"}
    for gate, marker in expected.items():
        text = (RECEIPTS / "final-pass-01" / (gate + ".log")).read_text(encoding="utf-8")
        if marker not in text or "ERROR:" in text:
            raise ValueError("Failed or incomplete gate: " + gate)
        (logs / (gate + ".log")).write_text(text, encoding="utf-8")
        gates[gate] = {"result": "pass", "required_marker": marker}
    imported = (RECEIPTS / "mipmap-import/import.log").read_text(encoding="utf-8")
    if "ERROR:" in imported or "Editor layout ready" not in imported:
        raise ValueError("Failed headless import")
    (logs / "headless-import.log").write_text(imported, encoding="utf-8")
    gates["headless-import"] = {"result": "pass"}
    parse_logs = sorted((RECEIPTS / "final-pass-01").glob("parse-*.log"))
    scripts = list((ROOT / "scripts").rglob("*.gd")) + list((ROOT / "tests").glob("*.gd"))
    if len(parse_logs) != len(scripts):
        raise ValueError("Parse receipts do not cover all scripts")
    combined = []
    for path in parse_logs:
        text = path.read_text(encoding="utf-8")
        if "ERROR:" in text or "Godot Engine" not in text:
            raise ValueError("Failed parse: " + path.name)
        combined.append(path.name + "\n" + text)
    (logs / "parse.log").write_text("\n".join(combined), encoding="utf-8")
    gates["parse"] = {"result": "pass", "scripts": len(scripts)}
    for script, args in [("tests/audit_environment.py", []), ("tools/acquire_crossroads_materials.py", ["--output", "assets/materials/production", "--verify"])]:
        run = subprocess.run(["python", script, *args], cwd=ROOT, capture_output=True, text=True, check=True)
        (logs / (Path(script).stem + ".log")).write_text(run.stdout + run.stderr, encoding="utf-8")
        gates[Path(script).stem] = {"result": "pass", "receipt": run.stdout.strip()}
    # Preserve diagnostic text while keeping archived console formatting
    # compatible with git diff --check. Raw engine receipts remain local.
    for path in logs.glob("*.log"):
        text = path.read_text(encoding="utf-8")
        text = "\n".join(line.rstrip() for line in text.splitlines()).rstrip() + "\n"
        path.write_text(text, encoding="utf-8")
    files = [ROOT / "scripts/levels" / name for name in sorted(ART)]
    files += [ROOT / p for p in ["scenes/levels/crossroads.tscn", "assets/materials/crossroads_bark.tres", "assets/materials/crossroads_living_earth.tres", "assets/shaders/crossroads_living_earth.gdshader", "assets/shaders/production_floor.gdshader", "assets/shaders/production_foliage.gdshader", "tests/capture_production_assets.gd", "tests/smoke_crossroads.gd", "tests/audit_environment.py"]]
    files += [p for p in (ROOT / "assets/materials/production").rglob("*") if p.is_file() and p.suffix != ".uid"]
    hashes = {p.relative_to(ROOT).as_posix(): digest(p) for p in files}
    preserved = {}
    for path in sorted((ROOT / "scripts/levels").glob("*.gd")):
        if path.name in ART:
            continue
        relative = path.relative_to(ROOT).as_posix()
        baseline = subprocess.check_output(["git", "show", BASE + ":" + relative], cwd=ROOT).replace(b"\r\n", b"\n")
        if hashlib.sha256(baseline).hexdigest() != digest(path):
            raise ValueError("Unexpected non-art script change: " + relative)
        preserved[relative] = digest(path)
    (OUT / "tested-files.json").write_text(json.dumps({"normalization": "LF for text, original bytes for images", "files": hashes, "unchanged_level_scripts_vs_baseline": preserved}, indent=2) + "\n", encoding="utf-8")
    before = json.loads((RECEIPTS / "baseline-benchmark/capture-manifest.json").read_text())
    after = json.loads((RECEIPTS / "after-night/capture-manifest.json").read_text())
    summary = {"checkpoint": "pass-01", "overhaul_status": "active", "base_revision": BASE,
               "engine": after["engine"], "renderer": after["renderer"],
               "hardware": "Windows / NVIDIA GeForce RTX 4080 SUPER / driver 610.60",
               "gates": gates, "preserved_level_scripts": len(preserved),
               "capture_frames": 92, "views_per_mode_per_revision": 23,
               "art_frame_sample": {"baseline": before["art_frame_sample"], "changed": after["art_frame_sample"],
                                    "baseline_draw_calls": before["views"][0]["draw_calls"], "changed_draw_calls": after["views"][0]["draw_calls"]},
               "limitations": ["Art-only 180-frame sample, not gameplay FPS", "Increased render cost remains an open production issue", "Audio pack absent", "No new CI run, unaided mission acceptance, standalone export or owner art sign-off", "Architecture, props and interiors require further production passes"]}
    (OUT / "validation.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")
    print(f"Evidence collected: {len(gates)} gates, {len(scripts)} scripts parsed, {len(preserved)} unchanged level scripts")


def verify():
    receipt = json.loads((OUT / "tested-files.json").read_text())
    for relative, expected in {**receipt["files"], **receipt["unchanged_level_scripts_vs_baseline"]}.items():
        if digest(ROOT / relative) != expected:
            raise ValueError("Tested bytes changed: " + relative)
    print("PASS: all recorded tested and preserved file hashes match")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--verify", action="store_true")
    args = parser.parse_args()
    verify() if args.verify else collect()
