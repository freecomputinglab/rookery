---
id: rookery-horizontal-footnote-mode-c2706d4e
short-id: c
title: Horizontal footnote mode
priority: 3
labels:
- feat-horizontal-footnotes
deps: []
closed: true
---
Touches: core/0.1.1/src/template.typ, core/0.1.1/src/state.typ, core/0.1.1/src/bib.typ, core/0.1.1/src/core.css, core/0.1.1/demo/sidenotes/rheo.toml, core/0.1.1/demo/sidenotes/Justfile, core/0.1.1/demo/sidenotes/check.sh, core/0.1.1/demo/sidenotes/content/index.typ, core/0.1.1/demo/sidenotes/content/refs.bib, .github/workflows/check.yml

## Goal

Give `@rookery/core` (package `core/0.1.1`, pure Typst + CSS, **no JavaScript — keep it that way**) a second footnote mode. Every path below is relative to the repo root `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

- `footnotes: "vertical"` (the default, today's behaviour): an idea's footnotes are listed in a `Footnotes` block at the bottom of the idea.
- `footnotes: "horizontal"`: each footnote's body is shown in the RIGHT MARGIN, beside the line where its marker sits, in the style of https://anil.recoil.org/ideas/tessera-ghost-roads. There is no Footnotes block at the bottom.

A project picks the mode with `#show: rookery.with(footnotes: "horizontal")`. The mode is project-wide, like `theme`: it is read with `.final()`, so the minted note pages (`.marrow.typ`, which never call `rookery()`) render the same way as the vertebrae.

Horizontal mode only affects the `html` target. On `paged` and `epub`, `_fn-ref` and `_fn-block-html` behave exactly as today (vertical).

Positioning is pure CSS, Tufte-style (the operator chose this over `position: absolute`). Each margin note is a `float: right; clear: right` span with a negative right margin, so it takes no width in the text column. A note that would collide with the one above it is pushed below it rather than overlapping. The notes must never run past the right edge of the viewport. It is the user's job to leave a wide enough gutter; the CSS only clamps the width to whatever gutter exists.

## How footnotes render today (researched; do not re-derive)

- `#footnote(body)` in `core/0.1.1/src/idea.typ` is an inert marker, `[#metadata((rookery-fn: body))<rkfn>]`.
- `_footnoted(body)` in `core/0.1.1/src/bib.typ` does the rendering. It runs once per rendering of a note: its own card, each `#window`, the minted page. Find it with `rg -n '#let _footnoted\(body\)' core/0.1.1/src` (one hit, bib.typ ~169). As of filing it reads:

  ```
  #let _footnoted(body) = {
    let notes = _footnotes(body)
    if notes.len() == 0 { return body }
    _fn-block.step()
    context {
      let b = _fn-block.get().first()
      _number-footnotes(body, 1, n => _fn-ref(b, n)).node
      _fn-block-html(notes, b)
    }
  }
  ```

  `notes` is an array of the footnote bodies in document order. `_number-footnotes` (pure.typ) replaces the n-th marker, in place and inline, with `mint(n)`. Whatever `mint` returns lands exactly where the `#footnote` was written, usually inside a `<p>`.
- `_fn-ref(b, n)` in `core/0.1.1/src/state.typ` (`rg -n '#let _fn-ref\(b, n\)' core/0.1.1/src`, one hit) emits `<sup class="idea-fn-ref" id="fnref-{b}-{n}" data-rookery="fn-ref"><a href="#fn-{b}-{n}">{n}</a></sup>` on html/epub, and `super(str(n))` on paged.
- `_fn-block-html(notes, b)` in state.typ (`rg -n '#let _fn-block-html' core/0.1.1/src`, one hit) emits the bottom block, `<div data-rookery="footnotes">…<li id="fn-{b}-{i}" class="idea-footnote">…`.
- Classes come from `_c(role)` (state.typ), which gives `idea-<role>` by default. Every element also carries `data-rookery: "<role>"`, and the CSS selects on `data-rookery`. Follow both conventions.
- `_target()` (base.typ) returns `"html"`, `"epub"` or `"paged"`.

## How options are plumbed (copy the `page-titles` pattern exactly)

All of these are in `core/0.1.1/src/template.typ` unless stated otherwise:

- Parameter: `rg -n 'page-titles: "title",' core/0.1.1/src` gives one hit, in the `#let rookery(` parameter list (~468).
- Validation: `_validate-config(...)` takes one POSITIONAL argument per option, in order. `page-titles` is currently the last one: it is at ~44 in the signature, and `rookery()` passes it at ~529. The assert is at `rg -n 'page-titles == "title" or page-titles == "path"' core/0.1.1/src` (~174).
- State: `rg -n '_page-titles = state\(' core/0.1.1/src` gives one hit, in state.typ (~291). It is published with `_page-titles.update(page-titles)` (~584 in template.typ).
- Documentation: core has no README. Options are documented in the banner comment above `#let rookery(` in template.typ.

