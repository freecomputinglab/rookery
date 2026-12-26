---
id: rookery-check-versions-catches-consumers-that-71f04fce
short-id: 71f
title: Check-versions catches consumers that mix core versions
created-at: 2026-12-26T15:54:34+01:00
priority: 2
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-26T15:59:47+01:00
---
## Problem

`just check-versions` (`scripts/versions.py`, `def check():`, find with `rg -n '^def check\(' scripts/versions.py`) checks only the trees under `packages/`. The two in-repo consumers, `example/` and `site/`, are never checked, and `just bump` never repins them. When a bump makes a new core reachable, a consumer that moves one package but not the others loads two core versions, and rheo fails the build with an `asset path collision` on `core.css`. This happened when `example/` moved timeline to 0.2.2 (which imports core 0.2.2) while its other pins still imported core 0.2.1.

## Steps

1. In `scripts/versions.py`, add a consumer check, called from `check()`, over `example/` and `site/` (their `.typ` files; reuse `text_files` and the `SPEC` regex already in the file). For each consumer tree, collect every `@rookery/<name>:<v>` it pins. For each pinned package version, find the core version it imports (the same way `check()` reads a package's imports: `src_imports`), and add any direct `@rookery/core:<v>` pin. If the set of core versions has more than one member, FAIL with one line naming the tree, each core version, and one file that leads to it. Also FAIL when a consumer pins a `<name>:<v>` whose directory `packages/<name>/<v>` does not exist.
2. In `bump()`, after the cascade, print one `notice:` line per consumer file that pins a package the cascade cut, saying the consumer still pins the old version (do not edit consumers; repinning them is a deliberate, separate change).
3. Add the new check to the comment or docstring that describes what `check-versions` covers, and to `CLAUDE.md` where it describes `just check-versions`, if it does (`rg -n 'check-versions' CLAUDE.md`).

## Verify

1. `just check-versions` prints `OK` on the current tree, or, if `site/` still mixes cores (it pinned core 0.2.0 everywhere at filing, which is consistent), reports exactly the mixed trees.
2. Temporarily edit one `example/` file to pin `@rookery/timeline:0.2.1` (core 0.2.1) beside the others on core 0.2.2: `just check-versions` fails naming `example/`. Revert the edit.

Touches: scripts/versions.py, CLAUDE.md