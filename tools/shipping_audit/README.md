# Shipping isolation audit

Run the compiled tool from the engine checkout. Blood 0.0.28 must be on PATH. Build with `blood build --frozen --release tools/shipping_audit -o "$audit"`.

```sh
"$audit" --baseline-report
"$audit" --run-negative-controls
"$audit" --sdk "$sdk_dir"
"$audit" --generic macos "$player" "$player_symbols" "$pak"
"$audit" --generated macos "$bin" "$symbols_bin" "$pak" "$ws" "$proj_pkg" tests/isolation/generated.assets.allow
```

Exit 0 means pass, 1 means findings and 2 means invalid arguments or incomplete evidence. On `v0.3.9+`, `--baseline-report` exits 0 with zero findings (the historical `v0.3.7` 19-finding baseline is preserved in [baseline_v037_report.md](../../tests/isolation/baseline_v037_report.md)).

## Policy rules

- Keep policy files in `tests/isolation` sorted and unique in C locale order.
- Engine (`pkg/**`), host (`host_pkg/**`), `workspace.blood`, and `package.lock` use exact allowlists (`packages.allow`, `sources.allow`, `generated.sources.allow`, `grants.allow`, `ffi.allow`, `libraries.allow`, `positive.allow`).
- Custom project sources under `project_pkg/` follow strict structural rules: `project_pkg/package.blood` and one or more `project_pkg/src/**/*.blood` modules are allowed; `project_pkg/dev/`, nested `package.blood`, `*_tests.blood`, hidden segments, symlinks, and non-`.blood` files are rejected.
- Custom projects may opt into additional reviewed shippable engine packages listed in `tests/isolation/shippable.packages.allow`, tighten their package `caps` to any subset of `[.Fs, .Stdio]` (including `[]`), omit `project_cli` when unused, and use any valid non-reserved Blood package name.
- Asset packs must be checked against an independently reviewed allowlist (`tests/isolation/generated.assets.allow` for standard starters, `tests/isolation/generated.topdown2d.assets.allow` for `topdown2d`, or `--asset-allow PATH` passed to `tools/package_release.sh`). Never auto-generate the allowlist from the packed archive or input list. Source, SDK, tooling, lock, and dev paths (`engine/`, `src/`, `dev/`, `tools/`, `tests/`, `showcase/`, `fixtures/`, `*.blood`, `package.lock`, etc.) are always rejected; creator asset folders such as `recipes/` are permitted.
- `--run-negative-controls` runs eight causal controls: generic/generated graph dependency controls, generic/generated synthetic `nm` scanner controls, generic/generated MPAK TOC controls, a real compiled `--release --symbols` retention control (`capture_scene_rgba`), and a generated forbidden-asset manifest control (`engine/pkg/author/reload.blood`).
- `macos` invokes `otool`, `linux` invokes `readelf` and `windows` invokes `llvm-readobj`. Each invokes `nm` and `strings` on both files (permitting empty `nm` on a fully stripped shipped binary while requiring defined positive symbols on the `--symbols` twin).
