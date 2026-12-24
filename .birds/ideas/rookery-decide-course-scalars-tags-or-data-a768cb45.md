---
id: rookery-decide-course-scalars-tags-or-data-a768cb45
short-id: a7
title: 'Decide course scalars: tags or data'
created-at: 2026-12-24T09:58:29+01:00
priority: 2
labels:
- feat-events
- human
deps: []
closed: true
closed-at: 2026-12-24T10:29:55+01:00
---
The bird "Courses unpack record into tags" copies a course's scalar facts (school, term, code, section, instructors, url, registrar key, withdrawn) from the registrar record in `data` into `course-*` tags at mint time, and keeps them in `data` too. That stores each fact twice on every course note. The events design agreed on 2026-12-24 rests on the opposite rule: tags are the stored primitive, standard forms are derived on export, and nothing is duplicated between tags and `data`. The two need reconciling before that bird is flown.

## Solution

One of these, decided and written back into "Courses unpack record into tags" (it is blocked on this bird until then):

- **A. Move, don't copy.** The importer writes the scalars as `course-*` tags in the JSON file's `tags` and drops them from `data`, so `data` keeps only nested material (`meetings`, `weeks`, `assignments`, `registrarExtra`). This is one source, and it matches the kind contract's "`data` only for nested payload". It costs a record schema change and an importer change, and every existing course JSON file needs migrating (the importer can do it on its next save).
- **B. Derive and accept it.** Keep the copy. `data` is the single authored source, the tags are computed from it at mint and never written by hand, so the two cannot disagree. It is cheap, but the serialized idea still carries both, and a reader of the JSON sees every fact twice.
- **C. Read `data` directly.** Drop the unpacking. Catalog views and filters read `data` as they do today, and the course kind constrains `data` (the kind contract allows one kind per idea to own it). There is no duplication, but filtering by course code or section is not a tag query.

## Method

- **Where it bites.** `#course` in `courses/0.1.0/src/course.typ` (the `let added = (course: none, ..` dictionary), `course-sections()` in `src/sections.typ`, `_row` and `courses-table` in `src/table.typ`, and the importer's `CourseFile::from_summary` in `courses/import/crates/record/src/file.rs`, which already writes the `course`, `school-*` and `term-*` flat tags into the file's `tags` (option A would extend that).
- **Context.** The flat `school-*`/`term-*` tags are not duplication in the same sense. They are presence tags that feeds and search pills filter on, and they have no other home.
- **Done when.** The chosen option is recorded here and "Courses unpack record into tags" is edited to match (or abandoned, for C).
## Decided (2026-12-24)

Option A, move: the scalars live only in `course-*` tags; `data` keeps nested material plus prose and bookkeeping. The importer writes schema version 2 and upgrades version-1 files on read. Bird "Courses keep their scalar facts in tags" (formerly "Courses unpack record into tags"); section start and end dates follow as `course-start`/`course-end` tags.
