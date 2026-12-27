---
id: rookery-generate-the-rookery-namespace-view-7129f7d2
short-id: '712'
title: Generate the rookery namespace view
created-at: 2026-12-27T10:50:53+01:00
priority: 2
labels:
- refactor-flat-packages
deps:
- blocked-by:rookery-move-slipshow-demo-and-fixtures-into-6444be26
closed: true
closed-at: 2026-12-27T10:58:46+01:00
---
Builds the `@rookery` namespace that plain Typst sees from the packages' manifests, instead of symlinking `packages/` wholesale. Typst looks a package up at `<cache>/typst/packages/rookery/<name>/<version>/`. Today three places link `rookery` straight at `packages/`, which only works while the repo keeps `packages/<name>/<version>/` directories. The repo is moving to a flat `packages/<name>/` (one directory per package, holding only its current version, which its `typst.toml` declares), so a generated view is needed. This bird adds it in a way that works for BOTH layouts, so it can land before the move.

All paths are relative to the repo root.

## Decisions already made

- New script `scripts/namespace-view.sh`. It takes no arguments and (re)creates `.namespace/rookery/` at the repo root. For every manifest matching `packages/*/typst.toml` or `packages/*/*/typst.toml`, it reads `name = "..."` and `version = "..."` from the `[package]` table (use the same `sed -n 's/^name = "\([^"]*\)".*/\1/p'` / `version` patterns the root Justfile's `check-versions` recipe uses: `rg -n "sed -n 's/\^name" Justfile`). It then makes `.namespace/rookery/<name>/<version>` a symlink to that manifest's directory, as an ABSOLUTE path. Rebuild it from scratch each run (build in a temp dir next to it, then `mv -T` over the old one, the way `scripts/scratch-cache.sh`'s `link()` helper does, so a concurrent reader never sees it half-built). Print the absolute path of `.namespace/rookery` on stdout.
- If two manifests claim the same `<name>/<version>`, the script fails with a message naming both.
- `.namespace/` is gitignored: add `/.namespace/` to the root `.gitignore` with a one-line comment.
- The three consumers link `rookery` at that view instead of at `packages/`.

## Steps

1. Write `scripts/namespace-view.sh` as above (bash, `set -euo pipefail`, header comment saying what it builds and why: Typst resolves `<ns>/<name>/<version>`, and the repo's directories are not guaranteed to have that shape). Make it executable. Use `grep`/`sed`, not `rg` (CI's image has no `rg`, as the `check-versions` recipe's comment says).
2. `scripts/scratch-cache.sh`: replace `link "$root/packages" rookery` (find with `rg -n 'link "\$root/packages" rookery' scripts`) with `link "$("$root/scripts/namespace-view.sh")" rookery`. Update its header comment's "links the checkout" sentence if it names `packages/`.
3. Root `Justfile`, recipe `link-cache` (`rg -n '^link-cache:' Justfile`): replace `ln -s "$PWD/packages" "$target"` and its echo with a link to the view: `view=$(scripts/namespace-view.sh)`, `ln -s "$view" "$target"`. Add one comment line saying a version change (a bump) needs `just link-cache` re-run, or any recipe that runs `namespace-view.sh`, because the view names versions. Update the recipe's header comment (`so every \`packages/<pkg>/<version>\` resolves by spec`).
4. Both CI workflows, `.tangled/workflows/check.yml` and `check-nixery.yml`, step `Resolve the @rookery namespace from this checkout` (`rg -n 'Resolve the @rookery namespace' .tangled/workflows`): replace `ln -s "$PWD/packages" "$cache/rookery"` with `ln -s "$(scripts/namespace-view.sh)" "$cache/rookery"`. The step's following check `test -f "$cache/rookery/${CORE_DIR#packages/}/typst.toml"` assumes the versioned layout. Replace it with a check that `core` resolves by its declared version: `v=$(sed -n 's/^version = "\([^"]*\)".*/\1/p' "$CORE_DIR/typst.toml"); test -f "$cache/rookery/core/$v/typst.toml"`.

## Non-goals

- Do not move, rename or delete any package directory, and do not touch `scripts/versions.py`, `release-package.sh`, `tag-release.sh` or the CI `Resolve the version of each package under test` step.
- Do not edit `CLAUDE.md`.

## VERIFY

1. `scripts/namespace-view.sh` prints a path ending `/.namespace/rookery`, and `test -f .namespace/rookery/core/0.2.2/typst.toml` passes. Use whatever version `packages/core/*/typst.toml` declares if it is no longer 0.2.2. Older version dirs still present also appear (e.g. `.namespace/rookery/core/0.2.1`).
2. `cat .gitignore` shows `/.namespace/`.
3. `cd packages/search/<newest> && just test` passes (it resolves `@rookery/core` through `scratch-cache.sh`).
4. `just check-versions` passes.

Touches: scripts/namespace-view.sh, scripts/scratch-cache.sh, Justfile, .gitignore, .tangled/workflows/check.yml, .tangled/workflows/check-nixery.yml