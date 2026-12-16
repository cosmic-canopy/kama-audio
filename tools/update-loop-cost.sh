#!/usr/bin/env bash
# tools/update-loop-cost.sh — writes examples/loop's costs into examples/loop/cost.json, run on purpose with the reason
# (AUD-29's Done, step 6; AGENTS.audio.md decisions 90, 98 and 99). The gate never writes it: tools/test.sh runs `loop
# cost` from the harness's release builds, holds its memory to the record and compares its times with it
# (tools/loop-cost.mjs). Review the change in its diff, then run tools/test.sh, which must pass, before committing.
#
#   tools/update-loop-cost.sh memory "<why>"   # the memory, natively and on wasm, each a pointer width
#   tools/update-loop-cost.sh times "<why>"    # this machine's times, KAMA_AUDIO_MACHINE naming it: 5 runs a leg,
#                                              # natively, on wasm and on wasm at -Oz, on a quiet machine
#   tools/update-loop-cost.sh instructions "<why>"   # the native render's instructions a second of audio on this
#                                              # machine's toolchain, under Valgrind's cachegrind: Linux (AUD-45)
#
# A raise is never refused, and takes its reason; so does a drop, so the record keeps telling growth. Memory and times
# need emcc and node, as the gate's web legs do (run it from an interactive UCRT64 shell on Windows, bash -lic);
# instructions need valgrind and node. A toolchain no machine here has, CI's Linux job's, is recorded from that job's
# runs, which its gate prints: `node tools/loop-cost.mjs instructions record` with the toolchain and runs it names.
set -euo pipefail
. "$(dirname "$0")/legs.sh"

kind="${1:-}"
why="${2:-}"
case "$kind" in
    memory|times|instructions) ;;
    *) echo "update-loop-cost: name what to record, memory, times or instructions: tools/update-loop-cost.sh <memory|times|instructions> \"<why>\"" >&2; exit 1 ;;
esac
if [ -z "${why// /}" ]; then
    echo "update-loop-cost: a record takes a written reason: tools/update-loop-cost.sh $kind \"<why>\"" >&2
    exit 1
fi
if [ "$kind" = times ] && [ -z "${KAMA_AUDIO_MACHINE:-}" ]; then
    echo "update-loop-cost: times are a machine's: name this one in KAMA_AUDIO_MACHINE, as its gate runs will" >&2
    exit 1
fi
version="$("$KAMA" --version | tr -d '\r' | sed 's/^kama //')"
if [ "$kind" = instructions ]; then
    for tool in valgrind node; do
        command -v "$tool" > /dev/null || { echo "update-loop-cost: instructions need $tool on PATH (Valgrind runs on Linux)" >&2; exit 1; }
    done
    "$KAMA" pkg install examples/loop/kama.json > /dev/null
    mkdir -p "$OUT"
    buildLoopLeg native release
    runs="$(countLoopRuns "$OUT/loop-native-release/loop$EXE" valgrind)" || { echo "$runs" >&2; echo "update-loop-cost: the count failed" >&2; exit 1; }
    node tools/loop-cost.mjs instructions record "$COST_RECORD" "$(uname -m)" "$(countCc)" "$(countLibc)" \
        "$(valgrind --version | head -n 1)" "$version" "$why" "$runs"
    exit 0
fi
if ! haveWasm; then
    echo "update-loop-cost: needs emcc and node on PATH (run from an interactive UCRT64 shell, bash -lic)" >&2
    exit 1
fi
"$KAMA" pkg install examples/loop/kama.json > /dev/null
mkdir -p "$OUT"

# One `loop cost` run of a leg's build into <log>, or the build's own words and a failure.
costRun() {   # <native|wasm|wasm-oz> <log>
    case "$1" in
        native) (cd "$OUT/loop-native-release" && "./loop$EXE" cost) ;;
        wasm) (cd "$OUT/loop-wasm-release" && node loop.js cost) ;;
        wasm-oz) (cd "$OUT/loop-wasm-oz" && node loop.js cost) ;;
    esac 2>&1 | tr -d '\r' > "$2"
    [ "${PIPESTATUS[0]}" = 0 ] || { cat "$2" >&2; echo "update-loop-cost: loop cost failed on the $1 leg" >&2; return 1; }
}

buildLoopLeg native release
buildLoopLeg wasm release
if [ "$kind" = memory ]; then
    for leg in native wasm; do
        costRun "$leg" "$OUT/cost-$leg.log"
        memory="$(costMemory "$OUT/cost-$leg.log")" || { echo "update-loop-cost: the $leg run said no memory" >&2; exit 1; }
        node tools/loop-cost.mjs memory record "$COST_RECORD" "$leg" "$version" "$why" $memory
    done
    exit 0
fi

buildLoopWasmOz
args=()
for leg in native wasm wasm-oz; do
    renders=() decodes=()
    for run in 1 2 3 4 5; do
        costRun "$leg" "$OUT/cost-$leg-$run.log"
        times="$(costTimes "$OUT/cost-$leg-$run.log")" || { echo "update-loop-cost: the $leg run said no times" >&2; exit 1; }
        read -r render decode <<< "$times"
        renders+=("${render#render=}")
        decodes+=("${decode#decode=}")
    done
    args+=("$leg.render=$(IFS=,; echo "${renders[*]}")" "$leg.decode=$(IFS=,; echo "${decodes[*]}")")
done
node tools/loop-cost.mjs time record "$COST_RECORD" "$KAMA_AUDIO_MACHINE" "$(machineAbout)" "$version" "$(emccVersion)" "$why" "${args[@]}"
