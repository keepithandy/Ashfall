"""Bind a production checkpoint to actual Godot logs and tested source bytes."""
import argparse
import hashlib
import json
import subprocess
from pathlib import Path
from statistics import median

ROOT = Path(__file__).resolve().parents[1]
BASE = "58a91448a1faf18265ee9d6bd593dd3c9b3f8106"
OUT = ROOT / "docs/production-assets/pass-01"
RECEIPTS = ROOT / "receipts/overhaul"
ART = {"crossroads_interiors.gd", "crossroads_living_trees.gd",
       "crossroads_scene.gd", "crossroads_vehicles.gd"}
CHECKPOINT = "pass-01"
VALIDATION_DIR = "final-pass-01"
IMPORT_LOG = "mipmap-import/import.log"
BEFORE_CAPTURE = "baseline-benchmark"
AFTER_CAPTURE = "after-night"
VIEW_COUNT = 23
TIMING_PREFIX = "p02"


def digest_bytes(data, suffix):
    text_types = {".gd", ".gdshader", ".tres", ".tscn", ".import", ".json", ".py", ".ps1"}
    if CHECKPOINT != "pass-01":
        text_types |= {".md", ".yml", ".godot"}
    if suffix in text_types:
        data = data.replace(b"\r\n", b"\n")
    return hashlib.sha256(data).hexdigest()


