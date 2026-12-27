---
id: rookery-move-core-demos-into-test-33a62b26
short-id: 33a
title: Move core demos into test
created-at: 2026-12-27T10:40:21+01:00
priority: 2
labels:
- refactor-examples
deps:
- blocked-by:rookery-run-ci-on-rheo-0-7-1-e69163b0
closed: true
closed-at: 2026-12-27T10:54:58+01:00
---
Moves `@rookery/core` 0.2.2's demo projects from `demo/` into `test/`, because every one of them is a regression test with a check script, not an example. The repo is consolidating real examples into a new top-level `examples/` folder (built by other birds); package-level checks stay with the package version they test. Also wires `no-standalone` into CI, which nothing runs today.

All paths below are relative to the repo root. Work ONLY in `packages/core/0.2.2/` (the newest core) plus the two CI workflow files. Older core versions (0.1.0, 0.2.0, 0.2.1) are frozen history: leave their `demo/` dirs alone.

## Background facts (checked at filing)

- `packages/core/0.2.2/demo/` holds five projects: `pure`, `rheo`, `sidenotes`, `notes`, `no-standalone`. `packages/core/0.2.2/test/` holds `.typ` fixtures, `panics.sh`, and one subdir `api-names/`. None of the five names collides with anything in `test/`.
- Moving `demo/<x>` to `test/<x>` keeps the SAME directory depth, so every relative path inside the projects still works unchanged: the rheo projects' `rheo.toml` say `path = "../../../.."` (which resolves to `packages/`), and `demo/pure` compiles with `--root ../..`. Do not edit those.
- Release archives ship only `src/` (and `dist/`), so this move changes nothing a consumer receives.

## Steps

1. Move the five directories (use `mv`, preserving everything including hidden files such as `.gitignore`):
   ```
   cd packages/core/0.2.2
   for d in pure rheo sidenotes notes no-standalone; do mv demo/$d test/$d; done
   rmdir demo
   ```
   If `rmdir` fails because `demo/` still has something in it, stop and report what is left.
2. Update core's own `Justfile` (`packages/core/0.2.2/Justfile`). Find the two compile lines with `rg -n 'demo/pure/' packages/core/0.2.2/Justfile` — they are in the `test:` recipe, compiling `demo/pure/ligaments.typ` and `demo/pure/outline-merge.typ`; change both to `test/pure/...`. The long comment above the `test:` recipe mentions `demo/pure` several times ("`demo/pure/ligaments.typ` (LIGAMENTS) sits under `demo/pure`, not `test/`, because ..."). Rewrite that paragraph so it is true: the file now sits in `test/pure` because it needs a project with `query`/`context` convergence rather than a standalone fixture. Keep the comment short and present-tense (CLAUDE.md "Comment style": describe the present, never what moved).
3. Update every remaining mention of the old paths inside the newest core. Find them with:
   ```
   rg -n 'demo/(pure|rheo|sidenotes|notes|no-standalone)' packages/core/0.2.2
   ```
   (at filing: `.marrow.typ`, `src/state.typ`, `test/units.typ`, and files inside the moved projects themselves — e.g. their Justfile `@echo "demo/pure: ..."` lines and check.sh `echo "demo/rheo OK"` lines). Replace `demo/<x>` with `test/<x>` in each. Where a comment says "this demo" or "the demo", it may stay — only path strings must change. Do not reword anything else.
4. Update both CI workflows, `.tangled/workflows/check.yml` and `.tangled/workflows/check-nixery.yml`. Find the steps with:
   ```
   rg -n 'CORE_DIR/demo' .tangled/workflows
   ```
   At filing that is five lines per file (`cd "$CORE_DIR/demo/pure" && just build`, `.../demo/rheo" && just check`, `.../demo/sidenotes" && just clean build && ./check.sh`, `.../demo/notes" && just check`, `.../demo/rheo" && just check-typst`). Change `demo/` to `test/` in each. Also update path mentions in the comments directly above those steps (`rg -n 'demo/(pure|rheo|sidenotes|notes)' .tangled/workflows`); step names like "core pure demo compiles and checks" may keep the word "demo".
5. Add a CI step for `no-standalone` in BOTH workflow files, directly after the step named `core notes demo compiles and asserts` (find with `rg -n 'core notes demo compiles' .tangled/workflows`). Copy that step's shape exactly (same environment/PATH lines it uses), name it `core no-standalone demo compiles and asserts`, and make its command `cd "$CORE_DIR/test/no-standalone" && just check`. Before adding it, run `cd packages/core/0.2.2/test/no-standalone && just check` locally; if it fails, stop and report rather than wiring a failing step into CI.

## Non-goals

- Do not touch older core versions, other packages, the root `example/` or `example-rfd/`.
- Do not change any check script's assertions, any `rheo.toml` `path`, or any `--root`.
- Do not merge the projects together or rename them.

## VERIFY

1. `test -d packages/core/0.2.2/demo` fails (the dir is gone) and `ls packages/core/0.2.2/test` lists `pure rheo sidenotes notes no-standalone` among its entries.
2. `rg -n 'demo/(pure|rheo|sidenotes|notes|no-standalone)' packages/core/0.2.2 .tangled/workflows` prints nothing.
3. `cd packages/core/0.2.2 && just test` passes.
4. Each moved project still passes: `cd packages/core/0.2.2/test/pure && just build`, then `cd ../rheo && just check && just check-typst`, `cd ../notes && just check`, `cd ../no-standalone && just check`, `cd ../sidenotes && just clean build && ./check.sh`.
5. `rg -c 'CORE_DIR/test/no-standalone' .tangled/workflows` shows one hit per workflow file, and `just check-versions` passes from the repo root.

Touches: packages/core/0.2.2/demo, packages/core/0.2.2/test, packages/core/0.2.2/Justfile, packages/core/0.2.2/.marrow.typ, packages/core/0.2.2/src/state.typ, .tangled/workflows/check.yml, .tangled/workflows/check-nixery.yml