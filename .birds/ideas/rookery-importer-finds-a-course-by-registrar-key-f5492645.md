---
id: rookery-importer-finds-a-course-by-registrar-key-f5492645
short-id: f54
title: Importer finds a course by registrar key
created-at: 2026-12-24T10:29:28+01:00
priority: 2
labels:
- feat-courses-import
deps:
- blocked-by:rookery-courses-unpack-record-into-tags-09100a4a
closed: true
closed-at: 2026-12-24T10:54:08+01:00
---
## Goal

The course importer finds an existing course file by its registrar key, wherever that file lives, before it falls back to the path computed from the current code and section. A section renumbered or re-coded by the registrar (same key, new code or section) then merges into the file the owner has been annotating, instead of orphaning it with its weeks and assignments. Also, withdrawing a dropped section moves `updatedAt`, so the change shows in that section's feed. Decided over "keep and document", "add a stable id" and "heuristic merge"; a reissued CRN (new key, same section) still becomes a new file, by design.

Paths are relative to `courses/import/`. Run commands from there. Precondition: the bird "Courses keep their scalar facts in tags" has landed, so a course file's school, term and registrar key are tags read through `CourseFile` accessors (`rg -n 'fn registrar_key\(|fn school\(|fn term_code\(' crates/record/src/file.rs` gives three hits). If not, stop and report.

## Facts (anchors run at filing; the precondition bird has since moved these fields into tags)

- `crates/record/src/store.rs`: `path_for` (~line 39) builds `<root>/<school>/<term-dir>/<slug>.json`; `write_to` (~85) writes as-is; `resolve` (~95) starts at `path_for`, and if the occupant there has a different registrar key tries `<stem>-2.json`, `-3`, ...; a keyless record or occupant takes the plain path; a corrupt occupant is an error; `save` (~126) calls `resolve`, merges into the occupant with `merge_from_registrar`, sets `updated_at` (kept when `old.content() == file.content()`, else now), and writes atomically.
- `Store::school_files` (or the function listing a school's course files; see test `school_files_lists_course_files_and_skips_the_files_around_them` in `crates/record/tests/record.rs` ~186) already walks the store; reuse it for the index.
- `crates/scrape/src/lib.rs` withdrawal loop (`// 2. Withdrawals.`, ~257-276) sets the withdrawn timestamp (after the precondition bird, through `set_withdrawn_at`) and calls `store.write_to(path, &file)`, which does not touch `updated_at`. Restores go through `store.save` (~252), whose merge clears the withdrawal.
- Reference design: fledgling's `Index` (`/home/lox/code/_other/fledgling/crates/store/src/store.rs`, read-only): `by_key` maps `(school, termCode, registrarKey)` to a path, built by `fn registrar_key`; `fn resolve` looks up by key before falling back to a slug path.
- Tests to keep green: `colliding_sections_get_separate_files` (`crates/record/tests/record.rs` ~156, two different keys that slugify alike get `-2`), `resave_keeps_owner_fields_and_created`, `unchanged_refresh_leaves_updated_at`; in `crates/scrape/tests/scrape.rs`, `dropped_key_is_withdrawn_and_restored` (~264), `hand_entered_record_is_never_withdrawn` (~376), `termless_record_is_never_withdrawn` (~453).

## Steps

1. In `store.rs`, add a key index: a map `(school, term_code, registrar_key) -> PathBuf` built by scanning the store's course files once (lazily on first `resolve`, or once per `Store` value; files with no key or no term are not indexed). A file that fails to parse is skipped here; `resolve`'s own corrupt-file check still applies at the target path. Two files with the same index key is a store error naming both paths.
2. In `resolve`, look the record's `(school, term, key)` up in the index first; on a hit, return that path and its occupant, even if `path_for` would now compute another. Only on a miss fall back to today's `path_for` plus `-N` logic. After `save` writes a new file, add it to the index.
3. A merged file keeps its path and its idea `name` (the slug at first write). Document in `crates/record/src/store.rs`'s module comment and in `README.md` that a course file's name is fixed at first write and can drift from a later code or section; the course's `course-code`/`course-section` tags carry the current values.
4. In the scrape withdrawal loop, set `updated_at` to `now` alongside the withdrawal before `write_to`.
5. Tests in `crates/record/tests/record.rs`: a renumbered section (same school, term and key; section `001` becomes `002`) saves into the original file, keeps its weeks, assignments, `created` and name, and leaves no second file; a reissued key (same code and section, new key) still writes `-2` (documents case 1); `colliding_sections_get_separate_files` unchanged. In `crates/scrape/tests/scrape.rs`, extend `dropped_key_is_withdrawn_and_restored` to assert `updated_at` moved on withdrawal.

## Non-goals

- No stable id, no `relink` command, no heuristic merge of reissued keys.
- Do not move or rename existing files, and write no redirects.
- No Typst changes.

## Touches

Touches: crates/record/src/store.rs, crates/record/tests/record.rs, crates/scrape/src/lib.rs, crates/scrape/tests/scrape.rs, README.md

## Verify

1. `cd courses/import && just check` passes (fmt, clippy `-D warnings`, all tests).
2. `cd courses/0.1.0 && just test` still passes.
## Note on sources

`/home/lox/code/_other/fledgling` is not checked out on every machine. If it is absent, treat the fledgling reference as a description only, and take dependency versions from `tools/Cargo.toml` (the workspace the ideas TUI created) or `courses/import/Cargo.toml`.
