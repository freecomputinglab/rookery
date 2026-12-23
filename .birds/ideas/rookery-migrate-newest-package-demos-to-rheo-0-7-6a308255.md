---
id: rookery-migrate-newest-package-demos-to-rheo-0-7-6a308255
short-id: 6a3
title: Migrate newest package demos to rheo 0.7
created-at: 2026-12-23T17:44:49+01:00
priority: 0
labels:
- chore-example-rheo-migrate
- austringer
deps: []
closed: true
closed-at: 2026-12-23T18:42:45+01:00
---
## Goal

Every `rheo.toml` in the NEWEST version dir of each package matches the installed rheo (0.7.x), so demo and example builds print no version-mismatch warning. Many still declare `version = "0.6.x"`.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Read `CLAUDE.md` "Versioning": older version dirs (`core/0.1.0`, `core/0.2.0`, `todos/0.2.0`, `todos/0.2.1`, `bibtex/0.2.0`, `slipshow/0.2.0`, `slipshow/0.2.1`, …) are released history; do not edit them.

## Steps

1. List targets: for each package, its newest dir (`ls -d <pkg>/*/ | sort -V | tail -1`), then `rg -l 'version = "0\.6' --glob rheo.toml <newest-dir>`. At filing that is `core/0.2.1/demo/*/rheo.toml`, `todos/0.2.2/demo/rheo/rheo.toml`, `bibtex/0.2.1/demo/rheo/rheo.toml`, and `slipshow/0.2.2/demo/rheo/rheo.toml` plus `slipshow/0.2.2/examples/*/rheo.toml`.
2. For each project dir: `rheo migrate <dir>` (dry run), then `rheo migrate --apply <dir>`. Report any change beyond the `version` key.
3. Run each package's own check that compiles those demos (`just test` / `just check` in the package dir or demo dir; read its Justfile) and confirm it passes.

## Touches

Touches: core/0.2.1/demo/*/rheo.toml, todos/0.2.2/demo/rheo/rheo.toml, bibtex/0.2.1/demo/rheo/rheo.toml, slipshow/0.2.2/demo/rheo/rheo.toml, slipshow/0.2.2/examples/*/rheo.toml

## Done when

`rg -l 'version = "0\.6' --glob rheo.toml` over the newest dirs prints nothing, and each touched package's checks pass.