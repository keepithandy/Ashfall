"""D16: reconcile same-run automated receipts, never certify human acceptance."""
import argparse
import hashlib
import json
import re
from pathlib import Path

REVISIONS = ("a01/candidate-revision.txt", "a03/candidate-revision.txt",
             "e01/revision.txt", "a04/revision.txt", "a05/revision.txt")
MARKERS = {
    "a01/a02-inventory.log": ["AF00_A02_INVENTORY: PASS"],
    "a03/field_kit.log": ["ASHFALL_FIELD_KIT: PASS"],
    "a03/field_kitchen.log": ["ASHFALL_FIELD_KITCHEN: PASS"],
    "a03/exchange_ui.log": ["ASHFALL_EXCHANGE_UI: PASS"],
    "a03/pack_grid.log": [],
    "a03/live-registry.log": ["AF00_A03_ACCEPTANCE: PASS", *[
        "AF03_" + s + ": PASS" for s in
        ("D07_STORY", "D10_VULNERABILITY", "D12_PERSISTENCE",
         "D13_SAFEHOUSE", "D14_ACCESSIBILITY")]],
    "e01/desk.log": ["AF01_E01_DESK: PASS"],
    "e01/board.log": ["AF01_E01_BOARD: PASS"],
    "a04/physics.log": ["AF00_A04_PHYSICS: PASS", "AF03_D06_PHASE_GATE: PASS",
                         "AF03_D08_WORLD: PASS", "AF03_D11_WORLD: PASS", "AF03_D16_WORLD: PASS"],
    "a04/startup.log": ["AF00_A04_STARTUP: PASS", "AF03_D14_RENDER: PASS"],
    "a04/cooking-render.log": ["AF02_R072_RENDERED_EVIDENCE: PASS", "AF02_COOKING_PLAYTEST: PASS"],
    "a04/dread-render.log": ["AF03_D04_RENDERED_EVIDENCE: PASS", "AF03_D04_CREATURE: PASS"],
    "a04/smoke_audio_acoustics.log": ["AF03_" + s + ": PASS" for s in
        ("D05_ACOUSTICS", "D06_AMBIENT", "D11_DIRECTOR", "D12_AMBIENCE")],
    "a04/smoke_player_movement.log": ["AF03_D10_MOVEMENT: PASS"],
    "a04/smoke_settings.log": ["AF03_D14_SETTINGS: PASS"],
    "a04/smoke_crossroads_threat.log": ["AF03_" + s + ": PASS" for s in
        ("D02_INTELLIGENCE", "D03_NAVIGATION", "D04_CREATURE", "D08_VISIBILITY",
         "D09_INTERIOR", "D12_PATROL", "D13_BOUNDARY", "D152_REPLAY")],
    "a05/first/startup.log": ["AF00_A04_STARTUP: PASS", "AF03_D14_RENDER: PASS"],
    "a05/warm/startup.log": ["AF00_A04_STARTUP: PASS", "AF03_D14_RENDER: PASS"],
    "a05/dread-export-exclusion.log": ["AF03_D152_EXPORT_EXCLUSION: PASS"],
}
HUMAN_OPEN = {
    "G01/G02": "Actual hidden-player evidence and fair perception at player viewpoint",
    "G03/G07/G08/G09": "Complete physical route, interior retreat, full seed/worst-case matrix",
    "G04": "Independent art/animation review; resolve D04.1 deferred Blender refinement",
    "G05/G06": "Windows speaker/headphone listening and threat-on/off quiet route",
    "G10/G11/G12": "AF00–AF02 human closeout, two expeditions and intentional loss",
    "G13": "Matched hardware CPU/GPU, frame-time and repeated memory measurements",
    "G14": "Independent human participants; minimum five, four explain encounter and response",
    "G15/G16": "Defect disposition, technical and creative approval, owner decision",
}

def require(ok, message):
    if not ok:
        raise ValueError(message)

def check(root, revision):
    require(bool(re.fullmatch(r"[0-9a-f]{40}", revision)), "Full candidate SHA required")
    files = {}
    def read(name):
        data = (root / name).read_bytes()
        require(bool(data), "Empty receipt: " + name)
        files[name] = hashlib.sha256(data).hexdigest()
        return data.decode("utf-8")
    for name in REVISIONS:
        require(read(name).strip()==revision, "Revision mismatch: " + name)
    for name, markers in MARKERS.items():
        lines = read(name).splitlines()
        if name == "a03/pack_grid.log":
            results = [line for line in lines if line.startswith("ASHFALL_PACK_GRID:")]
            require(len(results) == 1 and
                    re.fullmatch(r"ASHFALL_PACK_GRID: PASS items=[1-9][0-9]* failures=0", results[0]),
                    "Missing, duplicate or invalid grid result: " + name)
        for marker in markers:
            require(lines.count(marker)==1, "Missing or duplicate receipt: " + name + " / " + marker)
        require(not any(re.search(r"SCRIPT ERROR:|ERROR:|ObjectDB instances were leaked|Leaked instance:", line)
                        for line in lines), "Runtime error in " + name)
    trace = json.loads(read("a04/dread-traces/physical-replay.json"))
    require(len(trace["inputs"])==60 and len(trace["receipts"])==2, "Incomplete replay tape")
    for receipt in trace["receipts"]:
        require(receipt["revision"]==revision and receipt["schema"]==2 and receipt["ticks"]==60
                and receipt["dropped"]==0 and receipt["count"]==len(receipt["records"]),
                "Replay receipt mismatch or overflow")
    package = json.loads(read("a05/package-integrity.json"))
    require(package["revision"]==revision and package["packageIntegrity"]=="verified"
            and package["windowsLaunchVerified"] is False
            and package["humanAcceptance"]=="not assessed", "Invalid package identity/acceptance")
    return {"schema":1,"revision":revision,"automated_receipts":"verified",
            "release_approved":False,"windows_launch_verified":False,"human_acceptance":"not assessed",
            "receipt_sha256":files,"package":package,"remaining_evidence":HUMAN_OPEN}

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("--revision", required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    try:
        result = check(args.root,args.revision)
    except (OSError, ValueError, KeyError, TypeError) as exc:
        print("AF03_D16_RECEIPTS: FAIL - " + str(exc))
        return 1
    args.output.write_text(json.dumps(result,indent=2)+"\n",encoding="utf-8")
    print("AF03_D16_RECEIPTS: PASS (automated evidence only)")
    return 0

if __name__=="__main__":
    raise SystemExit(main())
