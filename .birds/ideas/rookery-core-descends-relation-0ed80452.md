---
id: rookery-core-descends-relation-0ed80452
short-id: 0e
title: core descends relation
created-at: 2026-12-10T22:06:50+01:00
priority: 3
labels:
- feat-idea-descends
deps: []
closed: true
closed-at: 2026-12-11T11:41:52+01:00
---
# Adds a blocking `descends:` relation to core's `#idea`, beside lineage-only `from:`

Goal: rookery core has two relations between ideas.
- `from:` (exists) is **lineage only**: this idea was produced out of the ones it names.
- `descends:` (new) is **the ordering relation**: this idea comes after the ones it names and waits on
  them. It replaces todos' `deps:` (a later bird moves todos onto it).

Both are stored on the idea's record, both tolerate a target that does not exist, and only `descends:`
is checked for cycles. This bird changes core only. It edits `core/0.2.0` **in place**, because 0.2.0
has not been released yet (no `core-0.2.0` tag exists). Do not run `just bump`, and do not create a new version
directory.

Touches: core/0.2.0/src/idea.typ, core/0.2.0/src/data.typ, core/0.2.0/src/state.typ, core/0.2.0/.marrow.typ, core/0.2.0/test/units.typ, core/0.2.0/test/panics.sh (new), core/0.2.0/test/panic-*.typ (new), core/0.2.0/Justfile, core/0.2.0/readme.md

## Decisions already made (do not re-derive)

- **Argument:** `#idea(descends: ())` accepts exactly what `from:` accepts: one label or string, or an
  array of them, including the prefixed `<idea:x>` form. A lone value becomes a one-element array. Any
  other type panics with a message naming `descends`. Copy `from:`'s handling: the
  type normalisation near `let from = if type(from) == label or type(from) == str`, the assert after it,
  and the resolution `resolved-from = from.map(f => idea-key(f))`.
- **Storage:** a record field `descends` (array of full ids), next to `from: resolved-from` in the record,
  and exported in `ideas()` rows next to `from: rec.at("from", default: ())` in `src/data.typ`. It is not
  a tag.
- **The two relations are independent.** `descends:` does not count as lineage, and `from:` does not
  count as ordering. An idea that needs both names its target in both.
- **Missing targets are tolerated, for both relations.** A target that names no idea is kept on the
  record but contributes no edge, no window and no panic. This **changes `from:`**: the bundle-root panic
  `#idea's \`from\` names unknown note` in `.marrow.typ` goes, and an unknown parent is skipped the way
  an excluded one already is. A todo may name work not yet written.
- **Cycles:** a cycle in `descends:` panics with a message containing `descends cycle` and naming the
  ids on the cycle. Check it once, where the bundle root already walks every record's `from`
  (`produced-from` in `core/0.2.0/.marrow.typ`). Do it by depth-first search over resolved, existing
  targets only. `from:` cycles stay unchecked.
- **Rendering on the minted page:** `descends:` gets the same treatment as Parents and Children. Two
  windows, **Ancestors** (what this idea descends from, read off its record) and **Descendants** (the
  inverse, built like `produced-from`), with relation pills `ancestor`/`descendant`, listed after Parents
  and Children and de-duplicated against prose backlinks the same way. Display toggles
  `display-ancestors` and `display-descendants` on `#idea` and in `state.typ`, mirroring
  `display-parents`/`display-children` (`_display-parents`, `_display-children`).

## Facts (verified at filing, in /home/lox/code/_tangled/fcl.ohrg.org/rookery)

- `#idea`'s signature: `rg -nF 'from: (), display: (:)' core/0.2.0/src/idea.typ` (one hit, ~line 72).
  `from` handling: `rg -nF 'resolved-from = from.map' core/0.2.0/src/idea.typ` (~459) and
  `rg -nF 'from: resolved-from' core/0.2.0/src/idea.typ` (~490).
- Row export: `rg -nF 'from: rec.at("from"' core/0.2.0/src/data.typ` (~397).
- Bundle root: `rg -n 'produced-from' core/0.2.0/.marrow.typ` (built ~254-262). The unknown-parent panic
  is `rg -nF "names unknown note" core/0.2.0/.marrow.typ` (~259). The Parents/Children windows are
  `rg -nF 'relation-window(' core/0.2.0/.marrow.typ` (~782-789).
- Display state: `rg -n '_display-parents|_display-children' core/0.2.0/src/state.typ` (~236-237 and
  305-306).
- Tests: `core/0.2.0/test/units.typ` has `from:` units under
  `// ---- #idea — \`from:\` resolves to the full ids of its parents` (~136-156). Core has no panic
  harness. Copy `todos/0.2.0/test/panics.sh` (`expect_panic <file> <substring>`) to `core/0.2.0/test/`,
  and wire it into `core/0.2.0/Justfile`'s `test:` recipe (see how `todos/0.2.0/Justfile`'s `test:` does).

## Steps

1. Add `descends:` to `#idea` (argument, normalisation, assert, resolution, record field) and to the
   `ideas()` row.
2. In `.marrow.typ`: tolerate unknown `from:` parents; build the inverse of `descends`; add the cycle
   check; add the Ancestors/Descendants windows and the display toggles.
3. Tests:
   - in `units.typ`, mirroring the `from:` units: `descends:` resolves to full ids in order, and a lone
     name gives a one-element array;
   - an idea whose `from:` names a missing note compiles;
   - panic files plus `test/panics.sh` for a non-array/non-label `descends:` value (message names
     `descends`) and for a two-idea `descends:` cycle (`descends cycle`).
4. Document `descends:` next to `from:` in `core/0.2.0/readme.md`. Say lineage versus ordering in one
   line each, and that both tolerate missing targets.

## Non-goals

- No change to `@rookery/todos` (a separate bird moves it onto `descends:`).
- No new version directory, and no change to any other package's pins.
- No blocking state in core: core records and draws the relation, and todos decides what blocking means.

## VERIFY

1. In `core/0.2.0`: `just test` exits 0, including the new `panics.sh` cases.
2. From the rookery root: `just check-versions` exits 0.
3. `rg -n 'descends' core/0.2.0/src/idea.typ core/0.2.0/src/data.typ core/0.2.0/.marrow.typ` shows the
   argument, the row field, the cycle check and the windows.
4. `bd status <this bird>` after landing reports `retired`.