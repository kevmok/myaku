# Shipping isolation audit

Run the compiled tool from the engine checkout. Blood 0.0.26 must be on PATH. The package uses only std. Once J09 registers the member, build with `blood build --frozen --release tools/shipping_audit -o "$audit"`.

```sh
"$audit" --baseline-report
"$audit" --run-negative-controls
"$audit" --generic macos "$player" "$player_symbols" "$pak"
"$audit" --generated macos "$bin" "$symbols_bin" "$pak" "$ws" "$proj_pkg" tests/isolation/generated.assets.allow
```

Exit 0 means pass, 1 means findings and 2 means invalid arguments or incomplete evidence. The baseline at v0.3.7 deliberately returns 1. Its structural report models the generated project from the literal KIT_PACKAGE. See [the full report](../../tests/isolation/baseline_v037_report.md). The negative controls run in isolation and do not require a green production graph.

## J09 integration

- Invoke the last two forms inside the existing packaging flow, while the filtered workspace and symbol twins still exist. Pass the exact project namespace, such as `game_custom_game`. Rewrite the SDL install name in **both** macOS binaries before auditing. Keep the existing signature, bundle inventory, archive verification and live smoke checks.
- Keep policy files in `tests/isolation` sorted and unique in C locale order. Review the exact source paths added under `pkg/content` and removed from runtime packages during the split. The placeholder for the new package pins its name, path, explicit empty caps and manifest. Any additional file requires review. The generated source inventory covers the entire staging workspace. Copy only the resolved package contents, skipping nested packages unless they are themselves resolved.
- Package rows pin the compiler name, workspace path or locked Blood digest, and host caps. `implicit` records an **unrestricted** omitted declaration in Blood 0.0.26. It is distinct from `[]`. These rows preserve existing authority and should be narrowed as manifests are migrated. The generated namespace is normalized to `game`, and its host to `player`. Nonempty direct grants, the sole FFI grant, SDL symbols and target libraries have independent policies. The current platform link stanza is pinned in the manifest check. Revisit it at JA10.
- The bundled generated asset list covers the seven-file toy2d fixture. For a different project, pass an independently reviewed, sorted list of paths actually packed, including the manifest itself. For example, include the seven additional content tables for top-down 2D. Do not generate this policy from the archive being tested. The reader verifies the table and payloads and compares FNV-1a path IDs, then checks packed game and manifest declarations. An unknown ID has no recoverable path in MPAK v1.
- `macos` invokes otool, `linux` invokes readelf and `windows` invokes llvm-readobj. Each invokes nm and strings on both files. Linux and Windows parsing uses fixture evidence only. Verify each target's proposed library policy on that target before release.
- The controls use disposable Blood manifests with no source references, captured text-symbol rows from real .7 builds with a synthetic retained sentinel, and independently written in-memory MPAK v1 archives. Each intervention requires clean, exactly one expected finding, then clean again. They test the audit gates. Release jobs must still inspect each actual pair of binaries.

## Standalone validation before registration

Use a disposable copy of the tool so the checkout's workspace and lock stay untouched.

```sh
set -eu
export MYAKU_AUDIT_ROOT="$PWD"
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
mkdir -p "$scratch/tools"
cp -R tools/shipping_audit "$scratch/tools/"
printf '%s\n' 'Workspace { toolchain: "0.0.26", members: ["tools/shipping_audit"] }' >"$scratch/workspace.blood"
export BLOOD_DB="$scratch/db"
audit="$scratch/audit"
(
  cd "$scratch"
  blood check tools/shipping_audit
  blood lint tools/shipping_audit
  blood test --engine native tools/shipping_audit
  blood build --release tools/shipping_audit -o "$audit"
)
"$audit" --run-negative-controls
```
