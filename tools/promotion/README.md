# Freeze and promote Myaku 0.3.6

## 1. Prepare the release

Use a protected ref at the reviewed 40-hex commit. Check that
`pkg/core/manifest.blood` declares the final version. Restrict dispatch,
signing credentials, tag creation and release writes to release operators.
Protect the default branch. Configure the GitHub `release` environment to
require reviewers and allow deployments only from that branch. Keep the
previous verified release and a pre-upgrade save backup.

The builders use Blood 0.0.28 and SDL 3.4.22. Provision these before dispatch.

- **macOS** needs Apple Silicon with Rosetta and Metal. Set `MACOS_CERT_P12`
  and `APPLE_NOTARY_KEY` as base64, plus `MACOS_CERT_PASSWORD`,
  `APPLE_DEVELOPER_ID`, `APPLE_NOTARY_KEY_ID` and `APPLE_NOTARY_ISSUER_ID`.
  With none set the app and DMG use ad-hoc signatures.
- **Linux** requires the repository variable `SNIPER_SDK_IMAGE` for launch.
  An unset image in a rehearsal emits a warning and records `sniper_depot=false`.
  A malformed or failing configured image always fails the build.
  Use a trusted, runner-readable `registry/path@sha256:<64 lowercase hex>`
  Steam Runtime 3.0 sniper builder with Clang 16+, Python 3.9+, Git, curl,
  CMake, Ninja, patchelf, binutils, SDL development dependencies, Xvfb, xauth
  and software Vulkan. The job mounts the verified compiler. Set
  `LINUX_GPG_PRIVATE_KEY` to the base64 export of a dedicated noninteractive
  signing key. Its fingerprint identifies the detached checksum signature.
- **Windows** uses the x64 Windows SDK, MSVC and SignTool. Set base64
  `WINDOWS_CERT_PFX` and `WINDOWS_CERT_PASSWORD` together for Authenticode.
  Set `WINDOWS_SIGNING_PUBLISHER` independently to the expected publisher.
  The workflow verifies the SHA-256 of Microsoft's DXC v1.10.2611 archive
  and adds its x64 compiler, DLLs and validator to PATH.

Missing credentials only qualify for rehearsal. A partial Apple or Windows
credential set fails the build. All targets require GitHub attestations.

## 2. Freeze one unpublished build

Dispatch **Release** with `version=0.3.6`. The default rehearsal and `v*`
tag builds upload immutable candidates only. Only a successful first-attempt
dispatch can be promoted. Record the run ID, head SHA, version and manifest
digest. A new build needs a new run and soak.

Set `strict_signing=true` for a launch candidate. Manifest v2 separates the
source checks from each desktop's own receipt. Each builder extracts the
finished bundle, audits its SDK and player, exercises scaffolding and binds
the receipt to that filename and SHA-256. Only a successful full installed
creator proof against that CLI and SDK can set `creator_proof_f=true`.
Rehearsals leave it false. The assembler adds D2 after comparing replays.

**Launch prerequisite** — Installed creator proof accepts host-matching
`macos-arm64`, `macos-universal`, `linux-x86_64`, and `windows-x86_64` SDKs;
a passing checkout proof alone cannot satisfy the per-target `creator_proof_f`
release gate.

From the matching clean checkout, set `RUN` to that numeric ID. Use an empty
directory outside the checkout. Run these commands from the repository root.

```bash
SHA=$(git rev-parse HEAD)
VERSION=0.3.6
WORK=$(mktemp -d)
C=$WORK/candidate
gh run download "$RUN" --name "candidate-$RUN" --dir "$C"
(cd "$C" && shasum -a 256 -c candidate-manifest.sha256)
gh attestation verify "$C/candidate-manifest.json" --repo "$(gh repo view --json nameWithOwner -q .nameWithOwner)" \
  --source-digest "$SHA"
jq -e --arg sha "$SHA" --arg run "$RUN" --arg v "$VERSION" \
  '.commit_sha == $sha and .run_id == $run and .version == $v' "$C/candidate-manifest.json"
```

