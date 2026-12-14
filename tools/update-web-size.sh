#!/usr/bin/env bash
# tools/update-web-size.sh — writes a web route's entry in examples/loop/web-size.json, run on purpose with the reason for
# its new size (AUD-29's Done, step 6; AGENTS.audio.md decisions 90 and 96; from @kama/graphics' own). The gate never
# writes it: tools/test.sh builds examples/loop's player for the web as a player gets it, on each route, measures its parts
# at brotli quality 11 (tools/web-size.mjs), and fails when a route is above its record. This builds and measures the same
# way (tools/legs.sh) and appends the measurement as the route's entry, with the date, the kama it was built with and the
# reason. A raise is never refused, and takes its reason; so does a drop, so the record keeps telling growth. Review the
# change in its diff, then run tools/test.sh, which must pass, before committing.
#
#   tools/update-web-size.sh <page|page-no-wav|isolated> "<why>"
#
# It needs emcc and node, as the gate's web legs do (run it from an interactive UCRT64 shell on Windows, bash -lic).
set -euo pipefail
. "$(dirname "$0")/legs.sh"

route="${1:-}"
why="${2:-}"
case "$route" in
    page|page-no-wav|isolated) ;;
    *) echo "update-web-size: name a build, page, page-no-wav or isolated: tools/update-web-size.sh <route> \"<why>\"" >&2; exit 1 ;;
esac
if [ -z "${why// /}" ]; then
    echo "update-web-size: a record takes a written reason: tools/update-web-size.sh $route \"<why>\"" >&2
    exit 1
fi
if ! haveWasm; then
    echo "update-web-size: needs emcc and node on PATH (run from an interactive UCRT64 shell, bash -lic)" >&2
    exit 1
fi
"$KAMA" pkg install examples/loop/kama.json > /dev/null
buildLoopPlayerWeb "$route"
parts="$(measureLoopPlayer "$route")"
version="$("$KAMA" --version | tr -d '\r' | sed 's/^kama //')"
node tools/web-size.mjs record "$LOOP_RECORD" "$route" "$version" "$(emccVersion)" "$why" $parts
