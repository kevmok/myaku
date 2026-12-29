#!/bin/sh
# Exercise the real installer offline with a disposable home and a shell-script CLI.
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d "${TMPDIR:-/tmp}/myaku-install-test.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home" MYAKU_ARCHIVE_DIR="$tmp" MYAKU_VERSION=v1.2.3 MYAKU_NO_PATH=1
export MYAKU_HOME="$HOME/.local"
archive="myaku-$MYAKU_VERSION-macos-arm64.tar.gz"
mkdir -p "$tmp/myaku/bin" "$tmp/myaku/starter" "$tmp/myaku/skills" "$tmp/myaku/sdk"
printf 'stub SDL3\n' > "$tmp/myaku/bin/libSDL3.0.dylib"

fail() { echo "test_install: $*" >&2; exit 1; }

make_archive() (
  cd "$tmp"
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
done

# Both a legacy install and a marked install missing its CLI can be upgraded.
rm "$MYAKU_HOME/.myaku-install"
sh install.sh > "$tmp/log"
[ -f "$MYAKU_HOME/.myaku-install" ] || fail "legacy upgrade did not add a marker"
rm "$MYAKU_HOME/bin/myaku"
sh install.sh > "$tmp/log"
[ -x "$MYAKU_HOME/bin/myaku" ] || fail "marked install did not restore the CLI"

for sub in starter skills sdk; do
  prefix="$tmp/foreign-$sub"
  mkdir -p "$prefix/$sub"
  echo 'keep me' > "$prefix/$sub/data"
  cp -R "$prefix" "$tmp/before-$sub"
  expect_failure "$prefix" "refusing to replace $prefix/$sub"
  diff -r "$tmp/before-$sub" "$prefix"
done

make_archive <<'STUB'
#!/bin/sh
echo 'myaku 1.2.3'
exit 1
STUB
expect_failure "$tmp/broken" 'myaku --version failed'
[ ! -e "$tmp/broken/.myaku-install" ] || fail "marked a failed install"

make_archive <<'STUB'
#!/bin/sh
echo 'other 1.2.3'
STUB
expect_failure "$tmp/invalid" 'unexpected myaku --version output'
[ ! -e "$tmp/invalid/.myaku-install" ] || fail "marked an invalid install"
echo '[install] PASS: shared prefix, upgrades, foreign directories, unsafe paths and version checks'
