"""Run the original audit on a clean detached baseline and classify every line."""
import argparse
from collections import Counter
import json
from pathlib import Path
import subprocess
import sys

HERE = Path(__file__).resolve().parent
policy = json.loads((HERE / "environment_asset_disposition.json").read_text(encoding="utf-8"))
parser = argparse.ArgumentParser()
parser.add_argument("baseline", type=Path)
parser.add_argument("receipt", type=Path)
args = parser.parse_args()
root = args.baseline.resolve()
revision = subprocess.check_output(["git", "-C", str(root), "rev-parse", "HEAD"], text=True).strip()
if revision != policy["baseline_revision"]:
    raise SystemExit("Wrong baseline revision: " + revision)
if subprocess.check_output(["git", "-C", str(root), "status", "--porcelain", "--untracked-files=all"], text=True).strip():
    raise SystemExit("Baseline must be a clean checkout")
result = subprocess.run([sys.executable, str(root / "tests/audit_environment.py")], cwd=root, capture_output=True, text=True)
args.receipt.parent.mkdir(parents=True, exist_ok=True)
args.receipt.write_text(f"revision={revision}\nexit={result.returncode}\nSTDOUT:\n{result.stdout}\nSTDERR:\n{result.stderr}", encoding="utf-8")
print(args.receipt.read_text(encoding="utf-8"))
# The pinned checkout predates the removal of the draft library.
baseline = policy["baseline"]
gallery = baseline["household_gallery"]
paths = baseline["household_draft_scenes"] + [gallery, baseline["household_catalog"]] + baseline["reusable_props"]
expected = Counter("Excluded legacy content: " + p for p in paths)
expected[gallery + ": removed prop dependency res://scenes/decorative"] += 1
for item in baseline["missing_recordings"]:
    expected[item["source"] + ": missing resource " + item["target"]] += 1
actual = Counter(line for line in result.stderr.splitlines() if line.strip())
report = {"revision": revision, "exit": result.returncode, "diagnostics": sum(actual.values()), "retained_paths": len(paths), "gallery_dependency": 1, "optional_recordings": len(baseline["missing_recordings"]), "unexpected": list((actual-expected).elements()), "not_reproduced": list((expected-actual).elements())}
args.receipt.with_suffix(".json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
print(json.dumps(report, indent=2))
if result.returncode != 1 or actual != expected:
    raise SystemExit("A01 baseline differs: investigate unexpected or missing diagnostics; do not accept")
print("AF00_A01_BASELINE: PASS")
