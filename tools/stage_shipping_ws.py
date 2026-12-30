#!/usr/bin/env python3
"""Stage the transitive shipping dependency closure for a custom Myaku project.

Also provides `--check-nested-filter <engine_root> <pkg_rel>...` so
`tools/shipping_audit --baseline-report` exercises the real copy filter instead
of grepping shell script text.
"""
from __future__ import annotations

import json
import pathlib
import re
import shutil
import sys
import tempfile

FORBIDDEN_ENGINE_PKGS = {
    "pkg/audio_cook",
    "pkg/author",
    "pkg/codemode",
    "pkg/draw_diag",
    "pkg/inspector",
    "pkg/lab",
    "pkg/myaku_mcp",
    "pkg/observe",
    "pkg/plugin",
    "pkg/project_build",
    "pkg/studio",
}

FORBIDDEN_BLOOD_DEPS = {
    "http",
    "tls",
    "tls.io",
    "lua",
    "mcp",
    "mcp.stdio",
    "jsonrpc",
    "html",
    "schedule",
}


def make_copy_ignore(target_root: pathlib.Path):
    target_resolved = target_root.resolve()

    def skip_nested_and_dev(dirpath, names):
        cur = pathlib.Path(dirpath).resolve()
        ignored = []
        for n in names:
            if n.endswith("_tests.blood") or n.endswith(".o") or n.endswith(".a"):
                ignored.append(n)
                continue
            child = cur / n
            if child.is_dir():
                if n == "dev":
                    ignored.append(n)
                    continue
                if child != target_resolved and (child / "package.blood").is_file():
                    ignored.append(n)
        return ignored

    return skip_nested_and_dev


def strip_test_deps(text: str) -> str:
    """Remove top-level `test_deps: [ ... ]` blocks from a staged package.blood.

    Staging already omits all `*_tests.blood` files; removing `test_deps` keeps
    lab-only test dependencies (such as `platform -[test]-> draw_diag`) out of
    the staged shipping workspace without altering production `deps`, `caps`, or `ffi`.
    """
    out = []
    i = 0
    n = len(text)
    while i < n:
        m = re.search(r'\btest_deps\s*:\s*\[', text[i:])
        if not m:
            out.append(text[i:])
            break
        start = i + m.start()
        # Preserve leading indentation cleanup by dropping the line prefix if whitespace-only.
        line_start = text.rfind("\n", i, start)
        if line_start != -1 and text[line_start + 1 : start].strip() == "":
            out.append(text[i : line_start + 1])
        else:
            out.append(text[i:start])
        j = i + m.end()
        depth = 1
        in_str = False
        while j < n and depth > 0:
            ch = text[j]
            if in_str:
                if ch == "\\" and j + 1 < n:
                    j += 2
                    continue
                if ch == '"':
                    in_str = False
            else:
                if ch == '"':
                    in_str = True
                elif ch == "/" and j + 1 < n and text[j + 1] == "/":
                    nl = text.find("\n", j)
                    j = n if nl == -1 else nl + 1
                    continue
                elif ch == "[":
                    depth += 1
                elif ch == "]":
                    depth -= 1
            j += 1
        while j < n and text[j] in " \t,":
            j += 1
        if j < n and text[j] == "\n":
            j += 1
        i = j
    return "".join(out)


def copy_package_tree(target: pathlib.Path, dst: pathlib.Path) -> None:
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copytree(target, dst, dirs_exist_ok=True, ignore=make_copy_ignore(target))
    manifest = dst / "package.blood"
    if manifest.is_file():
        manifest.write_text(strip_test_deps(manifest.read_text()))


def check_nested_filter(root: pathlib.Path, pkg_rels: list[str]) -> int:
    """Exercise `copy_package_tree` in a temp directory and list any staged nested package.blood paths."""
    leaked = []
    with tempfile.TemporaryDirectory(prefix="myaku-stage-filter.") as tmp:
        ws = pathlib.Path(tmp)
        for rel in pkg_rels:
            src = (root / rel).resolve()
            if not src.is_dir():
                continue
            dst = ws / rel
            copy_package_tree(src, dst)
            for p in dst.rglob("package.blood"):
                rel_p = p.relative_to(ws).as_posix()
                if rel_p != f"{rel}/package.blood":
                    leaked.append(p.parent.relative_to(ws).as_posix())
            for d in dst.rglob("dev"):
                if d.is_dir():
                    leaked.append(d.relative_to(ws).as_posix())
    for item in sorted(set(leaked)):
        print(item)
    return 0


