#!/usr/bin/env bash
# tools/test.sh — @kama/audio's gate, run before every commit:
#   - the feature map and the roadmap held to their rules (tools/check-features.sh, tools/check-roadmap.sh);
#   - `kama check` on the package and on its tests program;
#   - tools/goldens-agree.sh, which tools/update-goldens.sh refuses by, held to crafted records;
#   - the tests program (tests/, one program) built debug and release and run natively;
#   - the decode's cases again, natively in debug, in the tests program built with AUDIO_WAV off (decision 83);
#   - the tests program built for wasm, debug and release, and run under node;
#   - the real-output leg (decision 61): the native builds run again with KAMA_AUDIO_TESTS=real-output, which opens the
#     machine's default output through MiniaudioDevice and writes silence, held by a guard;
#   - the page route's two builds (decisions 74 and 75), each mode: the program's worklet instance, which must export
#     the far side's entry points and carry none of std::app, then the page's build, which packs it;
#   - the page JS's names held to the release build that carries them (tools/closure-names.mjs): the shared route's
#     library to the shared build's, the page route's to the page's;
#   - tools/stall-watch.sh, held to crafted runs, and tools/firefox-stall.sh, to crafted graph logs;
#   - the browser leg (decision 64): the web device's cases alone, in each browser tools/browsers.mjs names, debug and
#     release, each with `main` on the page and in a worker (decision 63), and its first gesture's unlock (decision 70)
#     in both placements with the browser's own rule put back, and the page route's cases in the build without shared
#     memory (decision 75), held to every case they name; a run that fails keeps its evidence (tools/stall-watch.sh, and
#     Firefox's audio graph log) in tests/out/evidence/. KAMA_BROWSER_LEGS=0 leaves the leg out, saying so, and =1 fails
#     where it would be skipped, as CI's runners differ (kyoten's web-and-native.md § Decided, 2026-12-08), held to
#     crafted cases;
#   - the examples, each rendered offline on every leg and held to its golden, and played live natively on miniaudio's
#     null device, recorded and held to its offline render: examples/loop (decisions 88 to 90), with its costs, its
#     player and its web routes, and examples/sfx (AUD-30's step 7), its live render replayed offline update for update,
#     natively and on the web, on both routes in each browser;
#   - examples/bench, the listening bench (AUD-61), its script of acts held by what is heard after each: offline on every
#     leg, and by its page's own events on both routes in each browser.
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
# the real-output leg, which opens the default output and writes silence to it for a second or two, and examples/loop's
# player, which plays on it at volume 0 for 2.5 s (decision 97).
set -euo pipefail

. "$(dirname "$0")/legs.sh"
echo "test: $("$KAMA" --version)"

failed=0
rm -f "$OUT"/run-*.log   # this run's logs only, for the goldens' last word below
step() { echo; echo "== $*"; }
# A crafted case of the gate's own: its name, what it must say, and what it said.
gateCase() {
    local name="$1" want="$2" got="$3"
    if [ "$got" = "$want" ]; then echo "ok   gate: $name"
    else echo "FAIL gate: $name: said '$got', where '$want'"; failed=1; fi
}
# `fetchCases <fetch-browsers.sh>`: the pinned Firefox never updates itself (KYR-13; kama-graphics bd42661). The script
# writes Firefox's enterprise policy DisableAppUpdate beside a pinned Firefox, fetched or already there, and refuses a
# Firefox there that is no longer the pinned version, read from its own application.ini, as this Windows machine's had
# updated itself (2026-12-09), naming the folder to remove. Held on crafted folders holding the pinned versions in each
# platform's layout (KAMA_BROWSERS_PLATFORM), so nothing is fetched; each browser's program is an empty file, which
# tools/browsers.mjs then names.
fetchCases() {
    local script="$1" root="$ROOT/tests/out/fetch-browsers" chrome firefox policy n=0
    chrome="$(sed -n 's/^CHROME=//p' "$script")"
    firefox="$(sed -n 's/^FIREFOX=//p' "$script")"
    policy='{ "policies": { "DisableAppUpdate": true } }'
    rm -rf "$root"
    # A crafted folder, its Firefox of the version given (the pin's unless one is named), each application.ini as Firefox
    # writes it, the Windows one with CRLF line endings, so its layout's case holds the version read without its CR.
    craft() {
        local d="$1" version="${2:-$firefox}" c="$1/chrome-$chrome" f="$1/firefox-$firefox"
        mkdir -p "$c/chrome-linux64" "$c/chrome-mac-arm64/Google Chrome for Testing.app/Contents/MacOS" "$c/chrome-win64" \
                 "$f/firefox" "$f/Firefox.app/Contents/Resources" "$f/Firefox.app/Contents/MacOS" "$f/core"
        : > "$c/chrome-linux64/chrome"; : > "$c/chrome-win64/chrome.exe"
        : > "$c/chrome-mac-arm64/Google Chrome for Testing.app/Contents/MacOS/Google Chrome for Testing"
        : > "$f/firefox/firefox"; : > "$f/Firefox.app/Contents/MacOS/firefox"; : > "$f/core/firefox.exe"
        printf '[App]\nVendor=Mozilla\nName=Firefox\nVersion=%s\n' "$version" > "$f/firefox/application.ini"
        printf '[App]\nVendor=Mozilla\nName=Firefox\nVersion=%s\n' "$version" > "$f/Firefox.app/Contents/Resources/application.ini"
        printf '[App]\r\nVendor=Mozilla\r\nName=Firefox\r\nVersion=%s\r\n' "$version" > "$f/core/application.ini"
    }
    # What a run on folder <d> as platform <p> says of itself, its exit status, then the policy beside the Firefox in the
    # layout <app>, or "no policy": the folder written as <dir>.
    fetched() {
        local d="$1" p="$2" app="$3" said status=0
        said="$(unset KAMA_BROWSER KAMA_BROWSER_LEGS; KAMA_BROWSERS_INSTALLED=0 KAMA_BROWSERS="$d" KAMA_BROWSERS_PLATFORM="$p" \
                "$script" 2>&1)" || status=$?
        grep '^fetch-browsers: ' <<< "$said" | tr -d '\r' | sed "s|$d|<dir>|g" || true
        echo "exit $status"
        cat "$d/firefox-$firefox/$app/distribution/policies.json" 2>/dev/null || echo "no policy"
    }
    local p app
    for p in Linux:firefox Darwin:Firefox.app/Contents/Resources MINGW64_NT-10.0:core; do
        app="${p#*:}"
        n=$((n + 1)); craft "$root/$n"
        gateCase "fetch-browsers writes Firefox's policy against updating itself beside a pinned Firefox, ${p%%:*}'s layout" \
            "fetch-browsers: Firefox $firefox never updates itself (<dir>/firefox-$firefox/$app/distribution/policies.json)"$'\n'"exit 0"$'\n'"$policy" \
            "$(fetched "$root/$n" "${p%%:*}" "$app")"
    done
    gateCase "fetch-browsers writes nothing beside a Firefox whose policy is there" "exit 0"$'\n'"$policy" \
        "$(fetched "$root/1" Linux firefox)"
    printf '{ "policies": {} }\n' > "$root/1/firefox-$firefox/firefox/distribution/policies.json"
    gateCase "fetch-browsers writes the policy again over one that says otherwise" \
        "fetch-browsers: Firefox $firefox never updates itself (<dir>/firefox-$firefox/firefox/distribution/policies.json)"$'\n'"exit 0"$'\n'"$policy" \
        "$(fetched "$root/1" Linux firefox)"
    n=$((n + 1)); craft "$root/$n" 161.0.1
    gateCase "fetch-browsers refuses a Firefox that updated itself, naming its version and the folder to remove, writing no policy" \
        "fetch-browsers: the Firefox in <dir>/firefox-$firefox is 161.0.1, not the pinned $firefox: it updated itself: remove <dir>/firefox-$firefox and run this again"$'\n'"exit 1"$'\n'"no policy" \
        "$(fetched "$root/$n" Linux firefox)"
    n=$((n + 1)); craft "$root/$n"; rm "$root/$n/firefox-$firefox/firefox/application.ini"
    gateCase "fetch-browsers refuses a Firefox with no application.ini, naming the folder to remove" \
        "fetch-browsers: Firefox $firefox has no <dir>/firefox-$firefox/firefox/application.ini to say its version: remove <dir>/firefox-$firefox and run this again"$'\n'"exit 1"$'\n'"no policy" \
        "$(fetched "$root/$n" Linux firefox)"
    n=$((n + 1)); craft "$root/$n"; : > "$root/$n/firefox-$firefox/firefox/distribution"
    gateCase "fetch-browsers refuses a Firefox whose policy it cannot write, naming the folder to remove" \
        "fetch-browsers: could not write <dir>/firefox-$firefox/firefox/distribution/policies.json, which keeps Firefox $firefox from updating itself: remove <dir>/firefox-$firefox and run this again"$'\n'"exit 1"$'\n'"no policy" \
        "$(fetched "$root/$n" Linux firefox)"
}

step "the feature map"
tools/check-features.sh || failed=1

step "the feature map's guard holds each built row by name and to its example's records (on crafted maps)"
# A crafted repository: a map of three built rows, Gain held by its named cases, Loop points by its golden and WAV by
# what its flag adds, each budget the loop's; and the loop's two records as their tools write them, a reason opening
# brackets it never closes, the page build's entries on two emcc, and the wasm memory's second entry its last.
featureRoot() {
    mkdir -p "$1/tests/src" "$1/tests/goldens" "$1/examples/loop"
    printf '| id | item | why |\n|---|---|---|\n| AUD-29 | the loop | detail |\n' > "$1/ROADMAP.md"
    cat > "$1/FEATURES.md" <<'MAP'
| Example | What it is | Row |
|---|---|---|
| loop | a sample-exact loop | AUD-29 |

| Feature | Web Audio's name | Rungs, cheap to best (needs) | Status | Example | Test | Budget |
|---|---|---|---|---|---|---|
| Gain | `GainNode` | — | built | loop | gain | 123.5 KB · 2.34 MB, the loop's |
| Loop points, exact | `loop` | — | built | loop | loop-exact | 123.5 KB · 2.34 MB, the loop's; its causes, unread |
| WAV | `decodeAudioData` | the file's own rate ✓ · another | partial | loop | decode-wav | 1.6 KB, what WAV adds to the loop's |
MAP
    printf '// an amplifier, the word in a comment\ntally.verdict(name: "gain: a gain carries its input", why: "");\ntally.verdict(name: "decode-wav, AUDIO_WAV off: refused", why: "");\n' > "$1/tests/src/cases.kama"
    : > "$1/tests/goldens/loop-exact.hash"
    cat > "$1/examples/loop/web-size.json" <<'SIZES'
{
  "measures": "the loop's player",
  "builds": {
    "page": {
      "measures": "the page route",
      "history": [
        {
          "emcc": "7.0.4",
          "parts": {
            "loop.wasm": 76470
          },
          "code": 123321,
          "why": "the first, its words opening a { and a [ that nothing closes"
        },
        {
          "emcc": "7.0.3",
          "code": 120049,
          "why": "another machine's"
        },
        {
          "emcc": "7.0.4",
          "code": 123512,
          "why": "the second"
        }
      ]
    },
    "page-no-wav": {
      "history": [
        {
          "emcc": "7.0.4",
          "code": 121907,
          "why": "without the decoder"
        }
      ]
    }
  }
}
SIZES
    cat > "$1/examples/loop/cost.json" <<'COSTS'
{
  "memory": {
    "native": {
      "history": [
        {
          "context": 2394428,
          "why": "native"
        }
      ]
    },
    "wasm": {
      "history": [
        {
          "context": 2300000,
          "why": "the first"
        },
        {
          "context": 2340496,
          "why": "the second"
        }
      ]
    }
  },
  "times": {
    "mac": {
      "history": [
        {
          "legs": {
            "wasm": {
              "render": [
                1.0
              ]
            }
          }
        }
      ]
    }
  }
}
COSTS
}
featureCases=0
# One case: its name, what the guard must say and its status, and a perl edit of one file of the crafted repository
# (`<file> <perl expression>`, or `rm <file>`), made before the guard runs.
featureCase() {
    local name="$1" want="$2" file="$3" edit="$4" dir="$OUT/feature-cases/$featureCases"
    featureCases=$((featureCases + 1))
    rm -rf "$dir"
    featureRoot "$dir"
    if [ "$file" = rm ]; then rm "$dir/$edit"; elif [ -n "$file" ]; then perl -pi -e "$edit" "$dir/$file"; fi
    gateCase "check-features: $name" "$want" "$(tools/check-features.sh "$dir" 2>&1; echo "exit $?")"
}
featureFail() { printf 'check-features: FAIL —\n    line %s\nexit 1' "$1"; }
featureCase "a map whose built rows are held by name and say their records passes" \
    $'check-features: OK (3 features: 2 built, 1 partial, 0 planned; 0 asked for by\n                    no example yet; 1 examples, each scheduled by a row; every test name unique, each built one\n                    held by its golden or its named cases, and its budget by its example\'s records)\nexit 0' "" ""
featureCase "a built row whose test nothing holds fails, naming it" \
    "$(featureFail '7: test "amplifier" is claimed built, and nothing holds it by that name: no golden tests/goldens/amplifier.hash, no case named "amplifier: …"')" \
    FEATURES.md 's/\| gain \|/| amplifier |/'
featureCase "a golden holds its test, and without it the test is held by nothing" \
    "$(featureFail '8: test "loop-exact" is claimed built, and nothing holds it by that name: no golden tests/goldens/loop-exact.hash, no case named "loop-exact: …"')" \
    rm tests/goldens/loop-exact.hash
featureCase "a KB the page build's records do not say fails, naming theirs" \
    "$(featureFail $'7: "Gain" says 123.4 KB, the loop\'s, and examples/loop/web-size.json\'s page build says 120.0 123.5 KB')" \
    FEATURES.md 's/\| 123\.5 KB · 2\.34 MB, the loop.s \|$/| 123.4 KB · 2.34 MB, the loop\x27s |/'
featureCase "the KB is the page build's last entry for its emcc, not an earlier one" \
    "$(featureFail $'7: "Gain" says 123.3 KB, the loop\'s, and examples/loop/web-size.json\'s page build says 120.0 123.5 KB')" \
    FEATURES.md 's/\| 123\.5 KB · 2\.34 MB, the loop.s \|$/| 123.3 KB · 2.34 MB, the loop\x27s |/'
featureCase "an MB that is not the wasm memory's last entry fails, naming it" \
    "$(featureFail $'7: "Gain" says 2.39 MB, the loop\'s, and examples/loop/cost.json\'s wasm memory says 2.34 MB')" \
    FEATURES.md 's/\| 123\.5 KB · 2\.34 MB, the loop.s \|$/| 123.5 KB · 2.39 MB, the loop\x27s |/'
featureCase "an MB that is the wasm memory's first entry fails" \
    "$(featureFail $'7: "Gain" says 2.30 MB, the loop\'s, and examples/loop/cost.json\'s wasm memory says 2.34 MB')" \
    FEATURES.md 's/\| 123\.5 KB · 2\.34 MB, the loop.s \|$/| 123.5 KB · 2.30 MB, the loop\x27s |/'
featureCase "an MB is the context's and the mixer's where the record has a mixer, as sfx's does" \
    "$(printf 'check-features: FAIL —\n    line 7: "Gain" says 2.34 MB, the loop\x27s, and examples/loop/cost.json\x27s wasm memory says 2.36 MB\n    line 8: "Loop points, exact" says 2.34 MB, the loop\x27s, and examples/loop/cost.json\x27s wasm memory says 2.36 MB\nexit 1')" \
    examples/loop/cost.json 's/"context": 2340496,/"context": 2340496,\n          "mixer": 20000,/'
featureCase "a row with no cost record fails, naming it" \
    "$(printf 'check-features: FAIL —\n    line 7: "Gain" shares the loop\x27s measurement, and examples/loop/cost.json does not exist\n    line 8: "Loop points, exact" shares the loop\x27s measurement, and examples/loop/cost.json does not exist\nexit 1')" \
    rm examples/loop/cost.json
featureCase "a row with no web-size record fails, naming it" \
    "$(printf 'check-features: FAIL —\n    line 7: "Gain" shares the loop\x27s measurement, and examples/loop/web-size.json does not exist\n    line 8: "Loop points, exact" shares the loop\x27s measurement, and examples/loop/web-size.json does not exist\n    line 9: "WAV" shares the loop\x27s measurement, and examples/loop/web-size.json does not exist\nexit 1')" \
    rm examples/loop/web-size.json
featureCase "what a flag adds is the page build less the build without it" \
    "$(featureFail $'9: "WAV" says 1.5 KB, what WAV adds to the loop\'s, and the page build less page-no-wav is 1.6 KB')" \
    FEATURES.md 's/\| 1\.6 KB, what WAV/| 1.5 KB, what WAV/'
featureCase "a flag with no build without it fails" \
    "$(featureFail '9: "WAV" says what MP3 adds, and examples/loop/web-size.json has no page-no-mp3 build for an emcc its page build has')" \
    FEATURES.md 's/what WAV adds/what MP3 adds/'
featureCase "a budget of neither form fails, naming both" \
    "$(featureFail $'7: "Gain"\'s budget "123.5 KB, the loop\'s" is neither <n.n> KB · <n.nn> MB, the <example>\'s, nor <n.n> KB, what <flag> adds to the <example>\'s')" \
    FEATURES.md 's/\| 123\.5 KB · 2\.34 MB, the loop.s \|$/| 123.5 KB, the loop\x27s |/'
featureCase "a budget naming another example's measurement fails" \
    "$(featureFail $'7: "Gain"\'s budget is the sfx\'s, where its example is loop')" \
    FEATURES.md 's/\| 123\.5 KB · 2\.34 MB, the loop.s \|$/| 123.5 KB · 2.34 MB, the sfx\x27s |/'

step "the roadmap"
tools/check-roadmap.sh || failed=1

step "kama check"
"$KAMA" check kama.json || failed=1
"$KAMA" pkg install tests/kama.json > /dev/null
"$KAMA" check tests/kama.json || failed=1
"$KAMA" pkg install examples/loop/kama.json > /dev/null
"$KAMA" check examples/loop/kama.json || failed=1
"$KAMA" pkg install examples/sfx/kama.json > /dev/null
"$KAMA" check examples/sfx/kama.json || failed=1
"$KAMA" pkg install examples/bench/kama.json > /dev/null
"$KAMA" check examples/bench/kama.json || failed=1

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

# A run's output on its way to its log, carriage returns dropped, passed on a line at a time, so the log is live for
# tools/stall-watch.sh while the run goes on. `tr -d '\r'` held it until the run ended, as a filter writing to a pipe
# fills a block first, and a run's few lines never fill one: the watcher then saw the first failure with the browser gone.
live() { perl -pe 'BEGIN { $| = 1 } s/\r//g'; }

step "a browser leg's failure keeps its evidence (tools/stall-watch.sh, on crafted runs)"
# Each case: a crafted run, a process group of two `sleep`s standing for a browser, and the watcher beside it, bounded.
# The run's lines reach its log as a leg's do, through `live` and `tee` from a writer that holds the pipe for 4 s, and the
# group ends when the writer does, as a browser ends with its run, so a log that is not live is read with the group gone.
# What it must leave depends on what this machine can list, as tools/stall-watch.sh --lists answers: on macOS every
# process, its threads and a sample of each; on Linux the processes and their threads; elsewhere only when it saw the
# failure, and that it lists none (msys2's pgrep, on CI's Windows runner, had the cases expect a list it never makes).
watched="$OUT/watched"
watchCase() {   # <name> <lines for the log> <whether the group is gone before the FAIL line>
    local name="$1" lines="$2" gone="$3" dir="$watched/ev" log="$watched/run.log" group pids want got watcher writer
    rm -rf "$watched"
    mkdir -p "$dir"
    : > "$log"
    group="$(perl -e 'my $p = fork() // die; if ($p == 0) { setpgrp(0, 0); open STDOUT, ">", "/dev/null"; exec "sh", "-c", "sleep 30 & sleep 30"; } print $p;')"
    echo "$group" > "$dir/group"
    sleep 0.5
    pids="$(pgrep -g "$group" 2>/dev/null | sort | tr '\n' ' ' || true)"
    if [ "$gone" = gone ]; then kill -KILL -- "-$group" 2>/dev/null || true; sleep 0.3; fi
    perl -e 'alarm 20; exec @ARGV or die "stall-watch: $!\n"' tools/stall-watch.sh "$log" "$dir/group" "$dir" &
    watcher=$!
    sleep 0.5
    { printf '%b' "$lines"; sleep 4; kill -KILL -- "-$group" 2>/dev/null || true; } | live | tee "$log" > /dev/null &
    writer=$!
    # A failure ends the watcher by itself, once what it took is written, so what it leaves is listed the moment it ends;
    # only a run with none needs the gate's end mark.
    got=0
    case "$lines" in
        *FAIL*) wait "$watcher" || got=$?; ls "$dir" > "$watched/at-end"; wait "$writer" || true ;;
        *) wait "$writer" || true; touch "$dir/end"; wait "$watcher" || got=$? ;;
    esac
    kill -KILL -- "-$group" 2>/dev/null || true
    if [ "$got" != 0 ]; then echo "FAIL stall-watch: $name: it ended $got"; failed=1; return; fi
    got=""
    case "$lines" in
        *FAIL*)
            grep -q "^seen .* FAIL web device: stuck$" "$dir/seen.txt" 2>/dev/null || got="it recorded no seen.txt naming the first FAIL line"
            if [ -z "$got" ] && [ "$gone" != gone ] && tools/stall-watch.sh --lists; then
                for p in $pids; do
                    grep -q "^ *$p " "$dir/processes.txt" 2>/dev/null || got="processes.txt lists no $p"
                    [ -s "$dir/threads-$p.txt" ] || got="${got:-no threads-$p.txt}"
                    if [ "$(uname -s)" = Darwin ]; then
                        grep -qx "sample-$p.txt" "$watched/at-end" || got="${got:-no sample-$p.txt when it ended}"
                        grep -q "^Analysis of sampling" "$dir/sample-$p.txt" 2>/dev/null || got="${got:-no sample-$p.txt}"
                    fi
                done
                [ -n "$pids" ] || got="the crafted group had no processes"
            fi
            if [ -z "$got" ] && [ "$gone" = gone ] && tools/stall-watch.sh --lists; then
                grep -q "^the run's group had gone" "$dir/seen.txt" 2>/dev/null || got="seen.txt does not say the group had gone"
            fi
            if [ -z "$got" ] && ! tools/stall-watch.sh --lists; then
                grep -q "^no process listing on " "$dir/seen.txt" 2>/dev/null || got="seen.txt does not say this machine lists no processes"
            fi ;;
        *)
            want="end group"
            got="$(ls "$dir" | sort | tr '\n' ' ' | sed 's/ $//')"
            [ "$got" = "$want" ] && got="" || got="it left '$got', where only '$want' was due" ;;
    esac
    if [ -z "$got" ]; then echo "ok   stall-watch: $name"; else echo "FAIL stall-watch: $name: $got"; failed=1; fi
}
watchCase "a run whose first case fails while its browser lives keeps its processes, their threads and their samples" \
    'ok   web device: one\nFAIL web device: stuck\nFAIL web device: later\n' lives
watchCase "a run that fails after its browser has gone records when, and that it had gone" \
    'FAIL web device: stuck\n' gone
watchCase "a run with no failure leaves nothing" 'ok   web device: one\nweb-device: 1 cases, 0 failed\n' lives
rm -rf "$watched"
# Which machines it lists a run's processes on (tools/stall-watch.sh --lists), the rule the cases above ask: macOS and
# Linux, with pgrep, and no other, though msys2 may have pgrep (CI's Windows runner has), as its ps sees msys2's own
# processes, never a browser. Asked of each with uname answering for it, as a crafted `uname` first on PATH.
shim="$OUT/uname-shim"
mkdir -p "$shim"
printf '#!/bin/sh\nif [ "$1" = -s ]; then echo "$KAMA_AUDIO_UNAME"; else exec %s "$@"; fi\n' "$(command -v uname)" > "$shim/uname"
chmod +x "$shim/uname"
listed=""
want=""
pg=no
command -v pgrep > /dev/null 2>&1 && pg=yes
for os in Darwin Linux MINGW64_NT-10.0-26100 MSYS_NT-10.0-26100 CYGWIN_NT-10.0-26100; do
    said=no
    PATH="$shim:$PATH" KAMA_AUDIO_UNAME="$os" tools/stall-watch.sh --lists && said=yes
    listed+="$os $said; "
    case "$os" in Darwin|Linux) want+="$os $pg; " ;; *) want+="$os no; " ;; esac
done
gateCase "stall-watch lists a run's processes on macOS and Linux, with pgrep, and on no other machine" "$want" "$listed"

