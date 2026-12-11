---
id: rookery-add-a-display-bibliography-flag-23f9b155
short-id: '23'
title: Add a display-bibliography flag
priority: 3
labels:
- feat-horizontal-footnotes
deps:
- blocked-by:rookery-separate-citation-and-footnote-margin-d78d26a0
closed: true
---
Touches: core/0.1.1/src/pure.typ, core/0.1.1/src/state.typ, core/0.1.1/src/idea.typ, core/0.1.1/src/window.typ, core/0.1.1/src/ideate.typ, core/0.1.1/src/template.typ, core/0.1.1/.marrow.typ, core/0.1.1/src/core.css, core/0.1.1/demo/sidenotes/content/index.typ, core/0.1.1/demo/sidenotes/check.sh, core/0.1.1/demo/sidenotes/geom.sh

## Goal

A new display flag, `display-bibliography: auto | true | false`, on `#idea` (and `#ideate`), and a project default on `rookery()`. It controls whether an idea's own References block is VISIBLE. Every path below is relative to the repo root `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

- `auto` (the default): References show exactly when citations are vertical (`data-rookery-citations="vertical"` on the page's mode marker), which is today's behaviour.
- `true`: References show even when citations are in the margin, so a reader gets both.
- `false`: References are hidden even in vertical mode.

**THE HARD CONSTRAINT:** Typst's html output must not change STRUCTURE with any mode or flag. The References div is already always emitted, and CSS decides. This flag becomes an ATTRIBUTE on the card, exactly like `display-right-gutter`'s `data-rookery-gutter`. A mode-dependent change in element structure costs convergence passes, which breaks large projects at Typst's 5-pass cap.

## What exists (researched)

- **The model to copy exactly is `display-right-gutter`.** List every site with `rg -n 'right-gutter' core/0.1.1/src core/0.1.1/.marrow.typ`. The sites are:
  - `_DISPLAY-KEYS` in pure.typ;
  - `_display-right-gutter = state(` in state.typ (~252), registered in `_DISPLAY-STATES` (~267);
  - in template.typ: the `rookery(` param `display-right-gutter: auto`, its `_validate-config` assert, the display dict at ~559, its exclusion from the auto→bool collapse (~578), and its update (~672);
  - in idea.typ: the `display-right-gutter` param, the enumerated-flags message strings in idea.typ and window.typ (the ones ending `and display-title.`), and the `gutter-attrs` build (`rg -n 'gutter-attrs' core/0.1.1/src/idea.typ`);
  - window.typ declares the flag and does not honour it;
  - ideate.typ forwards it;
  - `.marrow.typ` emits `data-rookery-gutter` on the `data-rookery="page-body"` element from `rec.display.at("right-gutter")`, falling back to `_display-right-gutter.final()`.
- **`bibliography`'s `auto` is a real outcome, like `right-gutter`'s** ("follow the citations mode"). So it must stay `auto` through the document-level collapse, just as `right-gutter` does.
- **core.css.** The References visibility rules for an own card: `rg -n 'data-rookery="references"' core/0.1.1/src/core.css`. After the prerequisite bird "Separate citation and footnote margin modes", the own card's References hide under `[data-rookery-citations="horizontal"]`.
- **Demo.** `core/0.1.1/demo/sidenotes`: `index.typ` has the `margin-note` idea, which cites `@knuth1984`. `just check` runs check.sh and geom.sh.

## Steps

1. Add the `bibliography` display key and the `display-bibliography` flag everywhere `right-gutter` / `display-right-gutter` appears, with the same resolution semantics (auto survives). On the box, emit `data-rookery-bibliography: "on"` / `"off"` only for a bool. In `.marrow.typ`, emit the same attribute on the page body, resolved the same way.
2. **CSS.** A card or page body with `[data-rookery-bibliography="on"]` shows its References div in every mode. With `"off"`, it hides it in every mode. With no attribute, the current mode rule applies. Windows are unaffected: they don't honour the flag, and their References still show.
3. **Docs.** Document the flag in the banner above `#let rookery(`, next to `display-right-gutter`, and in `#idea`'s own flag comments, as `right-gutter`'s are.
4. **Demo.** In `index.typ`, add an idea `with-bib`: a citation, `display-bibliography: true`. Add an idea `no-bib`: a citation, `display-bibliography: false`.
5. **Assertions.**
   - `check.sh`: the two cards carry `data-rookery-bibliography="on"` and `"off"`; `margin-note` carries neither.
   - `geom.sh`, on `index.html` (citations horizontal):
     - `with-bib`'s References div computes a non-`none` display;
     - `no-bib`'s and `margin-note`'s compute `none`;
     - `with-bib`'s citation margin note still shows.

## Non-goals

- No JavaScript.
- No structural change to Typst output.
- `#window` declares the flag but does not honour it yet. The bird "Honour display-bibliography on a group #window" does that, on top of this one.
- Do not touch `@rheo/contents-panel`: its hidden-heading rows are a separate rheo-packages bird.

## VERIFY

1. `cd core/0.1.1/demo/sidenotes && just check` passes.
2. `cd core/0.1.1/demo/rheo && just check` passes.
3. `cd core/0.1.1/demo/rheo && just check-typst` passes (same `TYPST_PACKAGE_PATH` scratch recipe; no ~/.cache changes).
4. `rg -n 'display-bibliography' core/0.1.1/src/idea.typ core/0.1.1/src/window.typ core/0.1.1/src/template.typ` hits all three files.