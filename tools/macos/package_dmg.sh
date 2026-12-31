#!/usr/bin/env bash
set -euo pipefail
die() { echo "package_dmg: $*" >&2; exit 1; }
source "$(dirname "$0")/../sdl3_macos.sh"
macos_init "$@"
umask 022
[[ ! -e $app && ! -L $app && ! -e $out/$dmg && ! -e $out/SHA256SUMS.txt ]] || die "use a fresh output directory"
contents="$scratch/Myaku.app/Contents"
res="$contents/Resources"
mkdir -p "$contents/MacOS" "$contents/Frameworks" "$res/notices" "$res/assets/fonts" "$res/starter/assets/fonts"
ditto --noextattr --noqtn "$out/universal/Frameworks/SDL3.framework" "$contents/Frameworks/SDL3.framework"
ditto --noextattr --noqtn "$out/universal/share/myaku" "$res/share/myaku"
tools/package_dist.sh --verify-web "$res/share/myaku"
for name in "${programs[@]}"; do
    install -m 755 "$out/universal/MacOS/$name" "$contents/MacOS/$name"
    [[ $("$contents/MacOS/$name" --version) == "$name $version" ]] || die "$name version mismatch"
done
cat > "$contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>org.myaku.player</string>
  <key>CFBundleName</key><string>Myaku</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleExecutable</key><string>myaku-player</string>
  <key>CFBundleShortVersionString</key><string>$version</string>
  <key>CFBundleVersion</key><string>$version</string>
  <key>LSMinimumSystemVersion</key><string>15.0</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>SDL_FILESYSTEM_BASE_DIR_TYPE</key><string>resource</string>
</dict></plist>
PLIST
plutil -lint "$contents/Info.plist"
install -m 644 LICENSE THIRD_PARTY_NOTICES.md assets/fonts/OFL.txt "$res/notices/"
install -m 644 assets/fonts/JetBrainsMono-Regular.ttf "$res/assets/fonts/"
install -m 644 assets/fonts/{JetBrainsMono-Regular.ttf,OFL.txt} "$res/starter/assets/fonts/"
if [[ -n "${MYAKU_BUILD_SDK_BIN:-}" && -x "$MYAKU_BUILD_SDK_BIN" ]]; then
    "$MYAKU_BUILD_SDK_BIN" --root "$root" --out "$res/sdk" --version "$version"
else
    blood run --frozen tools/build_sdk -- --root "$root" --out "$res/sdk" --version "$version"
fi
"$contents/MacOS/myaku" asset pack "$res/assets.mpak"
"$contents/MacOS/myaku" asset verify "$res/assets.mpak" --shipping
mv "$scratch/Myaku.app" "$app"
"$root/tools/macos/sign_notarize.sh" --ad-hoc --out "$out"
