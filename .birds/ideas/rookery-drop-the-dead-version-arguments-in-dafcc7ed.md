---
id: rookery-drop-the-dead-version-arguments-in-dafcc7ed
short-id: daf
title: Drop the dead version arguments in versions.py
created-at: 2026-12-27T16:35:00+01:00
priority: 1
labels:
- austringer
- refactor-flat-packages
deps: []
closed: true
closed-at: 2026-12-27T16:35:44+01:00
---
Since `packages/` went flat, `requires(pkg, ver)` and `src_imports(pkg, ver)` in `scripts/versions.py` (`rg -n "def (requires|src_imports)" scripts/versions.py`) ignore `ver`: each package has one directory, `PKGS / pkg`. And `check()` still words its failures as `f"{pkg}/{ver}: ..."` (`rg -n "{pkg}/{ver}" scripts/versions.py`), which reads as a directory path that no longer exists.

## Solution

Drop the unused parameter and word messages as `pkg@ver`.

Touches: scripts/versions.py

## Method

1. Remove `ver` from `requires` and `src_imports` and from every call site (`rg -n "requires\(|src_imports\(" scripts`). Confirm each body really does not use it first. Keep `newest` and `packages` (imported by `scripts/validate_schemas.py`) unchanged.
2. In `check()`, change each `f"{pkg}/{ver}: ..."` message prefix to `f"{pkg}@{ver}: ..."`. Leave `@rookery/{dep}:{v}` spec text as is.
3. No behaviour change otherwise.

**Done when.** `just check-versions` passes; `rg -n "{pkg}/{ver}" scripts/versions.py` prints nothing; `just bump search --dry-run` still lists its files; `just validate-schemas` passes.