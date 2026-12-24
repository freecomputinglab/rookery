#!/usr/bin/env bash
# Prints the path of a scratch XDG_CACHE_HOME whose `typst/packages/rookery`
# links the checkout this script lives in, so `@rookery/<pkg>:<v>` resolves to
# that checkout's code rather than whatever `link-cache` last pointed at. Every
# other namespace in the real package cache (`@preview`, `@rheo`, ...) is
# linked through, so nothing is re-downloaded and those imports still resolve.
#
# The directory is keyed by the checkout path under $TMPDIR, so repeat calls
# reuse it. Typst writes new downloads through the links into the real cache.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
base="${TMPDIR:-/tmp}/rookery-cache"

# A nested call already runs under a scratch cache; keep it so the real cache
# is not looked up inside one.
case "${XDG_CACHE_HOME:-}" in
    "$base"/*) echo "$XDG_CACHE_HOME"; exit 0 ;;
esac

real="${XDG_CACHE_HOME:-$HOME/.cache}/typst/packages"
key="$(printf '%s' "$root" | cksum | cut -d' ' -f1)"
scratch="$base/$key"
pkgs="$scratch/typst/packages"
mkdir -p "$pkgs"
find "$pkgs" -mindepth 1 -maxdepth 1 -type l -delete
if [ -d "$real" ]; then
    for ns in "$real"/*; do
        [ -e "$ns" ] || continue
        [ "$(basename "$ns")" = rookery ] && continue
        ln -s "$ns" "$pkgs/$(basename "$ns")"
    done
fi
ln -s "$root" "$pkgs/rookery"
echo "$scratch"
