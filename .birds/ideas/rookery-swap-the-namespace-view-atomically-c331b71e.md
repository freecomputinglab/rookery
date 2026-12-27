---
id: rookery-swap-the-namespace-view-atomically-c331b71e
short-id: c33
title: Swap the namespace view atomically
created-at: 2026-12-27T16:24:48+01:00
priority: 1
labels:
- austringer
- refactor-flat-packages
deps: []
closed: true
closed-at: 2026-12-27T16:25:25+01:00
---
`scripts/namespace-view.sh` rebuilds `.namespace/rookery/` and claims a concurrent reader "never sees it half-built", but its final step moves the old view aside (`mv -T "$view" "$old"`) and only then moves the new one in (`mv -T "$tmp" "$view"`). Between those two renames `.namespace/rookery` does not exist. Every rheo recipe now runs this script before compiling, and `just link-cache` / CI link the Typst cache at that path, so a rheo or typst run overlapping another recipe's rebuild (two `just watch`es, an editor LSP plus a build) can fail to resolve `@rookery` at all.

## Solution

Make `.namespace/rookery` a symlink to a generation directory and replace the symlink with one `rename(2)`, which is atomic, then delete the previous generation.

Touches: scripts/namespace-view.sh

## Method

1. Keep the manifest loop as is, building into `tmp="$(mktemp -d "$root/.namespace/.rookery.XXXXXX")"`.
2. Replace the final block (from the comment "`mv -T` cannot replace a non-empty directory" to `mv -T "$tmp" "$view"`) with:
   - `prev=$(readlink "$view" 2>/dev/null || true)` (the generation currently linked, if `$view` is a symlink);
   - `ln -s "$(basename "$tmp")" "$tmp.link"` then `mv -T "$tmp.link" "$view"` (relative target, so the link survives the checkout moving). If `$view` is still a real directory from an older run, `mv -T` cannot replace it: in that case only, `rm -rf "$view"` first (a one-time, non-atomic migration — say so in one comment line).
   - if `prev` is non-empty, `rm -rf "$root/.namespace/$prev"`.
   - keep `trap - EXIT` and `echo "$view"`. The trap must not delete `$tmp` once it is linked (it is cleared before, as now).
3. Fix the header comment: the view is a symlink to a generation dir, swapped by one rename, so a concurrent reader sees either the old or the new view, never neither. Describe the present only.
4. Callers print and link `$view` (`.namespace/rookery`), which is now a symlink to a directory; `ln -s "$view" …` in `just link-cache`, CI and `scripts/scratch-cache.sh` keep working through it. Do not change them.

**Done when.** Running the script twice leaves `.namespace/rookery` a symlink, exactly one `.namespace/.rookery.*` dir, and `test -f .namespace/rookery/core/0.2.2/typst.toml` passes (use whatever core version is present). With a loop `while true; do test -f .namespace/rookery/core/*/typst.toml || echo MISSING; done` running beside 50 back-to-back runs of the script, it never prints MISSING. `rm -rf .namespace && cd packages/core/0.2.2/test/rheo && just check` passes.