def digest(path):
    return digest_bytes(path.read_bytes(), path.suffix)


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
    if CHECKPOINT in {"pass-05", "pass-06", "pass-07", "pass-08", "pass-09"}:
        expected.pop("editor-import")
    for gate, marker in expected.items():
        text = (RECEIPTS / VALIDATION_DIR / (gate + ".log")).read_text(encoding="utf-8")
        if marker not in text or "ERROR:" in text:
            raise ValueError("Failed or incomplete gate: " + gate)
        (logs / (gate + ".log")).write_text(text, encoding="utf-8")
        gates[gate] = {"result": "pass", "required_marker": marker}
    if CHECKPOINT != "pass-01":
        text = (RECEIPTS / VALIDATION_DIR / "geometry.log").read_text(encoding="utf-8")
        if "ASHFALL_PRODUCTION_GEOMETRY: PASS" not in text or "ERROR:" in text:
            raise ValueError("Failed geometry gate")
        (logs / "geometry.log").write_text(text, encoding="utf-8")
        gates["geometry"] = {"result": "pass", "coverage": "winding, bounds, mixed indexed topology, operable-parent transforms"}
    imported = (RECEIPTS / IMPORT_LOG).read_text(encoding="utf-8")
    if "ERROR:" in imported or "Editor layout ready" not in imported:
        raise ValueError("Failed headless import")
    (logs / "headless-import.log").write_text(imported, encoding="utf-8")
    gates["headless-import"] = {"result": "pass"}
    parse_logs = sorted((RECEIPTS / VALIDATION_DIR).glob("parse-*.log"))
    scripts = list((ROOT / "scripts").rglob("*.gd")) + list((ROOT / "tests").glob("*.gd"))
    expected_parse_names = {"parse-" + path.stem + ".log" for path in scripts}
    if len(parse_logs) != len(scripts) or {path.name for path in parse_logs} != expected_parse_names:
        raise ValueError("Parse receipts do not cover all scripts")
    combined = []
    for path in parse_logs:
        text = path.read_text(encoding="utf-8")
        if "ERROR:" in text or "Godot Engine" not in text:
            raise ValueError("Failed parse: " + path.name)
        combined.append(path.name + "\n" + text)
    (logs / "parse.log").write_text("\n".join(combined), encoding="utf-8")
    gates["parse"] = {"result": "pass", "scripts": len(scripts)}
    commands = [("tests/audit_environment.py", []), ("tools/acquire_crossroads_materials.py", ["--output", "assets/materials/production", "--verify"])]
    if CHECKPOINT != "pass-01":
        commands.append(("tools/acquire_crossroads_materials.py", ["--pack", "architecture", "--output", "assets/materials/architecture", "--verify"]))
    if CHECKPOINT in {"pass-04", "pass-05", "pass-06", "pass-07", "pass-08", "pass-09"}:
        commands.append(("tools/acquire_crossroads_materials.py", ["--pack", "public", "--output", "assets/materials/public", "--verify"]))
    if CHECKPOINT in {"pass-07", "pass-08", "pass-09"}:
        commands.append(("tools/acquire_crossroads_materials.py", ["--pack", "routes", "--output", "assets/materials/routes", "--verify"]))
    for script, args in commands:
        run = subprocess.run(["python", script, *args], cwd=ROOT, capture_output=True, text=True, check=True)
        label = Path(script).stem + ("_" + args[args.index("--pack") + 1] if "--pack" in args else "")
        (logs / (label + ".log")).write_text(run.stdout + run.stderr, encoding="utf-8")
        gates[label] = {"result": "pass", "receipt": run.stdout.strip()}
    # Preserve diagnostic text while keeping archived console formatting
    # compatible with git diff --check. Raw engine receipts remain local.
    for path in logs.glob("*.log"):
        text = path.read_text(encoding="utf-8")
        text = "\n".join(line.rstrip() for line in text.splitlines()).rstrip() + "\n"
        path.write_text(text, encoding="utf-8")
    files = [ROOT / "scripts/levels" / name for name in sorted(ART)]
    files += [ROOT / p for p in ["scenes/levels/crossroads.tscn", "assets/materials/crossroads_bark.tres", "assets/materials/crossroads_living_earth.tres", "assets/shaders/crossroads_living_earth.gdshader", "assets/shaders/production_floor.gdshader", "assets/shaders/production_foliage.gdshader", "tests/capture_production_assets.gd", "tests/smoke_crossroads.gd", "tests/audit_environment.py"]]
    files += [p for p in (ROOT / "assets/materials/production").rglob("*") if p.is_file() and p.suffix != ".uid"]
    if CHECKPOINT != "pass-01":
        files += [p for p in (ROOT / "assets/materials/architecture").rglob("*") if p.is_file() and p.suffix != ".uid"]
        files += [ROOT / p for p in ["scripts/architecture/production_geometry.gd", "scripts/architecture/production_house_finish.gd", "assets/shaders/production_plaster.gdshader", "assets/shaders/production_painted_timber.gdshader", "tests/smoke_production_geometry.gd"]]
        files += [ROOT / p for p in ["tools/Review-ProductionAssets.ps1", "tools/Validate-ProductionAssets.ps1", "tools/Build-ProductionReview.ps1", "tools/collect_production_evidence.py", "tools/acquire_crossroads_materials.py", ".github/workflows/environment-foundation.yml"]]
    if CHECKPOINT in {"pass-03", "pass-04", "pass-05", "pass-06", "pass-07", "pass-08", "pass-09"}:
        files.append(ROOT / "scripts/architecture/production_vehicle_geometry.gd")
        files += [ROOT / p for p in ["project.godot", "scripts/levels/ashfall_startup.gd", "scenes/levels/ashfall_startup.tscn", "tests/smoke_startup.gd", "tools/Play-Ashfall.ps1"]]
    if CHECKPOINT in {"pass-04", "pass-05", "pass-06", "pass-07", "pass-08", "pass-09"}:
        files += [p for p in (ROOT / "assets/materials/public").rglob("*") if p.is_file()]
        files += [ROOT / p for p in ["scripts/architecture/production_public_finish.gd",
                                     "assets/shaders/production_sheet_metal.gdshader",
                                     "scripts/terrain/crossroads_profile.gd"]]
        files += [ROOT / "scripts/levels" / name for name in ["crossroads_destinations.gd", "crossroads_everyday_world.gd", "crossroads_safehouse.gd"]]
    if CHECKPOINT == "pass-05":
        files += [ROOT / p for p in ["scripts/environment/ashfall_grass_library.gd",
                                     "tests/profile_crossroads_walk.gd", "tools/Measure-CrossroadsWalk.ps1"]]
    if CHECKPOINT in {"pass-06", "pass-07", "pass-08", "pass-09"}:
        files.append(ROOT / "scripts/architecture/production_household_fixtures.gd")
    if CHECKPOINT in {"pass-07", "pass-08", "pass-09"}:
        files += [p for p in (ROOT / "assets/materials/routes").rglob("*") if p.is_file()]
        files += [ROOT / p for p in ["assets/shaders/crossroads_gravel.gdshader",
                                     "scripts/terrain/crossroads_gravel.gd",
                                     "scripts/terrain/crossroads_terrain.gd",
                                     "scripts/terrain/crossroads_countryside.gd"]]
    if CHECKPOINT in {"pass-08", "pass-09"}:
        files.append(ROOT / "scripts/architecture/production_road_body.gd")
    if CHECKPOINT == "pass-09":
        files.append(ROOT / "scripts/environment/crossroads_understory_geometry.gd")
    hashes = {p.relative_to(ROOT).as_posix(): digest(p) for p in files}
    preserved = {}
    for path in sorted((ROOT / "scripts/levels").glob("*.gd")):
        if path.name in ART or (CHECKPOINT == "pass-03" and path.name == "ashfall_startup.gd"):
            continue
        relative = path.relative_to(ROOT).as_posix()
        baseline = subprocess.check_output(["git", "show", BASE + ":" + relative], cwd=ROOT).replace(b"\r\n", b"\n")
        if hashlib.sha256(baseline).hexdigest() != digest(path):
            raise ValueError("Unexpected non-art script change: " + relative)
        preserved[relative] = digest(path)
    (OUT / "tested-files.json").write_text(json.dumps({"normalization": "LF for text, original bytes for images", "files": hashes, "unchanged_level_scripts_vs_baseline": preserved}, indent=2) + "\n", encoding="utf-8")
    if CHECKPOINT == "pass-04":
        collect_public_validation(logs, gates, len(preserved))
        print(f"Evidence collected: {len(gates)} gates, {len(scripts)} scripts parsed, {len(preserved)} unchanged level scripts")
        return
    if CHECKPOINT == "pass-05":
        collect_foliage_validation(logs, gates, len(preserved))
        print(f"Evidence collected: {len(gates)} gates and {len(scripts)} scripts parsed")
        return
    if CHECKPOINT == "pass-06":
        collect_residential_validation(logs, gates, len(preserved))
        print(f"Evidence collected: {len(gates)} gates and {len(scripts)} scripts parsed")
        return
    if CHECKPOINT == "pass-07":
        collect_route_validation(logs, gates, len(preserved))
        print(f"Evidence collected: {len(gates)} gates and {len(scripts)} scripts parsed")
        return
    if CHECKPOINT == "pass-08":
        collect_vehicle_validation(logs, gates, len(preserved))
        print(f"Evidence collected: {len(gates)} gates and {len(scripts)} scripts parsed")
        return
    if CHECKPOINT == "pass-09":
        collect_understory_validation(logs, gates, len(preserved))
        print(f"Evidence collected: {len(gates)} gates and {len(scripts)} scripts parsed")
        return
    before = json.loads((RECEIPTS / BEFORE_CAPTURE / "capture-manifest.json").read_text())
    after = json.loads((RECEIPTS / AFTER_CAPTURE / "capture-manifest.json").read_text())
    summary = {"checkpoint": CHECKPOINT, "overhaul_status": "active", "base_revision": BASE,
               "engine": after["engine"], "renderer": after["renderer"],
               "hardware": "Windows / NVIDIA GeForce RTX 4080 SUPER / driver 610.60",
               "gates": gates, "preserved_level_scripts": len(preserved),
               "capture_frames": VIEW_COUNT*4, "views_per_mode_per_revision": VIEW_COUNT,
               "art_frame_sample": {"baseline": before["art_frame_sample"], "changed": after["art_frame_sample"],
                                    "baseline_draw_calls": before["views"][0]["draw_calls"], "changed_draw_calls": after["views"][0]["draw_calls"]},
               "limitations": ["One paired art-only 180-frame sample, not gameplay FPS", "Representative gameplay performance and further draw-call optimization remain open", "Audio pack absent", "No new CI run, unaided mission acceptance, standalone export or owner art sign-off", "Public architecture, vehicles, terrain transitions, vegetation and additional interior/prop production remain open"]}
    if CHECKPOINT != "pass-01":
        timing = OUT / "timing"
        timing.mkdir(exist_ok=True)
        pairs = []
        for run in range(1, 4):
            pair = {"run": run}
            views = []
            for stage in ["before", "after"]:
                name = f"{TIMING_PREFIX}-timing-{stage}-{run}"
                manifest = (RECEIPTS / name / "capture-manifest.json").read_text(encoding="utf-8")
                data = json.loads(manifest)
                log = (RECEIPTS / (name + ".log")).read_text(encoding="utf-8")
                if "ERROR:" in log or "ASHFALL_ASSET_REVIEW: PASS views=1" not in log or len(data["views"]) != 1:
                    raise ValueError("Failed timing capture: " + name)
                if data["art_frame_sample"].get("frames") != 180:
                    raise ValueError("Incomplete timing sample: " + name)
                reference = before if stage == "before" else after
                if data["views"][0]["draw_calls"] != reference["views"][0]["draw_calls"]:
                    raise ValueError("Stale timing geometry: " + name)
                (timing / f"{stage}-{run}.json").write_text(manifest, encoding="utf-8")
                (timing / f"{stage}-{run}.log").write_text("\n".join(line.rstrip() for line in log.splitlines()).rstrip()+"\n", encoding="utf-8")
                pair[stage] = data["art_frame_sample"]
                views.append(data["views"][0])
            if views[0]["camera"] != views[1]["camera"] or views[0]["target"] != views[1]["target"]:
                raise ValueError("Unmatched timing cameras")
            pairs.append(pair)
        summary["repeated_art_frame_samples"] = pairs
        summary["repeated_art_summary"] = {
            "method": "Three consecutive baseline/current pairs; median of per-run metrics, not pooled frame percentiles"}
        for stage in ["before", "after"]:
            summary["repeated_art_summary"][stage] = {metric: median(pair[stage][metric] for pair in pairs) for metric in ["median_ms", "p95_ms", "p99_ms"]}
        summary["limitations"][0] = "Art-only arrival samples, frozen player/mission; three repeated pairs plus full-review samples, not gameplay FPS"
        if CHECKPOINT == "pass-02":
            summary["timing_diagnostic"] = "An earlier full-review candidate sample, before furniture visibility preservation was corrected, measured 23.065/25.062 ms median/p95. Its unedited manifest is retained under timing/diagnostic-after-full.json; timing varies with the session."
        if CHECKPOINT == "pass-03":
            summary["limitations"][-1] = "Vehicle silhouettes remain a playtest candidate; public architecture, terrain transitions, vegetation and remaining interior/prop production remain open"
            startup = (RECEIPTS / VALIDATION_DIR / "startup.log").read_text(encoding="utf-8")
            version_line = next(line for line in (ROOT / "project.godot").read_text(encoding="utf-8").splitlines() if line.startswith("config/version="))
            version = version_line.split("=", 1)[1].strip('"')
            if f"ASHFALL_INTRO: PASS version={version} waits_for_enter=true" not in startup:
                raise ValueError("Missing versioned intro acceptance")
            intro = RECEIPTS / VALIDATION_DIR / "00-intro.png"
            (OUT / intro.name).write_bytes(intro.read_bytes())
            summary["playtest"] = {"version": version, "intro": intro.name, "intro_sha256": digest(intro), "entry_requires_confirmation": True, "delivery": "Godot project; standalone export remains open"}
    (OUT / "validation.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")
    print(f"Evidence collected: {len(gates)} gates, {len(scripts)} scripts parsed, {len(preserved)} unchanged level scripts")


