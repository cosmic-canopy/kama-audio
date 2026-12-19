#!/bin/sh
# check-features.sh [<root>] — FEATURES.md, the feature map, stays complete and honest.
#
# The map is one row per feature (the design pass, area 5, 2026-11-15; ported from @kama/graphics' guard). A row that
# drifts — a status outside the set, an example nothing schedules, a test that does not exist, a budget claimed before
# anything was measured — makes the map a wish list. So the invariants are structural:
#   1. The examples table names each example once, and each is scheduled by a live AUD row in ROADMAP.md (or `shipped`).
#   2. Every feature row has the seven cells, and its feature name is unique.
#   3. Its status is `planned`, `partial` or `built`; a `partial` row marks a built rung ✓, and a `planned` one none.
#   4. Its example is a declared one, or `asked`; and every declared example is some row's.
#   5. Its test is a kebab-case name, unique, and once a rung is built, something holds it by that name (AUD-29's
#      step 6; kama-graphics' guard, kyoten's rendering.md § Decided, 2026-11-20): its golden, `tests/goldens/<test>.hash`,
#      or named cases, each printed as `<test>: …` or `<test>, …`. A word that merely appears somewhere in `tests/` holds
#      nothing.
#   6. Its budget is `—` while planned, and once a rung is built the measurement its example's rows share (decisions 90,
#      96 and 98), held to that example's records, its example the row's own:
#      - `<n.n> KB · <n.nn> MB, the <example>'s`: the page route's web code, the latest `code` of examples/<example>/
#        web-size.json's `page` build for some emcc, in KB of 1,000 bytes to one decimal; and the audio's memory on the
#        web, the latest `context` of examples/<example>/cost.json's `memory.wasm` and, where the record has one, the
#        latest `mixer`, sfx's (AUD-30's step 7), in MB of 1,000,000 bytes to two: what the sounds' own buffers draw,
#        content as the loop's WAV is, is apart;
#      - `<n.n> KB, what <flag> adds to the <example>'s`, a feature behind a flag (decision 90): the page build less the
#        page build without it, `page-no-<flag>` in lower case, for the same emcc.
#      Either may be followed by `; ` and the cost's causes, which this guard does not read.
#
# The root is the repository's unless one is given, which is how the gate holds this guard to crafted maps.
set -u

if [ $# -gt 0 ]; then ROOT=$(CDPATH= cd -- "$1" && pwd) || exit 1
else ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd); fi
FM="$ROOT/FEATURES.md"
RM="$ROOT/ROADMAP.md"

fail() { echo "check-features: FAIL — $1" >&2; exit 1; }

[ -f "$FM" ] || fail "no FEATURES.md"
[ -f "$RM" ] || fail "no ROADMAP.md"

ids=$(LC_ALL=C grep -oE '^\| AUD-[0-9]+ \|' "$RM" | tr -d '| ' | tr '\n' ' ')