step "a failed Firefox run that is Firefox's own fault is named (tools/firefox-stall.sh, on crafted graph logs)"
# Each case: an evidence folder holding crafted graph logs, lines as Firefox writes them (MOZ_LOG's MediaTrackGraph), and
# what firefox-stall.sh must answer: its exit status, and whether it names the fault.
stallCase() {   # <name> <want: 0 named, 1 not> then pairs of <file> <lines>
    local name="$1" want="$2" dir="$OUT/stalled" got said
    shift 2
    rm -rf "$dir"
    mkdir -p "$dir"
    while [ "$#" -ge 2 ]; do printf '%b' "$2" > "$dir/$1"; shift 2; done
    got=0
    said="$(tools/firefox-stall.sh "$dir" 2>&1)" || got=$?
    if [ "$got" != "$want" ]; then
        echo "FAIL firefox-stall: $name: it answered $got ('$said'), where $want was due"; failed=1
    elif [ "$want" = 0 ] && ! printf '%s' "$said" | grep -q "^Firefox's own fault: the page's audio driver started and never called back"; then
        echo "FAIL firefox-stall: $name: it said '$said'"; failed=1
    elif [ "$want" = 1 ] && [ -n "$said" ]; then
        echo "FAIL firefox-stall: $name: it said '$said', where nothing was due"; failed=1
    else
        echo "ok   firefox-stall: $name"
    fi
}
up='2026-12-07 18:17:30.767186 UTC - [Child 7712: Main Thread]: D/MediaTrackGraph Starting up MediaTrackGraph 0x105dc1c00 for window 0x300000002\n'
began='2026-12-07 18:17:30.838404 UTC - [Child 7712: CubebOperation #1]: D/MediaTrackGraph 0x105dc1c20: AudioCallbackDriver started.\n'
fell='2026-12-07 18:17:30.840000 UTC - [Child 7712: AudioIPC Client Callback]: D/MediaTrackGraph 0x105dc1c20: AudioCallbackDriver 0x105bac0a0 Fallback driver has stopped.\n'
stallCase "a page whose audio driver started and never called back is named" 0 graph.child-6.moz_log "$up$began"
stallCase "a page whose driver started and called back is not" 1 graph.child-6.moz_log "$up$began$fell"
stallCase "a page whose driver never started is not: another fault" 1 graph.child-6.moz_log "$up"
stallCase "a log with no page's graph in it is not, though a driver started there" 1 graph.child-2.moz_log "$began"
stallCase "the page's log is found among the run's others" 0 graph.moz_log '' graph.child-1.moz_log '' \
    graph.child-6.moz_log "$up$began"
stallCase "a run with no graph log, another browser's, is not" 1
rm -rf "$OUT/stalled"

# examples/loop's WAV (decision 88): 1 s of the first golden's seeded noise, stereo, 16-bit, 48 kHz, written once by the
# example's script and committed. The file must be the one the script writes, and the script refuses a fixture in which a
# frame equals the one after it, the last and the first among them, so a seam bug in the loop changes a frame. Held to
# crafted copies of the file, each with one change.
step "examples/loop's WAV is its script's (examples/loop/tools/make-wav.mjs, on the file and crafted copies)"
if command -v node >/dev/null 2>&1; then
    wav=examples/loop/assets/loop.wav
    node examples/loop/tools/make-wav.mjs check "$wav" || failed=1
    crafted="$OUT/wav-cases"
    rm -rf "$crafted"
    mkdir -p "$crafted"
    wavCases=0
    # One case: its name, what the check must say, and a node statement changing the copy's bytes `b` (a Buffer; frame f's
    # left sample is at 44 + 4f). Each refusal exits 1. The check runs in the copies' folder on the copy's bare name, which
    # its message names: on Windows msys hands node an absolute path converted (/d/a/... as D:/a/...), so a message naming
    # one would differ by host.
    wavCase() {
        local name="$1" want="$2" change="$3" copy got
        wavCases=$((wavCases + 1))
        copy="$wavCases.wav"
        if ! node -e "const fs = require('fs'); let b = fs.readFileSync(process.argv[1]); $change; fs.writeFileSync(process.argv[2], b);" \
            "$wav" "$crafted/$copy"; then
            echo "FAIL gate: make-wav: $name: the copy could not be made"
            failed=1
            return
        fi
        got="$(cd "$crafted" && node "$ROOT/examples/loop/tools/make-wav.mjs" check "$copy" 2>&1; echo "exit $?")"
        gateCase "make-wav: $name" "FAIL loop.wav: $copy: $want"$'\n'"exit 1" "$got"
    }
    wavCase "a frame equal to the one after it is refused, naming both" \
        "frames 999 and 1000 are equal, so a seam there would not show" \
        "b.copy(b, 44 + 4 * 1000, 44 + 4 * 999, 44 + 4 * 1000)"
    wavCase "the last frame equal to the first is refused: the loop's own seam" \
        "frames 47999 and 0 are equal, so a seam there would not show" \
        "b.copy(b, 44 + 4 * 47999, 44, 48)"
    wavCase "one sample changed is refused as not the script's, naming its byte" \
        "it is not the fixture its script writes, its first difference at byte 80044" \
        "b[80044] ^= 1"
    wavCase "another rate is refused as not the fixture's format, naming its byte" \
        "its header is not 48,000 Hz stereo 16-bit PCM's with 192,000 bytes of data, its first difference at byte 24" \
        "b.writeUInt32LE(44100, 24)"
    wavCase "a short file is refused for its length" \
        "it is 192,040 bytes, where the fixture is 192,044" \
        "b = b.subarray(0, b.length - 4)"
    rm -rf "$crafted"
else
    echo "FAIL no node on PATH, which examples/loop's WAV check needs"
    failed=1
fi

