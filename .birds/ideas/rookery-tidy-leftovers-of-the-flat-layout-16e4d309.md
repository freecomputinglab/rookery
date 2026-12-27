---
id: rookery-tidy-leftovers-of-the-flat-layout-16e4d309
short-id: 16e
title: Tidy leftovers of the flat layout
created-at: 2026-12-27T16:33:48+01:00
priority: 1
labels:
- austringer
- refactor-flat-packages
deps: []
closed: true
closed-at: 2026-12-27T16:34:32+01:00
---
Four small leftovers now that `packages/` is flat (`packages/<name>/`, one version each):

1. `scripts/namespace-view.sh`, the manifest loop `for manifest in "$root"/packages/*/typst.toml "$root"/packages/*/*/typst.toml`: the second glob matches a shape that no longer exists and would pick up any stray nested manifest (e.g. a leftover old version dir) as a second claim. Drop it, and fix the header comment if it mentions both shapes.
2. `packages/core/test/rheo/Justfile`, header comment: "locally it is the sibling `rheo/` crate (`cargo install --path ../../../../rheo`, …)". rheo is not inside or beside this repo at that path. Say "install rheo from a rheo checkout (`cargo install --path <rheo-checkout>/crates/cli`) or point at a built binary" — check the crate path in rheo's README if unsure, otherwise drop the path and just say "a rheo checkout".
3. `packages/core/test/rheo/Justfile` has a `typst` recipe that resolves `@rookery/core` from the Typst cache but does not set one, so `just typst` run in that dir fails with "package not found" unless a cache is linked. Other package Justfiles do `export XDG_CACHE_HOME := \`../../scripts/scratch-cache.sh\`` (`rg -n scratch-cache packages/timeline/Justfile`). Add the equivalent with the right climb from `packages/core/test/rheo/` (`../../../../scripts/scratch-cache.sh`), placed so it applies to the `typst` recipe; check it does not break `just check` / `just build` there.
4. `scripts/validate_schemas.py` labels results `f"{pkg}/{ver}/schema.json"` and similar (`rg -n "{pkg}/{ver}" scripts/validate_schemas.py`), which reads as a path that no longer exists. Label as `f"{pkg}/schema.json ({ver})"` and likewise for the other labels. Keep the `$id` URL check (`want = f"{BASE}/{pkg}/{ver}/schema.json"`) unchanged: that is an identifier, not a path.

Touches: scripts/namespace-view.sh, packages/core/test/rheo/Justfile, scripts/validate_schemas.py

**Done when.** `rg -n "packages/\*/\*/typst.toml" scripts/namespace-view.sh` prints nothing; `rm -rf .namespace && scripts/namespace-view.sh` succeeds; `cd packages/core/test/rheo && just check && just typst` pass; `just validate-schemas` passes and its output has no `pkg/ver/` labels; `just check-versions` passes.