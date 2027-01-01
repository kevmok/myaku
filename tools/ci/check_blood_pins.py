#!/usr/bin/env python3
"""Check the active compiler pins and generated Blood lockfiles without network access."""
import argparse
import json
import re
import sys
from pathlib import Path

OFFICIAL = "https://github.com/anomalyco/blood.git"
LOCKS = [
    "package.lock",
    "starters/playable.lock",
    "tests/creator/arcade_aim2d/package.lock",
    "tests/creator/pingpong3d/package.lock",
]

# Match the emitting statement, so version examples and historical fixtures do not count.
DEFAULTS = [
    ("apps/lab/export_web.blood", r'priv const WEB_TOOLCHAIN: str = "@pin"'),
    ("apps/lab/play.blood", r'"@pin"'),
    ("pkg/author/scaffold.blood", r'"Workspace \{ toolchain: \\"@pin\\"'),
    ("pkg/myaku_mcp/project_worker.blood", r'let tc = workspace_toolchain_value\(raw\) \?\? "@pin"'),
    ("pkg/myaku_mcp/project_worker.blood", r'let toolchain = if ancestor .* else \{ "@pin"'),
    ("pkg/plugin/local.blood", r'pub const LOCAL_TOOLCHAIN: str = "blood-@pin"'),
    ("tools/stage_shipping_ws.py", r'f\'Workspace \{\{ toolchain: "@pin"'),
    ("tools/creator_proof/main.blood", r'let ws_text = "Workspace .*toolchain: \\"@pin\\"'),
    ("tools/replay_matrix/external.blood", r'toolchain: "@pin"'),
]


def read_pins(path, pattern):
    return re.findall(r"^[ \t]*" + pattern.replace("@pin", r"(\d+\.\d+\.\d+)"),
                      path.read_text(encoding="utf-8"), re.MULTILINE)


def official_entries(path, version):
    # Blood writes flat LockedDep records with quoted fields and optional deps.
    text = path.read_text(encoding="utf-8")
    records = re.findall(r"LockedDep\s*\{([^{}]*)\}", text)
    if len(records) != text.count("LockedDep"):
        sys.exit(f"{path}: unexpected lock format")
    entries = {}
    transitive = set()
    for record in records:
        fields = dict(re.findall(r'(\w+):\s*"([^"]*)"', record))
        deps = re.search(r"deps:\s*(\[[^\]]*\])", record)
        if deps:
            transitive.update(json.loads(deps[1]))
        if fields.get("url") != OFFICIAL:
            continue
        name = fields["name"]
        if name in entries:
            sys.exit(f"{path}: duplicate dependency {name}")
        entries[name] = fields
    if not entries:
        sys.exit(f"{path}: no official Blood dependencies found")
    for name, fields in entries.items():
        if "ref" in fields or name not in transitive:
            if fields.get("ref") != f"refs/tags/v{version}":
                sys.exit(f"{path}: {name} must reference v{version}")
        # A direct root dependency can be transitive in a starter.
        fields.pop("ref", None)
        if not re.fullmatch(r"[0-9a-f]{40}", fields.get("commit", "")):
            sys.exit(f"{path}: invalid commit for {name}")
        if not re.fullmatch(r"blake3:[0-9a-f]{64}", fields.get("hash", "")):
            sys.exit(f"{path}: invalid hash for {name}")
    return entries


def main(root):
    pins = read_pins(root / "workspace.blood", r'toolchain:\s*"@pin"')
    if len(pins) != 1:
        sys.exit("workspace.blood: expected one toolchain version")
    version = pins[0]
    for workflow in ("ci", "nightly", "promote", "release"):
        path = root / ".github/workflows" / f"{workflow}.yml"
        if read_pins(path, r"""BLOOD_VERSION:\s*["']?@pin["']?\s*(?:#.*)?$""") != pins:
            sys.exit(f"{path}: expected BLOOD_VERSION {version}")
    for name, pattern in DEFAULTS:
        if read_pins(root / name, pattern) != pins:
            sys.exit(f"{name}: expected one Blood {version} pin matching {pattern}")

    packages = official_entries(root / LOCKS[0], version)
    commits = {dep["commit"] for dep in packages.values()}
    if len(commits) != 1:
        sys.exit("package.lock: official packages must share one commit")
    for lock in LOCKS[1:]:
        for name, dep in official_entries(root / lock, version).items():
            if dep != packages.get(name):
                sys.exit(f"{lock}: {name} differs from package.lock")
    print(f"[ok] Blood {version}, {len(packages)} official packages at {commits.pop()}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[2])
    main(parser.parse_args().root)
