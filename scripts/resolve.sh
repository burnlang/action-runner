#!/usr/bin/env bash
# Works out what to install: a release asset for this runner, or a commit of burnlang/burn to build from source.
# Writes kind, tag, ref, asset, dir and key to $GITHUB_OUTPUT.
set -euo pipefail

REPO="burnlang/burn"
API="https://api.github.com/repos/$REPO"
version="${BURN_VERSION:-latest}"

case "${RUNNER_OS:-$(uname -s)}" in
    Linux) os=linux ;;
    macOS|Darwin) os=macos ;;
    Windows|MINGW*|MSYS*) os=windows ;;
    *) echo "::error::Burn does not run on ${RUNNER_OS:-this system}" ; exit 1 ;;
esac
case "${RUNNER_ARCH:-$(uname -m)}" in
    X64|x86_64|amd64) arch=x86_64 ;;
    ARM64|arm64|aarch64) arch=aarch64 ;;
    *) echo "::error::Burn does not run on ${RUNNER_ARCH:-this processor}" ; exit 1 ;;
esac
if [ "$os" = windows ]; then
    asset="burn-$os-$arch.zip"
else
    asset="burn-$os-$arch.tar.gz"
fi

api() {
    if [ -n "${GH_TOKEN:-}" ]; then
        curl -fsSL -H "Authorization: Bearer $GH_TOKEN" -H "Accept: application/vnd.github+json" "$1"
    else
        curl -fsSL -H "Accept: application/vnd.github+json" "$1"
    fi
}

# The release `tag` when it has an asset for this runner, or nothing.
release_with_asset() {
    local body
    body=$(api "$API/releases/tags/$1" 2>/dev/null || true)
    if printf '%s' "$body" | grep "\"name\": *\"$asset\"" >/dev/null; then
        echo "$1"
    fi
}

kind=""
tag=""
ref=""
if [ "$version" = latest ]; then
    list=$(api "$API/releases?per_page=20")
    published=$(printf '%s\n' "$list" | grep -E '"tag_name"|"draft"|"prerelease"' | paste - - - | grep '"draft": *false' || true)
    tags_of() {
        printf '%s\n' "$published" | grep "\"prerelease\": *$1" | sed -E 's/.*"tag_name": *"([^"]+)".*/\1/' || true
    }
    # Pre-releases only count while there is no stable release for this runner.
    for t in $(tags_of false) $(tags_of true); do
        if [ -n "$(release_with_asset "$t")" ]; then
            kind=release
            tag="$t"
            break
        fi
    done
    if [ -z "$kind" ]; then
        echo "::notice::No release of Burn has a build for $os-$arch yet, so it is built from source."
        kind=source
        ref=master
    fi
else
    for t in "$version" "v$version"; do
        if [ -n "$(release_with_asset "$t")" ]; then
            kind=release
            tag="$t"
            break
        fi
    done
    if [ -z "$kind" ]; then
        kind=source
        ref="$version"
        case "$version" in
            v[0-9]*|[0-9]*.[0-9]*) echo "::notice::Release $version has no build for $os-$arch, so it is built from source." ;;
        esac
    fi
fi

if [ "$kind" = source ]; then
    if [ "$os" = windows ]; then
        echo "::error::Burn can only be built from source on Linux and macOS; on Windows, ask for a release that includes $asset."
        exit 1
    fi
    sha=$(git ls-remote "https://github.com/$REPO" "$ref" "refs/heads/$ref" "refs/tags/$ref" 2>/dev/null | head -1 | cut -f1)
    if [ -z "$sha" ]; then
        if printf '%s' "$ref" | grep -Eq '^[0-9a-f]{7,40}$'; then
            sha="$ref"
        else
            echo "::error::$version is neither a release nor a branch, tag or commit of $REPO"
            exit 1
        fi
    fi
    ref="$sha"
    id="src-$sha"
else
    id="${tag#v}"
fi

root="${RUNNER_TOOL_CACHE:-${RUNNER_TEMP:-/tmp}}/burn"
dir="$root/$id/$os-$arch"
{
    echo "kind=$kind"
    echo "tag=$tag"
    echo "ref=$ref"
    echo "asset=$asset"
    echo "dir=$dir"
    echo "key=burn-$id-$os-$arch"
} >> "$GITHUB_OUTPUT"
echo "Burn: $kind ${tag:-$ref} for $os-$arch, into $dir"