Confirm the recorded digest independently before executing the kit.
`artifacts/` contains only release assets. Each platform's inner checksums
cover the packaged payloads. `evidence/` retains the gate, D2, signer, SDK
and provenance receipts. The manifest's SDK digest covers `sdk-set.json`,
the ordered list of platform SDK identities. Keep the complete bundle intact.

## 3. Soak the frozen bytes

Start after final trust, clean install, upgrade, migration, rollback and
hardware acceptance. Run on each host with Bash (Git Bash on Windows),
Blood, jq, OpenSSL and Python 3. macOS uses ditto, lipo and codesign.
Windows uses unzip. Use a separate working directory per host. Keep the
machine awake. The default 145 cycles sleep 1,800 seconds between checks.
Allow time for the probes as well.

Set `TARGET` to `macos_universal` for the zipped Universal app,
`linux_x86_64` for the AppImage or `windows_x86_64` for the ZIP.

```bash
mkdir -p "$WORK/hosts"
tools/promotion/soak_runner.sh --candidate-dir "$C/artifacts" --target "$TARGET" \
  --manifest "$C/candidate-manifest.json" --out "$WORK/hosts/$TARGET.json"
```

Each cycle verifies the frozen manifest, sidecar and every file before and
after running the extracted host CLI. It compares deterministic 2D/3D replay,
checkpoint restore, saved QA tapes and asset pack results across cycles.
`$TARGET.json.health.jsonl` records each successful sample. A failed probe,
changed byte, clock jump or gap over 75 minutes stops the run. Restart all
targets on a new candidate if any bytes change.

Collect the three host JSON files in one `$WORK/hosts` directory. Keep the
logs and physical display, audio, controller, suspend/resume and durable-save
observations separately. The submitted samples are operator evidence.
Review them before approving the protected environment.

```bash
tools/promotion/soak_runner.sh --merge "$WORK/hosts" --out "$WORK/soak.json"
```

The verifier requires every host to start after freeze (checked by the
workflow), cover at least 72 hours from first to last successful sample,
and supply at least 72 ordered samples with no interval over 4,500 seconds.
Each sample pins the manifest and bundle SHA-256 and a stable replay digest.
For a quick rehearsal append `--cycles 2 --interval-secs 1` on each host,
merge the three records and run the relaxed check below. Even at zero hours
each host must supply at least one successful sample.

```bash
blood run --frozen tools/promotion -- verify --manifest "$C/candidate-manifest.json" \
  --artifacts "$C/artifacts" --sha "$SHA" --run-id "$RUN" --version "$VERSION" \
  --soak "$WORK/soak.json" --allow-rehearsal --min-soak-hours 0 \
  --require-signed false --require-notarized false
```

Omit all four rehearsal options for the strict production check. Short soaks
on otherwise qualified builds fail with `PrematurePromotion`.

## 4. Promote and verify public downloads

Dispatch **Promote frozen candidate** on the protected default branch.
Both jobs pin the same verifier revision from that dispatch. The candidate
commit must be in its history. Both jobs query the release run and verify
the frozen manifest and samples. Supply
`candidate_run_id=$RUN`, `commit_sha=$SHA`, `version=$VERSION` and
`soak_json_b64` from `gzip -c "$WORK/soak.json" | base64 | tr -d '\r\n'`.
Start with `dry_run=true`. Only a dry run accepts a lower hour count or
relaxed trust inputs. Review the strict dry run with all defaults before
authorizing `dry_run=false` on the same inputs.

Publication rechecks the authenticated digest, soak and bytes, creates or
checks the annotated tag on the exact commit using the repository token,
then uploads the original files. Never substitute a personal token that
would trigger another tag build. The final step downloads every asset and
checks the complete inventory, filenames, sizes and SHA-256 digests.

## 5. Roll back if needed

If publication or download verification fails, stop distribution and retain
the run logs, candidate and downloaded files for investigation. Restore the
previous verified kit and compatible save backup. Recheck that release with
`blood run --frozen tools/promotion -- verify-downloads --manifest FILE --downloads DIR`
against its archived manifest. Keep both release sets, SDK identities,
attestations, checksums and soak records outside Actions retention. Never
move the failed tag or replace individual assets. Cut a corrected version
and repeat the full freeze and soak.
