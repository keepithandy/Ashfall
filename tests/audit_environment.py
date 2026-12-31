"""Static source-package and literal Godot resource audit (Python 3, stdlib).

A retained library is not evidence of a live placement or export approval.
The explicit manifest is intentionally not a directory-wide exemption.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
MANIFEST = "tests/environment_asset_disposition.json"
FORBIDDEN_DIRS = (
    "scenes/legacy", "scenes/loot", "scenes/props/", "scenes/decorative",
    "assets/characters", "assets/items", "assets/decorative", "scripts/runtime",
    "scenes/testing", "scenes/briar_creek/", "scenes/crossroads_kit/",
    "scenes/crossroads_props/", "scenes/extra_dressing/", "assets/props/",
    "assets/crossroads_kit/", "assets/models/household/", "dev/reviews/legacy/",
    "dev/reviews/props/household_30_gallery.tscn",
)
REMOVED_DEPENDENCIES = (
    "scenes/props/", "scenes/workshop/", "scenes/decorative", "assets/crossroads_kit/",
)
TEXT_SUFFIXES = {
    ".gd", ".tscn", ".tres", ".gdshader", ".gdshaderinc", ".import", ".json", ".godot",
}
IGNORED_PREFIXES = (".git/", ".godot/", "authoring_output/", "receipts/")
# Godot quotes paths, including generated texture imports with spaces.
# Keep checking unquoted references in scripts and comments, too.
RESOURCE = re.compile(r'''(["'])res://([^\r\n]*?)\1|res://([^"'\s)\],]+)''')


def load_policy(root):
    policy = json.loads((root / MANIFEST).read_text(encoding="utf-8"))
    if policy["schema"] != 2:
        raise ValueError("unknown asset disposition schema")
    # The historical findings are for baseline reproduction only.
    retained = policy["retained"]
    props = set(retained["reusable_props"])
    # Pin the reviewed names independently of the manifest. No wildcard grants
    # for the former draft folder. Hash the sorted UTF-8 paths joined by LF.
    names = "\n".join(sorted(props)).encode("utf-8")
    if hashlib.sha256(names).hexdigest() != "f43c1455919a218383e5e6f897cef26ae2571d7aaf883d2ebb8b1f6e71c85787":
        raise ValueError("unreviewed prop disposition")
    if retained["kit_material"] != "assets/crossroads_kit/materials/concrete.tres":
        raise ValueError("unreviewed kit material")
    return props | {retained["kit_material"]}


def audit(root):
    errors = []
    checked = 0
    try:
        retained = load_policy(root)
    except (OSError, ValueError, KeyError, TypeError) as exc:
        return [f"Invalid asset disposition: {exc}"], checked
    for path in sorted(retained):
        if not (root / path).is_file():
            errors.append(f"Retained library resource missing: {path}")
    for path in sorted(root.rglob("*")):
        if not path.is_file():
            continue
        rel = path.relative_to(root).as_posix()
        if rel.startswith(IGNORED_PREFIXES):
            continue
        if rel.startswith(FORBIDDEN_DIRS) and rel not in retained:
            errors.append(f"Excluded legacy content: {rel}")
        if path.suffix not in TEXT_SUFFIXES:
            continue
        checked += 1
        try:
            content = path.read_text(encoding="utf-8")
        except (OSError, UnicodeError) as exc:
            errors.append(f"{rel}: unreadable text resource: {exc}")
            continue
        production = rel == "project.godot" or rel.startswith(("scenes/", "scripts/", "assets/"))
        # JSON test anchors embed quoted GDScript. Only unquoted command
        # examples in prose may have a sentence-ending period.
        source = content.replace(r'\"', '"') if path.suffix == ".json" else content
        targets = {quoted or bare.removesuffix(".") for _, quoted, bare in RESOURCE.findall(source)}
        for target in sorted(targets):
            if production and (target == "dev" or target.startswith("dev/")):
                errors.append(f"{rel}: production depends on development content res://{target}")
            if target.startswith(".godot/") or target.endswith("/"):
                continue
            if not (root / target).exists():
                errors.append(f"{rel}: missing resource {target}")
            if target.startswith(REMOVED_DEPENDENCIES) and target not in retained:
                errors.append(f"{rel}: removed prop dependency res://{target}")
        if path.suffix == ".tscn":
            for tag, function in (("ext_resource", "ExtResource"), ("sub_resource", "SubResource")):
                ids = set(re.findall(r'^\[' + tag + r' .*? id="([^"]+)"', content, re.M))
                used = set(re.findall(function + r'\("([^"]+)"\)', content))
                for unknown in sorted(used - ids):
                    errors.append(f"{rel}: undefined {function} {unknown}")
    try:
        project = (root / "project.godot").read_text(encoding="utf-8").splitlines()
    except (OSError, UnicodeError) as exc:
        errors.append(f"Unreadable project.godot: {exc}")
        project = []
    if 'run/main_scene="res://scenes/levels/ashfall_startup.tscn"' not in project:
        errors.append("Ashfall startup must be the configured main scene")
    if 'renderer/rendering_method="gl_compatibility"' not in project:
        errors.append("Default renderer must match the Compatibility acceptance path")
    return errors, checked


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=ROOT, help="project root (isolated fixtures supported)")
    args = parser.parse_args()
    errors, checked = audit(args.root.resolve())
    if errors:
        print("\n".join(errors), file=sys.stderr)
        return 1
    print(f"PASS: {checked} text resources checked; no missing required literal paths or forbidden content.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
