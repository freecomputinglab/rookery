---
id: rookery-build-ligament-records-once-per-compile-c23f2ce5
short-id: c23
title: Build ligament records once per compile
priority: 4
labels:
- incremental-compile
deps:
- blocked-by:rookery-carry-raw-bodies-in-idea-body-ligaments-3bc5fa05
closed: true
---
Builds the ligament-sourced note records once per compile, so that each of the thousands of `_reg-final()` calls in a narrowed `rheo watch` rebuild stops re-merging (and re-hashing) the whole ligament input.

Touches: core/0.1.1/src/state.typ, core/0.1.1/src/outline.typ, core/0.1.1/demo/pure/ligaments.typ

## Why

rheo (`/home/lox/code/_fcl/rheo`) can recompile only the edited vertebrae under `rheo watch` (`[watch] narrow = true`), feeding every other vertebra's attached ligaments back in through `sys.inputs.rheo-ligaments` (rheo's `docs/contract.md`, "Ligaments", "Feeding ligaments back through sys.inputs"). On waterline (1,767 pages) a narrowed rebuild after a prose edit takes 21–26s, no faster than a full warm rebuild. The profile in rheo's `docs/spikes/narrowed-rebuild-profile.md` measured: emptying `@rookery/search`'s marrow leaves ~13s; making `_reg-final()` return the live registry only leaves 1.8–4.1s. A trace showed 7M Typst function calls and no single large operation.

`_reg-final()` (`core/0.1.1/src/state.typ`; `rg --hidden --no-ignore -n '#let _reg-final\(\) = _reg-merge\(_ligaments\(\)\)' core/0.1.1/src/state.typ`, one hit) is `_reg-merge(_ligaments())`, and `_reg-merge(ligaments)` (`rg --hidden --no-ignore -n '#let _reg-merge\(ligaments\)' core/0.1.1/src/state.typ`, one hit) loops over every `ideas` attach, about 1,100 entries, inserting a record for each id the live registry lacks. `_reg-final()` is called from about thirty sites, `hyperlink` among them, so it runs for every reference on every page in every convergence pass. Each call passes the WHOLE `rheo-ligaments` dictionary, every note's body included, as an argument. Typst memoises function calls by hashing their arguments, so each call either hashes that whole structure to find its cached result or misses and loops again. Package code is git-ignored: search with `rg --hidden --no-ignore` from the rookery root.

A module's top-level `let` is evaluated once per compile, and `sys.inputs` is readable there. So the ligament records can be built once, and each `_reg-final()` call reduced to a native dictionary spread with no argument to hash.

This is a hypothesis about where the time goes. Step 1 measures it, and step 5 is the gate.

## Steps

1. **Baseline.** Build the harness below against the NEST (`/home/lox/code/_tangled/fcl.ohrg.org/rookery`, unmodified) and record three narrowed rebuilds, as described under "Harness".
2. In `state.typ`, directly above `_reg-merge`, add a module-level value built from `sys.inputs.at("rheo-ligaments", default: none)`: `none` when that is `none`, otherwise a dictionary `id -> record` from its `attaches` under `_LIG-IDEAS`, each record made by `_ligament-rec(entry)` and keyed by `entry.value.id`. Where two entries share an id, keep the first, which matches `_reg-merge`'s `if id not in merged` rule. Call it `_LIG-RECS`.
3. Rewrite `_reg-final()` as: `let live = _registry.final(); if _LIG-RECS == none { live } else { (.._LIG-RECS, ..live) }`. The later spread wins, so a live record overrides its ligament copy, which is what `_reg-merge` does. Keep `_reg-merge(ligaments)` unchanged: `demo/pure/ligaments.typ` calls it with hand-built inputs (`rg -n '_reg-merge\(' core/0.1.1/demo/pure/ligaments.typ`, two hits), and it is the explicit-override path.
4. In `outline.typ`, `_page-links(ligaments: auto)` calls `_reg-merge(_ligaments(override: ligaments))` (`rg --hidden --no-ignore -n 'let reg = _reg-merge\(_ligaments\(override: ligaments\)\)' core/0.1.1/src/outline.typ`, one hit). Use `_reg-final()` when `ligaments == auto`, and keep `_reg-merge(..)` for an explicit override.
5. **Measure again** with the flight's package and record three narrowed rebuilds. Report both sets of numbers in your bank message, and say plainly whether this moved the narrowed rebuild. If it did not move it by at least 3s, stop and report: the hypothesis was wrong, and the change should not land on speculation.
6. Add one assertion in `core/0.1.1/demo/pure/ligaments.typ`'s read-side block: with no `rheo-ligaments` input (as `just test` runs), `_reg-final() == _registry.final()`.
7. One- or two-line comments; never mention the tracker in code.

## Harness

Never edit `/home/lox/code/waterline`. The operator usually has `rheo watch` running on it; never signal a process you did not start. Each build directory is ~2GB; delete it when read. Run one compile at a time.

```bash
G=/tmp/reg-merge; mkdir -p $G
rsync -a --exclude build /home/lox/code/waterline/rookery/ $G/rookery/
# In $G/rookery/rheo.toml, under [packages.rookery]: replace the `repo = ...` line with
#   path = "<package checkout: the nest for step 1, the flight for step 5>"
# delete its `branch = "dev"` line, and append:
#   [watch]
#   narrow = true
cp /tmp/claude-1000/-home-lox-code-waterline/ea59d2f9-c583-4b73-9609-e550c9d955fa/scratchpad/rheo $G/rheo
cd $G && ./rheo watch rookery --html --input today=2026-10-07 --iterations --build-dir $G/watch > $G/watch.log 2>&1 &
```

Wait for the cold build's `page(s)` line. Then append a sentence inside the idea body in `$G/rookery/writing/papers/ends-of-theory/index.typ`, wait for the `narrowed:` line, and record it with the `convergence iteration(s)` line and the wall time from the file change to `narrowed:`. Repeat twice with a different sentence each time. Stop the watch you started before switching packages.

## Non-goals

- Do not change which ligaments are attached or bound, or `_reg-merge`'s signature.
- Do not touch `@rookery/search`; rebuilding its index from ligaments is separate work.
- Do not change rheo.

## VERIFY

1. From `core/0.1.1`: `just test` prints `units OK`.
2. The bank message carries both measurement sets, and step 5's gate held.
3. Orchestrator (not the worker): waterline full-build gate against the flight (byte-identical HTML to `dev` on the same tree, 5 iterations), and a narrowed rebuild compared against a full compile of the same edited tree, page for page modulo `loc-N` ids.