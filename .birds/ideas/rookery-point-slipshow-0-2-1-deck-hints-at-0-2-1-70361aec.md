---
id: rookery-point-slipshow-0-2-1-deck-hints-at-0-2-1-70361aec
short-id: '703'
title: Point slipshow 0.2.1 deck hints at 0.2.1
created-at: 2026-12-18T11:23:33+01:00
priority: 0
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-18T11:32:52+01:00
---
## Problem

`slipshow/0.2.1/test/browser/deck.mjs` was copied from `0.2.0` and still names the old dir in two build hints, so a missing build in 0.2.1 tells the reader to build 0.2.0:

- `requireBuild(`${ROOT}deck.html`, "cd slipshow/0.2.0 && just check");` (`rg -n -F 'cd slipshow/0.2.0 && just check' slipshow/0.2.1/test`, one hit)
- ``"`cd slipshow/0.2.0 && just examples` to build the example that wires it",`` (`rg -n -F 'cd slipshow/0.2.0 && just examples' slipshow/0.2.1/test`, one hit)

`slipshow/0.2.1` is unreleased, so it may be edited.

## Steps

1. In `slipshow/0.2.1/test/browser/deck.mjs`, change `slipshow/0.2.0` to `slipshow/0.2.1` in exactly those two strings.
2. Change nothing else, and do not touch `slipshow/0.2.0`.

## VERIFY

```bash
rg -n -F '/0.2.0' slipshow/0.2.1/test     # no hits
node --check slipshow/0.2.1/test/browser/deck.mjs
```

Touches: slipshow/0.2.1/test/browser/deck.mjs