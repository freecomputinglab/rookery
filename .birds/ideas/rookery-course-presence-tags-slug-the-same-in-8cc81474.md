---
id: rookery-course-presence-tags-slug-the-same-in-8cc81474
short-id: 8cc
title: Course presence tags slug the same in Typst and Rust
created-at: 2026-12-24T10:52:16+01:00
priority: 1
labels:
- feat-courses-feeds
- austringer
deps: []
closed: true
closed-at: 2026-12-24T10:53:04+01:00
---
## Goal

A course's `school-*` and `term-*` presence tags are spelled the same whether the importer (Rust) or `#course` (Typst) mints them, and `course-sections` builds feed paths that are always safe.

Paths are relative to the project root.

## Facts

- Rust slugifies: `courses/import/crates/record/src/store.rs`, `pub fn slugify(s: &str)`. It lowercases, turns each run of non-alphanumerics into one `-`, and trims the ends. `CourseFile::new` and `set_term_code` use it for the `school-`/`term-` presence tags (`rg -n 'slugify' courses/import/crates/record/src`).
- Typst does not slugify:
  - `courses/0.1.0/src/course.typ` ~lines 28-30: `"school-" + tags.course-school`, `"term-" + tags.course-term`.
  - `courses/0.1.0/src/sections.typ` ~lines 28-30: `tag: "term-" + term`, `school-tag: "school-" + school`, `path: "courses/" + school + "/" + term + ".xml"`.
- So a term `2026F` gets `term-2026F` from Typst and `term-2026f` from the importer, and `course-filter` misses rows. A value with `/` or spaces produces a bad feed path.

## Steps

1. Add `_slug(s)` to `courses/0.1.0/src/` (in `course.typ`, or a small shared file both import). It mirrors Rust's `slugify` exactly: lowercase, runs of non-alphanumeric become one `-`, ends trimmed. Comment it as the counterpart of `slugify` in `store.rs`.
2. Use it for the presence tags in `course.typ`, and for `tag`, `school-tag` and the two path segments in `sections.typ`.
3. Add a unit case: `course-school: "NYU"`, `course-term: "2026 F"` yields tags `school-nyu` and `term-2026-f`, and the section path `courses/nyu/2026-f.xml`.

## Touches

Touches: courses/0.1.0/src/course.typ, courses/0.1.0/src/sections.typ, courses/0.1.0/test/units.typ

## Verify

1. `cd courses/0.1.0 && just test` passes.
2. `cd example && just build` exits 0, and `example/build/html/courses/nyu/1268.xml` still exists.