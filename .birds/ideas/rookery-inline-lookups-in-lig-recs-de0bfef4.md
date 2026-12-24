---
id: rookery-inline-lookups-in-lig-recs-de0bfef4
short-id: de0
title: Inline lookups in _LIG-RECS
priority: 4
labels:
- incremental-compile
deps: []
closed: true
---
Builds `_LIG-RECS` with inline dictionary lookups instead of calling `_ligament-rec`/`_ligament-body`, so a narrowed `rheo watch` rebuild stops hashing the whole ligament input about 2,200 times while the module loads.

Touches: core/0.1.1/src/state.typ

## Why

Under `rheo watch` with `[watch] narrow = true`, rheo recompiles only the edited vertebrae and feeds every other vertebra's attached ligaments in through `sys.inputs.rheo-ligaments`. That dictionary carries every note's raw body. `_LIG-RECS` in `core/0.1.1/src/state.typ` is a top-level `#let` that turns its `ideas` aggregate into an `id -> record` dictionary once per compile.

Find it with: `rg --hidden --no-ignore -n '#let _LIG-RECS = \{' core/0.1.1` (one hit, `state.typ` ~line 722; landmark: the top-level `_LIG-RECS` block, directly above `_reg-merge`). Package code is git-ignored, so always search with `rg --hidden --no-ignore` from the rookery root.

Its loop calls `_ligament-rec(entry, ligaments)` once per note (`rg --hidden --no-ignore -n 'recs.insert\(id, _ligament-rec\(entry, ligaments\)\)' core/0.1.1`, one hit). `_ligament-rec` in turn calls `_ligament-body(id, override: ligaments)`. Both calls pass the WHOLE ligament dictionary as an argument. Typst memoises closure calls by hashing their arguments, so each call hashes that dictionary, every body included. On a large real site (about 1,100 notes) that is about 2,200 full hashes.

Measured on a large real site (a prose edit in one page, three narrowed rebuilds each, same rheo binary): the narrowed rebuild takes 57–63s as it stands and 15–19s with the lookups inlined. Typst's convergence passes take the same ~8s in both, so the whole difference is module evaluation (a Typst timing trace attributed 33s of a 42s compile to `eval`).

## Steps

1. In `_LIG-RECS`, replace the loop body so it never passes `ligaments` to a function. Read `let attaches = ligaments.at("attaches", default: (:))` once, above the loop. Then, for each `entry` in `attaches.at(_LIG-IDEAS, default: ())`:
   - `let rec = entry.value`, `let id = rec.id`
   - if `id not in recs`: `let _ = rec.remove("id", default: none)`, then `let hits = attaches.at(_LIG-IDEA-BODY + id, default: ())`, then `rec.raw = if hits.len() == 0 { none } else { hits.first().value }`, then `recs.insert(id, rec)`.

   This reproduces `_ligament-rec` + `_ligament-body` exactly: `id` stripped, `raw` from the first `idea-body:<id>` attach or `none`, first occupant of a duplicate id wins.
2. Keep `_ligament-rec`, `_ligament-body` and `_reg-merge` unchanged. `_reg-merge` still uses `_ligament-rec` for the explicit-override path that `core/0.1.1/demo/pure/ligaments.typ` exercises with hand-built inputs.
3. Update `_LIG-RECS`'s header comment in one or two lines: the loop inlines its lookups because a call taking `ligaments` as an argument hashes the whole dictionary. Follow the repo's comment style (present tense, no tracker ids, no history).
4. Add one line above `#let _ligament-rec(` saying that it must not be called once per note from a hot path with the real `sys.inputs` dictionary, for the same reason.

## Non-goals

- Do not change `_reg-final()`, `_reg-merge`'s signature, or which ligaments are attached or bound.
- Do not touch `@rookery/search` or any other package.
- Do not change rheo.

## VERIFY

1. From `core/0.1.1`: `just test` prints `units OK`.
2. `rg --hidden --no-ignore -c '_ligament-rec\(entry, ligaments\)' core/0.1.1/src/state.typ` reports 1 (only `_reg-merge`'s call remains).
3. Orchestrator only, not the worker: on a copy of a large real consuming site pointed at the flight with `path =`, (a) a full build is byte-identical to the base on the same tree, with 5 iterations; (b) a narrowed rebuild's output is identical (modulo `loc-N`) to the base's narrowed output for the same edit; (c) narrowed wall time is at least 20s below the base's.