---
id: rookery-syndicate-updated-via-project-fn-2af049cc
short-id: 2a
title: Syndicate updated via project fn
created-at: 2026-12-23T15:10:16+01:00
priority: 3
labels:
- feat-idea-feeds
deps: []
closed: true
closed-at: 2026-12-23T17:41:02+01:00
---
## Goal

Let core's syndication beacon carry a real `updated` date supplied by the project, without giving core an `updated` field of its own. Today every `<feeds:item>` beacon that `@rookery/core` emits sets `updated` to the note's `created` date. Atom readers use `<updated>` to spot changes, so a note revised a month later never shows up as changed.

`updated` was deliberately REMOVED from core; `@rookery/timeline` derives it (`timeline/0.2.0/src/read.typ`, `#let updated-of(row)`: the last timeline log entry's `timestamp`, else `created`). Do NOT re-add `#idea(updated:)` or an `updated` row/record field. Instead, `syndicate:` additionally accepts a dictionary carrying a function that computes `updated`, and the project passes timeline's `updated-of` into it.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery` (paths below are relative to it). Read its `CLAUDE.md` sections "Versioning" and "Comment style" before starting.

## Steps

1. Cut the patch version. From the repo root run:

   ```
   just bump core 0.2.0 0.2.1 --dry-run
   just bump core 0.2.0 0.2.1
   ```

   This copies `core/0.2.0` to `core/0.2.1` and cascades patch dirs to every dependent whose `[tool.rookery.requires]` range admits 0.2.1, moving their exact `@rookery/core:0.2.0` pins. Accept the cascade as `scripts/versions.py` produces it; do not hand-edit other packages. ALL edits below go in `core/0.2.1`, never `core/0.2.0`.

2. In `core/0.2.1/src/template.typ`, inside `#let rookery(` (find with `rg -nF '#let rookery(' core/0.2.1/src`, one hit), the parameter `syndicate: false,` stays. Replace the type assertion that reads

   ```
   type(syndicate) == bool,
   ```

   (`rg -nF 'type(syndicate) == bool' core/0.2.1/src`, one hit, inside `#let rookery(`) so `syndicate` may be a `bool` OR a `dictionary` whose only allowed key is `updated`, holding a `function`. Update the message to say so. Unknown keys must fail with a message naming the key.

3. In `core/0.2.1/src/state.typ`, next to `#let _syndicate = state("rheo-idea-syndicate", false)` (`rg -nF '_syndicate = state(' core/0.2.1/src`, one hit), add two pure helpers:

   - `_syndicate-on(cfg)` returns `true` when `cfg == true` or `cfg` is a dictionary; `false` otherwise.
   - `_syndicate-updated(cfg, rec)` returns the `updated` datetime for one registry record `rec`: if `cfg` is a dictionary with key `updated`, call `cfg.updated((created: rec.at("created", default: none), tags-dict: rec.at("tags", default: (:))))` — this is exactly the row shape timeline's `updated-of(row)` reads (`row.at("tags-dict")` and `row.at("created")`; core's `ideas(values: true)` builds `tags-dict` from the same `rec.tags`). Otherwise return `rec.at("created", default: none)`.

   Typst `state` can hold a function value. If the compile proves otherwise, stop and report rather than inventing a workaround.

4. In `core/0.2.1/.marrow.typ` (hidden file at the package root), the beacon block:
   - `let syndicate = _syndicate.final()` (`rg -nF --hidden 'let syndicate = _syndicate.final()' core/0.2.1`, one hit) stays.
   - The guard `#if syndicate and rec.created != none {` (one hit) becomes: compute `let upd = _syndicate-updated(syndicate, rec)`, and emit only when `_syndicate-on(syndicate) and rec.created != none and upd != none`.
   - Inside the beacon dict, `updated: rec.created,` (one hit) becomes `updated: upd,`. Keep `published: rec.created,`.
   - Rewrite the comment directly above `updated:` (it begins "BOTH from `created`") to describe the present: `updated` comes from the project's `syndicate: (updated: ..)` function, else `created`.
   - Add `_syndicate-on, _syndicate-updated` to the long `#import "@rookery/core:0.2.1": ...` line near the top of `.marrow.typ` (after the bump its pin reads 0.2.1; confirm with `rg -nF --hidden '_syndicate, _display-context' core/0.2.1/.marrow.typ`). If `src/lib.typ` re-exports names explicitly rather than with `*`, export the two helpers there too.

5. Add unit assertions to `core/0.2.1/test/units.typ` (append at the end of the file):
   - `_syndicate-on(false) == false`, `_syndicate-on(true) == true`, `_syndicate-on((updated: r => none)) == true`.
   - With `let d1 = datetime(year: 2026, month: 1, day: 1)` and `let d2 = datetime(year: 2026, month: 3, day: 1)`: `_syndicate-updated(true, (created: d1)) == d1`; `_syndicate-updated((updated: r => d2), (created: d1)) == d2`; `_syndicate-updated((updated: r => r.created), (created: d1, tags: (:))) == d1`.

6. Document the dictionary form in `core/0.2.1/readme.md`: a short section "Syndication" showing `#show: rookery.with(syndicate: (updated: updated-of))` with `updated-of` imported from `@rookery/timeline` (version: newest `timeline/*` dir after step 1), and plain `syndicate: true` for `created`-only.

## Non-goals

- Do not add `updated:` to `#idea(...)`, the record `rec`, or `_ROW-FIELDS` in `src/data.typ`.
- Do not make core import `@rookery/timeline` (core imports nothing; see the dependency graph in `CLAUDE.md`).
- Do not touch `core/0.2.0`, `core/0.1.0`, `example/`, or `site/`.
- Do not change which notes are skipped beyond the `upd != none` addition (undated notes stay out: Atom requires `<updated>`).

## Verify

```
cd core/0.2.1 && just test
cd ../.. && just check-versions
cd core/0.2.1/demo/rheo && just check
```

All three exit 0. The third needs `rheo` on PATH (`command -v rheo`); if it is missing in the flight, say so in the report instead of skipping silently. `bd status <this-bird-id>` shows the bird in flight.

Touches: core/0.2.1/, timeline/0.2.1/, meetings/, bibtex/, search/, todos/, slipshow/, pinboard/, cfps/ (new patch dirs from the cascade)