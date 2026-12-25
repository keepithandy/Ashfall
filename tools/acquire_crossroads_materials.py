"""Acquire verified photographic CC0 material packs from Poly Haven.

Uses the public source API, records exact original bytes and source metadata.
Does not modify project materials, the accepted source manifest or gameplay.
No runtime network access. No invented replacement maps. Explicit --verify
checks a previously acquired immutable candidate receipt without networking.
"""
import argparse
import hashlib
import json
import re
import shutil
import tempfile
from pathlib import Path
from urllib.parse import urlparse
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ("bark_brown_02", "clean_asphalt", "leafy_grass", "wood_floor_worn")
PACKS = {"surfaces": ASSETS,
         "architecture": ("painted_plaster_wall", "factory_wall", "wood_table_001"),
         "public": ("brick_wall_09", "concrete_block_wall_02", "weathered_plank_siding",
                    "box_profile_metal_sheet", "concrete_brick_wall_001"),
         "routes": ("gravel_ground_01", "gravel_floor_02")}
MAPS = {"diff": "albedo.jpg", "nor_gl": "normal.jpg",
        "rough": "roughness.jpg", "ao": "ao.jpg"}
API = "https://api.polyhaven.com"
AGENT = "Northline-Ashfall-MaterialReview/1.0 (+https://github.com/keepithandy/Ashfall)"
MAX_FILE = 32 * 1024 * 1024

def get(url, limit, host):
    if urlparse(url).scheme != "https" or urlparse(url).hostname != host:
        raise ValueError("Unexpected source host: " + url)
    with urlopen(Request(url, headers={"User-Agent": AGENT}), timeout=45) as r:
        if urlparse(r.geturl()).scheme != "https" or urlparse(r.geturl()).hostname != host:
            raise ValueError("Unexpected redirected source: " + r.geturl())
        data = r.read(limit + 1)
    if len(data) > limit:
        raise ValueError("Source exceeded size limit")
    return data

def api(path):
    return json.loads(get(API + path, 24 * 1024 * 1024, "api.polyhaven.com"))

def sha(data):
    return hashlib.sha256(data).hexdigest()

def jpeg_dimensions(data):
    if not data.startswith(b"\xff\xd8") or not data.endswith(b"\xff\xd9"):
        raise ValueError("Not a complete JPEG")
    p = 2
    while p < len(data) - 4:
        if data[p] != 255:
            raise ValueError("Invalid JPEG marker")
        while data[p] == 255:
            p += 1
        marker = data[p]
        p += 1
        if marker in (0xd9, 0xda):
            break
        if marker in (0xd8, 0x01) or 0xd0 <= marker <= 0xd7:
            continue
        n = int.from_bytes(data[p:p+2], "big")
        if n < 2 or p+n > len(data):
            raise ValueError("Invalid JPEG segment")
        if marker in (0xc0, 0xc1, 0xc2, 0xc3):
            return [int.from_bytes(data[p+5:p+7], "big"),
                    int.from_bytes(data[p+3:p+5], "big")]
        p += n
    raise ValueError("JPEG dimensions not found")

def required_maps(asset_id):
    # The asphalt material uses a fixed roughness to avoid dry-road glare.
    if asset_id == "clean_asphalt":
        return {kind: name for kind, name in MAPS.items() if kind != "rough"}
    return MAPS

