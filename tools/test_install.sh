#!/bin/sh
# Exercise the real installer offline with a disposable home and a shell-script CLI.
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d "${TMPDIR:-/tmp}/myaku-install-test.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home" MYAKU_ARCHIVE_DIR="$tmp" MYAKU_VERSION=v1.2.3 MYAKU_NO_PATH=1
export MYAKU_HOME="$HOME/.local"
mkdir -p "$tmp/myaku/bin" "$tmp/myaku/starter" "$tmp/myaku/skills" "$tmp/myaku/sdk"
printf 'stub SDL3\n' > "$tmp/myaku/bin/libSDL3.0.dylib"

DIGEST_123="1111111111111111111111111111111111111111111111111111111111111111"
DIGEST_124="2222222222222222222222222222222222222222222222222222222222222222"
SLOT_123="1.2.3-111111111111"
SLOT_124="1.2.4-222222222222"

fail() { echo "test_install: $*" >&2; exit 1; }

write_sdk_manifest() {
  ver="$1"
  dig="$2"
  marker="$3"
  cat > "$tmp/myaku/sdk/sdk-manifest.json" <<EOF
{
  "schema_version": 1,
  "engine_version": "$ver",
  "sdk_id": "myaku-sdk-$ver-macos-arm64",
  "sdk_digest": "$dig"
}
EOF
  printf '%s\n' "$marker" > "$tmp/myaku/sdk/data"
}

make_archive() (
  cd "$tmp"
  archive="myaku-$MYAKU_VERSION-macos-arm64.tar.gz"
  cat > myaku/bin/myaku
  chmod +x myaku/bin/myaku
  tar -czf "$archive" myaku
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$archive" > SHA256SUMS.txt
  else
    shasum -a 256 "$archive" > SHA256SUMS.txt
  fi
)

expect_failure() {
  if MYAKU_HOME="$1" sh install.sh > "$tmp/log" 2>&1; then
    fail "unexpected success for MYAKU_HOME='$1'"
  fi
  grep -Fq "$2" "$tmp/log" || { cat "$tmp/log" >&2; fail "expected '$2'"; }
  if grep -q '^Installed ' "$tmp/log"; then fail "reported success after failure"; fi
}

# Run before creating any archive so even a regressed installer cannot write to /.
expect_failure '' 'MYAKU_HOME must not be empty or /'
expect_failure / 'MYAKU_HOME must not be empty or /'

write_sdk_manifest "1.2.3" "$DIGEST_123" "sdk-123-immutable"
make_archive <<'STUB'
#!/bin/sh
[ "$1" = --version ] || exit 1
echo 'myaku 1.2.3'
STUB

mkdir -p "$MYAKU_HOME/bin" "$MYAKU_HOME/.staging"
echo 'unrelated binary' > "$MYAKU_HOME/bin/uv"
echo 'unrelated data' > "$MYAKU_HOME/.staging/data"
for attempt in 1 2; do
  sh install.sh > "$tmp/log"
  grep -q '^Installed myaku 1\.2\.3 ' "$tmp/log" || fail "install $attempt did not report success"
  [ -f "$MYAKU_HOME/.myaku-install" ] || fail "missing marker"
  [ "$("$MYAKU_HOME/bin/myaku" --version)" = 'myaku 1.2.3' ] || fail "wrong CLI version"
  cmp "$tmp/myaku/bin/libSDL3.0.dylib" "$MYAKU_HOME/bin/libSDL3.0.dylib"
  [ "$(cat "$MYAKU_HOME/bin/uv")" = 'unrelated binary' ] || fail "lost bin/uv"
  [ "$(cat "$MYAKU_HOME/.staging/data")" = 'unrelated data' ] || fail "lost .staging"
  [ ! -e "$HOME/.zshrc" ] || fail "MYAKU_NO_PATH changed shell configuration"
  [ -d "$MYAKU_HOME/sdks/$SLOT_123" ] || fail "missing immutable SDK slot $SLOT_123"
  [ "$(cat "$MYAKU_HOME/sdks/$SLOT_123/data")" = 'sdk-123-immutable' ] || fail "corrupted SDK slot $SLOT_123"
  grep -Fq "\"slot\": \"$SLOT_123\"" "$MYAKU_HOME/sdks/current.json" || fail "current.json did not point to $SLOT_123"
