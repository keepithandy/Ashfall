"""Build a private Windows debug snapshot without touching the working index.

Run python tools/build_local_snapshot.py with GODOT_EXE set. The standard
release path still requires a clean checkout. Nothing is pushed or tagged.
"""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def git(folder, *args):
    return subprocess.check_output(["git", "-C", str(folder), *args])


def snapshot(dst):
    # Copy working files, including tracked edits. Never take ignored files
    # such as the editor cache, optional audio pack or previous exports.
    helper = Path(__file__).resolve().relative_to(ROOT).as_posix().encode()
    unknown = set(git(ROOT, "ls-files", "-z", "--others", "--exclude-standard").split(b"\0"))
    unknown -= {b"", helper}
    if unknown:
        raise SystemExit(f"Review untracked files before packaging: {sorted(unknown)!r}")
    files = set(git(ROOT, "ls-files", "-z", "--cached").split(b"\0"))
    files.add(helper)
    for raw in sorted(files - {b""}):
        name = raw.decode("utf-8")
        src = ROOT / name
        if not src.is_file() or src.is_symlink() or not src.resolve().is_relative_to(ROOT):
            raise SystemExit(f"Missing or linked input: {name}")
        target = dst / name
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(src, target)

    base = git(ROOT, "rev-parse", "HEAD").decode().strip()
    git(dst, "init", "--quiet")
    git(dst, "config", "core.autocrlf", "false")
    git(dst, "add", "--force", "--all")
    git(dst, "-c", "user.name=Ashfall local build", "-c", "user.email=build@localhost",
        "commit", "--quiet", "--no-gpg-sign", "-m", f"Local working snapshot of {base}")
    return git(dst, "rev-parse", "HEAD").decode().strip()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    if not os.environ.get("GODOT_EXE"):
        parser.error("Set GODOT_EXE to the Godot 4.7.2 executable")
    output = (args.output or Path(os.environ["LOCALAPPDATA"]) / "Ashfall" / "LocalSnapshots").resolve()
    if output.is_relative_to(ROOT):
        parser.error("Choose a build directory outside the project")
    # Inherited Git overrides must never redirect writes into the source checkout.
    for key in list(os.environ):
        if key.startswith("GIT_"):
            del os.environ[key]
    with tempfile.TemporaryDirectory(prefix="ashfall-") as folder:
        dst = Path(folder)
        revision = snapshot(dst)
        subprocess.run(["pwsh", "-NoProfile", "-File", str(dst / "tools/Build-Ashfall.ps1"),
                        "-OutputRoot", str(output)], check=True)
        candidate = output / f"{revision[:12]}-debug"
        subprocess.run([sys.executable, str(dst / "tools/verify_windows_candidate.py"),
                        str(candidate), "--revision", revision], check=True)
        print(f"Verified local debug snapshot {candidate}")


if __name__ == "__main__":
    main()
