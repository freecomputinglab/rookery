---
id: rookery-fix-stale-0-2-0-path-in-dag-check-54c0ef72
short-id: 54c
title: Fix stale 0.2.0 path in dag check comment
created-at: 2026-12-18T11:33:17+01:00
priority: 0
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-23T18:43:12+01:00
---
The comments in `slipshow/0.2.2/examples/dag/check.sh`, the newest slipshow dir, still name files in older version dirs. Point each one at the newest dir that holds the same file. Older version dirs (`slipshow/0.2.1`, `slipshow/0.2.0`) are released history, so leave them alone.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

Sites (`rg -n '0\.2\.0' slipshow/0.2.2/examples/dag/check.sh`, four hits, all in comments):
- line ~6: `search/0.2.0/demo/rheo/check.sh` becomes `search/0.2.2/demo/rheo/check.sh`
- line ~177: `todos/0.2.0/…` becomes `todos/0.2.2/…`
- line ~200: `todos/0.2.0/src/…` becomes `todos/0.2.2/src/…`
- line ~225: `slipshow/0.2.0/src/slipshow.typ` becomes `slipshow/0.2.2/src/slipshow.typ`

Before each change, confirm the target file exists in the newer dir (`ls`). If a target file does not exist there, leave that reference as it is and report it. Change only comments.

## VERIFY

```bash
rg -n '0\.2\.0' slipshow/0.2.2/examples/dag/check.sh   # no hits, or only the references reported as kept
bash -n slipshow/0.2.2/examples/dag/check.sh         # still parses
```

Touches: slipshow/0.2.2/examples/dag/check.sh