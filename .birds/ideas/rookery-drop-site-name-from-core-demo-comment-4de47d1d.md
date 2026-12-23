---
id: rookery-drop-site-name-from-core-demo-comment-4de47d1d
short-id: 4d
title: Drop site name from core demo comment
created-at: 2026-12-23T18:50:58+01:00
priority: 1
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-23T18:54:54+01:00
---
## Goal

`core/0.2.1/demo/pure/ligaments.typ` names no real site. Its header comment says "confirmed on the real waterline build (1767 pages)". The operator's rule for shipped package source is to name no site, keep each number, and describe the site instead.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Comments only.

## Steps

1. `rg -n -i waterline core/0.2.1/demo/pure/ligaments.typ` (one hit, ~line 10).
2. Replace "the real waterline build (1767 pages)" with "a large real site (1767 pages)". This matches the wording already used in `core/0.2.1/src/idea.typ`. Change nothing else.
3. Leave the demo FIXTURE named "Waterline" alone (`core/0.2.1/demo/rheo/content/ideated-named.typ`, its `check.sh` assertions, and `slug([Waterline])` in `test/units.typ`). Those use the word as a note title, not as a site name.

## Touches

Touches: core/0.2.1/demo/pure/ligaments.typ

## Done when

`rg -n -i 'waterline build' core/0.2.1` prints nothing, and `cd core/0.2.1 && just test` prints "units OK".