# tools/legs.sh — the legs @kama/audio's tests run on, sourced by tools/test.sh and tools/update-goldens.sh, so a golden is
# written from exactly the runs the gate then holds it to: natively and on wasm under node, each debug and release. Every
# leg makes the same samples (the tests set `reproducible-float`, decision 14), so every leg is held to every golden.
#
# kama is $KAMA, or kyoten's pin beside this repository (../kyoten/.kama-pin), never kyoten's tools/kama shim, which reads
# $KAMA itself.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

case "$(uname -s)" in
    MINGW*|MSYS*|CYGWIN*) EXE=.exe ;;
    *) EXE= ;;
esac
if [ -n "${KAMA:-}" ]; then :
elif [ -x "$ROOT/../kyoten/.kama-pin/kama$EXE" ]; then KAMA="$ROOT/../kyoten/.kama-pin/kama$EXE"
elif command -v kama >/dev/null 2>&1; then KAMA=kama
else echo "legs: no kama (set KAMA to kyoten's pin, ../kyoten/.kama-pin/kama)" >&2; exit 1
fi

OUT="$ROOT/tests/out"
mkdir -p "$OUT"

# Whether the wasm legs can run here.
haveWasm() { command -v emcc >/dev/null 2>&1 && command -v node >/dev/null 2>&1; }

# One leg built: `native` or `wasm`, `debug` or `release`.
buildLeg() {
    local host="$1" mode="$2" flags=() to
    [ "$mode" = release ] && flags+=(--release)
    to="$OUT/$host-$mode/audiotests$EXE"
    if [ "$host" = wasm ]; then flags+=(--target WASM); to="$OUT/wasm-$mode/audiotests.js"; fi
    if ! "$KAMA" build tests/kama.json ${flags[@]+"${flags[@]}"} -o "$to" > "$OUT/build-$host-$mode.log" 2>&1; then
        tail -n 20 "$OUT/build-$host-$mode.log"
        return 1
    fi
}

# One leg run: it prints the program's output and keeps it in a log, and its status is the program's. node runs from the
# build's folder, since emscripten's program opens its packed assets (`audiotests.data`) in the working directory.
runLeg() {
    local host="$1" mode="$2" log="$3"
    if [ "$host" = wasm ]; then
        (cd "$OUT/wasm-$mode" && node audiotests.js) 2>&1 | tr -d '\r' | tee "$log"
    else
        "$OUT/native-$mode/audiotests$EXE" 2>&1 | tr -d '\r' | tee "$log"
    fi
}

# examples/loop, the library's own program (AUD-29's Done; AGENTS.audio.md decisions 88 to 90), on the same legs: built
# into $OUT/loop-<host>-<mode>/ with its assets beside it (packed, on the web), and `loop <run>` run there. Its golden is
# examples/loop/goldens/loop.hash, apart from the tests' goldens.
buildLoopLeg() {   # <native|wasm> <debug|release|release-wav-off>: release-wav-off is at --release with AUDIO_WAV off
    local host="$1" mode="$2" flags=() to
    [ "$mode" != debug ] && flags+=(--release)
    [ "$mode" = release-wav-off ] && flags+=(--undefine AUDIO_WAV)
    to="$OUT/loop-$host-$mode/loop$EXE"
    if [ "$host" = wasm ]; then flags+=(--target WASM); to="$OUT/loop-wasm-$mode/loop.js"; fi
    if ! "$KAMA" build examples/loop/kama.json ${flags[@]+"${flags[@]}"} -o "$to" > "$OUT/build-loop-$host-$mode.log" 2>&1; then
        tail -n 20 "$OUT/build-loop-$host-$mode.log"
        return 1
    fi
}

runLoopLeg() {
    local host="$1" mode="$2" run="$3" log="$4"
    if [ "$host" = wasm ]; then
        (cd "$OUT/loop-wasm-$mode" && node loop.js "$run") 2>&1 | tr -d '\r' | tee "$log"
    else
        (cd "$OUT/loop-native-$mode" && "./loop$EXE" "$run") 2>&1 | tr -d '\r' | tee "$log"
    fi
}