def collect_public_validation(logs, gates, preserved_count):
    samples = {}
    for stage in ["before", "after"]:
        name = "p04-collision-" + stage
        data = (RECEIPTS / (name + ".json")).read_text(encoding="utf-8")
        collision_log = (RECEIPTS / (name + ".log")).read_text(encoding="utf-8")
        if "PUBLIC_COLLISION_CONTRACT: captured 8 scope entries" not in collision_log or "ERROR:" in collision_log:
            raise ValueError("Incomplete public collision receipt: " + stage)
        samples[stage] = json.loads(data)
        (logs / (name + ".json")).write_text(data, encoding="utf-8")
    if samples["before"] != samples["after"] or len(samples["after"]) != 8:
        raise ValueError("Public collision contract changed")
    gates["public_collision"] = {"result": "pass", "scope_entries": 8,
                                "shapes": sum(entry["count"] for entry in samples["after"].values())}
    startup = (logs / "startup.log").read_text(encoding="utf-8")
    physics = (logs / "physics.log").read_text(encoding="utf-8")
    for log, marker in [(startup, "ASHFALL_INTRO: PASS version=0.3.0-playtest.1"),
                        (physics, "CROSSROADS_PUBLIC_FINISH_RECEIPT: buildings=7 roof_planes=13"),
                        (physics, "CROSSROADS_CONTINUOUS_EXPEDITION: PASS direct_road_round_trip_m=504.0")]:
        if marker not in log:
            raise ValueError("Missing validation milestone: " + marker)
    summary = {"checkpoint": CHECKPOINT, "overhaul_status": "active", "base_revision": BASE,
               "engine": "4.7.2-stable (official)", "renderer": "gl_compatibility",
               "hardware": "Windows / NVIDIA GeForce RTX 4080 SUPER / driver 610.60",
               "gates": gates, "preserved_level_scripts": preserved_count,
               "art_review": "Baseline and first candidate reviewed in day and night. Final image comparisons are paused.",
               "limitations": ["Audio recordings absent", "Local Windows checks",
                               "One graphical editor access violation after scene construction. A subsequent editor import passed.",
                               "Gameplay performance, unaided mission, export and owner acceptance remain open"]}
    (OUT / "validation.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")


