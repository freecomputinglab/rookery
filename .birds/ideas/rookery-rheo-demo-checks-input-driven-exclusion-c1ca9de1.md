---
id: rookery-rheo-demo-checks-input-driven-exclusion-c1ca9de1
short-id: c1ca
title: Rheo demo checks input-driven exclusion
created-at: 2026-12-26T23:14:15+01:00
priority: 1
labels:
- silos
deps: []
closed: true
closed-at: 2026-12-26T23:23:11+01:00
---
## Goal

`packages/core/0.2.2/demo/rheo` checks only declared exclusion (`exclude-tags`). Add a second `rheo compile` that passes `--input rookery-include=private --input rookery-exclude=secret`, and assert on its output. That checks the `sys.inputs` half of exclusion on a real rheo build, which until now only `demo/pure` (plain `typst compile`) covered.

## Background (checked)

- `demo/rheo/Justfile`: the `build` recipe runs `rheo compile .` (`rg -n 'rheo compile \.' packages/core/0.2.2/demo/rheo/Justfile`, one hit) into `build/`. `check: clean build` then runs `./check.sh`. `clean` removes only `build`. `rheo compile --help` lists `--input <KEY=VALUE>` and `--build-dir <build-dir>`.
- `demo/rheo/check.sh` sets `H=build/html` (`rg -n '^H=build/html' packages/core/0.2.2/demo/rheo/check.sh`) and reports failures through its `note` helper.
- The existing fixtures need no new content:
  - `content/index.typ` has `#idea("private-note", ..., tags: ("private",))` with body marker `PRIVATEBODY`. `content/lib.typ` declares `private` excluded (`#let EX = ("private",)`). Check item 9 (`rg -n '^# 9\. EXCLUDED TAGS' packages/core/0.2.2/demo/rheo/check.sh`) asserts that the default build has no `ideas/private-note.html` and no `PRIVATEBODY` anywhere.
  - `content/index.typ` has `#note("secret-note", ..., tags: ("secret",))` with body marker `SECRETBODY`. `secret` is an invisible tag, not an excluded one. Check `rg -n 'SECRETBODY' packages/core/0.2.2/demo/rheo/check.sh` asserts that `ideas/secret-note.html` renders its body in the default build.
- Check item 11 (`rg -n '^# 11\. NOT COVERED HERE' packages/core/0.2.2/demo/rheo/check.sh`) records that this input-driven half is not covered here and that `demo/pure` covers it. Rewrite it to describe the new coverage.
- Exclusion composes as `(declared UNION rookery-exclude) MINUS rookery-include`. See `_resolve-excluded` in `src/base.typ`.

Touches: packages/core/0.2.2/demo/rheo/Justfile, packages/core/0.2.2/demo/rheo/check.sh, packages/core/0.2.2/demo/rheo/.gitignore

## Steps

1. In the `Justfile`, add a recipe `build-inputs` that runs `rheo compile . --input rookery-include=private --input rookery-exclude=secret --build-dir build-inputs`, keeping any other flags the `build` recipe passes. Make `check` depend on it (`check: clean build build-inputs`), and make `clean` also remove `build-inputs`. If `demo/rheo/.gitignore` exists and lists `build`, add `build-inputs` to it. If no `.gitignore` exists, check how `build/` is ignored and do the same.
2. In `check.sh`, replace item 11 with assertions on `build-inputs/html`:
   1. `ideas/private-note.html` exists and contains `PRIVATEBODY`, because the include restores it.
   2. `ideas/secret-note.html` does not exist, and `SECRETBODY` appears nowhere under `build-inputs/html`, because the exclude drops it.
   3. The default build is unaffected: leave item 9 and the SECRETBODY check on `$H` as they are.
   Use the script's `note` helper for failures. Present-tense comment for the item, per the repo's comment style.

## Non-goals

- Do NOT add content files or tags to the demo.
- Do NOT change `demo/pure`.

## Done when

`cd packages/core/0.2.2/demo/rheo && just check` ends `demo/rheo OK`. Each new assertion fails if you temporarily drop the matching `--input` from `build-inputs`. Revert that test edit afterwards.