def verify(dest, asset_ids=ASSETS):
    receipt = json.loads((dest / "receipt.json").read_text(encoding="utf-8"))
    if receipt.get("schema") != 1 or receipt.get("status") != "candidate":
        raise ValueError("Invalid candidate receipt")
    if [a["id"] for a in receipt["assets"]] != list(asset_ids):
        raise ValueError("Unexpected asset list")
    for asset in receipt["assets"]:
        if asset["license"] != "CC0" or not asset["authors"]:
            raise ValueError("Missing provenance")
        if set(asset["maps"]) != set(required_maps(asset["id"]).values()):
            raise ValueError("Missing required PBR map")
        for filename, record in asset["maps"].items():
            data = (dest / asset["id"] / filename).read_bytes()
            if (len(data) != record["size"] or sha(data) != record["sha256"]
                    or hashlib.md5(data).hexdigest() != record["md5"]
                    or jpeg_dimensions(data) != record["pixels"]):
                raise ValueError("Candidate bytes changed: " + filename)
    count = sum(len(asset["maps"]) for asset in receipt["assets"])
    print(f"MATERIAL_CANDIDATES_VERIFIED: assets={len(asset_ids)} maps={count}")
    return receipt

def acquire(dest, asset_ids=ASSETS):
    if dest.exists():
        return verify(dest, asset_ids)
    catalog = api("/assets?t=textures")
    dest.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=dest.parent, prefix="material-stage-") as tmp:
        stage = Path(tmp) / "pack"
        stage.mkdir()
        receipt = {"schema": 1, "status": "candidate", "source": "Poly Haven",
                   "assets": []}
        for asset_id in asset_ids:
            meta = catalog[asset_id]
            dimensions = meta["dimensions"]
            if meta["type"] != 1 or len(dimensions) != 2 or min(dimensions) <= 0:
                raise ValueError("Not a measured texture: " + asset_id)
            files = api("/files/" + asset_id)
            folder = stage / asset_id
            folder.mkdir()
            record = {"id": asset_id, "name": meta["name"], "license": "CC0",
                      "source": "https://polyhaven.com/a/" + asset_id,
                      "authors": meta["authors"], "dimensions_mm": dimensions,
                      "source_files_hash": meta.get("files_hash"), "maps": {}}
            for kind, filename in required_maps(asset_id).items():
                # The public API uses display labels on older assets and
                # short names on others. Resolve documented map aliases;
                # never substitute a different surface or fabricate maps.
                aliases = {"diff": ("diff", "Diffuse"), "ao": ("ao", "AO"),
                           "rough": ("rough", "Rough"), "nor_gl": ("nor_gl",)}
                source_key = next((k for k in aliases[kind] if k in files), None)
                if source_key is None:
                    raise ValueError("Required map missing: " + asset_id + "/" + kind)
                item = files[source_key]["2k"]["jpg"]
                size, md5, url = int(item["size"]), item["md5"], item["url"]
                if not 0 < size <= MAX_FILE or not re.fullmatch("[0-9a-f]{32}", md5):
                    raise ValueError("Unexpected source file metadata")
                data = get(url, size, "dl.polyhaven.org")
                if len(data) != size or hashlib.md5(data).hexdigest() != md5:
                    raise ValueError("Provider byte checksum mismatch: " + filename)
                pixels = jpeg_dimensions(data)
                if max(pixels) != 2048 or min(pixels) < 256:
                    raise ValueError("Unexpected texture resolution")
                (folder / filename).write_bytes(data)
                record["maps"][filename] = {"url": url, "size": size, "md5": md5,
                                           "sha256": sha(data), "pixels": pixels}
                print("Acquired", asset_id, filename, pixels)
            receipt["assets"].append(record)
        (stage / "receipt.json").write_text(json.dumps(receipt, indent=2)+"\n", encoding="utf-8")
        verify(stage, asset_ids)
        # Copy into newly created destination directories so Windows inherits
        # the workspace ACL, not TemporaryDirectory's private 0700 ACL.
        shutil.copytree(stage, dest, copy_function=shutil.copyfile)
    return verify(dest, asset_ids)

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, default=ROOT / "material-review" / "candidates")
    parser.add_argument("--verify", action="store_true")
    parser.add_argument("--pack", choices=PACKS, default="surfaces")
    args = parser.parse_args()
    if args.verify:
        verify(args.output, PACKS[args.pack])
    else:
        acquire(args.output, PACKS[args.pack])

if __name__ == "__main__":
    main()