## Steps

1. **State.** In `core/0.1.1/src/state.typ`, next to `_page-titles`, add `#let _footnote-mode = state("rheo-idea-footnote-mode", "vertical")`.
2. **Option.** In `core/0.1.1/src/template.typ`:
   - Add `footnotes: "vertical",` to the `rookery(` parameters, after `page-titles`.
   - Add a matching positional `footnotes` parameter to `_validate-config` after `page-titles`, and pass it at the call site.
   - Validate with an assert in the same style as the `page-titles` one. The message should be something like: `@rookery/core: \`footnotes\` must be "vertical" (a Footnotes block under each idea) or "horizontal" (margin notes beside the text) — got ...`.
   - Publish it with `_footnote-mode.update(footnotes)` next to `_page-titles.update(page-titles)`.
   - Document it in the banner above `#let rookery(`: what each value does, that it is project-wide (last value wins, read with `.final()`), that it only affects HTML, and that the user must leave a right gutter wide enough for the notes.
3. **Margin note element.** In state.typ, next to `_fn-ref`, add `_fn-side(b, n, body)`. It returns:

   ```
   html.elem("span", attrs: (class: _c("sidenote"), id: "fn-" + tag, data-rookery: "sidenote"),
     html.elem("span", attrs: (class: _c("sidenote-number"), data-rookery: "sidenote-number"), str(n)) + [ ] + body)
   ```

   where `tag = str(b) + "-" + str(n)`, as in `_fn-ref`. It has to be a `span`, not a `div`, because it sits inside a `<p>`. The `id` is `fn-{b}-{n}`, the same id the bottom list item carries today, so the marker's existing `href="#fn-{b}-{n}"` still resolves. No backlink is needed.
4. **Branch in `_footnoted`** (bib.typ). Inside the existing `context`, read `let horizontal = _footnote-mode.final() == "horizontal" and _target() == "html"`.
   - If `horizontal`: output `_number-footnotes(body, 1, n => _fn-ref(b, n) + _fn-side(b, n, notes.at(n - 1))).node` and NO `_fn-block-html`.
   - Otherwise: keep the existing two lines unchanged.

   Leave the early `return body` and `_fn-block.step()` as they are. Do not touch any caller: `idea.typ`, `window.typ` and `transclusion.typ` all go through `_footnoted`, so every rendering picks the mode up for free.
5. **CSS.** In `core/0.1.1/src/core.css`, add a section after the footnotes rules (anchor `rg -n '\[data-rookery="fn-ref"\] \{' core/0.1.1/src`, ~1656). Give it one short header comment and no banner dividers (see the repo CLAUDE.md "Comment style"). Rules:
   - Custom properties, documented in the property table at the top of core.css (the `--idea-border-color` row is the format): `--idea-sidenote-width` (default `14rem`) and `--idea-sidenote-gap` (default `2rem`).
   - `[data-rookery="sidenote"]`:
     - `float: right; clear: right; display: block;`
     - `width: max(0px, min(var(--idea-sidenote-width, 14rem), calc(50vw - 50% - var(--idea-sidenote-gap, 2rem) - 1rem)));`
     - `margin-right: calc(-1 * (<that same width> + var(--idea-sidenote-gap, 2rem)));`. Put the width in a local custom property such as `--_w` so it is written once.
     - `margin-top: 0; margin-bottom: .6em;`
     - `font-size: .8em; line-height: 1.35;`
     - `color: var(--idea-muted-color, gray);`. Use whatever muted/secondary token core.css already defines if it has one; check the property table.
     - `border-left: 2px solid var(--idea-border-color, rgba(128,0,255,.12)); padding-left: .5em;`
     - `transition: color .2s, border-color .2s;`

     The clamp `50vw - 50%` assumes the text column is centred in the viewport. `%` here is the width of the float's containing block (the paragraph). Put that in a comment, because it is the rule a reader would otherwise "fix".
   - `[data-rookery="sidenote-number"]`: the accent colour, using the same variable the `fn-ref` marker's link uses (`--idea-link-color` or whatever core.css uses for it), with `font-weight: 600`.
   - Hover coupling in both directions:
     - `[data-rookery="fn-ref"]:hover + [data-rookery="sidenote"], [data-rookery="sidenote"]:hover { color: inherit; border-left-color: <accent>; }`
     - `[data-rookery="fn-ref"]:has(+ [data-rookery="sidenote"]:hover) a { text-decoration: underline; }`
