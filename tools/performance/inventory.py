"""Read-only tracked source inventory. Counts declarations, not rendered draws."""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parents[2]
NODE = re.compile(r'^\[node\s+([^\n]*)\]', re.M)
TYPE = re.compile(r'\btype="([^"]+)"')
PARENT = re.compile(r'\bparent="([^"]+)"')
CALLBACK = re.compile(r'^\s*func\s+(_(?:physics_)?process)\s*\(', re.M)
RISK = re.compile(r'\b(?:load|instantiate|find_children|get_children|get_nodes_in_group|intersect_ray|intersect_shape|create_trimesh_shape|create_convex_shape|set_instance_transform|duplicate)\s*\(')
RESOURCE = re.compile(r'^\[ext_resource .*?path="([^"]+)"', re.M)

def git(root, *args):
    return subprocess.check_output(["git", "-C", str(root), *args])

def scene_counts(source):
    counts = Counter()
    groups = defaultdict(Counter)
    for match in NODE.finditer(source):
        head = match.group(1)
        kind_match = TYPE.search(head)
        kind = kind_match.group(1) if kind_match else "PackedSceneInstance"
        parent = PARENT.search(head)
        group = parent.group(1).split("/")[0] if parent else "(root)"
        counts[kind] += 1
        groups[group][kind] += 1
    return {"nodes": dict(counts), "groups": {k:dict(v) for k,v in sorted(groups.items())},
            "external_resources": sorted(set(RESOURCE.findall(source))),
            "subresources": len(re.findall(r'^\[sub_resource ', source, re.M))}

def callback_locations(source):
    # GDScript top-level functions are unindented. Heuristics are leads,
    # not proof that calls execute on every frame or are expensive.
    lines = source.splitlines()
    result = []
    for i,line in enumerate(lines):
        found = CALLBACK.match(line)
        if not found or line.startswith((" ", "\t")):
            continue
        end = next((j for j in range(i+1,len(lines))
                    if lines[j] and not lines[j][0].isspace() and not lines[j].startswith("#")),len(lines))
        leads = [{"line":j+1,"source":lines[j].strip()} for j in range(i+1,end) if RISK.search(lines[j])]
        result.append({"callback":found.group(1),"line":i+1,"direct_calls_to_review":leads})
    return result

def source_counts(root, paths):
    scenes, scripts = {}, {}
    script_count = 0
    for rel in paths:
        path = root / rel
        if path.suffix == ".tscn":
            scenes[rel] = scene_counts(path.read_text(encoding="utf-8"))
        elif rel.startswith(("scripts/", "dev/")) and path.suffix == ".gd":
            script_count += 1
            callbacks = callback_locations(path.read_text(encoding="utf-8"))
            if callbacks:
                scripts[rel] = callbacks
    return {"scene_count":len(scenes),"script_count":script_count,
            "scenes":scenes,"frame_callbacks":scripts}

def inventory(root):
    paths = sorted(git(root,"ls-files","-z").decode().rstrip("\0").split("\0"))
    project, development, assets = [], [], []
    for rel in paths:
        path = root / rel
        if not path.is_file():
            raise ValueError("Tracked file missing: " + rel)
        if path.suffix in (".tscn", ".gd"):
            group = development if rel.startswith("dev/") else project
            group.append(rel)
        if rel.startswith("assets/"):
            assets.append({"path":rel,"bytes":path.stat().st_size})
    return {"schema":1,"revision":git(root,"rev-parse","HEAD").decode().strip(),
            "working_tree_changes":git(root,"status","--porcelain","--untracked-files=all").decode().splitlines(),
            **source_counts(root, project),
            "development":source_counts(root, development),
            "asset_source_bytes":sum(a["bytes"] for a in assets),
            "largest_assets":sorted(assets,key=lambda a:(-a["bytes"],a["path"]))[:40],
            "limitations":"Project totals cover scenes outside dev/ and GDScript under scripts/. The development section covers dev/ separately. Runtime instances, visibility, triangle counts, imported VRAM and CPU/GPU time require engine measurements."}

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root",type=Path,default=ROOT)
    parser.add_argument("--output",type=Path,required=True)
    args = parser.parse_args()
    report = inventory(args.root.resolve())
    args.output.parent.mkdir(parents=True,exist_ok=True)
    args.output.write_text(json.dumps(report,indent=2,sort_keys=True)+"\n",encoding="utf-8")
    for name, section in (("project", report), ("dev/", report["development"])):
        print("PERF_SOURCE_INVENTORY:", name, section["scene_count"], "scenes,",
              section["script_count"], "scripts,", len(section["frame_callbacks"]), "scripts with frame callbacks")
if __name__ == "__main__":
    main()
