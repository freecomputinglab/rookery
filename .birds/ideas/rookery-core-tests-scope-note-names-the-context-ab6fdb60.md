---
id: rookery-core-tests-scope-note-names-the-context-ab6fdb60
short-id: ab6
title: Core tests' scope note names the context-bound helpers
created-at: 2026-12-26T15:52:38+01:00
priority: 1
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-26T16:08:48+01:00
---
## Problem

The header of `packages/core/0.2.2/test/units.typ` says what the file tests: "SCOPE: helpers that are pure functions of their arguments, plus the two that read one document-wide state (`_note-file` via `_pfx`, `_bib-keys` via `_bib`). Anything needing `query`/`context` convergence ... is out of scope here". Find it with `rg -n '^// SCOPE:' packages/core/0.2.2/test/units.typ` (one hit, near line 13).

The `stamp:` cases added for `_idea-entries` in the same file wrap their calls in `#context`, because `_idea-entries` builds keys with `idea-key`, which reads `_prefix.final()`. So the header no longer describes the file: a third helper reads document-wide state.

## Steps

1. In that header, add `_idea-entries` (via `idea-key`, which reads `_prefix`) to the list of helpers that read one document-wide state, and say those cases run inside `#context`. Change "the two that read" to match the new count.
2. Change nothing else. Core 0.2.2 is cut but unreleased, so editing it is allowed.

## Verify

`(cd packages/core/0.2.2 && just test)` passes.

Touches: packages/core/0.2.2/test/units.typ