def collect_foliage_validation(logs, gates, preserved_count):
    reference = None
    captures = {}
    statistics = {}
    for stage in ("baseline", "refit"):
        samples = []
        for run in range(1, 4):
            receipt = RECEIPTS / f"p05-walk-{stage}" / f"run-{run}"
            run_log = receipt.with_suffix(".log").read_text(encoding="utf-8")
            if "ERROR:" in run_log or "CROSSROADS_WALK_PROFILE: PASS segments=3" not in run_log:
                raise ValueError("Incomplete walking profile: " + str(receipt))
            sample = json.loads(receipt.with_suffix(".json").read_text(encoding="utf-8"))
            routes = [(p["section"],p["from"],p["to"],p["flashlight"]) for p in sample["segments"]]
            settings = (sample["engine"],sample["renderer"],sample["res"],sample["vsync"],sample["mission_phase"],routes)
            if reference is None:
                reference = settings
            if len(routes) != 3 or settings != reference or any(p["frames"] < 24 for p in sample["segments"]):
                raise ValueError("Unmatched walking playback: " + str(receipt))
            samples.append(sample)
        captures[stage] = samples
        stat_keys = ["median_ms", "p95_ms", "median_draw_calls", "median_primitives"]
        statistics[stage] = {
            route[0]: {key: median(sample["segments"][i][key] for sample in samples) for key in stat_keys}
            for i, route in enumerate(routes)
        }
    (OUT / "walk-timings.json").write_text(json.dumps({"runs": captures, "median_run_statistics": statistics}, indent=2) + "\n", encoding="utf-8")
    topology = (RECEIPTS / "p05-foliage-topology.log").read_text(encoding="utf-8")
    if "ERROR:" in topology or "compared=22 original_vertices=930726 indexed_vertices=437959 failures=0" not in topology:
        raise ValueError("Incomplete foliage topology comparison")
    (logs / "foliage-topology.log").write_text(topology, encoding="utf-8")
    gates["foliage_topology"] = {"result": "pass", "meshes": 22, "vertices_before": 930726, "vertices_after": 437959}
    gates["walking_profile"] = {"result": "pass", "routes": 3, "runs_before": 3, "runs_after": 3}
    summary = {"checkpoint": CHECKPOINT, "overhaul_status": "active", "base_revision": BASE,
               "engine": reference[0], "renderer": reference[1],
               "hardware": "Windows / NVIDIA GeForce RTX 4080 SUPER / driver 610.60",
               "gates": gates, "preserved_level_scripts": preserved_count,
               "limitations": ["Three short controller walks per run with local starts; mission in preparation phase",
                               "Baseline runs precede refit runs", "Final art comparisons are on hold",
                               "Full-mission timings and representative hardware testing remain open"]}
    (OUT / "validation.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")


