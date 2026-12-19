#!/usr/bin/env bash
# tools/update-loop-cost.sh — writes an example's costs into examples/<example>/cost.json, run on purpose with the reason
# (AUD-29's Done, step 6; AGENTS.audio.md decisions 90, 98 and 99): examples/loop's, and with `--example sfx`
# examples/sfx's (AUD-30's step 7). The gate never writes it: tools/test.sh runs `<example> cost` from the harness's
# release builds, holds its memory to the record and compares its times with it (tools/loop-cost.mjs). Review the change
# in its diff, then run tools/test.sh, which must pass, before committing.
#
#   tools/update-loop-cost.sh memory "<why>"   # the memory, natively and on wasm, each a pointer width
#   tools/update-loop-cost.sh times "<why>"    # this machine's times, KAMA_AUDIO_MACHINE naming it: 5 runs a leg,
#                                              # natively, on wasm and on wasm at -Oz, on a quiet machine
#   tools/update-loop-cost.sh instructions "<why>"   # the native render's instructions a second of audio on this
#                                              # machine's toolchain, under Valgrind's cachegrind: Linux (AUD-45)
#   tools/update-loop-cost.sh --example sfx <memory|times|instructions> "<why>"   # examples/sfx's, the same way
#
# A raise is never refused, and takes its reason; so does a drop, so the record keeps telling growth. Memory and times
# need emcc and node, as the gate's web legs do (run it from an interactive UCRT64 shell on Windows, bash -lic);
# instructions need valgrind and node. A toolchain no machine here has, CI's Linux job's, is recorded from that job's
# runs, which its gate prints: `node tools/loop-cost.mjs instructions record` with the toolchain and runs it names.
set -euo pipefail
. "$(dirname "$0")/legs.sh"

example=loop
how=tools/update-loop-cost.sh
named=()
if [ "${1:-}" = --example ]; then
    example="${2:-}"
    case "$example" in
        loop|sfx) ;;
        *) echo "update-loop-cost: --example names an example whose costs are recorded: loop or sfx" >&2; exit 1 ;;
    esac
    shift 2
    if [ "$example" != loop ]; then how="tools/update-loop-cost.sh --example $example"; named=(--example "$example"); fi
fi
kind="${1:-}"
why="${2:-}"
case "$kind" in
    memory|times|instructions) ;;
    *) echo "update-loop-cost: name what to record, memory, times or instructions: $how <memory|times|instructions> \"<why>\"" >&2; exit 1 ;;
esac
if [ -z "${why// /}" ]; then
    echo "update-loop-cost: a record takes a written reason: $how $kind \"<why>\"" >&2
    exit 1
fi
if [ "$#" -gt 2 ]; then
    echo "update-loop-cost: the reason is one argument, quoted, and nothing follows it: $how $kind \"<why>\"" >&2
    exit 1
fi
record="$(costRecord "$example")"
buildLeg() { if [ "$example" = sfx ]; then buildSfxLeg "$@"; else buildLoopLeg "$@"; fi; }
if [ "$kind" = times ] && [ -z "${KAMA_AUDIO_MACHINE:-}" ]; then
    echo "update-loop-cost: times are a machine's: name this one in KAMA_AUDIO_MACHINE, as its gate runs will" >&2
    exit 1
fi
version="$("$KAMA" --version | tr -d '\r' | sed 's/^kama //')"
if [ "$kind" = instructions ]; then
    for tool in valgrind node; do
        command -v "$tool" > /dev/null || { echo "update-loop-cost: instructions need $tool on PATH (Valgrind runs on Linux)" >&2; exit 1; }
    done
    "$KAMA" pkg install "examples/$example/kama.json" > /dev/null
    mkdir -p "$OUT"
    buildLeg native release
    runs="$(countRuns "$OUT/$example-native-release/$example$EXE" valgrind "$example")" || { echo "$runs" >&2; echo "update-loop-cost: the count failed" >&2; exit 1; }
    node tools/loop-cost.mjs instructions record ${named[@]+"${named[@]}"} "$record" "$(uname -m)" "$(countCc)" "$(countLibc)" \
        "$(valgrind --version | head -n 1)" "$version" "$why" "$runs"
    exit 0
fi
if ! haveWasm; then
    echo "update-loop-cost: needs emcc and node on PATH (run from an interactive UCRT64 shell, bash -lic)" >&2
    exit 1
fi
"$KAMA" pkg install "examples/$example/kama.json" > /dev/null
mkdir -p "$OUT"

# One `<example> cost` run of a leg's build into <log>, or the build's own words and a failure.
costRun() {   # <native|wasm|wasm-oz> <log>
    case "$1" in
        native) (cd "$OUT/$example-native-release" && "./$example$EXE" cost) ;;
        wasm) (cd "$OUT/$example-wasm-release" && node "$example.js" cost) ;;
        wasm-oz) (cd "$OUT/$example-wasm-oz" && node "$example.js" cost) ;;
    esac 2>&1 | tr -d '\r' > "$2"
    [ "${PIPESTATUS[0]}" = 0 ] || { cat "$2" >&2; echo "update-loop-cost: $example cost failed on the $1 leg" >&2; return 1; }
}

buildLeg native release
buildLeg wasm release
if [ "$kind" = memory ]; then
    for leg in native wasm; do
        costRun "$leg" "$OUT/cost-$example-$leg.log"
        memory="$(costMemory "$OUT/cost-$example-$leg.log" "$example")" || { echo "update-loop-cost: the $leg run said no memory" >&2; exit 1; }
        node tools/loop-cost.mjs memory record ${named[@]+"${named[@]}"} "$record" "$leg" "$version" "$why" $memory
    done
    exit 0
fi

buildWasmOz "$example"
args=()
for leg in native wasm wasm-oz; do
    renders=() decodes=()
    for run in 1 2 3 4 5; do
        costRun "$leg" "$OUT/cost-$example-$leg-$run.log"
        times="$(costTimes "$OUT/cost-$example-$leg-$run.log" "$example")" || { echo "update-loop-cost: the $leg run said no times" >&2; exit 1; }
        read -r render decode <<< "$times"
        renders+=("${render#render=}")
        decodes+=("${decode#decode=}")
    done
    args+=("$leg.render=$(IFS=,; echo "${renders[*]}")" "$leg.decode=$(IFS=,; echo "${decodes[*]}")")
done
node tools/loop-cost.mjs time record ${named[@]+"${named[@]}"} "$record" "$KAMA_AUDIO_MACHINE" "$(machineAbout)" "$version" "$(emccVersion)" "$why" "${args[@]}"
