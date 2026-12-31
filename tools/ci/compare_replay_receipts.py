#!/usr/bin/env python3
"""Fail-closed comparator equivalent to `tools/replay_matrix --compare`.

Replicates every schema check, chronological per-tick hash/occurrence diff,
D3 checkpoint suffix verification, and FNV-1a 64-bit digest validation from
tools/replay_matrix/{compare,receipt}.blood without needing Blood or pkg fetch.

Exit codes:
  0 = receipts match and satisfy all pinned contracts
  1 = mismatch or contract violation (prints JSON Difference to stdout)
  2 = usage or invalid receipt error (prints detail to stderr)
"""

from __future__ import annotations

import json
import sys
from typing import Any

NAMES = (
    "phys2_stack_and_joints",
    "phys3_stack_and_joints",
    "combat2d_f64",
    "combat3d_f64",
    "external_creator_fixtures",
)
SEED = 8731
FNV1A_OFFSET_BASIS = 14695981039346656037
FNV1A_PRIME = 1099511628211
U64_MASK = (1 << 64) - 1

MATRIX_FIELDS = ("schema_version", "creator_mode", "fixtures", "matrix_digest")
FIXTURE_FIELDS = (
    "fixture",
    "fp_env_ok",
    "target_os",
    "target_arch",
    "seed",
    "tick_rate_hz",
    "total_ticks",
    "checkpoint_tick",
    "repeat_matched",
    "per_tick_hashes",
    "ordered_events",
    "event_count",
    "ordered_events_digest",
    "checkpoint_digest",
    "restored_suffix_hashes",
    "final_state_hash",
    "fixture_digest",
)
OCCURRENCE_FIELDS = ("tick", "seq", "kind", "subject", "value")


class Difference(Exception):
    def __init__(self, fixture: str, tick: int, field: str, a_value: str, b_value: str) -> None:
        super().__init__(f"{fixture}@{tick} {field}: {a_value!r} != {b_value!r}")
        self.payload = {
            "fixture": fixture,
            "first_diff_tick": tick,
            "field": field,
            "a_value": a_value,
            "b_value": b_value,
        }


def duration(i: int) -> int:
    return 300 if i < 2 else 240


def checkpoint_at(i: int) -> int:
    return 120 if i < 2 else 96


def fnv1a_str(text: str) -> str:
    acc = FNV1A_OFFSET_BASIS
    for b in text.encode("utf-8"):
        acc = ((acc ^ b) * FNV1A_PRIME) & U64_MASK
    return str(acc)


def compact_json(obj: Any) -> str:
    return json.dumps(obj, separators=(",", ":"), ensure_ascii=False)


def encode_occurrence(ev: dict[str, Any]) -> str:
    ordered = {k: ev[k] for k in OCCURRENCE_FIELDS}
    return compact_json(ordered)


def encode_events(events: list[dict[str, Any]]) -> str:
    return compact_json([{k: ev[k] for k in OCCURRENCE_FIELDS} for ev in events])


def compute_fixture_digest(f: dict[str, Any]) -> str:
    ordered = {k: f[k] for k in FIXTURE_FIELDS}
    ordered["target_os"] = ""
    ordered["target_arch"] = ""
    ordered["fixture_digest"] = ""
    ordered["ordered_events"] = [{k: ev[k] for k in OCCURRENCE_FIELDS} for ev in ordered["ordered_events"]]
    return fnv1a_str(compact_json(ordered))


def compute_matrix_digest(mode: str, fixtures: list[dict[str, Any]]) -> str:
    ids = [f["fixture_digest"] for f in fixtures]
    return fnv1a_str(f"myaku.d2.v1/{mode}/{compact_json(ids)}")


def is_u64(v: Any) -> bool:
    return isinstance(v, int) and not isinstance(v, bool) and 0 <= v <= U64_MASK


def is_u32(v: Any) -> bool:
    return isinstance(v, int) and not isinstance(v, bool) and 0 <= v <= 0xFFFFFFFF