def collect_residential_validation(logs, gates, preserved_count):
    collisions = {}
    for stage in ("baseline", "refit"):
        name = "p06-interior-" + stage
        log = (RECEIPTS / (name + ".log")).read_text(encoding="utf-8")
        if "ERROR:" in log or "INTERIOR_CONTRACT: homes=12" not in log:
            raise ValueError("Residential contract did not finish: " + stage)
        data = (RECEIPTS / (name + ".json")).read_text(encoding="utf-8")
        collisions[stage] = json.loads(data)
        (logs / (name + ".json")).write_text(data, encoding="utf-8")
    baseline, refit = (collisions[stage] for stage in ("baseline", "refit"))
    if len(baseline) != 12 or set(baseline) != set(refit):
        raise ValueError("Residential comparison omitted a home")
    new_boxes = []
    for home, before in baseline.items():
        after = refit[home]
        for field in ("colliders", "sha", "search", "lights"):
            if before[field] != after[field]:
                raise ValueError(f"Existing {field} changed at {home}")
        if before["sink_boxes"] or before["sink_clear"] or after["sink_clear"] or len(after["sink_boxes"]) > 1:
            raise ValueError("Invalid sink collision placement: " + home)
        if after["sink_boxes"]:
            new_boxes.append(home)
    if len(new_boxes) != 6:
        raise ValueError("Expected one fitted sink per kitchen home")
    if "CROSSROADS_KITCHEN_RECEIPT: round_trips=6 ceiling_fixtures=12" not in (logs / "physics.log").read_text():
        raise ValueError("Kitchen routes were not traversed in Godot")
    if "ASHFALL_FIXTURE_GEOMETRY:" not in (logs / "geometry.log").read_text():
        raise ValueError("Fixture geometry was not exercised")
    gates["residential_contract"] = {
        "result": "pass", "existing_shapes": sum(home["colliders"] for home in baseline.values()),
        "home_count": 12, "sink_colliders": new_boxes,
    }
    summary = {"checkpoint": CHECKPOINT, "overhaul_status": "active", "base_revision": BASE,
               "engine": "4.7.2-stable (official)", "renderer": "gl_compatibility",
               "hardware": "Windows / NVIDIA GeForce RTX 4080 SUPER / driver 610.60",
               "gates": gates, "preserved_level_scripts": preserved_count,
               "limitations": ["Final visual comparisons on hold",
                               "Fixture art includes six kitchens and the existing South White Yard bathroom",
                               "Audio recordings absent"]}
    (OUT / "validation.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")


