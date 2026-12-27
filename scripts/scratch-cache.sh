#!/usr/bin/env bash
# Prints the path of a scratch XDG_CACHE_HOME whose `typst/packages/rookery`
# links the generated @rookery view of the checkout this script lives in, so `@rookery/<pkg>:<v>` resolves to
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

# A deleted checkout (an alighted flight) leaves its directory behind with a
# dangling `rookery` link; drop those, never the current checkout's.
for l in "$base"/*/typst/packages/rookery; do
    [ -L "$l" ] && [ ! -e "$l" ] || continue
    d="${l%/typst/packages/rookery}"
    [ "$d" = "$base/$key" ] || rm -rf "$d"
done
pkgs="$scratch/typst/packages"
mkdir -p "$pkgs"

# Each link is made under a temp name and renamed over the old one, so a
# concurrent call never sees a missing link or fails on an existing one.
link() {   # $1 = target, $2 = link name
    tmp="$pkgs/.$2.$$"
    ln -sfn "$1" "$tmp"
    mv -T "$tmp" "$pkgs/$2"
}

if [ -d "$real" ]; then
    for ns in "$real"/*; do
        [ -e "$ns" ] || continue
        [ "$(basename "$ns")" = rookery ] && continue
        link "$ns" "$(basename "$ns")"
    done
fi
link "$("$root/scripts/namespace-view.sh")" rookery

# Drop links whose namespace has left the real cache.
for l in "$pkgs"/*; do
    [ -L "$l" ] || continue
    n="$(basename "$l")"
    [ "$n" = rookery ] && continue
    [ -e "$real/$n" ] || rm -f "$l"
done
echo "$scratch"
