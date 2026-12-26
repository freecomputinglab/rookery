---
id: rookery-boundary-error-mode-has-tests-for-a535c881
short-id: a5
title: Boundary error mode has tests for window and idea-body
created-at: 2026-12-26T20:03:25+01:00
priority: 1
labels:
- austringer
- silos
deps: []
closed: true
closed-at: 2026-12-26T20:04:05+01:00
---
## Goal

`--input rookery-boundary=error` makes `#hyperlink`, `#window`, `#idea-body` and `#idea-href` panic when they reference an excluded note. Only `#hyperlink` and `#idea-href` have permanent tests. Add the same pair of checks for `#window` and `#idea-body`: the panic under `error`, and a clean compile under the default `strip`.

## Background (checked)

`packages/core/0.2.2` is unreleased. Edit it in place.

- The existing pattern: `rg -n 'panic-boundary' packages/core/0.2.2/test/panics.sh packages/core/0.2.2/Justfile`. `test/panics.sh` runs `expect_panic <fixture> "<message fragment>" --input rookery-exclude=secret --input rookery-boundary=error`. The `test:` recipe in the `Justfile` compiles each fixture under strip mode with `typst compile --features html --root . --format pdf --input rookery-exclude=secret test/<fixture>.typ /dev/null`.
- Read `test/panic-boundary-error.typ` (the `#hyperlink` fixture) and copy its shape. It has a named idea tagged `secret`, and a second idea that references it.
- The panic message is `#<fn> references excluded note '<id>' (rookery-boundary=error)`, from `_cross-boundary` in `src/base.typ` (`rg -n '_cross-boundary' packages/core/0.2.2/src`). Pass `"#window references excluded note"` and `"#idea-body references excluded note"` as the fragments.

Touches: packages/core/0.2.2/test/panic-boundary-window.typ, packages/core/0.2.2/test/panic-boundary-body.typ, packages/core/0.2.2/test/panics.sh, packages/core/0.2.2/Justfile

## Steps

1. Add `test/panic-boundary-window.typ`, whose second idea calls `#window("<secret idea's name>")`, and `test/panic-boundary-body.typ`, whose second idea calls `#idea-body("<secret idea's name>")`. Check the calling convention of each in `src/window.typ` first (`rg -n '^#let (window|idea-body)\(' packages/core/0.2.2/src`).
2. Add two `expect_panic` lines to `test/panics.sh`, next to the other boundary cases.
3. Add two strip-mode compile lines to the `Justfile`'s `test:` recipe, next to the other boundary lines.

## Done when

`cd packages/core/0.2.2 && just test` ends `units OK`, and `sh test/panics.sh` exits 0. Each new `expect_panic` fails if you temporarily drop `--input rookery-boundary=error` from it. Revert that test edit afterwards.