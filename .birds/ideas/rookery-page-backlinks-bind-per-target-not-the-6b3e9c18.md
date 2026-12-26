---
id: rookery-page-backlinks-bind-per-target-not-the-6b3e9c18
short-id: 6b3
title: Page backlinks bind per target, not the page-links aggregate
created-at: 2026-12-26T16:45:43+01:00
priority: 1
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-26T17:08:17+01:00
---
## Goal

Adding or removing a page-level link re-renders only the target note's owning page, not every note-owning page.

## Facts

Paths are relative to `/home/lox/code/_tangled/fcl.ohrg.org/rookery/packages/core/0.2.2` (unreleased, so it can be edited). Rheo's ligament protocol is described in `/home/lox/code/_tangled/fcl.ohrg.org/rheo/docs/contract.md`, "Ligaments": a page re-renders when a key it binds changes, and `*` makes a bind a prefix bind.

- `src/state.typ:628` `#let _LIG-PAGE-LINKS = "page-links"`: one aggregate key.
- `.marrow.typ:295` `_attach(_LIG-PAGE-LINKS, live-links.at(h, default: ()), page: h)`: each compiled vertebra attaches its whole outbound page-link list under that one key. `_page-links()` (`src/outline.typ` ~218) reads the feed back. Leave this attach alone: it is the data channel.
- `.marrow.typ:338` `_bind(_LIG-PAGE-LINKS, page: origin)`, inside a loop over every note's `origin`: every note-owning page binds the aggregate. This landed today as a deliberately broad first fix. Seen in rheo's soak (2026-12-26): one AddLink step reached 13 dependent vertebrae and fell back to a full rebuild because it crossed rheo's 25% narrowed-rebuild threshold.

## Steps

1. Add `#let _LIG-PAGE-LINK = "page-link:"` beside the other keys in `src/state.typ`, and export it the way the others are exported (check `.marrow.typ:92`'s import list).
2. In `.marrow.typ`, where the per-vertebra `page-links` attach happens (~295), also attach `_LIG-PAGE-LINK + target` (value: `true` or the linking handle) for each target in `live-links.at(h)`, on `page: h`.
3. Replace the aggregate bind at ~338: each note's `origin` binds `_LIG-PAGE-LINK + <that note's id>`, in the same key form the attach uses. Update the LIGAMENTS comment.
4. Check that rheo counts a REMOVED attach (page h no longer links to T, so h stops attaching `page-link:T`) as a change to `page-link:T`. Read `harvest`/the changed-key computation in rheo's `crates/core/src/build.rs` (read-only). If it does not, keep the aggregate bind as well, and say so in the report.

## Touches

Touches: packages/core/0.2.2/.marrow.typ, packages/core/0.2.2/src/state.typ

## Verify

1. `cd packages/core/0.2.2 && just test` passes (via the devShell).
2. `grep -n '_bind(_LIG-PAGE-LINKS' packages/core/0.2.2/.marrow.typ` prints nothing (unless step 4 kept it). Use `grep`, not `rg`: `rg` skips hidden files like `.marrow.typ`.
3. In rheo, run the soak with the fixture repinned to core 0.2.2 / search 0.2.3, in a scratch copy only:
   `cd /home/lox/code/_tangled/fcl.ohrg.org/rheo && cargo build -p rheo && cd tests && ROOKERY_DIR=/home/lox/code/_tangled/fcl.ohrg.org/rookery RHEO_BIN=../target/debug/rheo cargo test --test watch_narrow_rookery_soak -- --ignored`.
   It passes, and the AddLink steps log `narrowed:` with a small vertebra count rather than `full rebuild: dependent set`. Do not land the repin.