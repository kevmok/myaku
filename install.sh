#!/bin/sh
# Myaku (脈) installer for macOS Apple Silicon.
# Usage:
#   curl -fsSL https://github.com/kevmok/myaku/releases/download/v0.3.5/install.sh | sh
#
# Environment overrides:
#   MYAKU_HOME        Install directory (default: $HOME/.myaku)
#   MYAKU_VERSION     Release tag to install, e.g. v0.3.5 (default: v0.3.5)
#   MYAKU_ARCHIVE_DIR Local directory holding release tarballs + SHA256SUMS.txt (for offline tests)
#   MYAKU_NO_PATH     Set to 1 to skip global symlinks and shell rc edits
set -eu

REPO="kevmok/myaku"
VERSION="${MYAKU_VERSION:-v0.3.5}"

say() { printf '%s\n' "$*"; }
die() { printf 'myaku install: %s\n' "$*" >&2; exit 1; }
real_file() { [ ! -L "$1" ] && [ -f "$1" ]; }
legacy_install() {
  [ ! -L "$INSTALL_DIR/bin" ] &&
    real_file "$INSTALL_DIR/bin/myaku" &&
    real_file "$INSTALL_DIR/bin/libSDL3.0.dylib"
}

[ -n "${HOME:-}" ] || die "HOME is not set"
INSTALL_DIR="${MYAKU_HOME-$HOME/.myaku}"
[ -n "$INSTALL_DIR" ] && [ ! "$INSTALL_DIR" -ef / ] || die "MYAKU_HOME must not be empty or /"
if ! real_file "$INSTALL_DIR/.myaku-install" && ! legacy_install; then
  for sub in starter skills sdk sdks share/myaku; do
    if [ -e "$INSTALL_DIR/$sub" ] || [ -L "$INSTALL_DIR/$sub" ]; then
      die "refusing to replace $INSTALL_DIR/$sub outside an existing Myaku installation"
    fi
  done
fi

platform=$(uname -sm 2>/dev/null || echo "unknown")
case "$platform" in
  "Darwin arm64")
    HOST="macos-arm64"
    ;;
  *)
    die "prebuilt binaries are currently available for macOS Apple Silicon (Darwin arm64), found '$platform'. Build from source: https://github.com/$REPO#build-from-source"
    ;;
esac

ARCHIVE="myaku-${VERSION}-${HOST}.tar.gz"
TMP_DIR=$(mktemp -d "${TMPDIR:-/tmp}/myaku-install.XXXXXX")
cleanup() {
  rm -rf "$TMP_DIR"
  if [ -n "${STAGING:-}" ]; then rm -rf "$STAGING"; fi
  if [ -n "${CUR_TMP:-}" ]; then rm -f "$CUR_TMP"; fi
}
STAGING=""
CUR_TMP=""
trap cleanup EXIT INT TERM

if [ -n "${MYAKU_ARCHIVE_DIR:-}" ]; then
  [ -f "$MYAKU_ARCHIVE_DIR/$ARCHIVE" ] || die "missing local archive $MYAKU_ARCHIVE_DIR/$ARCHIVE"
  [ -f "$MYAKU_ARCHIVE_DIR/SHA256SUMS.txt" ] || die "missing local checksums $MYAKU_ARCHIVE_DIR/SHA256SUMS.txt"
  cp "$MYAKU_ARCHIVE_DIR/$ARCHIVE" "$TMP_DIR/$ARCHIVE"
  cp "$MYAKU_ARCHIVE_DIR/SHA256SUMS.txt" "$TMP_DIR/SHA256SUMS.txt"
else
  command -v curl >/dev/null 2>&1 || die "curl is required to download Myaku"
  BASE_URL="https://github.com/$REPO/releases/download/$VERSION"
  say "Downloading Myaku $VERSION ($HOST)..."
  curl -fsSL "$BASE_URL/$ARCHIVE" -o "$TMP_DIR/$ARCHIVE" || die "failed to download $BASE_URL/$ARCHIVE"
  curl -fsSL "$BASE_URL/SHA256SUMS.txt" -o "$TMP_DIR/SHA256SUMS.txt" || die "failed to download $BASE_URL/SHA256SUMS.txt"
fi

