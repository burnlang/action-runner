#!/usr/bin/env bash
# Installs Burn into $BURN_DIR: downloads and checks the release asset, or builds the commit from source.
set -euo pipefail

REPO="burnlang/burn"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$BURN_DIR"
if [ -f "$BURN_DIR/bin/burn" ] || [ -f "$BURN_DIR/bin/burn.exe" ]; then
    echo "Burn is already installed in $BURN_DIR"
    exit 0
fi

sha256() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | cut -d' ' -f1
    else
        shasum -a 256 "$1" | cut -d' ' -f1
    fi
}

if [ "$BURN_KIND" = release ]; then
    base="https://github.com/$REPO/releases/download/$BURN_TAG"
    curl -fsSL --retry 3 -o "$work/$BURN_ASSET" "$base/$BURN_ASSET"
    if curl -fsSL --retry 3 -o "$work/SHA256SUMS" "$base/SHA256SUMS"; then
        want=$(grep " $BURN_ASSET\$" "$work/SHA256SUMS" | cut -d' ' -f1 || true)
        got=$(sha256 "$work/$BURN_ASSET")
        if [ -n "$want" ] && [ "$want" != "$got" ]; then
            echo "::error::$BURN_ASSET does not match its checksum in SHA256SUMS"
            exit 1
        fi
    fi
    case "$BURN_ASSET" in
        *.zip)
            if command -v unzip >/dev/null 2>&1; then
                unzip -q "$work/$BURN_ASSET" -d "$work/out"
            else
                zip="$work/$BURN_ASSET"
                out="$work/out"
                if command -v cygpath >/dev/null 2>&1; then
                    zip=$(cygpath -w "$zip")
                    out=$(cygpath -w "$out")
                fi
                ps=pwsh
                command -v pwsh >/dev/null 2>&1 || ps=powershell
                "$ps" -NoProfile -Command "Expand-Archive -LiteralPath '$zip' -DestinationPath '$out'"
            fi
            ;;
        *)
            mkdir -p "$work/out"
            tar -xzf "$work/$BURN_ASSET" -C "$work/out"
            ;;
    esac
    cp -R "$work/out/burn/." "$BURN_DIR/"
else
    git init -q "$work/src"
    git -C "$work/src" fetch -q --depth 1 "https://github.com/$REPO" "$BURN_REF"
    git -C "$work/src" checkout -q FETCH_HEAD
    echo "Building Burn $BURN_REF from source"
    sh "$work/src/scripts/package.sh" --prefix "$BURN_DIR" -q
fi
