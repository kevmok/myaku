#!/usr/bin/env bash
# Verify only trusted artifacts. --appimage-extract executes the runtime.
set -euo pipefail
export LC_ALL=C
unset LD_LIBRARY_PATH LD_PRELOAD LD_AUDIT LIBRARY_PATH MYAKU_SDL3_CACHE MYAKU_HOME MYAKU_SDK_DIR
here=$(cd "$(dirname "$0")" && pwd -P)
die() { echo "verify_appimage: $*" >&2; exit 1; }
usage() { echo "usage: $0 AppDir|FILE.AppImage | --audit-elf FILE|AppDir"; }

# This same parser gates assembly, extraction, and mutated ELF fixtures.
audit_elf() {
    python3 - "$here/lib_allowlist.txt" "$1" "${2:-appimage}" <<'PY'
import os, re, subprocess, sys
from pathlib import Path

policy, root = map(Path, sys.argv[1:3])
allowed = {s for s in policy.read_text().splitlines() if s and not s.startswith("#")}
apps = {"usr/bin/" + name for name in ("myaku", "myaku-studio", "myaku-player")}
lib = "usr/lib/libSDL3.so.0"
links = {"usr/lib/libSDL3.so": "libSDL3.so.0", ".DirIcon": "myaku.png"}
loader = "/lib64/ld-linux-x86-64.so.2"
depot = sys.argv[3] == "depot"
if depot:
    apps, lib = {"myaku-player"}, "lib/libSDL3.so.0"

def check(path, name):
    def reject(reason):
        sys.exit(f"{path}: {reason}")
    result = subprocess.run([os.getenv("READELF", "readelf"), "-W", "-h", "-l", "-d", str(path.absolute())],
                            capture_output=True, text=True)
    text = result.stdout
    if result.returncode or result.stderr or not re.search(r"Machine:\s+Advanced Micro Devices X86-64", text):
        reject("expected readable x86_64 ELF: " + result.stderr)
    if not re.search(r"Class:\s+ELF64", text) or not re.search(r"Type:\s+(EXEC|DYN)", text):
        reject("wrong ELF class/type")
    interp = re.findall(r"Requesting program interpreter: ([^\]]+)\]", text)
    if (interp and interp != [loader]) or (name in apps and interp != [loader]):
        reject("unexpected PT_INTERP")
    if re.search(r"\((?:FILTER|AUXILIARY|AUDIT|DEPAUDIT)\)", text):
        reject("unsupported ELF loader directive")
    tags = {"NEEDED": [], "RPATH": [], "RUNPATH": [], "SONAME": []}
    for line in text.splitlines():
        tag = re.search(r"\((NEEDED|RPATH|RUNPATH|SONAME)\)", line)
        if tag:
            value = re.search(r"\[([^\[\]]*)\]\s*$", line)
            if not value:
                reject("malformed dynamic tag")
            tags[tag[1]].append(value[1])
    for dep in tags["NEEDED"]:
        if "/" in dep or dep not in allowed:
            reject("forbidden DT_NEEDED " + dep)
    if not tags["NEEDED"]:
        reject("missing dynamic dependencies")
    search = tags["RPATH"] + tags["RUNPATH"]
    if depot and name in apps:
        if tags["RPATH"] != ["$ORIGIN/lib"] or tags["RUNPATH"] or tags["NEEDED"].count("libSDL3.so.0") != 1:
            reject("expected portable SDL and only $ORIGIN/lib RPATH")
        return
    if any(p not in ("$ORIGIN", "$ORIGIN/../lib") for p in search):
        reject("forbidden RPATH/RUNPATH " + repr(search))
    if name in apps and (search != ["$ORIGIN/../lib"] or "libSDL3.so.0" not in tags["NEEDED"]):
        reject("missing portable SDL dependency or search path")
    if name == lib and (interp or search or tags["SONAME"] != ["libSDL3.so.0"]):
        reject("invalid bundled SDL SONAME or search path")

if depot:
    for name in (*apps, lib):
        check(root/name, name)
elif root.is_dir():
    found = set()
    for path in root.rglob("*"):
        name = path.relative_to(root).as_posix()
        if path.is_symlink():
            if links.get(name) != os.readlink(path):
                sys.exit(f"unexpected link: {name}")
        elif path.is_file():
            with path.open("rb") as f:
                if f.read(4) == b"\x7fELF":
                    check(path, name)
                    found.add(name)
        elif not path.is_dir():
            sys.exit(f"unexpected special file: {name}")
    if found != apps | {lib}:
        sys.exit(f"unexpected ELF inventory: {found ^ (apps | {lib})}")
    for name, dest in links.items():
        if not (root/name).is_symlink() or os.readlink(root/name) != dest:
            sys.exit(f"missing link: {name}")
else:
    check(root, "")
print("[Structural] x86_64 ELF loader, dependencies and search paths passed")
PY
}

