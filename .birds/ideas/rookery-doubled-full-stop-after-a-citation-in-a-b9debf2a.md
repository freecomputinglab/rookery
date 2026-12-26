---
id: rookery-doubled-full-stop-after-a-citation-in-a-b9debf2a
short-id: b9
title: Doubled full stop after a citation in a footnote
created-at: 2026-12-19T13:20:23+01:00
priority: 2
labels:
- fix-note-citation-stop
- austringer
- human
- parked
deps: []
closed: false
---
**Paths (updated 2026-12-26).** Packages now live under `packages/`. Paths below name `packages/core/0.2.2`, the unreleased core that bird 94 ("Calendar sources keep undated todos via stamp") cuts. Core 0.2.0 and 0.2.1 are published and never edited. If 0.2.2 has been released by the time this flies, cut the next patch with `just bump core 0.2.2 <next>` and use that directory.

Under `citations: "notes"`, a citation written inside an author's own `#footnote[..]` renders with its note-style trailing full stop, and the author's own punctuation after it then doubles it. On a paper in a large consuming site the built HTML (and so the site and any DOCX made from it) carried four of these, e.g. `Jameson, The Political Unconscious, 32.. Jameson's analysis …` and `Geoghegan, Code.. In anthropology`. The source is ordinary: `@jamesonPoliticalUnconsciousNarrative1981[32]. Jameson's …` inside a `#footnote[..]`. It surfaced while measuring rheo's DOCX route (rheo `docs/spikes/docx-route.md`), but it is a web bug too.

## Solution

A citation inside a hand-written footnote reads as the author punctuated it: `…, 32. Jameson's analysis …`, with no `..`, on every target. A citation that ends a note with no author punctuation after it still gets its closing full stop.

## Method

**Where.** `packages/core/0.2.2/src/bib.typ`. `#let _margin-cite(it)` is the safety net for exactly this case: under notes mode a normal-form citation that `_promote-cites` could not reach (because it sits inside an author's `#footnote`, which `_promote-cites` deliberately skips) is rendered via `_full-cite(it.key, supplement)`. `#let _full-cite(key, supplement)` (same file, ~line 173) renders `cite(key, supplement: sup, style: style)` with the note-class CSL (`chicago-notes` by default), and that CSL's note layout ends in a `.` suffix. Rendering it mid-sentence is where the stray stop comes from.

**Reproduce.** Build a page holding such footnotes to HTML with rheo (`@rookery` from this checkout by `path`), then `grep -c '</a>\.\.'` over the built page counts the doubled stops.

**Open decisions.**
- Decide the mechanism: (a) render the safety-net citation with a CSL variant whose note layout has no closing suffix, so the author's own punctuation stands; (b) keep the CSL and add a `show regex("\.\.")`-style repair scoped to the footnote body, which is cheaper but catches legitimate `..`; or (c) treat it as authoring and drop the author's `.` after such citations in the consuming site's sources (fragile: every future note has to know).
- Decide whether a citation at the very end of a note (nothing after it) should still close with a stop under option (a).

**Not in scope.** Citations `_promote-cites` turns into their own footnotes: those are whole notes and end correctly.

**Done when.** The reproduce step gives 0, `just test` in `packages/core/0.2.2` passes, and a note ending in a bare citation still ends with one `.`.

## Decision (2026-12-19)

Operator: the DOCX work converts source Typst faithfully and does not autocorrect, so nothing in the DOCX pipeline repairs this. Parked. If it is fixed at all, it is fixed in rookery's own rendering, by matching what Typst itself does with a citation inside a footnote under a note style, not by a punctuation repair.