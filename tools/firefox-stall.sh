#!/usr/bin/env bash
# tools/firefox-stall.sh <evidence-dir> — whether a failed Firefox run of the browser leg is Firefox's own fault
# (RESEARCH.md § 18.3, the end, and the owner's "Name it, stay red", 2026-12-07). Firefox plays a page's sound through
# its main process's AudioIPC server, and renders all of a page's contexts at one rate through that one stream. Once in
# a few hundred runs it loses the page's first stream: the server starts it and stops it, and the page hears neither, so
# the page's graph stays on its fallback clock and no context in the page ever runs. The cases then fail, as they should.
#
# The page's graph log (the one that starts up a MediaTrackGraph, MOZ_LOG's MediaTrackGraph at Debug) says so: an
# `AudioCallbackDriver` started, and its fallback never stopped. In every healthy run the fallback stops within
# milliseconds of the driver's first callback (260 runs of 260 on 2026-12-07); in the stall it never did. Prints the
# fault and exits 0 when the log shows it; exits 1 otherwise, and where there is no graph log (another browser). It
# loosens nothing: the leg still fails, and only names the fault, so whoever reads the red gate knows to run it again.
set -uo pipefail
dir="$1"
for f in "$dir"/graph*.moz_log; do
    [ -f "$f" ] || continue
    grep -q "Starting up MediaTrackGraph" "$f" || continue
    if grep -q "AudioCallbackDriver started" "$f" && ! grep -q "Fallback driver has stopped" "$f"; then
        echo "Firefox's own fault: the page's audio driver started and never called back, so no context in the page ran (RESEARCH.md § 18.3; $(basename "$f"))"
        exit 0
    fi
done
exit 1