case ${1:-} in
    -h|--help) usage; exit ;;
    --audit-depot-elf) [[ $# == 2 ]] || die 'expected depot'; audit_elf "$2" depot; exit ;;
    --audit-elf) [[ $# == 2 ]] || die 'expected ELF or AppDir'; audit_elf "$2"; exit ;;
esac
[[ $# == 1 && -e $1 ]] || { usage >&2; exit 2; }
[[ $(uname -sm) == 'Linux x86_64' ]] || die 'requires Linux x86_64'
input=$(realpath "$1")
work=$(realpath "$(mktemp -d)")
trap 'rm -rf "$work"' EXIT
mkdir "$work/home" "$work/empty" "$work/foreign"
app=$work/relocated
name=${input##*/}
target=$name
if [[ -d $input ]]; then target=$name/SHA256SUMS.txt; fi
# Bind the detached checksum to exactly the selected artifact. Never follow
# arbitrary names from a checksum file or extract before verifying the image.
(cd "${input%/*}" && sha256sum -- "$target" | cmp - SHA256SUMS.txt) || die 'detached checksum mismatch'
if [[ -d $input ]]; then
    cp -a "$input" "$app"
else
    (cd "$work" && env -i HOME="$work/home" PATH=/usr/bin:/bin "$input" --appimage-extract >/dev/null)
    mv "$work/squashfs-root" "$app"
fi
audit_elf "$app"
cd "$work/foreign"
run=$app/AppRun
bin=$app/usr/bin
share=$app/usr/share/myaku
sdk=$share/sdk
"$here/../package_dist.sh" --verify-web "$share"
for file in "$run" "$app/myaku.desktop" "$app/myaku.png" "$bin/assets.mpak" "$sdk/sdk.lock" "$share/studio/studio_spirv_manifest.json" \
    "$share/starter/assets/fonts/"{JetBrainsMono-Regular.ttf,OFL.txt}; do
    [[ -s $file ]] || die "missing $file"
done
# Rebuild the entire inventory so an extra file or omitted record also fails.
(cd "$app" && find . -type f ! -path ./SHA256SUMS.txt -print0 | sort -z | xargs -0 sha256sum) |
    cmp - "$app/SHA256SUMS.txt" || die 'payload checksum mismatch'
for notice in LICENSE THIRD_PARTY_NOTICES.md; do
    cmp "$share/notices/$notice" "$sdk/$notice"
done
version=$(python3 - "$sdk" "$app/usr/lib/libSDL3.so.0" <<'PY'
import hashlib, json, re, sys
from pathlib import Path
sdk, sdl = map(Path, sys.argv[1:])
m = json.loads((sdk/"sdk-manifest.json").read_bytes())
if m["host_target"] != "linux-x86_64" or not re.fullmatch("[0-9a-f]{64}", m["sdk_digest"]):
    sys.exit("invalid SDK target or digest")
link, = [l for l in m["target_links"] if l["platform"] == "linux" and l["library"] == "SDL3"]
if link["version"] != "3.4.22" or link["soname"] != sdl.name or link["slice_sha256"] != hashlib.sha256(sdl.read_bytes()).hexdigest():
    sys.exit("SDK does not pin the bundled Linux SDL")
files = {p.relative_to(sdk).as_posix() for p in sdk.rglob("*") if p.is_file()}
files.remove("sdk-manifest.json")
for row in m["files"]:
    name = row["path"]
    if name not in files:
        sys.exit("missing or duplicate SDK file: " + name)
    files.remove(name)
    data = (sdk/name).read_bytes()
    if len(data) != row["bytes"] or hashlib.sha256(data).hexdigest() != row["sha256"]:
        sys.exit("SDK digest mismatch: " + name)
if files:
    sys.exit(f"unexpected SDK files: {files}")
print(m["engine_version"])
PY
)
echo '[Structural] detached and payload SHA-256, SDK file inventory and notices passed'

# Mutate copies only. Require the specific policy diagnostic on each ELF,
# so a missing tool or broken fixture can never count as rejection.
mkdir "$work/bad"
cp "$app/myaku.desktop" "$work/bad/"
grep -F '  ./myaku.desktop' "$app/SHA256SUMS.txt" > "$work/bad/SHA256SUMS.txt"
(
    cd "$work/bad"
    sha256sum --status -c SHA256SUMS.txt
    printf X | dd of=myaku.desktop bs=1 count=1 conv=notrunc status=none
    if sha256sum --status -c SHA256SUMS.txt; then die 'tampered byte accepted'; fi
)
reject_elf() {
    local diagnostic=$1
    shift
    cp "$bin/myaku-player" "$work/bad/elf"
    patchelf "$@" "$work/bad/elf"
    if audit_elf "$work/bad/elf" > "$work/negative" 2>&1; then die "accepted $diagnostic"; fi
    grep -Fq "$diagnostic" "$work/negative" || { cat "$work/negative" >&2; die 'unexpected ELF failure'; }
}
reject_elf 'forbidden DT_NEEDED libunreviewed.so' --add-needed libunreviewed.so
reject_elf 'forbidden DT_NEEDED /home/dev/libSDL3.so.0' --replace-needed libSDL3.so.0 /home/dev/libSDL3.so.0
reject_elf 'forbidden RPATH/RUNPATH' --set-rpath '/home/dev/lib'
echo '[Causal] one-byte change, unapproved library, absolute NEEDED and host RUNPATH rejected'

# No compiler, display, checkout, developer SDL paths or shell search path.
clean=(env -i HOME="$work/home" LC_ALL=C PATH="$work/empty")
for exe in myaku myaku-studio myaku-player; do
    resolved=$("${clean[@]}" /lib64/ld-linux-x86-64.so.2 --list "$bin/$exe" |
        sed -n 's/^[[:space:]]*libSDL3\.so\.0 => \(.*\) (0x[[:xdigit:]]*)$/\1/p')
    [[ $(realpath -e "$resolved") == "$app/usr/lib/libSDL3.so.0" ]] || die "host SDL in $exe"
done
echo '[Causal] all three relocated executables resolve bundled SDL with no loader overrides'
[[ $("${clean[@]}" "$run" --version) == "myaku $version" ]] || die 'CLI version'
[[ $("${clean[@]}" "$run" --studio --version) == "myaku-studio $version" ]] || die 'Studio version'
[[ $("${clean[@]}" "$run" --player --version) == "myaku-player $version" ]] || die 'player version'
[[ $("${clean[@]}" "$run" --player --backend-version) == 3004022 ]] || die 'SDL version'
"${clean[@]}" "$run" --player --strict-pak --verify-assets
rc=0
"${clean[@]}" "$run" doctor --json > "$work/doctor.json" || rc=$?
python3 - "$work/doctor.json" "$rc" "$version" <<'PY'
import json, sys
doc = json.load(open(sys.argv[1]))
checks = {c["category"]: c for c in doc["checks"]}
failed = {c["category"] for c in doc["checks"] if c["status"] == "Fail"}
if (doc["version"] != sys.argv[3] or checks["platform"]["detail"] != "linked SDL 3.4.22"
        or checks["audio"]["status"] != "Ok" or checks["toolchain"]["status"] != "Info"
        or failed - {"gpu"} or doc["passed"] != (not failed) or int(sys.argv[2]) != int(bool(failed))):
    sys.exit(f"unexpected doctor report: {doc}")
if failed:
    print("[Pending] headless doctor GPU probe:", checks["gpu"]["detail"])
PY
"${clean[@]}" "$run" new demo --template toy2d
cmp demo/package.lock "$sdk/sdk.lock"
echo '[Observed] compiler-free CLI, Studio version, player assets, non-GPU doctor checks and new passed'

if ! command -v blood >/dev/null; then
    echo '[Pending] Blood absent, skipped creator compilation and game relocation'
    exit 0
fi
compiler=$(realpath "$(command -v blood)")
if [[ $(BLOOD_TOOLCHAIN=local "$compiler" --version) != 'blood 0.0.30 '* && -x $HOME/.blood/toolchains/v0.0.30/blood ]]; then
    compiler=$HOME/.blood/toolchains/v0.0.30/blood
fi
creator=(env -i HOME="$work/home" LC_ALL=C PATH="${compiler%/*}:/usr/bin:/bin" BLOOD_TOOLCHAIN=local)
"${creator[@]}" "$run" play demo --headless --json > "$work/play.json" ||
    { cat "$work/play.json" >&2; die "offline play failed"; }
# The generated player's --verify-assets creates a GPU device. Prefer a
# private X server. The game environment keeps HOME but drops XAUTHORITY.
display=()
if command -v xvfb-run >/dev/null && command -v xauth >/dev/null; then
    touch "$work/home/.Xauthority"
    display=(xvfb-run -a -f "$work/home/.Xauthority")
elif [[ -n ${DISPLAY:-} ]]; then
    creator+=("DISPLAY=$DISPLAY")
    if command -v xauth >/dev/null; then
        xauth extract "$work/home/.Xauthority" "$DISPLAY"
    fi
elif [[ -n ${WAYLAND_DISPLAY:-} && -n ${XDG_RUNTIME_DIR:-} ]]; then
    creator+=("WAYLAND_DISPLAY=$WAYLAND_DISPLAY" "XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR")
fi
"${creator[@]}" "${display[@]}" "$run" package demo --out "$work/game" --verify --json > "$work/package.json" ||
    { cat "$work/package.json" >&2; die "package verification failed"; }
mv "$work/game" "$work/moved"
cmp "$app/usr/lib/libSDL3.so.0" "$work/moved/libSDL3.so.0"
player=$(python3 - "$work" "$sdk" <<'PY'
import json, sys
from pathlib import Path
work, sdk = map(Path, sys.argv[1:])
receipt = json.loads((work/"package.json").read_bytes())
digest = json.loads((sdk/"sdk-manifest.json").read_bytes())["sdk_digest"]
if not receipt["verified"] or receipt["sdk_digest"] != digest or json.load(open("demo/myaku.toolchain.json"))["sdk_digest"] != digest:
    sys.exit("unverified package or SDK drift")
if Path(receipt["bin_name"]).name != receipt["bin_name"]:
    sys.exit("invalid player path")
print(receipt["bin_name"])
PY
)
# The game bundle is flat. Supply only its own SDL directory,
# as project_build.apply_player_runtime_env does during package --verify.
cd "$work/empty"
audit_elf "$work/moved/$player"
"${clean[@]}" LD_LIBRARY_PATH="$work/moved" "$work/moved/$player" --strict-pak --headless --json > "$work/moved.json"
python3 - "$work" <<'PY'
import json, sys
from pathlib import Path
play, package, moved = [json.loads((Path(sys.argv[1])/f"{name}.json").read_bytes())
                        for name in ("play", "package", "moved")]
for report in (play, moved):
    if not report["passed"] or not report["checkpoint_matched"] or report["state_hash"] != package["state_hash"]:
        sys.exit("headless checkpoint mismatch")
print("[Observed] offline play, verified package and relocated compiler-free player state", moved["state_hash"])
PY
