---
id: rookery-core-demos-stop-saying-rheo-forwards-no-0b014d80
short-id: '0b0'
title: Core demos stop saying rheo forwards no inputs
created-at: 2026-12-26T20:04:26+01:00
priority: 0
labels:
- austringer
- silos
deps: []
closed: true
closed-at: 2026-12-26T20:05:21+01:00
---
## Goal

Three comments in core 0.2.2's demos say `rheo compile` forwards no `--input`, so the `sys.inputs` half of exclusion can only be tested with plain `typst compile`. That is false: `rheo compile --help` lists `--input <KEY=VALUE>` (rheo 0.7.0), and `src/base.typ` now says so. Reword the three comments so they state why each demo is arranged as it is, without the false claim. Comments only; no behaviour changes.

## Background (checked)

`rg -n 'forwards no' packages/core/0.2.2` gives three hits:
- `demo/pure/Justfile` about line 27: "`rheo compile` forwards no `--input` today (see `_resolve-excluded`, src/base.typ), so `demo/rheo` cannot vary the env half at all and this is where that half is covered."
- `demo/pure/excluded.typ` about line 18: "this demo is the only test in the repo that can make it: `rheo compile` forwards no `--input` today ..."
- `demo/rheo/check.sh` about line 318, inside a numbered list of deliberately uncovered things: "`rheo compile` forwards no `--input` at all today — `build_inputs` in rheo core inserts only `rheo-context` — so there is no way to vary it from here." The lines after it say it "becomes reachable from a rheo build once `rheo ...`".

`packages/core/0.2.1` is released and frozen. Leave its copies alone.

Touches: packages/core/0.2.2/demo/pure/Justfile, packages/core/0.2.2/demo/pure/excluded.typ, packages/core/0.2.2/demo/rheo/check.sh

## Steps

1. In each place, replace the false clause with a present-tense statement: `demo/pure` covers the `sys.inputs` half of exclusion (it compiles `excluded.typ` twice, one `--input` apart), and `demo/rheo` does not repeat it. In `check.sh`, drop the `build_inputs` remark and the "becomes reachable once" sentence. Follow the repo's comment style: no history and no "today".
2. Run `just check` in `packages/core/0.2.2/demo/rheo` and the `demo/pure` recipe (read `demo/pure/Justfile` for its name). Both must pass unchanged.

## Done when

`rg -n 'forwards no' packages/core/0.2.2` finds nothing, and both demos pass.