"""Install the exact optional Crossroads audio review pack; no dependencies."""
import hashlib
import json
from pathlib import Path
from urllib.request import urlopen

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / "assets/audio/recordings"
MANIFEST = ROOT / "assets/audio/sources.json"

def matches(data, asset):
    header = f"blob {len(data)}\0".encode()
    return (len(data) == asset["size"] and data[:4] == b"OggS"
            and hashlib.sha1(header + data).hexdigest() == asset["git_blob"])

def main():
    assets = json.loads(MANIFEST.read_text(encoding="utf-8"))["assets"]
    DEST.mkdir(parents=True, exist_ok=True)
    for asset in assets:
        dest = DEST / asset["file"]
        if dest.exists() and matches(dest.read_bytes(), asset):
            print(f"Verified {dest.name}")
            continue
        url = ("https://raw.githubusercontent.com/" + asset["repository"]
               + "/" + asset["commit"] + "/" + asset["path"])
        with urlopen(url, timeout=30) as response:
            data = response.read(asset["size"] + 1)
        if not matches(data, asset):
            raise ValueError(f"Size, format or Git blob mismatch: {dest.name}")
        temp = dest.with_suffix(".tmp")
        temp.write_bytes(data)
        temp.replace(dest)
        print(f"Installed {dest.name}")
    print(f"Verified {len(assets)} audio files")

if __name__ == "__main__":
    main()