say "Verifying SHA-256 checksum..."
(
  cd "$TMP_DIR"
  grep "  ${ARCHIVE}\$" SHA256SUMS.txt > archive.sha256 || die "checksum for $ARCHIVE not found in SHA256SUMS.txt"
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum -c archive.sha256 >/dev/null
  else
    shasum -a 256 -c archive.sha256 >/dev/null
  fi
) || die "SHA-256 checksum verification failed for $ARCHIVE"

mkdir -p "$TMP_DIR/extract"
tar -xzf "$TMP_DIR/$ARCHIVE" -C "$TMP_DIR/extract"
STAGE="$TMP_DIR/extract/myaku"
[ -x "$STAGE/bin/myaku" ] || die "unexpected archive layout: missing myaku/bin/myaku"
[ -s "$STAGE/bin/libSDL3.0.dylib" ] || die "unexpected archive layout: missing myaku/bin/libSDL3.0.dylib"

mkdir -p "$INSTALL_DIR"
# Stage on the destination filesystem. A shared bin directory may contain other tools.
STAGING=$(mktemp -d "$INSTALL_DIR/.myaku-staging.XXXXXX")
cp -R "$STAGE"/. "$STAGING/"
if [ -e "$STAGING/share" ] || [ -L "$STAGING/share" ]; then
  [ ! -L "$STAGING/share" ] && [ ! -L "$STAGING/share/myaku" ] || die "unexpected symlink in staged share"
  [ ! -L "$INSTALL_DIR/share" ] && [ ! -L "$INSTALL_DIR/share/myaku" ] || die "refusing linked share directory"
  (
    cd "$STAGING/share/myaku" || exit 1
    export LC_ALL=C
    real_file web-SHA256SUMS.txt || exit 1
    [ -z "$(find . \( -type l -o -name '*_tests.blood' \) -print)" ] || exit 1
    for file in index.html myaku_web.mjs host.mjs canvas2d.mjs input2d.mjs audio_web.mjs audio_worklet.js storage_web.mjs renderer3d_webgpu.mjs; do
      [ -s "web/$file" ] || exit 1
    done
    for file in wgsl_manifest.json pbr3d.vert.wgsl.pack.json pbr3d.frag.wgsl.pack.json depth.vert.wgsl.pack.json; do
      [ -s "web_shaders/$file" ] || exit 1
    done
    for pkg in core assets project web_host; do
      [ -s "web_sdk/pkg/$pkg/package.blood" ] || exit 1
    done
    find . -type f ! -path './web-SHA256SUMS.txt' -print | sed 's|^\./||' | sort | while IFS= read -r file; do
      [ -s "$file" ] || exit 1
      shasum -a 256 -- "$file" || exit 1
    done > "$TMP_DIR/web-sums" || exit 1
    cmp "$TMP_DIR/web-sums" web-SHA256SUMS.txt
  ) || die "invalid web toolchain payload"
fi
VER_OUT=$("$STAGING/bin/myaku" --version) || die "staged myaku --version failed"
# Release tags include a leading v, while the CLI prints the bare version.
[ "$VER_OUT" = "myaku ${VERSION#v}" ] || die "unexpected myaku --version output: $VER_OUT"

read_manifest_field() {
  awk -v key="\"$2\"" '
    {
      pos = index($0, key)
      if (pos > 0) {
        s = substr($0, pos + length(key))
        if (s ~ /^[[:space:]]*:[[:space:]]*"/) {
          sub(/^[[:space:]]*:[[:space:]]*"/, "", s)
          sub(/".*$/, "", s)
          print s
          exit
        }
      }
    }
  ' "$1"
}

validate_sdk_slot_fields() {
  _manifest="$1"
  real_file "$_manifest" || die "missing SDK manifest $_manifest"
  _ver=$(read_manifest_field "$_manifest" "engine_version")
  _dig=$(read_manifest_field "$_manifest" "sdk_digest")
  case "$_ver" in
    ""|*[!0-9A-Za-z._+-]*|.*|*..*) die "invalid engine_version '$_ver' in $_manifest" ;;
  esac
  case "$_dig" in
    *[!0-9a-f]*) die "invalid sdk_digest in $_manifest" ;;
  esac
  [ "${#_dig}" -eq 64 ] || die "sdk_digest must be 64 lowercase hex characters in $_manifest"
  printf '%s %s\n' "$_ver" "$_dig"
}

