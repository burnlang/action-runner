#!/usr/bin/env bash
# Puts the toolchain's bin folder on PATH and reports the version it runs as.
set -euo pipefail

bin="$BURN_DIR/bin"
if [ -f "$bin/burn.exe" ]; then
    exe="$bin/burn.exe"
else
    exe="$bin/burn"
fi
if [ ! -f "$exe" ]; then
    echo "::error::$exe is missing; the toolchain did not install"
    exit 1
fi
if [ -n "${GITHUB_PATH:-}" ]; then
    echo "$bin" >> "$GITHUB_PATH"
fi
version=$("$exe" --version | sed -E 's/^Burn //')
echo "version=$version" >> "$GITHUB_OUTPUT"
echo "Burn $version is ready at $bin"