def collect_route_validation(logs, gates, preserved_count):
    samples = {}
    for stage in ("baseline", "refit"):
        name = "p07-routes-" + stage
        log = (RECEIPTS / (name + ".log")).read_text(encoding="utf-8")
        if "ERROR:" in log or "ROUTE_SURFACE_CONTRACT: meshes=28 collision_sources=12" not in log:
            raise ValueError("Incomplete route comparison: " + stage)
        data = (RECEIPTS / (name + ".json")).read_text(encoding="utf-8")
        samples[stage] = json.loads(data)
        (logs / (name + ".json")).write_text(data, encoding="utf-8")
    before, after = (samples[stage] for stage in ("baseline", "refit"))
    if before["collisions"] != after["collisions"] or len(after["collisions"]) != 12:
        raise ValueError("Road or terrain collision changed")
    if set(before["surfaces"]) != set(after["surfaces"]) or len(after["surfaces"]) != 28:
        raise ValueError("Incomplete route meshes")
    treated = []
    for path, base in before["surfaces"].items():
        current = after["surfaces"][path]
        for field in ("triangle_sha", "triangles", "back_faces", "at"):
            if base[field] != current[field]:
                raise ValueError("The route mesh changed: " + path)
        if "/materials/routes/" in current["material"]:
            treated.append(path)
        elif base["material"] != current["material"]:
            raise ValueError("Unexpected material change: " + path)
    if len(treated) != 23:
        raise ValueError("The gravel pass did not reach all 23 surfaces")
    probe = (RECEIPTS / "p07-gravel-shader.log").read_text(encoding="utf-8")
    if "ERROR:" in probe or "GRAVEL_SHADER_PROBE: PASS" not in probe:
        raise ValueError("Gravel blend or traffic bands failed the rendered check")
    (logs / "gravel-shader.log").write_text(probe, encoding="utf-8")
    if "CROSSROADS_GRAVEL_RECEIPT: surfaces=23" not in (logs / "physics.log").read_text():
        raise ValueError("Missing production gravel receipt")
    gates["route_geometry"] = {"result": "pass", "meshes": 28, "collision_sources": 12, "surfaces_refitted": treated}
    gates["gravel_blend"] = {"result": "pass", "coverage": "edge and end fading, both traffic bands"}
    summary = {"checkpoint": CHECKPOINT, "overhaul_status": "active", "base_revision": BASE,
               "engine": "4.7.2-stable (official)", "renderer": "gl_compatibility",
               "hardware": "Windows / NVIDIA GeForce RTX 4080 SUPER / driver 610.60",
               "gates": gates, "preserved_level_scripts": preserved_count,
               "limitations": ["Final scene visual comparisons on hold", "Audio recordings absent",
                               "Renderer probe isolates gravel blend with known sample colors"]}
    (OUT / "validation.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")


