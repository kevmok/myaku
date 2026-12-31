#!/usr/bin/env bash
# Verify trusted local build output only. Default runs the player and the lab
# audit. Set SNIPER to SteamLinuxRuntime_sniper for a second, container run.
# --structural-only neither executes the depot nor requires Blood or Steam.
set -euo pipefail
export LC_ALL=C
unset LD_LIBRARY_PATH LD_PRELOAD LD_AUDIT LIBRARY_PATH BLOOD_TOOLCHAIN_ACTIVE
die() { echo "verify_steam_deck: $*" >&2; exit 1; }
pending() { echo "[Pending] $*" >&2; exit 77; }
structural=false
if [[ ${1:-} == --structural-only ]]; then structural=true; shift; fi
[[ $# == 1 && -d $1 ]] || die "usage: $0 [--structural-only] DEPOT"
[[ $(uname -sm) == 'Linux x86_64' ]] || pending 'requires Linux x86_64'
depot=$(realpath "$1")
if ! $structural; then
    if [[ -n ${SNIPER:-} ]]; then SNIPER=$(realpath "$SNIPER"); fi
    if [[ -n ${MYAKU_LAB:-} ]]; then MYAKU_LAB=$(realpath "$MYAKU_LAB"); fi
fi
root=$(cd "$(dirname "$0")/../.." && pwd -P)
profile="$root/tools/linux/steam_deck_1280x800.json"
cd "$depot"
# Compare a complete inventory, never follow paths supplied in a checksum file.
python3 - "$profile" "$root" <<'PY'
import json, os, re, subprocess, sys
from pathlib import Path

def require(condition, reason):
    if not condition:
        sys.exit("verify_steam_deck: " + reason)

player = "myaku-player"
sdl = "lib/libSDL3.so.0"
files = {player, sdl, "run.sh", "game.mpak", "depot_manifest.json", "SHA256SUMS.txt"}
require(not Path("lib").is_symlink() and Path("lib").is_dir(), "invalid lib directory")
require({str(p) for p in Path(".").rglob("*")} == files | {"lib"}, "unexpected depot inventory")
for name in files:
    p = Path(name)
    require(not p.is_symlink() and p.is_file() and p.stat().st_size, "invalid file " + name)
require(os.access(player, os.X_OK) and os.access("run.sh", os.X_OK), "missing executable bit")
profile = json.loads(Path(sys.argv[1]).read_text())
manifest = json.loads(Path("depot_manifest.json").read_text())
digest = manifest.get("sdk_digest")
require(digest is None or re.fullmatch(r"sha256:[0-9a-f]{64}", digest), "invalid SDK digest")
require(manifest == dict(launch="run.sh", player=player, pak="game.mpak", sdk_digest=digest,
                         profile=profile), "manifest does not match the target profile")
runtime = profile["runtime"]
require(runtime["codename"] == "sniper" and runtime["app_id"] == 1628350, "unexpected runtime")
if not digest:
    print("[Pending] No sniper SDK image digest recorded.")
ceiling = tuple(map(int, runtime["max_glibc"].split(".")))
for name in (player, sdl):
    def elf(flag):
        return subprocess.check_output(["readelf", "-W", flag, name], text=True)
    header = elf("-h")
    require("ELF64" in header and "Advanced Micro Devices X86-64" in header, "wrong architecture " + name)
    dynamic = elf("-d")
    needed = re.findall(r"\(NEEDED\).*?\[(.*?)\]", dynamic)
    require(all(re.fullmatch(r"[a-zA-Z0-9_.+-]+", dep) for dep in needed), "nonportable NEEDED " + name)
    paths = re.findall(r"\((RPATH|RUNPATH)\).*?\[(.*?)\]", dynamic)
    if name == player:
        require(needed.count(runtime["sdl_soname"]) == 1, "missing portable SDL dependency")
        require(paths == [("RPATH", runtime["rpath"])], "expected only $ORIGIN/lib RPATH")
        require("[Requesting program interpreter: /lib64/ld-linux-x86-64.so.2]" in elf("-l"), "unexpected interpreter")
    else:
        require(not paths and re.findall(r"\(SONAME\).*?\[(.*?)\]", dynamic) == [runtime["sdl_soname"]],
                "unexpected SDL SONAME or search path")
    for version in re.findall(r"Name: GLIBC_([\w.]+)", elf("-V")):
        require(re.fullmatch(r"[0-9.]+", version) and tuple(map(int, version.split("."))) <= ceiling,
                name + " needs GLIBC_" + version + " beyond sniper")

for name in files - {"SHA256SUMS.txt"}:
    data = Path(name).read_bytes()
    require(not re.search(rb"/(?:Users|home|root|build|workspace|opt/homebrew|var/folders)/[^/\x00\s]+/|/\.cache/myaku/|/tmp/[^/\s\x00]+/", data)
            and (sys.argv[2] + "/").encode() not in data, "embedded developer path in " + name)
PY
sha256sum myaku-player lib/libSDL3.so.0 game.mpak run.sh depot_manifest.json |
    cmp -s - SHA256SUMS.txt || die 'checksum inventory mismatch'
echo "[Structural] Exact inventory, SHA-256, GLIBC version ceiling, private SDL SONAME and \$ORIGIN/lib RPATH passed."
echo '[Pending] Physical Deck 1280x800, controller, 60 Hz pacing and ten real sleep/save cycles require hardware. Valve Steam Deck Verified certification is separate.'
if $structural; then exit 0; fi

# Never chmod the source depot. Drop root privileges even in a CI container so
# a successful write into the read-only copy really would fail this check.
work=$(realpath "$(mktemp -d)")
trap 'chmod -R u+w "$work"; rm -rf "$work"' EXIT
stage="$work/readonly depot"
cp -R "$depot" "$stage"
chmod -R a+rX,a-w "$stage"
mkdir "$work/home" "$work/data"
as_user=()
if (( EUID == 0 )); then
    command -v setpriv >/dev/null || pending 'need setpriv for read-only testing as root'
    chmod 711 "$work"
    chown 65534:65534 "$work/home" "$work/data"
    as_user=(setpriv --reuid=65534 --regid=65534 --clear-groups)
fi
clean=("${as_user[@]}" env -i HOME="$work/home" PATH=/usr/bin:/bin LC_ALL=C)
cd "$work"
"${clean[@]}" test ! -w "$stage" || die 'test depot is writable'
"${clean[@]}" test ! -w "$stage/lib" || die 'test lib is writable'
verify_player() {
    local dir=$1
    shift
    local linked
    linked=$("$@" ldd "$dir/myaku-player")
    [[ $linked != *'not found'* && $linked == *"libSDL3.so.0 => $dir/lib/libSDL3.so.0 ("* ]] ||
        die "missing dependency or incorrect SDL resolution: $linked"
    [[ $("$@" "$dir/run.sh" --backend-version) == 3004022 ]] || die 'wrong SDL version'
    "$@" "$dir/run.sh" --verify-assets
    echo "[Observed] Loaded $dir/lib/libSDL3.so.0 (3004022), strict game.mpak accepted."
}
verify_player "$stage" "${clean[@]}" XDG_DATA_HOME="$work/data"
[[ -d $work/data/myaku && ! -e $work/home/.local ]] || die 'wrong XDG directory'
"${clean[@]}" "$stage/run.sh" --verify-assets
[[ -d $work/home/.local/share/myaku ]] || die 'wrong HOME fallback'
# In a second copy substitute only the player to witness the launcher's actual
# working directory and save round-trip. No diagnostic code goes in the depot.
probe="$work/probe"
mkdir "$probe"
cp "$stage/run.sh" "$probe/"
cat > "$probe/myaku-player" <<'PROBE'
#!/bin/sh
set -eu
test "$PWD" = "$XDG_DATA_HOME/myaku"
test "$1" = --strict-pak
test "$2" = --pak
test "$3" = "$(dirname "$0")/game.mpak"
test -z "${LD_LIBRARY_PATH:-}${LD_PRELOAD:-}${LIBRARY_PATH:-}"
if test -f slot; then test "$(cat slot)" = "$4"; else printf '%s' "$4" > slot; fi
PROBE
chmod 555 "$probe/myaku-player"
# Exercise the launcher's own refusal while the probe directory is writable.
if (( EUID == 0 )); then chown 65534:65534 "$probe"; fi
ln -s "$probe" "$work/data/alias"
if "${clean[@]}" XDG_DATA_HOME="$work/data/alias" "$probe/run.sh" invalid 2>/dev/null || [[ -e $probe/myaku ]]; then
    die 'launcher allowed a save path inside the depot'
fi
chmod 555 "$probe"
for _ in 1 2; do
    "${clean[@]}" XDG_DATA_HOME="$work/data" LIBRARY_PATH=/invalid LD_LIBRARY_PATH=/invalid "$probe/run.sh" custom
    "${clean[@]}" "$probe/run.sh" fallback
done
[[ $(cat "$work/data/myaku/slot") == custom && $(cat "$work/home/.local/share/myaku/slot") == fallback ]] ||
    die 'save directories overlap'
(cd "$stage" && sha256sum -c SHA256SUMS.txt >/dev/null)
echo '[Observed] Read-only launch and isolated XDG/HOME round-trips passed with a save probe.'

if [[ -n ${SNIPER:-} ]]; then
    [[ -x $SNIPER/run ]] || pending 'SNIPER/run unavailable'
    # Use the original path, which must be visible inside pressure-vessel.
    verify_player "$depot" "$SNIPER/run" -- env XDG_DATA_HOME="$work/data"
    echo '[Observed] Ran player through the supplied sniper launcher.'
else
    echo '[Pending] Set SNIPER to SteamLinuxRuntime_sniper to exercise the Valve container.'
fi
cd "$root"
if [[ -n ${MYAKU_LAB:-} ]]; then
    lab=("$MYAKU_LAB")
else
    command -v blood >/dev/null || pending 'need Blood or MYAKU_LAB for the 1280x800 audit'
    pin=$(tools/sdl3_pin.sh --env)
    eval "$pin"
    lab=(blood run --frozen apps/lab --)
fi
"${lab[@]}" ui audit --steam-deck | tee "$work/audit.log"
if ! grep -Fq 'ui audit --steam-deck 1280x800' "$work/audit.log" ||
    ! grep -Fq '[PASS] [Observed] ui.gamepad_focus' "$work/audit.log" ||
    ! grep -Eq '^\[Observed\] PASS across [1-9][0-9]* menu views' "$work/audit.log" ||
    ! grep -Eq '^\[Observed\] PASS across [1-9][0-9]* Crypt and Outpost views' "$work/audit.log"; then
    die 'missing Deck UI audit evidence'
fi