def stage_workspace(
    root: pathlib.Path,
    ws: pathlib.Path,
    proj_pkg_file: pathlib.Path,
    proj_pkg: str,
    proj_origin_dir: pathlib.Path | None = None,
) -> None:
    ws_root = root.resolve()
    proj_dir = (proj_origin_dir if proj_origin_dir is not None else proj_pkg_file.parent).resolve()
    pkg_src = proj_pkg_file.read_text()

    def rewrite_project_path(match: re.Match) -> str:
        raw = match.group(1)
        if raw.startswith("engine/pkg/"):
            return f'.Path {{ path: "../pkg/{raw[len("engine/pkg/"):]}" }}'
        if raw.startswith("pkg/") and ".." not in pathlib.PurePosixPath(raw).parts:
            if (ws_root / raw).is_dir():
                return f'.Path {{ path: "../{raw}" }}'
        cand = (proj_dir / raw).resolve()
        try:
            rel_to_root = cand.relative_to(ws_root).as_posix()
        except ValueError:
            return match.group(0)
        if rel_to_root.startswith("pkg/"):
            return f'.Path {{ path: "../{rel_to_root}" }}'
        return match.group(0)

    pkg_src = re.sub(r'\.Path\s*\{\s*path:\s*"([^"]+)"\s*\}', rewrite_project_path, pkg_src)
    pkg_src = strip_test_deps(pkg_src)
    pkg_src = re.sub(r'^\s*entry:\s*"[^"]*"\s*\n?', "", pkg_src, flags=re.MULTILINE)
    (ws / "project_pkg" / "package.blood").write_text(pkg_src)

    # Grant only the caps the project package actually needs (or [.Fs, .Stdio] when omitted/implicit).
    caps_match = re.search(r'^\s*caps:\s*\[([^\]]*)\]', pkg_src, flags=re.MULTILINE)
    if caps_match is not None:
        inner = caps_match.group(1).strip()
        grant_str = f", caps: [{inner}]" if inner else ", caps: []"
    else:
        grant_str = ", caps: [.Fs, .Stdio]"

    host_pkg_src = strip_test_deps((root / "apps/player/package.blood").read_text())
    host_pkg_src = host_pkg_src.replace("../../pkg/", "../pkg/")
    host_pkg_src = host_pkg_src.replace(
        "    deps: [\n",
        f'    deps: [\n        Dep {{ name: "{proj_pkg}", source: .Path {{ path: "../project_pkg" }}{grant_str} }}\n',
        1,
    )
    (ws / "host_pkg" / "package.blood").write_text(host_pkg_src)

    visited = set()
    blood_deps = set()
    queue = [
        (ws / "host_pkg" / "package.blood", root / "apps/player"),
        (ws / "project_pkg" / "package.blood", proj_dir),
    ]
    shipping_members = []
    while queue:
        mpath, orig_dir = queue.pop(0)
        text = strip_test_deps(mpath.read_text())
        for bname in re.findall(r'Dep\s*\{\s*name:\s*"([^"]+)",\s*source:\s*\.Blood', text):
            blood_deps.add(bname)
        for rel in re.findall(r'\.Path\s*\{\s*path:\s*"([^"]+)"\s*\}', text):
            if rel == "../project_pkg":
                continue
            if rel.startswith("../pkg/"):
                target = (root / rel[3:]).resolve()
            else:
                target = (orig_dir / rel).resolve()
            try:
                rel_to_root = target.relative_to(ws_root).as_posix()
            except ValueError:
                raise SystemExit(f"unsupported external path dep: {rel}")
            if rel_to_root in visited:
                continue
            if rel_to_root in FORBIDDEN_ENGINE_PKGS or not rel_to_root.startswith("pkg/"):
                raise SystemExit(
                    f"forbidden or unexpected dependency in shipping closure: {rel_to_root}"
                )
            visited.add(rel_to_root)
            shipping_members.append(rel_to_root)
            copy_package_tree(target, ws / rel_to_root)
            queue.append((target / "package.blood", target))

    lock_text = (root / "package.lock").read_text()
    blocks = {}
    for m in re.finditer(r"    LockedDep\s*\{.*?\n    \}", lock_text, flags=re.DOTALL):
        blk = m.group(0)
        nm = re.search(r'name:\s*"([^"]+)"', blk)
        if not nm:
            continue
        deps_m = re.search(r"deps:\s*\[([^\]]*)\]", blk)
        sub = re.findall(r'"([^"]+)"', deps_m.group(1)) if deps_m else []
        blocks[nm.group(1)] = (blk, sub)

    needed_blood = set()
    bq = list(blood_deps)
    while bq:
        name = bq.pop(0)
        if name in needed_blood:
            continue
        needed_blood.add(name)
        if name in blocks:
            for sub in blocks[name][1]:
                if sub not in needed_blood:
                    bq.append(sub)

    bad_blood = needed_blood & FORBIDDEN_BLOOD_DEPS
    if bad_blood:
        raise SystemExit(
            f"forbidden .Blood dependency in shipping closure: {sorted(bad_blood)}"
        )

    filtered_blocks = [blocks[n][0] for n in sorted(needed_blood) if n in blocks]
    (ws / "package.lock").write_text(
        "Lock {\n  deps: [\n" + "\n".join(filtered_blocks) + "\n  ]\n}\n"
    )

    shipping_members.sort()
    all_members = ["project_pkg", "host_pkg"] + shipping_members
    (ws / "workspace.blood").write_text(
        f'Workspace {{ toolchain: "0.0.26", members: {json.dumps(all_members)} }}\n'
    )


def main() -> int:
    if len(sys.argv) >= 3 and sys.argv[1] == "--check-nested-filter":
        return check_nested_filter(pathlib.Path(sys.argv[2]), sys.argv[3:])
    if len(sys.argv) not in (5, 6):
        raise SystemExit(
            "usage: stage_shipping_ws.py <root> <ws> <proj_pkg_file> <proj_pkg> [proj_origin_dir] | --check-nested-filter <root> <pkg_rel>..."
        )
    stage_workspace(
        pathlib.Path(sys.argv[1]),
        pathlib.Path(sys.argv[2]),
        pathlib.Path(sys.argv[3]),
        sys.argv[4],
        pathlib.Path(sys.argv[5]) if len(sys.argv) == 6 else None,
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
