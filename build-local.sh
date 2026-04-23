#!/usr/bin/env bash
# build-local.sh — Build Ghostty on Ubuntu with Zig installed via Nix.
#
# Ghostty's Nix dev shell provides blueprint-compiler, msgfmt, and patchelf
# from /nix/store, but they aren't on PATH in a plain Ubuntu shell.  This
# script auto-discovers them, runs the build, then patches the resulting
# binary so it uses the system glibc interpreter and can find system .so files.
set -euo pipefail

REPO="$(cd "$(dirname "$0")" && pwd)"

# Locate tools from the Nix store
MSGFMT=$(find /nix/store -name "msgfmt" -executable \
    -path "*/gettext-*/bin/msgfmt" 2>/dev/null | sort -V | tail -1)
BC=$(find /nix/store -name "blueprint-compiler" -executable \
    -path "*/bin/blueprint-compiler" 2>/dev/null | sort -V | tail -1)
PATCHELF=$(find /nix/store -name "patchelf" -executable \
    -path "*/bin/patchelf" 2>/dev/null | sort -V | tail -1)

for tool in "$MSGFMT" "$BC" "$PATCHELF"; do
    if [[ -z "$tool" ]]; then
        echo "error: required Nix tool not found (msgfmt / blueprint-compiler / patchelf)" >&2
        exit 1
    fi
done

export PATH="$(dirname "$BC"):$(dirname "$MSGFMT"):$PATH"

cd "$REPO"
zig build "$@"

# Patch the binary: replace the Nix glibc interpreter with the system one,
# and add system library paths to RUNPATH so shared libs can be found.
"$PATCHELF" \
    --set-interpreter /lib64/ld-linux-x86-64.so.2 \
    --add-rpath /lib:/usr/lib:/lib/x86_64-linux-gnu:/usr/lib/x86_64-linux-gnu \
    "$REPO/zig-out/bin/ghostty"

echo "Build complete: $REPO/zig-out/bin/ghostty"
