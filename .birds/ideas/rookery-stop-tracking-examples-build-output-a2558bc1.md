---
id: rookery-stop-tracking-examples-build-output-a2558bc1
short-id: a25
title: Stop tracking examples' build output
created-at: 2026-12-27T16:17:44+01:00
priority: 3
labels:
- austringer
- refactor-examples
deps: []
closed: true
closed-at: 2026-12-27T16:18:26+01:00
---
rheo's output for `examples/project` is committed: `jj file list | rg -c "^examples/[^/]+/build/"` prints 64, all under `examples/project/build/`, because that example landed with a local `just build` already run inside its flight. Neither `examples/project` nor `examples/research` ships a `.gitignore`, unlike `examples/rfd/.gitignore`, which ignores `build/`, `build-public/` and `build-error/`. jj snapshots untracked files, so any local build of either example (or of `examples/teaching`, which is being added) dirties the nest, and a flight that builds one lands generated HTML.

## Solution

Ignore build output for every project under `examples/` with one root rule, and drop the committed copy.

Touches: .gitignore, examples/project/build/

## Method

- Add to the root `.gitignore`, with a one-line comment in the file's existing style: `examples/*/build/`. Leave `examples/rfd/.gitignore` alone (it also ignores rfd-specific dirs).
- Delete `examples/project/build/` from the working copy (`rm -rf`). With the ignore rule in place it is not re-added on the next snapshot. If `examples/research/build/` exists in the flight, delete it too.
- Do not touch `examples/teaching/` (it is in another flight); the root rule covers it.

**Done when.** `jj file list | rg "^examples/[^/]+/build/"` prints nothing; after `cd examples/research && just build`, `jj status` shows no `build/` paths.