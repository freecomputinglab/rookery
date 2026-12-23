---
id: rookery-drop-version-history-from-marrow-32d75b56
short-id: '32'
title: Drop version history from marrow comments
created-at: 2026-12-23T17:42:22+01:00
priority: 2
labels:
- fix-core-comment-style
- austringer
deps: []
closed: true
closed-at: 2026-12-23T17:42:57+01:00
---
## Goal

Comments in `core/0.2.1/.marrow.typ` describe the code as it stands, per `CLAUDE.md` "Comment style". Several cite versions that no longer exist on the 0.2.x line ("as of 0.6.0", "until 0.6.0", "before 0.6.0", "as of 0.5.0"), narrating history instead of the present.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Edit `core/0.2.1/.marrow.typ` only. Read `CLAUDE.md` "Comment style" first; it is the rule this bird applies.

## Steps

1. `rg -n '0\.[0-9]+\.[0-9]+' core/0.2.1/.marrow.typ` and also `rg -n -i 'used to|no longer|now |is gone|previously' core/0.2.1/.marrow.typ`. As of filing there are hits near lines 473, 476, 524, 894 and 1054.
2. Rewrite each such comment to state the present fact and its reason, dropping the version and the history. Example: "the store is a DICTIONARY as of 0.5.0 and a feed category…" becomes "the store is a DICTIONARY, and a feed category…". Keep every constraint or contract the comment carries; delete a sentence only when it is pure history.
3. Do not change code, only comments. Do not touch `core/0.2.0` (frozen) or `src/`.

## Touches

Touches: core/0.2.1/.marrow.typ

## Done when

`rg -n 'as of 0\.|until 0\.|before 0\.' core/0.2.1/.marrow.typ` prints nothing; `cd core/0.2.1 && just test` passes and `cd core/0.2.1/demo/rheo && just check` passes.