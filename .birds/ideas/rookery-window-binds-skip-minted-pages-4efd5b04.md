---
id: rookery-window-binds-skip-minted-pages-4efd5b04
short-id: 4ef
title: Window binds skip minted pages
created-at: 2026-12-26T17:27:31+01:00
priority: 1
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-26T17:28:51+01:00
---
## Problem

Every build logs `ligaments harvest dropped malformed node(s) dropped=6`. The six nodes are binds whose `page` is a minted page (`ideas:n01a` and so on), not a vertebra, with key `idea:idea:<id>`. They come from backlink windows that the marrow renders on minted pages. rheo drops binds on unknown pages. They're harmless, because the owning vertebra binds the same keys, but noisy.

Paths are relative to `/home/lox/code/_tangled/fcl.ohrg.org/rookery/packages/core/0.2.2` (unreleased, so it can be edited).

- `src/window.typ` ~487 (`#window`) and ~668 (`#idea-body`): `if type(state("rheo-handle").get()) == str { _transcluded-binds(...) }`. That guard is true on minted pages.
- `src/state.typ:677` `#let _bindable(p) = type(p) == str and (_rheo-ctx() == none or _is-vertebra(p))` is the right guard. `_bind` already uses it at ~681 and ~699.

## Steps

1. At both sites, guard with `_bindable(state("rheo-handle").get())` instead of the type check. Import `_bindable` if `window.typ` does not have it.
2. Check that the `binds` for `idea-body`'s own `idea:`/`idea-body:` keys (same area) use the same guard.

## Touches

Touches: packages/core/0.2.2/src/window.typ

## Verify

1. `cd packages/core/0.2.2 && just test` passes (via the devShell).
2. Compiling rheo's rookery fixture (or core's demo) against this flight no longer logs `dropped malformed node(s)`. Check with `RUST_LOG=rheo=debug` or plain output.