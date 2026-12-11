---
id: rookery-carry-raw-bodies-in-idea-body-ligaments-3bc5fa05
short-id: '3'
title: Carry raw bodies in idea-body ligaments
priority: 3
labels:
- incremental-compile
deps: []
closed: true
---
Carries each note's RAW body, not its flattened one, in the `idea-body:<id>` ligament, so that a narrowed compile renders other vertebrae's notes exactly as a full build does.

Touches: core/0.1.1/src/state.typ, core/0.1.1/src/transclusion.typ, core/0.1.1/src/data.typ

## Why

rheo can recompile only the edited vertebrae under `rheo watch` (opt-in, `[watch] narrow = true`). It feeds every other vertebra's **ligaments** back in through `sys.inputs.rheo-ligaments`: the keys each vertebra attaches, with their values, and the keys it binds to (rheo checkout, `docs/contract.md`, "Ligaments"). `@rookery/core` attaches per note `idea:<id>`, `ideas`, `idea-body:<id>`, `tag:<t>` and `backlinks:<x>`. It does so in `_idea-ligaments` (`rg --hidden --no-ignore -n '#let _idea-ligaments' core/0.1.1/src/state.typ`, one hit) and calls it from the LIGAMENTS section of `core/0.1.1/.marrow.typ`. In a narrowed compile, `_reg-merge` / `_reg-final` (same file) rebuild the notes that were not compiled from those ligaments.

`_idea-ligaments` attaches `idea-body:<id>` as `rec.at("body", default: none)`, the FLATTENED body. A full build has `rec.raw` as well. Two consumers therefore differ in a narrowed compile, measured on 2026-10-07 against a full build of the same edited waterline tree:
1. `ideas()` (`core/0.1.1/src/data.typ`) builds each row's `body:` from `rec.raw` through `_body-plain-with(`. For a ligament-sourced note it falls back to the flattened body, which linearises differently. In waterline's `index.html`, the search-preview text (`data-panel-text`) for a note in `grad/jobs/torino.typ` came out in a different word order than in a full build.
2. `_body-at(id, rec, depth:, ligaments:)` (`core/0.1.1/src/transclusion.typ`) re-flattens `raw` at the requested depth when transcluding a window. With only the flattened body it returns the same body at every depth. A ligament-sourced note's nested windows therefore cannot be expanded or collapsed to a different depth.

Carrying `raw` fixes both, and costs nothing in change detection: the value still changes only when the note's prose changes.

## Steps

1. In `_idea-ligaments`, attach `idea-body:<id>` with `rec.at("raw", default: none)` instead of `rec.at("body", default: none)`.
2. In the read side (`_ligament-body`, `_ligament-rec` and `_reg-merge` in `core/0.1.1/src/state.typ`), put the ligament's body back as the record's `raw`, and derive `body` exactly as registration does: find the `body: _flatten(` line near `raw: body,` in `core/0.1.1/src/idea.typ` and call the same function on the same input. A rebuilt record then has the same shape as a live one.
3. Remove the special cases this makes unnecessary: `ideas()`'s fallback to the flattened ligament body in `data.typ`, and `_body-at`'s "no raw, so return the same body at any depth" branch in `transclusion.typ`, along with the inlined copy of that branch in the WK show rule in the same file. Search for `_ligament-body` across `core/0.1.1/src` to find them all, and keep each comment's measured facts only where they still hold.
4. Update the read-side assertions in `core/0.1.1/demo/pure/ligaments.typ`. A ligament-sourced record must now carry `raw`, and `_body-at` at two different depths must return different results for a body with a nested window.

## Non-goals

- Do not change any key name or which keys are attached or bound.
- Do not touch rheo.
- Do not try to fix duplicate labels inside transcluded bodies. That is an existing Typst constraint, the same as for two ordinary headings sharing a label.

## VERIFY

1. From `core/0.1.1`: `just test` prints `units OK`. From `core/0.1.1/demo/pure`: `just build` prints `demo/pure OK`.
2. `rg --hidden --no-ignore -n 'rec.at\("raw"' core/0.1.1/src/state.typ` matches inside `_idea-ligaments`.
3. Waterline full-build gate, the same as the emit-side work used. Build rheo from `/home/lox/code/_fcl/rheo` (`nix develop -c cargo build --release`; the binary lands in the devShell's `$CARGO_TARGET_DIR/release/rheo`) and use it by absolute path. Copy `/home/lox/code/waterline/rookery` to `/tmp` without its `build/`. In the copy's `rheo.toml`, point `[packages.rookery]` at this working copy with `path = "<this repository>"` and delete `branch = "dev"`. Compile it with `--html --input today=2026-10-07 --iterations --build-dir /tmp/<dir>`. It must exit 0 with 1767 pages and 5 convergence iterations in about 60s. Delete the build directory afterwards.