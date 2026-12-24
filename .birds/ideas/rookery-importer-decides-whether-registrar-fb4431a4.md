---
id: rookery-importer-decides-whether-registrar-fb4431a4
short-id: fb
title: Importer decides whether registrar-dropped facts clear
created-at: 2026-12-24T10:55:41+01:00
priority: 1
labels:
- feat-courses-import
- austringer
- human
deps: []
closed: true
closed-at: 2026-12-24T12:27:31+01:00
---
## Problem

When the importer refreshes a course file from the registrar, `merge_from_registrar` (`courses/import/crates/record/src/file.rs`, `self.tags.extend(fresh.tags)` ~line 493) keeps every old tag the fresh import lacks. Its doc comment (~line 476) says "Fresh fields that are empty or absent leave the old value". So a registrar-owned fact that disappears upstream can never be cleared: a section rescheduled to no dates keeps its old `course-start`/`course-end`; a URL or instructor list removed upstream stays. `course-withdrawn` is special-cased to always take the fresh value.

## Solution

Decide which `course-*` tags are registrar-owned and whether "absent upstream" should clear them, then make the merge say so explicitly (e.g. a list of registrar-owned tag names: replace or remove each one from the fresh file; keep everything else, including hand-added tags).

## Decide

- Clear on absence, or keep the last known value (and document that)?
- Does an empty string or empty list from the registrar count as absent? Today, for instructors and code, it means "keep the old value".

## Done when

`merge_from_registrar`'s doc comment states the rule, and a record test pins it. The test covers a fresh file without `course-start`, plus one more registrar-owned tag. `cd courses/import && just check` passes.
## Decision

Clear: registrar-owned tags are replaced wholesale on each import, so a fact the registrar stops sending is removed. An empty string or empty list counts as not sent, so it clears too.

The operator confirmed this bird for an agent.
