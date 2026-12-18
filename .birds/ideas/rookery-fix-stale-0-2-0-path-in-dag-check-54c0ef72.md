---
id: rookery-fix-stale-0-2-0-path-in-dag-check-54c0ef72
short-id: 54c
title: Fix stale 0.2.0 path in dag check comment
created-at: 2026-12-18T11:33:17+01:00
priority: 0
labels:
- austringer
deps: []
closed: false
---
The comment at `slipshow/0.2.1/examples/dag/check.sh` (`rg -n -F "slipshow/0.2.0/src/slipshow.typ" slipshow/0.2.1`, one hit) names `slipshow/0.2.0/src/slipshow.typ`. That comment is in the 0.2.1 dir, so it should name `slipshow/0.2.1/src/slipshow.typ`. Change that one path and nothing else.

## VERIFY

```bash
rg -n -F "slipshow/0.2.0" slipshow/0.2.1   # no hits
```

Touches: slipshow/0.2.1/examples/dag/check.sh