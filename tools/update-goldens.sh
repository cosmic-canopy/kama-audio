#!/usr/bin/env bash
# tools/update-goldens.sh — writes the goldens the programs print, run on purpose (decision 27). A program never writes
# one: a render that differs from its golden, or has none, is printed as one line, `golden-hash <test> <hash>`. This runs
# every leg as tools/test.sh does (tools/legs.sh), collects those lines, and writes each to its program's goldens:
#   - the tests program's, to tests/goldens/<test>.hash;
#   - examples/loop's offline run (decisions 88 to 90), to examples/loop/goldens/<test>.hash;
#   - examples/sfx's offline run (AUD-30's step 7), to examples/sfx/goldens/<test>.hash.
# Then review the change in its diff, and run tools/test.sh, which must pass, before committing.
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

# One program's legs collected into `<dir>`: `ran` (<leg>, one a leg that ran), `verdicts` (<leg> ok|FAIL <test>, one a
# golden case's verdict) and `lines` (<leg> <test> <hash>, one a hash printed). `<build>` and `<run>` are its legs.sh
# functions, `<last>` the pattern of its last word on its goldens, and the rest the run's own arguments.
collect() {
    local dir="$1" build="$2" run="$3" last="$4"
    shift 4
    mkdir -p "$dir"
    : > "$dir/ran"
    : > "$dir/verdicts"
    : > "$dir/lines"
    for host in native wasm; do
        for mode in debug release; do
            leg="$host-$mode"
            echo "== $leg"
            if ! "$build" "$host" "$mode"; then
                echo "update-goldens: refused, writing nothing: $leg did not build" >&2
                exit 1
            fi
            # A render that differs fails its run, so the run's status is not this script's.
            "$run" "$host" "$mode" "$@" "$dir/$leg.log" > /dev/null || true
            if ! grep -q "$last" "$dir/$leg.log"; then
                tail -n 5 "$dir/$leg.log"
                echo "update-goldens: refused, writing nothing: $leg did not run to its last word on its goldens" >&2
                exit 1
            fi
            echo "$leg" >> "$dir/ran"
            { grep '^golden-hash ' "$dir/$leg.log" || true; } | sed "s/^golden-hash /$leg /" >> "$dir/lines"
            { grep -E '^(ok   |FAIL )golden [a-z0-9-]+(:|$)' "$dir/$leg.log" || true; } \
                | sed -E "s/^(ok|FAIL) +golden ([a-z0-9-]+).*/$leg \1 \2/" >> "$dir/verdicts"
        done
    done
}

"$KAMA" pkg install tests/kama.json > /dev/null
echo "== the tests program"
collect "$work/tests" buildLeg runLeg '^goldens: [0-9]* declared, [0-9]* matched$'
"$KAMA" pkg install examples/loop/kama.json > /dev/null
echo "== examples/loop, offline"
collect "$work/loop" buildLoopLeg runLoopLeg '^loop: offline, [0-9]* failed$' offline
"$KAMA" pkg install examples/sfx/kama.json > /dev/null
echo "== examples/sfx, offline"
collect "$work/sfx" buildSfxLeg runSfxLeg '^sfx: offline, [0-9]* failed$' offline

refused=0
for program in tests loop sfx; do
    problems="$(tools/goldens-agree.sh "$work/$program" || true)"
    if [ -n "$problems" ]; then
        echo
        echo "update-goldens: refused, writing nothing: the legs of $program disagree:" >&2
        printf '%s\n' "$problems" | sed 's/^/    /' >&2
        refused=1
    fi
done
[ "$refused" = 0 ] || exit 1

echo
wrote=0
for held in "tests tests/goldens" "loop examples/loop/goldens" "sfx examples/sfx/goldens"; do
    program="${held%% *}"
    goldens="${held#* }"
    if [ -s "$work/$program/lines" ]; then
        while read -r test hash; do
            printf '%s\n' "$hash" > "$goldens/$test.hash"
            echo "wrote $goldens/$test.hash"
            wrote=1
        done < <(awk '!seen[$2]++ { print $2, $3 }' "$work/$program/lines")
    fi
done
if [ "$wrote" = 0 ]; then
    echo "update-goldens: every golden matched on every leg; nothing to write"
    exit 0
fi
echo
git status --short -- tests/goldens examples/loop/goldens examples/sfx/goldens
echo
echo "update-goldens: review the change (git diff -- tests/goldens examples/loop/goldens examples/sfx/goldens), then run tools/test.sh"
