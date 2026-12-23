---
id: rookery-record-writes-use-unique-temp-files-acd26ead
short-id: acd
title: Record writes use unique temp files
created-at: 2026-12-23T18:44:31+01:00
priority: 0
labels:
- feat-courses-import
- austringer
deps: []
closed: true
closed-at: 2026-12-23T18:46:07+01:00
---
## Goal

`write_atomic` in `courses/import/crates/record/src/store.rs` cannot clobber another save's temp file, and a file that disappears between the existence check and the read counts as a free path, not an IO error.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Edit only the record crate. Cargo via `nix develop "path:$PWD" -c bash -c 'cd courses/import && just check'`.

Facts (`rg -n 'fn write_atomic|fn resolve|\.exists\(\)' courses/import/crates/record/src/store.rs`):
- `write_atomic` always writes `<path>.tmp` and then renames it over `<path>`. Two saves of one path at once share that temp name.
- `resolve` checks `path.exists()` and then loads the file. If the file is removed in between, that surfaces as a raw `StoreError` from IO.
- `tempfile` is already a dependency of the workspace (`rg -n tempfile courses/import/Cargo.toml`).

## Steps

1. Make the temp file unique: `tempfile::NamedTempFile::new_in(parent)`, write, then `persist(path)`. Map errors onto the existing `StoreError` variants. If `tempfile` is only a dev-dependency of the record crate, move it to `[dependencies]` there.
2. In `resolve`, replace `exists()` + load with a single read that treats `ErrorKind::NotFound` as "free path".
3. Test: two `write_atomic` calls to the same path from two threads both succeed, and the file holds one of the two bodies, whole. Keep every existing test passing.

## Touches

Touches: courses/import/crates/record/src/store.rs, courses/import/crates/record/Cargo.toml, courses/import/crates/record/tests/record.rs

## Done when

`just check` in `courses/import` exits 0, and `rg -n '\.tmp' courses/import/crates/record/src/store.rs` prints nothing.