# examples/sfx's sounds (AUD-30's step 7): six mono WAVs, written once by the example's script and committed. Each must
# be the one the script writes. Held to crafted copies of the folder, each with one change; the check runs in the copy
# on its bare name, so its message names each file alone, the same on every host.
step "examples/sfx's sounds are their script's (examples/sfx/tools/make-wavs.mjs, on the files and crafted copies)"
if command -v node >/dev/null 2>&1; then
    node examples/sfx/tools/make-wavs.mjs check examples/sfx/assets || failed=1
    crafted="$OUT/sfx-wav-cases"
    # One case: its name, what the check must say, the file changed, and a node statement changing its bytes `b` (a
    # Buffer), or `rm` for none. Each refusal exits 1.
    sfxWavCase() {
        local name="$1" want="$2" file="$3" change="$4" got
        rm -rf "$crafted"
        mkdir -p "$crafted"
        cp examples/sfx/assets/*.wav "$crafted/"
        if [ "$change" = rm ]; then
            rm "$crafted/$file"
        elif ! node -e "const fs = require('fs'); let b = fs.readFileSync(process.argv[1]); $change; fs.writeFileSync(process.argv[1], b);" \
            "$crafted/$file"; then
            echo "FAIL gate: make-wavs: $name: the copy could not be made"
            failed=1
            return
        fi
        got="$(cd "$crafted" && node "$ROOT/examples/sfx/tools/make-wavs.mjs" check . 2>&1; echo "exit $?")"
        gateCase "make-wavs: $name" "FAIL sfx's sounds: $want"$'\n'"exit 1" "$got"
    }
    sfxWavCase "one sample changed is refused, naming its file and byte" \
        "shot-2.wav is not the file its script writes, its first difference at byte 1044" shot-2.wav "b[1044] ^= 1"
    sfxWavCase "a short file is refused for its length" \
        "step-3.wav is 11,562 bytes, where its script writes 11,564" step-3.wav "b = b.subarray(0, b.length - 2)"
    sfxWavCase "a file missing is refused" "step-1.wav: there is no such file" step-1.wav rm
    rm -rf "$crafted"
else
    echo "FAIL no node on PATH, which examples/sfx's sounds' check needs"
    failed=1
fi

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

# A codec the program did not turn on reads nothing (decision 83). The tests program turns AUDIO_WAV on; this leg builds
# it with the flag off and runs the decode's cases alone (KAMA_AUDIO_TESTS=decode), whose half for that build holds a
# WAV to Encoding. Each of its four cases must pass, so a build that left the flag on fails it.
step "tests, native, debug, AUDIO_WAV off (decision 83): the decode's cases"
wavOff="$OUT/native-wavoff/audiotests$EXE"
rm -f "$wavOff"
if "$KAMA" build tests/kama.json --undefine AUDIO_WAV -o "$wavOff" > "$OUT/build-native-wavoff.log" 2>&1; then
    KAMA_AUDIO_TESTS=decode "$wavOff" > "$OUT/run-native-wavoff.log" 2>&1
    status=$?
    tr -d '\r' < "$OUT/run-native-wavoff.log"
    if [ "$status" != 0 ] || [ "$(grep -c '^ok   decode-wav, AUDIO_WAV off: ' "$OUT/run-native-wavoff.log")" != 4 ]; then
        echo "FAIL tests, native, AUDIO_WAV off: the decode's four cases for that build did not all pass (status $status)"
        failed=1
    fi
else
    tail -n 20 "$OUT/build-native-wavoff.log"
    failed=1
fi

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

# The far side's entry points (decision 74), which the package's own target, AUDIO_WORKLET_INSTANCE, builds into a
# worklet's instance alone, each exported by being exposed (EMSCRIPTEN_KEEPALIVE) with no EXPORTED_FUNCTIONS list: each must be set on the
# instance's `Module` by its name, `Module['_kamaaudio_far_make'] =` in a debug build and `<module>._kamaaudio_far_make=`
# once Closure has run, which keeps the name and shortens the wasm's own export; and every other build must carry none
# of them: its JS assigns none, and its wasm exports none by name, as a debug build would. The page build's JS names
# them in the processor's text, and the tests' wasm in a fake instance's, which assign and export nothing.
FAR_ENTRIES="make deliver fill"
farExports() {
    local js="$1" name found=
    for name in $FAR_ENTRIES; do
        grep -Eq "\[[\"']_kamaaudio_far_${name}[\"']\] =|\._kamaaudio_far_${name}=" "$js" && found="$found _kamaaudio_far_$name"
    done
    echo "$found"
}
exported() {
    local js="$1" mode="$2" found
    found=$(farExports "$js")
    if [ "$(echo $found | wc -w | tr -d ' ')" = "$(echo $FAR_ENTRIES | wc -w | tr -d ' ')" ]; then
        echo "ok   ($mode) the far side's $(echo $FAR_ENTRIES | wc -w | tr -d ' ') entry points are exported"
    else
        echo "FAIL ($mode) $js exports only${found:- none} of the far side's entry points ($FAR_ENTRIES)"
        failed=1
    fi
}
unexported() {
    local js="$1" wasm="$2" mode="$3" found
    found=$(farExports "$js")
    found="$found$(node -e "const m = new WebAssembly.Module(require('fs').readFileSync(process.argv[1]));
for (const e of WebAssembly.Module.exports(m)) if (/^kamaaudio_far_/.test(e.name)) console.log(' ' + e.name);" "$wasm" | tr -d '\n')"
    if [ -n "$found" ]; then
        echo "FAIL ($mode) carries the far side's entry points${found}, which only the package's AUDIO_WORKLET_INSTANCE target does"
        failed=1
    else
        echo "ok   ($mode) carries none of the far side's entry points"
    fi
}
# A worklet's instance packs none of the program's files (decision 95), which kama leaves out of a worklet build since
# 0.9.1186 (its KR-528, KAUD-21 here), and this holds it to that: a worklet has no fetch, and an instance
# carrying emscripten's data loader waits for its file at its start, which in a release build never comes, so its far
# side is never made, without a word. The loader's mark is its run dependency, `datafile_<name>.data`, a string Closure
# keeps, and the file it would fetch, written beside the instance.
packsNone() {   # <instance> <what>
    if grep -aq 'datafile_' "$1" || [ -e "${1%.js}.data" ]; then
        echo "FAIL $2 packs files a worklet cannot fetch (emscripten's data loader, datafile_), so its release build never starts (decision 95)"
        failed=1
        return 1
    fi
    echo "ok   $2 packs none of the program's files"
}
# Held to two crafted instances that would wait, since kama builds none: one naming the loader's run dependency, and one
# with its data file beside it.
crafted="$OUT/packs-crafted"
rm -rf "$crafted" && mkdir -p "$crafted"
echo 'addRunDependency("datafile_goldens.data");' > "$crafted/names.js"
echo '' > "$crafted/beside.js" && echo '' > "$crafted/beside.data"
echo '' > "$crafted/none.js"
if (packsNone "$crafted/names.js" "crafted") > /dev/null || (packsNone "$crafted/beside.js" "crafted") > /dev/null \
        || ! (packsNone "$crafted/none.js" "crafted") > /dev/null; then
    echo "FAIL the check that an instance packs no file: it passed a crafted one that carries a loader, or refused one that carries none"
    failed=1
else
    echo "ok   the check that an instance packs no file refuses two crafted ones that would wait, and passes one that would not"
fi

for mode in debug release; do
    step "tests, wasm, $mode, under node"
    if haveWasm; then
        if buildLeg wasm "$mode"; then
            runLeg wasm "$mode" "$OUT/run-wasm-$mode.log" || failed=1
            goldensHeld "$OUT/run-wasm-$mode.log" "wasm, $mode"
            closured "$OUT/wasm-$mode/audiotests.js" "$mode"
            unexported "$OUT/wasm-$mode/audiotests.js" "$OUT/wasm-$mode/audiotests.wasm" "wasm, $mode"
        else
            failed=1
        fi
    else
        echo "skip no emcc or node on PATH (run from an interactive UCRT64 shell on Windows, bash -lic)"
    fi
done

step "the web-size ratchet holds a measurement to its record (tools/web-size.mjs, on crafted records)"
# examples/loop's player's web code as a player gets it is held to its record, examples/loop/web-size.json, one build a
# web route, each of named parts (decisions 90 and 96; from @kama/graphics' ratchet for its cube). A build's bytes are its
# toolchain's as much as its source's, so each entry names the emcc that built it, and a build is held to the last entry
# for its own emcc: above it fails, below it passes and says to lower it, and a build whose parts are not its record's
# fails. One case: its name, what `check` must say and its status, the record ('-' for none), the build, and its parts,
# `<name>=<bytes of brotli>`, on emcc 7.0.4.
sizeCase() {
    local name="$1" want="$2" dir="$OUT/web-size/$((++sizeCases))" got
    rm -rf "$dir" && mkdir -p "$dir"
    [ "$3" = - ] || printf '%s' "$3" > "$dir/record.json"
    # Run in the case's own folder on the record's bare name, so the words name no absolute path, which msys would hand
    # node converted on Windows (`/d/a/...` as `D:/a/...`), as the WAV's crafted cases do since 45b2b9b.
    got="$(cd "$dir" && node "$ROOT/tools/web-size.mjs" check record.json "$4" 7.0.4 "${@:5}" 2>&1; echo "exit $?")"
    gateCase "web-size: $name" "$want" "$got"
}
if ! command -v node >/dev/null 2>&1; then
    echo "skip no node on PATH"
else
    sizeCases=0
    # An entry: its parts as JSON, its code, its reason, and its emcc (7.0.4 unless named).
    entry() {
        printf '{"date":"2026-12-13","kama":"0.9.1136","emcc":"%s","parts":%s,"code":%s,"why":"%s"}' "${4:-7.0.4}" "$1" "$2" "$3"
    }
    pageParts='{"loop.wasm":100,"loop.js":50,"loop-worklet.js":30}'
    one="{\"measures\":\"the loop\",\"builds\":{\"page\":{\"measures\":\"a build\",\"history\":[$(entry "$pageParts" 180 'the first measurement')]}}}"
    lower='lower the record (tools/update-web-size.sh <route> "<why>")'
    raise='raising the record takes a written reason (tools/update-web-size.sh <route> "<why>")'
    sizeCase "a build its record's size passes" \
        $'ok   the page build, 180 B of web code (loop.wasm 100 B, loop.js 50 B, loop-worklet.js 30 B) on emcc 7.0.4, as its record says\nexit 0' \
        "$one" page loop.wasm=100 loop.js=50 loop-worklet.js=30
    sizeCase "a build a byte over its record fails, saying by how much" \
        "FAIL the page build, 181 B of web code (loop.wasm 100 B, loop.js 50 B, loop-worklet.js 31 B) on emcc 7.0.4, 1 B over its record's 180 B: $raise"$'\nexit 1' \
        "$one" page loop.wasm=100 loop.js=50 loop-worklet.js=31
    sizeCase "a build under its record passes, saying to lower the record" \
        "ok   the page build, 170 B of web code (loop.wasm 100 B, loop.js 40 B, loop-worklet.js 30 B) on emcc 7.0.4, 10 B under its record's 180 B: $lower"$'\nexit 0' \
        "$one" page loop.wasm=100 loop.js=40 loop-worklet.js=30
    sizeCase "the record is its last entry, not its largest" \
        "FAIL the page build, 190 B of web code (loop.wasm 100 B, loop.js 60 B, loop-worklet.js 30 B) on emcc 7.0.4, 10 B over its record's 180 B: $raise"$'\nexit 1' \
        "{\"builds\":{\"page\":{\"history\":[$(entry '{"loop.wasm":150,"loop.js":50,"loop-worklet.js":30}' 230 'before'),$(entry "$pageParts" 180 'smaller')]}}}" \
        page loop.wasm=100 loop.js=60 loop-worklet.js=30
    sizeCase "the record is the last entry for the build's own emcc, not another's" \
        $'ok   the page build, 180 B of web code (loop.wasm 100 B, loop.js 50 B, loop-worklet.js 30 B) on emcc 7.0.4, as its record says\nexit 0' \
        "{\"builds\":{\"page\":{\"history\":[$(entry "$pageParts" 180 'here'),$(entry '{"loop.wasm":90,"loop.js":40,"loop-worklet.js":30}' 160 'another machine' 7.0.3)]}}}" \
        page loop.wasm=100 loop.js=50 loop-worklet.js=30
    sizeCase "each build is held to its own record" \
        $'ok   the isolated build, 130 B of web code (loop.wasm 90 B, loop.js 40 B) on emcc 7.0.4, as its record says\nexit 0' \
        "{\"builds\":{\"page\":{\"history\":[$(entry "$pageParts" 180 'page')]},\"isolated\":{\"history\":[$(entry '{"loop.wasm":90,"loop.js":40}' 130 'isolated')]}}}" \
        isolated loop.wasm=90 loop.js=40
    sizeCase "a build whose parts are not its record's fails, naming them" \
        $'FAIL the page build\'s parts are loop.wasm, loop.js, where its record\'s are loop.wasm, loop.js, loop-worklet.js: write the change with tools/update-web-size.sh <route> "<why>"\nexit 1' \
        "$one" page loop.wasm=100 loop.js=50
    sizeCase "a record with no entry for the build's emcc fails" \
        $'FAIL the record\'s page build has no entry for emcc 7.0.4 (it has 7.0.3): write one with tools/update-web-size.sh <route> "<why>"\nexit 1' \
        "{\"builds\":{\"page\":{\"history\":[$(entry "$pageParts" 180 'another machine' 7.0.3)]}}}" page loop.wasm=100 loop.js=50 loop-worklet.js=30
    sizeCase "a record with no entry at all fails" \
        $'FAIL the record\'s page build has no entry for emcc 7.0.4 (it has none): write one with tools/update-web-size.sh <route> "<why>"\nexit 1' \
        '{"builds":{"page":{"history":[]}}}' page loop.wasm=100 loop.js=50 loop-worklet.js=30
    sizeCase "a record without the build fails" \
        $'FAIL the record at record.json has no isolated build: write one with tools/update-web-size.sh <route> "<why>"\nexit 1' \
        "$one" isolated loop.wasm=90 loop.js=40
    sizeCase "no record fails" \
        $'FAIL no record at record.json: write one with tools/update-web-size.sh <route> "<why>"\nexit 1' - page loop.wasm=100
    sizeCase "a record that is not JSON fails" $'FAIL the record at record.json is not JSON\nexit 1' '{"builds": {' page loop.wasm=100
    sizeCase "a record whose entry gives no reason fails" \
        $'FAIL the page build\'s last entry for emcc 7.0.4, of 2026-12-13, gives no reason\nexit 1' \
        "{\"builds\":{\"page\":{\"history\":[$(entry "$pageParts" 180 '')]}}}" page loop.wasm=100 loop.js=50 loop-worklet.js=30
    sizeCase "a record whose code is not its parts' sum fails" \
        $'FAIL the page build\'s last entry for emcc 7.0.4, of 2026-12-13, says 181 B of code, where its parts are 180 B\nexit 1' \
        "{\"builds\":{\"page\":{\"history\":[$(entry "$pageParts" 181 'off by one')]}}}" page loop.wasm=100 loop.js=50 loop-worklet.js=30
    sizeCase "a build that is no route fails" $'FAIL \'other\' is not a build: they are page, page-no-wav and isolated\nexit 1' "$one" other loop.wasm=100
    sizeCase "a part of nothing fails" $'FAIL the part loop.js measured nothing\nexit 1' "$one" page loop.wasm=100 loop.js=0 loop-worklet.js=30
    sizeCase "a part named twice fails" $'FAIL the part loop.js is named twice\nexit 1' "$one" page loop.wasm=100 loop.js=50 loop.js=30
    sizeCase "a part without its bytes fails" $'FAIL \'loop.js\' is not a part and its bytes, <name>=<bytes>\nexit 1' "$one" page loop.wasm=100 loop.js
    # `record` writes the record: with a reason, an entry the check then holds; with none, nothing; a second build beside
    # the first; and a record that changes nothing, refused.
    dir="$OUT/web-size/record"
    rm -rf "$dir" && mkdir -p "$dir"
    said="$(node tools/web-size.mjs record "$dir/record.json" page 0.9.1136 7.0.4 '' loop.wasm=100 loop.js=50 loop-worklet.js=30 2>&1; echo "exit $?")"
    if [ "$said" = $'FAIL a record takes a written reason\nexit 1' ] && [ ! -e "$dir/record.json" ]; then
        echo "ok   gate: web-size: a record with no reason is refused, and nothing is written"
    else
        echo "FAIL gate: web-size: a record with no reason: said '$said', or wrote a record"; failed=1
    fi
    node tools/web-size.mjs record "$dir/record.json" page 0.9.1136 7.0.4 'the first measurement' loop.wasm=100 loop.js=50 loop-worklet.js=30 > /dev/null 2>&1 || true
    node tools/web-size.mjs record "$dir/record.json" page 0.9.1136 7.0.4 'smaller' loop.wasm=90 loop.js=50 loop-worklet.js=30 > /dev/null 2>&1 || true
    node tools/web-size.mjs record "$dir/record.json" page 0.9.1136 7.0.3 'another machine' loop.wasm=95 loop.js=45 loop-worklet.js=30 > /dev/null 2>&1 || true
    node tools/web-size.mjs record "$dir/record.json" isolated 0.9.1136 7.0.4 'the isolated route' loop.wasm=80 loop.js=40 > /dev/null 2>&1 || true
    said="$(node tools/web-size.mjs check "$dir/record.json" page 7.0.4 loop.wasm=90 loop.js=50 loop-worklet.js=30 2>&1; echo "exit $?")"
    entries="$(node -e 'const r = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8")); console.log(Object.entries(r.builds).map(([b, x]) => b + ":" + x.history.map(e => e.emcc + "/" + e.code + "/" + e.why).join("|")).join(","))' "$dir/record.json" 2>&1 || true)"
    if [ "$said" = $'ok   the page build, 170 B of web code (loop.wasm 90 B, loop.js 50 B, loop-worklet.js 30 B) on emcc 7.0.4, as its record says\nexit 0' ] \
            && [ "$entries" = "page:7.0.4/180/the first measurement|7.0.4/170/smaller|7.0.3/170/another machine,isolated:7.0.4/120/the isolated route" ]; then
        echo "ok   gate: web-size: a record with a reason is appended as the last entry for its build and emcc, which the check then holds"
    else
        echo "FAIL gate: web-size: four records, then the check: said '$said', and the entries are '$entries'"; failed=1
    fi
    said="$(node tools/web-size.mjs record "$dir/record.json" page 0.9.1136 7.0.4 'again' loop.wasm=90 loop.js=50 loop-worklet.js=30 2>&1; echo "exit $?")"
    gateCase "web-size: a record that changes nothing is refused" \
        $'FAIL the record already says 170 B (loop.wasm 90 B, loop.js 50 B, loop-worklet.js 30 B) for the page build on emcc 7.0.4\nexit 1' "$said"
    # `--example <name>` after the command names the example whose record it is, the loop's by default (AUD-30's step
    # 7): its builds are its own, sfx's the page and isolated routes, and every way to write its record names it.
    sfxRaise='raising the record takes a written reason (tools/update-web-size.sh --example sfx <route> "<why>")'
    sfxOne="{\"builds\":{\"page\":{\"history\":[$(entry '{"sfx.wasm":100,"sfx.js":50,"sfx-worklet.js":30}' 180 'the first measurement')]}}}"
    dir="$OUT/web-size/sfx"
    rm -rf "$dir" && mkdir -p "$dir"
    printf '%s' "$sfxOne" > "$dir/record.json"
    said="$(cd "$dir" && node "$ROOT/tools/web-size.mjs" check --example sfx record.json page 7.0.4 sfx.wasm=100 sfx.js=51 sfx-worklet.js=30 2>&1; echo "exit $?")"
    gateCase "web-size: sfx's build over its record names sfx's way to raise it" \
        "FAIL the page build, 181 B of web code (sfx.wasm 100 B, sfx.js 51 B, sfx-worklet.js 30 B) on emcc 7.0.4, 1 B over its record's 180 B: $sfxRaise"$'\nexit 1' "$said"
    said="$(cd "$dir" && node "$ROOT/tools/web-size.mjs" check --example sfx record.json page-no-wav 7.0.4 sfx.wasm=100 2>&1; echo "exit $?")"
    gateCase "web-size: sfx's builds are its own" $'FAIL \'page-no-wav\' is not a build of sfx\'s: they are page and isolated\nexit 1' "$said"
    said="$(cd "$dir" && node "$ROOT/tools/web-size.mjs" check --example other record.json page 7.0.4 sfx.wasm=100 2>&1; echo "exit $?")"
    gateCase "web-size: an example that is none fails" $'FAIL \'other\' is not an example: they are loop and sfx\nexit 1' "$said"
    said="$(cd "$dir" && node "$ROOT/tools/web-size.mjs" check --example 2>&1; echo "exit $?")"
    gateCase "web-size: --example with no name fails" $'FAIL --example names no example: they are loop and sfx\nexit 1' "$said"
    rm -f "$dir/new.json"
    node tools/web-size.mjs record --example sfx "$dir/new.json" isolated 0.9.1136 7.0.4 'the first measurement' sfx.wasm=80 sfx.js=40 > /dev/null 2>&1 || true
    said="$(node -e 'const r = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8")); console.log(r.measures.slice(0, 26) + "|" + r.builds.isolated.measures.match(/PART=[A-Z_]+/)[0])' "$dir/new.json" 2>&1 || true)"
    gateCase "web-size: sfx's new record says it is sfx's player's" "examples/sfx's player as a|PART=SFX_PLAYER" "$said"
fi
# `costTimesSaid <leg> <log>`: a `loop cost` run's times compared with examples/loop/cost.json on this machine
# (decision 98, amended 2026-12-14): information, never a failure, since a time is the machine's and its load's. A time
# over its record's band says `warn`, with the machine's load; what fails is a run that never said its times, a time of
# nothing, or a record that cannot be read. Held to crafted runs first, below.
costTimesSaid() {   # <leg> <log> [<example>, the loop's by default, held to examples/<example>/cost.json]
    local leg="$1" log="$2" example="${3:-loop}" times said code=0 record="$COST_RECORD" named=()
    [ "$example" = loop ] || { record="$(costRecord "$example")"; named=(--example "$example"); }
    if ! times="$(costTimes "$log" "$example")"; then
        echo "FAIL examples/$example's costs, $leg: the run never said its times"
        failed=1
        return
    fi
    said="$(node "$ROOT/tools/loop-cost.mjs" time check ${named[@]+"${named[@]}"} "$record" "${KAMA_AUDIO_MACHINE:-}" "$leg" $times 2>&1)" && code=0 || code=$?
    case "$said" in
        "warn "*" over its record's "*) said="$said; the machine's load: $(uptime 2>/dev/null | sed 's/.*load average[s]*: //')" ;;
    esac
    echo "${said:0:5}examples/$example's costs: ${said:5}"
    if [ "$code" != 0 ]; then
        [ "${said:0:4}" = FAIL ] || echo "FAIL tools/loop-cost.mjs time check: exit $code"
        failed=1
    fi
}
step "the loop's costs: its memory held to its record, its times compared with theirs (tools/loop-cost.mjs, on crafted records)"
# Each case runs in its own folder on the record's bare name, so its words name no absolute path for msys to convert.
costCase() {   # <name> <what it must say, and its status> <the record, or - for none> <the tool's arguments>...
    local name="$1" want="$2" dir="$OUT/loop-cost/$((++costCases))" got
    rm -rf "$dir" && mkdir -p "$dir"
    [ "$3" = - ] || printf '%s' "$3" > "$dir/record.json"
    got="$(cd "$dir" && node "$ROOT/tools/loop-cost.mjs" "${@:4}" 2>&1; echo "exit $?")"
    gateCase "loop-cost: $name" "$want" "$got"
}
if ! command -v node >/dev/null 2>&1; then
    echo "skip no node on PATH"
else
    costCases=0
    mem() { printf '{"date":"2026-12-14","kama":"0.9.1136","context":%s,"buffer":%s,"why":"%s"}' "$1" "$2" "$3"; }
    memOf() { printf '{"memory":{%s}}' "$1"; }
    nativeMem() { printf '{"memory":{"native":{"history":[%s]}}}' "$1"; }   # its entries, which hold commas, apart from braces
    oneMem="$(memOf "\"native\":{\"history\":[$(mem 100 50 first)]},\"wasm\":{\"history\":[$(mem 90 40 first)]}")"
    raise='raising the record takes a written reason (tools/update-loop-cost.sh memory "<why>")'
    costCase "a memory at its record passes" \
        $'ok   the loop\'s memory on the native leg, its context 100 B and its buffer 50 B, as its record says\nexit 0' \
        "$oneMem" memory check record.json native context=100 buffer=50
    costCase "a byte over its record fails, saying by how much" \
        "FAIL the loop's memory on the native leg, its context 101 B and its buffer 50 B: its context 1 B over its record's 100 B: $raise"$'\nexit 1' \
        "$oneMem" memory check record.json native context=101 buffer=50
    costCase "a memory under its record passes, saying to lower the record" \
        $'ok   the loop\'s memory on the native leg, its context 100 B and its buffer 49 B: its buffer 1 B under its record\'s 50 B: lower the record (tools/update-loop-cost.sh memory "<why>")\nexit 0' \
        "$oneMem" memory check record.json native context=100 buffer=49
    costCase "the record is its last entry, not its largest" \
        "FAIL the loop's memory on the native leg, its context 150 B and its buffer 50 B: its context 50 B over its record's 100 B: $raise"$'\nexit 1' \
        "$(nativeMem "$(mem 200 50 first),$(mem 100 50 smaller)")" memory check record.json native context=150 buffer=50
    costCase "each leg is held to its own record" \
        "FAIL the loop's memory on the wasm leg, its context 95 B and its buffer 40 B: its context 5 B over its record's 90 B: $raise"$'\nexit 1' \
        "$oneMem" memory check record.json wasm context=95 buffer=40
    costCase "a leg the record lacks fails" \
        $'FAIL the record at record.json has no memory for the wasm leg: write it with tools/update-loop-cost.sh memory "<why>"\nexit 1' \
        "$(memOf "\"native\":{\"history\":[$(mem 100 50 first)]}")" memory check record.json wasm context=90 buffer=40
    costCase "no record fails" $'FAIL no record at record.json: write one with tools/update-loop-cost.sh memory "<why>"\nexit 1' \
        - memory check record.json native context=100 buffer=50
    costCase "a record that is not JSON fails" $'FAIL the record at record.json is not JSON\nexit 1' \
        '{"memory": {' memory check record.json native context=100 buffer=50
    costCase "an entry that gives no reason fails" $'FAIL the native leg\'s last memory entry, of 2026-12-14, gives no reason\nexit 1' \
        "$(memOf "\"native\":{\"history\":[$(mem 100 50 '')]}")" memory check record.json native context=100 buffer=50
    costCase "a leg that is no leg fails" $'FAIL \'other\' is not a memory leg: they are native and wasm\nexit 1' \
        "$oneMem" memory check record.json other context=100 buffer=50
    costCase "a part not given fails" $'FAIL buffer not given\nexit 1' "$oneMem" memory check record.json native context=100
    costCase "a part given twice fails" $'FAIL context is given twice\nexit 1' \
        "$oneMem" memory check record.json native context=100 context=100 buffer=50
    costCase "a part of no bytes fails" $'FAIL context=0 is not a byte count\nexit 1' \
        "$oneMem" memory check record.json native context=0 buffer=50

    # Times: a machine's runs, each a median in ms; a time is compared with its runs' median give or take three times
    # their spread plus the thousandth a run is printed to, and only ever warns. Here the native render's runs are 1.0 to
    # 1.01, so the band is 0.969 to 1.031.
    tim() {   # <native render> <native decode> <why>
        printf '{"date":"2026-12-14","kama":"0.9.1136","emcc":"7.0.4","legs":{"native":{"render":[%s],"decode":[%s]},"wasm":{"render":[2,2,2,2,2],"decode":[0.03,0.03,0.03,0.03,0.03]},"wasm-oz":{"render":[5,5,5,5,5],"decode":[0.1,0.1,0.1,0.1,0.1]}},"why":"%s"}' "$1" "$2" "$3"
    }
    timesOf() { printf '{"times":{"bench":{"about":"a crafted machine","history":[%s]}}}' "$1"; }
    oneTime="$(timesOf "$(tim 1.0,1.0,1.01,1.0,1.0 0.02,0.02,0.02,0.02,0.02 first)")"
    native="the loop's times on the native leg"
    costCase "an unnamed machine's times are noted" \
        "note $native, its render 1.500 ms and its decode 0.020 ms of one core a second of audio: no machine is named (KAMA_AUDIO_MACHINE), so they are compared with no record (decision 98)"$'\nexit 0' \
        "$oneTime" time check record.json '' native render=1.5 decode=0.02
    costCase "a named machine the record lacks warns, and passes" \
        "warn $native, its render 1.000 ms and its decode 0.020 ms of one core a second of audio: the record has no times for the machine other (KAMA_AUDIO_MACHINE): write them with tools/update-loop-cost.sh times \"<why>\""$'\nexit 0' \
        "$oneTime" time check record.json other native render=1.0 decode=0.02
    costCase "a record of no times warns, and passes" \
        "warn $native, its render 1.000 ms and its decode 0.020 ms of one core a second of audio: the record has no times for the machine bench (KAMA_AUDIO_MACHINE): write them with tools/update-loop-cost.sh times \"<why>\""$'\nexit 0' \
        "$oneMem" time check record.json bench native render=1.0 decode=0.02
    costCase "a time at the most of its record's band passes" \
        "ok   $native, its render 1.031 ms and its decode 0.021 ms of one core a second of audio on bench, within its record's 1.031 and 0.021"$'\nexit 0' \
        "$oneTime" time check record.json bench native render=1.031 decode=0.021
    costCase "a render past its record's band warns, and passes" \
        "warn $native, its render 1.032 ms and its decode 0.020 ms of one core a second of audio on bench: its render over its record's 1.031 ms (its runs' median 1.000)"$'\nexit 0' \
        "$oneTime" time check record.json bench native render=1.032 decode=0.02
    costCase "a decode past its record's band warns" \
        "warn $native, its render 1.000 ms and its decode 0.022 ms of one core a second of audio on bench: its decode over its record's 0.021 ms (its runs' median 0.020)"$'\nexit 0' \
        "$oneTime" time check record.json bench native render=1.0 decode=0.022
    costCase "the band is the runs' own spread, three times over" \
        "ok   $native, its render 1.300 ms and its decode 0.020 ms of one core a second of audio on bench, within its record's 1.301 and 0.021"$'\nexit 0' \
        "$(timesOf "$(tim 1.0,1.0,1.1,1.0,1.0 0.02,0.02,0.02,0.02,0.02 wide)")" time check record.json bench native render=1.3 decode=0.02
    costCase "the times compared are the machine's last entry" \
        "warn $native, its render 1.500 ms and its decode 0.020 ms of one core a second of audio on bench: its render over its record's 1.031 ms (its runs' median 1.000)"$'\nexit 0' \
        "$(timesOf "$(tim 2,2,2,2,2 0.02,0.02,0.02,0.02,0.02 slow),$(tim 1.0,1.0,1.01,1.0,1.0 0.02,0.02,0.02,0.02,0.02 faster)")" \
        time check record.json bench native render=1.5 decode=0.02
    costCase "the size build's times are recorded, never compared" \
        $'FAIL \'wasm-oz\' is not a leg whose times are compared: they are native and wasm\nexit 1' \
        "$oneTime" time check record.json bench wasm-oz render=5 decode=0.1
    costCase "a time well under its record passes, saying to lower the record" \
        "ok   $native, its render 0.968 ms and its decode 0.020 ms of one core a second of audio on bench, under its record's 0.969 for its render: lower the record (tools/update-loop-cost.sh times \"<why>\")"$'\nexit 0' \
        "$oneTime" time check record.json bench native render=0.968 decode=0.02
    costCase "a time at the least of its record's band passes as it says" \
        "ok   $native, its render 0.969 ms and its decode 0.019 ms of one core a second of audio on bench, within its record's 1.031 and 0.021"$'\nexit 0' \
        "$oneTime" time check record.json bench native render=0.969 decode=0.019
    costCase "a time of nothing fails" $'FAIL render=0.000 is not ms\nexit 1' "$oneTime" time check record.json bench native render=0.000 decode=0.02
    costCase "an entry with fewer than 3 runs fails" \
        $'FAIL the machine bench\'s last times, of 2026-12-14, do not give the native leg\'s render as 3 or more runs in ms\nexit 1' \
        "$(timesOf "$(tim 1.0,1.0 0.02,0.02,0.02,0.02,0.02 few)")" time check record.json bench native render=1.0 decode=0.02

    # `record` writes the record: memory with a reason, an entry the check then holds; with none, nothing; a record that
    # changes nothing, refused; times with a reason and 5 runs of every leg, compared after; with 4 runs, refused.
    dir="$OUT/loop-cost/record"
    rm -rf "$dir" && mkdir -p "$dir"
    # The tool's words and status, captured: a command substitution, unlike a subshell, never inherits `set -e`, so a
    # refusal is a case's answer, not the gate's end.
    lc() { local said; said="$(cd "$dir" && node "$ROOT/tools/loop-cost.mjs" "$@" 2>&1; echo "exit $?")"; printf '%s\n' "$said"; }
    said="$(lc memory record record.json native 0.9.1136 '' context=100 buffer=50)"
    if [ "$said" = $'FAIL a record takes a written reason\nexit 1' ] && [ ! -e "$dir/record.json" ]; then
        echo "ok   gate: loop-cost: a memory record with no reason is refused, and nothing is written"
    else
        echo "FAIL gate: loop-cost: a memory record with no reason: said '$said', or wrote a record"; failed=1
    fi
    lc memory record record.json native 0.9.1136 'the first measurement' context=100 buffer=50 > /dev/null
    lc memory record record.json wasm 0.9.1136 'the wasm leg' context=90 buffer=40 > /dev/null
    lc memory record record.json native 0.9.1136 'smaller' context=95 buffer=50 > /dev/null
    gateCase "loop-cost: a memory record is the last entry for its leg, which the check then holds" \
        $'FAIL the loop\'s memory on the native leg, its context 100 B and its buffer 50 B: its context 5 B over its record\'s 95 B: raising the record takes a written reason (tools/update-loop-cost.sh memory "<why>")\nexit 1'"|ok   the loop's memory on the wasm leg, its context 90 B and its buffer 40 B, as its record says"$'\nexit 0' \
        "$(lc memory check record.json native context=100 buffer=50)|$(lc memory check record.json wasm context=90 buffer=40)"
    gateCase "loop-cost: a memory record that changes nothing is refused" \
        $'FAIL the record already says 95 B and 50 B for the native leg\nexit 1' "$(lc memory record record.json native 0.9.1136 again context=95 buffer=50)"
    runs5=(native.render=1.0,1.0,1.01,1.0,1.0 native.decode=0.02,0.02,0.02,0.02,0.02 wasm.render=2,2,2,2,2
           wasm.decode=0.03,0.03,0.03,0.03,0.03 wasm-oz.render=5,5,5,5,5 wasm-oz.decode=0.1,0.1,0.1,0.1,0.1)
    gateCase "loop-cost: a time record with no reason is refused" $'FAIL a record takes a written reason\nexit 1' \
        "$(lc time record record.json bench 'a crafted machine' 0.9.1136 7.0.4 '' "${runs5[@]}")"
    gateCase "loop-cost: a time record of 4 runs is refused" $'FAIL native.render takes 5 runs in ms, not \'1.0,1.0,1.01,1.0\'\nexit 1' \
        "$(lc time record record.json bench 'a crafted machine' 0.9.1136 7.0.4 why native.render=1.0,1.0,1.01,1.0 "${runs5[@]:1}")"
    gateCase "loop-cost: a time record without every leg is refused" $'FAIL wasm-oz.render not given\nexit 1' \
        "$(lc time record record.json bench 'a crafted machine' 0.9.1136 7.0.4 why "${runs5[@]:0:4}")"
    lc time record record.json bench 'a crafted machine' 0.9.1136 7.0.4 'the first times' "${runs5[@]}" > /dev/null
    gateCase "loop-cost: a time record is the check's, beside the memory" \
        "warn the loop's times on the native leg, its render 1.032 ms and its decode 0.020 ms of one core a second of audio on bench: its render over its record's 1.031 ms (its runs' median 1.000)"$'\nexit 0'"|ok   the loop's memory on the wasm leg, its context 90 B and its buffer 40 B, as its record says"$'\nexit 0' \
        "$(lc time check record.json bench native render=1.032 decode=0.02)|$(lc memory check record.json wasm context=90 buffer=40)"
    # costTimesSaid on crafted runs: its lines by their first word, its verdict, and whether it named the machine's load.
    printf '%s' "$oneTime" > "$dir/times.json"
    costRun() {   # <render ms> <log>
        printf 'loop: cost, render: %s ms of one core per second of audio, the median of 3\nloop: cost, decode: 0.020 ms of one core per second of audio, the median of 3\n' "$1" > "$2"
    }
    # Run in this shell, not a pipeline's, so its `failed` holds; the case's own command substitution keeps it the case's.
    saidBy() {   # <machine> <record>
        failed=0
        COST_RECORD="$2" KAMA_AUDIO_MACHINE="$1" costTimesSaid native "$dir/run.log" > "$dir/said"
        echo "$(cut -d' ' -f1 "$dir/said" | tr '\n' ' ')failed $failed$(grep -q "; the machine's load: " "$dir/said" && echo ', the load named')"
    }
    costRun 1.0 "$dir/run.log"
    gateCase "costTimesSaid: a time within its record passes" "ok failed 0" "$(saidBy bench "$dir/times.json")"
    costRun 1.5 "$dir/run.log"
    gateCase "costTimesSaid: a time over its record warns, naming the machine's load, and passes" \
        "warn failed 0, the load named" "$(saidBy bench "$dir/times.json")"
    gateCase "costTimesSaid: a machine the record lacks warns, and passes" "warn failed 0" "$(saidBy other "$dir/times.json")"
    gateCase "costTimesSaid: an unnamed machine's times are noted" "note failed 0" "$(saidBy '' "$dir/times.json")"
    printf '{"times": {' > "$dir/broken.json"
    gateCase "costTimesSaid: a record that is not JSON fails" "FAIL failed 1" "$(saidBy bench "$dir/broken.json")"
    costRun 0.000 "$dir/run.log"
    gateCase "costTimesSaid: a time of nothing fails" "FAIL failed 1" "$(saidBy bench "$dir/times.json")"
    printf 'loop: cost, decode: 0.020 ms of one core per second of audio\n' > "$dir/run.log"
    gateCase "costTimesSaid: a run that never said its times fails" "FAIL failed 1" "$(saidBy bench "$dir/times.json")"
    # A run's numbers read as the tool takes them, from a native run's own lines (2026-12-14): its memory's two parts
    # differ, so parts crossed or read short never pass, as a memory read smaller would against its record.
    {
        echo "loop: cost, render: 1.397 ms of one core per second of audio, the median of 3 renders of 960000 frames at 48000 Hz offline after 2 untimed (1.404, 1.397 and 1.328)"
        echo "loop: cost, decode: 0.022 ms of one core per second of audio, the median of 3 decodes of the WAV's 48000 frames at 48000 Hz (0.022, 0.025 and 0.022)"
        echo "loop: cost, memory: 2394428 bytes drawn by the offline context at the loop's options, beside the buffer's 384200 and the render's output's 7680000; 10458628 at the most"
    } > "$dir/run.log"
    gateCase "costTimes: a run's times read as the tool takes them" "render=1.397 decode=0.022" "$(costTimes "$dir/run.log")"
    gateCase "costMemory: a run's memory read as the tool takes it" "context=2394428 buffer=384200" "$(costMemory "$dir/run.log")"

    # `--example <name>` after the kind and the command names the example whose record it is, the loop's by default
    # (AUD-30's step 7): sfx's memory is three parts, its offline context's, its mixer's and its seven sounds' buffers',
    # its times the loop's two, and every way to write its record names it.
    sfxMem='{"memory":{"wasm":{"history":[{"date":"2026-12-19","kama":"0.9.1136","context":100,"mixer":60,"buffers":50,"why":"first"}]}}}'
    sfxRaise='raising the record takes a written reason (tools/update-loop-cost.sh --example sfx memory "<why>")'
    costCase "sfx's memory at its record passes, naming its three parts" \
        $'ok   sfx\'s memory on the wasm leg, its context 100 B, its mixer 60 B and its buffers 50 B, as its record says\nexit 0' \
        "$sfxMem" memory check --example sfx record.json wasm context=100 mixer=60 buffers=50
    costCase "sfx's mixer a byte over its record fails, naming sfx's way to raise it" \
        "FAIL sfx's memory on the wasm leg, its context 100 B, its mixer 61 B and its buffers 50 B: its mixer 1 B over its record's 60 B: $sfxRaise"$'\nexit 1' \
        "$sfxMem" memory check --example sfx record.json wasm context=100 mixer=61 buffers=50
    costCase "sfx's memory takes its own parts" $'FAIL \'buffer\' is not one of context, mixer and buffers\nexit 1' \
        "$sfxMem" memory check --example sfx record.json wasm context=100 buffer=50
    costCase "sfx's memory takes every part" $'FAIL mixer and buffers not given\nexit 1' \
        "$sfxMem" memory check --example sfx record.json wasm context=100
    costCase "an example that is none fails" $'FAIL \'other\' is not an example: they are loop and sfx\nexit 1' \
        "$sfxMem" memory check --example other record.json wasm context=100
    costCase "--example with no name fails" $'FAIL --example names no example: they are loop and sfx\nexit 1' - memory check --example
    costCase "sfx's times name it" \
        "warn sfx's times on the native leg, its render 1.000 ms and its decode 0.020 ms of one core a second of audio: the record has no times for the machine other (KAMA_AUDIO_MACHINE): write them with tools/update-loop-cost.sh --example sfx times \"<why>\""$'\nexit 0' \
        "$oneTime" time check --example sfx record.json other native render=1.0 decode=0.02
    rm -f "$dir/sfx.json"
    lc memory record --example sfx sfx.json wasm 0.9.1136 'the first measurement' context=100 mixer=60 buffers=50 > /dev/null
    said="$(node -e 'const r = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8")); const e = r.memory.wasm.history[0]; console.log(r.measures.slice(0, 22) + "|" + [e.context, e.mixer, e.buffers].join(","))' "$dir/sfx.json" 2>&1 || true)"
    gateCase "loop-cost: sfx's new record says it is sfx's, its memory in its three parts" "examples/sfx's costs (|100,60,50" "$said"
    gateCase "loop-cost: sfx's memory record that changes nothing is refused" \
        $'FAIL the record already says 100 B, 60 B and 50 B for the wasm leg\nexit 1' \
        "$(lc memory record --example sfx sfx.json wasm 0.9.1136 again context=100 mixer=60 buffers=50)"
fi
# `instructionsCounted <loop> <record> <valgrind> <arch> <cc> <libc>`: examples/loop's render counted in the instructions it
# executes (AUD-45), `loop count` under Valgrind's cachegrind (countRuns), and held to the record's last count on this
# toolchain, the processor's architecture, the C compiler kama builds with, the C library and Valgrind: a rise fails until
# it is written down, as the memory's does. Where KAMA_AUDIO_INSTRUCTIONS=1, as on CI's Linux job, a machine with no
# valgrind fails, and so does a toolchain the record lacks; elsewhere each says so and passes. Held to a fake valgrind
# first, below.
# `instructionsCounted <program> <record> <valgrind> <arch> <cc> <libc> [<example>]` counts examples/sfx's the same way
# (AUD-30's step 7), `sfx count` at 2 and 4 times its scene.
instructionsCounted() {
    local loop="$1" record="$2" valgrind="$3" example="${7:-loop}" need=optional runs said code=0 named=()
    [ "$example" = loop ] || named=(--example "$example")
    [ "${KAMA_AUDIO_INSTRUCTIONS:-}" = 1 ] && need=required
    if ! command -v "$valgrind" > /dev/null 2>&1; then
        if [ "$need" = required ]; then
            echo "FAIL examples/$example's instructions: no $valgrind on PATH, and KAMA_AUDIO_INSTRUCTIONS=1 asks for them"
            failed=1
        else
            echo "skip no $valgrind on PATH: examples/$example's instructions are counted where Valgrind runs, Linux (AUD-45)"
        fi
        return
    fi
    if [ ! -e "$loop" ]; then
        echo "FAIL examples/$example's instructions: no release build to count"
        failed=1
        return
    fi
    if ! runs="$(countRuns "$loop" "$valgrind" "$example")"; then
        printf '%s\n' "$runs" | sed '$d'
        echo "FAIL examples/$example's instructions: $(printf '%s\n' "$runs" | tail -n 1)"
        failed=1
        return
    fi
    said="$(node "$ROOT/tools/loop-cost.mjs" instructions check ${named[@]+"${named[@]}"} "$record" "$need" "$4" "$5" "$6" \
        "$("$valgrind" --version 2>&1 | head -n 1)" "$runs" 2>&1)" && code=0 || code=$?
    echo "${said:0:5}examples/$example's instructions: ${said:5}"
    if [ "$code" != 0 ]; then
        [ "${said:0:4}" = FAIL ] || echo "FAIL tools/loop-cost.mjs instructions check: exit $code"
        failed=1
    fi
}
step "the loop's instructions: held to the record's count on a toolchain (tools/loop-cost.mjs and a fake valgrind, on crafted records)"
if ! command -v node >/dev/null 2>&1; then
    echo "skip no node on PATH"
else
    # The render's instructions a second of audio, three runs; a count is held to the last entry counted on its own
    # toolchain, its runs' median give or take three times their spread, which is none where the count is exact.
    tc=(x86_64 'clang 20.1.8' 'glibc 2.42' 'valgrind-3.25.1')
    toolchain='x86_64, clang 20.1.8, glibc 2.42 and valgrind-3.25.1'
    ins() {   # <runs> <why> [<cc>]
        printf '{"date":"2026-12-16","kama":"0.9.1136","arch":"x86_64","cc":"%s","libc":"glibc 2.42","valgrind":"valgrind-3.25.1","runs":[%s],"why":"%s"}' \
            "${3:-clang 20.1.8}" "$1" "$2"
    }
    insOf() { printf '{"instructions":{"history":[%s]}}' "$1"; }
    oneIns="$(insOf "$(ins 1000,1000,1000 first)")"
    howIns='tools/update-loop-cost.sh instructions "<why>"'
    render="the loop's render"
    costCase "a count at its record passes" \
        "ok   $render, 1000 instructions a second of audio on $toolchain, as its record says"$'\nexit 0' \
        "$oneIns" instructions check record.json required "${tc[@]}" runs=1000,1000,1000
    costCase "an instruction over its record fails, saying by how much" \
        "FAIL $render, 1001 instructions a second of audio on $toolchain: 1 over its record's 1000 (0.10 %): raising the record takes a written reason ($howIns)"$'\nexit 1' \
        "$oneIns" instructions check record.json required "${tc[@]}" runs=1001,1001,1001
    costCase "a count under its record passes, saying to lower the record" \
        "ok   $render, 999 instructions a second of audio on $toolchain: 1 under its record's 1000 (0.10 %): lower the record ($howIns)"$'\nexit 0' \
        "$oneIns" instructions check record.json required "${tc[@]}" runs=999,999,999
    costCase "a rise smaller than a hundredth of a percent says it to two figures" \
        "FAIL $render, 1000003 instructions a second of audio on $toolchain: 3 over its record's 1000000 (0.00030 %): raising the record takes a written reason ($howIns)"$'\nexit 1' \
        "$(insOf "$(ins 1000000,1000000,1000000 large)")" instructions check record.json required "${tc[@]}" runs=1000003,1000003,1000003
    costCase "an optional count over its record fails all the same" \
        "FAIL $render, 1001 instructions a second of audio on $toolchain: 1 over its record's 1000 (0.10 %): raising the record takes a written reason ($howIns)"$'\nexit 1' \
        "$oneIns" instructions check record.json optional "${tc[@]}" runs=1001,1001,1001
    costCase "the count held is its toolchain's last entry, not its largest" \
        "FAIL $render, 1001 instructions a second of audio on $toolchain: 1 over its record's 1000 (0.10 %): raising the record takes a written reason ($howIns)"$'\nexit 1' \
        "$(insOf "$(ins 1200,1200,1200 first),$(ins 1000,1000,1000 second)")" instructions check record.json required "${tc[@]}" runs=1001,1001,1001
    costCase "each toolchain is held to its own last entry" \
        "ok   $render, 1000 instructions a second of audio on $toolchain, as its record says"$'\nexit 0' \
        "$(insOf "$(ins 1000,1000,1000 first),$(ins 500,500,500 other 'clang 21.1.0')")" instructions check record.json required "${tc[@]}" runs=1000,1000,1000
    costCase "the band is the runs' own spread, three times over" \
        "ok   $render, 1007 instructions a second of audio on $toolchain, within its record's 995 to 1007"$'\nexit 0' \
        "$(insOf "$(ins 1000,1002,1001 spread)")" instructions check record.json required "${tc[@]}" runs=1007,1007,1007
    costCase "a count past the band fails" \
        "FAIL $render, 1008 instructions a second of audio on $toolchain: 1 over its record's 1007 (0.10 %): raising the record takes a written reason ($howIns)"$'\nexit 1' \
        "$(insOf "$(ins 1000,1002,1001 spread)")" instructions check record.json required "${tc[@]}" runs=1008,1008,1008
    costCase "a count's runs that differ are said, and their median is held" \
        "ok   $render, 1000 instructions a second of audio (its runs 1003, 1000 and 999) on $toolchain, as its record says"$'\nexit 0' \
        "$oneIns" instructions check record.json required "${tc[@]}" runs=1003,1000,999
    costCase "a toolchain the record lacks fails where the count is required, naming the last" \
        "FAIL $render, 1000 instructions a second of audio on x86_64, clang 21.1.0, glibc 2.42 and valgrind-3.25.1: the record has no count on that toolchain, its last on $toolchain: write one with $howIns"$'\nexit 1' \
        "$oneIns" instructions check record.json required x86_64 'clang 21.1.0' 'glibc 2.42' valgrind-3.25.1 runs=1000,1000,1000
    costCase "a toolchain the record lacks warns, and passes, where it is not" \
        "warn $render, 1000 instructions a second of audio on aarch64, clang 20.1.8, glibc 2.42 and valgrind-3.25.1: the record has no count on that toolchain, its last on $toolchain: write one with $howIns"$'\nexit 0' \
        "$oneIns" instructions check record.json optional aarch64 'clang 20.1.8' 'glibc 2.42' valgrind-3.25.1 runs=1000,1000,1000
    costCase "a count on another C library lacks its toolchain" \
        "FAIL $render, 1000 instructions a second of audio on x86_64, clang 20.1.8, glibc 2.43 and valgrind-3.25.1: the record has no count on that toolchain, its last on $toolchain: write one with $howIns"$'\nexit 1' \
        "$oneIns" instructions check record.json required x86_64 'clang 20.1.8' 'glibc 2.43' valgrind-3.25.1 runs=1000,1000,1000
    costCase "a count on another Valgrind lacks its toolchain" \
        "FAIL $render, 1000 instructions a second of audio on x86_64, clang 20.1.8, glibc 2.42 and valgrind-3.26.0: the record has no count on that toolchain, its last on $toolchain: write one with $howIns"$'\nexit 1' \
        "$oneIns" instructions check record.json required x86_64 'clang 20.1.8' 'glibc 2.42' valgrind-3.26.0 runs=1000,1000,1000
    costCase "a record with no count at all lacks every toolchain" \
        "FAIL $render, 1000 instructions a second of audio on $toolchain: the record has no count on that toolchain: write one with $howIns"$'\nexit 1' \
        "$oneMem" instructions check record.json required "${tc[@]}" runs=1000,1000,1000
    costCase "no record fails, even where the count is not required" "FAIL no record at record.json: write one with $howIns"$'\nexit 1' \
        - instructions check record.json optional "${tc[@]}" runs=1000,1000,1000
    costCase "an entry that gives no reason fails" "FAIL the last count on $toolchain, of 2026-12-16, gives no reason"$'\nexit 1' \
        "$(insOf "$(ins 1000,1000,1000 '')")" instructions check record.json required "${tc[@]}" runs=1000,1000,1000
    costCase "an entry without 3 runs fails" \
        "FAIL the last count on $toolchain, of 2026-12-16, does not give 3 runs, each a whole number of instructions"$'\nexit 1' \
        "$(insOf "$(ins 1000,1000 two)")" instructions check record.json required "${tc[@]}" runs=1000,1000,1000
    costCase "sfx's count with none on the toolchain names sfx's way to write one" \
        "warn sfx's render, 1000 instructions a second of audio on $toolchain: the record has no count on that toolchain: write one with tools/update-loop-cost.sh --example sfx instructions \"<why>\""$'\nexit 0' \
        "$oneMem" instructions check --example sfx record.json optional "${tc[@]}" runs=1000,1000,1000
    costCase "a need that is neither required nor optional fails" $'FAIL \'maybe\' is neither required nor optional\nexit 1' \
        "$oneIns" instructions check record.json maybe "${tc[@]}" runs=1000,1000,1000
    costCase "a toolchain not named in full fails" \
        $'FAIL the toolchain is not named: its architecture, C compiler, C library and Valgrind are each given\nexit 1' \
        "$oneIns" instructions check record.json required x86_64 '' 'glibc 2.42' valgrind-3.25.1 runs=1000,1000,1000
    costCase "runs not given fail" $'FAIL runs not given\nexit 1' "$oneIns" instructions check record.json required "${tc[@]}"
    costCase "2 runs fail" $'FAIL runs takes 3 counts, each a whole number of instructions, not \'1000,1000\'\nexit 1' \
        "$oneIns" instructions check record.json required "${tc[@]}" runs=1000,1000
    costCase "4 runs fail" $'FAIL runs takes 3 counts, each a whole number of instructions, not \'1000,1000,1000,1000\'\nexit 1' \
        "$oneIns" instructions check record.json required "${tc[@]}" runs=1000,1000,1000,1000
    costCase "a run of nothing fails" $'FAIL runs takes 3 counts, each a whole number of instructions, not \'0,1000,1000\'\nexit 1' \
        "$oneIns" instructions check record.json required "${tc[@]}" runs=0,1000,1000

    # `record` writes a count: with a reason, an entry the check then holds on its toolchain alone; with none, nothing;
    # one that changes nothing, refused.
    dir="$OUT/loop-cost/instructions"
    rm -rf "$dir" && mkdir -p "$dir"
    said="$(lc instructions record record.json "${tc[@]}" 0.9.1136 '' runs=1000,1000,1000)"
    if [ "$said" = $'FAIL a record takes a written reason\nexit 1' ] && [ ! -e "$dir/record.json" ]; then
        echo "ok   gate: loop-cost: an instructions record with no reason is refused, and nothing is written"
    else
        echo "FAIL gate: loop-cost: an instructions record with no reason: said '$said', or wrote a record"; failed=1
    fi
    gateCase "loop-cost: an instructions record of 2 runs is refused" \
        $'FAIL runs takes 3 counts, each a whole number of instructions, not \'1000,1000\'\nexit 1' \
        "$(lc instructions record record.json "${tc[@]}" 0.9.1136 why runs=1000,1000)"
    gateCase "loop-cost: the first instructions record says what it wrote" \
        "recorded $render on $toolchain, 1200 instructions a second of audio, in record.json"$'\nexit 0' \
        "$(lc instructions record record.json "${tc[@]}" 0.9.1136 'the first count' runs=1200,1200,1200)"
    gateCase "loop-cost: a lower instructions record says what it replaced" \
        "recorded $render on $toolchain, 1000 instructions a second of audio, in record.json, where it said 1200"$'\nexit 0' \
        "$(lc instructions record record.json "${tc[@]}" 0.9.1136 'smaller' runs=1000,1000,1000)"
    lc instructions record record.json aarch64 'clang 18.1.3' 'glibc 2.39' valgrind-3.22.0 0.9.1136 'a second toolchain' runs=900,900,900 > /dev/null
    lc memory record record.json native 0.9.1136 'beside it' context=100 buffer=50 > /dev/null
    gateCase "loop-cost: an instructions record is held on its toolchain alone, beside the memory" \
        "FAIL $render, 1001 instructions a second of audio on $toolchain: 1 over its record's 1000 (0.10 %): raising the record takes a written reason ($howIns)"$'\nexit 1'"|ok   $render, 900 instructions a second of audio on aarch64, clang 18.1.3, glibc 2.39 and valgrind-3.22.0, as its record says"$'\nexit 0'"|ok   the loop's memory on the native leg, its context 100 B and its buffer 50 B, as its record says"$'\nexit 0' \
        "$(lc instructions check record.json required "${tc[@]}" runs=1001,1001,1001)|$(lc instructions check record.json required aarch64 'clang 18.1.3' 'glibc 2.39' valgrind-3.22.0 runs=900,900,900)|$(lc memory check record.json native context=100 buffer=50)"
    gateCase "loop-cost: an instructions record that changes nothing is refused" \
        "FAIL the record already says 1000, 1000 and 1000 on $toolchain"$'\nexit 1' \
        "$(lc instructions record record.json "${tc[@]}" 0.9.1136 again runs=1000,1000,1000)"

    # A count's line as cachegrind prints it, read as the leg takes it.
    printf '==4242== Cachegrind, a high-precision tracing profiler\n==4242== \n==4242== I refs:        22,710,755\n' > "$dir/count.log"
    gateCase "countInstructions: a count read from cachegrind's line" "22710755" "$(countInstructions "$dir/count.log")"
    printf '==4242== I   refs:      47,247,859\n' > "$dir/count.log"
    gateCase "countInstructions: a count read from the older line's spacing" "47247859" "$(countInstructions "$dir/count.log")"
    printf '==4242== Cachegrind, a high-precision tracing profiler\n' > "$dir/count.log"
    gateCase "countInstructions: no count read from a run that printed none" "" "$(countInstructions "$dir/count.log")"

    # The leg on a fake valgrind: it prints the line `loop count <s>` prints, its frames FAKE_RATE a second, and a count
    # of FAKE_START plus FAKE_PER a second, on its exit status FAKE_EXIT; so a run of the leg is held without Valgrind,
    # and the count's start falls out of the two lengths or the case fails. Handed sfx, it prints `sfx count <times>`'s
    # line, its frames FAKE_RATE a time, the scene's 144,000 by default, and FAKE_PER is then a time's, 3 s of audio.
    # Its settings are in a file beside it, since a count hands Valgrind no variable of the shell's; one named PAD that
    # reaches it adds its length to each second, as a longer environment moves the stack a real count's buffers are on.
    mkdir -p "$dir/bin" "$dir/loop" "$dir/sfx"
    : > "$dir/loop/loop"
    : > "$dir/sfx/sfx"
    cat > "$dir/bin/valgrind" <<'FAKE'
#!/usr/bin/env bash
[ "$1" = --version ] && { echo valgrind-3.25.1; exit 0; }
. "$(dirname "$0")/fake.env"
s="${@: -1}"
example="$(basename "${@: -3:1}")"
each=48000
[ "$example" = sfx ] && each=144000
echo "$example: count, rendered $((s * ${FAKE_RATE:-$each})) frames at 48000 Hz offline, once"
pad="${PAD:-}"
n=$((${FAKE_START:-123457} + s * (${FAKE_PER:-1000} + ${#pad})))
n="$(echo "$n" | awk '{ s = ""; while (length($0) > 3) { s = "," substr($0, length($0) - 2) s; $0 = substr($0, 1, length($0) - 3) } print $0 s }')"
[ -n "${FAKE_SILENT:-}" ] || echo "==4242== I refs:        $n" >&2
exit "${FAKE_EXIT:-0}"
FAKE
    chmod +x "$dir/bin/valgrind"
    printf '%s' "$oneIns" > "$dir/counts.json"
    # Its lines by their first word and its verdict, run in a shell of its own so the gate's `failed` holds.
    countSaid() {   # [sfx] <KAMA_AUDIO_INSTRUCTIONS> <valgrind> <cc> [<env>=<value>...]: the loop's, or sfx's
        local example=loop
        if [ "$1" = sfx ]; then example=sfx; shift; fi
        local need="$1" vg="$2" cc="$3"
        shift 3
        printf '%s\n' "$@" | grep '^FAKE_' > "$dir/bin/fake.env" || true
        (failed=0; export "$@"; KAMA_AUDIO_INSTRUCTIONS="$need" instructionsCounted "$dir/$example/$example" "$dir/counts.json" "$vg" x86_64 "$cc" \
            'glibc 2.42' "$example" > "$dir/said"; echo "$failed" > "$dir/failed")
        echo "$(cut -d' ' -f1 "$dir/said" | tr '\n' ' ')failed $(cat "$dir/failed")"
    }
    fake="$dir/bin/valgrind"
    gateCase "instructionsCounted: a count at its record passes, its start falling out" "ok failed 0" \
        "$(countSaid 1 "$fake" 'clang 20.1.8' FAKE_PER=1000)"
    gateCase "instructionsCounted: an instruction more a second fails" "FAIL failed 1" \
        "$(countSaid 1 "$fake" 'clang 20.1.8' FAKE_PER=1001)"
    gateCase "instructionsCounted: a count is the same whatever the shell's environment" "ok failed 0" \
        "$(countSaid 1 "$fake" 'clang 20.1.8' FAKE_PER=1000 PAD=xxxxxxxx)"
    gateCase "instructionsCounted: a toolchain the record lacks fails where required" "FAIL failed 1" \
        "$(countSaid 1 "$fake" 'clang 21.1.0' FAKE_PER=1000)"
    gateCase "instructionsCounted: a toolchain the record lacks warns, and passes, where not" "warn failed 0" \
        "$(countSaid 0 "$fake" 'clang 21.1.0' FAKE_PER=1000)"
    gateCase "instructionsCounted: no valgrind fails where required" "FAIL failed 1" \
        "$(countSaid 1 "$dir/bin/no-valgrind" 'clang 20.1.8' FAKE_PER=1000)"
    gateCase "instructionsCounted: no valgrind is skipped, saying so, where not" "skip failed 0" \
        "$(countSaid 0 "$dir/bin/no-valgrind" 'clang 20.1.8' FAKE_PER=1000)"
    gateCase "instructionsCounted: a run that rendered other frames than asked fails, printing its last lines" "loop: ==4242== FAIL failed 1" \
        "$(countSaid 1 "$fake" 'clang 20.1.8' FAKE_PER=1000 FAKE_RATE=44100)"
    gateCase "instructionsCounted: a run that failed fails, printing its last lines" "loop: ==4242== FAIL failed 1" \
        "$(countSaid 1 "$fake" 'clang 20.1.8' FAKE_PER=1000 FAKE_EXIT=1)"
    gateCase "instructionsCounted: a run that printed no count fails, printing its last lines" "loop: FAIL failed 1" \
        "$(countSaid 1 "$fake" 'clang 20.1.8' FAKE_PER=1000 FAKE_SILENT=1)"
    # sfx's (AUD-30's step 7): `sfx count` at 2 and 4 times the scene, the difference over the 6 s between them, so 3,000
    # instructions a time are 1,000 a second, its record's.
    gateCase "instructionsCounted: sfx's count at its record passes, a time of the scene 3 s of audio" "ok failed 0" \
        "$(countSaid sfx 1 "$fake" 'clang 20.1.8' FAKE_PER=3000)"
    gateCase "instructionsCounted: sfx's count an instruction a second over its record fails" "FAIL failed 1" \
        "$(countSaid sfx 1 "$fake" 'clang 20.1.8' FAKE_PER=3003)"
    gateCase "instructionsCounted: sfx's run that rendered a second a time, not the scene, fails" "sfx: ==4242== FAIL failed 1" \
        "$(countSaid sfx 1 "$fake" 'clang 20.1.8' FAKE_PER=3000 FAKE_RATE=48000)"
    countSaid sfx 0 "$fake" 'clang 21.1.0' FAKE_PER=3000 > /dev/null
    # A crafted count's verdict is its own: one that set the gate's back to 0 had every failure before it forgotten.
    gateCase "instructionsCounted: a crafted count leaves the gate's own verdict" "1" \
        "$(failed=1; countSaid sfx 0 "$fake" 'clang 21.1.0' FAKE_PER=3000 > /dev/null; echo "$failed")"
    gateCase "instructionsCounted: sfx's count on a toolchain its record lacks names sfx's way to write it" \
        "warn examples/sfx's instructions: sfx's render, 1000 instructions a second of audio on x86_64, clang 21.1.0, glibc 2.42 and valgrind-3.25.1: the record has no count on that toolchain, its last on x86_64, clang 20.1.8, glibc 2.42 and valgrind-3.25.1: write one with tools/update-loop-cost.sh --example sfx instructions \"<why>\"" \
        "$(head -n 1 "$dir/said")"
    rm -f "$dir/loop/loop"
    gateCase "instructionsCounted: no release build to count fails" "FAIL failed 1" \
        "$(countSaid 0 "$fake" 'clang 20.1.8' FAKE_PER=1000)"
fi
# CI's annotations (.github/annotate.awk), on crafted output: a FAIL line an error carrying the lines after it up to the
# next verdict, a warn line a warning of its own, and an ok line saying to lower a record and the real-output leg's
# latency line a notice each, all readable without signing in; every line passed through.
step "CI's annotations: a FAIL line an error with what follows it, a warn line a warning, a fall and the real output's latency a notice (.github/annotate.awk, on crafted output)"
said="$(printf 'ok   a\nFAIL b\nits line\nwarn c, 50%% over\nits own line\nok   d\nFAIL e\nits e line\nnote f\n' |
    awk -v title=t -f "$ROOT/.github/annotate.awk" 2>&1)"
gateCase "annotate: a FAIL line an error carrying what follows it, a warn line a warning, every line passed through" \
    "ok   a"$'\n'"FAIL b"$'\n'"its line"$'\n'"::error title=t::FAIL b%0Aits line"$'\n'"warn c, 50% over"$'\n'"::warning title=t::warn c, 50%25 over"$'\n'"its own line"$'\n'"ok   d"$'\n'"FAIL e"$'\n'"its e line"$'\n'"::error title=t::FAIL e%0Aits e line"$'\n'"note f" \
    "$said"
long="warn $(printf '%01300d' 0)"
said="$(printf '%s\n' "$long" | awk -v title=t -f "$ROOT/.github/annotate.awk" 2>&1 | sed -n 2p)"
gateCase "annotate: a warning keeps its line's first 1,200 characters, as an error does" "::warning title=t::${long:0:1200}" "$said"
# A fall: an ok line saying to lower the record carries the count, and is a notice too, so a fall is read as a rise is.
said="$(printf 'ok   x: 5 under its record, 50%%: lower the record (how)\nok   y, as its record says\n' |
    awk -v title=t -f "$ROOT/.github/annotate.awk" 2>&1)"
gateCase "annotate: an ok line saying to lower the record a notice, so a fall's count is read without signing in" \
    "ok   x: 5 under its record, 50%: lower the record (how)"$'\n'"::notice title=t::ok   x: 5 under its record, 50%25: lower the record (how)"$'\n'"ok   y, as its record says" \
    "$said"
# The real-output leg's own line: what it read of the output's latency, the longest of its readings beside the open's
# (decision 87), a notice too, so a runner's readings on a run that passed are read as a failed one's are. Its other
# lines, what it ran and what a virtual output left out, are no notice.
said="$(printf 'real-output: ran\nreal-output: 48000 Hz, a period of 512; a longest latency of 4739 us, -10584 ns from the open, 100%% heard\nreal-output: a virtual output (KAMA_AUDIO_OUTPUT_VIRTUAL=1): its 1 ms rate bound left out, its rate printed\n' |
    awk -v title=t -f "$ROOT/.github/annotate.awk" 2>&1)"
gateCase "annotate: the real-output leg's latency line a notice, so a runner's readings are read on a run that passed" \
    "real-output: ran"$'\n'"real-output: 48000 Hz, a period of 512; a longest latency of 4739 us, -10584 ns from the open, 100% heard"$'\n'"::notice title=t::real-output: 48000 Hz, a period of 512; a longest latency of 4739 us, -10584 ns from the open, 100%25 heard"$'\n'"real-output: a virtual output (KAMA_AUDIO_OUTPUT_VIRTUAL=1): its 1 ms rate bound left out, its rate printed" \
    "$said"
# Whether Closure ran over a player's release JS, as `closured` asks of the tests': emscripten's runtime declares
# `ENVIRONMENT_IS_NODE`, and only Closure renames it. Held to two crafted files.
playerClosured() {   # <js> <what>
    if grep -q 'ENVIRONMENT_IS_NODE' "$1"; then
        echo "FAIL $2: $1 still names ENVIRONMENT_IS_NODE, so Closure never ran over it"
        return 1
    fi
    echo "ok   $2: Closure ran over its JS"
}
mkdir -p "$OUT/web-size"
printf 'var ENVIRONMENT_IS_NODE = typeof process == "object";\n' > "$OUT/web-size/unclosured.js"
printf 'var a="object"==typeof process;\n' > "$OUT/web-size/closured.js"
gateCase "a player's JS still naming ENVIRONMENT_IS_NODE was not run through Closure" "FAIL" \
    "$(playerClosured "$OUT/web-size/unclosured.js" crafted | cut -c1-4)"
gateCase "a player's JS that does not name it was" "ok" "$(playerClosured "$OUT/web-size/closured.js" crafted | cut -c1-2)"

# examples/loop (AUD-29's Done; decisions 88 to 90) on the tests' legs (tools/legs.sh): `loop offline`, the loop rendered
# offline and held to the file's own samples and to its golden, examples/loop/goldens/loop.hash, on every leg; and natively
# `loop live`, the loop played on miniaudio's null device through a recording device, every frame it was handed held to the
# offline render's (decision 89); on the web, after the browser leg, below. A run is held to the build it names, to its
# harness being in (out, for the player's build), and to every line its verdict needs, and fails on any FAIL or
# golden-hash line.
loopHeldAs() {   # <in or out> <log> <what> <mode> <pattern>...: each pattern a line the run must print
    local harness="$1" log="$2" what="$3" mode="$4" pattern absent=""
    shift 4
    for pattern in "^build: $mode\$" "^harness: $harness\$" "$@"; do
        grep -qE "$pattern" "$log" || absent="${absent:+$absent, }'$pattern'"
    done
    if [ -z "$absent" ] && ! grep -qE '^(FAIL|golden-hash )' "$log"; then
        echo "ok   examples/loop, $what"
    else
        echo "FAIL examples/loop, $what: ${absent:+it never printed $absent; }$(grep -E '^(FAIL|golden-hash )' "$log" | cut -c1-300 | head -2 | tr '\n' ' ')"
        failed=1
    fi
}
loopHeld() { loopHeldAs in "$@"; }
# The player's claim held by the gate too (decision 97): the clock its run reached is at or past the end it names, the
# loop's render's or sfx's scene's.
playedThrough() {   # <log> <what> [<example>, loop by default]
    local example="${3:-loop}" said reached end
    said="$(sed -nE "s/^ok   $example, play: played to ([0-9.]+) s, the (render|scene)'s end ([0-9.]+) s.*/\1 \3/p" "$1")"
    reached="${said% *}"
    end="${said#* }"
    if [ -n "$said" ] && awk -v r="$reached" -v e="$end" 'BEGIN { exit !(r + 0 >= e + 0) }'; then
        echo "ok   examples/$example, $2: its clock reached $reached s, the end $end s"
    else
        echo "FAIL examples/$example, $2: its clock did not reach the end (${said:-no line saying so})"
        failed=1
    fi
}
step "the player's clock held by the gate (playedThrough, crafted)"
mkdir -p "$OUT/played-through"
throughCase() {   # <name> <the run's line> <ok or FAIL> [<example>]
    printf '%s\n' "$2" > "$OUT/played-through/log"
    gateCase "playedThrough: $1" "$3" "$(failed=0; playedThrough "$OUT/played-through/log" crafted ${4:-} | cut -d' ' -f1)"
}
throughCase "a clock past the render's end passes" "ok   loop, play: played to 2.509 s, the render's end 2.5007 s, on the web device" ok
throughCase "a clock at it passes" "ok   loop, play: played to 2.5007 s, the render's end 2.5007 s, on the default output" ok
throughCase "a clock short of it fails" "ok   loop, play: played to 0.01 s, the render's end 2.5007 s, on the web device" FAIL
throughCase "no line saying so fails" "loop: play, 0 failed" FAIL
throughCase "sfx's clock past the scene's end passes" "ok   sfx, play: played to 3.0027 s, the scene's end 3 s, every cue made, on the web device" ok sfx
throughCase "sfx's clock short of it fails" "ok   sfx, play: played to 2.99 s, the scene's end 3 s, every cue made, on the default output" FAIL sfx
throughCase "the loop's line does not pass for sfx's" "ok   loop, play: played to 2.509 s, the render's end 2.5007 s, on the web device" FAIL sfx
for host in native wasm; do
    for mode in debug release; do
        step "examples/loop, $host, $mode"
        if [ "$host" = wasm ] && ! haveWasm; then
            echo "skip no emcc or node on PATH (run from an interactive UCRT64 shell on Windows, bash -lic)"
            continue
        fi
        if ! buildLoopLeg "$host" "$mode"; then
            echo "FAIL examples/loop, $host, $mode: it did not build"
            failed=1
            continue
        fi
        runLoopLeg "$host" "$mode" offline "$OUT/run-loop-offline-$host-$mode.log" || failed=1
        loopHeld "$OUT/run-loop-offline-$host-$mode.log" "offline, $host, $mode" "$mode" \
            '^ok   loop, offline: ' '^ok   golden loop$' '^loop: offline, 0 failed$'
        if [ "$host" = native ]; then
            runLoopLeg native "$mode" live "$OUT/run-loop-live-$mode.log" || failed=1
            loopHeld "$OUT/run-loop-live-$mode.log" "live on the null device, $mode" "$mode" \
                '^loop: live, its gain 0.5$' '^ok   loop, live: ' '^loop: live, 0 failed$'
        fi
    done
