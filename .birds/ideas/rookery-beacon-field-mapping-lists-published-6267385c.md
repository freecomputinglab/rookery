---
id: rookery-beacon-field-mapping-lists-published-6267385c
short-id: '626'
title: Beacon field mapping lists published and updated
created-at: 2026-12-23T18:42:43+01:00
priority: 0
labels:
- fix-core-comment-style
- austringer
deps: []
closed: true
closed-at: 2026-12-23T18:45:18+01:00
---
## Goal

The "Field mapping" comment above the `<feeds:item>` beacon in `core/0.2.1/.marrow.typ` lists every key the beacon payload sets. Today it covers `id`, `page`, `title` and `categories`. The payload also sets `published` and `updated`.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Edit comments only, in `core/0.2.1/.marrow.typ`. Read `CLAUDE.md` "Comment style".

## Steps

1. `rg -n 'Field mapping' core/0.2.1/.marrow.typ` (one hit, near line 878) and `rg -n 'published: rec.created' core/0.2.1/.marrow.typ` (the payload, near line 906).
2. Add two bullets in the existing style:
   - `published`: the note's `created`.
   - `updated`: `_syndicate-updated` — the project's `syndicate: (updated: ..)` function if given, else `created`. Atom requires it.
3. If the inline comment beside `updated:` in the payload now repeats the new bullet word for word, delete the inline one.

## Touches

Touches: core/0.2.1/.marrow.typ

## Done when

The comment lists six keys. `cd core/0.2.1 && just test` prints "units OK".