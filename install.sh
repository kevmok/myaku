#!/bin/sh
# Myaku (脈) installer for macOS Apple Silicon.
# Usage:
#   curl -fsSL https://github.com/kevmok/myaku/releases/latest/download/install.sh | sh
#
# Environment overrides:
#   MYAKU_HOME        Install directory (default: $HOME/.myaku)
#   MYAKU_VERSION     Release tag to install, e.g. v0.2.0 (default: v0.2.0)
#   MYAKU_ARCHIVE_DIR Local directory holding release tarballs + SHA256SUMS.txt (for offline tests)
#   MYAKU_NO_PATH     Set to 1 to skip editing shell rc files
set -eu

REPO="kevmok/myaku"
VERSION="${MYAKU_VERSION:-v0.2.0}"
INSTALL_DIR="${MYAKU_HOME:-$HOME/.myaku}"

say() { printf '%s\n' "$*"; }
die() { printf 'myaku install: %s\n' "$*" >&2; exit 1; }

platform=$(uname -sm 2>/dev/null || echo "unknown")
case "$platform" in
  "Darwin arm64")
    HOST="macos-arm64"
    ;;
  *)
    die "prebuilt binaries are currently available for macOS Apple Silicon (Darwin arm64), found '$platform'. Build from source: https://github.com/$REPO#build-from-source"
    ;;
esac

[ -n "${HOME:-}" ] || die "HOME is not set"

ARCHIVE="myaku-${VERSION}-${HOST}.tar.gz"
TMP_DIR=$(mktemp -d "${TMPDIR:-/tmp}/myaku-install.XXXXXX")
cleanup() { rm -rf "$TMP_DIR"; }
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

mkdir -p "$INSTALL_DIR/bin"
# Stage into INSTALL_DIR atomically per directory so upgrades preserve user files outside bin/starter/skills.
rm -rf "$INSTALL_DIR/.staging"
mkdir -p "$INSTALL_DIR/.staging"
cp -R "$STAGE"/. "$INSTALL_DIR/.staging/"
for sub in bin starter skills; do
  if [ -d "$INSTALL_DIR/.staging/$sub" ]; then
    rm -rf "$INSTALL_DIR/$sub"
    mv "$INSTALL_DIR/.staging/$sub" "$INSTALL_DIR/$sub"
  fi
done
for doc in LICENSE THIRD_PARTY_NOTICES.md README.txt; do
  if [ -f "$INSTALL_DIR/.staging/$doc" ]; then
    mv "$INSTALL_DIR/.staging/$doc" "$INSTALL_DIR/$doc"
  fi
done
rm -rf "$INSTALL_DIR/.staging"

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

VER_OUT=$("$INSTALL_DIR/bin/myaku" --version 2>&1 || true)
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
say "  Live window:  \"$INSTALL_DIR/bin/myaku\" dev \"$INSTALL_DIR/starter\" --mcp-http --allow-writes"
if [ -x "$INSTALL_DIR/bin/myaku-studio" ]; then
  say "  Myaku Studio: \"$INSTALL_DIR/bin/myaku-studio\" --mode scene --scene \"$INSTALL_DIR/starter/scenes/sandbox3d.json\" --mcp-http 127.0.0.1:7788 --token-file /tmp/myaku-studio.token"
fi
say ""
say "Open a new terminal (or run: export PATH=\"$INSTALL_DIR/bin:\$PATH\") and run: myaku --version"
