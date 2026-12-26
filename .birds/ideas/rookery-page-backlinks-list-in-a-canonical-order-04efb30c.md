---
id: rookery-page-backlinks-list-in-a-canonical-order-04efb30c
short-id: 04e
title: Page backlinks list in a canonical order
created-at: 2026-12-26T17:27:31+01:00
priority: 2
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-26T17:35:13+01:00
---
## Problem

When `rheo watch` rebuilds only some pages (a narrowed rebuild), a minted idea page can list its page backlinks in a different order than a full build does. Example from rheo's rookery soak (2026-12-26, seeds 1–3, about 3 failing steps each): `ideas/n04a.html` lists N08, N03 after a full build and N03, N08 after a narrowed one. Everything else on the page is identical. This is now the only thing failing the soak.

Paths are relative to `/home/lox/code/_tangled/fcl.ohrg.org/rookery/packages/core/0.2.2` (unreleased, so it can be edited).

- `src/outline.typ` `_page-links` (~218) builds a dict whose key order depends on which pages compiled this pass: live window-mark pages first, then beacon pages, then fed pages that did not compile.
- `.marrow.typ` ~312-317, the `page-backlinks` loop, appends handles in that iteration order. The list is read at ~678: `page-backlinks.at(id, default: ()).filter(h => h != origin)`.

## Steps

1. Give each page-backlinks list a canonical order that does not depend on which pages compiled. Spine order is best, if core has a helper for a page's spine position (look for how other lists, e.g. outline or window order, are made spine-stable). Otherwise sort by handle. Apply it where the list is read (~678) or once after the loop.
2. Leave note-level backlinks alone, unless they show the same instability (check `_reg-final`, which `docs/spikes/narrowed-vs-full.md` cause 3 in the rheo repo describes).

## Touches

Touches: packages/core/0.2.2/.marrow.typ (and src/outline.typ only if the ordering belongs there)

## Verify

1. `cd packages/core/0.2.2 && just test` passes (via the devShell).
2. rheo's soak passes for seeds 1, 2 and 3 with the fixture fully repinned to core 0.2.2 / search 0.2.3. Do the repin in a scratch copy of rheo, never in the rheo nest. Include the `#import "@rookery/core:0.2.1"` template in `tests/tests/watch_narrow_rookery_soak.rs` `fn new_page` (~377), or NewPage steps fail on an asset collision. Run with `ROOKERY_DIR=<this flight>`.