# One pass over the tables. A table's kind is set by its header row; any line that is not a table row ends it.
rows=$(awk '
    function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
    /^\| Example \| What it is \| Row \|/ { kind = "ex"; next }
    /^\| Feature \| Web Audio.s name \| Rungs, cheap to best \(needs\) \| Status \| Example \| Test \| Budget \|/ { kind = "ft"; next }
    /^\|---/ { next }
    !/^\|/ { kind = ""; next }
    kind == "ex" { n = split($0, c, "|"); print "EX\t" NR "\t" n "\t" trim(c[2]) "\t" trim(c[4]); next }
    kind == "ft" {
        n = split($0, c, "|")
        tick = (index(c[4], "✓") > 0) ? "tick" : "none"
        print "FT\t" NR "\t" n "\t" trim(c[2]) "\t" trim(c[5]) "\t" trim(c[6]) "\t" trim(c[7]) "\t" trim(c[8]) "\t" tick
    }
' "$FM")

problems=$(printf '%s\n' "$rows" | awk -F '\t' -v ids=" $ids " '
    $1 == "EX" {
        if ($3 != 5) { print "line " $2 ": the examples table has three cells a row"; next }
        if ($4 !~ /^[a-z][a-z0-9-]*$/) print "line " $2 ": example \"" $4 "\" is not a lowercase name"
        if ($4 in ex) print "line " $2 ": example \"" $4 "\" is declared twice"
        ex[$4] = 1; nex++
        if ($5 != "shipped" && index(ids, " " $5 " ") == 0)
            print "line " $2 ": example \"" $4 "\" is scheduled by " $5 ", which ROADMAP.md has no row for (a shipped row: write `shipped`)"
        next
    }
    $1 == "FT" {
        nft++
        if ($3 != 9) { print "line " $2 ": a feature row has seven cells, this one " ($3 - 2); next }
        f = $4; st = $5; eg = $6; t = $7; b = $8; tick = $9
        if (f == "") print "line " $2 ": a feature with no name"
        if (f in feat) print "line " $2 ": feature \"" f "\" is listed twice"
        feat[f] = 1
        if (st != "planned" && st != "partial" && st != "built") print "line " $2 ": status \"" st "\" is not planned, partial or built"
        if (st == "partial" && tick != "tick") print "line " $2 ": \"" f "\" is partial, so a built rung is marked ✓"
        if (st == "planned" && tick == "tick") print "line " $2 ": \"" f "\" is planned, so no rung is marked ✓"
        if (eg != "asked") { used[eg] = 1; want[eg] = want[eg] " " $2 }
        if (t !~ /^[a-z0-9]+(-[a-z0-9]+)*$/) print "line " $2 ": test \"" t "\" is not a kebab-case name"
        if (t in test) print "line " $2 ": test \"" t "\" is also line " test[t] "'"'"'s"
        test[t] = $2
        if (st == "planned" && b != "—") print "line " $2 ": \"" f "\" is planned, so its budget is — until a measurement sets it"
        if (st != "planned" && (b == "—" || b == "")) print "line " $2 ": \"" f "\" has a built rung, so its budget is the measured one"
        else if (st != "planned") print "BUILT\t" $2 "\t" f "\t" t "\t" eg "\t" b
    }
    END {
        if (nex == 0) print "no examples table"
        if (nft == 0) print "no feature rows"
        for (e in want) if (!(e in ex)) print "line" want[e] ": example \"" e "\" is not declared in the examples table"
        for (e in ex) if (!(e in used)) print "example \"" e "\" is declared, and no feature row needs it"
    }
')

built=$(printf '%s\n' "$problems" | awk -F '\t' '$1 == "BUILT"')
problems=$(printf '%s\n' "$problems" | grep -v '^BUILT' | grep .)

# Whether something holds test `$1` by its name (invariant 5).
heldBy() {
    [ -f "$ROOT/tests/goldens/$1.hash" ] && return 0
    [ -d "$ROOT/tests/src" ] && grep -rqE "\"$1[:,] " "$ROOT/tests/src" && return 0
    return 1
}

# A record's values, read as its tool writes it (JSON.stringify's two-space layout, one key a line): each key's path is
# the keys above it by depth, its brackets counted outside strings. `recordValues <record> <top> <next> <key>` prints the
# value of every <key> under <top>.<next>'s entries, in order, each after the `emcc` its entry names before it (every
# entry tools/web-size.mjs writes names one; a memory entry names none).
recordValues() {
    awk -v top="$2" -v sub_="$3" -v want="$4" '
        {
            line = $0
            key = ""
            if (match(line, /^[ \t]*"[^"]*":/)) { key = substr(line, RSTART, RLENGTH); gsub(/^[ \t]*"|":$/, "", key) }
            value = line; sub(/^[ \t]*"[^"]*":[ \t]*/, "", value); sub(/,[ \t]*$/, "", value); gsub(/"/, "", value)
            if (key != "") {
                path[depth] = key
                if (depth == 5 && path[1] == top && path[2] == sub_) {
                    if (key == "emcc") emcc = value
                    if (key == want) print emcc "\t" value
                }
            }
            bare = line; gsub(/"([^"\\]|\\.)*"/, "", bare)
            depth += gsub(/[{[]/, "", bare) - gsub(/[}\]]/, "", bare)
        }
    ' "$1"
}

# Each emcc's last value, a line each in the emcc's order: `<emcc>\t<value>`.
lastPerEmcc() { awk -F '\t' '{ last[$1] = $2 } END { for (e in last) print e "\t" last[e] }' | sort; }

tab=$(printf '\t')
while IFS="$tab" read -r kind line f t eg b; do
    [ "$kind" = BUILT ] || continue
    heldBy "$t" || problems="$problems
line $line: test \"$t\" is claimed built, and nothing holds it by that name: no golden tests/goldens/$t.hash, no case named \"$t: …\""
    b=${b%%; *}
    case "$b" in
        *" KB · "*" MB, the "*"'s"|*" KB, what "*" adds to the "*"'s") ;;
        *)
            problems="$problems
