---
id: rookery-windows-bind-the-notes-their-7b52ec07
short-id: 7b5
title: Windows bind the notes their transcluded refs name
created-at: 2026-12-26T16:32:48+01:00
priority: 2
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-26T16:34:00+01:00
---
## Problem

A page holding `#window("A")`, where A's body references `@idea:B`, keeps B's old title inside the window after B is retitled and `rheo watch` rebuilds only some pages (a narrowed rebuild). Paths are relative to `/home/lox/code/_tangled/fcl.ohrg.org/rookery/packages/core/0.2.2` (unreleased, so it can be edited).

- `src/window.typ` ~631-641, in `idea-body`: binds only `idea:<id>` and `idea-body:<id>` for the transcluded note. Its comment says nested content is "bound through the transcluded note's own `rec.links`". But those binds (`src/state.typ` ~762-763, `_idea-ligaments`) sit on the transcluded note's own `origin` page, not on the page holding the window.
- Seen 2026-12-26 in rheo's soak: `notes/n08.typ` has `#window("n04a")`, and n04a's body says `@idea:n02a`. After `Retitle n02a`, `notes/n08.html` shows `N02 A Soak` in the narrowed build and `N02 A` in the full one.

## Steps

1. In `idea-body`'s `binds`, also bind `_LIG-IDEA + x` for every link target `x` in the transcluded note's `rec.links`, on the calling page. Include `_LIG-IDEA-BODY + x` too when `unfurl > 1` lets nested windows transclude x's body. When nested windows unfurl further (`_window-depth`), walk the links transitively up to that depth.
2. Fix the comment to say what is bound and where.

## Touches

Touches: packages/core/0.2.2/src/window.typ

## Verify

1. `cd packages/core/0.2.2 && just test` passes (via the devShell).
2. A unit or demo check in core's own tests shows a window's page binds `idea:<x>` for a ref inside the transcluded body, if core's test harness can observe binds (look for existing tests on `_bind`/ligaments first).