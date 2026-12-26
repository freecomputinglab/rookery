---
id: rookery-readings-move-to-bibtex-73da2e08
short-id: 73d
title: Readings move to bibtex
created-at: 2026-12-24T09:58:29+01:00
priority: 0
labels:
- feat-events
- human
- parked
deps: []
closed: false
---
A course week's readings (`id` a BibTeX key, `text`, `locator`, `label`, `required`, `note`) are a citation reference, which is `@rookery/bibtex`'s domain. Today the reading object lives in the courses record schema, and in JSCalendar export under `fcl.ohrg.org:courses`. If a second kind wants readings (a reading-group event, a seminar), it should not copy that object.

## Solution

When a second package needs readings, the reading object moves to `packages/bibtex/<version>/schema.json` as a reusable `$defs/reading`, courses' schema refers to it by `$ref`, and the JSCalendar extension key becomes `fcl.ohrg.org:bibtex` with `readings` inside it. Schemas compose by `$ref`, so this adds no Typst import edge.

## Method

- **Parked** until that second consumer exists. Unpark it then.
- **Where.** `$defs/reading` in the courses schema (see `rg -n '"reading"' packages/courses/0.1.0`), `course-to-jscalendar` in `packages/courses/0.1.0/src/standard.typ` (vendor key `_VENDOR = "fcl.ohrg.org:courses"`), and the bibtex kind's schema, `packages/bibtex/<newest>/schema.json`, which already has a `$defs` block.
- **Context.** A citation note's name is the BibTeX key verbatim (`cite-key` in `packages/bibtex/0.2.1/src/format.typ`), so a reading's `id` already resolves to a note by name, with no import.
- **Open decision.** Whether readings should then become notes' own relation (a `from:`-like edge to citation notes) rather than an object array.