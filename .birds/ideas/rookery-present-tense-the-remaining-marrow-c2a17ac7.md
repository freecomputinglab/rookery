---
id: rookery-present-tense-the-remaining-marrow-c2a17ac7
short-id: c2a
title: Present-tense the remaining marrow comments
created-at: 2026-12-23T17:43:53+01:00
priority: 1
labels:
- fix-core-comment-style
- austringer
deps: []
closed: true
closed-at: 2026-12-23T18:42:24+01:00
---
## Goal

The last history-narrating comments in `core/0.2.1/.marrow.typ` state the present instead, per `CLAUDE.md` "Comment style".

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Edit `core/0.2.1/.marrow.typ` comments only, never code.

Sites (search by text; line numbers drift):
1. Near line 385, `rg -n 'is gone' core/0.2.1/.marrow.typ`: "either mode is gone". Reword as where the mode is read now.
2. Near line 576, `rg -n 'no longer agrees' core/0.2.1/.marrow.typ`: say what the width does.
3. Near line 836, `rg -n 'regression to watch' core/0.2.1/.marrow.typ`: state what `0` and `1` mean; drop "now" and the clause about what a pinned `0` used to mean.
4. Near line 1054, `rg -n 'keys()' core/0.2.1/.marrow.typ`: two near-duplicate comments both say `e.tags` is a flat array and not to add `.keys()`; keep one.

5. `core/0.2.1/demo/rheo/check.sh`, the step 7 comment block (`rg -n 'feeds:item' core/0.2.1/demo/rheo/check.sh`): it lists the beacon payload as "id, title, page, categories"; add `updated`, and say which notes are dated (only those with a `created`).

## Touches

Touches: core/0.2.1/.marrow.typ, core/0.2.1/demo/rheo/check.sh

## Done when

`rg -n 'is gone|no longer|regression to watch' core/0.2.1/.marrow.typ` prints nothing; `cd core/0.2.1 && just test` passes; `cd core/0.2.1/demo/rheo && just check` passes.