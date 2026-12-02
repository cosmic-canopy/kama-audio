#!/usr/bin/env bash
# tools/update-goldens.sh — writes the goldens the tests print, run on purpose (decision 27). The tests never write one: a
# render that differs from its golden, or has none, is printed as one line, `golden-hash <test> <hash>`. This runs every
# leg as tools/test.sh does (tools/legs.sh), collects those lines, and writes each to tests/goldens/<test>.hash. Then review
# the change in its diff, and run tools/test.sh, which must pass, before committing.
#
#   tools/update-goldens.sh
#
# It refuses, writing nothing at all:
#   - when a leg is missing (no emcc or node), did not build, or did not run to its last word on its goldens: a golden is
#     the same on every leg, so each must say so;
#   - when the legs disagree: two that printed different hashes for one test, or one that printed a hash while another
#     matched the golden or never reached it (tools/goldens-agree.sh).
set -euo pipefail
. "$(dirname "$0")/legs.sh"

if ! haveWasm; then
    echo "update-goldens: refused, writing nothing: no emcc or node on PATH, and a golden needs every leg" >&2
    exit 1
fi

work="$OUT/update-goldens"
rm -rf "$work"
mkdir -p "$work"
: > "$work/ran"       # <leg>, one a leg that ran
: > "$work/verdicts"  # <leg> ok|FAIL <test>, one a golden case's verdict
: > "$work/lines"     # <leg> <test> <hash>, one a hash printed

"$KAMA" pkg install tests/kama.json > /dev/null
for host in native wasm; do
    for mode in debug release; do
        leg="$host-$mode"
        echo "== $leg"
        if ! buildLeg "$host" "$mode"; then
            echo "update-goldens: refused, writing nothing: $leg did not build" >&2
            exit 1
        fi
        # A render that differs fails its run, so the run's status is not this script's.
        runLeg "$host" "$mode" "$work/$leg.log" > /dev/null || true
        if ! grep -q '^goldens: [0-9]* declared, [0-9]* matched$' "$work/$leg.log"; then
            tail -n 5 "$work/$leg.log"
            echo "update-goldens: refused, writing nothing: $leg did not run to its last word on its goldens" >&2
            exit 1
        fi
        echo "$leg" >> "$work/ran"
        { grep '^golden-hash ' "$work/$leg.log" || true; } | sed "s/^golden-hash /$leg /" >> "$work/lines"
        { grep -E '^(ok   |FAIL )golden [a-z0-9-]+(:|$)' "$work/$leg.log" || true; } \
            | sed -E "s/^(ok|FAIL) +golden ([a-z0-9-]+).*/$leg \1 \2/" >> "$work/verdicts"
    done
done

problems="$(tools/goldens-agree.sh "$work" || true)"
if [ -n "$problems" ]; then
    echo
    echo "update-goldens: refused, writing nothing: the legs disagree:" >&2
    printf '%s\n' "$problems" | sed 's/^/    /' >&2
    exit 1
fi

echo
if [ ! -s "$work/lines" ]; then
    echo "update-goldens: every golden matched on every leg; nothing to write"
    exit 0
fi
awk '!seen[$2]++ { print $2, $3 }' "$work/lines" | while read -r test hash; do
    printf '%s\n' "$hash" > "tests/goldens/$test.hash"
    echo "wrote tests/goldens/$test.hash"
done
echo
git status --short -- tests/goldens
echo
echo "update-goldens: review the change (git diff -- tests/goldens), then run tools/test.sh"
