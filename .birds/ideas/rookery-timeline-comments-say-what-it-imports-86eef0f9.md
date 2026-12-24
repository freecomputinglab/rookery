---
id: rookery-timeline-comments-say-what-it-imports-86eef0f9
short-id: '86'
title: Timeline comments describe the present
created-at: 2026-12-24T10:44:05+01:00
priority: 0
labels:
- feat-idea-kinds
- austringer
deps:
- blocked-by:rookery-timeline-stages-carry-a-zone-bd369655
closed: true
closed-at: 2026-12-24T10:48:08+01:00
---
## Goal

`@rookery/timeline`'s source and unit-test comments follow CLAUDE.md "Comment style": present tense, no version history, no interior `// ----` banners. They also stop claiming the tag machinery has no `@rookery/core` import.

Paths are relative to the project root. Read CLAUDE.md "Comment style" first.

## Facts

- `timeline/0.2.1/src/lib.typ` header, `rg -n 'imports @rookery/core not' timeline/0.2.1/src/lib.typ` (~line 10), claims "The CORE of this package imports @rookery/core not at all". `src/fragment.typ` (`rg -n 'free of any import' timeline/0.2.1/src/fragment.typ`, ~line 264) repeats it. Both are false: `fragment.typ` imports `kind.typ` (`DATED-KIND`), which imports `@rookery/core:0.2.1`'s `kind`.
- `timeline/0.2.1/src/read.typ`, the `scheduled-of`/`deadline-of` comment: "RE-SOURCED OVER THE LOG in 0.6.0" is history.
- `timeline/0.2.1/src/fragment.typ`:
  - The comment above `timeline-tags` carries version history and `// ----` banners.
  - The `dated` header says "All four shapes" but does not mention `kind:` or `zone:`.
- `timeline/0.2.1/test/units.typ`: `rg -n '^// ----|0\.6\.0' timeline/0.2.1/test/units.typ` returns about 14 interior banners and "As of 0.6.0" / "in 0.6.0" history lines.

## Steps

1. Reword the two import claims: a tag fragment is a plain dictionary, so composing one needs no import relationship, and @rookery/core knows nothing of timeline. Timeline imports core only for its `idea` binding (`lib.typ`) and its kind declaration (`kind.typ`).
2. Rewrite each history line as a present-tense statement of the current shape. For example, the readers read the reserved stage names `scheduled`/`deadline` in `timeline-log`.
3. Add one line each to `dated`'s header for `kind:` (passed through to the minting function, normalized to an array) and `zone:` (forwarded to `timeline-tags`).
4. Replace each interior `// ---- x ----` banner with a plain one-line comment, or drop it where the test names say enough.
5. Comments only. Change no code line.

## Touches

Touches: timeline/0.2.1/src/lib.typ, timeline/0.2.1/src/fragment.typ, timeline/0.2.1/src/read.typ, timeline/0.2.1/test/units.typ

## Verify

1. `cd timeline/0.2.1 && just test` passes.
2. `rg -n 'not at all|free of any import|0\.6\.0|^// ----' timeline/0.2.1/src timeline/0.2.1/test/units.typ` prints nothing.