def validate_occurrence(obj: Any, path: str) -> dict[str, Any]:
    if not isinstance(obj, dict) or set(obj.keys()) != set(OCCURRENCE_FIELDS):
        raise ValueError(f"{path}: invalid occurrence fields")
    if not is_u64(obj["tick"]) or not is_u32(obj["seq"]) or not is_u32(obj["kind"]):
        raise ValueError(f"{path}: invalid occurrence integer fields")
    if not isinstance(obj["subject"], str) or not isinstance(obj["value"], str):
        raise ValueError(f"{path}: invalid occurrence string fields")
    return obj


def validate_fixture(obj: Any, path: str) -> dict[str, Any]:
    if not isinstance(obj, dict) or set(obj.keys()) != set(FIXTURE_FIELDS):
        raise ValueError(f"{path}: invalid fixture fields")
    for k in ("fixture", "target_os", "target_arch", "ordered_events_digest", "checkpoint_digest", "final_state_hash", "fixture_digest"):
        if not isinstance(obj[k], str):
            raise ValueError(f"{path}.{k}: expected string")
    for k in ("fp_env_ok", "repeat_matched"):
        if not isinstance(obj[k], bool):
            raise ValueError(f"{path}.{k}: expected bool")
    for k in ("seed", "total_ticks", "checkpoint_tick", "event_count"):
        if not is_u64(obj[k]):
            raise ValueError(f"{path}.{k}: expected u64")
    if not is_u32(obj["tick_rate_hz"]):
        raise ValueError(f"{path}.tick_rate_hz: expected u32")
    for k in ("per_tick_hashes", "restored_suffix_hashes"):
        if not isinstance(obj[k], list) or not all(isinstance(x, str) for x in obj[k]):
            raise ValueError(f"{path}.{k}: expected list of strings")
    if not isinstance(obj["ordered_events"], list):
        raise ValueError(f"{path}.ordered_events: expected list")
    for idx, ev in enumerate(obj["ordered_events"]):
        validate_occurrence(ev, f"{path}.ordered_events[{idx}]")
    return obj


def read_receipt(path: str) -> dict[str, Any]:
    try:
        with open(path, "r", encoding="utf-8") as fh:
            data = json.load(fh)
    except Exception as exc:
        raise ValueError(f"cannot read {path}: {exc}") from exc
    if not isinstance(data, dict) or set(data.keys()) != set(MATRIX_FIELDS):
        raise ValueError(f"{path}: invalid matrix fields")
    if not is_u32(data["schema_version"]):
        raise ValueError(f"{path}.schema_version: expected u32")
    if not isinstance(data["creator_mode"], str) or not isinstance(data["matrix_digest"], str):
        raise ValueError(f"{path}: invalid matrix string fields")
    if not isinstance(data["fixtures"], list):
        raise ValueError(f"{path}.fixtures: expected list")
    for idx, fix in enumerate(data["fixtures"]):
        validate_fixture(fix, f"{path}.fixtures[{idx}]")
    return data


def bool_str(v: bool) -> str:
    return "true" if v else "false"


def same(fixture: str, tick: int, field: str, a: str, b: str) -> None:
    if a != b:
        raise Difference(fixture, tick, field, a, b)


def pinned(name: str, field: str, tick: int, a: str, b: str, expected: str) -> None:
    same(name, tick, field, a, b)
    same(name, tick, field, expected, a)


def at(values: list[str], i: int) -> str:
    return values[i] if i < len(values) else "<missing>"


