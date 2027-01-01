#!/usr/bin/env bash
# Check an installed executable without finding the checkout's font or shaders.
set -euo pipefail
cli=$1
target=$2
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"

"$cli" hybrid --headless --take hit > hit.txt
"$cli" hybrid --headless --take hit --enter 11 --leave 18 > moved.txt
"$cli" hybrid --headless --take miss > miss.txt
grep -Fq 'cuts=[181, 320]' hit.txt
grep -Fq 'cuts=[192, 323]' moved.txt
grep -Fq 'contacts=1 misses=0 contact_id=123600.0 ' hit.txt
grep -Fq 'contacts=0 misses=1 contact_id=none ' miss.txt
sed 's/ cuts=\[[^]]*\]//' hit.txt > baseline
sed 's/ cuts=\[[^]]*\]//' moved.txt > shifted
cmp baseline shifted
echo "[Causal] Moving both cuts preserved the hit hash and occurrence ID on $target"

case "$target" in
  macos_universal) run=("$cli") ;;
  linux_x86_64) run=(xvfb-run -a env SDL_AUDIODRIVER=dummy "$cli") ;;
  # The hosted Windows runners have no D3D12 device. Test rendering on Thor.
  windows_x86_64) exit 0 ;;
  *) exit 1 ;;
esac
"${run[@]}" hybrid --take hit --audit --width 1280 --height 720 --out hit.json
jq -e '.contacts == 1 and .contact_id == "123600.0" and [.cuts[].tick] == [181,320]
  and all(.cuts[];
    .facing_solid == .facing_drawn and ((.scale_ratio - 1) | fabs) < 0.001
    and (.projected | length) == 7 and all(.projected[]; .error_px <= 1.5)
    and (.rendered | length) == 2 and all(.rendered[]; .error_px <= 3)
    and .silhouette_overlap > 0.78 and .backdrop_changed < 0.03)' hit.json
echo "[Observed] The installed hybrid take matched both blade tips at both cuts on $target"
