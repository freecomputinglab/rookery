---
id: rookery-drop-the-example-dir-from-bump-s-pin-151a704a
short-id: '15'
title: Drop the example dir from bump's pin scan
created-at: 2026-12-27T16:37:43+01:00
priority: 1
labels:
- austringer
- refactor-flat-packages
deps: []
closed: true
closed-at: 2026-12-27T16:38:07+01:00
---
`scripts/versions.py`'s `bump` scans `for d in ("packages", "site", "examples", "example", "docs"):` (`rg -n "\"example\"," scripts/versions.py`) for `@rookery/PKG:` pins to rewrite. The root `example/` project no longer exists; its successors live under `examples/`. Remove `"example"` from that tuple, and from any other list of consumer dirs in `scripts/versions.py` that still names it (`rg -n "\"example\"" scripts/versions.py`).

Touches: scripts/versions.py

**Done when.** `rg -n "\"example\"" scripts/versions.py` prints nothing; `just check-versions` passes; `just bump search --dry-run` still lists `examples/` files that pin search.