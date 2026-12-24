---
id: rookery-timeline-stages-carry-a-zone-bd369655
short-id: bd3
title: Timeline stages carry a zone
created-at: 2026-12-24T10:26:55+01:00
priority: 2
labels:
- feat-idea-kinds
deps:
- blocked-by:rookery-timeline-schema-and-dated-kind-b305ecd1
- blocked-by:rookery-todos-kind-d884c820
closed: true
closed-at: 2026-12-24T10:45:55+01:00
---
## Goal

A dated note can say which time zone its `scheduled` and `deadline` dates are in. Calls are often due Anywhere-on-Earth; a todo can be due 17:00 in New York. `dated(mint)`'s closure (and so `#todo`, `#cfp`, and anything else minted through `dated`) gains `zone: none`, which stamps a `zone` key onto the `scheduled` and `deadline` entries it writes. A reader returns it, and the todo's JSCalendar `Task` carries it as `timeZone`. One mechanism for every family, decided over a cfps-only option.

Paths are relative to the project root. Edit `timeline/0.2.1` in place (no release tag). Read `CLAUDE.md` "Comment style" first. Run `just link-cache` at the root first. Precondition: the bird "Timeline schema and dated kind" has landed (`rg -nF 'DATED-KIND' timeline/0.2.1/src/kind.typ` hits) and core has `jscal-zone` (`rg -nF '#let jscal-zone(' core/0.2.1/src` hits). If not, stop and report.

## Facts (anchors run at filing)

- `#let dated(mint) = {` (`timeline/0.2.1/src/fragment.typ`, around line 286) returns a closure `(scheduled: none, deadline: none, timeline: none, tags: none, ..args) => mint(..)` (after the precondition bird it also takes `kind:`). It builds the fragment with `timeline-tags(..)` (`#let timeline-tags(`, around line 214), which returns `(timeline-log: <entries>)`.
- `#let _norm-entry(stage, given)` (around line 122) makes each entry `(..given, stage: <string>)` with a mandatory `timestamp`, optional `note`, and keeps any other key verbatim, so a `zone` key survives normalization already. `scheduled:`/`deadline:` arrive as bare datetimes and become `(timestamp: <dt>)` entries there or in `timeline-tags`; read both before choosing where to add `zone`.
- Readers in `timeline/0.2.1/src/read.typ`: `#let scheduled-of(tags)` and `#let deadline-of(tags)` return the stage's datetime or `none` (`rg -nF '#let deadline-of(tags)' timeline/0.2.1/src`).
- `timeline/0.2.1/schema.json`'s `$defs/entry` already allows an optional string `zone` (the precondition bird).
- `#todo` (`todos/0.2.2/src/todo.typ`) forwards its named `..args` to `mint = dated(idea)`, and `@rookery/cfps`' `cfp` forwards `..args.named()` to `todo(..)`; so `zone:` should reach `dated` from both with no change there. Verify that with a test rather than editing either.
- Accepted zone values: an IANA name (`"America/New_York"`) or `"AoE"`. Core's `jscal-zone(z)` maps `"AoE"` to `"Etc/GMT+12"`. The `event` tag of `@rookery/events` uses the same vocabulary.

## Steps

1. In `dated`'s closure, add `zone: none`. Assert it is `none` or a non-empty string, with a message naming `@rookery/timeline` and `zone`. When given, add `zone: zone` to the `scheduled` and `deadline` entries only (not to entries passed through `timeline:`, which carry their own keys).
2. In `read.typ`, add `#let zone-of(tags)`: the `zone` of the deadline entry, else of the scheduled entry, else `none`. Export it.
3. Tests in `timeline/0.2.1/test/units.typ`: `dated(idea)(.., deadline: datetime(..), zone: "AoE")` yields a deadline entry with `zone: "AoE"` and `zone-of` returns it; without `zone:` the entry has no `zone` key and `zone-of` is `none`; `zone: 3` panics (add `test/panic-zone-type.typ` to the package's panics script if it has one; otherwise list the case in the test header comment).
4. In `todos/0.2.2/test/units.typ`, assert that `#todo(.., deadline: .., zone: "AoE")` carries the zone (proves the forwarding), and in `cfps/0.2.2/test/units.typ` the same for `#cfp`.
5. Readme: a short "Zones" paragraph in `timeline/0.2.1/readme.md`.

## Non-goals

- No zone arithmetic: comparisons against `today:` stay wall-clock. Typst has no zones.
- Do not touch the todo JSCalendar converter here (the bird "Todo to JSCalendar Task" reads `zone-of`).

## Touches

Touches: timeline/0.2.1/src/fragment.typ, timeline/0.2.1/src/read.typ, timeline/0.2.1/src/lib.typ, timeline/0.2.1/test/units.typ, timeline/0.2.1/readme.md, todos/0.2.2/test/units.typ, cfps/0.2.2/test/units.typ

## Verify

1. `cd timeline/0.2.1 && just test` succeeds.
2. `cd todos/0.2.2 && just test` and `cd cfps/0.2.2 && just test` succeed.
3. `just validate-schemas` exits 0.