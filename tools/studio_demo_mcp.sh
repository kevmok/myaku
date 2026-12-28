#!/usr/bin/env bash
# Plays an agent at a running Myaku Studio: seven steps over MCP, then what they cost.
#
#     <studio> --mcp-http 127.0.0.1:7777 --token-file .myaku/token &
#     tools/studio_demo_mcp.sh --url http://127.0.0.1:7777/mcp --token-file .myaku/token
set -euo pipefail
export LC_ALL=C

usage() { echo "usage: tools/studio_demo_mcp.sh --url URL --token-file PATH [--edits 50] [--hz 5]"; }
die() { echo "studio_demo_mcp: $*" >&2; exit 1; }
url=
token_file=
edits=50
hz=5
while (($#)); do
    case "$1" in
        --url|--token-file|--edits|--hz)
            (($# > 1)) || { usage >&2; exit 2; }
            case "$1" in
                --url) url=$2 ;;
                --token-file) token_file=$2 ;;
                --edits) edits=$2 ;;
                --hz) hz=$2 ;;
            esac
            shift 2 ;;
        -h|--help) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
done
[[ -n "$url" && -n "$token_file" ]] || { usage >&2; exit 2; }
# The token opens a server that runs scripts. It goes to this machine and nowhere else.
[[ "$url" =~ ^http://127\.0\.0\.1:[0-9]+/mcp$ ]] || die "--url wants http://127.0.0.1:PORT/mcp"
[[ "$edits" =~ ^[1-9][0-9]*$ && "$edits" -le 1000 ]] || die "--edits wants 1 to 1000"
[[ "$hz" =~ ^[1-9][0-9]*$ && "$hz" -le 60 ]] || die "--hz wants 1 to 60"
[[ -r "$token_file" ]] || die "cannot read $token_file"
token=$(<"$token_file")
[[ "$token" =~ ^[0-9A-Za-z._~+/=-]+$ ]] || die "$token_file holds no token"

times=$(mktemp "${TMPDIR:-/tmp}/myaku-studio-demo.XXXXXX")
trap 'rm -f "$times"' EXIT

# Runs one Lua script and leaves the answer in $answer and its round trip in $rtt, in seconds. The Lua
# holds neither double quotes nor backslashes, so it goes into JSON as it is.
# `-q` skips ~/.curlrc and `--noproxy` any proxy: the token must not leave this machine.
call() {
    local code=$1 reply status
    reply=$(curl -q --noproxy '*' -sS --max-time 40 -w '\n%{http_code} %{time_total}' \
        --config <(printf 'header = "Authorization: Bearer %s"\n' "$token") \
        -H 'Content-Type: application/json' -H 'Accept: application/json, text/event-stream' \
        -d '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"execute","arguments":{"code":"'"$code"'","dry_run":false,"commit":true},"_meta":{"io.modelcontextprotocol/protocolVersion":"2026-07-28","io.modelcontextprotocol/clientCapabilities":{}}}}' \
        "$url") || die "no answer from $url"
    read -r status rtt <<<"${reply##*$'\n'}"
    # A tool answers with JSON inside a JSON string.
    answer=${reply%$'\n'*}
    answer=${answer//\\\"/\"}
    [[ "$status" == 200 ]] || die "HTTP $status: $answer"
    echo "$rtt" >> "$times"
}
has() { [[ "$answer" == *"$1"* ]]; }
commit() {
    call "$1"
    has '"committed":true' || die "not committed: $answer"
}
# The string a script returned.
value() { sed -n 's/.*"value":"\([^"]*\)".*/\1/p' <<<"$answer"; }
# Median and 95th percentile, nearest rank, of the numbers on stdin times $1.
percentiles() {
    sort -n | awk -v k="$1" '{ v[NR] = $1 * k }
        function rank(p, i) { i = int(p * NR); if (i < p * NR) i++; return v[i] }
        END { if (NR) printf "p50 %.1f ms, p95 %.1f ms (n=%d)", rank(0.5), rank(0.95), NR; else printf "not measured" }'
}

echo "1. Read the focus"
call "local f = myaku.studio.focus() local e = myaku.studio.feed({ limit = 1 })[1] return f.mode .. ' ' .. f.scene_path .. ' ' .. (e and e.seq or 0)"
read -r mode scene first <<<"$(value)"
[[ -n "${first:-}" ]] || die "no focus: $answer"
echo "   $mode, $scene, feed at #$first"

echo "2. Move barrel_porch_left $edits times at $hz Hz"
commit "myaku.studio.focus({ mode = 'Scene', selected_entity = 'barrel_porch_left' }) return 'ready'"
: > "$times"
for ((i = 1; i <= edits; i++)); do
    # In front of the cottage, where the scene's camera sees it.
    read -r x z <<<"$(awk -v i="$i" 'BEGIN { a = i * 0.25; printf "%.3f %.3f", -2.1 + 0.6 * sin(a), 0.8 + 0.6 * cos(a) }')"
    commit "return myaku.scene.patch('barrel_porch_left', { x = $x, z = $z })"
    sleep "$(awk -v hz="$hz" -v t="$rtt" 'BEGIN { s = 1 / hz - t; printf "%.4f", (s > 0 ? s : 0) }')"
done
moves=$(percentiles 1000 < "$times")
echo "   last at x $x, z $z"

echo "3. Turn the sun up and warm it"
commit "return myaku.scene.set_light({ id = 'sun', intensity = 9, color = { 1, 0.72, 0.42 } })"

echo "4. A script that fails puts everything back"
call "myaku.scene.patch('barrel_porch_left', { y = 9 }) error('the demo stops here')"
{ has '"committed":false' && has '"rollback_verified":true'; } || die "no verified rollback: $answer"
echo "   rolled back, state hash verified"

echo "5. Change a material and scrub a clip in the Workbench"
commit "myaku.studio.focus({ mode = 'ModelWorkbench' }) local m = myaku.studio.materials()[1] myaku.studio.patch_material(m.slot, { roughness = 0.25, metallic = 0.6 }) return m.name"
echo "   material $(value)"
commit "local c = myaku.studio.model().clips[1] if not c then return 'none' end local s = myaku.studio.clip({ name = c.name, frame = 12 }) return c.name .. ' frame ' .. s.frame"
echo "   clip $(value)"

echo "6. Revert the last change"
commit "for _, e in ipairs(myaku.studio.feed()) do if e.revertible then myaku.studio.revert(e.seq) return '#' .. e.seq .. ' ' .. string.gsub(e.summary, '[^%w%p ]', '') end end return 'nothing'"
[[ "$(value)" == '#'* ]] || die "nothing to revert: $answer"
echo "   $(value)"

echo "7. Read the feed"
call "local n, out = 0, {} for _, e in ipairs(myaku.studio.feed({ limit = 64, since_seq = $first })) do n = n + 1 if e.glass_ms then out[#out + 1] = string.format('%.2f', e.glass_ms) end end return n .. ' ' .. table.concat(out, ' ')"
read -r entries glass <<<"$(value)"
echo "   $entries entries since #$first"
echo
echo "HTTP round trip of a move: $moves"
echo "Request to the frame that shows it, as the Studio observed it (not scan-out): $(tr ' ' '\n' <<<"${glass:-}" | sed '/^$/d' | percentiles 1)"
