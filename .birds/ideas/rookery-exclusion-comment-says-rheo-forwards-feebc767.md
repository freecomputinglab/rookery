---
id: rookery-exclusion-comment-says-rheo-forwards-feebc767
short-id: feeb
title: Exclusion comment says rheo forwards inputs
created-at: 2026-12-26T20:00:35+01:00
priority: 0
labels:
- austringer
- silos
deps: []
closed: true
closed-at: 2026-12-26T20:04:09+01:00
---
## Goal

A comment in `@rookery/core` says `rheo compile` forwards no `--input`, so `rookery-include`/`rookery-exclude` (and now `rookery-silo`) reach only a plain `typst compile`. That is false: `rheo compile --help` lists `--input <KEY=VALUE>  Set a sys.inputs key for the Typst compile (repeatable...)` (rheo 0.7.0). Correct the comment, plus any readme sentence that repeats the claim.

## Background (checked)

- `rg -n "forwards no" packages/core/0.2.2` finds the comment above `#let _input-tags` in `src/base.typ` (about line 97: `both reach a plain \`typst compile\` only, since \`rheo compile\` forwards no \`--input\``).
- Also search `rg -n -i "rheo compile.*input|input.*rheo compile|typst compile only" packages/core/0.2.2/readme.md packages/core/0.2.2/src` and fix any other hit that makes the same claim.

Touches: packages/core/0.2.2/src/base.typ, packages/core/0.2.2/readme.md

## Steps

1. Rewrite the end of that comment to say that both channels are `sys.inputs` keys, set by `--input` on either `typst compile` or `rheo compile`. Present tense, per the repo's comment style.
2. Fix any readme hit the same way. If the readme's `## Silos` or exclusion section shows only `typst compile` examples, add one `rheo compile . --html --input rookery-silo=public` example.
3. `cd packages/core/0.2.2 && just test` must still end `units OK`.

## Done when

`rg -n "forwards no" packages/core/0.2.2` finds nothing and `just test` passes.