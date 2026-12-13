"""AF00 A02: keep the reviewed test disposition complete and tied to source."""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MANIFEST = "tests/test_disposition.json"
SELF = "tests/check_test_disposition.py"
SUFFIXES = {".gd", ".py", ".ps1", ".sh"}
KINDS = {"live", "fixture", "replace", "retire"}


def blob_sha(data):
    return hashlib.sha1(b"blob " + str(len(data)).encode() + b"\0" + data).hexdigest()


def validate(root, manifest):
    errors = []
    entries = manifest["tests"]
    actual = {p.relative_to(root).as_posix() for p in (root / "tests").rglob("*")
              if p.is_file() and p.suffix in SUFFIXES and "__pycache__" not in p.parts}
    for path in sorted(actual - set(entries)):
        errors.append("Unclassified test: " + path)
    for path in sorted(set(entries) - actual):
        errors.append("Missing classified test: " + path)
    findings = []
    for path in sorted(actual & set(entries)):
        entry = entries[path]
        if entry["status"] not in KINDS or not all(entry.get(k) for k in ("owner", "scope", "followup")):
            errors.append("Invalid disposition: " + path)
        if entry["status"] == "replace" and not entry["findings"]:
            errors.append("Replacement without concrete finding: " + path)
        # Reviewed Git blobs use LF. Windows checkouts may expand LF to CRLF.
        data = (root / path).read_bytes().replace(b"\r\n", b"\n")
        if path != SELF and blob_sha(data) != entry["reviewed_blob"]:
            errors.append("Reviewed test changed; reconcile disposition: " + path)
        lines = data.decode("utf-8").splitlines()
        for finding in entry["findings"]:
            matches = [i for i, line in enumerate(lines, 1) if finding["anchor"] in line]
            if not matches or finding["disposition"] not in KINDS or not finding["replacement"]:
                errors.append("Invalid or missing source anchor: " + path + ": " + finding["anchor"])
            findings.append({"path": path, "lines": matches, **finding})
    return errors, findings


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--receipt", type=Path)
    args = parser.parse_args()
    manifest = json.loads((ROOT / MANIFEST).read_text(encoding="utf-8"))
    if manifest["schema"] != 1:
        raise SystemExit("Unsupported disposition schema")
    errors, findings = validate(ROOT, manifest)
    # Negative control: a removed classification must fail inventory completeness.
    altered = json.loads(json.dumps(manifest))
    del altered["tests"]["tests/smoke_startup.gd"]
    negative, _ = validate(ROOT, altered)
    if "Unclassified test: tests/smoke_startup.gd" not in negative:
        errors.append("Inventory negative control failed")
    counts = dict(Counter(item["status"] for item in manifest["tests"].values()))
    receipt = {"reviewed_revision": manifest["reviewed_revision"], "counts": counts,
               "tests": len(manifest["tests"]), "findings": findings,
               "errors": errors, "negative_control": "passed" if not errors else "check errors"}
    if args.receipt:
        args.receipt.parent.mkdir(parents=True, exist_ok=True)
        args.receipt.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
    print(json.dumps({"tests": receipt["tests"], "counts": counts, "findings": len(findings), "errors": errors}, indent=2))
    if errors:
        return 1
    print("AF00_A02_INVENTORY: PASS")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
