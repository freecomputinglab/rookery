---
id: rookery-timeline-s-remaining-comments-describe-f70b110d
short-id: f7
title: Timeline's remaining comments describe the present
created-at: 2026-12-24T10:52:16+01:00
priority: 0
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-24T14:37:03+01:00
---
## Goal

`@rookery/timeline`'s remaining comments describe the present, and the `dated` example in `src/fragment.typ` compiles.

Paths are relative to the project root. Read CLAUDE.md "Comment style" first.

## Facts

- `rg -n -i 'used to|moved with|now that|began in|was designed against|which is now' timeline/0.2.1/src` lists the history comments. They are in `view.typ` (~38-50, 97, 108), `upcoming.typ` (~97, 169, 355-359), `read.typ` (~35), `ladder.typ` (~82) and `timeline.css` (~51, 141, 212-215).
- `timeline/0.2.1/src/fragment.typ` ~line 258: the example `#let dated-note = dated(idea).with(base-tags: "note")`. `dated` returns a function that forwards `..args` to core's `idea`, which does accept `base-tags:`. Check whether the example works. If it does not, replace it with a call that does.
- `fragment.typ` ~110 and `when.typ` ~159 carry anecdote-style rationale ("seven submission bodies…", "Two bands were a red and an orange"). Trim each to the constraint it justifies.

## Steps

1. Rewrite each hit as a present-tense statement. Keep the measured numbers, and delete "used to/moved/now that" sentences.
2. Fix or replace the `dated` example.
3. Change comments only (CSS comments included). Do not change any code line.

## Touches

Touches: timeline/0.2.1/src/

## Verify

1. `cd timeline/0.2.1 && just test` passes.
2. `rg -n -i 'used to|moved with|began in' timeline/0.2.1/src` prints nothing.