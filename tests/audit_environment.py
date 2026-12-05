"""Static package boundary and literal Godot resource audit. Python 3, no dependencies."""
from pathlib import Path
import re
import sys
import json
import struct

ROOT = Path(__file__).resolve().parents[1]
errors = []
checked = 0
forbidden_dirs = ("scenes/legacy", "scenes/loot", "scenes/props/", "scenes/decorative",
                  "assets/characters", "assets/items", "assets/decorative", "scripts/runtime",
                  "scenes/testing", "scenes/briar_creek/", "scenes/crossroads_kit/",
                  "scenes/crossroads_props/", "scenes/extra_dressing/", "assets/props/")
for path in ROOT.rglob("*"):
    if not path.is_file():
        continue
    rel = path.relative_to(ROOT).as_posix()
    if rel.startswith((".git/", ".godot/", "authoring_output/")):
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
# The original GLBs contain the images; the extracted duplicate companions are not sources.
for model in sorted((ROOT / "assets/crossroads_kit").glob("*.glb")):
    try:
        data = model.read_bytes()
        magic, version, total = struct.unpack_from("<4sII", data)
        length, kind = struct.unpack_from("<II", data, 12)
        if magic != b"glTF" or version != 2 or total != len(data) or kind != 0x4E4F534A:
            raise ValueError("invalid GLB header or JSON chunk")
        doc = json.loads(data[20:20 + length].decode("utf-8"))
        for image in doc.get("images", []):
            if "bufferView" not in image and not image.get("uri", "").startswith("data:"):
                raise ValueError("external image dependency")
        if not doc.get("images") or not doc.get("meshes"):
            raise ValueError("expected embedded images and meshes")
        config = Path(str(model) + ".import").read_text(encoding="utf-8")
        if not re.search(r"^gltf/embedded_image_handling=3$", config, re.M):
            raise ValueError("expected embedded uncompressed image import")
    except (OSError, ValueError, struct.error) as exc:
        errors.append(f"{model.name}: {exc}")
for duplicate in (ROOT / "assets/crossroads_kit").iterdir():
    if duplicate.name.endswith((".jpg", ".png", ".jpg.import", ".png.import")):
        errors.append(f"Extracted kit texture must not be committed: {duplicate.name}")
project = (ROOT / "project.godot").read_text()
if not re.search(r'^run/main_scene\s*=\s*"res://scenes/levels/crossroads\.tscn"\s*
if errors:
    print("\n".join(errors), file=sys.stderr)
    raise SystemExit(1)
print(f"PASS: {checked} text resources checked; no missing literal paths or forbidden content.")
, project, re.M):
    errors.append("Crossroads must be the only configured main scene")
if errors:
    print("\n".join(errors), file=sys.stderr)
    raise SystemExit(1)
print(f"PASS: {checked} text resources checked; no missing literal paths or forbidden content.")
