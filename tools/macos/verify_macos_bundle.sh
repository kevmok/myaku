#!/usr/bin/env bash
set -euo pipefail
die() { echo "verify_macos_bundle: $*" >&2; exit 1; }
source "$(dirname "$0")/../sdl3_macos.sh"
macos_init "$@"
[[ $(uname -m) == arm64 ]] || die "requires Apple Silicon with Rosetta 2"
[[ -f $out/$dmg && ! -L $out/$dmg && -d $app && ! -L $app ]] || die "expected Myaku.app and $dmg"
(cd "$out" && shasum -a 256 "$dmg") > "$scratch/sums"
cmp "$out/SHA256SUMS.txt" "$scratch/sums"
[[ $(hdiutil imageinfo -plist "$out/$dmg" | plutil -extract Format raw -) == UDZO ]] || die "expected read-only UDZO"
echo "[Structural] UDZO $(cat "$scratch/sums")"

verify_signature() {
    local path=$1 detail
    codesign --verify --strict --all-architectures "$path"
    detail=$(codesign --display --verbose=4 "$path" 2>&1)
    if $adhoc; then
        [[ $detail == *Signature=adhoc* ]] || die "mixed signing modes at $path"
    else
        [[ $detail == *"Authority=Developer ID Application:"* && $detail == *"Timestamp="* ]] ||
            die "expected timestamped Developer ID Application signature at $path"
        if [[ $path != *.dmg ]]; then
            [[ $detail == *"(runtime)"* ]] || die "missing hardened runtime at $path"
        fi
    fi
}

detail=$(codesign --display --verbose=4 "$app" 2>&1)
adhoc=false
if [[ $detail == *Signature=adhoc* ]]; then adhoc=true; fi
verify_signature "$out/$dmg"
verify_signature "$app"
codesign --verify --deep --strict --all-architectures "$app"
plist="$app/Contents/Info.plist"
[[ $(plutil -extract CFBundleExecutable raw "$plist") == myaku-player &&
   $(plutil -extract CFBundleShortVersionString raw "$plist") == "$version" &&
   $(plutil -extract LSMinimumSystemVersion raw "$plist") == 15.0 ]] || die "unexpected bundle metadata"
for name in "${programs[@]}"; do
    binary="$app/Contents/MacOS/$name"
    verify_universal "$binary" app
    verify_signature "$binary"
done
fw="$app/Contents/Frameworks/SDL3.framework"
verify_universal "$fw/Versions/A/SDL3" framework
verify_signature "$fw/Versions/A/SDL3"
verify_signature "$fw"
tools/package_dist.sh --verify-web "$app/Contents/Resources/share/myaku"
find "$app" -type f -perm +111 -print > "$scratch/executables"
[[ $(wc -l < "$scratch/executables") -eq 4 ]] || die "unexpected executable count"
for asset in sdk/sdk-manifest.json assets.mpak assets/fonts/JetBrainsMono-Regular.ttf \
    starter/assets/fonts/{JetBrainsMono-Regular.ttf,OFL.txt} notices/LICENSE notices/THIRD_PARTY_NOTICES.md; do
    [[ -s $app/Contents/Resources/$asset ]] || die "missing resource $asset"
done
if $adhoc; then
    echo "[Structural] Strict ad-hoc app, nested code and DMG signatures verified. No Developer ID or notarization."
else
    xcrun stapler validate "$app"
    xcrun stapler validate "$out/$dmg"
    spctl --assess --type execute --verbose=4 "$app"
    spctl --assess --type open --context context:primary-signature --verbose=4 "$out/$dmg"
    echo "[Observed] Developer ID tickets and Gatekeeper assessments passed"
fi

# No checkout, compiler, linker environment or download needed for these launches.
macos_mount "$out/$dmg"
copy="$scratch/Myaku.app"
ditto "$scratch/mount/Myaku.app" "$copy"
if $adhoc; then
    # Keep the local runtime probe independent from the Gatekeeper control.
    mkdir "$scratch/local"
    ditto "$scratch/mount/Myaku.app" "$scratch/local/Myaku.app"
