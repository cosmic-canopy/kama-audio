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
buildLoopLeg() {
    local host="$1" mode="$2" flags=() to
    [ "$mode" = release ] && flags+=(--release)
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