# examples/sfx, a scripted scene on the sound tier (AUD-30's step 7; decisions 103 to 111), on the same legs: built into
# $OUT/sfx-<host>-<mode>/ with its assets beside it (packed, on the web), and `sfx <run>` run there. Its golden is
# examples/sfx/goldens/sfx.hash.
buildSfxLeg() {   # <native|wasm> <debug|release>
    local host="$1" mode="$2" flags=() to
    [ "$mode" = release ] && flags+=(--release)
    to="$OUT/sfx-$host-$mode/sfx$EXE"
    if [ "$host" = wasm ]; then flags+=(--target WASM); to="$OUT/sfx-wasm-$mode/sfx.js"; fi
    if ! "$KAMA" build examples/sfx/kama.json ${flags[@]+"${flags[@]}"} -o "$to" > "$OUT/build-sfx-$host-$mode.log" 2>&1; then
        tail -n 20 "$OUT/build-sfx-$host-$mode.log"
        return 1
    fi
}

runSfxLeg() {   # <native|wasm> <debug|release> <run> <log> [<argument>...]
    local host="$1" mode="$2" run="$3" log="$4"
    shift 4
    if [ "$host" = wasm ]; then
        (cd "$OUT/sfx-wasm-$mode" && node sfx.js "$run" "$@") 2>&1 | tr -d '\r' | tee "$log"
    else
        (cd "$OUT/sfx-native-$mode" && "./sfx$EXE" "$run" "$@") 2>&1 | tr -d '\r' | tee "$log"
    fi
}

# An example's player as a player gets it (decisions 90 and 96), examples/loop's and examples/sfx's: built for the web at
# --release with its harness left out (`--select PART=<EXAMPLE>_PLAYER`), on a route, into
# $OUT/<example>-player-web-<route>/, as the player's web runs build it. The page route's worklet instance is built
# first, with none of the example's files (`--select FILES=<EXAMPLE>_NO_FILES`, decision 95), and packed by the page's
# build from examples/<example>/instance/. The loop's `page-no-wav` is its page route's build with AUDIO_WAV off, its
# instance too, its buffer made from the file's samples by the example, so the two page builds say what the WAV decoder
# adds. Its parts are measured at brotli quality 11 and held to examples/<example>/web-size.json (tools/web-size.mjs),
# which tools/update-web-size.sh writes.
emccVersion() { emcc -dumpversion 2>/dev/null | tr -d '\r'; }
webSizeRecord() { echo "examples/$1/web-size.json"; }   # <example>
buildPlayerWeb() {   # <example> <page|page-no-wav|isolated>
    local example="$1" route="$2" to="$OUT/$1-player-web-$2" target=WASM wav=() upper
    upper="$(echo "$example" | tr a-z A-Z)"
    rm -rf "$to"
    [ "$route" = page-no-wav ] && wav=(--undefine AUDIO_WAV)
    if [ "$route" != isolated ]; then
        target=WEB_PAGE
        if ! "$KAMA" build "examples/$example/kama.json" --release --select "PART=${upper}_PLAYER" \
                --select "FILES=${upper}_NO_FILES" ${wav[@]+"${wav[@]}"} --target AUDIO_WORKLET_INSTANCE \
                -o "$to/instance/$example-worklet.js" > "$OUT/build-$example-player-web-$route-instance.log" 2>&1; then
            tail -n 20 "$OUT/build-$example-player-web-$route-instance.log"
            return 1
        fi
        mkdir -p "examples/$example/instance"
        cp "$to/instance/$example-worklet.js" "examples/$example/instance/$example-worklet.js"
    fi
    if ! "$KAMA" build "examples/$example/kama.json" --release --select "PART=${upper}_PLAYER" ${wav[@]+"${wav[@]}"} \
            --target "$target" -o "$to/$example.js" > "$OUT/build-$example-player-web-$route.log" 2>&1; then
        tail -n 20 "$OUT/build-$example-player-web-$route.log"
        return 1
    fi
}
# The build's parts, `<name>=<bytes of brotli>` each, for tools/web-size.mjs: its wasm and its JS, and on the page route
# its worklet's instance.
measurePlayer() {   # <example> <page|page-no-wav|isolated>
    local example="$1" to="$OUT/$1-player-web-$2" names files said sizes i
    names=("$example.wasm" "$example.js")
    files=("$to/$example.wasm" "$to/$example.js")
    if [ "$2" != isolated ]; then
        names+=("$example-worklet.js")
        files+=("$to/instance/$example-worklet.js")
    fi
    said="$(node tools/web-size.mjs measure "${files[@]}" 2>&1)" || { echo "$said"; return 1; }
    read -ra sizes <<< "$said"
    for i in "${!names[@]}"; do printf '%s=%s ' "${names[$i]}" "${sizes[$i]}"; done
}