done
# The harness with AUDIO_WAV off (decision 83), natively at release: its buffer made from the file's samples by the
# example, as the player's builds without the decoder make it (`release-wav-off` and `page-no-wav`, below), its render
# held to the file and to the same golden, so that buffer is the decoder's to the bit.
noWav="^loop: its buffer made from loop.wav's samples, with no WAV decoder \(AUDIO_WAV off\)\$"
step "examples/loop, native, release, AUDIO_WAV off (its buffer made from the file's samples)"
if ! buildLoopLeg native release-wav-off; then
    echo "FAIL examples/loop, native, release, AUDIO_WAV off: it did not build"
    failed=1
else
    runLoopLeg native release-wav-off offline "$OUT/run-loop-offline-native-release-wav-off.log" || failed=1
    loopHeld "$OUT/run-loop-offline-native-release-wav-off.log" "offline, native, release, AUDIO_WAV off" release "$noWav" \
        '^ok   loop, offline: ' '^ok   golden loop$' '^loop: offline, 0 failed$'
fi

# examples/sfx (AUD-30's step 7; decisions 103 to 111 and 124) on the tests' legs (tools/legs.sh): `sfx offline`, the
# steal rule held first on crafted plays, then the scene rendered offline, each cue at its scripted frame, held to where
# each play started, to its steals, to its bed going virtual and coming back, and to its golden,
# examples/sfx/goldens/sfx.hash, on every leg, then a scene whose last play landed late and one whose cues 4 to 8 were
# made before one update rendered and held, three whose bed's cues were made two at a time before one update, as a frame
# a second late makes them, each held to the bed's rule, and the updates of a live run hitched by 610 ms replayed,
# stealing as it did; and natively `sfx live`, the scene played on miniaudio's null device through a recording device as
# a game makes its plays, each play's lead printed, and every frame held to the scene replayed offline update for update
# (decision 124), each play's choices first, as long as its latest play's lateness makes it, the hold held first on
# crafted tapes; then `sfx live --hitch 200`, the same with its frames 200 ms apart, as a game whose frames hitch, so
# plays land late, some past the scripted scene, steps start and end between two frames and a shot can be stolen before
# the frame that would start it, the run held to what the hitch makes (decision 112): its frames that far apart on the
# wall clock and each play at least its update's step late on the context's own, the guard held first on crafted runs in
# every live run. A run is held to the build it names, to its harness being in (out, for the player's build), and to
# every line its verdict needs, and fails on any FAIL or golden-hash line.
sfxHeldAs() {   # <in or out> <log> <what> <mode> <pattern>...: each pattern a line the run must print
    local harness="$1" log="$2" what="$3" mode="$4" pattern absent=""
    shift 4
    for pattern in "^build: $mode\$" "^harness: $harness\$" "$@"; do
        grep -qE "$pattern" "$log" || absent="${absent:+$absent, }'$pattern'"
    done
    if [ -z "$absent" ] && ! grep -qE '^(FAIL|golden-hash )' "$log"; then
        echo "ok   examples/sfx, $what"
    else
        echo "FAIL examples/sfx, $what: ${absent:+it never printed $absent; }$(grep -E '^(FAIL|golden-hash )' "$log" | cut -c1-300 | head -2 | tr '\n' ' ')"
        failed=1
    fi
}
sfxHeld() { sfxHeldAs in "$@"; }
for host in native wasm; do
    for mode in debug release; do
        step "examples/sfx, $host, $mode"
        if [ "$host" = wasm ] && ! haveWasm; then
            echo "skip no emcc or node on PATH (run from an interactive UCRT64 shell on Windows, bash -lic)"
            continue
        fi
        if ! buildSfxLeg "$host" "$mode"; then
            echo "FAIL examples/sfx, $host, $mode: it did not build"
            failed=1
            continue
        fi
        runSfxLeg "$host" "$mode" offline "$OUT/run-sfx-offline-$host-$mode.log" || failed=1
        sfxHeld "$OUT/run-sfx-offline-$host-$mode.log" "offline, $host, $mode" "$mode" \
            '^ok   sfx, offline: the steal rule takes the oldest of three shots stolen at the limit of 3 ' \
            '^ok   sfx, offline: 13 cues over ' '^ok   golden sfx$' \
            "^ok   sfx, offline: the shots' key ducks the steps: " "^ok   sfx, offline: the shots' send, squeezed under them, makes them bigger: " \
            "^ok   sfx, offline: the fight's snapshot turns the squeezed shots up: " \
            "^ok   sfx, offline: the shots' loudness, their bus's meter's, dulls the steps: " \
            '^ok   sfx, offline: the surface, gravel, raises the steps: ' \
            "^ok   sfx, offline: the walker's own speed raises the steps as it runs: " \
            '^ok   sfx, offline: a scene whose last play landed 40 quanta late ' \
            '^ok   sfx, offline: cues 4 to 8 made before one update, ' \
            '^ok   sfx, offline: cues 0 to 3 made before one update, the bed played far off ' \
            '^ok   sfx, offline: cues 3 to 10 made before one update, the bed sent off and brought back ' \
            '^ok   sfx, offline: cues 10 to 12 made before one update, the bed brought back and stopped ' \
            '^ok   sfx, offline: a scene keeps the playhead each update settled, ' \
            '^ok   sfx, offline: a live run hitched by 610 ms, replayed update for update, steals cues 3 and 4 by 7 and 8 ' \
            '^sfx: offline, 0 failed$'
        if [ "$host" = native ]; then
            runSfxLeg native "$mode" live "$OUT/run-sfx-live-$mode.log" || failed=1
            sfxHeld "$OUT/run-sfx-live-$mode.log" "live on the null device, $mode" "$mode" \
                '^ok   sfx, live: the hold refuses a tape with a frame changed past the scripted scene ' \
                '^ok   sfx, live: the hitch.s guard takes a run at a quarter of real time, ' \
                '^sfx: live, leads from -?[0-9]+ to -?[0-9]+ frames$' '^ok   sfx, live: the first ' '^sfx: live, 0 failed$'
            runSfxLeg native "$mode" live "$OUT/run-sfx-live-hitched-$mode.log" --hitch 200 || failed=1
            sfxHeld "$OUT/run-sfx-live-hitched-$mode.log" "live on the null device, hitched, $mode" "$mode" \
                '^sfx: live, hitched: its frames 200 ms apart$' \
                '^ok   sfx, live: the hold refuses a tape with a frame changed past the scripted scene ' \
                '^ok   sfx, live: the hitch.s guard takes a run at a quarter of real time, ' \
                '^sfx: live, hitched: its latest play landed [0-9]+ frames after its scripted frame, each at least its update.s step late, ' \
                '^sfx: live, leads from -?[0-9]+ to -?[0-9]+ frames$' '^ok   sfx, live: the first ' '^sfx: live, 0 failed$'
        fi
    done
