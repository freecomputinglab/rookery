---
id: rookery-rheo-demo-covers-input-driven-exclusion-844deead
short-id: '844'
title: Rheo demo covers input-driven exclusion
created-at: 2026-12-26T20:05:39+01:00
priority: 0
labels:
- austringer
- silos
- human
deps: []
closed: true
closed-at: 2026-12-26T23:10:48+01:00
---
## Goal

`rheo compile` accepts `--input KEY=VALUE` (rheo 0.7.0), so the `sys.inputs` half of core's exclusion (`rookery-exclude`, `rookery-include`, `rookery-silo`, `rookery-boundary`) can now be checked on a real rheo build: minted pages, search rows, backlinks. Today only `demo/pure` (plain `typst compile`) covers it. `packages/core/0.2.2/demo/rheo/check.sh` item 11 records this as deliberately not covered.

This is a design call for the operator: whether the rheo demo should carry a second compile with `--input`, and at what cost to `just check` runtime. It is not filed for an agent.

## Background

- `rg -n '^# 11\.' packages/core/0.2.2/demo/rheo/check.sh` finds the item that names the gap.
- `demo/pure/Justfile` compiles `excluded.typ` twice, one `--input` apart. That is the pattern to mirror with `rheo compile . --html --input rookery-exclude=<tag> --build-dir <dir>`.

Touches: packages/core/0.2.2/demo/rheo/Justfile, packages/core/0.2.2/demo/rheo/check.sh

## Decision

Add the compile. `demo/rheo` gains a second `rheo compile` with `--input rookery-exclude=<tag>`, and `check.sh` asserts on its output. Item 11's "not covered here" note goes away. The slower `just check` is accepted.