---
id: rookery-margin-citations-in-horizontal-mode-1d1bc418
short-id: '1'
title: Margin citations in horizontal mode
priority: 3
labels:
- feat-horizontal-footnotes
deps:
- blocked-by:rookery-horizontal-footnote-mode-c2706d4e
closed: true
---
Touches: core/0.1.1/src/bib.typ, core/0.1.1/src/state.typ, core/0.1.1/src/core.css, core/0.1.1/src/template.typ, core/0.1.1/demo/sidenotes/content/index.typ, core/0.1.1/demo/sidenotes/check.sh

## Goal

In `@rookery/core`'s horizontal footnote mode, citations move to the margin as well. Every path below is relative to the repo root `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

- Each citation in an idea keeps its normal inline marker (e.g. `(Knuth 1984)`).
- Beside that marker, in the right margin, a note shows the FULL reference, like the citation sidenotes on https://anil.recoil.org/ideas/tessera-ghost-roads.
- The idea's `References` block at the bottom is no longer visible in horizontal mode.
- Vertical mode (the default) is unchanged.

## What already exists when this flies (from the prerequisite bird "Horizontal footnote mode")

This bird depends on that one. Check that each of these resolves before starting, and report a miss rather than recreating anything:

- `_footnote-mode`: `rg -n '_footnote-mode = state\(' core/0.1.1/src`. This is a state in `core/0.1.1/src/state.typ` holding `"vertical"` or `"horizontal"`, set by `#show: rookery.with(footnotes: …)`.
- `_fn-side(b, n, body)`: `rg -n '#let _fn-side' core/0.1.1/src`. It emits the margin-note `<span data-rookery="sidenote" class="idea-sidenote">`.
- The `[data-rookery="sidenote"]` CSS rules in `core/0.1.1/src/core.css`. These cover the float, the width clamp against the right gutter, the muted style with a 2px left rule, and hover highlighting.
- `_footnoted(body)` in `core/0.1.1/src/bib.typ` (`rg -n '#let _footnoted\(body\)' core/0.1.1/src`). Inside its `context` it computes `horizontal = _footnote-mode.final() == "horizontal" and _target() == "html"`. When `horizontal` is true it mints `_fn-ref(b, n) + _fn-side(b, n, notes.at(n - 1))` in place of each footnote marker.
- The demo project `core/0.1.1/demo/sidenotes/`, which has `just check`, a `check.sh`, `content/index.typ` with `footnotes: "horizontal"` and `bibliography: arguments(bytes(read("refs.bib")))`, and `content/refs.bib` (a copy of `demo/rheo/content/refs.bib`).

## How citations work today (researched)

- Core has NO `show cite` rule. The only related rule is `show ref: hyperlink.with(...)` in template.typ. `@key` and `#cite(<key>)` render through Typst's stock CSL machinery.
- Typst partitions citations POSITIONALLY: each citation is claimed by the next `#bibliography(...)` after it. Core relies on that. Before every idea it emits a title-less `_sweep-block()`, and after each idea's body it emits `_refs-block(_own-cited-keys(body))` (bib.typ, `rg -n '#let _refs-block\(keys, id: none\)' core/0.1.1/src`), which wraps `_bib-call([References])` in `<div class="idea-references" data-rookery="references">` on html/epub.
- A citation with NO bibliography after it is a hard error (`label <key> does not exist`). So the References block must still be EMITTED in horizontal mode, just not shown.
- All the bibliography calls use the same `.bib` source, `_bib.final()`. That means `cite(key, form: "full")` placed where the inline cite is will resolve against the same idea block.
- The pinned compiler is Typst 0.15 (`compiler = "0.15.0"` in core/0.1.1/typst.toml; the shell has 0.15.1).

## Steps

