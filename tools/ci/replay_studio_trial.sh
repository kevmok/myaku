#!/usr/bin/env bash
# Replay a trusted studio-trial-<run id> Actions artifact on a second Mac.
# No build, source tree or SDK. The receiving machine needs jq and the macOS tools.
set -euo pipefail
export LC_ALL=C
[[ $# == 1 ]] || { echo "usage: $0 STUDIO_TRIAL_ARTIFACT_DIR" >&2; exit 2; }
artifact=$(cd "$1" && pwd -P)
index="$artifact/trial.json"
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
scratch=$(cd "$scratch" && pwd -P)
jq -e '.schema_version == 1 and .ok and .first_failure == "" and .modes == ["manual","generated"]' "$index" >/dev/null

for mode in manual generated; do
  for name in LICENSE THIRD_PARTY_NOTICES.md assets.mpak heelguard libSDL3.0.dylib; do
    echo "$mode/moved/$name"
  done
  echo "$mode/moved/"
done | sort > "$scratch/expected"
tar -tzf "$artifact/players.tar.gz" | sort > "$scratch/contents"
diff -u "$scratch/expected" "$scratch/contents"
tar -xzf "$artifact/players.tar.gz" -C "$scratch"
mkdir "$scratch/empty"
cd "$scratch/empty"

offline() {
  env -i PATH=/nonexistent /usr/bin/sandbox-exec -p '(version 1)(allow default)(deny network*)' "$@"
}

verify_file() {
  [[ -f $1 && ! -L $1 ]]
  [[ $(shasum -a 256 < "$1" | cut -d' ' -f1) == "$(jq -er --arg key "$2" '.artifacts_sha256[$key]' "$index")" ]]
}

for mode in manual generated; do
  for name in LICENSE THIRD_PARTY_NOTICES.md assets.mpak heelguard libSDL3.0.dylib; do
    verify_file "$scratch/$mode/moved/$name" "$mode/moved/$name"
  done
  player="$scratch/$mode/moved/heelguard"
  verify_file "$artifact/$mode/saved.metrics.json" "$mode/saved.metrics.json"
  for tape in proof late; do
    report="$artifact/$mode/player-$tape.json"
    verify_file "$report" "$mode/player-$tape.json"
    hash=$(jq -er --arg tape "$tape" '.[] | select(.scenario == $tape) | .state_hash' "$artifact/$mode/saved.metrics.json")
    offline "$player" --strict-pak --headless --scenario "$tape" --json > "$scratch/headless"
    cmp "$report" "$scratch/headless"
    offline "$player" --strict-pak --scenario "$tape" --frames 64 2> "$scratch/live"
    grep -Fxq 'myaku-player: presented=64 (frames=64); exiting cleanly' "$scratch/live"
    prefix="myaku-player: replay scenario=$tape ticks=64 state_hash=$hash cues_fired=1 cues_rejected=0 startup_peak=0.0 audio_peak="
    awk -v prefix="$prefix" '
      /^myaku-player: replay / {
        peak=substr($0, length(prefix)+1)
        if (index($0,prefix)!=1 || peak !~ /^[0-9]+([.][0-9]+)?$/ || peak+0 <= 0.001) exit 1
        count++
      }
      END { if (count != 1) exit 1 }
    ' "$scratch/live"
    [[ -z $(ls -A) ]]
    echo "[Observed] $mode/$tape matches the build host"
    cat "$scratch/live"
  done
done
