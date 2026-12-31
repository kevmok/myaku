# Freeze and promote Myaku 0.3.6

## 1. Prepare the release

Use a protected ref at the reviewed 40-hex commit. Check that
`pkg/core/manifest.blood` declares the final version. Restrict dispatch,
signing credentials, tag creation and release writes to release operators.
Keep the previous verified release and a pre-upgrade save backup.

The builders use Blood 0.0.28 and SDL 3.4.22. Provision these before dispatch.

- **macOS** needs Apple Silicon with Rosetta and Metal. Set `MACOS_CERT_P12`
  and `APPLE_NOTARY_KEY` as base64, plus `MACOS_CERT_PASSWORD`,
  `APPLE_DEVELOPER_ID`, `APPLE_NOTARY_KEY_ID` and `APPLE_NOTARY_ISSUER_ID`.
  With none set the app and DMG use ad-hoc signatures.
- **Linux** needs the repository variable `SNIPER_SDK_IMAGE` even in rehearsal.
  Use a trusted, runner-readable `registry/path@sha256:<64 lowercase hex>`
  Steam Runtime 3.0 sniper builder with Clang 16+, Python 3.9+, Git, curl,
  CMake, Ninja, patchelf, binutils, SDL development dependencies, Xvfb, xauth
  and software Vulkan. The job mounts the verified compiler. Set
  `LINUX_GPG_PRIVATE_KEY` to the base64 export of a dedicated noninteractive
  signing key. Its fingerprint identifies the detached checksum signature.
- **Windows** uses the x64 Windows SDK, MSVC and SignTool. Set base64
  `WINDOWS_CERT_PFX` and `WINDOWS_CERT_PASSWORD` together for Authenticode.

Missing credentials only qualify for rehearsal. A partial Apple or Windows
credential set fails the build. All targets require GitHub attestations.

## 2. Freeze one unpublished build

Dispatch **Release** on the protected ref with `version=0.3.6`. Do not push a
tag for launch. An ordinary `v*` tag push still builds and publishes a normal
release. Record the dispatch run ID, head SHA, version and manifest digest
from the successful first attempt. A new build needs a new run and soak.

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
Blood, jq, OpenSSL, Python 3, tar and unzip. Use a separate working directory
per host. Keep the machine awake. The default 145 cycles sleep 1,800 seconds
between checks. Allow time for the probes as well.

```bash
tools/promotion/soak_runner.sh --candidate-dir "$C/artifacts" \
  --manifest "$C/candidate-manifest.json" --out "$WORK/soak.json"
```

Each cycle verifies the frozen manifest, sidecar and every file before and
after running the extracted host CLI. It compares deterministic 2D/3D replay,
checkpoint restore, saved QA tapes and asset pack results across cycles.
`soak.json.health.jsonl` records each successful sample. A failed probe,
changed byte or gap over one hour stops the run without a success record.
Preserve the log. Restart all targets on a new candidate if any bytes change.

Keep physical display, audio, controller, suspend/resume and durable-save
observations separately. The CLI probes do not establish those results.
Review all three logs for at least 72 continuous hours, zero failures and
zero gaps. The workflow accepts one operator-supplied record. Submit the
shortest passing run and retain all three records with the hardware evidence.

For a quick rehearsal use a fresh output path and append
`--cycles 2 --interval-secs 1`. Verify that record locally with

```bash
blood run --frozen tools/promotion -- verify --manifest "$C/candidate-manifest.json" \
  --artifacts "$C/artifacts" --sha "$SHA" --run-id "$RUN" --version "$VERSION" \
  --soak "$WORK/soak.json" --allow-rehearsal --min-soak-hours 0 \
  --require-signed false --require-notarized false
```

Omit all four rehearsal options for the strict production check. Short soaks
on otherwise qualified builds fail with `PrematurePromotion`.

## 4. Promote and verify public downloads

Dispatch **Promote frozen candidate** on the reviewed protected ref. Supply
`candidate_run_id=$RUN`, `commit_sha=$SHA`, `version=$VERSION` and
`soak_json_b64` from `base64 < "$WORK/soak.json" | tr -d '\r\n'`.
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
