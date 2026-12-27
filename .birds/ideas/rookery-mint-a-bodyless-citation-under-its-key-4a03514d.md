---
id: rookery-mint-a-bodyless-citation-under-its-key-4a03514d
short-id: 4a
title: Mint a bodyless citation under its key
created-at: 2026-12-27T16:41:01+01:00
priority: 2
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-27T16:41:26+01:00
---
`#(refs.citation)("key")` with no body mints a note whose id is a slug of the entry's title (`bush-as-we-may-think-1945`), not the key (`bush1945`). `@bush1945` then has no target, and a page template that reads the key back from the id (as `examples/research/content/_lib/template.typ`'s `citation-page` does with `id.split(":").last()`) panics with "no `bush-as-we-may-think-1945` in the bibliography".

Cause: `citation` in `packages/bibtex/src/lib.typ` (`citation: (key, title: auto, ..)`) calls `note(key, ..args)`, and `note` calls `mint(key, title: .., ..args)`. With no body in `args`, core's `#idea` receives a lone string positional, which it reads as the BODY, not the name (`packages/core/src/idea.typ`, the `pos.len() == 1` branch: only a `label` is a name). `all()` already avoids this by calling `note(key, [], known: known)` explicitly; the comment above that call says why (`rg -n "note\(key, \[\]" packages/bibtex/src/lib.typ`). `citation` has no such guard, so `#(refs.citation)("k")[]` works and `#(refs.citation)("k")` silently mis-names.

Repro: in `examples/research`, add a page with `#(BIBTEX.citation)("bush1945")` (no `[]`) and build; it panics as above. With `[]` it builds.

## Solution

Make `citation` with no body behave like `citation(..)[]`.

Touches: packages/bibtex/src/lib.typ, packages/bibtex/readme.md (only if it documents the body as required)

## Method

1. In `citation` (or in `note`, so every caller is covered), if `args.pos()` is empty, pass an empty body `[]` before the named args, mirroring `all()`'s call. Keep `all()`'s explicit `[]` (harmless) or drop it if `note` now handles it, updating its comment to describe the present.
2. Check the `keywords == "existing"` branch (`context note(..)`) gets the same fix.
3. Add a regression test beside bibtex's existing tests (`ls packages/bibtex/test`): a bodyless `citation("key")` whose minted id is the key (e.g. assert `idea-href` / the `ideas()` row id equals the key, matching how existing tests assert ids).

**Done when.** A bodyless `#(refs.citation)("k")` mints id `k`; `cd packages/bibtex && just test` passes with the new test; `cd examples/research && just build` passes.