done

# examples/bench, the listening bench (AUD-61, AUD-30's second part, step 7b): `bench offline`, its script's 41 acts
# handed to the bench with no page, on an offline context, and what is heard after each held, on every leg, at a quick
# page's pace and again at a slow one's that stalls: a hosted Mac draws the page so seldom that a level read at its
# refreshes missed what was due by 0.7 dB. Its page is held by the browser leg, at the end.
benchHeld() {   # <log> <what> <run> <pattern>...: each pattern a line the run must print, and its 36 holds
    local log="$1" what="$2" run="$3" pattern absent="" held
    shift 3
    for pattern in "^bench: $run, 0 failed\$" "$@"; do
        grep -qE "$pattern" "$log" || absent="${absent:+$absent, }'$pattern'"
    done
    held="$(grep -cE "^ok   bench, $run: .*, is heard " "$log" || true)"
    if [ -z "$absent" ] && [ "$held" = 36 ] && ! grep -q '^FAIL' "$log"; then
        echo "ok   examples/bench, $what: its script's 36 holds, each heard as due"
    else
        echo "FAIL examples/bench, $what: ${absent:+it never printed $absent; }it held $held of the script's 36 holds; $(grep '^FAIL' "$log" | cut -c1-300 | head -2 | tr '\n' ' ')"
        failed=1
    fi
}
for host in native wasm; do
    for mode in debug release; do
        step "examples/bench, $host, $mode (bench offline)"
        if [ "$host" = wasm ] && ! haveWasm; then
            echo "skip no emcc or node on PATH (run from an interactive UCRT64 shell on Windows, bash -lic)"
            continue
        fi
        flags=()
        [ "$mode" = release ] && flags+=(--release)
        to="$OUT/bench-$host-$mode/bench$EXE"
        if [ "$host" = wasm ]; then flags+=(--target WASM); to="$OUT/bench-wasm-$mode/bench.js"; fi
        if ! "$KAMA" build examples/bench/kama.json ${flags[@]+"${flags[@]}"} -o "$to" > "$OUT/build-bench-$host-$mode.log" 2>&1; then
            tail -n 20 "$OUT/build-bench-$host-$mode.log"
            echo "FAIL examples/bench, $host, $mode: it did not build"
            failed=1
            continue
        fi
        ran=("$to" offline)
        [ "$host" = wasm ] && ran=(node "$to" offline)
        log="$OUT/run-bench-offline-$host-$mode.log"
        set +e
        "${ran[@]}" 2>&1 | tr -d '\r' | tee "$log"
        status=${PIPESTATUS[0]}
        set -e
        if [ "$status" != 0 ]; then
            echo "FAIL examples/bench, $host, $mode: the run's status was $status"
            failed=1
        fi
        benchHeld "$log" "offline, $host, $mode" offline
        benchHeld "$log" "offline at a slow page's pace, $host, $mode" slowly
    done
done

# examples/sfx's costs (AUD-30's step 7; decisions 90 and 98), as the loop's: `sfx cost`, from the harness's release
# builds above, natively and on wasm under node. Its scene is played 8 times over on one offline context and one mixer,
# as a game keeps playing, each render's cues made and updates run timed, ms of one core a second of the audio it made,
# and its seven sounds' decodes the same; and the memory its offline context at the scene's options, its mixer with the
# scene's buses, sounds and walker, and its sounds' buffers draw from a counted memory. Its memory is held to
# examples/sfx/cost.json on each leg, a pointer width, and its times compared with the record of a machine that names
# itself in KAMA_AUDIO_MACHINE, warning and never failing, as the loop's are.
for host in native wasm; do
    step "examples/sfx's costs, $host, release (sfx cost)"
    if [ "$host" = wasm ] && ! haveWasm; then
        echo "skip no emcc or node on PATH (run from an interactive UCRT64 shell on Windows, bash -lic)"
        continue
    fi
    built="$OUT/sfx-native-release/sfx$EXE"
    [ "$host" = wasm ] && built="$OUT/sfx-wasm-release/sfx.js"
    if [ ! -e "$built" ]; then
        echo "FAIL examples/sfx's costs, $host: no release build to measure"
        failed=1
        continue
    fi
    log="$OUT/run-sfx-cost-$host.log"
    runSfxLeg "$host" release cost "$log" || failed=1
    sfxHeld "$log" "cost, $host, release" release \
        '^sfx: cost, render: [0-9.]* ms of one core per second of audio, the median of 3 renders of the scene 8 times over, its 104 plays in 1152000 frames at 48000 Hz offline after 2 untimed ' \
        '^sfx: cost, decode: [0-9.]* ms of one core per second of audio, the median of 3 decodes of its 7 sounds. 95040 frames at 48000 Hz ' \
        '^sfx: cost, memory: '
    if memory="$(costMemory "$log" sfx)"; then
        said="$(node tools/loop-cost.mjs memory check --example sfx "$(costRecord sfx)" "$host" $memory 2>&1)" && code=0 || code=$?
        echo "${said:0:5}examples/sfx's costs: ${said:5}"
        if [ "$code" != 0 ]; then
            [ "${said:0:4}" = FAIL ] || echo "FAIL tools/loop-cost.mjs memory check: exit $code"
            failed=1
        fi
    else
        echo "FAIL examples/sfx's costs, $host: the run never said its memory"
        failed=1
    fi
    costTimesSaid "$host" "$log" sfx
done
# `sfx count <times>` (AUD-45's way, AUD-30's step 7), the run sfx's instructions are counted on, natively at release on
# every machine, so it is held where Valgrind does not run: the scene rendered offline that many times over, once,
# saying its frames; any other shape, and a number outside 1 to 200, refused by name.
step "examples/sfx's count run, native, release (sfx count)"
sfxCountRefused() {   # <the line it must refuse with> <argument>...
    local want="$1" said shown="no times"
    shift
    said="$(cd "$OUT/sfx-native-release" && "./sfx$EXE" count "$@" 2>&1 | tr -d '\r'; echo "exit ${PIPESTATUS[0]}")"
    [ "$#" = 0 ] || shown="$(printf "'%s' " "$@" | sed 's/ $//')"
    gateCase "sfx's count refuses $shown by name" "build: release"$'\n'"harness: in"$'\n'"$want"$'\n'"exit 1" "$said"
}
if [ ! -e "$OUT/sfx-native-release/sfx$EXE" ]; then
    echo "FAIL examples/sfx's count run: no release build to run"
    failed=1
else
    said="$(cd "$OUT/sfx-native-release" && "./sfx$EXE" count 2 2>&1 | tr -d '\r'; echo "exit ${PIPESTATUS[0]}")"
    gateCase "sfx's count renders its scene twice over once, saying its frames" \
        "build: release"$'\n'"harness: in"$'\n'"sfx: count, rendered 288000 frames at 48000 Hz offline, once"$'\n'"exit 0" "$said"
    takes="FAIL sfx: count takes a whole number of times to play the scene, from 1 to 200"
    sfxCountRefused "$takes, and nothing else"
    sfxCountRefused "$takes, and nothing else" 2 2
    sfxCountRefused "$takes, not '0'" 0
    sfxCountRefused "$takes, not '201'" 201
    sfxCountRefused "$takes, not 'x'" x
fi
# `sfx live --hitch <ms>` takes a whole number from 1 to 1000 after `--hitch`, or nothing, and refuses anything else by
# name, before anything is played.
step "examples/sfx's live run's hitch, native, release (sfx live --hitch)"
sfxLiveRefused() {   # <the line it must refuse with> <argument>...
    local want="$1" said
    shift
    said="$(cd "$OUT/sfx-native-release" && "./sfx$EXE" live "$@" 2>&1 | tr -d '\r'; echo "exit ${PIPESTATUS[0]}")"
    gateCase "sfx's live run refuses '$*' by name" "build: release"$'\n'"harness: in"$'\n'"$want"$'\n'"exit 1" "$said"
}
if [ ! -e "$OUT/sfx-native-release/sfx$EXE" ]; then
    echo "FAIL examples/sfx's live run's hitch: no release build to run"
    failed=1
else
    shape="FAIL sfx: live takes nothing, or --hitch and a whole number of ms from 1 to 1000"
    range="FAIL sfx: --hitch takes a whole number of ms from 1 to 1000"
    sfxLiveRefused "$shape" --hitch
    sfxLiveRefused "$shape" --hatch 5
    sfxLiveRefused "$shape" --hitch 5 6
    sfxLiveRefused "$range, not '0'" --hitch 0
    sfxLiveRefused "$range, not '1001'" --hitch 1001
    sfxLiveRefused "$range, not 'x'" --hitch x
fi
# examples/sfx's instructions (AUD-45's way, AUD-30's step 7): `sfx count` at 2 and 4 times its scene under Valgrind's
# cachegrind, three runs, each run's difference over the 6 s between them the scene's render's instructions a second of
# audio, held to examples/sfx/cost.json on its toolchain as the loop's are; its first count, CI's Linux job's on
# fc844cf, read from this step's warning there, as the loop's first was (0eb86a7). Where KAMA_AUDIO_INSTRUCTIONS=1, as on
# that job, a missing Valgrind or a toolchain the record lacks fails.
step "examples/sfx's instructions, native, release (sfx count, under Valgrind's cachegrind)"
instructionsCounted "$OUT/sfx-native-release/sfx$EXE" "$(costRecord sfx)" valgrind "$(uname -m)" \
    "$(countCc)" "$(countLibc)" sfx

# examples/sfx's player build (AUD-30's step 7; decisions 90, 96 and 97), each mode: `--select PART=SFX_PLAYER` leaves
# the harness out, so it refuses a harness's run by name, and ships its seven sounds alone, its golden left out with the
# harness's `assets`. Its own run, `sfx play [--volume <0 to 100>]`, takes a whole number from 0 to 100 or nothing and
# refuses anything else by name, as the loop's does; it plays natively after the loop's player, below, and on the web
# after sfx's web legs.
sfxPlayRefused() {   # <the line it must refuse with> <argument>...: the debug player's run, refused by name
    local want="$1" said
    shift
    said="$(cd "$OUT/sfx-player-native-debug" && "./sfx$EXE" "$@" 2>&1 | tr -d '\r'; echo "exit ${PIPESTATUS[0]}")"
    gateCase "the sfx player refuses '$*' by name" "build: debug"$'\n'"harness: out"$'\n'"$want"$'\n'"exit 1" "$said"
}
for mode in debug release; do
    step "examples/sfx's player build, $mode (--select PART=SFX_PLAYER): no harness, its seven sounds and their records its only assets"
    player="$OUT/sfx-player-native-$mode"
    rm -rf "$player"
    flag=""
    [ "$mode" = release ] && flag="--release"
    if ! "$KAMA" build examples/sfx/kama.json $flag --select PART=SFX_PLAYER -o "$player/sfx$EXE" \
            > "$OUT/build-sfx-player-$mode.log" 2>&1; then
        tail -n 20 "$OUT/build-sfx-player-$mode.log"
        echo "FAIL examples/sfx's player build, $mode, did not build"
        failed=1
        continue
    fi
    said="$(cd "$player" && "./sfx$EXE" offline 2>&1 | tr -d '\r'; echo "exit ${PIPESTATUS[0]}")"
    gateCase "the sfx player build, $mode, refuses a harness's run by name" \
        "build: $mode"$'\n'"harness: out"$'\n'"FAIL sfx: the player's build carries no harness: the run names 'offline'"$'\n'"exit 1" \
        "$said"
    gateCase "the sfx player build, $mode, ships its seven sounds and their records alone" \
        "bed.wav shot-1.wav shot-2.wav sounds.json step-1.wav step-2.wav step-3.wav step-4.wav" \
        "$(ls "$player/assets" 2>&1 | tr '\n' ' ' | sed 's/ $//')"
    if [ "$mode" = debug ]; then
        volumeTakes="FAIL sfx: --volume takes a whole number from 0 to 100"
        playTakes="FAIL sfx: play takes nothing, or --volume and a whole number from 0 to 100"
        sfxPlayRefused "$volumeTakes, not '101'" play --volume 101
        sfxPlayRefused "$volumeTakes, not '-1'" play --volume -1
        sfxPlayRefused "$volumeTakes, not '5x'" play --volume 5x
        sfxPlayRefused "$playTakes" play --volume
        sfxPlayRefused "$playTakes" play --loud
        sfxPlayRefused "$playTakes" play --loud 0
        sfxPlayRefused "$playTakes" play --volume 0 --volume 0
        sfxPlayRefused "FAIL sfx: the player's build carries no harness: the run names 'live'" live
        sfxPlayRefused "FAIL sfx: the player's build carries no harness: the run names 'cost'" cost
        sfxPlayRefused "FAIL sfx: the player's build carries no harness: the run names 'count'" count 2
        sfxPlayRefused "FAIL sfx: no run named 'loud': the runs are 'offline', 'live', 'cost', 'count' and 'play'" loud
    fi
done

# examples/loop's costs (decisions 98 and 99): `loop cost`, from the harness's release builds above, natively and on wasm
# under node. Its memory is held to examples/loop/cost.json on each leg, a pointer width. Its times are compared with the
# record of a machine that names itself in KAMA_AUDIO_MACHINE, and noted elsewhere: a time over its record warns, naming
# the machine's load, and never fails (decision 98, amended 2026-12-14), since a time is the machine's and its load's.
for host in native wasm; do
    step "examples/loop's costs, $host, release (loop cost)"
    if [ "$host" = wasm ] && ! haveWasm; then
        echo "skip no emcc or node on PATH (run from an interactive UCRT64 shell on Windows, bash -lic)"
        continue
    fi
    built="$OUT/loop-native-release/loop$EXE"
    [ "$host" = wasm ] && built="$OUT/loop-wasm-release/loop.js"
    if [ ! -e "$built" ]; then
        echo "FAIL examples/loop's costs, $host: no release build to measure"
        failed=1
        continue
    fi
    log="$OUT/run-loop-cost-$host-1.log"
    runLoopLeg "$host" release cost "$log" || failed=1
    loopHeld "$log" "cost, $host, release" release '^loop: cost, render: ' '^loop: cost, decode: ' '^loop: cost, memory: '
    if memory="$(costMemory "$log")"; then
        said="$(node tools/loop-cost.mjs memory check "$COST_RECORD" "$host" $memory 2>&1)" && code=0 || code=$?
        echo "${said:0:5}examples/loop's costs: ${said:5}"
        if [ "$code" != 0 ]; then
            [ "${said:0:4}" = FAIL ] || echo "FAIL tools/loop-cost.mjs memory check: exit $code"
            failed=1
        fi
    else
        echo "FAIL examples/loop's costs, $host: the run never said its memory"
        failed=1
    fi
    costTimesSaid "$host" "$log"
done
# `loop count <seconds>` (AUD-45), the run the loop's instructions are counted on, natively at release on every machine,
# so it is held where Valgrind does not run: the loop rendered once for that many whole seconds, saying its frames; any
# other shape, and a number of seconds outside 1 to 600, refused by name.
step "examples/loop's count run, native, release (loop count)"
countRefused() {   # <the line it must refuse with> <argument>...
    local want="$1" said
    shift
    said="$(cd "$OUT/loop-native-release" && "./loop$EXE" count "$@" 2>&1 | tr -d '\r'; echo "exit ${PIPESTATUS[0]}")"
    local shown="no seconds"
    [ "$#" = 0 ] || shown="$(printf "'%s' " "$@" | sed 's/ $//')"
    gateCase "the loop's count refuses $shown by name" "build: release"$'\n'"harness: in"$'\n'"$want"$'\n'"exit 1" "$said"
}
if [ ! -e "$OUT/loop-native-release/loop$EXE" ]; then
    echo "FAIL examples/loop's count run: no release build to run"
    failed=1
else
    said="$(cd "$OUT/loop-native-release" && "./loop$EXE" count 2 2>&1 | tr -d '\r'; echo "exit ${PIPESTATUS[0]}")"
    gateCase "the loop's count renders 2 s once, saying its frames" \
        "build: release"$'\n'"harness: in"$'\n'"loop: count, rendered 96000 frames at 48000 Hz offline, once"$'\n'"exit 0" "$said"
    countTakes="FAIL loop: count takes a whole number of seconds from 1 to 600"
    countShape="FAIL loop: count takes one whole number of seconds, from 1 to 600, and nothing else"
    countRefused "$countTakes, not '0'" 0
    countRefused "$countTakes, not '601'" 601
    countRefused "$countTakes, not '2x'" 2x
    countRefused "$countTakes, not ''" ''
    countRefused "$countShape"
    countRefused "$countShape" 2 3
fi

# examples/loop's instructions (AUD-45): the native release build's render counted under Valgrind's cachegrind and held to
# examples/loop/cost.json on this toolchain (instructionsCounted, above). Valgrind runs on Linux; on macOS and Windows the
# leg is skipped, saying so, and CI's Linux job requires it (KAMA_AUDIO_INSTRUCTIONS=1).
step "examples/loop's instructions, native, release (loop count, under Valgrind's cachegrind)"
instructionsCounted "$OUT/loop-native-release/loop$EXE" "$COST_RECORD" valgrind "$(uname -m)" "$(countCc)" "$(countLibc)"

