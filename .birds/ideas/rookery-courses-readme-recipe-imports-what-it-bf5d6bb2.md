---
id: rookery-courses-readme-recipe-imports-what-it-bf5d6bb2
short-id: bf5
title: Courses readme recipe imports what it uses
created-at: 2026-12-24T10:40:31+01:00
priority: 1
labels:
- feat-idea-kinds
- austringer
deps:
- blocked-by:rookery-validate-every-schema-json-98c34a13
- blocked-by:rookery-courses-unpack-record-into-tags-09100a4a
- blocked-by:rookery-importer-finds-a-course-by-registrar-key-f5492645
closed: true
closed-at: 2026-12-24T10:55:04+01:00
---
## Goal

The courses readme's feed recipe compiles as written, and the record crate's tests pin that every built course file names the course kind.

Paths are relative to the project root.

## Facts

- `courses/0.1.0/readme.md`, the "Advertising sections" snippet (`rg -nF 'idea-source(kind: COURSE-KIND' courses/0.1.0/readme.md`): it imports `@rheo/feeds` and `@rookery/core` but not `@rookery/courses`, yet uses `COURSE-KIND`, `course-sections`, `course-filter` and `course-updated`.
- `courses/import/crates/record/src/lib.rs` re-exports `KIND_URI`; `CourseFile` has `kinds: Vec<String>` (`#[serde(default)]`). `courses/import/crates/record/tests/record.rs` validates built files against `schema.json`, which does not require `kinds`.

## Steps

1. In the readme snippet, add `#import "@rookery/courses:0.1.0": COURSE-KIND, course-sections, course-filter, course-updated` after the core import.
2. In `record.rs`, add one assertion (in the test that builds a `CourseFile`, or a new small test) that the built file's `kinds` contains `KIND_URI`.

## Non-goals

- No change to `schema.json` or to any `src/` file.

## Touches

Touches: courses/0.1.0/readme.md, courses/import/crates/record/tests/record.rs

## Verify

1. `cd courses/import && cargo test -p rookery-courses-record` passes.
2. `rg -nF '@rookery/courses:0.1.0' courses/0.1.0/readme.md` hits inside the "Advertising sections" snippet.