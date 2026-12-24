---
id: rookery-scratch-package-cache-applies-only-to-47055287
short-id: '47'
title: Scratch package cache applies only to typst recipes
created-at: 2026-12-24T12:26:34+01:00
priority: 1
labels:
- austringer
deps:
- blocked-by:rookery-flights-test-their-own-rookery-not-the-3ac988a5
closed: true
closed-at: 2026-12-24T12:28:55+01:00
---
`search/0.2.2`, `slipshow/0.2.2` and `todos/0.2.2` Justfiles export `XDG_CACHE_HOME` from `scripts/scratch-cache.sh` for every recipe, so pnpm/vite also see the scratch cache dir. Also: `scratch-cache.sh` deletes and recreates its links on each call, so two recipes run concurrently from one checkout can race (`ln: File exists` under `set -e`).

Touches: search/0.2.2/Justfile, slipshow/0.2.2/Justfile, todos/0.2.2/Justfile, scripts/scratch-cache.sh

1. In those three Justfiles, drop the global export; set `XDG_CACHE_HOME` inline on the recipes that run `typst` (e.g. `XDG_CACHE_HOME="$(../../scripts/scratch-cache.sh)" typst ...`).
2. In `scratch-cache.sh`, replace delete-then-link with `ln -sfn` per link (into a temp name and `mv -T` for atomicity), removing only links whose namespace vanished.

VERIFY: `just test` and `just build` pass in each of the three packages; `bd status <id>`.