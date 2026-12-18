---
id: rookery-warn-on-stale-pins-outside-requires-5757d4a7
short-id: '57'
title: Warn on stale pins outside requires
created-at: 2026-12-18T11:08:41+01:00
priority: 3
labels:
- fix-stale-pin-warning
- austringer
deps: []
closed: true
closed-at: 2026-12-18T11:19:15+01:00
---
## Problem

`just check-versions` (`scripts/versions.py`, `def check()`) misses one kind of stale pin. A package's newest dir can pin ANOTHER rookery package that its manifest does not require, in an example project, a readme code block or a test. When that other package is bumped, the pin goes stale and nothing reports it:

- `just bump` (`def cut()`) repins only the bumped package and its manifest dependents. It does this across the whole new dir, not just `src/`.
- `check()` scans every text file in each newest dir, but skips any pin whose package is not in that dir's `[tool.rookery.requires]`. Its loop has `if name == pkg or name not in req:` then `continue` (`rg -n -F 'if name == pkg or name not in req' scripts`, one hit, ~line 111).

This happened during the 0.2.1 cut. `slipshow/0.2.1/examples/dag/content/lib.typ` and `examples/search-order/content/lib.typ` still pinned `@rookery/todos:0.2.0` and `@rookery/search:0.2.0` after those packages moved to 0.2.1. Rheo then registered assets for both versions, and `example/`'s build failed with `asset path collision`. One such pin is still in the tree today: `timeline/0.2.0/readme.md` (about line 770) pins `@rookery/search:0.2.0` while search's newest is 0.2.1. That readme sits in a released dir, which is never edited, so it must show up as a warning, not a failure.

## Steps

1. In `def check()`, change the skip so that a pin of a package that is not required is still examined:
   - `name == pkg` → skip, as now.
   - `name not in req` and `name in pkgs` → if `v != newest(pkgs, name)`, append to a separate `warn` list the line `f"{f.relative_to(ROOT)}: @rookery/{name}:{v} is not the newest in-tree {name} ({newest(pkgs, name)}); outside [tool.rookery.requires], so a bump will not repin it"`. Then `continue`.
   - Keep the existing range check for required names unchanged.
2. Initialise `warn = []` next to `fail = []`. At the end of `check()`, print each warning prefixed `warning: `, before the failures. Warnings must not change the exit status.
3. Leave `cut()`/`bump` alone. Repinning non-dependents would mean editing dirs that are not being cut, some of them released.

## Non-goals

- Do not edit any `0.2.0` dir, including `timeline/0.2.0/readme.md`. Its warning is expected.
- Do not change the policy rules or the range semantics.

## VERIFY

```bash
just check-versions; echo "exit=$?"         # exit=0, and output includes a 'warning: timeline/0.2.0/readme.md: @rookery/search:0.2.0 is not the newest' line
```

Then temporarily change one pin in `slipshow/0.2.1/examples/dag/content/lib.typ` from `@rookery/todos:0.2.1` to `@rookery/todos:0.2.0`, run `just check-versions`, check that a warning names that file, and put the pin back. The file must end up byte-identical to how it started.

Touches: scripts/versions.py