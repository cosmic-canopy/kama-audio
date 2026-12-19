#!/usr/bin/env bash
# tools/update-web-size.sh — writes a web route's entry in an example's web-size.json, examples/loop's by default or
# examples/sfx's with `--example sfx`, run on purpose with the reason for its new size (AUD-29's Done, step 6; AUD-30's
# step 7; AGENTS.audio.md decisions 90 and 96; from @kama/graphics' own). The gate never writes it: tools/test.sh builds
# each example's player for the web as a player gets it, on each route, measures its parts at brotli quality 11
# (tools/web-size.mjs), and fails when a route is above its record. This builds and measures the same way (tools/legs.sh)
# and appends the measurement as the route's entry, with the date, the kama it was built with and the reason. A raise is
# never refused, and takes its reason; so does a drop, so the record keeps telling growth. Review the change in its diff,
# then run tools/test.sh, which must pass, before committing.
#
#   tools/update-web-size.sh [--example sfx] <page|page-no-wav|isolated> "<why>"     # sfx's builds: page and isolated
#
# It needs emcc and node, as the gate's web legs do (run it from an interactive UCRT64 shell on Windows, bash -lic).
set -euo pipefail
. "$(dirname "$0")/legs.sh"

example=loop
named=()
if [ "${1:-}" = --example ]; then
    example="${2:-}"
    named=(--example "$example")
    shift 2 || shift $#
fi
route="${1:-}"
why="${2:-}"
case "$example:$route" in
    loop:page|loop:page-no-wav|loop:isolated|sfx:page|sfx:isolated) ;;
    loop:*) echo "update-web-size: name a build, page, page-no-wav or isolated: tools/update-web-size.sh <route> \"<why>\"" >&2; exit 1 ;;
    sfx:*) echo "update-web-size: name a build of sfx's, page or isolated: tools/update-web-size.sh --example sfx <route> \"<why>\"" >&2; exit 1 ;;
    *) echo "update-web-size: name an example, loop or sfx: tools/update-web-size.sh [--example sfx] <route> \"<why>\"" >&2; exit 1 ;;
esac
if [ -z "${why// /}" ]; then
    echo "update-web-size: a record takes a written reason: tools/update-web-size.sh ${named[*]:+${named[*]} }$route \"<why>\"" >&2
    exit 1
fi
if ! haveWasm; then
    echo "update-web-size: needs emcc and node on PATH (run from an interactive UCRT64 shell, bash -lic)" >&2
    exit 1
fi
"$KAMA" pkg install "examples/$example/kama.json" > /dev/null
buildPlayerWeb "$example" "$route"
parts="$(measurePlayer "$example" "$route")"
version="$("$KAMA" --version | tr -d '\r' | sed 's/^kama //')"
node tools/web-size.mjs record ${named[@]+"${named[@]}"} "$(webSizeRecord "$example")" "$route" "$version" "$(emccVersion)" "$why" $parts
