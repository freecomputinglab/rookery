---
id: rookery-silo-boundary-modes-8e3b5b76
short-id: 8e3b
title: Silo boundary modes
created-at: 2026-12-26T17:45:57+01:00
priority: 3
labels:
- silos
deps:
- blocked-by:rookery-named-silos-in-core-de2d4a4d
closed: true
closed-at: 2026-12-26T20:02:47+01:00
---
## Goal

Let a build choose what happens when surviving content references an idea that the build excluded (by `exclude-tags`, `--input rookery-exclude=`, or named silos). Add `--input rookery-boundary=strip|error`:

- `strip` (the default, identical to today): `#hyperlink` keeps its link text and drops the link; `#window` and `#idea-body` render nothing.
- `error`: the build panics at the first such reference, naming the function and the id. This is for builds where any reference across a privacy boundary is a mistake.

## Background (already true in the code)

Three call sites already tell "excluded" apart from "typo" using the `_excluded-ids` state. Each one is the place to branch:

1. `packages/core/0.2.2/src/hyperlink.typ`, inside `#let hyperlink(..args)`: `rg -n 'if id in _excluded-ids.final\(\) \{ return body \}' packages/core/0.2.2/src` (one hit, ~line 209).
2. `packages/core/0.2.2/src/window.typ`, inside `#let window(`: the filter `rg -n 'if id in gone \{ return false \}' packages/core/0.2.2/src` (one hit, ~line 384), just after `let gone = _excluded-ids.final()`.
3. `packages/core/0.2.2/src/window.typ`, inside `#idea-body`: `rg -n 'if id in _excluded-ids.final\(\) \{ return \[\] \}' packages/core/0.2.2/src` (one hit, ~line 654).

A typo must still panic with its existing `unknown note` message in both modes. `sys.inputs` keys are read with helpers in `packages/core/0.2.2/src/base.typ` (see `#let _input-tags`). Core 0.2.2 is unreleased, so edit it in place.

An earlier bird in this batch (named silos) extended `test/panics.sh`'s `expect_panic` so arguments after the second are passed to `typst compile`. Use that. If `expect_panic` still takes only two arguments, extend it yourself the same way (`shift 2`, then `"$@"` on the `typst compile` line) without breaking existing calls.

## Steps

1. In `base.typ`, add `_boundary()`, which returns `sys.inputs.at("rookery-boundary", default: "strip")`. Panic with `@rookery/core: rookery-boundary must be "strip" or "error"` on any other value.
2. At each of the three sites, before the existing degrade, add: if `_boundary() == "error"`, panic `@rookery/core: #<hyperlink|window|idea-body> references excluded note '<id>' (rookery-boundary=error)`. Leave the strip path byte-for-byte as it is.
3. Add fixture `packages/core/0.2.2/test/panic-boundary-error.typ`: a named idea tagged `secret`, and a second idea whose body has `#hyperlink("<first idea's name>")[the secret]`. In `test/panics.sh` add a call passing `--input rookery-exclude=secret --input rookery-boundary=error` and expecting `references excluded note`.
4. Add a strip-mode guard to the `test:` recipe in `packages/core/0.2.2/Justfile`: compile the same fixture with `--input rookery-exclude=secret` only (default strip), which must succeed:
   `typst compile --features html --root . --format pdf --input rookery-exclude=secret test/panic-boundary-error.typ /dev/null`
   Put it beside the other `--input` lines (`rg -n 'rookery-exclude=c' packages/core/0.2.2/Justfile`).
5. In `packages/core/0.2.2/readme.md`, add a `### Boundary` subsection at the end of the `## Silos` section (which the named-silos bird added). If `## Silos` does not exist, add `## Boundary` immediately before `## Syndication` instead. Document both modes, the default, and that `@idea:x` markup references to excluded ideas always fail the build in both modes (an uninterceptable Typst label error).

## Non-goals

- Do NOT change behaviour when `rookery-boundary` is unset.
- Do NOT add a `warn` mode. Typst has no user-level warning, and a rheo warning channel does not exist yet.
- Do NOT try to rescue `@idea:x` markup references.
- Do NOT touch silo classification or `exclude-tags` logic.

## VERIFY

1. `cd packages/core/0.2.2 && just test` ends with `units OK` (this runs `test/panics.sh`, including the new error-mode case).
2. `cd packages/core/0.2.2 && typst compile --features html --root . --format pdf --input rookery-exclude=secret --input rookery-boundary=error test/panic-boundary-error.typ /dev/null` exits non-zero and prints `references excluded note`.

Touches: packages/core/0.2.2/src/base.typ, packages/core/0.2.2/src/hyperlink.typ, packages/core/0.2.2/src/window.typ, packages/core/0.2.2/test/panic-boundary-error.typ, packages/core/0.2.2/test/panics.sh, packages/core/0.2.2/Justfile, packages/core/0.2.2/readme.md

## Also cover: idea-href

`#idea-href` in `packages/core/0.2.2/src/urls.typ` (`rg -n '#let idea-href' packages/core/0.2.2/src`) builds a URL to a note without checking `_excluded-ids`, so an `idea-href` to an excluded or other-silo idea points at a page that was never minted, with no warning. The `## Silos` readme section currently says such a link dangles. Make it follow the boundary mode like `#hyperlink`: under `error` it panics with `references excluded note`, and under `strip` it returns `none`. If that needs `context`, note it in the readme. Update the readme's `## Silos` sentence to match. Touches gains `packages/core/0.2.2/src/urls.typ`.