line $line: \"$f\"'s budget \"$b\" is neither <n.n> KB · <n.nn> MB, the <example>'s, nor <n.n> KB, what <flag> adds to the <example>'s"
            continue ;;
    esac
    ex=${b##* the }
    ex=${ex%\'s}
    kb=${b%% KB*}
    if [ "$ex" != "$eg" ]; then
        problems="$problems
line $line: \"$f\"'s budget is the $ex's, where its example is $eg"
        continue
    fi
    sizes="$ROOT/examples/$ex/web-size.json"
    if [ ! -f "$sizes" ]; then
        problems="$problems
line $line: \"$f\" shares the $ex's measurement, and examples/$ex/web-size.json does not exist"
        continue
    fi
    page=$(recordValues "$sizes" builds page code | lastPerEmcc)
    case "$b" in
        *" adds to the "*)
            flag=${b#* KB, what }
            flag=${flag%% adds to *}
            without=page-no-$(printf '%s' "$flag" | tr 'A-Z' 'a-z')
            less=$(recordValues "$sizes" builds "$without" code | lastPerEmcc)
            said=$(printf '%s\n%s\n' "$page" "$less" | awk -F '\t' 'NF == 2 { if ($1 in a) printf "%.1f\n", (a[$1] - $2) / 1000; else a[$1] = $2 }')
            if [ -z "$said" ]; then
                problems="$problems
line $line: \"$f\" says what $flag adds, and examples/$ex/web-size.json has no $without build for an emcc its page build has"
            elif ! printf '%s\n' "$said" | grep -qxF -- "$kb"; then
                problems="$problems
line $line: \"$f\" says $kb KB, what $flag adds to the $ex's, and the page build less $without is $(printf '%s' "$said" | tr '\n' ' ' | sed 's/ $//') KB"
            fi
            ;;
        *)
            said=$(printf '%s\n' "$page" | awk -F '\t' 'NF == 2 { printf "%.1f\n", $2 / 1000 }')
            if ! printf '%s\n' "$said" | grep -qxF -- "$kb"; then
                problems="$problems
line $line: \"$f\" says $kb KB, the $ex's, and examples/$ex/web-size.json's page build says $(printf '%s' "${said:-nothing}" | tr '\n' ' ' | sed 's/ $//') KB"
            fi
            mb=${b#* KB · }
            mb=${mb%% MB*}
            costs="$ROOT/examples/$ex/cost.json"
            if [ ! -f "$costs" ]; then
                problems="$problems
line $line: \"$f\" shares the $ex's measurement, and examples/$ex/cost.json does not exist"
            else
                memory=$({ recordValues "$costs" memory wasm context | sed 's/^/context\t/'
                           recordValues "$costs" memory wasm mixer | sed 's/^/mixer\t/'; } |
                    awk -F '\t' 'NF == 3 { last[$1] = $3 } END { if ("context" in last) printf "%.2f", (last["context"] + last["mixer"]) / 1000000 }')
                [ "$mb" = "$memory" ] || problems="$problems
line $line: \"$f\" says $mb MB, the $ex's, and examples/$ex/cost.json's wasm memory says ${memory:-nothing}${memory:+ MB}"
            fi
            ;;
    esac
done <<EOF
$built
EOF
problems=$(printf '%s\n' "$problems" | grep .)

if [ -n "$problems" ]; then
    echo "check-features: FAIL —" >&2
    printf '%s\n' "$problems" | sed 's/^/    /' >&2
    exit 1
fi

count() { printf '%s\n' "$rows" | awk -F '\t' -v s="$1" '$1 == "FT" && $5 == s' | grep -c .; }
nf=$(printf '%s\n' "$rows" | grep -c '^FT')
ne=$(printf '%s\n' "$rows" | grep -c '^EX')
na=$(printf '%s\n' "$rows" | awk -F '\t' '$1 == "FT" && $6 == "asked"' | grep -c .)
echo "check-features: OK ($nf features: $(count built) built, $(count partial) partial, $(count planned) planned; $na asked for by"
echo "                    no example yet; $ne examples, each scheduled by a row; every test name unique, each built one"
echo "                    held by its golden or its named cases, and its budget by its example's records)"