6. **Demo project** `core/0.1.1/demo/sidenotes/`. This is a NEW rheo project. `demo/rheo` keeps the vertical default and must stay untouched.
   - `rheo.toml`: `version = "0.6.2"`, `content_dir = "content"`, `formats = ["html"]`, and `[packages.rookery]` with `path = "../../../.."`. Copy the explanatory comment for that path from `core/0.1.1/demo/rheo/rheo.toml`, shortened to one or two lines.
   - `content/refs.bib`: copy `core/0.1.1/demo/rheo/content/refs.bib` byte for byte. A sibling bird adds citations to this demo later and needs it.
   - `content/index.typ`:
     - `#import "@rookery/core:0.1.1": footnote, idea, rookery, window`
     - `#show: rookery.with(footnotes: "horizontal", bibliography: arguments(bytes(read("refs.bib"))))`
     - One note written as `#idea("margin-note", title: [Margin note])[ … ]`, with three paragraphs (this is the form `demo/rheo/content/index.typ` uses):
       - paragraph 1 has footnote A;
       - paragraph 2 has TWO footnotes on the same line (B and C), which exercises the clear/stacking;
       - paragraph 3 has none.
     - After it, a second note, `#idea("host-note", title: [Host note])[ … ]`, whose body contains `#window(<margin-note>)`. That is the form `demo/rheo/content/index.typ` uses: `#window(<sub-note>)`.
   - `Justfile`: `build`, `clean` and `check: clean build` running `./check.sh`, mirroring `core/0.1.1/demo/rheo/Justfile`, which runs `rheo compile .`.
   - `check.sh`: bash, `set -euo pipefail`, the same `note()`/`fail` helper as `demo/rheo/check.sh`, and `H=build/html`. Make it executable. It asserts on `$H/index.html`, and on the minted page `$H/ideas/margin-note.html` if that exists. Write the assertions as python3 heredoc regexes, like the `footnote numbering` block in `demo/rheo/check.sh` (anchor `numbering is matching by content, not by position`):
     - (a) There are 3 `data-rookery="sidenote"` spans with ids `fn-<b>-1`, `fn-<b>-2`, `fn-<b>-3` on the card rendering.
     - (b) Each `<sup … data-rookery="fn-ref">…</sup>` is IMMEDIATELY followed by its `data-rookery="sidenote"` span.
     - (c) The string `data-rookery="footnotes"` appears NOWHERE in the page.
     - (d) The window rendering carries its own sidenotes with a different block number `<b>`.
     - End by printing `demo/sidenotes OK` when `fail` is 0, and `exit $fail`.
7. **CI.** In `.github/workflows/check.yml`, directly after the step running `cd core/0.1.1/demo/rheo && just check` (anchor `rg -n 'core/0.1.1/demo/rheo && just check$' .github`), add a step `core sidenotes demo compiles and asserts` running `cd core/0.1.1/demo/sidenotes && just check`.

## Non-goals

- Do NOT add JavaScript to core, or any JS positioning or overlap logic.
- Do NOT add a narrow-screen or mobile fallback (tap to expand, inline notes, a media query). Space is the user's responsibility.
- Do NOT touch citations or the References block (`_refs-block`, `_cite-scan`, `_own-cited-keys`). A separate bird moves citations into the margin.
- Do NOT add a per-`#idea` override of the mode.
- Do NOT change `demo/rheo` or its `check.sh`. They must still pass unchanged, because vertical is the default.
- Do NOT change the paged or epub output.

## VERIFY

1. `cd core/0.1.1/demo/rheo && just check` still ends with `demo/rheo OK`. This is the vertical default; `footnote numbering: … 1, 2, 3` must still print.
2. `cd core/0.1.1/demo/sidenotes && just check` ends with `demo/sidenotes OK`.
3. `cd core/0.1.1/demo/rheo && just check-typst` still passes (plain `typst compile`, vertical).
4. A deliberately wrong value fails with the new message. Temporarily set `footnotes: "sideways"` in `demo/sidenotes/content/index.typ` and run `cd core/0.1.1/demo/sidenotes && rheo compile .`. The error must contain `` `footnotes` must be ``. Then revert.
5. `rg -n 'data-rookery="sidenote"' core/0.1.1/src/core.css` finds at least one rule, and `rg -n 'idea-sidenote-width' core/0.1.1/src/core.css` finds both the property-table row and its use.

Visual check for the human after landing (not VERIFY): open `core/0.1.1/demo/sidenotes/build/html/index.html` in a browser at 1440px wide. Each note should sit to the right of the card, level with its marker. B and C should stack rather than overlap. Hovering a marker should highlight its note.