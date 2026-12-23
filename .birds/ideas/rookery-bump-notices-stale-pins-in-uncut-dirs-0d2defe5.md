---
id: rookery-bump-notices-stale-pins-in-uncut-dirs-0d2defe5
short-id: 0d2
title: Bump notices stale pins in uncut dirs
created-at: 2026-12-23T17:45:03+01:00
priority: 0
labels:
- fix-stale-doc-pins
- austringer
deps: []
closed: true
closed-at: 2026-12-23T18:42:23+01:00
---
## Goal

After `just bump`, the operator is told about every newest package dir the cascade did NOT cut whose docs or examples now pin a stale version. Today such pins pass silently until `just check-versions` warns, and a stale example pin can break a rheo build ("asset path collision" when one example pulls two versions of a package). Also, `check()` prints the same warning more than once when one file pins a stale version on several lines.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Logic in `scripts/versions.py`. Read `CLAUDE.md` "Versioning".

Facts:
- `bump_plan` (`rg -n '^def bump_plan' scripts/versions.py`) cuts only dependents whose `[tool.rookery.requires]` admits the new version; `bump` already prints a notice naming dependents it leaves alone. Use the same notice style.
- `doc_files` / `doc_repins` repin non-`src/` pins inside dirs the cascade cuts.
- `check()` (`rg -n '^def check' scripts/versions.py`) builds the "not the newest" warning list by appending per match.

## Steps

1. At the end of `bump` (and in `--dry-run`), for every package's newest dir that this run did not cut, scan its non-`src/` text files (reuse `doc_files`) for `@rookery/<name>:<v>` where `<v>` is older than the newest in-tree `<name>` after the bump. Print one notice per file: `notice: <path> pins @rookery/<name>:<v>; newest is <new>`. Do not edit those files.
2. In `check()`, dedupe the warning list (keep first-seen order).

## Touches

Touches: scripts/versions.py

## Done when

In a scratch copy (`cp -r` the repo to `/tmp/rv2`; never bump in the repo), `just bump timeline 0.2.1 0.2.2 --dry-run` prints a notice for any search/slipshow newest-dir doc that would pin a stale timeline/todos, and `just check-versions` in the scratch copy prints no duplicate line (`... | sort | uniq -d` empty). Delete `/tmp/rv2` afterwards.