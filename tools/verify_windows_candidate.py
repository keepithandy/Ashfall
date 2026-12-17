#!/usr/bin/env python3
"""Check an A05 Windows package without extracting or launching it."""

import argparse
import hashlib
import json
from pathlib import Path
import re
import stat
import sys
from zipfile import BadZipFile, ZipFile


MANIFEST = "build-manifest.json"
MAX_MANIFEST = 64 * 1024
REQUIRED = {"Ashfall.exe", "Ashfall.pck"}
ALLOWED = REQUIRED | {"FIELD-FOLEY-CREDITS.txt"}


def unique_fields(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError(f"Duplicate JSON key: {key}")
        result[key] = value
    return result


def verify_entries(names, open_entry, entry_size, expected_revision):
    if not re.fullmatch(r"[0-9a-fA-F]{40}", expected_revision):
        raise ValueError("Expected revision must be the full 40-character Git SHA")
    if len(names) != len(set(names)):
        raise ValueError("Package has duplicate member names")
    if MANIFEST not in names:
        raise ValueError(f"Package root does not contain {MANIFEST}")
    if entry_size(MANIFEST) > MAX_MANIFEST:
        raise ValueError("Manifest exceeds 64 KiB")
    with open_entry(MANIFEST) as file:
        data = file.read(MAX_MANIFEST + 1)
    if len(data) > MAX_MANIFEST:
        raise ValueError("Manifest exceeds 64 KiB")
    manifest = json.loads(data, object_pairs_hook=unique_fields)
    if not isinstance(manifest, dict):
        raise ValueError("Manifest must be a JSON object")
    for key, expected in {
        "project": "Ashfall",
        "mode": "debug",
        "platform": "Windows x86_64",
        "releaseApproved": False,
        "windowsLaunchVerified": False,
        "audioPackIncluded": False,
    }.items():
        if manifest.get(key) != expected or type(manifest.get(key)) is not type(expected):
            raise ValueError(f"Wrong or missing manifest field: {key}")
    if manifest.get("revision") != expected_revision.lower():
        raise ValueError(f"Revision mismatch: expected {expected_revision}, got {manifest.get('revision')}")
    engine = manifest.get("engine")
    if not isinstance(engine, str) or not re.fullmatch(r"4\.7\.2\.stable\.official(?:\.[0-9A-Za-z]+)*", engine):
        raise ValueError("Manifest engine is not pinned Godot 4.7.2 stable official")
    records = manifest.get("files")
    if not isinstance(records, list):
        raise ValueError("Manifest files must be a list")
    verified = {}
    for record in records:
        if not isinstance(record, dict):
            raise ValueError("Invalid manifest file record")
        name, size, digest = (record.get(key) for key in ("name", "bytes", "sha256"))
        if not isinstance(name, str) or name not in ALLOWED or name in verified:
            raise ValueError(f"Unexpected or duplicate manifest member: {name!r}")
        if type(size) is not int or size <= 0:
            raise ValueError(f"Invalid size for {name}")
        if not isinstance(digest, str) or not re.fullmatch(r"[0-9a-f]{64}", digest):
            raise ValueError(f"Invalid SHA-256 for {name}")
        if name not in names or entry_size(name) != size:
            raise ValueError(f"Missing or incorrect size: {name}")
        verified[name] = {"name": name, "bytes": size, "sha256": digest}
    if not REQUIRED <= verified.keys():
        raise ValueError("Manifest must include both Ashfall.exe and Ashfall.pck")
    if set(names) != set(verified) | {MANIFEST}:
        raise ValueError("Package contains unlisted or unexpected entries")
    for name, record in verified.items():
        actual = hashlib.sha256()
        total = 0
        with open_entry(name) as file:
            for chunk in iter(lambda: file.read(1024 * 1024), b""):
                total += len(chunk)
                if total > record["bytes"]:
                    raise ValueError(f"Size changed while reading {name}")
                actual.update(chunk)
        if total != record["bytes"] or actual.hexdigest() != record["sha256"]:
            raise ValueError(f"Content does not match manifest: {name}")
    return {
        "packageIntegrity": "verified",
        "revision": manifest["revision"],
        "engine": engine,
        "platform": manifest["platform"],
        "files": list(verified.values()),
        "windowsLaunchVerified": False,
        "humanAcceptance": "not assessed",
    }


def verify(path, revision):
    if path.is_dir():
        entries = {entry.name: entry for entry in path.iterdir()}
        if any(entry.is_symlink() or not entry.is_file() for entry in entries.values()):
            raise ValueError("Extracted package must contain only regular files at its root")
        return verify_entries(
            list(entries), lambda name: entries[name].open("rb"),
            lambda name: entries[name].stat().st_size, revision,
        )
    with ZipFile(path) as archive:
        for info in archive.infolist():
            kind = stat.S_IFMT(info.external_attr >> 16) if info.create_system == 3 else 0
            if info.is_dir() or kind not in (0, stat.S_IFREG):
                raise ValueError(f"ZIP member is not a regular file: {info.filename}")
        return verify_entries(
            archive.namelist(), archive.open,
            lambda name: archive.getinfo(name).file_size, revision,
        )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("package", type=Path, help="GitHub Actions ZIP or its freshly extracted folder")
    parser.add_argument("--revision", required=True, help="Full SHA from the selected GitHub Actions run")
    args = parser.parse_args()
    try:
        report = verify(args.package, args.revision)
    except (OSError, ValueError, RuntimeError, BadZipFile, NotImplementedError) as error:
        print(f"Package verification failed: {error}", file=sys.stderr)
        return 1
    print(json.dumps(report, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
