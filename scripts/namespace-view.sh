#!/usr/bin/env bash
# Builds `.namespace/rookery/<name>/<version>`, a symlink farm over `packages/`
# keyed by what each package's `typst.toml` declares, and prints its absolute
# path. Typst resolves `@rookery/<name>:<version>` at `<ns>/<name>/<version>`,
# and the repo's directories are not guaranteed to have that shape (a flat
# `packages/<name>/` holds one version, declared only in its manifest).
#
# Rebuilt from scratch on every run, in a temp dir renamed over the old view,
# so a concurrent reader never sees it half-built.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
view="$root/.namespace/rookery"
mkdir -p "$root/.namespace"
tmp="$(mktemp -d "$root/.namespace/.rookery.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT

for manifest in "$root"/packages/*/typst.toml "$root"/packages/*/*/typst.toml; do
    [ -f "$manifest" ] || continue
    dir="${manifest%/typst.toml}"
    name=$(sed -n 's/^name = "\([^"]*\)".*/\1/p' "$manifest" | head -n1)
    version=$(sed -n 's/^version = "\([^"]*\)".*/\1/p' "$manifest" | head -n1)
    if [ -z "$name" ] || [ -z "$version" ]; then
        echo "namespace-view: $manifest declares no name/version" >&2
        exit 1
    fi
    link="$tmp/$name/$version"
    if [ -e "$link" ] || [ -L "$link" ]; then
        echo "namespace-view: $name $version is claimed by both $(readlink "$link") and $dir" >&2
        exit 1
    fi
    mkdir -p "$tmp/$name"
    ln -s "$dir" "$link"
done

# `mv -T` cannot replace a non-empty directory, so move the old view aside.
if [ -e "$view" ]; then
    old="$tmp.old"
    mv -T "$view" "$old" 2>/dev/null || true
    rm -rf "$old"
fi
mv -T "$tmp" "$view"
trap - EXIT
echo "$view"
