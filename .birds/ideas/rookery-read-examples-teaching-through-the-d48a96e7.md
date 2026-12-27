---
id: rookery-read-examples-teaching-through-the-d48a96e7
short-id: d48
title: Read examples/teaching through the namespace view
created-at: 2026-12-27T16:26:24+01:00
priority: 1
labels:
- austringer
- refactor-flat-packages
deps: []
closed: true
closed-at: 2026-12-27T16:26:58+01:00
---
`examples/teaching/rheo.toml` still reads `@rookery` from `path = "../../packages"`, and its `Justfile` runs rheo without first regenerating the namespace view. Every other in-repo rheo project reads `path = "../../.namespace/rookery"` and runs `../../scripts/namespace-view.sh` before calling rheo (see `examples/research/rheo.toml` and `examples/research/Justfile`). Once `packages/` is flattened to `packages/<name>/`, rheo 0.7.1 cannot resolve the raw `packages/` path, so this example breaks.

## Solution

Match `examples/research`.

Touches: examples/teaching/rheo.toml, examples/teaching/Justfile

## Method

1. In `examples/teaching/rheo.toml`, change `path = "../../packages"` to `path = "../../.namespace/rookery"`.
2. In `examples/teaching/Justfile`, before each `rheo compile`/`rheo watch` call, add `../../scripts/namespace-view.sh >/dev/null`, exactly as `examples/research/Justfile` does (`rg -n namespace-view examples/research/Justfile`).

**Done when.** `rg -n "^path = " --glob rheo.toml . | rg -v namespace/rookery` prints nothing. `rm -rf .namespace && cd examples/teaching && just build` passes (check.sh included).