def collect_vehicle_validation(logs, gates, preserved_count):
    samples = {}
    for stage in ("baseline", "refit"):
        name = "p08-vehicle-" + stage
        log = (RECEIPTS / (name + ".log")).read_text(encoding="utf-8")
        if "ERROR:" in log or "VEHICLE_BODY_CONTRACT: vehicles=7" not in log:
            raise ValueError("Incomplete vehicle comparison: " + stage)
        data = (RECEIPTS / (name + ".json")).read_text(encoding="utf-8")
        samples[stage] = json.loads(data)
        (logs / (name + ".json")).write_text(data, encoding="utf-8")
        (logs / (name + ".log")).write_text(log, encoding="utf-8")
    before, after = (samples[stage] for stage in ("baseline", "refit"))
    if before.keys() != after.keys() or len(after) != 7:
        raise ValueError("The vehicle comparison omitted a placement")
    for name, current in after.items():
        old = before[name]
        if any(old[field] != current[field] for field in ("transform", "tyres", "colliders")):
            raise ValueError("Changed vehicle placement, wheels or collision: " + name)
        if len(current["tyres"]) != 4 or len(current["colliders"]) != 1:
            raise ValueError("Incomplete vehicle shape receipt: " + name)
        if old["triangles"] == current["triangles"]:
            raise ValueError("Missing refitted vehicle surfaces: " + name)
    totals = {stage: {field: sum(vehicle[field] for vehicle in sample.values())
                      for field in ("triangles", "visible_meshes")}
              for stage, sample in samples.items()}
    physics = (logs / "physics.log").read_text(encoding="utf-8")
    for marker in ("CROSSROADS_HILLSIDE_LOOP: completed", "CROSSROADS_CONTINUOUS_EXPEDITION: PASS"):
        if marker not in physics:
            raise ValueError("Missing player-controller receipt: " + marker)
    gates["geometry"]["coverage"] += ", fitted vehicle panels and wheel clearance"
    gates["vehicle_placement"] = {"result": "pass", "placements": 7, "colliders": 7,
                                  "wheel_centres": 28, "mesh_totals": totals}
    summary = {"checkpoint": CHECKPOINT, "overhaul_status": "active", "base_revision": BASE,
               "engine": "4.7.2-stable (official)", "renderer": "gl_compatibility",
               "hardware": "Windows / NVIDIA GeForce RTX 4080 SUPER / driver 610.60",
               "gates": gates, "preserved_level_scripts": preserved_count,
               "limitations": ["Vehicle visual comparisons on hold", "Mesh totals are scene counts",
                               "Audio recordings absent"]}
    (OUT / "validation.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")


def collect_understory_validation(logs, gates, preserved_count):
    samples = {}
    for stage in ("baseline", "refit"):
        name = "p09-understory-" + stage
        log = (RECEIPTS / (name + ".log")).read_text(encoding="utf-8")
        if "ERROR:" in log or "UNDERSTORY_CONTRACT: trees=201 placement_groups=64" not in log:
            raise ValueError("Incomplete understory comparison: " + stage)
        data = (RECEIPTS / (name + ".json")).read_text(encoding="utf-8")
        samples[stage] = json.loads(data)
        (logs / (name + ".json")).write_text(data, encoding="utf-8")
        (logs / (name + ".log")).write_text(log, encoding="utf-8")
    before, after = (samples[stage] for stage in ("baseline", "refit"))
    if len(after["trees"]) != 201 or before["trees"] != after["trees"]:
        raise ValueError("Woodland transforms or colliders changed")
    if len(after["batches"]) != 64 or before["batches"] != after["batches"]:
        raise ValueError("Fern and sedge placements changed")
    for kind in ("Fern", "Reed"):
        for metric in ("batches", "triangles"):
            if before["geometry"][kind][metric] <= after["geometry"][kind][metric]:
                raise ValueError(f"Expected fewer {kind} {metric}")
    litter = after["litter"]
    if litter["centres"] < 193 or len(litter["open_road"]) != 7 or any(litter["open_road"]):
        raise ValueError("Woodland litter mask misses canopy centres or reaches the road")
    if litter["rendered_litter_delta"] < 0.015 or litter["rendered_road_delta"] > 0.002:
        raise ValueError("Unexpected rendered woodland material response")
    gates["geometry"]["coverage"] += ", fern and sedge bounds, winding and mesh sharing"
    gates["understory_placement"] = {"result": "pass", "woodland_trees": 201, "plant_groups": 64,
                                      "geometry": {stage: sample["geometry"] for stage, sample in samples.items()}}
    gates["woodland_floor"] = {"result": "pass", **litter}
    summary = {"checkpoint": CHECKPOINT, "overhaul_status": "active", "base_revision": BASE,
               "engine": "4.7.2-stable (official)", "renderer": "gl_compatibility",
               "hardware": "Windows / NVIDIA GeForce RTX 4080 SUPER / driver 610.60",
               "gates": gates, "preserved_level_scripts": preserved_count,
               "limitations": ["New comparison captures on hold", "Mesh totals aggregate all plant placements",
                               "Ground probe uses a fixed neutral light", "Audio recordings absent"]}
    (OUT / "validation.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")


