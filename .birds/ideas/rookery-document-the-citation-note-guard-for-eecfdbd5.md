---
id: rookery-document-the-citation-note-guard-for-eecfdbd5
short-id: eec
title: Document the citation-note guard for idea-page-template
created-at: 2026-12-27T16:11:42+01:00
priority: 1
labels:
- austringer
- refactor-examples
deps: []
closed: true
closed-at: 2026-12-27T16:12:19+01:00
---
A rookery mixing bibtex citation notes with hand-written ideas has one `idea-page-template` (core's `rookery(..)` show-rule option) running on every idea page. A template that appends `(refs.fields)(key)` to show each citation's record panics with "no `<key>` in the bibliography" on any plain idea, because `entry(key)` in `packages/bibtex/0.2.2/src/lib.typ` (the `let entry = key =>` closure, `assert(e != none, ..)`) treats a missing key as an error. The bibtex readme says where a missing key becomes an error but never shows the page-template pattern, so every consumer rediscovers it.

## Solution

Add a short example to `packages/bibtex/0.2.2/readme.md` showing an `idea-page-template` that renders the record only for citation notes, guarding on the `citation` tag. Code behaviour is unchanged.

Touches: packages/bibtex/0.2.2/readme.md

## Method

- Working example to copy: `examples/research/content/_lib/template.typ`, the `citation-page` function (guard: `if id != none and "citation" in note.at("tags", default: ()) { (refs.fields)(id.split(":").last()) }`) and the `idea-page-template: citation-page` argument.
- Place it near the `fields(key, show-fields: auto)` row of the function table or in its own small section after it (`rg -n "fields\(" packages/bibtex/0.2.2/readme.md`). Name the tag as `citation`, i.e. whatever the factory's `tag:` is (default `citation`).
- Readme only: no version bump.

**Done when.** The bibtex 0.2.2 readme carries the guarded template example and says why the guard is needed (plain ideas have no bib entry). `rg -n idea-page-template packages/bibtex/0.2.2/readme.md` finds it.