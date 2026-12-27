---
id: rookery-raise-in-repo-rheo-toml-versions-to-0-7-347ec3ce
short-id: '34'
title: Raise in-repo rheo.toml versions to 0.7.1
created-at: 2026-12-27T16:27:18+01:00
priority: 1
labels:
- austringer
- refactor-flat-packages
deps:
- blocked-by:rookery-flatten-packages-to-one-dir-each-c24a7b92
closed: true
closed-at: 2026-12-27T16:35:25+01:00
---
Every build of an in-repo rheo project warns `rheo.toml version 0.7.0 does not match rheo version 0.7.1. Run rheo migrate`: 32 `rheo.toml` files declare `version = "0.7.0"` (`rg -l '^version = "0.7.0"' --glob rheo.toml .`), while CI pins rheo 0.7.1 (`rg -n "rheo/v" .tangled/workflows`) and 0.7.1 is installed locally. The operator decided the in-repo floors follow the rheo CI pins.

## Solution

Move every in-repo `rheo.toml` at `version = "0.7.0"` to `"0.7.1"`, via `rheo migrate` so any migration it knows about is applied too.

Touches: every `rheo.toml` matching `^version = "0.7.0"` (examples/*, site/, and the demo/test projects under packages/)

## Method

1. For each file from the `rg -l` above, run `rheo migrate <project-dir>` (dry run) and read what it would change. If it only bumps `version`, run `rheo migrate --apply <project-dir>`. If it proposes anything else, apply only the version bump by hand (`version = "0.7.1"`) and list that project and the proposed change in your report.
2. Leave files declaring any other version alone (they are not at 0.7.0), and do not touch `[tool.rheo] min_version` in any `typst.toml`.
3. Confirm the warning is gone: `cd examples/research && just build 2>&1 | rg -c "does not match"` prints 0 (search and slipshow need `just build` first).

**Done when.** `rg -l '^version = "0.7.0"' --glob rheo.toml .` prints nothing; `just build` in `examples/research`, `examples/teaching` and `packages/core/test/rheo` (`just check`) pass without the version warning; `just check-versions` passes.