#!/usr/bin/env python3
"""Capture movement-related settings from the current working tree, without running Godot."""
import hashlib
import json
import pathlib
import re
import subprocess

ROOT = pathlib.Path(__file__).resolve().parent.parent
PLAYER = ROOT / 'scripts/levels/exploration_player.gd'
PATTERN = re.compile(r'(?i)(speed|accel|decel|stamina|crouch|sprint|bob|landing|camera|weight)')


def main():
    source = PLAYER.read_bytes()
    lines = source.decode('utf-8').splitlines()
    try:
        revision = subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=ROOT, text=True).strip()
        dirty = bool(subprocess.check_output(['git', 'status', '--porcelain'], cwd=ROOT, text=True).strip())
    except (OSError, subprocess.CalledProcessError):
        revision, dirty = None, None
    matches = [dict(line=i, text=line.strip()) for i, line in enumerate(lines, 1)
               if PATTERN.search(line) and (line.lstrip().startswith(('@export', 'const ', 'var ')))]
    print(json.dumps({'revision': revision, 'working_tree_dirty': dirty,
                      'player_sha256': hashlib.sha256(source).hexdigest(),
                      'source': str(PLAYER.relative_to(ROOT)),
                      'settings_candidates': matches,
                      'note': 'Static source inventory only; values may be overridden by scenes or runtime logic.'}, indent=2))


if __name__ == '__main__':
    main()