SDK_SLOT=""
SDK_VER=""
SDK_DIGEST=""
LEGACY_SDK=0
if [ -d "$STAGING/sdk" ]; then
  [ ! -L "$STAGING/sdk" ] || die "unexpected symlink in staged sdk"
  if [ -e "$STAGING/sdk/sdk-manifest.json" ] || [ -L "$STAGING/sdk/sdk-manifest.json" ]; then
    sdk_fields=$(validate_sdk_slot_fields "$STAGING/sdk/sdk-manifest.json") || exit 1
    SDK_VER=${sdk_fields% *}
    SDK_DIGEST=${sdk_fields#* }
    SDK_PREFIX=$(printf '%s' "$SDK_DIGEST" | cut -c1-12)
    SDK_SLOT="${SDK_VER}-${SDK_PREFIX}"
    if [ -L "$INSTALL_DIR/sdks" ] || { [ -e "$INSTALL_DIR/sdks" ] && [ ! -d "$INSTALL_DIR/sdks" ]; }; then
      die "refusing to use non-directory or symlink $INSTALL_DIR/sdks"
    fi
    if [ -L "$INSTALL_DIR/sdks/$SDK_SLOT" ]; then
      die "existing immutable SDK slot $INSTALL_DIR/sdks/$SDK_SLOT is a symlink; remove it and retry"
    fi
    if [ -e "$INSTALL_DIR/sdks/$SDK_SLOT" ]; then
      [ -d "$INSTALL_DIR/sdks/$SDK_SLOT" ] || die "existing immutable SDK slot $INSTALL_DIR/sdks/$SDK_SLOT is not a directory"
      existing_fields=$(validate_sdk_slot_fields "$INSTALL_DIR/sdks/$SDK_SLOT/sdk-manifest.json") || exit 1
      [ "$existing_fields" = "$sdk_fields" ] || die "existing immutable SDK slot $INSTALL_DIR/sdks/$SDK_SLOT failed manifest verification; refusing to overwrite (remove '$INSTALL_DIR/sdks/$SDK_SLOT' and retry)"
      if [ -n "$(find "$INSTALL_DIR/sdks/$SDK_SLOT" -type l 2>/dev/null)" ]; then
        die "existing immutable SDK slot $INSTALL_DIR/sdks/$SDK_SLOT contains a symlink; refusing to overwrite (remove '$INSTALL_DIR/sdks/$SDK_SLOT' and retry)"
      fi
      if ! diff -rq "$STAGING/sdk" "$INSTALL_DIR/sdks/$SDK_SLOT" >/dev/null 2>&1; then
        die "existing immutable SDK slot $INSTALL_DIR/sdks/$SDK_SLOT failed full integrity check; refusing to overwrite (remove '$INSTALL_DIR/sdks/$SDK_SLOT' and retry)"
      fi
    fi
    if [ -e "$INSTALL_DIR/sdks/current.json" ] || [ -L "$INSTALL_DIR/sdks/current.json" ]; then
      real_file "$INSTALL_DIR/sdks/current.json" || die "existing $INSTALL_DIR/sdks/current.json is not a regular file"
    fi
  else
    # Preserve pre-0.3.12 manifest-less sdk/ tarball install compatibility.
    LEGACY_SDK=1
  fi
fi

mkdir -p "$INSTALL_DIR/bin"
for file in "$STAGING/bin"/*; do
  mv -f "$file" "$INSTALL_DIR/bin/"
done

if [ -d "$STAGING/share/myaku" ]; then
  mkdir -p "$INSTALL_DIR/share/myaku"
  for sub in web web_sdk web_shaders web-SHA256SUMS.txt; do
    rm -rf "${INSTALL_DIR:?}/share/myaku/$sub"
    mv "$STAGING/share/myaku/$sub" "$INSTALL_DIR/share/myaku/$sub"
  done
fi
for sub in starter skills; do
  if [ -d "$STAGING/$sub" ]; then
    rm -rf "${INSTALL_DIR:?}/$sub"
    mv "$STAGING/$sub" "$INSTALL_DIR/$sub"
  fi
done
if [ "$LEGACY_SDK" -eq 1 ]; then
  rm -rf "${INSTALL_DIR:?}/sdk"
  mv "$STAGING/sdk" "$INSTALL_DIR/sdk"
elif [ -n "$SDK_SLOT" ]; then
  mkdir -p "$INSTALL_DIR/sdks"
  if [ -d "$INSTALL_DIR/sdks/$SDK_SLOT" ]; then
    rm -rf "$STAGING/sdk"
  else
    mv "$STAGING/sdk" "$INSTALL_DIR/sdks/$SDK_SLOT"
  fi
  CUR_TMP=$(mktemp "$INSTALL_DIR/sdks/.current.XXXXXX")
  cat > "$CUR_TMP" <<CURJSON
{
  "schema_version": 1,
  "sdk_version": "$SDK_VER",
  "sdk_digest": "$SDK_DIGEST",
  "slot": "$SDK_SLOT"
}
CURJSON
  mv -f "$CUR_TMP" "$INSTALL_DIR/sdks/current.json"
  CUR_TMP=""
fi
for doc in LICENSE THIRD_PARTY_NOTICES.md README.txt; do
  if [ -f "$STAGING/$doc" ]; then
    mv "$STAGING/$doc" "$INSTALL_DIR/$doc"
  fi
done

# Symlink into /opt/homebrew/bin when writable so GUI apps and shells find `myaku` and `myaku-studio` immediately.
LINKED_GLOBAL=""
if [ "${MYAKU_NO_PATH:-0}" != "1" ]; then
  for dir in /opt/homebrew/bin /usr/local/bin; do
    if [ -d "$dir" ] && [ -w "$dir" ]; then
      if [ ! -e "$dir/myaku" ] || [ -L "$dir/myaku" ]; then
        ln -sf "$INSTALL_DIR/bin/myaku" "$dir/myaku"
        LINKED_GLOBAL="$dir/myaku"
        if [ -x "$INSTALL_DIR/bin/myaku-studio" ] && { [ ! -e "$dir/myaku-studio" ] || [ -L "$dir/myaku-studio" ]; }; then
          ln -sf "$INSTALL_DIR/bin/myaku-studio" "$dir/myaku-studio"
          LINKED_GLOBAL="$dir/myaku, $dir/myaku-studio"
        fi
        break
      fi
    fi
  done

  PATH_LINE="export PATH=\"$INSTALL_DIR/bin:\$PATH\""
  for rc in "$HOME/.zshrc" "$HOME/.bashrc"; do
    if [ -f "$rc" ]; then
      if ! grep -Fq "$INSTALL_DIR/bin" "$rc"; then
        printf '\n# Myaku game engine\n%s\n' "$PATH_LINE" >> "$rc"
      fi
    elif [ "$rc" = "$HOME/.zshrc" ]; then
      printf '# Myaku game engine\n%s\n' "$PATH_LINE" > "$rc"
    fi
  done
fi

touch "$INSTALL_DIR/.myaku-install"
say ""
say "Installed $VER_OUT to $INSTALL_DIR/bin/myaku"
if [ -n "$LINKED_GLOBAL" ]; then
  say "Symlinked at $LINKED_GLOBAL"
fi
say ""
say "Connect your coding agent (choose one):"
say "  Claude Code:  claude mcp add myaku -- \"$INSTALL_DIR/bin/myaku\" mcp --allow-writes"
say "  Codex:        codex mcp add myaku -- \"$INSTALL_DIR/bin/myaku\" mcp --allow-writes"
say "  Cursor:       \"$INSTALL_DIR/bin/myaku\" mcp --print-client-config cursor --allow-writes"
say "  VS Code:      \"$INSTALL_DIR/bin/myaku\" mcp --print-client-config vscode --allow-writes"
if [ -n "$SDK_SLOT" ]; then
  say "  Starter game: myaku new first --template 2d && myaku sdk fetch first && myaku play first --headless --json && myaku play first --frames 3"
  say "  Playable kit: myaku new lantern --template topdown2d && myaku sdk fetch lantern && myaku play lantern"
  say "  Skip 'myaku sdk fetch' once the locked packages are cached."
else
  say "  Starter game: myaku new first --template 2d && myaku play first --headless --json && myaku play first --frames 3"
  say "  Playable kit: myaku new lantern --template topdown2d && myaku play lantern"
fi
say "  Live window:  \"$INSTALL_DIR/bin/myaku\" dev \"$INSTALL_DIR/starter\" --mcp-http --allow-writes"
if [ -x "$INSTALL_DIR/bin/myaku-studio" ]; then
  say "  Myaku Studio: myaku studio"
fi
say ""
say "Open a new terminal (or run: export PATH=\"$INSTALL_DIR/bin:\$PATH\") and run: myaku doctor"
