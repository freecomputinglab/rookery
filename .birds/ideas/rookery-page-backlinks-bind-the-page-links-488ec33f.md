---
id: rookery-page-backlinks-bind-the-page-links-488ec33f
short-id: '488'
title: Page backlinks bind the page-links ligament
created-at: 2026-12-26T16:32:48+01:00
priority: 2
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-26T16:33:43+01:00
---
## Problem

When a page-level link to a note is added, the target note's page keeps its old page backlinks after `rheo watch` rebuilds only some pages (a narrowed rebuild). Paths are relative to `/home/lox/code/_tangled/fcl.ohrg.org/rookery/packages/core/0.2.2` (unreleased, so it can be edited).

- `.marrow.typ` ~285-295: every vertebra that ran attaches its outbound page links under `_LIG-PAGE-LINKS` (`page-links`).
- `.marrow.typ` ~308-327, the `page-backlinks` loop over `_page-links()`: binds `idea:<target>` / `idea-body:<target>` on the LINKING page (`page: handle`). Nothing binds `_LIG-PAGE-LINKS` on the page that RENDERS the target's page backlinks: `rg -n '_bind\(_LIG-PAGE-LINKS' .marrow.typ src` prints nothing.
- So adding `See also @idea:X.` at page level in vertebra A recompiles only A. X's owning page shows page backlinks from `_page-links()` and never recompiles.
- Seen 2026-12-26 in rheo's soak (`tests/tests/watch_narrow_rookery_soak.rs`): the AddLink steps leave `ideas/n05a.html` and `ideas/n04a.html` stale. This is not finding 5 of rheo's `docs/spikes/narrowed-vs-full.md`, which is about note-level backlinks.

## Steps

1. Find where a target note's page backlinks are rendered (follow `page-backlinks` and `_page-links()`, `src/outline.typ` ~218). On the page that renders them (the target's `origin`, or the minted page's owner), place `_bind(_LIG-PAGE-LINKS, page: <that page>)`. `page-links` is a single aggregate key today, so this recompiles the target when any page's outbound links change. Accept that over-bind, and say so in a LIGAMENTS comment in the house style.
2. Keep the existing outbound `idea:`/`idea-body:` binds.

## Touches

Touches: packages/core/0.2.2/.marrow.typ (and src/outline.typ only if the bind belongs there)

## Verify

1. `cd packages/core/0.2.2 && just test` passes (via the devShell).
2. `rg -n '_bind\(_LIG-PAGE-LINKS' packages/core/0.2.2` prints a hit.
3. A full end-to-end check needs rheo's soak run against core 0.2.2, which currently hangs (filed in rheo). Do not block on it.