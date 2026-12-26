---
id: rookery-just-parity-resolves-rookery-from-its-83e81b8f
short-id: '83'
title: just parity resolves rookery from its own checkout
created-at: 2026-12-26T19:59:50+01:00
priority: 2
labels:
- austringer
- feat-search-pagefind
deps: []
closed: true
closed-at: 2026-12-26T20:01:30+01:00
---
## Goal

`just parity` in `packages/search/0.2.3` compiles its Typst side against the checkout it runs in, as `just test` already does. Today a bare `node test/parity.mjs` inside a flight either fails with `package not found (searched for @rookery/core:0.2.2)` or silently tests whatever `~/.cache/typst/packages/rookery` points at.

## Background (checked)

- `packages/search/0.2.3/Justfile` defines `cache := \`../../../scripts/scratch-cache.sh\`` (line 4). The `test` and `check` recipes prefix their `typst compile` lines with `XDG_CACHE_HOME={{cache}}`.
- The `parity` recipe (`rg -n '^parity:' packages/search/0.2.3/Justfile`) runs `node test/parity.mjs` with no prefix. The last line of `check` (`rg -n '^    node test/parity.mjs' packages/search/0.2.3/Justfile`) does the same. `test/parity.mjs` shells out to `typst`, which reads `XDG_CACHE_HOME` from the environment.

Touches: packages/search/0.2.3/Justfile

## Steps

1. Prefix both `node test/parity.mjs` lines with `XDG_CACHE_HOME={{cache}} `.
2. From inside a flight or any checkout other than the one `link-cache` points at, run `just parity`. It must pass.

## Done when

`just parity` passes from a flight without `link-cache` pointing at it.