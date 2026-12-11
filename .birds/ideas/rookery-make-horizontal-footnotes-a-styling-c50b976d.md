---
id: rookery-make-horizontal-footnotes-a-styling-c50b976d
short-id: c5
title: Make horizontal footnotes a styling-only switch
priority: 4
labels:
- feat-horizontal-footnotes
deps: []
closed: true
---
Touches: core/0.1.1/src/bib.typ, core/0.1.1/src/state.typ, core/0.1.1/src/transclusion.typ, core/0.1.1/src/window.typ, core/0.1.1/src/gutter.typ, core/0.1.1/src/idea.typ, core/0.1.1/src/template.typ, core/0.1.1/.marrow.typ, core/0.1.1/src/core.css, core/0.1.1/demo/sidenotes/check.sh, core/0.1.1/demo/sidenotes/geom.sh, core/0.1.1/demo/rheo/check.sh

## Goal

Make `@rookery/core`'s `footnotes: "vertical" | "horizontal"` a STYLING-ONLY switch. On the html target, Typst emits the same elements in both modes, and CSS decides whether an idea shows margin notes or bottom blocks. Every path below is relative to the repo root `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

**Why.** Today horizontal mode changes Typst's output through introspection:

- it reads `_footnote-mode.final()`, `_in-window.get()` and `_in-sidenote.get()` inside `context`;
- it wraps every margin note in `_in-sidenote.update(true/false)`;
- it drops the bottom Footnotes block;
- it hides the References block conditionally.

