---
id: rookery-store-save-reads-the-existing-file-once-c9ede460
short-id: c9
title: Store save reads the existing file once
created-at: 2026-12-23T17:55:08+01:00
priority: 0
labels:
- feat-courses-import
- austringer
deps: []
closed: true
closed-at: 2026-12-23T18:44:10+01:00
---
## Goal

`Store::save` in `courses/import/crates/record/src/store.rs` reads and parses the file already on disk once, not three times, and treats a corrupt file the same way everywhere.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`; edit `courses/import/crates/record/src/store.rs` only. Cargo via `nix develop "path:$PWD" -c bash -c 'cd courses/import && just check'`.

Facts (`rg -n 'fn save|fn resolve|on_disk' courses/import/crates/record/src/store.rs`):
- `resolve` opens candidate files to compare `registrar_key` and propagates a parse error as `StoreError`.
- `save` then calls `self.load(&path)?` (propagates), and afterwards re-reads the same path into `on_disk` with `.ok()` twice (swallows errors) only to compare `content()` for `updatedAt`.

## Steps

1. In `save`, load the existing file once (`Option<CourseFile>`, propagating a parse error as `load` does), keep a clone of it as `old`, merge into it, and compute `updatedAt` from `old` — drop the `on_disk` re-read.
2. Optionally let `resolve` return the parsed file it already read for the chosen path, so `save` does not re-open it; keep this only if it stays simple.
3. Keep every existing test passing; add one test that a corrupt existing file makes `save` return an error and leaves the file unchanged.

## Touches

Touches: courses/import/crates/record/src/store.rs

## Done when

`just check` in `courses/import` exits 0; `rg -n 'on_disk|\.ok\(\)' courses/import/crates/record/src/store.rs` shows no re-read in `save`.