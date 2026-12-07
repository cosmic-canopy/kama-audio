#!/usr/bin/env bash
# tools/test.sh — @kama/audio's gate, run before every commit:
#   - the feature map and the roadmap held to their rules (tools/check-features.sh, tools/check-roadmap.sh);
#   - `kama check` on the package and on its tests program;
#   - tools/goldens-agree.sh, which tools/update-goldens.sh refuses by, held to crafted records;
#   - the tests program (tests/, one program) built debug and release and run natively;
#   - the tests program built for wasm, debug and release, and run under node;
#   - the real-output leg (decision 61): the native builds run again with KAMA_AUDIO_TESTS=real-output, which opens the
#     machine's default output through MiniaudioDevice and writes silence, held by a guard;
#   - the page JS's names held to the release build (tools/closure-names.mjs);
#   - the browser leg (decision 64): the web device's cases alone, in each browser tools/browsers.mjs names, debug and
#     release, each with `main` on the page and in a worker (decision 63), held to every case they name.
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
# here makes a sound the owner hears or takes the focus: every render is offline or on miniaudio's null device, but for
# the real-output leg, which opens the default output and writes silence to it for a second or two.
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

# Whether this machine has an output, asked of the OS apart from the program, so a listing that wrongly answered none
# cannot excuse a skip: on macOS, system_profiler's default output device. Elsewhere the program's own listing decides.
osHasOutput() {
    case "$(uname -s)" in
        Darwin) [ "$(system_profiler SPAudioDataType 2>/dev/null | grep -c 'Default Output Device: Yes')" -gt 0 ] ;;
        *) return 1 ;;
    esac
}

# The real-output leg (decision 61): each native build again, opening the machine's default output and writing silence.
# It must say it ran wherever an output is listed or the OS has one; a machine with none skips it, and says so.
for mode in debug release; do
    step "real output, native, $mode (silence on the default output)"
    bin="$OUT/native-$mode/audiotests$EXE"
    log="$OUT/run-real-$mode.log"
    if [ ! -x "$bin" ]; then
        echo "FAIL ($mode) no native build to run the real-output leg with"
        failed=1
        continue
    fi
    set +e
    KAMA_AUDIO_TESTS=real-output "$bin" 2>&1 | tr -d '\r' | tee "$log"
    status=${PIPESTATUS[0]}
    set -e
    listed="$(sed -n 's/^real-output: \(-*[0-9]*\) outputs listed$/\1/p' "$log")"
    if [ "$status" != 0 ]; then
        failed=1
    elif grep -q '^real-output: ran$' "$log"; then
        echo "ok   the real-output leg ran, on ${listed} listed output(s) ($mode)"
    elif grep -q '^real-output: skipped, no output$' "$log" && [ "${listed:-0}" -lt 1 ] && ! osHasOutput; then
        echo "skip no output here: the leg listed ${listed:-none}, and the OS reports none ($mode)"
    else
        echo "FAIL ($mode) the real-output leg did not run, where it listed ${listed:-no} output(s) or the OS reports one"
        failed=1
    fi
done

# The page JS held to the release build (kyoten's rendering.md § Decided, 2026-11-17): every name js/kama_audio_web.js
# hands the browser must survive Closure.
step "the page JS's names, held to the release build (tools/closure-names.mjs)"
if [ -f "$OUT/wasm-release/audiotests.js" ] && command -v node >/dev/null 2>&1; then
    node tools/closure-names.mjs js/kama_audio_web.js "$OUT/wasm-release/audiotests.js" || failed=1
else
    echo "skip no release build for the web, or no node"
fi