# The player's build (decisions 90, 96 and 97), each mode: `--select PART=LOOP_PLAYER` leaves the harness out, so it
# refuses a harness's run by name, and ships the WAV alone, its golden left out with the harness's `assets`. Its own run,
# `loop play [--volume <0 to 100>]`, takes a whole number from 0 to 100 or nothing, and refuses anything else by name; it
# plays natively after the real-output leg, below, and on the web after the loop's web legs. A third, at release with
# AUDIO_WAV off (`release-wav-off`), makes its buffer from the file's samples itself, as the page build measured without
# the decoder does (`page-no-wav`, below), and plays natively beside the others.
playRefused() {   # <the line it must refuse with> <argument>...: the debug player's run, refused by name
    local want="$1" said
    shift
    said="$(cd "$OUT/loop-player-native-debug" && "./loop$EXE" "$@" 2>&1 | tr -d '\r'; echo "exit ${PIPESTATUS[0]}")"
    gateCase "the loop's player refuses '$*' by name" "build: debug"$'\n'"harness: out"$'\n'"$want"$'\n'"exit 1" "$said"
}
for kind in debug release release-wav-off; do
    mode="${kind%%-*}"
    wav=()
    [ "$kind" = release-wav-off ] && wav=(--undefine AUDIO_WAV)
    step "examples/loop's player build, $kind (--select PART=LOOP_PLAYER${wav[*]:+ ${wav[*]}}): no harness, the WAV its only asset"
    player="$OUT/loop-player-native-$kind"
    rm -rf "$player"
    flag=""
    [ "$mode" = release ] && flag="--release"
    if ! "$KAMA" build examples/loop/kama.json $flag --select PART=LOOP_PLAYER ${wav[@]+"${wav[@]}"} -o "$player/loop$EXE" \
            > "$OUT/build-loop-player-$kind.log" 2>&1; then
        tail -n 20 "$OUT/build-loop-player-$kind.log"
        echo "FAIL examples/loop's player build, $kind, did not build"
        failed=1
        continue
    fi
    said="$(cd "$player" && "./loop$EXE" offline 2>&1 | tr -d '\r'; echo "exit ${PIPESTATUS[0]}")"
    gateCase "the loop's player build, $kind, refuses a harness's run by name" \
        "build: $mode"$'\n'"harness: out"$'\n'"FAIL loop: the player's build carries no harness: the run names 'offline'"$'\n'"exit 1" \
        "$said"
    gateCase "the loop's player build, $kind, ships the WAV alone" "loop.wav" "$(ls "$player/assets" 2>&1 | tr '\n' ' ' | sed 's/ $//')"
    if [ "$kind" = debug ]; then
        volumeTakes="FAIL loop: --volume takes a whole number from 0 to 100"
        playTakes="FAIL loop: play takes nothing, or --volume and a whole number from 0 to 100"
        playRefused "$volumeTakes, not '101'" play --volume 101
        playRefused "$volumeTakes, not '-1'" play --volume -1
        playRefused "$volumeTakes, not '5x'" play --volume 5x
        playRefused "$volumeTakes, not ''" play --volume ''
        playRefused "$playTakes" play --volume
        playRefused "$playTakes" play --loud
        playRefused "$playTakes" play --volume 0 --volume 0
        playRefused "FAIL loop: the player's build carries no harness: the run names 'cost'" cost
        playRefused "FAIL loop: the player's build carries no harness: the run names 'count'" count 2
    fi
done

# Whether this machine has an output, asked of the OS apart from the program, so a listing that wrongly answered none
# cannot excuse a skip: on macOS, system_profiler's default output device; on Linux, a sink the sound server lists
# (decision 61, revised 2026-12-09: CI's Linux runner has PulseAudio's null sink). Elsewhere the program's own listing
# decides.
osHasOutput() {
    case "$(uname -s)" in
        Darwin) [ "$(system_profiler SPAudioDataType 2>/dev/null | grep -c 'Default Output Device: Yes')" -gt 0 ] ;;
        Linux) command -v pactl > /dev/null 2>&1 && [ -n "$(pactl list short sinks 2>/dev/null)" ] ;;
        *) return 1 ;;
    esac
}
step "the real-output leg's guard asks the OS (osHasOutput, crafted)"
# Held with uname answering for the OS and a crafted pactl, the sound server's own client, first on PATH: it lists the
# sinks KAMA_AUDIO_SINKS names, a sink a line, or fails as pactl does with no server (KAMA_AUDIO_SINKS=down).
guardBin="$OUT/guard-bin"
mkdir -p "$guardBin"
printf '#!/bin/sh\nif [ "$1" = -s ]; then echo "$KAMA_AUDIO_UNAME"; else exec %s "$@"; fi\n' "$(command -v uname)" > "$guardBin/uname"
printf '#!/bin/sh\n[ "$KAMA_AUDIO_SINKS" = down ] && { echo "Connection failure: Connection refused" >&2; exit 1; }\n[ "$*" = "list short sinks" ] && [ -n "$KAMA_AUDIO_SINKS" ] && printf "%%s\\n" "$KAMA_AUDIO_SINKS"\nexit 0\n' > "$guardBin/pactl"
chmod +x "$guardBin/uname" "$guardBin/pactl"
guardCase() {   # <name> <whether it must say yes> <uname -s> <sinks, or down>
    local said=no
    PATH="$guardBin:$PATH" KAMA_AUDIO_UNAME="$3" KAMA_AUDIO_SINKS="$4" osHasOutput && said=yes
    gateCase "real output's guard: $1" "$2" "$said"
}
guardCase "on Linux, a sink the sound server lists is an output" yes Linux $'1\tkama_audio_null\tmodule-null-sink.c\ts16le 2ch 44100Hz\tIDLE'
guardCase "on Linux, a sound server with no sink has none" no Linux ""
guardCase "on Linux, no sound server running has none" no Linux down
guardCase "on Windows the program's own listing decides" no MINGW64_NT-10.0-26100 $'1\tkama_audio_null'

# CI's runners mark their outputs virtual (KAMA_AUDIO_OUTPUT_VIRTUAL=1): the leg leaves its 1 ms rate bound out there
# (decision 79), and where the OS counts underruns, CoreAudio's, the stalls' 3,000-frame ceiling too (decision 93), each
# saying so. `virtualSays <log> <mode> <uname -s>` prints a skip for each bound the leg said it left out, and a FAIL for
# each it should have said and did not, answering 1 when it printed a FAIL. The stalls are counted only in a run whose
# case passed, so a case that failed first is reported by its own FAIL alone.
virtualSays() {
    local log="$1" mode="$2" os="$3" bad=0
    if [ "${KAMA_AUDIO_OUTPUT_VIRTUAL:-}" != 1 ] || ! grep -q '^real-output: ran$' "$log"; then return 0; fi
    if grep -q '^real-output: a virtual output (KAMA_AUDIO_OUTPUT_VIRTUAL=1)' "$log"; then
        echo "skip real output's 1 ms rate bound ($mode): KAMA_AUDIO_OUTPUT_VIRTUAL=1, a hosted runner's virtual output (decision 79)"
    else
        echo "FAIL ($mode) KAMA_AUDIO_OUTPUT_VIRTUAL=1, and the real-output leg never said it heard it"
        bad=1
    fi
    if [ "$os" = Darwin ] && grep -q '^ok   real output: ' "$log"; then
        if grep -q "^real-output: a virtual output's stalls, " "$log"; then
            echo "skip real output's 3,000-frame stall ceiling ($mode): KAMA_AUDIO_OUTPUT_VIRTUAL=1, a hosted runner's virtual output drops frames of its own (decision 93)"
        else
            echo "FAIL ($mode) KAMA_AUDIO_OUTPUT_VIRTUAL=1 on CoreAudio, and the real-output leg never said it left the stall ceiling out"
            bad=1
        fi
    fi
    return $bad
}
step "the real-output leg's virtual switch, what it says it left out (virtualSays, crafted)"
# Held on crafted logs: each line virtualSays prints, named by what it says, then its answer.
virtualCase() {   # <name> <what it must say> <uname -s> <KAMA_AUDIO_OUTPUT_VIRTUAL> <the log's lines>
    local log="$OUT/virtual-crafted.log" said rc=0
    printf '%s\n' "$5" > "$log"
    said="$(KAMA_AUDIO_OUTPUT_VIRTUAL="$4" virtualSays "$log" crafted "$3")" || rc=$?
    said="$(printf '%s\n' "$said" | sed -e 's/^skip.*1 ms rate bound.*/rate left out/' \
        -e 's/^FAIL.*never said it heard it$/rate unsaid/' -e 's/^skip.*stall ceiling.*/stalls left out/' \
        -e 's/^FAIL.*never said it left the stall ceiling out$/stalls unsaid/' | paste -sd ',' -)"
    gateCase "real output's virtual switch: $1" "$2" "${said:+$said; }answers $rc"
}
virtualRate="real-output: a virtual output (KAMA_AUDIO_OUTPUT_VIRTUAL=1): its 1 ms rate bound left out, its rate printed"
virtualStalls="real-output: a virtual output's stalls, 7 underruns of 3444 frames: the 3,000-frame ceiling left out (decision 93)"
virtualOk="ok   real output: the default output runs"
virtualCase "unset, nothing is said" "answers 0" Darwin "" $'real-output: ran\n'"$virtualOk"
virtualCase "on CoreAudio, both bounds said left out" "rate left out,stalls left out; answers 0" Darwin 1 \
    "$virtualRate"$'\n'"$virtualStalls"$'\n'"$virtualOk"$'\nreal-output: ran'
virtualCase "on CoreAudio, a passed case that never said the stalls' fails" "rate left out,stalls unsaid; answers 1" Darwin 1 \
    "$virtualRate"$'\n'"$virtualOk"$'\nreal-output: ran'
virtualCase "on CoreAudio, a case that failed first is its own FAIL alone" "rate left out; answers 0" Darwin 1 \
    "$virtualRate"$'\nFAIL real output: the default output runs: its latency was 0 ns\nreal-output: ran'
virtualCase "elsewhere the stalls are not counted, so not said" "rate left out; answers 0" Linux 1 \
    "$virtualRate"$'\n'"$virtualOk"$'\nreal-output: ran'
virtualCase "a leg that never said it heard the switch fails" "rate unsaid,stalls left out; answers 1" Darwin 1 \
    "$virtualStalls"$'\n'"$virtualOk"$'\nreal-output: ran'
virtualCase "a leg that did not run says nothing" "answers 0" Darwin 1 "$virtualRate"$'\nreal-output: skipped, no output'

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
        noOutput="${noOutput:-} $mode"
    else
        echo "FAIL ($mode) the real-output leg did not run, where it listed ${listed:-no} output(s) or the OS reports one"
        failed=1
    fi
    # CI's runners mark their outputs virtual (decisions 79 and 93): what the leg left out there, said, or a FAIL.
    virtualSays "$log" "$mode" "$(uname -s)" || failed=1
done

# examples/loop's player plays natively at volume 0 (decisions 96 and 97), each mode: `loop play --volume 0`, the loop
# played on the machine's default output to the render's end, in silence, as the real-output leg writes silence. It says
# the gain its node holds, read back from the node, which is held at 0. A machine with no output skips it only where the
# real-output leg skipped the same mode in this run, the package's own listing and the OS both reporting none, and the
# player says itself that the machine has none (AUD-56): one that failed at anything else fails there too. `playSkipped
# <status> <mode> <the modes the leg skipped> <what the player printed>`, held to crafted cases first.
playSkipped() { [ "$1" != 0 ] && [[ " $3 " == *" $2 "* ]] && grep -q '^skip [a-z]*, play: this machine has no sound output' <<< "$4"; }
step "the native player's skip is the real-output leg's (playSkipped, crafted)"
unheard=$'loop: play, native\nskip loop, play: this machine has no sound output to play on'
skipCase() {   # <name> <status> <mode> <the modes the leg skipped> <whether it must skip> [what the player printed]
    local said=no
    playSkipped "$2" "$3" "$4" "${6:-$unheard}" && said=yes
    gateCase "the player's skip: $1" "$5" "$said"
}
skipCase "a run that failed where the leg skipped its mode is skipped" 1 debug " debug" yes
skipCase "a run that failed where the leg ran is not" 1 debug "" no
skipCase "a run that failed where the leg skipped the other mode is not" 1 debug " release" no
skipCase "a run that passed is held, whatever the leg did" 0 debug " debug" no
skipCase "a run that failed at something else where the leg skipped its mode is not" 1 debug " debug" no \
    $'loop: play, native\nFAIL loop, play: its asset is not beside it\nloop: play, 1 failed'
for kind in debug release release-wav-off; do
    mode="${kind%%-*}"
    step "examples/loop's player plays natively, $kind, at volume 0 (the default output, in silence)"
    player="$OUT/loop-player-native-$kind"
    log="$OUT/run-loop-play-native-$kind.log"
    if [ ! -x "$player/loop$EXE" ]; then
        echo "FAIL examples/loop's player, native, $kind: no build to play"
        failed=1
        continue
    fi
    set +e
    (cd "$player" && "./loop$EXE" play --volume 0) 2>&1 | tr -d '\r' | tee "$log"
    status=${PIPESTATUS[0]}
    set -e
    if playSkipped "$status" "$mode" "${noOutput:-}" "$(cat "$log")"; then
        echo "skip no output here: the player could not play, and the real-output leg found none ($kind)"
        continue
    fi
    if [ "$status" != 0 ]; then
        echo "FAIL examples/loop's player, native, $kind: its status was $status"
        failed=1
    fi
    made='^loop: play, native$'
    [ "$kind" = release-wav-off ] && made="$noWav"
    loopHeldAs out "$log" "the player, native, $kind, at volume 0" "$mode" '^loop: play, native$' "$made" \
        '^loop: play at volume 0, its gain 0$' '^ok   loop, play: played to [0-9.]+ s, the render.s end ' '^loop: play, 0 failed$'
    if [ "$kind" != release-wav-off ] && grep -qE "$noWav" "$log"; then
        echo "FAIL examples/loop, the player, native, $kind: it made its buffer without the WAV decoder, which its build carries"
        failed=1
    fi
    playedThrough "$log" "the player, native, $kind"
done

# examples/sfx's player plays natively at volume 0 (AUD-30's step 7; decisions 96 and 97), each mode: `sfx play --volume
# 0`, the scene played on the machine's default output as a game makes its plays, to the scene's end, in silence, its
# master's gain read back and held at 0, and skipped only as the loop's player is (playSkipped).
for mode in debug release; do
    step "examples/sfx's player plays natively, $mode, at volume 0 (the default output, in silence)"
    player="$OUT/sfx-player-native-$mode"
    log="$OUT/run-sfx-play-native-$mode.log"
    if [ ! -x "$player/sfx$EXE" ]; then
        echo "FAIL examples/sfx's player, native, $mode: no build to play"
        failed=1
        continue
    fi
    set +e
    (cd "$player" && "./sfx$EXE" play --volume 0) 2>&1 | tr -d '\r' | tee "$log"
    status=${PIPESTATUS[0]}
    set -e
    if playSkipped "$status" "$mode" "${noOutput:-}" "$(cat "$log")"; then
        echo "skip no output here: the sfx player could not play, and the real-output leg found none ($mode)"
        continue
    fi
    if [ "$status" != 0 ]; then
        echo "FAIL examples/sfx's player, native, $mode: its status was $status"
        failed=1
    fi
    sfxHeldAs out "$log" "the player, native, $mode, at volume 0" "$mode" '^sfx: play, native$' \
        "^sfx: play at volume 0, the master's gain 0\$" '^ok   sfx, play: played to [0-9.]+ s, the scene.s end 3 s, every cue made, ' \
        '^sfx: play, 0 failed$'
    playedThrough "$log" "the player, native, $mode" sfx
done

# The package's emscripten settings are its own target's alone, AUDIO_WORKLET_INSTANCE, the build a program adopts by
# name for its worklet's instance (decision 74): a package's root `emSettings` apply to every build of every consumer,
# since kama gates none of them (KAMA_GAPS.md KAUD-5), and so would a `select` value's.
step "the package's manifest"
if command -v node > /dev/null; then
    elsewhere=$(node -e '
const m = JSON.parse(require("fs").readFileSync("kama.json", "utf8")), bad = [];
if (m.emSettings) bad.push("its root");
for (const [g, values] of Object.entries(m.select || {}))
  for (const [v, e] of Object.entries(values))
    if (e.emSettings && !(g === "TARGET" && v === "AUDIO_WORKLET_INSTANCE")) bad.push(g + "." + v);
console.log(bad.join(", "));')
    if [ -n "$elsewhere" ]; then
        echo "FAIL kama.json sets emSettings in $elsewhere, which would reach builds other than the worklet's instance"
        failed=1
    else
        echo "ok   kama.json's emSettings are its AUDIO_WORKLET_INSTANCE target's alone"
    fi
else
    echo "skip no node on PATH to read kama.json"
fi

# The page route's two builds (decisions 74 and 75), each mode: the program's worklet instance first (the package's
# target, which tests/kama.json adopts, `--target AUDIO_WORKLET_INSTANCE`, as any program does), then the
# page's (WEB_PAGE), which packs it from tests/instance/ as an asset, as the browser leg's page-route run does. The
# instance must export the far side's entry points, and carry none of std::app, whose HTML5 library names `document` as
# it loads, which a worklet has not: std::app's wake (`_kama_app_wake`), which every program on its loop exports, is the
# mark of it. The page's build must carry none of the entry points.
for mode in debug release; do
    step "the page route's builds, $mode: the worklet's instance, then the page's"
    if ! haveWasm; then
        echo "skip no emcc or node on PATH"
        continue
    fi
    flag=""
    [ "$mode" = release ] && flag="--release"
    instance="$OUT/instance-$mode/audiotests-worklet.js"
    rm -f "$instance" tests/instance/audiotests-worklet.js
    if ! "$KAMA" build tests/kama.json $flag --target AUDIO_WORKLET_INSTANCE -o "$instance" \
            > "$OUT/build-instance-$mode.log" 2>&1; then
        tail -n 20 "$OUT/build-instance-$mode.log"
        echo "FAIL ($mode) the worklet's instance did not build"
        failed=1
        continue
    fi
    exported "$instance" "$mode, the worklet's instance"
    packsNone "$instance" "($mode) the worklet's instance" || true
    if grep -aq '_kama_app_wake' "$instance"; then
        echo "FAIL ($mode) the worklet's instance carries std::app, which names \`document\` as it loads"
        failed=1
    else
        echo "ok   ($mode) the worklet's instance carries none of std::app, $(wc -c < "$instance" | tr -d ' ') bytes"
    fi
    cp "$instance" tests/instance/audiotests-worklet.js
    if ! "$KAMA" build tests/kama.json $flag --target WEB_PAGE -o "$OUT/page-$mode/audiotests.js" \
            > "$OUT/build-page-$mode.log" 2>&1; then
        tail -n 20 "$OUT/build-page-$mode.log"
        echo "FAIL ($mode) the page route's build did not build"
        failed=1
        continue
    fi
    unexported "$OUT/page-$mode/audiotests.js" "$OUT/page-$mode/audiotests.wasm" "$mode, the page's"
done

# The page JS held to the release build that carries it (kyoten's rendering.md § Decided, 2026-11-17): every name a
# library hands the browser must survive Closure. js/kama_audio_web.js is the shared route's and both routes' calls,
# js/kama_audio_page.js the page route's alone, which only a build without -sAUDIO_WORKLET carries.
step "the page JS's names, held to the release builds (tools/closure-names.mjs)"
if command -v node >/dev/null 2>&1; then
    for held in "js/kama_audio_web.js $OUT/wasm-release/audiotests.js" "js/kama_audio_page.js $OUT/page-release/audiotests.js"; do
        library="${held%% *}"
        built="${held#* }"
        if [ -f "$built" ]; then
            node tools/closure-names.mjs "$library" "$built" || failed=1
        else
            echo "skip no release build for $library, $built"
        fi
    done
else
    echo "skip no node"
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
# old way, left its browser again; bounded this way, none. Given BOUNDED_GROUP, it writes the group's id there.
#
# A run that fails keeps its evidence in $OUT/evidence/web-<kind>-<mode>-<where>/, and one that passes leaves none:
# tools/stall-watch.sh runs beside each run and, at its first failed case, lists the run's processes and their threads
# and, on macOS, samples each, while the run's later cases wait out their seconds; and a Firefox run writes its audio
# graph's log there (MOZ_LOG's MediaTrackGraph, at Debug: each graph, its tracks and its drivers' switches). That is how
# Firefox losing a page's first audio stream was found (RESEARCH.md § 18.3, the end): seen twice on 2026-12-06, in none of
# 262 runs on 2026-12-07, then caught by this on its first run. A failed Firefox run whose graph log shows it is named
# Firefox's own fault (tools/firefox-stall.sh), and still fails.
#
# The bound is 300 s, or BOUNDED_SECONDS. `kama run` compiles its program first, every time, one C file after another
# (kyoten's KY-102), and the bound counts that: the tests' debug build is 116 s of it on a Mac mini M4 and near 300 s on
# the hosted Mac, where on 2026-12-31 nine of the ten debug runs were ended before their page had opened. So the tests' own
# runs are given 900 s, and a page that hangs is found that much later.
bounded() {
    perl -e '
        my $secs = shift;
        my $pid = fork() // die "bounded: fork: $!\n";
        if ($pid == 0) { setpgrp(0, 0); exec @ARGV or die "bounded: exec: $!\n"; }
        if (my $f = $ENV{BOUNDED_GROUP}) { open(my $h, ">", $f) or die "bounded: $f: $!\n"; print $h "$pid\n"; close $h; }
        $SIG{ALRM} = sub { kill "TERM", -$pid; sleep 2; kill "KILL", -$pid; waitpid($pid, 0); exit 142; };
        alarm $secs;
        waitpid($pid, 0);
        exit(($? & 127) ? 128 + ($? & 127) : $? >> 8);
    ' "${BOUNDED_SECONDS:-300}" "$@"
}
# The browsers the leg names (tools/browsers.mjs): KAMA_BROWSERS_INSTALLED=0 leaves Edge and Chrome as installed out,
# since they run as a player's, on a real GPU, which a hosted runner has none of (kyoten's web-and-native.md § Decided,
# 2026-12-08); the pinned browsers stay. Held with nothing pinned: it names none.
step "the browsers the leg names (tools/browsers.mjs)"
if command -v node >/dev/null 2>&1; then
    mkdir -p tests/out/browsers-none
    said="$(unset KAMA_BROWSER KAMA_BROWSER_LEGS
            KAMA_BROWSERS_INSTALLED=0 KAMA_BROWSERS=tests/out/browsers-none node tools/browsers.mjs run 2>/dev/null; echo "exit $?")"
    if [ "$said" = "exit 3" ]; then
        echo "ok   browsers: KAMA_BROWSERS_INSTALLED=0 names no browser as installed, so with none pinned it names none"
    else
        echo "FAIL browsers: KAMA_BROWSERS_INSTALLED=0 with none pinned said '$said', where 'exit 3'"
        failed=1
    fi
    if [ "${KAMA_BROWSERS_INSTALLED:-}" = 0 ]; then
        echo "skip Edge and Chrome as installed: KAMA_BROWSERS_INSTALLED=0, a runner with no GPU (kyoten's web-and-native.md § Decided, 2026-12-08)"
    fi
    # tools/fetch-browsers.sh fills the folder tools/browsers.mjs reads, $KAMA_BROWSERS unset: under msys2 its $HOME
    # is msys2's own, not the Windows profile node reads, and a fetch there was never found. $HOME is a crafted folder
    # here, so the case holds whatever home the shell was started with; elsewhere node reads $HOME too. From
    # kama-graphics' tools/test.sh.
    samePath() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else printf '%s\n' "$1"; fi; }
    pinned="$(unset KAMA_BROWSERS; HOME="$ROOT/tests/out/home" node tools/browsers.mjs dir 2>/dev/null | tr -d '\r' || true)"
    gateCase "tools/browsers.mjs names the folder it reads the pinned browsers from" "a folder" "${pinned:+a folder}"
    gateCase "that folder is browsers in the home node reads, \$KAMA_BROWSERS unset" \
        "$(HOME="$ROOT/tests/out/home" node -p "require('path').join(require('os').homedir(), 'browsers')" 2>/dev/null | tr -d '\r')" \
        "$pinned"
    gateCase "tools/fetch-browsers.sh fills the folder tools/browsers.mjs reads" "$(samePath "$pinned")" \
        "$(samePath "$(unset KAMA_BROWSERS; HOME="$ROOT/tests/out/home" tools/fetch-browsers.sh --dir 2>&1)")"
    if command -v cygpath >/dev/null 2>&1; then
        gateCase "under msys2, tools/fetch-browsers.sh writes that folder as msys2's tools take it" "/" \
            "$(unset KAMA_BROWSERS; tools/fetch-browsers.sh --dir 2>&1 | cut -c1)"
    fi
    fetchCases tools/fetch-browsers.sh
else
    echo "skip no node on PATH"
fi

