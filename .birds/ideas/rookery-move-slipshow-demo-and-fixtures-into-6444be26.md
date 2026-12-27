---
id: rookery-move-slipshow-demo-and-fixtures-into-6444be26
short-id: '64'
title: Move slipshow demo and fixtures into test
created-at: 2026-12-27T10:40:22+01:00
priority: 2
labels:
- refactor-examples
deps:
- blocked-by:rookery-move-search-todos-pinboard-demos-into-40e0c138
closed: true
closed-at: 2026-12-27T10:57:25+01:00
---
Moves `@rookery/slipshow` 0.2.3's `demo/rheo` and its five checked showcase projects under `examples/` into the package's `test/`, and drops the two `examples/` projects that assert nothing (`minimal`, `_template`). Every moved project has a `check.sh` that asserts on build output (deck order, DAG walk order, backgrounds, PDF branch), which makes them regression tests, not examples. The repo is consolidating real examples into a new top-level `examples/` folder (built by other birds); a starter presentation will live there, so slipshow no longer needs its own `examples/`.

All paths below are relative to the repo root. Work in `packages/slipshow/0.2.3/` plus the named lines in `packages/todos/0.2.3/` and the two CI workflow files. Older slipshow versions (0.2.0–0.2.2) are frozen history: leave their `demo/` and `examples/` alone.

## Background facts (checked at filing)

- `packages/slipshow/0.2.3/examples/` holds `backgrounds`, `dag`, `mixed`, `ordering`, `search-order` (each with an executable `check.sh`), `minimal` (no check), `_template` (never compiled), and `readme.md`.
- `test/` holds `browser/`, `*.test.mjs`, `panic-*.typ`, `panics.sh`, `units.typ` — no entry named `rheo` or any of the five example names.
- Moving `demo/rheo` → `test/rheo` and `examples/<x>` → `test/<x>` keeps the SAME depth, so each project's `rheo.toml` `path = "../../../.."` (resolving to `packages/`) stays correct. Do not edit it.
- `node --test test/*.test.mjs` matches top-level files only, so the new subdirs are not picked up by it.

## Steps

1. From `packages/slipshow/0.2.3`:
   ```
   mv demo/rheo test/rheo && rmdir demo
   for d in backgrounds dag mixed ordering search-order; do mv examples/$d test/$d; done
   rm -r examples/minimal examples/_template examples/readme.md
   rmdir examples
   ```
   If either `rmdir` fails, stop and report what is left.
2. Justfile (`packages/slipshow/0.2.3/Justfile`):
   - In the `check:` recipe, change `rheo compile demo/rheo` and `./demo/rheo/check.sh` to `test/rheo` (find with `rg -n 'demo/rheo' packages/slipshow/0.2.3/Justfile`).
   - Rename the `examples:` recipe to `decks:` (find with `rg -n '^examples:' packages/slipshow/0.2.3/Justfile`) and replace its loop header `for d in examples/*/; do` plus the `case ... _*) continue;; esac` line with an explicit list: `for d in test/backgrounds test/dag test/mixed test/ordering test/search-order; do`. Keep the `rheo compile` and `check.sh` lines. Rewrite the comment above it to say it compiles and checks each deck fixture under `test/` (one recipe rather than a Justfile per fixture, for the reason the existing comment already gives).
3. Browser suite `packages/slipshow/0.2.3/test/browser/deck.mjs`: change `"../../demo/rheo/build/html/"` to `"../rheo/build/html/"`, `"../../examples/dag/build/html/"` to `"../dag/build/html/"`, and the message `no page under demo/rheo/build/html/ or examples/dag/build/html/` to `test/rheo/... or test/dag/...`; update the comment mentioning `` `examples/dag/` `` likewise. Find all with `rg -n 'demo/rheo|examples/' packages/slipshow/0.2.3/test/browser`.
4. Replace remaining path strings in `packages/slipshow/0.2.3` and `packages/todos/0.2.3`: `rg -n 'demo/rheo|examples/(dag|ordering|search-order|mixed|backgrounds|_template|minimal)|examples/readme' packages/slipshow/0.2.3 packages/todos/0.2.3`. Expected sites: moved projects' own comments and `check.sh` OK/FAILED echo lines (`examples/dag OK` → `test/dag OK`), comments pointing at `examples/_template/...` (reword to describe the setting directly or drop the pointer, since `_template` is gone), slipshow `readme.md` (around lines 617, 654, 975), todos `src/deck.typ` (comment near line 7) and todos `readme.md` (around lines 719 and 752). Point at `test/<x>`. For the slipshow readme section that introduced `examples/` as "complete, runnable rheo projects, one per capability" (find with `rg -n 'holds a set of complete' packages/slipshow/0.2.3/readme.md`), replace it with two sentences: the deck fixtures under `test/` are run by `just decks`, and a starter project combining slipshow with other packages lives in the repo's top-level `examples/` folder. Leave references to OLDER versions' paths alone.
5. CI: in BOTH `.tangled/workflows/check.yml` and `.tangled/workflows/check-nixery.yml`, change `cd "$SLIPSHOW_DIR" && just examples` to `cd "$SLIPSHOW_DIR" && just decks` and rename that step from `slipshow examples compile` to `slipshow deck fixtures compile and assert` (find with `rg -n 'slipshow examples compile|just examples' .tangled/workflows`). Update the comment above it so it no longer calls them examples. The `slipshow build, unit fixtures and rheo demo` step runs `just check` from the package root and needs no change.

## Non-goals

- Do not change any assertion in any `check.sh` or any `rheo.toml`.
- Do not touch other packages beyond the named todos lines, older versions, or the root `example/` / `example-rfd/`.
- Do not create a top-level `examples/` folder — another bird does that.

## VERIFY

1. `test -d packages/slipshow/0.2.3/demo || test -d packages/slipshow/0.2.3/examples` fails (both gone).
2. `rg -n 'demo/rheo|examples/' packages/slipshow/0.2.3 packages/todos/0.2.3 .tangled/workflows` prints no line naming a slipshow 0.2.3 path (hits naming older versions, `$CORE_DIR`, `$SEARCH_DIR`, the readme's mention of the top-level `examples/` folder, or the root `example` job are fine).
3. `cd packages/slipshow/0.2.3 && just check && just decks` passes.
4. `cd packages/todos/0.2.3 && just test` passes, and `just check-versions` passes from the repo root.

Touches: packages/slipshow/0.2.3/demo, packages/slipshow/0.2.3/examples, packages/slipshow/0.2.3/test, packages/slipshow/0.2.3/Justfile, packages/slipshow/0.2.3/readme.md, packages/todos/0.2.3/src/deck.typ, packages/todos/0.2.3/readme.md, .tangled/workflows/check.yml, .tangled/workflows/check-nixery.yml