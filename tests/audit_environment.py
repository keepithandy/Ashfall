"""Static package boundary and literal Godot resource audit. Python 3, no dependencies."""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
errors = []
checked = 0
forbidden_dirs = ("scenes/legacy", "scenes/loot", "scenes/props/", "scenes/decorative",
                  "assets/characters", "assets/items", "assets/decorative", "scripts/runtime",
                  "scenes/testing", "scenes/briar_creek/")
for path in ROOT.rglob("*"):
    if not path.is_file():
        continue
    rel = path.relative_to(ROOT).as_posix()
    if rel.startswith((".git/", ".godot/")):
        continue
    if rel.startswith(forbidden_dirs):
        errors.append(f"Excluded legacy content: {rel}")
    if path.suffix not in (".gd", ".tscn", ".tres", ".gdshader", ".import", ".json", ".godot"):
        continue
    checked += 1
    content = path.read_text(encoding="utf-8")
    for target in re.findall(r'res://([^"\s\)\],]+)', content):
        if target.startswith(".godot/") or target.endswith("/"):
            continue
        if not (ROOT / target).exists():
            errors.append(f"{rel}: missing resource {target}")
    if path.suffix == ".tscn":
        for tag, function in (("ext_resource", "ExtResource"), ("sub_resource", "SubResource")):
            ids = set(re.findall(r'^\[' + tag + r' .*? id="([^"]+)"', content, re.M))
            used = set(re.findall(function + r'\("([^"]+)"\)', content))
            for unknown in sorted(used - ids):
                errors.append(f"{rel}: undefined {function} {unknown}")
        for banned in ("res://scenes/props/", "res://scenes/workshop/", "res://scenes/decorative"):
            if banned in content:
                errors.append(f"{rel}: removed prop dependency {banned}")
if re.search(r"^run/main_scene\s*=", (ROOT / "project.godot").read_text(), re.M):
    errors.append("Asset-only package must not declare a playable main scene")
if errors:
    print("\n".join(errors), file=sys.stderr)
    raise SystemExit(1)
print(f"PASS: {checked} text resources checked; no missing literal paths or forbidden content.")