Each of these changes what Typst lays out between convergence passes. On a large project (the waterline main site, which already needs exactly Typst's maximum of 5 passes in vertical mode), turning horizontal on fails with `document did not converge within five attempts` / `failed to determine link anchor`.

The fix was prototyped on that site before filing. With the html output fixed as "marker + inline margin note + bottom Footnotes block + margin citation span, always, with no state reads or updates", the site converged in 5 passes again. Keeping the bottom block alone was NOT enough while the state reads remained. Both halves are needed.

## Target html shape (the same in both modes; paged and epub stay as vertical today)

- Each footnote marker `<sup data-rookery="fn-ref" id="fnref-B-N"><a href="#fn-B-N">N</a></sup>` is immediately followed by `<span class="idea-sidenote" id="sn-B-N" data-rookery="sidenote">`.
  - The id prefix changes from `fn-` to `sn-`, because the bottom block's `<li>` keeps `id="fn-B-N"` and ids must stay unique.
  - Inside it are the number span and the body.
- The bottom `data-rookery="footnotes"` block is ALWAYS emitted after the body, exactly as vertical mode emits it today.
- Each citation (form not `"full"` / `none`) is followed by `<span data-rookery="sidenote" data-rookery-cite="cite">` holding `cite(key, form: "full")`. This happens whenever the target is html, in both modes.
- The `data-rookery="references"` div is always emitted, with NO `hidden` attribute.
- A `#gutter(..)` block is always the floated `<div data-rookery="gutter">` on html.
- **Page mode marker.** On html, `rookery()` emits one element at the top of each page: `<div data-rookery="mode" data-rookery-footnotes="vertical|horizontal" hidden>`. The value comes straight from its `footnotes:` PARAMETER, not from state.

  `.marrow.typ`'s minted pages never call `rookery()`, so they emit the same marker once at page top from `context _footnote-mode.final()`. That read changes only an attribute value, never the element structure, and it is the ONE remaining read of the mode.

## What exists (researched; anchors run from core/0.1.1 as of filing)

- **bib.typ**
  - `#let _refs-block(keys, id: none, horizontal: auto)` (~124) reads `_footnote-mode.final() == "horizontal" and _in-window.get() == 0` (~131) and adds `hidden`.
  - `#let _margin-cite(it)` (~190) checks `if _in-sidenote.get() or _in-window.get() > 0` (~195) inside a `context`.
  - `#let _footnoted(body, horizontal: auto)` (~240) reads `_footnote-mode.final()` (~242). The no-notes path returns `context { if mode-horizontal and _in-window.get() == 0 and _target() == "html" { show cite: _margin-cite; body } else { body } }` (~263). The numbered path computes `let horizontal = mode-horizontal and _in-window.get() == 0 and _target() == "html"` (~278), then emits EITHER `_fn-ref + _fn-side` OR `_fn-ref` + `_fn-block-html`.
- **state.typ**
  - `_footnote-mode = state(` (~308);
  - `_in-sidenote = state(` (~505) and `_in-window = state(` (~517);
  - `#let _fn-side(b, n, body)` (~522) carries `id: "fn-" + tag` and wraps its body in `_in-sidenote.update(true)` … `_in-sidenote.update(false)` (~531, ~533);
  - `#let _fn-block-html(notes, b)`.
- **`_in-window.update(n => n + 1)` / `(n => n - 1)` sites:** transclusion.typ ~250, ~305 and ~331-333; window.typ ~516-525. gutter.typ reads `_in-window.get() == 0` (~23).
- **idea.typ.** The `data-rookery-gutter` attribute is `"on"`/`"off"` from `display-right-gutter`. `rg -n 'gutter-attrs' src/idea.typ` shows the build of that attribute, and `rg -n 'horizontal: false' src/idea.typ` shows the calls passing `horizontal: false` to `_footnoted`/`_refs-block` when the flag is false.
- **template.typ.** `_footnote-mode.update(footnotes)` (~663). The per-page `<style>` emission is a `context { if _target() == "html" or _target() == "epub" { … html.elem(` block (~710, after the "TWO BLOCKS, ONE `<style>`" comment). Emit the marker next to it, but as a plain `if _target() == "html"`: it needs no `context` for the value, only for `_target()`, which is not introspection-heavy.
- **.marrow.typ** (core/0.1.1/.marrow.typ, the minted-page template) emits its own `html.elem("style", rules)` (~141). Put the marker near there.
- **core.css.** The margin-note, split and gutter rules come from the earlier birds: `rg -n 'data-rookery="sidenote"|data-rookery="gutter"|data-rookery-gutter|--_g|--_inset' src/core.css`.
- **Consumers.** Windows render as `[data-rookery="window"]`. `@rookery/search`'s preview pane wraps an extracted note in `<div data-rookery="window" data-rookery-plain="plain">`, so window-scoped CSS covers previews as well. That package's `verticalizeNotes` is removed by a separate bird that depends on this one; do not touch search here.
- **Demos.**
  - `demo/sidenotes`: `just check` runs `check.sh` and `geom.sh`, with headless-Chromium geometry through a `measure()` helper. The project uses `footnotes: "horizontal"` via `content/lib.typ`'s `demo()`, and has `content/index.typ` and `content/blocks.typ`.
  - `demo/rheo` is vertical.

## Steps

1. **Typst: remove every mode/window/sidenote introspection from the html output path.**
   - `_footnoted` always does, on html: `show cite: _margin-cite`; then `_number-footnotes(body, 1, n => _fn-ref(b, n) + _fn-side(b, n, notes.at(n - 1))).node`; then `_fn-block-html(notes, b)`. The no-notes path on html is `{ show cite: _margin-cite; body }`, with no `context` needed for the mode.
   - On paged/epub, keep exactly today's vertical output.
   - Drop the `horizontal:` parameter from `_footnoted` and `_refs-block`, and from their idea.typ call sites. `display-right-gutter: false` is now pure CSS through `data-rookery-gutter="off"`.
   - `_margin-cite` emits its span unconditionally on html, with no `context`.
   - `_refs-block` never sets `hidden`.
   - `_fn-side` uses id `"sn-" + tag` and contains no state updates.
   - Delete `_in-sidenote` and `_in-window`, and every update and read of them. That covers the transclusion.typ and window.typ wrappers, whose surrounding structure must be restored to what it was without the updates, and gutter.typ's check.
   - Keep `_footnote-mode` (state.typ, template.typ): it now feeds only `.marrow.typ`'s marker.
2. **Marker.** In template.typ's `rookery()`, emit `html.elem("div", attrs: (data-rookery: "mode", data-rookery-footnotes: footnotes, hidden: "hidden"))` on html, straight from the parameter. In `.marrow.typ`, emit the same element with `context _footnote-mode.final()` as the value.
3. **CSS** in core/0.1.1/src/core.css. Let H stand for `:root:has([data-rookery="mode"][data-rookery-footnotes="horizontal"])`. Rewrite the margin-note section so that:
   - By default (vertical): `[data-rookery="sidenote"] { display: none; }`, and blocks show as today.
   - Under H, on an OWN card (a `[data-rookery="box"]` not inside a `[data-rookery="window"]`, and not `[data-rookery-gutter="off"]`):
     - sidenotes use the existing float/`--_g` rules;
     - the card's own `[data-rookery="footnotes"]` and `[data-rookery="references"]` are `display: none`;
     - the split rule (`:has([data-rookery="sidenote"])`) applies ONLY under H. `data-rookery-gutter="on"` still splits regardless of mode.
   - Inside any `[data-rookery="window"]`, under any mode: sidenotes `display: none`; blocks show; `[data-rookery="gutter"]` is `float: none; width: auto; margin: 0; position: static;`.
   - `[data-rookery="sidenote"] [data-rookery-cite] { display: none; }`, so a citation inside a footnote's margin note stays inline rather than getting a margin note of its own.
   - A card with `data-rookery-gutter="off"` under H: sidenotes hidden, blocks shown.

   Write selectors so a nested `[data-rookery="box"]` inside an own card inherits the own-card treatment and does not show its own blocks. Comment, once, the reason the whole mode lives in CSS: Typst output must not depend on the mode, because every introspected difference costs convergence passes on large projects. This is a constraint a reader would otherwise "optimise" away, so it earns a short comment in the file header or the section header. Follow the repo CLAUDE.md "Comment style".
4. **Demo assertions.**
   - `demo/sidenotes/check.sh`:
     - every card now carries both the sidenotes and a Footnotes block;
     - the References div has no `hidden`;
     - sidenote ids are `sn-*`, and block item ids are `fn-*`;
     - there is exactly one `data-rookery="mode"` marker per page, with `data-rookery-footnotes="horizontal"`.
   - `demo/sidenotes/geom.sh`: use `getComputedStyle(el).display`, and keep the existing geometry assertions. Assert that:
     - on `margin-note`'s own card the Footnotes block and References div compute to `none`;
     - inside `host-note`'s window, sidenotes compute to `none` and the Footnotes block does not;
     - on `no-gutter`, sidenotes are `none` and the block shows.
   - `demo/rheo/check.sh` (vertical): add one assertion that its pages carry a `data-rookery-footnotes="vertical"` marker. Adjust any existing assertion broken by the sidenote spans that are now present (they are hidden by CSS), and say which ones in your report.

## Non-goals

- No JavaScript.
- Do not touch `@rookery/search`.
- Do not change the paged/epub output.
- Do not change footnote numbering or `_fn-block` counting.
- Do not remove `display-right-gutter` or `right-gutter`.

## VERIFY

1. `cd core/0.1.1/demo/sidenotes && just check` passes, with both the check.sh and geom.sh OK lines.
2. `cd core/0.1.1/demo/rheo && just check` passes.
3. `cd core/0.1.1/demo/rheo && just check-typst` passes. `~/.cache/typst/packages/rookery/core/0.1.1` symlinks the MAIN checkout, so run it with `TYPST_PACKAGE_PATH` pointed at a scratch dir holding `rookery/core/0.1.1 -> <flight>/core/0.1.1`.
4. `rg -n '_in-window|_in-sidenote' core/0.1.1/src core/0.1.1/.marrow.typ` finds nothing, and `rg -n '_footnote-mode.final' core/0.1.1/src core/0.1.1/.marrow.typ` finds only the `.marrow.typ` marker.

Human or orchestrator follow-up after landing (not VERIFY; it needs a second project): move rookery's `dev` onto the landing, then compile the waterline main site with `footnotes: "horizontal"` and `--iterations`. It must converge in 5 passes or fewer.