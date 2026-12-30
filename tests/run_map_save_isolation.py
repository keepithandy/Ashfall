"""Run a four-process Ashfall save regression in a disposable, already-imported copy.

Windows or Linux, Python 3.10+. From an imported project, run
python tests/run_map_save_isolation.py --godot PATH_TO_GODOT_4_7_2
GODOT_EXE may supply the executable. No player data is copied.
"""
import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import uuid


ROOT = Path(__file__).resolve().parents[1]
SCRIPT = "tests/smoke_map_save_isolation.gd"
STAGES = ("seed", "switch", "recover", "verify")


def prepare(folder: Path) -> tuple[Path, Path, dict[str, str]]:
    config = (ROOT / "project.godot").read_text(encoding="utf-8")
    if not (ROOT / ".godot/imported").is_dir() or 'config/name="Ashfall"' not in config:
        raise ValueError("Start from an imported Ashfall project.")
    name = "Northline_QA_" + uuid.uuid4().hex
    project = folder / "project"
    project.mkdir()
    (project / "project.godot").write_text(
        config.replace('config/name="Ashfall"', f'config/name="{name}"'), encoding="utf-8"
    )
    # Keep the runner independent of a live editor, including its cached imports.
    for subdir in ("scripts", "scenes", "assets", "dev", ".godot/imported"):
        shutil.copytree(ROOT / subdir, project / subdir)
    for cache in ("global_script_class_cache.cfg", "scene_groups_cache.cfg", "uid_cache.bin"):
        source = ROOT / ".godot" / cache
        if source.exists():
            shutil.copyfile(source, project / ".godot" / cache)
    (project / "tests").mkdir()
    shutil.copyfile(ROOT / SCRIPT, project / SCRIPT)
    data = folder / "data"
    data.mkdir()
    user = data / ("Godot" if os.name == "nt" else "godot") / "app_userdata" / name
    user.mkdir(parents=True)
    env = dict(os.environ, APPDATA=str(data), XDG_DATA_HOME=str(data),
               ASHFALL_EPHEMERAL_PROFILE="1", ASHFALL_HEADLESS_ACCEPTANCE="1",
               ASHFALL_PLAYTEST_PROFILE="", ASHFALL_QA_NAME=name)
    return project, user, env


def run(godot: str, folder: Path) -> None:
    project, user, env = prepare(folder)
    original, recovered = {}, {}
    for stage in STAGES:
        log = folder / f"{stage}.log"
        cmd = [godot, "--headless", "--log-file", str(log), "--path", str(project),
               "--script", f"res://{SCRIPT}"]
        result = subprocess.run(cmd, cwd=project, env=dict(env, ASHFALL_QA_STAGE=stage),
                                timeout=180, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                text=True, encoding="utf-8", errors="replace")
        output = log.read_text(encoding="utf-8", errors="replace") if log.exists() else ""
        print(result.stdout or output, end="", flush=True)
        if (result.returncode or f"MAP_SAVE {stage} PASS" not in output
                or re.search(r"(?m)^(?:SCRIPT )?ERROR:", result.stdout + "\n" + output)):
            raise RuntimeError(f"Stage {stage} failed or had no clean completion marker.")
        # Always check bytes externally, independent of the engine's in-memory state.
        files = {p.name: p.read_bytes() for p in user.iterdir() if p.is_file()}
        if stage == "seed":
            if len(files) != 6 or not all(files.values()):
                raise RuntimeError("Expected two selection files and four nonempty save slots.")
            original = files
        else:
            if files.keys() != original.keys() or any(
                    files[k] != v for k, v in original.items() if not k.startswith("ashfall_playtest_game_")):
                raise RuntimeError(f"{stage} changed the other map, a pointer, or the file set.")
        if stage == "recover":
            recovered = files
        if stage == "verify" and files != recovered:
            raise RuntimeError("Another restart changed already-settled fixture files.")
    print("MAP_SAVE_ISOLATION PASS | 4 processes | 2 maps | 1 interrupted expedition")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=os.environ.get("GODOT_EXE", "godot"))
    args = parser.parse_args()
    exe = shutil.which(args.godot)
    if not exe:
        parser.error("Supply Godot 4.7.2 with --godot or GODOT_EXE.")
    if os.name != "nt" and not sys.platform.startswith("linux"):
        parser.error("The isolated user directory guard supports Windows and Linux.")
    try:
        # Windows package TEMP can exceed MAX_PATH for long imported texture
        # names. The project's cache is outside the copied import subtree.
        temp_root = ROOT / ".godot" if os.name == "nt" and (ROOT / ".godot").is_dir() else None
        with tempfile.TemporaryDirectory(prefix="ashfall-map-qa-", dir=temp_root) as temp:
            run(str(Path(exe).resolve()), Path(temp).resolve())
    except (OSError, RuntimeError, ValueError, subprocess.TimeoutExpired) as error:
        print(f"MAP_SAVE_ISOLATION FAIL | {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