done

# Both a legacy install and a marked install missing its CLI can be upgraded.
rm "$MYAKU_HOME/.myaku-install"
sh install.sh > "$tmp/log"
[ -f "$MYAKU_HOME/.myaku-install" ] || fail "legacy upgrade did not add a marker"
rm "$MYAKU_HOME/bin/myaku"
sh install.sh > "$tmp/log"
[ -x "$MYAKU_HOME/bin/myaku" ] || fail "marked install did not restore the CLI"

for sub in starter skills sdk sdks; do
  prefix="$tmp/foreign-$sub"
  mkdir -p "$prefix/$sub"
  echo 'keep me' > "$prefix/$sub/data"
  cp -R "$prefix" "$tmp/before-$sub"
  expect_failure "$prefix" "refusing to replace $prefix/$sub"
  diff -r "$tmp/before-$sub" "$prefix"
done

# A link into an actual install does not establish ownership of the shared prefix.
prefix="$tmp/shared"
mkdir -p "$prefix/bin" "$prefix/skills"
echo 'keep me' > "$prefix/skills/other.txt"
ln -s "$MYAKU_HOME/bin/myaku" "$prefix/bin/myaku"
cp "$MYAKU_HOME/bin/libSDL3.0.dylib" "$prefix/bin/"
expect_failure "$prefix" "refusing to replace $prefix/skills"
[ "$(readlink "$prefix/bin/myaku")" = "$MYAKU_HOME/bin/myaku" ] || fail "replaced shared CLI link"
[ "$(cat "$prefix/skills/other.txt")" = 'keep me' ] || fail "lost foreign skills"
rm "$prefix/bin/myaku" "$prefix/bin/libSDL3.0.dylib"
cp "$MYAKU_HOME/bin/myaku" "$prefix/bin/"
expect_failure "$prefix" "refusing to replace $prefix/skills"
ln -s "$MYAKU_HOME/bin/libSDL3.0.dylib" "$prefix/bin/libSDL3.0.dylib"
expect_failure "$prefix" "refusing to replace $prefix/skills"

# Neither an unsuccessful version probe nor a mismatched version may publish any files.
for sub in starter skills; do
  echo 'working' > "$MYAKU_HOME/$sub/data"
  echo 'replacement' > "$tmp/myaku/$sub/data"
done
cp -R "$MYAKU_HOME" "$tmp/working"
echo 'replacement SDL3' > "$tmp/myaku/bin/libSDL3.0.dylib"
MYAKU_VERSION=v1.2.4
write_sdk_manifest "1.2.4" "$DIGEST_124" "sdk-124-immutable"
expect_failed_upgrade() {
  expect_failure "$MYAKU_HOME" "$1"
  diff -r "$tmp/working" "$MYAKU_HOME"
  [ "$("$MYAKU_HOME/bin/myaku" --version)" = 'myaku 1.2.3' ] || fail "lost working CLI"
}

make_archive <<'STUB'
#!/bin/sh
echo 'myaku 1.2.4'
exit 1
STUB
expect_failed_upgrade 'myaku --version failed'
expect_failure "$tmp/broken" 'myaku --version failed'
[ ! -e "$tmp/broken/.myaku-install" ] || fail "marked a failed install"

make_archive <<'STUB'
#!/bin/sh
echo 'myaku 1.2.40'
STUB
expect_failed_upgrade 'unexpected myaku --version output'

make_archive <<'STUB'
#!/bin/sh
echo 'other 1.2.3'
STUB
expect_failure "$tmp/invalid" 'unexpected myaku --version output'
[ ! -e "$tmp/invalid/.myaku-install" ] || fail "marked an invalid install"

