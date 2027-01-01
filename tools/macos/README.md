# Universal macOS distribution

Run these commands from the checkout on an Apple Silicon Mac with Rosetta 2,
Apple Clang 17+ or upstream Clang 18+, Python 3 and Blood 0.0.30. Use a fresh directory for
each build. Without `--out`, all five scripts use `dist/universal`.

```bash
unset BLOOD_TOOLCHAIN_ACTIVE
eval "$(tools/sdl3_pin.sh --fetch --env)"
blood pkg fetch
out=$(mktemp -d /tmp/myaku-release.XXXXXX)
export SOURCE_DATE_EPOCH=$(git log -1 --format=%ct)
tools/macos/build_universal.sh --out "$out"
tools/macos/rosetta_parity.sh --out "$out"
tools/macos/package_dmg.sh --out "$out"
tools/macos/verify_macos_bundle.sh --out "$out"
```

## What ships

The build authenticates a private copy of the official SDL 3.4.22 DMG before
mounting it read-only. It copies the complete macOS framework from
`SDL3.xcframework/macos-arm64_x86_64` and authenticates the original binary
before signing. Both SHA-256 pins must stay in sync with `tools/sdl3_pin.sh`.

Blood builds release slices for arm64 and `--target x86_64-apple-darwin`.
`BLOOD_DIRECT_LD=0` sends the link through a private `BLOOD_CC` wrapper that
replaces `-lSDL3` with the framework and embeds
`@executable_path/../Frameworks`. Both slices must load
`@rpath/SDL3.framework/Versions/A/SDL3`. The executables target macOS 15.0.
SDL's older deployment targets are compatible. The scripts check each slice's
dependencies, runtime search paths and minimum OS with `lipo` and `otool`.

The app opens the player with the shipping `Resources/assets.mpak`. Run
`Contents/MacOS/myaku-studio` with a project path. The CLI, player and Studio
share the framework. Resources contain the exported SDK, font and notices.
The SDK targets the native compiler host. Set `MYAKU_SDK_DIR` to the absolute
path of `Myaku.app/Contents/Resources/sdk` for explicit SDK selection.
The replay tool stays in `$out/universal` outside the app.

`package_dmg.sh` runs `sign_notarize.sh --ad-hoc` automatically. To repeat
local signing, run `tools/macos/sign_notarize.sh --out "$out" --ad-hoc`.
Signing rebuilds `myaku-v<ENGINE_VERSION>-macos-universal.dmg` and its
`SHA256SUMS.txt` from the finished app. The version comes from
`pkg/core/manifest.blood`. The UDZO image contains only the app payload.
File, directory and symlink modification times are normalized to
`SOURCE_DATE_EPOCH`, defaulting to the commit time. Disk image metadata and
Apple timestamps can vary, so compare payloads across builds and verify the
checksum of each final image separately.

## Developer ID release

Use a protected Mac with the Developer ID Application identity in its
keychain, full Xcode and an authenticated notarytool keychain profile.
Set `APPLE_DEVELOPER_ID` and `NOTARY_PROFILE` there. Only the following
explicit notarization command submits artifacts to Apple.

```bash
tools/macos/sign_notarize.sh --out "$out" --sign-identity "$APPLE_DEVELOPER_ID" --notarize
tools/macos/verify_macos_bundle.sh --out "$out"
```

The signer processes the SDL binary, framework, three executables and outer
app in order with hardened runtime and secure timestamps. It submits a ZIP of
the app, requires acceptance and staples and validates the app ticket. It then
builds and signs the DMG, submits it separately and staples and validates its
ticket. Deep traversal is used only for verification. Omitting `--notarize`
produces a signing rehearsal that cannot pass the release ticket checks.
Ad-hoc signing is for local checks only.

## Evidence and support

| Target | Evidence | Limit |
| --- | --- | --- |
| Apple Silicon arm64 | Native release build, replay, backend and Metal device checks on M5 Pro | macOS 15.0 is the deployment floor. The test host runs 26.6.2. |
| Rosetta 2 x86_64 | Same universal binaries, replay and backend checks, translated Metal device creation | Uses the Apple Silicon GPU. |
| Physical Intel Mac | Cross-compiled x86_64 slice | Native execution, replay and Intel GPU rendering remain unverified. |
| Intel creator host | No native compiler-host result | Needs a physical Intel Mac and working native Blood toolchain. |
| Apple distribution | Local ad-hoc signing and tamper control. Gatekeeper rejected the quarantined ad-hoc copy on the M5 Pro (exit 3). | Developer ID, notarization and Gatekeeper acceptance require credentials and a separate successful release run. |

**[Structural]** The verifier checks the final checksum, image format, app
metadata, nested signatures and both architectures. Developer ID artifacts
also require valid staples and Gatekeeper assessments for the app and image.

**[Observed]** Both architectures run the same universal replay tool with
`--include-external`. A private Blood wrapper cross-builds the two creator
simulations' driver for the selected CPU. The comparator checks every tick,
ordered event and restored suffix across five fixtures, with expected digest
`13198612514747319256`. The offline launch test mounts the image read-only,
copies the app, detaches, compares the copy, adds synthetic quarantine and
assesses it with Gatekeeper. Developer ID verification requires acceptance
and runs the quarantined copy. When Gatekeeper rejects the ad-hoc copy,
the verifier reports that result and runs a second local copy from the
same image. It leaves quarantine intact on the assessed copy. In that case
the launch checks establish local runtime behavior only.

Both slices must return SDL `3004022`, matching versions and a successful
`myaku doctor` from an empty directory with a clean environment. The test
needs a logged-in Metal-capable session. It exercises direct command-line
launches and does not exercise Finder.

**[Causal]** The Rosetta input flip must first diverge at
`combat2d_f64:42` with compare exit 1. Undo must reproduce the receipt byte
for byte. A one-byte edit to a second copy's Info.plist must preserve valid
XML and fail strict signature verification.
