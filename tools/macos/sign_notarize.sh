#!/usr/bin/env bash
set +x
set -euo pipefail
die() { echo "sign_notarize: $*" >&2; exit 1; }
source "$(dirname "$0")/../sdl3_macos.sh"
identity=
notarize=false
dest=
while (($#)); do
    case "$1" in
        --out) [[ -z $dest && -n ${2:-} ]] || die "expected one output directory"; dest=$2; shift ;;
        --ad-hoc) [[ -z $identity ]] || die "conflicting identities"; identity=- ;;
        --sign-identity)
            [[ -z $identity && -n ${2:-} && $2 != -* ]] || die "expected one Developer ID Application identity"
            identity=$2
            shift ;;
        --notarize) notarize=true ;;
        *) die "usage: $0 [--out DIR] (--ad-hoc | --sign-identity ID [--notarize])" ;;
    esac
    shift
done
[[ -n $identity ]] || die "choose --ad-hoc or --sign-identity ID"
if $notarize; then
    [[ $identity != - && -n ${NOTARY_PROFILE:-} ]] || die "notarization requires Developer ID and NOTARY_PROFILE"
fi
if [[ -n $dest ]]; then macos_init --out "$dest"; else macos_init; fi
[[ -d $app && ! -L $app ]] || die "run package_dmg.sh first"
for file in "$out/$dmg" "$out/SHA256SUMS.txt"; do
    [[ ! -L $file && ! -d $file ]] || die "invalid output $file"
done
epoch=${SOURCE_DATE_EPOCH:-$(git log -1 --format=%ct)}
[[ $epoch =~ ^[0-9]+$ ]] || die "expected integer SOURCE_DATE_EPOCH"
mkdir "$scratch/image"
bundle="$scratch/image/Myaku.app"
ditto --noextattr --noqtn "$app" "$bundle"
fw="$bundle/Contents/Frameworks/SDL3.framework"

sign() {
    local path=$1
    shift
    if [[ $identity == - ]]; then
        codesign --force --sign - "$path"
    else
        codesign --force --sign "$identity" --timestamp "$@" "$path"
        codesign --display --verbose=4 "$path" 2>&1 | grep '^Authority=Developer ID Application:' >/dev/null ||
            die "signature is not Developer ID Application"
    fi
    codesign --verify --strict "$path"
}

submit() {
    local upload=$1 target=$2
    xcrun notarytool submit "$upload" --keychain-profile "$NOTARY_PROFILE" --wait --output-format json \
        >"$scratch/result.json" 2>"$scratch/notary.log" || die "notary submission failed"
    [[ $(plutil -extract status raw "$scratch/result.json") == Accepted ]] || die "notarization was not accepted"
    xcrun stapler staple "$target"
    xcrun stapler validate "$target"
    echo "[Observed] Apple accepted ${target##*/} and validated the stapled ticket"
}

sign "$fw/Versions/A/SDL3" --options runtime
sign "$fw" --options runtime
for name in "${programs[@]}"; do
    sign "$bundle/Contents/MacOS/$name" --options runtime
done
sign "$bundle" --options runtime
codesign --verify --deep --strict "$bundle"
if $notarize; then
    ditto -c -k --keepParent "$bundle" "$scratch/submit.zip"
    submit "$scratch/submit.zip" "$bundle"
fi

# Normalize even the signature files and framework symlinks. Apple's UDZO
# filesystem metadata and secure timestamps can still vary across builds.
python3 - "$scratch/image" "$epoch" <<'PY'
import os, sys
epoch = int(sys.argv[2])
for root, dirs, files in os.walk(sys.argv[1], topdown=False):
    for path in [root] + [os.path.join(root, n) for n in dirs + files]:
        os.utime(path, (epoch, epoch), follow_symlinks=False)
PY
hdiutil create -quiet -volname Myaku -fs HFS+ -format UDZO -srcfolder "$scratch/image" "$scratch/$dmg"
sign "$scratch/$dmg"
if $notarize; then
    submit "$scratch/$dmg" "$scratch/$dmg"
fi
codesign --verify --strict "$scratch/$dmg"
(cd "$scratch" && shasum -a 256 "$dmg" > SHA256SUMS.txt)
mv "$app" "$scratch/previous.app"
mv "$bundle" "$app" || { mv "$scratch/previous.app" "$app"; die "failed publishing app"; }
mv -f "$scratch/$dmg" "$scratch/SHA256SUMS.txt" "$out/"
if [[ $identity == - ]]; then
    echo "[Structural] Inside-out ad-hoc signatures only. No Developer ID or notarization."
else
    echo "[Structural] Inside-out Developer ID signing with hardened runtime. Notarized=$notarize"
fi
echo "[Structural] UDZO SOURCE_DATE_EPOCH=$epoch $(cat "$out/SHA256SUMS.txt")"