# Successful upgrade to v1.2.4 installs side-by-side WITHOUT deleting or mutating v1.2.3!
cp -R "$MYAKU_HOME/sdks/$SLOT_123" "$tmp/slot123-before"
make_archive <<'STUB'
#!/bin/sh
[ "$1" = --version ] || exit 1
echo 'myaku 1.2.4'
STUB
sh install.sh > "$tmp/log"
grep -q '^Installed myaku 1\.2\.4 ' "$tmp/log" || fail "side-by-side upgrade failed"
diff -r "$tmp/slot123-before" "$MYAKU_HOME/sdks/$SLOT_123"
[ -d "$MYAKU_HOME/sdks/$SLOT_124" ] || fail "missing new immutable SDK slot $SLOT_124"
[ "$(cat "$MYAKU_HOME/sdks/$SLOT_124/data")" = 'sdk-124-immutable' ] || fail "corrupted SDK slot $SLOT_124"
grep -Fq "\"slot\": \"$SLOT_124\"" "$MYAKU_HOME/sdks/current.json" || fail "current.json did not advance to $SLOT_124"

# Tampered existing immutable slot fails closed on re-install (never silently overwritten).
cp "$MYAKU_HOME/sdks/$SLOT_124/sdk-manifest.json" "$tmp/orig-124-manifest.json"
printf '{"schema_version":1,"engine_version":"1.2.4","sdk_digest":"%s"}\n' "$DIGEST_123" > "$MYAKU_HOME/sdks/$SLOT_124/sdk-manifest.json"
expect_failure "$MYAKU_HOME" 'failed manifest verification; refusing to overwrite'
cp "$tmp/orig-124-manifest.json" "$MYAKU_HOME/sdks/$SLOT_124/sdk-manifest.json"

# Astra M1 / Opus M3: deleted or corrupted file inside existing immutable slot fails closed BEFORE publishing.
cp "$MYAKU_HOME/sdks/$SLOT_124/data" "$tmp/orig-124-data"
rm "$MYAKU_HOME/sdks/$SLOT_124/data"
expect_failure "$MYAKU_HOME" 'failed full integrity check; refusing to overwrite'
cp "$tmp/orig-124-data" "$MYAKU_HOME/sdks/$SLOT_124/data"

# Astra M2: non-regular current.json (e.g. a directory) fails closed BEFORE publishing and leaves no temp file inside.
mv "$MYAKU_HOME/sdks/current.json" "$tmp/orig-current.json"
mkdir "$MYAKU_HOME/sdks/current.json"
expect_failure "$MYAKU_HOME" 'is not a regular file'
[ -z "$(ls -A "$MYAKU_HOME/sdks/current.json")" ] || fail "left temp file inside current.json directory"
rmdir "$MYAKU_HOME/sdks/current.json"
mv "$tmp/orig-current.json" "$MYAKU_HOME/sdks/current.json"

# Opus M2: pre-0.3.12 manifest-less sdk/ tarball still installs cleanly.
rm -rf "$tmp/myaku/sdk"
mkdir -p "$tmp/myaku/sdk"
printf 'legacy-sdk-tree\n' > "$tmp/myaku/sdk/data"
MYAKU_VERSION=v0.3.11
make_archive <<'STUB'
#!/bin/sh
[ "$1" = --version ] || exit 1
echo 'myaku 0.3.11'
STUB
LEGACY_HOME="$tmp/legacy-home"
MYAKU_HOME="$LEGACY_HOME" sh install.sh > "$tmp/log"
grep -q '^Installed myaku 0\.3\.11 ' "$tmp/log" || fail "legacy pre-0.3.12 install failed"
[ "$(cat "$LEGACY_HOME/sdk/data")" = 'legacy-sdk-tree' ] || fail "legacy sdk/ was not installed"

echo '[install] PASS: shared prefix, side-by-side immutable SDKs, upgrades, tamper refusal, pointer checks, legacy rollback, foreign directories, unsafe paths and version checks'