# The browser leg (decision 64): the web device's cases alone, `-- web-device <kind>`, in each browser tools/browsers.mjs
# names, debug and release, each with `main` on the page and in a worker (decision 63), under `kama run --headless`,
# which isolates a build whose memory is shared and lets a context start with no gesture. `kama run` has no time limit,
# so each run is bounded (perl's alarm: macOS has no `timeout`). A run must say it ran the build and the placement it
# names, and pass every case webdevice_tests.kama names, so a case skipped fails the leg.
#
# The run gets a process group of its own, and the bound ends the whole group, TERM first. `kama run` closes its browser
# on TERM, INT and HUP, but the alarm's own ALRM, or a KILL, ends it outright and leaves the browser behind, and a page
# that hung (a case stuck, a mutation's hang) then spins a core until someone finds it. Two headless Chrome for Testing
# pages from step 2.1's mutation pass were found doing that an hour on (2026-12-06), and a page made to hang, bounded the
# old way, left its browser again; bounded this way, none.
bounded() {
    perl -e '
        my $secs = shift;
        my $pid = fork() // die "bounded: fork: $!\n";
        if ($pid == 0) { setpgrp(0, 0); exec @ARGV or die "bounded: exec: $!\n"; }
        $SIG{ALRM} = sub { kill "TERM", -$pid; sleep 2; kill "KILL", -$pid; waitpid($pid, 0); exit 142; };
        alarm $secs;
        waitpid($pid, 0);
        exit(($? & 127) ? 128 + ($? & 127) : $? >> 8);
    ' 300 "$@"
}
webCases="$(grep -o '"web device: [^"]*"' tests/src/webdevice_tests.kama | sort -u | wc -l | tr -d ' ')"
for mode in debug release; do
    step "the web device's cases, $mode, in each browser (kama run --headless -- web-device)"
    if ! haveWasm; then
        echo "skip no emcc or node on PATH"
        continue
    fi
    if ! browsers="$(node tools/browsers.mjs run 2>/dev/null)"; then
        echo "skip no browser for kama run (Firefox or Chrome for Testing pinned under ~/browsers, Edge or Chrome installed, or KAMA_BROWSER)"
        continue
    fi
    flag=""
    [ "$mode" = release ] && flag="--release"
    while IFS= read -r browser; do
        kind="$(node tools/browsers.mjs kind "$browser" | tr -d '\r')"
        flags=()
        while IFS= read -r f; do [ -n "$f" ] && flags+=("$f"); done < <(node tools/browsers.mjs flags "$browser" | tr -d '\r')
        # Both of decision 63's placements: `main` on the page, and in a worker, a build that spawns (MAIN_IN_WORKER).
        for where in page worker; do
            define=()
            placed="main on the page"
            if [ "$where" = worker ]; then define=(--define MAIN_IN_WORKER); placed="main in a worker"; fi
            log="$OUT/run-web-$kind-$mode-$where.log"
            echo "-- kama run, $browser, $mode, $placed${flags[*]:+ ${flags[*]}} -- web-device $kind"
            set +e
            KAMA_BROWSER="$browser" bounded "$KAMA" run tests/kama.json $flag ${define[@]+"${define[@]}"} --target WASM \
                --headless ${flags[@]+"${flags[@]}"} -- web-device "$kind" 2>&1 | tr -d '\r' | tee "$log"
            status=${PIPESTATUS[0]}
            set -e
            passed="$(grep -c '^ok   web device: ' "$log" || true)"
            if [ "$status" != 0 ]; then
                echo "FAIL the web device's cases in $kind, $mode, $placed: the run's status was $status"
                failed=1
            elif ! grep -q "^web-device: ran, $mode, in $kind, $placed\$" "$log"; then
                echo "FAIL the web device's cases in $kind, $mode: the run never said it ran a $mode build in $kind, $placed"
                failed=1
            elif [ "$passed" != "$webCases" ] || ! grep -q "^web-device: $webCases cases, 0 failed\$" "$log"; then
                echo "FAIL the web device's cases in $kind, $mode, $placed: $passed of the $webCases cases webdevice_tests.kama names passed"
                failed=1
            else
                echo "ok   the web device's $webCases cases in $kind, $mode, $placed"
            fi
        done
    done <<< "$browsers"
done

echo
if [ "$failed" = 0 ]; then echo "test: all passed"; else echo "test: FAILED"; fi
exit "$failed"