def compare_fixture(i: int, a: dict[str, Any], b: dict[str, Any]) -> None:
    name = NAMES[i]
    cp = checkpoint_at(i)
    n = duration(i)
    pinned(name, "fixture", 0, a["fixture"], b["fixture"], name)
    pinned(name, "seed", 0, str(a["seed"]), str(b["seed"]), str(SEED))
    pinned(name, "tick_rate_hz", 0, str(a["tick_rate_hz"]), str(b["tick_rate_hz"]), "60")
    pinned(name, "total_ticks", 0, str(a["total_ticks"]), str(b["total_ticks"]), str(n))
    pinned(name, "checkpoint_tick", 0, str(a["checkpoint_tick"]), str(b["checkpoint_tick"]), str(cp))
    pinned(name, "fp_env_ok", 0, bool_str(a["fp_env_ok"]), bool_str(b["fp_env_ok"]), "true")
    pinned(name, "repeat_matched", 0, bool_str(a["repeat_matched"]), bool_str(b["repeat_matched"]), "true")

    a_events = a["ordered_events"]
    b_events = b["ordered_events"]
    j = 0
    for t in range(1, n + 1):
        same(name, t, "per_tick_hashes", at(a["per_tick_hashes"], t - 1), at(b["per_tick_hashes"], t - 1))
        while (j < len(a_events) and a_events[j]["tick"] <= t) or (
            j < len(b_events) and b_events[j]["tick"] <= t
        ):
            left = encode_occurrence(a_events[j]) if j < len(a_events) else "<missing>"
            right = encode_occurrence(b_events[j]) if j < len(b_events) else "<missing>"
            same(name, t, "ordered_events", left, right)
            j += 1
        if t == cp:
            same(name, t, "checkpoint_digest", a["checkpoint_digest"], b["checkpoint_digest"])
        if t > cp:
            k = t - cp - 1
            same(name, t, "restored_suffix_hashes", at(a["restored_suffix_hashes"], k), at(b["restored_suffix_hashes"], k))
            same(name, t, "D3", at(a["per_tick_hashes"], t - 1), at(a["restored_suffix_hashes"], k))

    pinned(name, "per_tick_hashes.len", n, str(len(a["per_tick_hashes"])), str(len(b["per_tick_hashes"])), str(n))
    pinned(
        name,
        "restored_suffix_hashes.len",
        n,
        str(len(a["restored_suffix_hashes"])),
        str(len(b["restored_suffix_hashes"])),
        str(n - cp),
    )
    pinned(name, "ordered_events.len", n, str(len(a_events)), str(len(b_events)), str(j))
    pinned(name, "event_count", n, str(a["event_count"]), str(b["event_count"]), str(j))
    pinned(
        name,
        "ordered_events_digest",
        n,
        a["ordered_events_digest"],
        b["ordered_events_digest"],
        fnv1a_str(encode_events(a_events)),
    )
    pinned(name, "final_state_hash", n, a["final_state_hash"], b["final_state_hash"], a["per_tick_hashes"][n - 1])
    pinned(name, "fixture_digest", n, a["fixture_digest"], b["fixture_digest"], compute_fixture_digest(a))


def compare(a: dict[str, Any], b: dict[str, Any]) -> None:
    pinned("matrix", "schema_version", 0, str(a["schema_version"]), str(b["schema_version"]), "1")
    same("matrix", 0, "creator_mode", a["creator_mode"], b["creator_mode"])
    pinned("matrix", "fixtures.len", 0, str(len(a["fixtures"])), str(len(b["fixtures"])), "5")
    for i in range(5):
        compare_fixture(i, a["fixtures"][i], b["fixtures"][i])
    pinned(
        "matrix",
        "matrix_digest",
        0,
        a["matrix_digest"],
        b["matrix_digest"],
        compute_matrix_digest(a["creator_mode"], a["fixtures"]),
    )


def main(argv: list[str]) -> int:
    if len(argv) != 3:
        print("usage: compare_replay_receipts.py FILE_A FILE_B", file=sys.stderr)
        return 2
    try:
        a = read_receipt(argv[1])
        b = read_receipt(argv[2])
    except ValueError as exc:
        print(str(exc), file=sys.stderr)
        return 2
    try:
        compare(a, b)
    except Difference as diff:
        print(compact_json(diff.payload))
        return 1
    print(f"matched matrix_digest={a['matrix_digest']}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
