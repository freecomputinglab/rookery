---
id: rookery-course-sections-merge-terms-that-slug-7e00da48
short-id: 7e
title: Course sections merge terms that slug the same
created-at: 2026-12-24T10:53:15+01:00
priority: 0
labels:
- feat-courses-feeds
- austringer
deps: []
closed: true
closed-at: 2026-12-24T14:35:51+01:00
---
## Goal

`course-sections()` merges courses whose school or term spellings slug the same (`2026F` and `2026 f`) into one section, so two sections never share a feed path and tag.

Paths are relative to the project root.

## Facts

- `courses/0.1.0/src/sections.typ`, `course-sections()`: `let seen = (:)` (~line 12) is keyed on raw `school + "/" + term` (~lines 13-19). The path and tags are slugged with `_slug` from `src/slug.typ`.

## Steps

1. Key `seen` on `_slug(school) + "/" + _slug(term)` (keep the `none` term case as it is). Keep the first raw spelling for display.
2. Add a unit case to `courses/0.1.0/test/units.typ`: two courses with terms `2026F` and `2026 f` at one school yield one section with `count: 2`.

## Touches

Touches: courses/0.1.0/src/sections.typ, courses/0.1.0/test/units.typ

## Verify

1. `cd courses/0.1.0 && just test` passes.