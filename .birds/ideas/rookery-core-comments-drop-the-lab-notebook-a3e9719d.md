---
id: rookery-core-comments-drop-the-lab-notebook-a3e9719d
short-id: a3e
title: Core comments drop the lab notebook
created-at: 2026-12-24T10:47:07+01:00
priority: 0
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-24T14:38:47+01:00
---
## Goal

Every comment in `core/0.2.1` follows CLAUDE.md "Comment style": present tense, keep the measurement, drop the lab notebook (no "MEASURED", dates, machines, tracker ids, or "before/used to" framing).

Paths are relative to the project root. Read CLAUDE.md "Comment style" first.

## Facts

- `rg -c 'MEASURED|v6y' core/0.2.1` lists hits in `src/idea.typ` (3), `demo/pure/{folded-height,ligaments,card-gap,root}.typ`, `demo/rheo/{check.sh,Justfile,native.typ}`, `demo/rheo/content/{tags,index}.typ`.
- `core/0.2.1/test/units.typ` still has history framing without the MEASURED keyword: `rg -n 'pre-list behaviour|covered here before|Rebuilding from|already complete|which hid' core/0.2.1/test/units.typ`.

## Steps

1. Rewrite each hit as a present-tense statement of the constraint or behaviour. Keep any number or concrete example that justifies the code. Drop "MEASURED", dates, ids and "before/previously" framing.
2. Comments only; no code line changes.

## Touches

Touches: core/0.2.1/src/idea.typ, core/0.2.1/demo/, core/0.2.1/test/units.typ

## Verify

1. `cd core/0.2.1 && just test` prints "units OK".
2. `rg -n 'MEASURED|v6y' core/0.2.1` prints nothing.