def verify(revision=None):
    receipt = json.loads((OUT / "tested-files.json").read_text())
    for relative, expected in {**receipt["files"], **receipt["unchanged_level_scripts_vs_baseline"]}.items():
        if revision:
            data = subprocess.check_output(["git", "show", revision + ":" + relative], cwd=ROOT)
            actual = digest_bytes(data, Path(relative).suffix)
        else:
            actual = digest(ROOT / relative)
        if actual != expected:
            raise ValueError("Tested bytes changed: " + relative)
    print("PASS: all recorded tested and preserved file hashes match" + (" in " + revision if revision else " in the worktree"))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--verify", action="store_true")
    parser.add_argument("--revision", help="With --verify, inspect Git blobs at this revision instead of worktree files")
    parser.add_argument("--checkpoint", choices=[f"pass-{number:02d}" for number in range(1, 10)], default="pass-01")
    args = parser.parse_args()
    if args.revision and not args.verify:
        parser.error("--revision requires --verify")
    if args.checkpoint == "pass-02":
        CHECKPOINT = args.checkpoint
        BASE = "fe7e651348e46783836959ee879532cad4cb5fa6"
        OUT = ROOT / "docs/production-assets/pass-02"
        VALIDATION_DIR = "final-pass-02"
        IMPORT_LOG = "final-pass-02/import.log"
        BEFORE_CAPTURE = "p02-before-night"
        AFTER_CAPTURE = "p02-after-night"
        VIEW_COUNT = 91
        ART.add("crossroads_realism_finish.gd")
    elif args.checkpoint == "pass-03":
        CHECKPOINT = args.checkpoint
        BASE = "d4ae086039e93097044fefa6854b08e0634e901e"
        OUT = ROOT / "docs/production-assets/pass-03"
        VALIDATION_DIR = "final-pass-03"
        IMPORT_LOG = "final-pass-03/import.log"
        BEFORE_CAPTURE = "p03-before-night"
        AFTER_CAPTURE = "p03-after-night"
        TIMING_PREFIX = "p03"
        VIEW_COUNT = 37
        ART = {"crossroads_vehicles.gd"}
    elif args.checkpoint == "pass-04":
        CHECKPOINT = args.checkpoint
        BASE = "87a84e1118ee03701b67bf6fb00daf2000bcfed1"
        OUT = ROOT / "docs/production-assets/pass-04"
        VALIDATION_DIR = "final-pass-04"
        IMPORT_LOG = "final-pass-04/import.log"
        ART = {"crossroads_destinations.gd", "crossroads_everyday_world.gd", "crossroads_safehouse.gd"}
    elif args.checkpoint == "pass-05":
        CHECKPOINT = args.checkpoint
        BASE = "92f4f552e305b6812f602cf411e79edd22cb519f"
        OUT = ROOT / "docs/production-assets/pass-05"
        VALIDATION_DIR = "final-pass-05"
        IMPORT_LOG = "final-pass-05/import.log"
        ART = {"crossroads_living_trees.gd"}
    elif args.checkpoint == "pass-06":
        CHECKPOINT = args.checkpoint
        BASE = "a02a75c5016f06f82a704d84b4da8ac4481aa50b"
        OUT = ROOT / "docs/production-assets/pass-06"
        VALIDATION_DIR = "final-pass-06"
        IMPORT_LOG = "final-pass-06/import.log"
        ART = {"crossroads_benchmark_homestead.gd", "crossroads_household_details.gd"}
    elif args.checkpoint == "pass-07":
        CHECKPOINT = args.checkpoint
        BASE = "f6623f673b3b98061c4a0bd922b0cb71f0003a01"
        OUT = ROOT / "docs/production-assets/pass-07"
        VALIDATION_DIR = "final-pass-07"
        IMPORT_LOG = "final-pass-07/import.log"
        ART = {"crossroads_scene.gd", "crossroads_destinations.gd"}
    elif args.checkpoint == "pass-08":
        CHECKPOINT = args.checkpoint
        BASE = "6bb768384e7c0a2a151d830451f5f7ed3ba0b9d0"
        OUT = ROOT / "docs/production-assets/pass-08"
        VALIDATION_DIR = "final-pass-08"
        IMPORT_LOG = "final-pass-08/import.log"
        ART = {"crossroads_vehicles.gd", "crossroads_destinations.gd"}
    elif args.checkpoint == "pass-09":
        CHECKPOINT = args.checkpoint
        BASE = "b07ba12ac3daa656d1df83b52c34067a612a030b"
        OUT = ROOT / "docs/production-assets/pass-09"
        VALIDATION_DIR = "final-pass-09"
        IMPORT_LOG = "final-pass-09/import.log"
        ART = {"crossroads_living_landscape.gd", "crossroads_scene.gd"}
    verify(args.revision) if args.verify else collect()
