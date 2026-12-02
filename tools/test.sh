#!/usr/bin/env bash
# tools/test.sh — @kama/audio's gate, run before every commit:
#   - the feature map and the roadmap held to their rules (tools/check-features.sh, tools/check-roadmap.sh);
#   - `kama check` on the package and on its tests program;
#   - tools/goldens-agree.sh, which tools/update-goldens.sh refuses by, held to crafted records;
#   - the tests program (tests/, one program) built debug and release and run natively;
#   - the tests program built for wasm, debug and release, and run under node.
#
# Every leg is held to every golden (tests/goldens/<test>.hash, decision 27): it must declare exactly the goldens on disk,
# and match each. The goldens are never written here. A render that differs from its golden, or has none, fails its leg
# and is printed as a `golden-hash` line; tools/update-goldens.sh, run on purpose, writes those.
#
# Every wasm leg runs a debug build and a release build, as every native leg does (kyoten's rendering.md § Decided,
# 2026-11-17, the owner's "(A) Debug + release"): since kama 0.9.966 (KR-289) a wasm release runs Closure over its JS,
# and a program ships that build. A release build's JS that still names emscripten's `ENVIRONMENT_IS_NODE` was not run
# through Closure, and fails; the debug build's must still name it, or the check could no longer tell.
#
#   tools/test.sh
#
# Run it from msys2 UCRT64 on Windows (bash -lic, so emcc and node are on PATH for the wasm leg), or any shell
# elsewhere. Which kama it runs is tools/legs.sh's. Without emcc or node the wasm leg is skipped, and says so. Nothing
# here makes a sound or takes the focus: every render is offline.
set -euo pipefail

. "$(dirname "$0")/legs.sh"
echo "test: $("$KAMA" --version)"

failed=0
rm -f "$OUT"/run-*.log   # this run's logs only, for the goldens' last word below
step() { echo; echo "== $*"; }

step "the feature map"
tools/check-features.sh || failed=1

step "the roadmap"
tools/check-roadmap.sh || failed=1

step "kama check"
"$KAMA" check kama.json || failed=1
"$KAMA" pkg install tests/kama.json > /dev/null
"$KAMA" check tests/kama.json || failed=1

step "update-goldens refuses when the legs disagree (tools/goldens-agree.sh, on crafted records)"
# One case: its name, what goldens-agree.sh must say and its status, then the records (ran, verdicts, lines; \n between).
agreeCase() {
    local name="$1" want="$2" dir="$OUT/agree" got
    rm -rf "$dir"
    mkdir -p "$dir"
    printf '%b' "$3" > "$dir/ran"
    printf '%b' "$4" > "$dir/verdicts"
    printf '%b' "$5" > "$dir/lines"
    got="$(tools/goldens-agree.sh "$dir" 2>&1; echo "exit $?")"
    if [ "$got" = "$want" ]; then
        echo "ok   update-goldens: $name"
    else
        echo "FAIL update-goldens: $name: said '$got', where '$want'"
        failed=1
    fi
}
ran='native-debug\nwasm-release\n'
a64="$(printf 'a%.0s' $(seq 64))"
b64="$(printf 'b%.0s' $(seq 64))"
agreeCase "two legs printing the same hash agree, and it is written" 'exit 0' "$ran" \
    'native-debug FAIL loop\nwasm-release FAIL loop\n' "native-debug loop $a64\nwasm-release loop $a64\n"
agreeCase "legs that all matched agree, and there is nothing to write" 'exit 0' "$ran" \
    'native-debug ok loop\nwasm-release ok loop\n' ''
agreeCase "two legs printing different hashes are refused" \
    $'loop: native-debug and wasm-release printed different hashes\nexit 1' "$ran" \
    'native-debug FAIL loop\nwasm-release FAIL loop\n' "native-debug loop $a64\nwasm-release loop $b64\n"
agreeCase "a hash printed on one leg while another matched the golden is refused" \
    $'loop: wasm-release matched the golden, and native-debug printed a hash\nexit 1' "$ran" \
    'native-debug FAIL loop\nwasm-release ok loop\n' "native-debug loop $a64\n"
agreeCase "a hash printed on one leg while another never reached the case is refused" \
    $'loop: wasm-release ran and printed no hash for it\nexit 1' "$ran" \
    'native-debug FAIL loop\n' "native-debug loop $a64\n"
agreeCase "a line naming no golden's file is refused" \
    $'a line names "../x", not a golden\nexit 1' "$ran" '' "native-debug ../x $a64\n"
agreeCase "a line whose hash is not 64 lowercase hex digits is refused" \
    $'loop: native-debug printed "abc", not a hash\nexit 1' "$ran" '' 'native-debug loop abc\n'

# A leg is held to every golden on disk: the run's last word must count exactly that many declared and matched, and none
# printed, so a run that skipped one, or a golden no case declares any more, fails.
goldensHeld() {
    local log="$1" leg="$2" want printed said
    printed="$(grep -c '^golden-hash ' "$log" || true)"
    said="$(grep '^goldens: ' "$log" || echo 'no goldens line')"
    want="$(find tests/goldens -maxdepth 1 -name '*.hash' | wc -l | tr -d ' ')"
    if [ "$printed" = 0 ] && [ "$want" -gt 0 ] && [ "$said" = "goldens: $want declared, $want matched" ]; then
        echo "ok   every golden tests/goldens/ has, $want, compared and matched ($leg)"
    else
        echo "FAIL ($leg) $said; tests/goldens/ has $want, and $printed hash(es) were printed"
        failed=1
    fi
}

for mode in debug release; do
    step "tests, native, $mode"
    if buildLeg native "$mode"; then
        runLeg native "$mode" "$OUT/run-native-$mode.log" || failed=1
        goldensHeld "$OUT/run-native-$mode.log" "native, $mode"
    else
        failed=1
    fi
done

# Whether Closure ran over a wasm build's JS. emscripten's runtime always declares `ENVIRONMENT_IS_NODE`, and only
# Closure renames it. A release that still names it was never run through Closure (a root manifest's
# `"release": { "closure": false }` would do that), so the leg would test nothing of what a program ships.
# `UTF8ToString`, kyoten's marker, cannot serve here: this program never calls it, so emscripten's own dead-code pass
# drops it from a release built without Closure too.
closured() {
    local js="$1" mode="$2"
    if [ "$mode" = release ]; then
        if grep -q 'ENVIRONMENT_IS_NODE' "$js"; then
            echo "FAIL tests, wasm, release: $js still names ENVIRONMENT_IS_NODE, so Closure never ran over it"
            failed=1
        else
            echo "ok   tests, wasm, release: Closure ran over $js"
        fi
    elif ! grep -q 'ENVIRONMENT_IS_NODE' "$js"; then
        echo "FAIL tests, wasm, debug: $js does not name ENVIRONMENT_IS_NODE, so the release leg's check can no longer tell"
        failed=1
    fi
}

for mode in debug release; do
    step "tests, wasm, $mode, under node"
    if haveWasm; then
        if buildLeg wasm "$mode"; then
            runLeg wasm "$mode" "$OUT/run-wasm-$mode.log" || failed=1
            goldensHeld "$OUT/run-wasm-$mode.log" "wasm, $mode"
            closured "$OUT/wasm-$mode/audiotests.js" "$mode"
        else
            failed=1
        fi
    else
        echo "skip no emcc or node on PATH (run from an interactive UCRT64 shell on Windows, bash -lic)"
    fi
done

echo
if [ "$failed" = 0 ]; then echo "test: all passed"; else echo "test: FAILED"; fi
exit "$failed"
