#!/usr/bin/env bash
# tools/goldens-agree.sh <dir> — whether the legs that printed hashes for tools/update-goldens.sh agree, one problem a
# line, exit 1 when there is any. A golden is one render's hash, the same on every leg (decision 27), so for each test a
# hash was printed for, every leg that ran must have printed that same hash: not another, not a match with the golden, and
# not nothing.
#
# <dir> holds what update-goldens.sh collected, one record a line:
#   ran       <leg>                   a leg that ran
#   verdicts  <leg> ok|FAIL <test>    a golden case's verdict on that leg
#   lines     <leg> <test> <hash>     a hash printed
# tools/test.sh holds this to crafted records, so each refusal is tested.
set -euo pipefail
dir="$1"
problems="$(awk '
    FILENAME ~ /ran$/      { legs[++n] = $1; next }
    FILENAME ~ /verdicts$/ { if ($2 == "ok") matched[$1 " " $3] = 1; next }
    {
        if ($2 !~ /^[a-z0-9]+(-[a-z0-9]+)*$/) { print "a line names \"" $2 "\", not a golden"; next }
        if (length($3) != 64 || $3 !~ /^[0-9a-f]+$/ || NF != 3) { print $2 ": " $1 " printed \"" $3 "\", not a hash"; next }
        if (($2 in hash) && hash[$2] != $3) print $2 ": " by[$2] " and " $1 " printed different hashes"
        if (!($2 in hash)) { hash[$2] = $3; by[$2] = $1 }
        printed[$1 " " $2] = 1
    }
    END {
        for (test in hash) {
            for (i = 1; i <= n; i++) {
                if ((legs[i] " " test) in printed) continue
                if ((legs[i] " " test) in matched) print test ": " legs[i] " matched the golden, and " by[test] " printed a hash"
                else print test ": " legs[i] " ran and printed no hash for it"
            }
        }
    }
' "$dir/ran" "$dir/verdicts" "$dir/lines" | sort)"
if [ -n "$problems" ]; then
    printf '%s\n' "$problems"
    exit 1
fi
