---
id: rookery-bump-repins-doc-and-example-imports-ea2603ed
short-id: ea2
title: Bump repins doc and example imports
created-at: 2026-12-23T17:43:53+01:00
priority: 1
labels:
- fix-stale-doc-pins
- austringer
deps: []
closed: true
closed-at: 2026-12-23T17:44:43+01:00
---
## Goal

`just bump PKG OLD NEW` moves every `@rookery/<dep>:<v>` import in a new patch dir to the newest in-tree version, in readmes and `examples/**` as well as `src/`. Today the cascade repins only `src/` imports covered by `[tool.rookery.requires]`, so a new dir inherits stale doc/example pins. Stale example pins are not cosmetic: rheo fails a build with "asset path collision" (e.g. on `todos.css`) when an example pulls two versions of one package.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Read `CLAUDE.md` "Versioning". Logic lives in `scripts/versions.py`.

Facts:
- `check()` (`rg -n '^def check' scripts/versions.py`) already detects these pins and appends a warning ending "outside [tool.rookery.requires], so a bump will not repin it". Reuse the same file walk (`text_files(d)`) and import regex it uses.
- `cut(pkg, old, new, repins, pkgs)` copies a dir and applies `repins` via `sub_tree(d, subs)`. That is where new dirs get their pins.

## Steps

1. In `cut` (or right after it, in `bump`), after the existing `src/` repins, rewrite every `@rookery/<name>:<v>` in the NEW dir's non-`src/` text files to `newest(pkgs, name)` as it stands once the whole cascade's dirs exist (compute after the plan, so a sibling cut in the same run counts as newest). Skip `<name>` equal to the package itself only if its own readme shows its own version, which should become `new`.
2. `--dry-run` prints these doc repins too, one line per file, marked as docs.
3. Leave `check()`'s warning in place for dirs that are not newest (released history).
4. Add a test if `scripts/` has one (`ls scripts/`); otherwise verify by hand as below.

## Touches

Touches: scripts/versions.py

## Done when

In a scratch copy (`cp -r` the repo to `/tmp/rv`, then `cd /tmp/rv`), `python3 scripts/versions.py bump timeline 0.2.1 0.2.2 --dry-run` (or `just bump timeline 0.2.1 0.2.2 --dry-run`) lists doc repins for dependents' readmes, and a real run there followed by `just check-versions` prints no "not the newest" warning for any newest dir. Delete `/tmp/rv` afterwards. Never run a real bump in the repo itself.