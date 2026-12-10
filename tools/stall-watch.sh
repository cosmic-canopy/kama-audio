#!/usr/bin/env bash
# tools/stall-watch.sh <log> <group-file> <dir> — keeps the evidence of a browser leg's failure while it lasts. Firefox,
# with `main` in a worker, once ran no context after the sizing case: twice in about 48 runs on 2026-12-06, and in none
# of 262 on 2026-12-07 (RESEARCH.md § 18.3, the end). So the gate's browser leg runs this beside each run, and the next
# one brings what its browser was doing.
#
# It reads <log> as the run writes it. At its first `FAIL ` line it writes into <dir>, then ends:
#   - seen.txt: when, and that line;
#   - processes.txt: every process in the run's group, whose id <group-file> holds (the gate's `bounded` writes it);
#   - threads-<pid>.txt: each one's threads and their CPU, so a thread spinning shows apart from one blocked;
#   - sample-<pid>.txt, on macOS: 2 s of each one's stacks, thread by thread, by name where the browser names them
#     (Firefox's graph thread among them).
# A run's later cases go on failing for seconds each after a stall, so the browser is still there to be read. Where the
# group has gone, seen.txt says so; where it cannot list processes (elsewhere than macOS and Linux, or with no pgrep),
# it records only when, and that it lists none. Once <dir>/end exists (the gate's mark that the run is over), it ends,
# having written nothing if it saw no failure.
#
#   tools/stall-watch.sh --lists   # exit 0 where it lists a run's processes, which the gate's crafted cases ask
set -uo pipefail

# Whether this machine lists a run's processes: macOS and Linux, with pgrep. msys2 may have pgrep (CI's has procps-ng),
# but its ps sees msys2's own processes, never a browser. The gate's cases ask this, so they cannot expect another rule.
lists() { case "$(uname -s)" in Darwin|Linux) command -v pgrep > /dev/null 2>&1 ;; *) return 1 ;; esac; }
if [ "${1:-}" = --lists ]; then lists; exit; fi

log="$1" groupFile="$2" dir="$3"

capture() {
    local first group pids p
    first="$(grep -m 1 '^FAIL ' "$log")"
    echo "seen $(date '+%Y-%m-%d %H:%M:%S') $first" > "$dir/seen.txt"
    group="$(cat "$groupFile" 2>/dev/null || true)"
    lists || { echo "no process listing on $(uname -s)" >> "$dir/seen.txt"; return; }
    pids="$(pgrep -g "$group" 2>/dev/null || true)"
    if [ -z "$group" ] || [ -z "$pids" ]; then
        echo "the run's group had gone (group '${group}')" >> "$dir/seen.txt"
        return
    fi
    ps -o pid,ppid,%cpu,command -p "$(echo $pids | tr ' ' ',')" > "$dir/processes.txt" 2>&1
    for p in $pids; do
        if [ "$(uname -s)" = Darwin ]; then
            ps -M -p "$p" > "$dir/threads-$p.txt" 2>&1
            sample "$p" 2 -file "$dir/sample-$p.txt" > /dev/null 2>&1 &
        else
            ps -L -o tid,pcpu,stat,comm -p "$p" > "$dir/threads-$p.txt" 2>&1
        fi
    done
    wait
}

while :; do
    if grep -q '^FAIL ' "$log" 2>/dev/null; then capture; exit 0; fi
    [ -e "$dir/end" ] && exit 0
    sleep 0.25
done