# The browser leg, and what the gate says when it does not run (browserLegs, below): KAMA_BROWSER_LEGS=0 leaves it out,
# saying so, as CI's Linux and Windows runners run, which have no audio output for a page's context; =1 fails a leg that
# would be skipped, as CI's macOS runner runs, which holds it (kyoten's web-and-native.md § Decided, 2026-12-08,
# question 14); unset, each machine runs the browsers it has. From kyoten's tools/test.sh, as kama-graphics' is. Held on
# a crafted folder with one pinned Firefox in it, and on an empty one.
step "the browser leg's switch (KAMA_BROWSER_LEGS, browserLegs), crafted"
LEGS_LEFT_OUT="KAMA_BROWSER_LEGS=0, left out on this runner (kyoten's web-and-native.md § Decided, 2026-12-08)"
# $browsers is what tools/browsers.mjs names, else empty, the gate saying why.
browserLegs() {
    local said status=0
    browsers=""
    if ! command -v node >/dev/null 2>&1; then
        if [ "${KAMA_BROWSER_LEGS:-}" = 1 ]; then echo "FAIL the browser leg: KAMA_BROWSER_LEGS=1, and there is no node on PATH"; failed=1
        else echo "skip the browser leg: no node on PATH"; fi
        return 0
    fi
    said="$(node tools/browsers.mjs run 2> "$OUT/browsers-run.err")" || status=$?
    case "$status" in
        0)  if haveWasm; then browsers="$(tr -d '\r' <<< "$said")"
            elif [ "${KAMA_BROWSER_LEGS:-}" = 1 ]; then
                echo "FAIL the browser leg: KAMA_BROWSER_LEGS=1, and there is no emcc on PATH to build its pages"; failed=1
            else echo "skip the browser leg: no emcc or node on PATH"; fi ;;
        3)  echo "skip the browser leg: tools/browsers.mjs finds no browser (Firefox or Chrome for Testing pinned under ~/browsers, Edge or Chrome installed, or KAMA_BROWSER)" ;;
        4)  echo "skip the web device's cases, its gesture's and its page route's in a browser: $LEGS_LEFT_OUT" ;;
        5)  echo "FAIL the browser leg: KAMA_BROWSER_LEGS=1, and tools/browsers.mjs finds no browser"; failed=1 ;;
        *)  echo "FAIL tools/browsers.mjs run: exit $status: $(head -n 1 "$OUT/browsers-run.err" | tr -d '\r')"; failed=1 ;;
    esac
}
if command -v node >/dev/null 2>&1; then
    ff="$OUT/browsers-fake/firefox-160.0"
    mkdir -p "$ff/core" "$ff/firefox" "$ff/Firefox.app/Contents/MacOS" "$OUT/browsers-none"
    : > "$ff/core/firefox.exe"; : > "$ff/firefox/firefox"; : > "$ff/Firefox.app/Contents/MacOS/firefox"
    # A case: its name, what the gate must say, then KAMA_BROWSER_LEGS (or "unset"), the pinned folder, whether emcc is
    # there (haveWasm), and the browser KAMA_BROWSER names, if any.
    legsCase() {
        local name="$1" want="$2" legs="$3" pinned="$4" haswasm="$5" named="${6:-}"
        gateCase "$name" "$want" "$(failed=0
            haveWasm() { [ "$haswasm" = 1 ]; }
            if [ -n "$named" ]; then export KAMA_BROWSER="$named"; else unset KAMA_BROWSER; fi
            export KAMA_BROWSERS_INSTALLED=0 KAMA_BROWSERS="$pinned"
            if [ "$legs" = unset ]; then unset KAMA_BROWSER_LEGS; else export KAMA_BROWSER_LEGS="$legs"; fi
            browserLegs > "$OUT/legs-said.txt"
            cat "$OUT/legs-said.txt"; echo "failed=$failed named=$(grep -c . <<< "$browsers" || true)")"
    }
    leftOut="skip the web device's cases, its gesture's and its page route's in a browser: $LEGS_LEFT_OUT"
    noneFound="skip the browser leg: tools/browsers.mjs finds no browser (Firefox or Chrome for Testing pinned under ~/browsers, Edge or Chrome installed, or KAMA_BROWSER)"
    legsCase "unset, a pinned browser is named" "failed=0 named=1" unset "$OUT/browsers-fake" 1
    legsCase "unset, none pinned: the leg is skipped, saying so" "$noneFound"$'\n'"failed=0 named=0" \
        unset "$OUT/browsers-none" 1
    legsCase "0 leaves the browser leg out though one is pinned, saying so" "$leftOut"$'\n'"failed=0 named=0" \
        0 "$OUT/browsers-fake" 1
    legsCase "0 leaves it out with no emcc too, saying why" "$leftOut"$'\n'"failed=0 named=0" 0 "$OUT/browsers-fake" 0
    legsCase "0 leaves out a browser KAMA_BROWSER names" "$leftOut"$'\n'"failed=0 named=0" 0 "$OUT/browsers-none" 1 \
        "$ff/core/firefox.exe"
    legsCase "unset, KAMA_BROWSER alone is named" "failed=0 named=1" unset "$OUT/browsers-none" 1 "$ff/core/firefox.exe"
    legsCase "1 with a pinned browser names it" "failed=0 named=1" 1 "$OUT/browsers-fake" 1
    legsCase "1 with none pinned fails" \
        "FAIL the browser leg: KAMA_BROWSER_LEGS=1, and tools/browsers.mjs finds no browser"$'\n'"failed=1 named=0" \
        1 "$OUT/browsers-none" 1
    legsCase "1 with no emcc fails, a skipped leg" \
        "FAIL the browser leg: KAMA_BROWSER_LEGS=1, and there is no emcc on PATH to build its pages"$'\n'"failed=1 named=0" \
        1 "$OUT/browsers-fake" 0
    legsCase "unset with no emcc skips, saying so" "skip the browser leg: no emcc or node on PATH"$'\n'"failed=0 named=0" \
        unset "$OUT/browsers-fake" 0
    legsCase "empty, as a matrix that names none gives it, reads as unset" "failed=0 named=1" "" "$OUT/browsers-fake" 1
    legsCase "another value is refused, never read as unset" \
        "FAIL tools/browsers.mjs run: exit 2: browsers: KAMA_BROWSER_LEGS is '2', where 0, 1 or unset"$'\n'"failed=1 named=0" \
        2 "$OUT/browsers-fake" 1
else
    echo "skip no node on PATH"
fi

