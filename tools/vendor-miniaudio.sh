#!/bin/sh
# vendor-miniaudio.sh — pin one miniaudio release into third_party/miniaudio/ and regenerate the `csources` list in
# kama.json (AGENTS.package.md § Vendoring a C library; decision 17: miniaudio's device layer natively).
#
# Vendored on purpose: a consumer of @kama/audio builds natively with nothing to install, and a shipped binary links one
# known miniaudio. Upgrading is running this script with a new VERSION and SHA256, reading the diff, and bumping this
# package's version. Nothing under third_party/miniaudio/ and nothing in kama.json's `csources` is hand-edited.
#
# What lands, pristine:
#   third_party/miniaudio/miniaudio.h   the library, header and implementation in one file
#   third_party/miniaudio/miniaudio.c   upstream's two-line implementation unit, kept so the tree diffs cleanly
#   third_party/miniaudio/LICENSE       public domain (Unlicense) or MIT No Attribution, kept beside the code it covers
#   third_party/miniaudio/VENDORED      the version, the URL and the hash
#
# Only the package's glue, csrc/kama_audio_miniaudio.c, is compiled: it sets the device layer's `#define`s
# (MA_NO_DECODING and the rest) and then includes miniaudio's implementation, so those names never reach a consumer's
# other translation units, as a manifest's `cflags` would. The glue is gated `!ARCH_WASM32`, so nothing of miniaudio
# reaches a web build: the web uses Web Audio (decision 12).
#
# The tarball is GitHub's archive of the tag. Its hash has been stable since GitHub fixed its archives' compression in
# 2023; should it ever change, this script dies on the mismatch, as it should, and the new one is checked by hand.
set -eu

VERSION=0.11.26
SHA256=838ba55a21c9142adf7b76bdc4351e5cd8b7ae128f46b25ec25f94ae9969c600
URL="https://github.com/mackron/miniaudio/archive/refs/tags/${VERSION}.tar.gz"

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
DEST="$ROOT/third_party/miniaudio"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

# A local tarball (already verified by the same hash) skips the download, the way CI mirrors it.
tarball="${MINIAUDIO_TARBALL:-}"
if [ -z "$tarball" ]; then
    tarball="$tmp/miniaudio.tar.gz"
    echo "vendor-miniaudio: fetching $URL"
    curl -sSL -o "$tarball" "$URL"
fi
got=$(shasum -a 256 "$tarball" | cut -d' ' -f1)
if [ "$got" != "$SHA256" ]; then
    echo "vendor-miniaudio: sha256 mismatch for miniaudio $VERSION: got $got, want $SHA256" >&2
    exit 1
fi

mkdir "$tmp/x"
tar -xzf "$tarball" -C "$tmp/x"
src="$tmp/x/miniaudio-$VERSION"
[ -f "$src/miniaudio.h" ] && [ -f "$src/miniaudio.c" ] && [ -f "$src/LICENSE" ] || {
    echo "vendor-miniaudio: unexpected tarball layout" >&2
    exit 1
}
grep -q "^#define MA_VERSION_REVISION $(echo "$VERSION" | cut -d. -f3)\$" "$src/miniaudio.h" || {
    echo "vendor-miniaudio: miniaudio.h does not say it is $VERSION" >&2
    exit 1
}

rm -rf "$DEST"
mkdir -p "$DEST"
cp "$src/miniaudio.h" "$src/miniaudio.c" "$src/LICENSE" "$DEST/"
printf 'miniaudio %s\n%s\nsha256 %s\n' "$VERSION" "$URL" "$SHA256" > "$DEST/VENDORED"

# Regenerate the csources block: the glue alone, which includes miniaudio's implementation, kept out of a web build.
printf '    { "path": "csrc/kama_audio_miniaudio.c", "compileFor": ["!ARCH_WASM32"] }\n' > "$tmp/block"

manifest="$ROOT/kama.json"
grep -q '"csources": \[' "$manifest" || { echo "vendor-miniaudio: kama.json has no \"csources\": [ line" >&2; exit 1; }
awk -v block="$tmp/block" '
    /"csources": \[/ { print; while ((getline line < block) > 0) print line; skipping = 1; next }
    skipping && /^  \]/ { skipping = 0 }
    !skipping { print }
' "$manifest" > "$tmp/kama.json"
mv "$tmp/kama.json" "$manifest"

echo "vendor-miniaudio: miniaudio $VERSION in third_party/miniaudio; kama.json csources regenerated"