1. **Nesting guard.** In `core/0.1.1/src/state.typ`, add `#let _in-sidenote = state("rheo-idea-in-sidenote", false)`. Make `_fn-side` wrap its body as `_in-sidenote.update(true) + body + _in-sidenote.update(false)`. A citation written INSIDE a footnote is then already in the margin, and must stay inline there rather than spawning a margin note of its own.
2. **Margin citation.** In `core/0.1.1/src/bib.typ`, add `_margin-cite(it)` for use as a show-rule function on `cite`:
   - If `it.form` is `"full"` or `none`, return `it` unchanged. This is the recursion guard: the full form the rule itself emits must not be hoisted again.
   - Otherwise return `it + context { if _in-sidenote.get() { [] } else { html.elem("span", attrs: (class: _c("sidenote") + " " + _c("sidenote-cite"), data-rookery: "sidenote", data-rookery-cite: "cite"), cite(it.key, form: "full")) } }`.
   - Citation notes are unnumbered and have no id, because the inline marker already identifies the work.
3. **Apply it only in horizontal html.** In `_footnoted(body)` the body is returned early when there are no footnotes (`if notes.len() == 0 { return body }`), and citations must work in ideas without footnotes. So restructure `_footnoted` so that, when `_footnote-mode.final() == "horizontal"` and `_target() == "html"`, the output (in both the early-return path and the numbered path) is wrapped in a `{ show cite: _margin-cite; … }` scope. Reading `.final()` needs `context`; wrap the early-return path in its own `context`. Keep the vertical path byte-identical in output.
4. **Hide, don't drop, the References block.** In `_refs-block` (bib.typ), when horizontal html applies, add `hidden: "hidden"` to the `attrs` of the `references` div. In `core/0.1.1/src/core.css`, add `[data-rookery="references"][hidden] { display: none; }` beside the existing `[data-rookery="references"] {` rule (`rg -n '\[data-rookery="references"\] \{' core/0.1.1/src`). Comment WHY it is emitted at all (positional claiming; a cite with no bibliography after it is a hard error). Do not touch `_sweep-block`.
5. **Docs.** Extend the `footnotes:` paragraph in the banner above `#let rookery(` in `core/0.1.1/src/template.typ`: in horizontal mode citations get a margin note with the full reference, and the References block is emitted but hidden.
6. **Demo.** In `core/0.1.1/demo/sidenotes/content/index.typ`:
   - Add `@knuth1984` to paragraph 3 of the `margin-note` idea. That key exists in `refs.bib`; confirm with `rg -n 'knuth1984' core/0.1.1/demo/sidenotes/content/refs.bib`.
   - Add one footnote whose body cites `@lamport1994` (confirm that key the same way).
7. **Assertions.** Extend `core/0.1.1/demo/sidenotes/check.sh`, on the card rendering in `build/html/index.html`:
   - (a) A `data-rookery-cite="cite"` span exists, and its text contains `Knuth`.
   - (b) No `data-rookery-cite` span contains `Lamport`. The footnoted citation stays inline inside its footnote's sidenote.
   - (c) A `data-rookery="references"` div carrying the `hidden` attribute is present.

   Adjust the existing "3 sidenote spans" count assertion to count only `data-rookery="sidenote"` spans WITHOUT `data-rookery-cite`, and to count the new footnote as well.

## Uncertainty and fallbacks

- If `show cite` does not fire for `@key` syntax, try `show ref` instead: guard on `it.element == none`, the ref to a bibliography key, and build the full-form cite from `it.target`. If neither works, report back.
- If `cite(..., form: "full")` errors or renders empty on the html target in Typst 0.15, stop and report the exact error. Do not substitute hand-formatted BibTeX fields.

## Non-goals

- No JavaScript.
- No change to vertical mode, `demo/rheo`, or paged/epub output.
- Do NOT change `_cite-scan`, `_own-cited-keys` or `_sweep-block`.
- Do NOT number the citation notes, and do not deduplicate a work cited twice. Each cite gets its own note.

## VERIFY

1. `cd core/0.1.1/demo/sidenotes && just check` ends with `demo/sidenotes OK`.
2. `cd core/0.1.1/demo/rheo && just check` ends with `demo/rheo OK` (vertical, unchanged).
3. `cd core/0.1.1/demo/rheo && just check-typst` passes.
4. `rg -n 'data-rookery="references"\]\[hidden\]' core/0.1.1/src/core.css` finds the rule.