# The leg's runs: the web device's cases and its gesture's (decision 70) each with `main` on the page and in a worker
# (decision 63), kama's runner making the gesture's trusted click in either placement since 0.9.1097 (KR-484, KAUD-16's
# fix), and the page route's. Each is held to every case its file names.
webCases="$(grep -o '"web device: [^"]*"' tests/src/webdevice_tests.kama | sort -u | wc -l | tr -d ' ')"
gestureCases="$(grep -o '"web gesture: [^"]*"' tests/src/webgesture_tests.kama | sort -u | wc -l | tr -d ' ')"
pageCases="$(grep -o 'string name = "web page: [^"]*"' tests/src/webpage_tests.kama | sort -u | wc -l | tr -d ' ')"
rm -rf "$OUT/evidence"
# Each browser's fake output (decision 91): KAMA_AUDIO_BROWSER_OUTPUT_FAKE=1, which ci.yml sets where the browser leg runs,
# hands each browser an output that renders on the browser's own timer with no device below it (RESEARCH.md § 20.3):
# `tools/browsers.mjs fake <browser>` names its `kama run` options, none for real output (0 or unset), and refuses any
# other value. The program is told with `fake-output` after the browser's kind, and says it heard it. One case a fake
# output cannot answer, the web device's latency in Firefox, whose mock reports none, is left out by name. Real output in
# the browsers is held at this Mac's full suite.
step "each browser's fake output (KAMA_AUDIO_BROWSER_OUTPUT_FAKE, tools/browsers.mjs fake, crafted)"
fakeCase() {   # <name> <what it must say> <KAMA_AUDIO_BROWSER_OUTPUT_FAKE> <browser>
    local said rc=0
    said="$(KAMA_AUDIO_BROWSER_OUTPUT_FAKE="$3" node tools/browsers.mjs fake "$4" 2>&1)" || rc=$?
    gateCase "a fake output: $1" "$2" "$(printf '%s\n' "$said" | tr -d '\r' | paste -sd ' ' -); exit $rc"
}
fakeFirefox=/b/firefox-160.0/firefox/firefox
fakeCft=/b/chrome-157.0.8103.50/chrome-linux64/chrome
fakeCase "Firefox's mock context" "--firefox-pref media.cubeb.force_mock_context=true; exit 0" 1 "$fakeFirefox"
fakeCase "Chrome for Testing's output disabled" "--chromium-arg --disable-audio-output; exit 0" 1 "$fakeCft"
fakeCase "Edge as installed, a Chromium, its output disabled" "--chromium-arg --disable-audio-output; exit 0" 1 \
    "/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"
fakeCase "unset, real output" "; exit 0" "" "$fakeFirefox"
fakeCase "0, real output" "; exit 0" 0 "$fakeCft"
fakeCase "another value is refused" "browsers: KAMA_AUDIO_BROWSER_OUTPUT_FAKE is 'yes', where 0, 1 or unset; exit 2" yes \
    "$fakeFirefox"
# `fakeSays <log> <run's name> <browser's kind> <its fake options' count>`: on a fake output the run must say it heard
# it, and in Firefox each check it left out for the mock, which the gate prints as a skip: the web device's latency bound
# (decision 91), and the page route's 100 posts a second and catch-up within a second, which the mock's clock, slower
# than real time, cannot answer (decision 94). A FAIL for each unsaid, answering 1. A check is asked of a run whose case
# passed, so a case that failed first is its own FAIL. A run on real output that says it is on a fake one, or a run in
# another browser or on real output that left a check out, fails too.
mockSkip() {   # <log> <the case's ok line> <the check left out>
    grep -q "$2" "$1" || return 0
    if grep -q "^web-page: on Firefox's mock output, whose clock runs slower than real time, the $3 left out (decision 94)\$" "$1"; then
        echo "skip the page route's $3 in Firefox: KAMA_AUDIO_BROWSER_OUTPUT_FAKE=1, its mock's clock runs slower than real time (decision 94)"
    else
        echo "FAIL web-page in firefox: KAMA_AUDIO_BROWSER_OUTPUT_FAKE=1, and the run never said it left the $3 out"
        return 1
    fi
}
fakeSays() {
    local log="$1" name="$2" kind="$3" fake="$4" bad=0
    if grep -q "^web-device: on Firefox's mock output" "$log" && { [ "$fake" = 0 ] || [ "$kind" != firefox ]; }; then
        echo "FAIL $name in $kind: the run left the latency bound out, where its output is not Firefox's mock"
        bad=1
    fi
    if grep -q "^web-page: on Firefox's mock output" "$log" && { [ "$fake" = 0 ] || [ "$kind" != firefox ]; }; then
        echo "FAIL $name in $kind: the run left a page route's check out, where its output is not Firefox's mock"
        bad=1
    fi
    if [ "$fake" = 0 ]; then
        if grep -q "^$name: on a fake output" "$log"; then
            echo "FAIL $name in $kind: on real output, and the run said it was on a fake one"
            bad=1
        fi
        return $bad
    fi
    if ! grep -q "^$name: on a fake output (KAMA_AUDIO_BROWSER_OUTPUT_FAKE=1)\$" "$log"; then
        echo "FAIL $name in $kind: KAMA_AUDIO_BROWSER_OUTPUT_FAKE=1, and the run never said it heard it"
        bad=1
    fi
    if [ "$name" = web-device ] && [ "$kind" = firefox ] && grep -q '^ok   web device: its timestamp is known once' "$log"; then
        if grep -q "^web-device: on Firefox's mock output, which reports no latency, the timestamp's latency bound left out" "$log"; then
            echo "skip the web device's latency bound in Firefox: KAMA_AUDIO_BROWSER_OUTPUT_FAKE=1, its mock output reports none (decision 91)"
        else
            echo "FAIL web-device in firefox: KAMA_AUDIO_BROWSER_OUTPUT_FAKE=1, and the run never said it left the latency bound out"
            bad=1
        fi
    fi
    if [ "$name" = web-page ] && [ "$kind" = firefox ]; then
        mockSkip "$log" "^ok   web page: the page hands each post's buffer back" "100 posts a second" || bad=1
        mockSkip "$log" "^ok   web page: a page that stops reading for a second" "catch-up within a second" || bad=1
    fi
    return $bad
}
fakeSaysCase() {   # <name> <what it must say> <run's name> <kind> <fake options' count> <the log's lines>
    local log="$OUT/fake-crafted.log" said rc=0
    printf '%s\n' "$6" > "$log"
    said="$(fakeSays "$log" "$3" "$4" "$5")" || rc=$?
    said="$(printf '%s\n' "$said" | sed -e 's/^skip.*latency bound.*/latency left out/' \
        -e 's/^skip.*100 posts a second.*/posts left out/' -e 's/^skip.*catch-up within a second.*/catch-up left out/' \
        -e 's/^FAIL.*never said it left the 100 posts a second out$/posts unsaid/' \
        -e 's/^FAIL.*never said it left the catch-up within a second out$/catch-up unsaid/' \
        -e 's/^FAIL.*left a page route.s check out, where its output is not Firefox.s mock$/page left out wrongly/' \
        -e 's/^FAIL.*never said it heard it$/unheard/' -e 's/^FAIL.*never said it left the latency bound out$/latency unsaid/' \
        -e 's/^FAIL.*where its output is not Firefox.s mock$/latency left out wrongly/' \
        -e 's/^FAIL.*said it was on a fake one$/real said fake/' \
        | paste -sd ',' -)"
    gateCase "a fake output's run: $1" "$2" "${said:+$said; }answers $rc"
}
fakeHeard="web-device: on a fake output (KAMA_AUDIO_BROWSER_OUTPUT_FAKE=1)"
fakeLatency="web-device: on Firefox's mock output, which reports no latency, the timestamp's latency bound left out (decision 91)"
fakeStamped="ok   web device: its timestamp is known once a frame is heard, within a second of the frames asked and of now"
fakeSaysCase "real output, nothing is said" "answers 0" web-device firefox 0 "$fakeStamped"
fakeSaysCase "in Firefox, the latency bound said left out" "latency left out; answers 0" web-device firefox 2 \
    "$fakeHeard"$'\n'"$fakeLatency"$'\n'"$fakeStamped"
fakeSaysCase "in Firefox, a passed case that never said the bound's fails" "latency unsaid; answers 1" web-device firefox 2 \
    "$fakeHeard"$'\n'"$fakeStamped"
fakeSaysCase "in Firefox, a case that failed first is its own FAIL alone" "answers 0" web-device firefox 2 \
    "$fakeHeard"$'\n'"FAIL web device: its timestamp is known once a frame is heard, within a second of the frames asked and of now: no timestamp known in 8000 ms"
fakeSaysCase "in Chrome for Testing, nothing is left out" "answers 0" web-device chrome-for-testing 2 \
    "$fakeHeard"$'\n'"$fakeStamped"
fakeSaysCase "the page route, heard" "answers 0" web-page firefox 2 "web-page: on a fake output (KAMA_AUDIO_BROWSER_OUTPUT_FAKE=1)"
fakeSaysCase "a run that never said it heard it fails" "unheard; answers 1" web-gesture chrome-for-testing 2 \
    "web-gesture: ran, debug, in chrome-for-testing, main on the page"
fakeSaysCase "on real output, a run that says it is on a fake one fails" "real said fake; answers 1" web-page firefox 0 \
    "web-page: on a fake output (KAMA_AUDIO_BROWSER_OUTPUT_FAKE=1)"
fakeSaysCase "on Firefox's real output, the bound left out fails" "latency left out wrongly; answers 1" web-device firefox 0 \
    "$fakeLatency"$'\n'"$fakeStamped"
fakeSaysCase "in Chrome for Testing, the bound left out fails" "latency left out wrongly; answers 1" web-device chrome-for-testing 2 \
    "$fakeHeard"$'\n'"$fakeLatency"$'\n'"$fakeStamped"
# The page route's two checks Firefox's mock cannot answer, its clock slower than real time (decision 94).
fakePageHeard="web-page: on a fake output (KAMA_AUDIO_BROWSER_OUTPUT_FAKE=1)"
fakePosts="web-page: on Firefox's mock output, whose clock runs slower than real time, the 100 posts a second left out (decision 94)"
fakeCatchUp="web-page: on Firefox's mock output, whose clock runs slower than real time, the catch-up within a second left out (decision 94)"
fakeBack="ok   web page: the page hands each post's buffer back at its read, idle or flushing every update, so the far side makes none past its pool"
fakeStalled="ok   web page: a page that stops reading for a second finds at most 32 posts waiting, a post that outgrew its buffer having replaced it, and the far side making none past its pool, then reads what came meanwhile"
fakeSaysCase "in Firefox, the page route's two checks said left out" "posts left out,catch-up left out; answers 0" web-page \
    firefox 2 "$fakePageHeard"$'\n'"$fakePosts"$'\n'"$fakeBack"$'\n'"$fakeCatchUp"$'\n'"$fakeStalled"
fakeSaysCase "in Firefox, a passed handed-back case that never said its count's fails" "posts unsaid,catch-up left out; answers 1" \
    web-page firefox 2 "$fakePageHeard"$'\n'"$fakeBack"$'\n'"$fakeCatchUp"$'\n'"$fakeStalled"
fakeSaysCase "in Firefox, a passed stalled case that never said its catch-up's fails" "posts left out,catch-up unsaid; answers 1" \
    web-page firefox 2 "$fakePageHeard"$'\n'"$fakePosts"$'\n'"$fakeBack"$'\n'"$fakeStalled"
fakeSaysCase "in Firefox, the page's cases that failed first are their own FAILs alone" "answers 0" web-page firefox 2 \
    "$fakePageHeard"$'\n'"FAIL web page: the page hands each post's buffer back: its context was refused"$'\n'"FAIL web page: a page that stops reading for a second: its context was refused"
fakeSaysCase "in Firefox, a handed-back case that failed asks nothing of its count" "catch-up left out; answers 0" web-page \
    firefox 2 "$fakePageHeard"$'\n'"FAIL web page: the page hands each post's buffer back: its context was refused"$'\n'"$fakeCatchUp"$'\n'"$fakeStalled"
fakeSaysCase "in Chrome for Testing, the page's cases pass with nothing left out" "answers 0" web-page chrome-for-testing 2 \
    "$fakePageHeard"$'\n'"$fakeBack"$'\n'"$fakeStalled"
fakeSaysCase "on Firefox's real output, a page check left out fails" "page left out wrongly; answers 1" web-page firefox 0 \
    "$fakeCatchUp"$'\n'"$fakeStalled"
fakeSaysCase "in Chrome for Testing, a page check left out fails" "page left out wrongly; answers 1" web-page chrome-for-testing 2 \
    "$fakePageHeard"$'\n'"$fakePosts"$'\n'"$fakeBack"$'\n'"$fakeStalled"

step "the browser leg's browsers (KAMA_BROWSER_LEGS, tools/browsers.mjs)"
browserLegs
for mode in debug release; do
    [ -n "$browsers" ] || break
    step "the web device's cases, its gesture's and its page route's, $mode, in each browser (kama run --headless -- web-device, web-gesture, web-page)"
    flag=""
    [ "$mode" = release ] && flag="--release"
    # The page route's run packs this mode's worklet instance, built above.
    instanced=0
    if [ -f "$OUT/instance-$mode/audiotests-worklet.js" ]; then
        cp "$OUT/instance-$mode/audiotests-worklet.js" tests/instance/audiotests-worklet.js
        instanced=1
    fi
    while IFS= read -r browser; do
        kind="$(node tools/browsers.mjs kind "$browser" | tr -d '\r')"
        flags=()
        while IFS= read -r f; do [ -n "$f" ] && flags+=("$f"); done < <(node tools/browsers.mjs flags "$browser" | tr -d '\r')
        # Its fake output's options under KAMA_AUDIO_BROWSER_OUTPUT_FAKE=1, and the program told so (decision 91).
        fake=()
        fakeArg=()
        if ! fakeSaid="$(node tools/browsers.mjs fake "$browser" 2>&1)"; then
            echo "FAIL the browser leg in $kind, $mode: $(head -n 1 <<< "$fakeSaid" | tr -d '\r')"
            failed=1
            continue
        fi
        while IFS= read -r f; do [ -n "$f" ] && fake+=("$f"); done < <(tr -d '\r' <<< "$fakeSaid")
        [ "${#fake[@]}" -gt 0 ] && fakeArg=(fake-output)
        for run in device:page device:worker gesture:page gesture:worker page:page; do
            what="${run%%:*}"
            where="${run##*:}"
            define=()
            target=WASM
            placed="main on the page"
            if [ "$where" = worker ]; then define=(--define MAIN_IN_WORKER); placed="main in a worker"; fi
            # The page route's run (decision 75): the build without shared memory, which kama run serves unisolated, its
            # worklet instance packed in it.
            if [ "$what" = page ]; then
                target=WEB_PAGE
                placed="on the page"
                if [ "$instanced" = 0 ]; then
                    echo "FAIL the page route's cases in $kind, $mode: no worklet instance was built for them"
                    failed=1
                    continue
                fi
            fi
            # The gesture's run puts the browser's own rule back after kama's headless switch, which lets a page start
            # sound with none (RESEARCH.md § 7.2): Chromium's default, document-user-activation-required (its
            # user-gesture-required lets a top-level page's context run), and Firefox's two prefs.
            rule=()
            cases="$webCases"
            if [ "$what" = gesture ]; then
                cases="$gestureCases"
                if [ "$kind" = firefox ]; then
                    rule=(--firefox-pref media.autoplay.default=1 --firefox-pref media.autoplay.block-webaudio=true)
                else
                    rule=(--chromium-arg --autoplay-policy=document-user-activation-required)
                fi
            fi
            [ "$what" = page ] && cases="$pageCases"
            name="web-$what"
            said="the web device's cases"
            [ "$what" = gesture ] && said="the web device's gesture cases"
            [ "$what" = page ] && said="the page route's cases"
            log="$OUT/run-web-$kind-$mode-$what-$where.log"
            ev="$OUT/evidence/web-$kind-$mode-$what-$where"
            rm -rf "$ev"
            mkdir -p "$ev"
            : > "$log"
            tools/stall-watch.sh "$log" "$ev/group" "$ev" &
            watcher=$!
            mozLog=""
            [ "$kind" = firefox ] && mozLog="timestamp,MediaTrackGraph:4"
            echo "-- kama run, $browser, $mode, $placed${flags[*]:+ ${flags[*]}}${fake[*]:+ ${fake[*]}}${rule[*]:+ ${rule[*]}} -- $name $kind${fakeArg[*]:+ ${fakeArg[*]}}"
            set +e
            KAMA_BROWSER="$browser" BOUNDED_GROUP="$ev/group" BOUNDED_SECONDS=900 MOZ_LOG="$mozLog" MOZ_LOG_FILE="$ev/graph" \
                bounded "$KAMA" run tests/kama.json $flag ${define[@]+"${define[@]}"} --target "$target" \
                --headless ${flags[@]+"${flags[@]}"} ${fake[@]+"${fake[@]}"} ${rule[@]+"${rule[@]}"} \
                -- "$name" "$kind" ${fakeArg[@]+"${fakeArg[@]}"} 2>&1 | live | tee "$log"
            status=${PIPESTATUS[0]}
            set -e
            touch "$ev/end"
            wait "$watcher" || true
            passed="$(grep -c "^ok   web $what: " "$log" || true)"
            bad=1
            if [ "$status" != 0 ]; then
                echo "FAIL $said in $kind, $mode, $placed: the run's status was $status"
            elif ! grep -q "^$name: ran, $mode, in $kind, $placed\$" "$log"; then
                echo "FAIL $said in $kind, $mode: the run never said it ran a $mode build in $kind, $placed"
            elif [ "$passed" != "$cases" ] || ! grep -q "^$name: $cases cases, 0 failed\$" "$log"; then
                echo "FAIL $said in $kind, $mode, $placed: $passed of the $cases cases its file names passed"
            else
                echo "ok   $said, $cases, in $kind, $mode, $placed"
                bad=0
            fi
            fakeSays "$log" "$name" "$kind" "${#fake[@]}" || bad=1
            if [ "$bad" = 1 ]; then
                failed=1
                # Firefox's own fault, named and still a failure (tools/firefox-stall.sh; the owner, 2026-12-07).
                if [ "$kind" = firefox ] && why="$(tools/firefox-stall.sh "$ev")"; then
                    echo "     $why: run the gate again"
                fi
                echo "     its evidence is kept in $ev (what stall-watch.sh took at the first failed case; Firefox's graph log)"
            else
                rm -rf "$ev"
            fi
        done
    done <<< "$browsers"
done

# examples/loop's `loop live` on the web (decisions 89 and 92), on both routes: in each browser the leg names, debug and
# release, always on the browser's fake output (tools/browsers.mjs fake, the switch forced on), whatever this run's
# KAMA_AUDIO_BROWSER_OUTPUT_FAKE. The loop's output is read through an analyser on the worklet's node, each window found
# at its one place in the offline render and held to it frame for frame, from before START to the render's last frame,
# each read less than a window after the one before. The run is held as the native one is (loopHeld), and to the route
# it names. The isolated route is the WASM build, one build whose memory is shared; the page route is the WEB_PAGE
# build, its worklet's instance built first for the mode (the package's AUDIO_WORKLET_INSTANCE, which the example
# adopts, carrying none of std::app and none of the loop's files, decision 95) and packed from examples/loop/instance/,
# as the tests' page route is (decision 75).
for route in isolated page; do
    for mode in debug release; do
        [ -n "$browsers" ] || break 2
        target=WASM
        [ "$route" = page ] && target=WEB_PAGE
        step "examples/loop, live on the web, the $route route, $mode, in each browser (kama run --headless --target $target -- live, on its fake output)"
        flag=""
        [ "$mode" = release ] && flag="--release"
        if [ "$route" = page ]; then
            instance="$OUT/loop-instance-$mode/loop-worklet.js"
            rm -f "$instance" examples/loop/instance/loop-worklet.js
            # The instance is the player's, with none of the loop's files, which a worklet cannot fetch and kama leaves out.
            if ! "$KAMA" build examples/loop/kama.json $flag --select PART=LOOP_PLAYER \
                    --target AUDIO_WORKLET_INSTANCE -o "$instance" > "$OUT/build-loop-instance-$mode.log" 2>&1; then
                tail -n 20 "$OUT/build-loop-instance-$mode.log"
                echo "FAIL examples/loop, the page route's worklet instance, $mode: it did not build"
                failed=1
                continue
            fi
            if grep -aq '_kama_app_wake' "$instance"; then
                echo "FAIL examples/loop, the page route's worklet instance, $mode: it carries std::app, which names \`document\` as it loads"
                failed=1
                continue
            fi
            echo "ok   examples/loop, the page route's worklet instance, $mode: none of std::app, $(wc -c < "$instance" | tr -d ' ') bytes"
            packsNone "$instance" "examples/loop, the page route's worklet instance, $mode," || continue
            cp "$instance" examples/loop/instance/loop-worklet.js
        fi
        while IFS= read -r browser; do
            kind="$(node tools/browsers.mjs kind "$browser" | tr -d '\r')"
            flags=()
            while IFS= read -r f; do [ -n "$f" ] && flags+=("$f"); done < <(node tools/browsers.mjs flags "$browser" | tr -d '\r')
            fake=()
            while IFS= read -r f; do [ -n "$f" ] && fake+=("$f"); done < <(KAMA_AUDIO_BROWSER_OUTPUT_FAKE=1 node tools/browsers.mjs fake "$browser" | tr -d '\r')
            if [ "${#fake[@]}" = 0 ]; then
                echo "FAIL examples/loop, live on the web in $kind, $mode: tools/browsers.mjs names no fake output for it"
                failed=1
                continue
            fi
            log="$OUT/run-loop-web-$route-$kind-$mode.log"
            echo "-- kama run, $browser, $mode, the $route route${flags[*]:+ ${flags[*]}} ${fake[*]} -- live"
            set +e
            KAMA_BROWSER="$browser" bounded "$KAMA" run examples/loop/kama.json $flag --target "$target" --headless \
                ${flags[@]+"${flags[@]}"} "${fake[@]}" -- live 2>&1 | live | tee "$log"
            status=${PIPESTATUS[0]}
            set -e
            if [ "$status" != 0 ]; then
                echo "FAIL examples/loop, live on the web, the $route route, in $kind, $mode: the run's status was $status"
                failed=1
            fi
            loopHeld "$log" "live on the web, the $route route, in $kind, $mode" "$mode" "^loop: live, web, on the $route route\$" \
                '^ok   loop, live, web: a window ending 1 to 64 frames after the start is placed at it$' \
                '^ok   loop, live, web: every frame read' '^loop: live, 0 failed$'
        done <<< "$browsers"
        # The player (decisions 96 and 97), as a player gets it: at --release, on the same route and instance, in each
        # browser on its fake output, at volume 0. A loop of its own, so the two builds are not rebuilt in turn.
        [ "$mode" = release ] || continue
        while IFS= read -r browser; do
            kind="$(node tools/browsers.mjs kind "$browser" | tr -d '\r')"
            flags=()
            while IFS= read -r f; do [ -n "$f" ] && flags+=("$f"); done < <(node tools/browsers.mjs flags "$browser" | tr -d '\r')
            fake=()
            while IFS= read -r f; do [ -n "$f" ] && fake+=("$f"); done < <(KAMA_AUDIO_BROWSER_OUTPUT_FAKE=1 node tools/browsers.mjs fake "$browser" | tr -d '\r')
            [ "${#fake[@]}" = 0 ] && continue   # said by the live run above
            log="$OUT/run-loop-play-web-$route-$kind.log"
            echo "-- kama run, $browser, release, the player, the $route route${flags[*]:+ ${flags[*]}} ${fake[*]} -- play --volume 0"
            set +e
            KAMA_BROWSER="$browser" bounded "$KAMA" run examples/loop/kama.json --release --select PART=LOOP_PLAYER \
                --target "$target" --headless ${flags[@]+"${flags[@]}"} "${fake[@]}" -- play --volume 0 2>&1 | live | tee "$log"
            status=${PIPESTATUS[0]}
            set -e
            if [ "$status" != 0 ]; then
                echo "FAIL examples/loop, the player on the web, the $route route, in $kind: the run's status was $status"
                failed=1
            fi
            loopHeldAs out "$log" "the player on the web, the $route route, in $kind, release, at volume 0" release \
                "^loop: play, web, on the $route route\$" '^loop: play at volume 0, its gain 0$' \
                '^ok   loop, play: played to [0-9.]+ s, the render.s end ' '^loop: play, 0 failed$'
            playedThrough "$log" "the player on the web, the $route route, in $kind"
        done <<< "$browsers"
    done
done

# examples/loop's player as a player gets it (decisions 90 and 96), each web route a build of its own, held to its record
# in examples/loop/web-size.json (tools/web-size.mjs): the page route's wasm, JS and worklet instance, the loop's
# headline; the same with AUDIO_WAV off, `page-no-wav`, the player making its buffer from the file's samples, so the two
# say what the WAV decoder adds; then the isolated route's wasm and JS, what a threaded program ships instead, each part
# at brotli quality 11.
# Above its record a build fails, and raising the record takes a written reason (tools/update-web-size.sh <route>
# "<why>"); below it, it passes and says to lower it. Each is built as the player's web runs build it, at --release with
# its harness left out, and must have been run through Closure.
for route in page page-no-wav isolated; do
    step "examples/loop's player as a player gets it, the $route build: its web code held to its record"
    if ! haveWasm; then
        echo "skip no emcc or node on PATH (run from an interactive UCRT64 shell on Windows, bash -lic)"
        continue
    fi
    if ! buildPlayerWeb loop "$route"; then
        echo "FAIL examples/loop's player, the $route route, did not build for the web"
        failed=1
        continue
    fi
    if ! playerClosured "$OUT/loop-player-web-$route/loop.js" "examples/loop's player, the $route route"; then
        failed=1
        continue
    fi
    if [ "$route" != isolated ]; then
        packsNone "$OUT/loop-player-web-$route/instance/loop-worklet.js" "examples/loop's player, the $route build's worklet instance," || continue
    fi
    if parts="$(measurePlayer loop "$route")"; then
        said="$(node tools/web-size.mjs check "$(webSizeRecord loop)" "$route" "$(emccVersion)" $parts)" && code=0 || code=$?
        echo "${said:0:5}examples/loop's player as a player gets it: ${said:5}"
        if [ "$code" != 0 ]; then
            [ "${said:0:4}" = FAIL ] || echo "FAIL tools/web-size.mjs check: exit $code"
            failed=1
        fi
    else
        echo "FAIL examples/loop's player, the $route route, could not be measured: $parts"
        failed=1
    fi
done

# examples/sfx's player as a player gets it (AUD-30's step 7; decisions 90 and 96), each web route a build of its own,
# as the loop's, held to its record in examples/sfx/web-size.json (tools/web-size.mjs --example sfx): the page route's
# wasm, JS and worklet instance, the headline of the sound tier's rows in FEATURES.md, then the isolated route's wasm
# and JS, each part at brotli quality 11, without its seven sounds. Above its record a build fails, and raising the
# record takes a written reason (tools/update-web-size.sh --example sfx <route> "<why>"); below it, it passes and says
# to lower it. Each is built as the player's web runs build it, at --release with its harness left out, and must have
# been run through Closure.
for route in page isolated; do
    step "examples/sfx's player as a player gets it, the $route build: its web code held to its record"
    if ! haveWasm; then
        echo "skip no emcc or node on PATH (run from an interactive UCRT64 shell on Windows, bash -lic)"
        continue
    fi
    if ! buildPlayerWeb sfx "$route"; then
        echo "FAIL examples/sfx's player, the $route route, did not build for the web"
        failed=1
        continue
    fi
    if ! playerClosured "$OUT/sfx-player-web-$route/sfx.js" "examples/sfx's player, the $route route"; then
        failed=1
        continue
    fi
    if [ "$route" = page ]; then
        packsNone "$OUT/sfx-player-web-$route/instance/sfx-worklet.js" "examples/sfx's player, the $route build's worklet instance," || continue
    fi
    if parts="$(measurePlayer sfx "$route")"; then
        said="$(node tools/web-size.mjs check --example sfx "$(webSizeRecord sfx)" "$route" "$(emccVersion)" $parts)" && code=0 || code=$?
        echo "${said:0:5}examples/sfx's player as a player gets it: ${said:5}"
        if [ "$code" != 0 ]; then
            [ "${said:0:4}" = FAIL ] || echo "FAIL tools/web-size.mjs check: exit $code"
            failed=1
        fi
    else
        echo "FAIL examples/sfx's player, the $route route, could not be measured: $parts"
        failed=1
    fi
done

# examples/loop's page (decisions 12 and 100): its loader, examples/loop/site/index.html, picks the program's route at
# start by `crossOriginIsolated`. The site a host serves is assembled from it and the player's two builds above, each in
# its route's folder, `isolated/` and `page/`, and served by tools/route-page.mjs in each browser the leg names, once
# with COOP and COEP, where the page must be isolated and pick the isolated route, and once without, where it must not
# be and must pick the page route; each must play the loop through on the browser's fake output, as the player's runs
# above do. The isolated serving passes the player's arguments in the page's query, `play --volume 0`, as `kama run` does,
# and the plain one passes none, as a player's page is opened, where the loader's default must play `play`, at volume
# 100 on the fake output, its gain 0.5, as the live runs above play it.
step "examples/loop's page: its loader picks the route by crossOriginIsolated, served with COOP and COEP and without, in each browser"
if [ -z "$browsers" ]; then
    echo "skip examples/loop's page: no browser leg here (said above)"
elif [ ! -f "$OUT/loop-player-web-isolated/loop.js" ] || [ ! -f "$OUT/loop-player-web-page/loop.js" ]; then
    echo "FAIL examples/loop's page: the player's two builds are not there to serve (said above)"
    failed=1
elif [ ! -f examples/loop/site/index.html ]; then
    echo "FAIL examples/loop's page: examples/loop/site/index.html, its loader, is not there"
    failed=1
else
    # tools/route-page.mjs held first on crafted sites, in each browser, so a run that fails says so: a program's status
    # is the run's, its lines printed before it; an abort ends the run with 134; a file the page cannot load, a loader
    # naming a build that is not there, ends it at once with 1, saying which; and the page's batches are printed in the
    # order it sent them, one that arrives early held until those before it have, since an asynchronous post can
    # overtake an earlier one. That page posts its own two batches, the second first, each synchronously.
    crafted="$OUT/route-page-crafted"
    rm -rf "$crafted"
    mkdir -p "$crafted/exit" "$crafted/abort" "$crafted/missing" "$crafted/order"
    craftedPage() {   # <folder> <its script>
        printf '<!doctype html>\n<html>\n<head><meta charset="utf-8"></head>\n<body><script>%s</script></body>\n</html>\n' "$2" > "$1/index.html"
    }
    craftedPage "$crafted/exit" "Module.print('crafted: its own line'); Module.onExit(3);"
    craftedPage "$crafted/abort" "Module.onAbort('crafted');"
    craftedPage "$crafted/missing" "var s = document.createElement('script'); s.src = 'page/loop.js'; document.body.appendChild(s);"
    craftedPage "$crafted/order" "function post(seq, items) { var x = new XMLHttpRequest(); x.open('POST', '__route_page', false); \
x.send(JSON.stringify({ 'seq': seq, 'items': items })); } post(2, [['out', 'crafted: second'], ['exit', '0']]); \
post(1, [['out', 'crafted: first']]);"
    routeCase() {   # <name> <folder> <what it must say, its lines then its status, |-joined, the page's address as <page>>
        local said
        said="$(set +e; bounded node tools/route-page.mjs "$2" "$browser" --plain ${flags[@]+"${flags[@]}"} 2>&1 | live \
                | sed -E 's#http://127\.0\.0\.1:[0-9]+/[0-9a-f]{32}/#<page>/#g'; echo "exit ${PIPESTATUS[0]}")"
        gateCase "tools/route-page.mjs in $kind: $1" "$3" "$(tr '\n' '|' <<< "$said" | sed 's/|$//')"
    }
    unisolated="route-page: served without COOP and COEP, crossOriginIsolated false"
    site="$OUT/loop-site"
    rm -rf "$site"
    mkdir -p "$site/isolated" "$site/page"
    cp examples/loop/site/index.html "$site/"
    for route in isolated page; do
        cp "$OUT/loop-player-web-$route/loop.js" "$OUT/loop-player-web-$route/loop.wasm" \
            "$OUT/loop-player-web-$route/loop.data" "$site/$route/"
    done
    while IFS= read -r browser; do
        kind="$(node tools/browsers.mjs kind "$browser" | tr -d '\r')"
        flags=()
        while IFS= read -r f; do [ -n "$f" ] && flags+=("$f"); done < <(node tools/browsers.mjs flags "$browser" | tr -d '\r')
        fake=()
        while IFS= read -r f; do [ -n "$f" ] && fake+=("$f"); done < <(KAMA_AUDIO_BROWSER_OUTPUT_FAKE=1 node tools/browsers.mjs fake "$browser" | tr -d '\r')
        if [ "${#fake[@]}" = 0 ]; then
            echo "FAIL examples/loop's page in $kind: tools/browsers.mjs names no fake output for it"
            failed=1
            continue
        fi
        routeCase "a program's status is the run's, its lines printed first" "$crafted/exit" "$unisolated|crafted: its own line|exit 3"
        routeCase "an abort ends the run with 134" "$crafted/abort" "$unisolated|exit 134"
        routeCase "a file the page cannot load ends the run with 1, saying which" "$crafted/missing" \
            "$unisolated|the page could not load <page>/page/loop.js|exit 1"
        routeCase "the page's batches are printed in the order it sent them" "$crafted/order" \
            "$unisolated|crafted: first|crafted: second|exit 0"
        for served in isolated plain; do
            if [ "$served" = isolated ]; then
                how="with COOP and COEP"; seen=true; route=isolated; asked=(play --volume 0); gain='at volume 0, its gain 0'
            else
                how="without COOP and COEP"; seen=false; route=page; asked=(); gain='at volume 100, its gain 0.5'
            fi
            log="$OUT/run-loop-site-$served-$kind.log"
            echo "-- tools/route-page.mjs, $browser, served $how${flags[*]:+ ${flags[*]}} ${fake[*]} --${asked[*]:+ ${asked[*]}}"
            set +e
            bounded node tools/route-page.mjs "$site" "$browser" "--$served" ${flags[@]+"${flags[@]}"} "${fake[@]}" \
                -- ${asked[@]+"${asked[@]}"} 2>&1 | live | tee "$log"
            status=${PIPESTATUS[0]}
            set -e
            if [ "$status" != 0 ]; then
                echo "FAIL examples/loop's page served $how, in $kind: the run's status was $status"
                failed=1
            fi
            loopHeldAs out "$log" "its page served $how, in $kind: the loader picked the $route route and the player played it" \
                release "^route-page: served $how, crossOriginIsolated $seen\$" "^loop: play, web, on the $route route\$" \
                "^loop: play $gain\$" '^ok   loop, play: played to [0-9.]+ s, the render.s end ' '^loop: play, 0 failed$'
            playedThrough "$log" "its page served $how, in $kind"
        done
    done <<< "$browsers"
fi

# examples/sfx's `sfx live` on the web (AUD-30's step 7; decisions 89, 92, 111 and 124), on both routes: in each browser the
# leg names, debug and release, always on the browser's fake output, as the loop's live runs are, and at release hitched
# too (`--hitch 200`), as natively, held to what the hitch makes (decision 112), which on Firefox's mock output is held on
# the mock's own clock (decision 94), and hitched by a second (`--hitch 1000`), whose silences between two footsteps
# outlast any window an analyser holds. The scene's cues are made as a game makes its plays and each play's lead
# printed; its output is recorded by a worklet node of the page's own on the package's, each quantum once and in the
# order the browser rendered them, until the tape holds the last frame of the scene replayed offline update for update
# (decision 124), as long as its latest play's lateness makes it, and 4,096 more, and the tape held to that render, each
# play's choices first, then each channel bit for bit.
# The reader the run had first, an analyser's windows
# placed by what they hold, could place none that held only silence where it overlapped the last: CI's macOS leg failed
# on it once at 200 ms (run 50718554961), and at 1,000 ms every run tried did. The run is held as the native one is
# (sfxHeld), and to the route it names. The page route's worklet
# instance is built first for the mode, from the player's part with none of the example's files (decision 95), and
# packed from examples/sfx/instance/.
for route in isolated page; do
    for mode in debug release; do
        [ -n "$browsers" ] || break 2
        target=WASM
        [ "$route" = page ] && target=WEB_PAGE
        step "examples/sfx, live on the web, the $route route, $mode, in each browser (kama run --headless --target $target -- live, on its fake output)"
        flag=""
        [ "$mode" = release ] && flag="--release"
        if [ "$route" = page ]; then
            instance="$OUT/sfx-instance-$mode/sfx-worklet.js"
            rm -f "$instance" examples/sfx/instance/sfx-worklet.js
            if ! "$KAMA" build examples/sfx/kama.json $flag --select PART=SFX_PLAYER \
                    --target AUDIO_WORKLET_INSTANCE -o "$instance" > "$OUT/build-sfx-instance-$mode.log" 2>&1; then
                tail -n 20 "$OUT/build-sfx-instance-$mode.log"
                echo "FAIL examples/sfx, the page route's worklet instance, $mode: it did not build"
                failed=1
                continue
            fi
            if grep -aq '_kama_app_wake' "$instance"; then
                echo "FAIL examples/sfx, the page route's worklet instance, $mode: it carries std::app, which names \`document\` as it loads"
                failed=1
                continue
            fi
            echo "ok   examples/sfx, the page route's worklet instance, $mode: none of std::app, $(wc -c < "$instance" | tr -d ' ') bytes"
            packsNone "$instance" "examples/sfx, the page route's worklet instance, $mode," || continue
            cp "$instance" examples/sfx/instance/sfx-worklet.js
        fi
        while IFS= read -r browser; do
            kind="$(node tools/browsers.mjs kind "$browser" | tr -d '\r')"
            flags=()
            while IFS= read -r f; do [ -n "$f" ] && flags+=("$f"); done < <(node tools/browsers.mjs flags "$browser" | tr -d '\r')
            fake=()
            while IFS= read -r f; do [ -n "$f" ] && fake+=("$f"); done < <(KAMA_AUDIO_BROWSER_OUTPUT_FAKE=1 node tools/browsers.mjs fake "$browser" | tr -d '\r')
            if [ "${#fake[@]}" = 0 ]; then
                echo "FAIL examples/sfx, live on the web in $kind, $mode: tools/browsers.mjs names no fake output for it"
                failed=1
                continue
            fi
            # At --release it plays hitched too, its frames 200 ms apart, so plays land late, past the scripted scene, and
            # 1,000 ms apart, so more than 0.68 s of silence lies between two footsteps.
            for hitch in 0 200 1000; do
                [ "$hitch" = 0 ] || [ "$mode" = release ] || continue
                args=(live)
                what="live on the web, the $route route, in $kind, $mode"
                hitched='^sfx: live, web, on the '
                landed='^sfx: live, web, on the '
                log="$OUT/run-sfx-web-$route-$kind-$mode.log"
                if [ "$hitch" != 0 ]; then
                    args+=(--hitch "$hitch")
                    what="live on the web, hitched by $hitch ms, the $route route, in $kind, $mode"
                    hitched="^sfx: live, hitched: its frames $hitch ms apart\$"
                    landed="^sfx: live, hitched: its latest play landed [0-9]+ frames after its scripted frame, each at least its update.s step late, "
                    log="$OUT/run-sfx-web-$route-$kind-$mode-hitched-$hitch.log"
                fi
                echo "-- kama run, $browser, $mode, the $route route${flags[*]:+ ${flags[*]}} ${fake[*]} -- ${args[*]}"
                set +e
                KAMA_BROWSER="$browser" bounded "$KAMA" run examples/sfx/kama.json $flag --target "$target" --headless \
                    ${flags[@]+"${flags[@]}"} "${fake[@]}" -- "${args[@]}" 2>&1 | live | tee "$log"
                status=${PIPESTATUS[0]}
                set -e
                if [ "$status" != 0 ]; then
                    echo "FAIL examples/sfx, $what: the run's status was $status"
                    failed=1
                fi
                sfxHeld "$log" "$what" "$mode" "^sfx: live, web, on the $route route\$" "$hitched" "$landed" \
                    '^sfx: live, web, the recorder: [0-9]+ of [0-9]+ quanta read a currentFrame behind its own count, its first [0-9]+ frames behind the greatest$' \
                    '^ok   sfx, live, web: the hold refuses a tape begun at the first sound, ' \
                    '^ok   sfx, live, web: the reader keeps a silence of 40,960 frames between two sounds frame for frame, ' \
                    '^ok   sfx, live, web: the hitch.s guard takes a run at a quarter of real time, ' \
                    '^sfx: live, leads from -?[0-9]+ to -?[0-9]+ frames$' '^ok   sfx, live, web: the scene read in ' '^sfx: live, 0 failed$'
            done
        done <<< "$browsers"
        # The player (decisions 96 and 97), as a player gets it: at --release, on the same route and instance, in each
        # browser on its fake output, at volume 0, as the loop's is.
        [ "$mode" = release ] || continue
        while IFS= read -r browser; do
            kind="$(node tools/browsers.mjs kind "$browser" | tr -d '\r')"
            flags=()
            while IFS= read -r f; do [ -n "$f" ] && flags+=("$f"); done < <(node tools/browsers.mjs flags "$browser" | tr -d '\r')
            fake=()
            while IFS= read -r f; do [ -n "$f" ] && fake+=("$f"); done < <(KAMA_AUDIO_BROWSER_OUTPUT_FAKE=1 node tools/browsers.mjs fake "$browser" | tr -d '\r')
            [ "${#fake[@]}" = 0 ] && continue   # said by the live run above
            log="$OUT/run-sfx-play-web-$route-$kind.log"
            echo "-- kama run, $browser, release, the player, the $route route${flags[*]:+ ${flags[*]}} ${fake[*]} -- play --volume 0"
            set +e
            KAMA_BROWSER="$browser" bounded "$KAMA" run examples/sfx/kama.json --release --select PART=SFX_PLAYER \
                --target "$target" --headless ${flags[@]+"${flags[@]}"} "${fake[@]}" -- play --volume 0 2>&1 | live | tee "$log"
            status=${PIPESTATUS[0]}
            set -e
            if [ "$status" != 0 ]; then
                echo "FAIL examples/sfx, the player on the web, the $route route, in $kind: the run's status was $status"
                failed=1
            fi
            sfxHeldAs out "$log" "the player on the web, the $route route, in $kind, release, at volume 0" release \
                "^sfx: play, web, on the $route route\$" "^sfx: play at volume 0, the master's gain 0\$" \
                '^ok   sfx, play: played to [0-9.]+ s, the scene.s end 3 s, every cue made, ' '^sfx: play, 0 failed$'
            playedThrough "$log" "the player on the web, the $route route, in $kind" sfx
        done <<< "$browsers"
    done
done

# examples/bench's page (AUD-61, AUD-30's second part, step 7b) in each browser, on the package's two web routes, debug
# and release, under `kama run --headless`, on its fake output, so nothing is heard: `bench check`, the same script made
# as a hand makes it, by the page's own events on its own controls, what is heard after each act held, and the page's text
# held to what the bench reads.
# The script waits on the audio clock, which Firefox's mock runs at half the pace of real time here (decision 94), 80 s in
# all, and far slower on a loaded hosted Mac (2027-01-02, run 53268386354: 34 and 35 of its 36 holds in the 240 s it then had
# for all of them). So a page fails once one act takes 120 s, and its run, which compiles it first, is given 900.
for route in isolated page; do
    for mode in debug release; do
        [ -n "$browsers" ] || break 2
        target=WASM
        [ "$route" = page ] && target=WEB_PAGE
        step "examples/bench's page, the $route route, $mode, in each browser (kama run --headless --target $target -- check, on its fake output)"
        flag=""
        [ "$mode" = release ] && flag="--release"
        if [ "$route" = page ]; then
            instance="$OUT/bench-instance-$mode/bench-worklet.js"
            rm -f "$instance" examples/bench/instance/bench-worklet.js
            if ! "$KAMA" build examples/bench/kama.json $flag --target AUDIO_WORKLET_INSTANCE -o "$instance" \
                    > "$OUT/build-bench-instance-$mode.log" 2>&1; then
                tail -n 20 "$OUT/build-bench-instance-$mode.log"
                echo "FAIL examples/bench, the page route's worklet instance, $mode: it did not build"
                failed=1
                continue
            fi
            cp "$instance" examples/bench/instance/bench-worklet.js
        fi
        while IFS= read -r browser; do
            kind="$(node tools/browsers.mjs kind "$browser" | tr -d '\r')"
            flags=()
            while IFS= read -r f; do [ -n "$f" ] && flags+=("$f"); done < <(node tools/browsers.mjs flags "$browser" | tr -d '\r')
            fake=()
            while IFS= read -r f; do [ -n "$f" ] && fake+=("$f"); done < <(KAMA_AUDIO_BROWSER_OUTPUT_FAKE=1 node tools/browsers.mjs fake "$browser" | tr -d '\r')
            if [ "${#fake[@]}" = 0 ]; then
                echo "FAIL examples/bench's page, in $kind, $mode: tools/browsers.mjs names no fake output for it"
                failed=1
                continue
            fi
            log="$OUT/run-bench-web-$route-$kind-$mode.log"
            echo "-- kama run, $browser, $mode, the $route route${flags[*]:+ ${flags[*]}} ${fake[*]} -- check"
            set +e
            KAMA_BROWSER="$browser" BOUNDED_SECONDS=900 bounded "$KAMA" run examples/bench/kama.json $flag --target "$target" --headless \
                ${flags[@]+"${flags[@]}"} "${fake[@]}" -- check 2>&1 | live | tee "$log"
            status=${PIPESTATUS[0]}
            set -e
            if [ "$status" != 0 ]; then
                echo "FAIL examples/bench's page, the $route route, in $kind, $mode: the run's status was $status"
                failed=1
            fi
            benchHeld "$log" "its page, the $route route, in $kind, $mode" check "^bench: check, on the $route route\$" \
                "^ok   bench, check: the page's text is what the bench reads, each source's place, levels and pitch, [1-9][0-9]* times\$"
        done <<< "$browsers"
    done
done

echo
if [ "$failed" = 0 ]; then echo "test: all passed"; else echo "test: FAILED"; fi
exit "$failed"
