---
id: rookery-create-examples-with-the-rfd-example-6ca4ff98
short-id: 6ca
title: Create examples/ with the RFD example
created-at: 2026-12-27T10:40:22+01:00
priority: 2
labels:
- refactor-examples
deps: []
closed: true
closed-at: 2026-12-27T10:53:10+01:00
---
Creates the top-level `examples/` folder and moves `example-rfd/` into it as `examples/rfd/`, fixes its `just watch` (which fails today), and teaches `scripts/versions.py` to check every project under `examples/` as a consumer. The repo is consolidating its example projects into `examples/`, one per productive combination of packages; RFD (a corpus of Oxide RFDs with public/private silos, using `@rookery/core`) is the first. Other birds add `examples/research`, `examples/project` and `examples/teaching`, and retire the root `example/`.

All paths are relative to the repo root.

## Background facts (checked at filing)

- `example-rfd/rheo.toml` line `path = "../packages"` (in its `[packages.rookery]` table) is relative to the project dir. One level deeper it must be `../../packages`.
- Everything else inside `example-rfd/` is project-relative (`check.sh`, `check-silos.sh`, `scripts/import.py` uses `__file__`, `.gitignore`), so it moves without edits.
- `just watch` fails because `content/all.typ` does `#include "_lib/rfds/oxide.typ"`, a file produced by `just import` (network fetch, gitignored). The `build`, `build-public` and `check-error` recipes guard with `[ -f content/_lib/rfds/oxide.typ ] || just import`; `watch` does not.
- `example-rfd` is in no CI job; leave it that way (its checks need the network import).
- `scripts/versions.py` has `CONSUMERS = ("example", "site")` (find with `rg -n '^CONSUMERS' scripts`), iterated by `consumer_failures` and `consumer_notices`, each doing `text_files(ROOT / tree)`. The root `example/` still exists until a later bird deletes it.

## Steps

1. `mkdir examples && mv example-rfd examples/rfd` (moves hidden files too; confirm `examples/rfd/.gitignore` exists afterwards).
2. In `examples/rfd/rheo.toml`, change `path = "../packages"` to `path = "../../packages"`.
3. In `examples/rfd/Justfile`, make `watch` guard like `build` does: insert `[ -f content/_lib/rfds/oxide.typ ] || just import` as the first line of the `watch:` recipe, before `rheo watch . --open --html`. Change the `default` recipe's echo prefix `example-rfd:` to `examples/rfd:`.
4. In `examples/rfd/check.sh`, change the echo prefix `example-rfd:` to `examples/rfd:` (find with `rg -n 'example-rfd' examples/rfd`). In `examples/rfd/readme.md`, change the title `# example-rfd` to `# examples/rfd`. Any other `example-rfd` mention found by that `rg` gets the same rename.
5. In `scripts/versions.py`, replace the `CONSUMERS` tuple with a function that returns the consumer trees as repo-relative strings: `"site"`, `"example"` if `(ROOT / "example").is_dir()`, and each directory directly under `ROOT / "examples"` (sorted, as `f"examples/{d.name}"`). Change both loops `for tree in CONSUMERS:` to `for tree in consumers():` (find with `rg -n 'CONSUMERS' scripts/versions.py`). Update the module docstring line that says `example/ and site/` and the docstring of `consumer_failures`/`consumer_pins` if they name `example/`, to say `site/` and each project under `examples/`.
6. In `CLAUDE.md`, the "Versioning" bullet starting `**\`just check-versions\` enforces it.**` says `` `example/` and `site/` are checked too``; change it to `` `site/` and every project under `examples/` are checked too``. Find with `rg -n 'are checked too' CLAUDE.md`.

## Non-goals

- Do not touch the root `example/` (another bird replaces it), package `demo/` dirs, or CI workflows.
- Do not add `examples/rfd` to CI and do not run `just import` as part of VERIFY (network).
- Do not bump the `version = "0.7.0"` line in `rheo.toml`.

## VERIFY

1. `test -d example-rfd` fails; `test -f examples/rfd/rheo.toml && test -f examples/rfd/.gitignore` succeeds.
2. `rg -n 'path = ' examples/rfd/rheo.toml` shows `path = "../../packages"`.
3. `rg -n 'just import' examples/rfd/Justfile` shows the guard inside `watch:` as well as `build`, `build-public`, `check-error`.
4. `just check-versions` passes from the repo root; and `python3 -c 'import sys; sys.path.insert(0,"scripts"); import versions; print(versions.consumers())'` prints a list containing `site` and `examples/rfd` (and `example` while that dir exists).
5. If `examples/rfd/content/_lib/rfds/oxide.typ` happens to exist locally, `cd examples/rfd && just build` passes; otherwise say in the report that the RFD build was not run because it needs the network import.

Touches: example-rfd, examples/rfd, scripts/versions.py, CLAUDE.md