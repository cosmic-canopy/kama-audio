# .github/annotate.awk: the gate's output passed through as it comes, each FAIL line also an annotation, which anyone
# can read without signing in (GitHub's `::error` workflow command). An annotation carries the lines printed after its
# FAIL line, up to the next verdict: a failed run's own output, where the reason is. A warn line is a warning of its own
# (`::warning`), so what the gate measured and only warned of is read the same way: CI's first count of the loop's
# instructions on a toolchain the record lacks among them (AUD-45). An ok line saying to lower a record is a notice
# (`::notice`), so a fall's count is read as a rise's is, and the record lowered with it. The real-output leg's line of
# what it read, its longest latency beside the open's (decision 87), is a notice too, so a runner's readings on a run
# that passed are read as a failed one's are. GitHub cuts an annotation near
# 4,000 characters, so the FAIL line keeps 1,200, which a case's words fill when they name the state they found (the page
# route's name the page's reads and the browser's own clock: RESEARCH.md § 20.2), and the last 16 lines after it 150 each. Called with `-v title=<the job's name>`; POSIX awk, as
# each runner's awk differs (mawk on Linux, BSD awk on macOS, gawk in msys2).

function esc(s) {
    sub(/\r$/, "", s)
    gsub(/%/, "%25", s)
    return s
}

function flush(   i, body) {
    if (fail == "") return
    body = esc(substr(fail, 1, 1200))
    for (i = (n > 16 ? n - 15 : 1); i <= n; i++) body = body "%0A" esc(substr(kept[(i - 1) % 16], 1, 150))
    print "::error title=" title "::" body
    fflush()
    fail = ""
    n = 0
}

/^(ok   |skip |warn |note |FAIL|== |test: )/ { flush() }
{ print; fflush() }
/^FAIL/ { fail = $0; next }
/^warn / { print "::warning title=" title "::" esc(substr($0, 1, 1200)); fflush(); next }
/^ok   .*: lower the record/ { print "::notice title=" title "::" esc(substr($0, 1, 1200)); fflush(); next }
/^real-output: .* a longest latency of / { print "::notice title=" title "::" esc(substr($0, 1, 1200)); fflush() }
fail != "" { kept[n % 16] = $0; n++ }
END { flush() }
