# Linux x86_64

## Prepare the builder

Use a glibc x86_64 host with Blood 0.0.30 and its matching standard library.
Put the unpacked toolchain directory on PATH. Install the Linux build
dependencies from [CI](../../.github/workflows/ci.yml), plus Bash, Git,
Python 3, GNU coreutils, binutils, curl and `file`. For headless creator
verification on Ubuntu, install `xvfb xauth mesa-vulkan-drivers`. The
generated player's asset check opens a GPU device even in a headless
package job. Prime both caches once from the repository root with
networking enabled.

```sh
unset BLOOD_TOOLCHAIN_ACTIVE
blood --version
blood pkg fetch
tools/sdl3_pin.sh --fetch
```

Keep the Git mirror under `BLOOD_PKG_CACHE` (default
`~/.cache/blood/v1/pkgs`). The packager resolves the lock offline in
scratch space and ships the SDK's locked packages and Blood receipts.
It excludes the mirror, compiler and checkout. Build on the oldest system
you intend to support. The library allowlist cannot guarantee symbol
version or CPU compatibility on older hosts.

## Build and verify the creator kit

To test the unpacked layout without AppImage tooling, use a fresh output
directory and keep the checksum file next to the AppDir.

```sh
tools/linux/package_appimage.sh --appdir-only --out dist/linux-dir --verify
dist/linux-dir/*.AppDir/AppRun --version
```

For a single-file release, provision these two artifacts on the builder.
The script verifies both against the SHA-256 pins in
[package_appimage.sh](package_appimage.sh) before executing either one.
The upstream continuous URLs can change. Preserve matching copies in your
build cache and review both pins when upgrading.

```sh
export APPIMAGETOOL="$HOME/.cache/myaku/appimagetool-x86_64.AppImage"
export APPIMAGE_RUNTIME="$HOME/.cache/myaku/runtime-x86_64"
curl -fL https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-x86_64.AppImage -o "$APPIMAGETOOL"
curl -fL https://github.com/AppImage/type2-runtime/releases/download/continuous/runtime-x86_64 -o "$APPIMAGE_RUNTIME"
export SOURCE_DATE_EPOCH="$(git log -1 --format=%ct)"
tools/linux/package_appimage.sh --out dist/linux-image --verify
```

`--version X.Y.Z` must match `ENGINE_VERSION` and defaults to it.
`SOURCE_DATE_EPOCH` normalizes payload timestamps. Compilers, SDK inputs
and the SDL build still affect artifact bytes. The output contains
`myaku-vX.Y.Z-linux-x86_64.AppImage` or its `.AppDir` and a detached
`SHA256SUMS.txt`. For an AppDir the detached digest covers its complete
file checksum manifest. The verifier checks permitted links separately.

To sign in a protected job, set `MYAKU_GPG_KEY_ID` to the public identifier
of a signing key available through a preconfigured GPG agent. This adds
`SHA256SUMS.txt.asc`. Keep private material out of arguments and artifacts.
Authenticate the checksum file with the trusted release key before running
an image. Extraction itself executes code.

```sh
(cd dist/linux-image && gpg --verify SHA256SUMS.txt.asc SHA256SUMS.txt && sha256sum -c SHA256SUMS.txt)
tools/linux/verify_appimage.sh dist/linux-image/*.AppImage
tools/linux/verify_appimage.sh dist/linux-dir/*.AppDir
```

## Run from another directory

```sh
kit=$(realpath dist/linux-image/*.AppImage)
cd "$(mktemp -d)"
"$kit" --version
"$kit" doctor
"$kit" --player --strict-pak --verify-assets
"$kit" new demo --template 2d
"$kit" play demo --headless --json
"$kit" package demo --out "$PWD/game" --verify
(cd demo && "$kit" --studio)
```

With no FUSE, use `"$kit" --appimage-extract-and-run --version` or
`"$kit" --appimage-extract` followed by `./squashfs-root/AppRun`.
The launcher also recognizes symlinks named `myaku-studio` and
`myaku-player`. Play and package require the pinned Blood compiler and
Clang. The first creator launch with Blood seeds a user-owned package cache
under `~/.cache/myaku/` from the bundle. The SDK itself stays read-only.
Use the same kit to reopen a pinned project. Its SDK digest includes the
exact locally built SDL library and the Linux SPIR-V cook.

## Interpret verification results

- **Structural** checks cover the detached checksum, complete payload,
  [ELF policy](lib_allowlist.txt), SDK file digests, runtime pin and notices.
  The builder projects the reviewed shader list onto SPIR-V and runs
  `build_sdk --verify` and `shipping_audit --sdk` before compression.
  To inspect one ELF, run `tools/linux/verify_appimage.sh --audit-elf FILE`.
- **Observed** checks run from a foreign directory and empty home. With an
  empty PATH they check all three versions, prebuilt assets, doctor and
  project creation. With Blood on PATH they also require offline play,
  verified packaging and matching relocated game checkpoints. A missing
  compiler leaves those checks pending. The flat game bundle uses its own
  directory as `LD_LIBRARY_PATH` when launched outside Myaku.
- **Causal** controls flip a byte, rewrite ELF dependencies and search
  paths, and require the relocated binaries to resolve the bundled SDL
  with no environment overrides. For network isolation, rerun in a
  provisioned x86_64 container with `--network none` and no checkout or
  developer caches mounted. Only the verifier and allowlist are needed
  alongside the release, system tools and optional compiler.

Doctor runs without a display and can report GPU initialization as pending.
For `package --verify` the verifier prefers a private Xvfb server and
otherwise uses the available desktop session. A software Vulkan pass in
a container or Studio version check provides no physical GPU evidence.

## Test the developer tarball on a Vulkan desktop

```sh
tools/linux/package_dev_tarball.sh /tmp/myaku-linux-x64-dev.tar.gz
MYAKU_TEST_OUTPUT=DP-2 tools/linux/verify_vulkan.sh /tmp/myaku-linux-x64-dev.tar.gz
```

This separate archive contains two players and packs. Use a dedicated X11
desktop with a window manager, Vulkan ICD, validation layers, `vulkaninfo`,
`xdotool`, `xwininfo`, `xrandr`, `wmctrl`, ImageMagick and GNU `timeout`.
Replace `DP-2` with a disposable, active, unrotated secondary output.
The test reads presented pixels and repeatedly disables and restores that
output. Exit 77 means infrastructure or recovery coverage is pending.
Record the physical GPU, driver and display results separately.
