#!/bin/bash
# Renders the outdoor tests in this folder on Metal, with API validation on.
#
#     pkg/draw/metal_tests/run.sh [showcase.png]
#
# The draw package cannot provide platform.SdlGpu, so these tests are a package of their own. The root
# workspace.blood does not list it, which keeps `blood test` from running them. This script lists it
# in a temporary copy of the checkout and tests that. A path as its argument receives the showcase, and
# ONLY=text picks tests by name.
set -euo pipefail
root="$(cd "$(dirname "$0")/../../.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
rsync -a --exclude .git --exclude .blood --exclude .myaku "$root/" "$work/"
sed -i.bak 's|^\( *\)"pkg/draw"$|&\
\1"pkg/draw/metal_tests"|' "$work/workspace.blood"
grep -q '"pkg/draw/metal_tests"' "$work/workspace.blood"
mkdir -p "$work/.myaku/screenshots"
out="${1:+$(cd "$(dirname "$1")" && pwd)/$(basename "$1")}"
cd "$work"
MTL_DEBUG_LAYER=1 blood test --engine native pkg/draw/metal_tests ${ONLY:+-k "$ONLY"}
if [ -n "$out" ]; then cp .myaku/screenshots/wave92a_outdoor_render_qa.png "$out"; fi
