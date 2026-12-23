---
id: rookery-repin-stale-doc-and-example-imports-e1a3c841
short-id: e1
title: Repin stale doc and example imports
created-at: 2026-12-23T17:42:21+01:00
priority: 2
labels:
- fix-stale-doc-pins
- austringer
deps: []
closed: true
closed-at: 2026-12-23T17:43:15+01:00
---
## Goal

Readme and example imports in the newest package dirs name the newest in-tree version of each rookery package. `just bump` repins only `src/` pins covered by `[tool.rookery.requires]`, so docs and examples drift, and `just check-versions` warns about them.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Read `CLAUDE.md` "Versioning" first.

## Steps

1. From the repo root run `just check-versions 2>&1 | grep -i 'not the newest'` and note every file and stale spec it names. As of filing it names at least:
   - `slipshow/0.2.2/readme.md` — `@rookery/search:0.2.1` (`rg -nF '@rookery/search:0.2.1' slipshow/0.2.2/readme.md`)
   - `slipshow/0.2.2/examples/search-order/content/lib.typ` — `@rookery/search:0.2.1`
   - `slipshow/0.2.2/examples/dag/content/lib.typ` — `@rookery/todos:0.2.1`
   - `timeline/0.2.1/readme.md` — `@rookery/search:0.2.0`
2. In each, replace the stale version with the newest in-tree version of that package (`ls -d search/*/ todos/*/ | sort -V | tail`). Change only the version in the import line.
3. Edit only the NEWEST dir of each package. Older version dirs (`*/0.2.0`, `*/0.2.1` where a newer one exists) are released history; leave them alone even if `check-versions` names them.

## Touches

Touches: slipshow/0.2.2/readme.md, slipshow/0.2.2/examples/search-order/content/lib.typ, slipshow/0.2.2/examples/dag/content/lib.typ, timeline/0.2.1/readme.md

## Done when

`just check-versions` exits 0 and prints no "not the newest" warning for a file in a newest package dir.