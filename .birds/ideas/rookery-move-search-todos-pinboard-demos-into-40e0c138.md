---
id: rookery-move-search-todos-pinboard-demos-into-40e0c138
short-id: 40e
title: Move search, todos, pinboard demos into test
created-at: 2026-12-27T10:40:22+01:00
priority: 2
labels:
- refactor-examples
deps:
- blocked-by:rookery-move-core-demos-into-test-33a62b26
closed: true
closed-at: 2026-12-27T10:56:19+01:00
---
Moves the `demo/rheo` project of `@rookery/search` 0.2.3, `@rookery/todos` 0.2.3 and `@rookery/pinboard` 0.2.3 into each package's `test/rheo`, because each one is a regression test with a `check.sh` asserting on build output, not an example. The repo is consolidating real examples into a new top-level `examples/` folder (built by other birds); package-level checks stay with the package version they test.

All paths below are relative to the repo root. Work ONLY in the three newest version dirs named above plus the two CI workflow files and the root `test/safari-bug.txt` note if it needs it (see step 5). Older versions (`search` 0.2.0–0.2.2, `todos` 0.2.0–0.2.2, `pinboard` 0.2.0–0.2.2) are frozen history: leave their `demo/` dirs alone.

## Background facts (checked at filing)

- Moving `demo/rheo` to `test/rheo` keeps the SAME depth, so each project's `rheo.toml` line `path = "../../../.."` (which resolves to `packages/`) stays correct. Do not edit it.
- None of the three `test/` dirs has an entry named `rheo`. Their `node --test test/*.test.mjs` globs match top-level files only, so a `test/rheo/` subdir is not picked up by them.
- Browser suites under `test/browser/*.mjs` locate the built demo with `new URL("../../demo/rheo/build/html/", import.meta.url)`; from `test/browser/` the new location is `../rheo/build/html/`.

## Steps

For each of `packages/search/0.2.3`, `packages/todos/0.2.3`, `packages/pinboard/0.2.3`:

1. `mv demo/rheo test/rheo && rmdir demo` from inside the package dir. If `rmdir` fails, stop and report what is left in `demo/`.
2. In the package `Justfile`, change the recipe lines that compile and check the demo. Find them with `rg -n 'demo/rheo' packages/<pkg>/0.2.3/Justfile` — for todos and pinboard these are in the `check:` recipe: `rheo compile demo/rheo` (todos prefixes it with `XDG_CACHE_HOME={{cache}}`) and `./demo/rheo/check.sh`. Make them `test/rheo`. search's Justfile has no hit; its demo is driven from CI only.
3. In the browser suites, change the `ROOT` URL from `"../../demo/rheo/build/html/"` to `"../rheo/build/html/"`, and in `requireBuild(...)` hint strings change `cd search/0.2.3/demo/rheo && just check` to `cd search/0.2.3/test/rheo && just check`. Find all with `rg -n 'demo/rheo' packages/<pkg>/0.2.3/test/browser` (search: `bar.mjs`, `modal.mjs`, `rehydrate.mjs`; todos: `graph.mjs`; pinboard: `board.mjs`).
4. Replace every remaining `demo/rheo` path string in the newest dir with `test/rheo` (header comments in the moved project's own files, `check.sh` messages like `echo "demo/rheo OK"`, readmes such as todos `readme.md`'s `rheo compile demo/rheo` and pinboard's readme). Find them with `rg -n 'demo/rheo' packages/<pkg>/0.2.3`. Leave the English word "demo" alone where it is not a path, and leave references that name an OLDER version's path (e.g. `slipshow/0.2.0/demo/rheo/rheo.toml`) alone — those dirs still exist.
5. CI: in BOTH `.tangled/workflows/check.yml` and `.tangled/workflows/check-nixery.yml`, change `cd "$SEARCH_DIR/demo/rheo" && just check` to `cd "$SEARCH_DIR/test/rheo" && just check` (find with `rg -n 'SEARCH_DIR/demo' .tangled/workflows`). The todos and pinboard CI steps run `just check` from the package root and need no change. `test/safari-bug.txt` at the repo root names `packages/search/0.2.0/demo/rheo`, an older version: leave it.

## Non-goals

- Do not touch `core`, `slipshow` or `bibtex` (other birds move or remove those demos), older versions, or the root `example/`.
- Do not change any assertion in any `check.sh`, nor any `rheo.toml`.

## VERIFY

1. `rg -n 'demo/rheo' packages/search/0.2.3 packages/todos/0.2.3 packages/pinboard/0.2.3 .tangled/workflows` prints no line naming one of these three packages' 0.2.3 paths (hits naming `slipshow` or older versions are allowed).
2. `cd packages/search/0.2.3 && just build && cd test/rheo && just check` passes.
3. `cd packages/todos/0.2.3 && just check` and `cd packages/pinboard/0.2.3 && just check` pass.
4. `just check-versions` passes from the repo root.

Touches: packages/search/0.2.3/demo, packages/search/0.2.3/test, packages/search/0.2.3/readme.md, packages/todos/0.2.3/demo, packages/todos/0.2.3/test, packages/todos/0.2.3/Justfile, packages/todos/0.2.3/readme.md, packages/pinboard/0.2.3/demo, packages/pinboard/0.2.3/test, packages/pinboard/0.2.3/Justfile, packages/pinboard/0.2.3/readme.md, .tangled/workflows/check.yml, .tangled/workflows/check-nixery.yml