# An example's costs (decisions 98 and 99): `<example> cost`, the harness's run, prints its render's and its decode's ms of
# one core a second of audio and the memory it draws, the memory held to examples/<example>/cost.json and the times
# compared with it (tools/loop-cost.mjs), which tools/update-loop-cost.sh writes: examples/loop's, its offline context's
# and its buffer's, and examples/sfx's (AUD-30's step 7), its offline context's, its mixer's and its sounds' buffers'.
# `costTimes <log> [<example>]` and `costMemory <log> [<example>]`, the loop's by default, read a run's numbers as the
# tool takes them, or print nothing when the run did not say them.
COST_RECORD="examples/loop/cost.json"
costRecord() { echo "examples/$1/cost.json"; }   # <example>
costTimes() {
    local example="${2:-loop}" render decode
    render="$(sed -n "s/^$example: cost, render: \([0-9.]*\) ms of one core per second of audio, .*/\1/p" "$1")"
    decode="$(sed -n "s/^$example: cost, decode: \([0-9.]*\) ms of one core per second of audio, .*/\1/p" "$1")"
    [ -n "$render" ] && [ -n "$decode" ] && echo "render=$render decode=$decode"
}
costMemory() {
    local context buffer mixer buffers line
    if [ "${2:-loop}" = sfx ]; then
        line="^sfx: cost, memory: \([0-9]*\) bytes drawn by the offline context at the scene's options and \([0-9]*\) by its mixer with the scene's buses, sounds and walker, beside its sounds' buffers' \([0-9]*\) and .*"
        context="$(sed -n "s/$line/\1/p" "$1")"
        mixer="$(sed -n "s/$line/\2/p" "$1")"
        buffers="$(sed -n "s/$line/\3/p" "$1")"
        [ -n "$context" ] && [ -n "$mixer" ] && [ -n "$buffers" ] && echo "context=$context mixer=$mixer buffers=$buffers"
        return
    fi
    context="$(sed -n "s/^loop: cost, memory: \([0-9]*\) bytes drawn by the offline context at the loop's options, beside the buffer's \([0-9]*\) and .*/\1/p" "$1")"
    buffer="$(sed -n "s/^loop: cost, memory: \([0-9]*\) bytes drawn by the offline context at the loop's options, beside the buffer's \([0-9]*\) and .*/\2/p" "$1")"
    [ -n "$context" ] && [ -n "$buffer" ] && echo "context=$context buffer=$buffer"
}
# An example's instructions (AUD-45): `<example> count <n>`, the harness's, renders offline once, and Valgrind's
# cachegrind counts every instruction it executes on a simulated processor, which no load moves. A count at a length and
# one at twice it, three times over: each run's difference over the seconds between them is the render's instructions a
# second of audio, what a run costs once (the program's start, the decode and the context's make) falling out of it.
# examples/loop's `loop count <seconds>` renders the loop for 2 s and 4 s; examples/sfx's `sfx count <times>` renders its
# 3 s scene 2 and 4 times over, 6 s and 12 s. `countInstructions <log>` reads cachegrind's count from a run's log, or
# prints nothing.
countInstructions() { sed -n 's/^==[0-9]*== I *refs: *\([0-9,]*\)$/\1/p' "$1" | tr -d ,; }
# `countRuns <program> <valgrind> [<example>]`, the loop's by default: runs=<n>,<n>,<n>, each run's instructions a second
# of audio, as tools/loop-cost.mjs takes them; or the failing run's last lines, then what went wrong, and a failure. Each
# has the same environment, whatever the shell's: a program's is laid out above its stack, so its length moves the
# buffers there, and on x86-64 glibc's memset of one takes a turn more at one alignment than at another, 7 instructions.
# The same code counted 7 a quantum apart on two of CI's runs (2026-12-27).
countRuns() {
    local program="$1" valgrind="$2" example="${3:-loop}" run n log frames counted at2 at4 runs=() each=48000 what=s
    if [ "$example" = sfx ]; then each=144000; what=times; fi
    for run in 1 2 3; do
        for n in 2 4; do
            log="$OUT/count-$example-$n-$run.log"
            if ! (cd "$(dirname "$program")" && env -i PATH=/usr/bin:/bin "$valgrind" --tool=cachegrind --cache-sim=no --cachegrind-out-file=/dev/null \
                    "./$(basename "$program")" count "$n") > "$log" 2>&1; then
                tail -n 20 "$log"
                echo "its run $run of $n $what failed"
                return 1
            fi
            frames=$((n * each))
            if ! tr -d '\r' < "$log" | grep -qx "$example: count, rendered $frames frames at 48000 Hz offline, once"; then
                tail -n 20 "$log"
                echo "its run $run of $n $what did not say it rendered its $frames frames"
                return 1
            fi
            counted="$(countInstructions "$log")"
            if [ -z "$counted" ]; then
                tail -n 20 "$log"
                echo "its run $run of $n $what printed no count"
                return 1
            fi
            if [ "$n" = 2 ]; then at2="$counted"; else at4="$counted"; fi
        done
        runs+=("$(((at4 - at2) * 48000 / (2 * each)))")
    done
    echo "runs=$(IFS=,; echo "${runs[*]}")"
}
# The toolchain a count is made with, beside the processor's architecture (`uname -m`) and Valgrind's own version: the C
# compiler kama builds with, clang, by its version, and the C library, glibc, by its own. Each prints nothing where it
# cannot tell, which the count's record refuses.
countCc() { clang --version 2>/dev/null | sed -n '1s/.*clang version \([0-9][0-9.]*\).*/clang \1/p'; }
countLibc() { getconf GNU_LIBC_VERSION 2>/dev/null || true; }

# An example's harness at --release optimized for size (-Oz), a size-first program's level, into
# $OUT/<example>-wasm-oz/: its times are recorded beside the compared ones (FEATURES.md § Budget), never compared.
buildWasmOz() {   # <example>
    if ! "$KAMA" build "examples/$1/kama.json" --release --target WASM_SIZE -o "$OUT/$1-wasm-oz/$1.js" \
            > "$OUT/build-$1-wasm-oz.log" 2>&1; then
        tail -n 20 "$OUT/build-$1-wasm-oz.log"
        return 1
    fi
}
# This machine, in a line: its processor and its OS, for its times' record.
machineAbout() {
    local cpu os
    case "$(uname -s)" in
        Darwin) cpu="$(sysctl -n machdep.cpu.brand_string 2>/dev/null)"; os="macOS $(sw_vers -productVersion 2>/dev/null)" ;;
        Linux) cpu="$(sed -n 's/^model name[[:space:]]*: //p' /proc/cpuinfo 2>/dev/null | head -n 1)"; os="Linux $(uname -r)" ;;
        *) cpu="${PROCESSOR_IDENTIFIER:-unknown}"; os="$(uname -s)" ;;
    esac
    echo "${cpu:-unknown}, $(nproc 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null) cores, $os"
}