fi
hdiutil detach "$scratch/mount" -quiet
mounted=false
diff -rq --no-dereference "$app" "$copy"
codesign --verify --deep --strict --all-architectures "$copy"
echo "[Observed] Read-only DMG mount and detached copy matched the signed app"
quarantine="0081;$(printf '%x' "$(date +%s)");MyakuTest;$(uuidgen)"
xattr -w com.apple.quarantine "$quarantine" "$copy"
[[ $(xattr -p com.apple.quarantine "$copy") == "$quarantine" ]] || die "missing quarantine attribute"
echo "[Observed] Synthetic com.apple.quarantine=$quarantine"
codesign --verify --deep --strict "$copy"
runtime=$copy
label="Quarantined copy"
if $adhoc; then
    assessment=0
    spctl --assess --type execute --verbose=4 "$copy" || assessment=$?
    case $assessment in
        0) echo "[Observed] Local policy permitted this ad-hoc copy. No Apple trust claim." ;;
        3)
            echo "[Observed] Gatekeeper rejected the quarantined ad-hoc copy (rc=3). Testing a separate local DMG copy."
            runtime="$scratch/local/Myaku.app"
            label="Local ad-hoc copy"
            diff -rq --no-dereference "$app" "$runtime"
            codesign --verify --deep --strict "$runtime" ;;
        *) die "unexpected Gatekeeper assessment error ($assessment)" ;;
    esac
else
    xcrun stapler validate "$copy"
    spctl --assess --type execute --verbose=4 "$copy"
fi

mkdir "$scratch/home" "$scratch/foreign"
cd "$scratch/foreign"
launch() {
    local command=$1
    shift
    env -i PATH=/usr/bin:/bin HOME="$scratch/home" arch "-$cpu" "$runtime/Contents/MacOS/$command" "$@"
}
for cpu in arm64 x86_64; do
    for name in "${programs[@]}"; do
        backend=$(launch "$name" --backend-version)
        reported=$(launch "$name" --version)
        [[ $backend == 3004022 && $reported == "$name $version" ]] || die "$cpu $name version mismatch"
        echo "[Observed] $label, foreign CWD, $cpu $reported backend=$backend"
    done
    launch myaku doctor > "$scratch/doctor" || { cat "$scratch/doctor"; die "$cpu doctor failed"; }
    grep -Fq 'linked SDL 3.4.22' "$scratch/doctor"
    grep -Fq 'device ready (driver=metal' "$scratch/doctor"
    echo "[Observed] $cpu $(head -1 "$scratch/doctor") $(grep 'device ready' "$scratch/doctor")"
done

# Exercise automatic Resources/sdk and sibling starter discovery on the native
# creator host. Only the compiler and its locked package cache come from outside.
mkdir "$scratch/creator"
cd "$scratch/creator"
cli="$runtime/Contents/MacOS/myaku"
env -i PATH=/usr/bin:/bin HOME="$scratch/home" "$cli" new sample --template toy2d
for file in JetBrainsMono-Regular.ttf OFL.txt; do
    cmp "sample/assets/fonts/$file" "$runtime/Contents/Resources/starter/assets/fonts/$file"
done
compiler=$(command -v blood)
if [[ -x $HOME/.blood/toolchains/v0.0.28/blood ]]; then compiler=$HOME/.blood/toolchains/v0.0.28/blood; fi
env -i HOME="$scratch/home" PATH="${compiler%/*}:/usr/bin:/bin" BLOOD_TOOLCHAIN=local \
    BLOOD_PKG_CACHE="${BLOOD_PKG_CACHE:-$HOME/.cache/blood/v1/pkgs}" \
    "$cli" play sample --headless --json > "$scratch/play.json" || { cat "$scratch/play.json"; die "toy2d play failed"; }
python3 - "$runtime/Contents/Resources/sdk/sdk-manifest.json" "$scratch/play.json" <<'PY'
import json, sys
sdk, play = [json.load(open(path)) for path in sys.argv[1:]]
pin = json.load(open("sample/myaku.toolchain.json"))
if sdk["host_target"] != "macos-universal" or pin["sdk_digest"] != sdk["sdk_digest"]:
    sys.exit("toy2d did not use the bundled universal SDK")
if not play["passed"] or not play["checkpoint_matched"]:
    sys.exit("toy2d checkpoint failed")
print("[Observed] Foreign CWD, bundled toy2d starter and SDK, headless checkpoint", play["state_hash"])
PY

damaged="$scratch/Damaged.app"
ditto "$copy" "$damaged"
codesign --verify --strict "$damaged"
python3 - "$damaged/Contents/Info.plist" <<'PY'
import sys
with open(sys.argv[1], "r+b") as f:
    pos = f.read().index(b"<string>Myaku</string>") + len(b"<string>")
    f.seek(pos)
    f.write(b"N")
PY
plutil -lint "$damaged/Contents/Info.plist"
rc=0
codesign --verify --strict "$damaged" > "$scratch/rejection" 2>&1 || rc=$?
[[ $rc != 0 ]] || die "codesign accepted a modified Info.plist"
echo "[Causal] One-byte Info.plist edit rejected by codesign --verify --strict (rc=$rc) $(cat "$scratch/rejection")"
