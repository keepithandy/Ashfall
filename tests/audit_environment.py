"""Static source-package and literal Godot resource audit (Python 3, stdlib).

A retained library is not evidence of a live placement or export approval.
The explicit manifest is intentionally not a directory-wide exemption.
"""
import argparse
import json
from pathlib import Path
import re
import struct
import sys

ROOT = Path(__file__).resolve().parents[1]
MANIFEST = "tests/environment_asset_disposition.json"
FORBIDDEN_DIRS = (
    "scenes/legacy", "scenes/loot", "scenes/props/", "scenes/decorative",
    "assets/characters", "assets/items", "assets/decorative", "scripts/runtime",
    "scenes/testing", "scenes/briar_creek/", "scenes/crossroads_kit/",
    "scenes/crossroads_props/", "scenes/extra_dressing/", "assets/props/",
)
REMOVED_SCENE_DEPENDENCIES = (
    "scenes/props/", "scenes/workshop/", "scenes/decorative",
)
TEXT_SUFFIXES = {
    ".gd", ".tscn", ".tres", ".gdshader", ".gdshaderinc", ".import", ".json", ".godot",
}
IGNORED_PREFIXES = (".git/", ".godot/", "authoring_output/", "receipts/")
RESOURCE = re.compile(r'res://([^"\s\)\],]+)')


def load_policy(root):
    policy = json.loads((root / MANIFEST).read_text(encoding="utf-8"))
    if policy["schema"] != 1:
        raise ValueError("unknown asset disposition schema")
    retained = policy["retained"]
    household = set(retained["household_draft_scenes"])
    gallery = retained["household_gallery"]
    catalog = retained["household_catalog"]
    props = set(retained["reusable_props"])
    paths = household | {gallery, catalog} | props
    if len(household) != 30 or len(props) != 3 or len(paths) != 35:
        raise ValueError("expected 30 household scenes, gallery, catalog and three props")
    if any(not p.startswith("scenes/decorative_interiors/household_30/")
           or not p.endswith(".tscn") for p in household):
        raise ValueError("invalid household disposition path")
    if gallery != "scenes/decorative_interiors/household_30_gallery.tscn" or catalog != "assets/decorative_interiors/HOUSEHOLD_30.md":
        raise ValueError("invalid household gallery/catalog disposition")
    if props != {"scenes/props/cardboard_box.tscn",
                 "scenes/props/county_transit_shelter.tscn",
                 "scenes/props/retail_cash_register.tscn"}:
        raise ValueError("unreviewed prop disposition")
    optional = {}
    for item in policy["optional_recordings"]:
        key = (item["source"], item["target"])
        if key in optional or item["guard"] != "resource_loader_exists":
            raise ValueError("invalid optional resource disposition")
        if not item["target"].startswith("assets/audio/recordings/") or not item["target"].endswith(".ogg"):
            raise ValueError("optional recording outside review pack")
        optional[key] = item
    return paths, household, gallery, props, optional


def guarded_optional(content, target):
    # Match the actual local variable assignment, existence check and guarded
    # load. An arbitrary comment, unguarded preload, or different source is
    # not a valid exemption. The literal must occur exactly once.
    pattern = (
        r'(?m)^([ \t]*)var path := "res://' + re.escape(target)
        + r'"\s*\n\1if ResourceLoader\.exists\(path\):\s*\n'
        + r'\1[ \t]+var stream := ResourceLoader\.load\(path\) as AudioStreamOggVorbis\b'
    )
    return content.count("res://" + target) == 1 and re.search(pattern, content) is not None


def audit(root):
    errors = []
    checked = 0
    optional_absent = []
    try:
        retained, household, gallery, props, optional = load_policy(root)
    except (OSError, ValueError, KeyError, TypeError) as exc:
        return [f"Invalid asset disposition: {exc}"], checked, optional_absent
    for path in sorted(retained):
        if not (root / path).is_file():
            errors.append(f"Retained library resource missing: {path}")
    optional_seen = set()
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
        for target in sorted(set(RESOURCE.findall(content))):
            if target.startswith(".godot/") or target.endswith("/"):
                continue
            key = (rel, target)
            if key in optional:
                optional_seen.add(key)
                if not guarded_optional(content, target):
                    errors.append(f"{rel}: optional resource guard invalid {target}")
                elif not (root / target).is_file():
                    optional_absent.append(f"{rel}: optional recording absent {target}")
                continue
            if not (root / target).exists():
                errors.append(f"{rel}: missing resource {target}")
            # Preserve the removed-dependency gate even when a stale file is
            # present. Only named props and the gallery's exact 30 edges
            # are recognized; draft household references from other scenes
            # need a deliberate future production decision.
            if path.suffix == ".tscn" and target.startswith(REMOVED_SCENE_DEPENDENCIES):
                if target not in props and not (rel == gallery and target in household):
                    errors.append(f"{rel}: removed prop dependency res://{target}")
        if path.suffix == ".tscn":
            for tag, function in (("ext_resource", "ExtResource"), ("sub_resource", "SubResource")):
                ids = set(re.findall(r'^\[' + tag + r' .*? id="([^"]+)"', content, re.M))
                used = set(re.findall(function + r'\("([^"]+)"\)', content))
                for unknown in sorted(used - ids):
                    errors.append(f"{rel}: undefined {function} {unknown}")
    for source, target in sorted(set(optional) - optional_seen):
        errors.append(f"{source}: stale optional disposition {target}")

    # Retain original embedded-image and duplicate companion checks.
    kit = root / "assets/crossroads_kit"
    if not kit.is_dir():
        errors.append("Missing crossroads kit directory")
    else:
        for model in sorted(kit.glob("*.glb")):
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
        for duplicate in sorted(kit.iterdir()):
            if duplicate.name.endswith((".jpg", ".png", ".jpg.import", ".png.import")):
                errors.append(f"Extracted kit texture must not be committed: {duplicate.name}")
    try:
        project = (root / "project.godot").read_text(encoding="utf-8").splitlines()
    except (OSError, UnicodeError) as exc:
        errors.append(f"Unreadable project.godot: {exc}")
        project = []
    if 'run/main_scene="res://scenes/levels/ashfall_startup.tscn"' not in project:
        errors.append("Ashfall startup must be the configured main scene")
    if 'renderer/rendering_method="gl_compatibility"' not in project:
        errors.append("Default renderer must match the Compatibility acceptance path")
    return errors, checked, optional_absent


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=ROOT, help="project root (isolated fixtures supported)")
    args = parser.parse_args()
    errors, checked, optional_absent = audit(args.root.resolve())
    for entry in optional_absent:
        print("INFO:", entry)
    if errors:
        print("\n".join(errors), file=sys.stderr)
        return 1
    print(f"PASS: {checked} text resources checked; no missing required literal paths or forbidden content.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
