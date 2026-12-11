---
id: rookery-display-anchor-334f14af
short-id: '33'
title: display anchor
created-at: 2026-12-07T17:15:16+01:00
priority: 3
labels:
- feat-display-anchor
deps:
- blocked-by:rookery-anchor-ids-0ddf2323
closed: true
closed-at: 2026-12-08T20:37:35+01:00
---
## Goal

Add a document-wide option that shows each note's name, greyed and in angle brackets, right after the title in the note's HTML heading, at body-text size:

```html
<h3 id="idea:concept-sigil" class="idea" data-rookery="idea"><span class="idea-title" data-rookery="title">§4.1 Sigils</span> <span class="idea-anchor" data-rookery="anchor">&lt;concept-sigil&gt;</span></h3>
```

It is off by default. It is turned on either by `#show: rookery.with(display-anchor: true)` or, from code that runs BEFORE `rookery.with` (a rheo prelude), by updating the state directly: `#state("rheo-idea-show-anchor").update(true)`. The second route is why this option must not be reset by `rookery.with` when it is not passed: bower (`/home/lox/code/_fcl/bower`) generates `#show: rookery.with(...)` on every page and will set this from a prelude that runs earlier in the same page.

Touches: core/0.1.1/src/state.typ, core/0.1.1/src/template.typ, core/0.1.1/src/idea.typ, core/0.1.1/src/core.css, core/0.1.1/test/display-anchor.typ, core/0.1.1/Justfile

## Design (decided)

- A STANDALONE state, not a new key in the `display-*` machinery (`_resolve-display`, `_display-final`, the `display:` dictionary). Every key in that machinery is updated unconditionally by `rookery.with` (e.g. `_display-title.update(display.title)`), which would overwrite a prelude's setting. So:
  `#let _display-anchor = state("rheo-idea-show-anchor", false)` in `state.typ`, next to `_display-title`.
- `rookery(...)` gains `display-anchor: auto`. It must be `auto` or a bool (assert like `display-title`'s check, message `@rookery/core: \`display-anchor\` must be a boolean or auto — got ...`). It updates `_display-anchor` ONLY when it is a bool; `auto` leaves the state as it is.
- No per-note `display-anchor` on `#idea`; no `#window` support; transcluded headings (`transclusion.typ`) are not changed.
- HTML only. The paged heading (`if title != none { heading(depth: level, title) }`) is NOT changed: putting the name inside a paged `heading` would leak it into the PDF outline and bookmarks.
- The text shown is the note's bare name, `_norm(id)` (`id` is `idea:<name>`), wrapped as `<` name `>`, preceded by one space. Shown for every note when on, titled or not; when `title == none` the heading has no title span, and the anchor span is still shown on its own.
- Styling in `core.css`: `[data-rookery="anchor"]` gets `color` grey (follow the permalink rule's grey, see Locate 5), `font-size: 1rem` (body size, not the heading's), `font-weight: normal`, `white-space: nowrap`.

## Locate

1. State. `rg -n '#let _display-title = state' /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1/src` — one hit, `state.typ` about line 252, under a comment block explaining it. Add the new state after it, with its own short comment saying why it is outside the display machinery (the prelude reason above).
2. Template parameter. `rg -n 'display-title: auto,' /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1/src/template.typ` — the hit inside `#let rookery(` (about line 626). Its type check: `rg -n 'type\(display-title\) == bool' /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1/src` (about line 200). Its state update: `rg -n '_display-title.update\(display.title\)' /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1/src` (about line 785). Make sure `_display-anchor` is imported into `template.typ` the same way `_display-title` is (check that file's `#import "state.typ": ...` line).
3. HTML heading. `rg -n 'data-rookery: "title"\), title\)' /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1/src/idea.typ` — one hit, about line 600, the title span inside `html.elem("h" + str(level + 1), ...)`. This code is inside the `#context { ... }` block that begins just after `#metadata((body: body, ...` (about line 357), so `_display-anchor.get()` can be called there directly. Import `_display-anchor` into `idea.typ` the way the other state variables are imported.
4. Paged heading, for reference only (do not edit): `rg -n 'heading\(depth: level, title\)' /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1/src/idea.typ`.
5. CSS. `rg -n 'The permalink, on the tab above' /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1/src/core.css` — the comment heading the permalink rule (about line 126); reuse its grey and put the new rule after that rule, with a one-sentence comment.
6. Tests. `core/0.1.1/Justfile` recipe `test:` compiles fixtures under `test/` with `typst compile --features html --root . --format html test/<name>.typ /dev/null`. Read `test/styled.typ` for how a fixture imports the package.

If an anchor misses, widen the `rg` to `/home/lox/code/_tangled/fcl.ohrg.org/rookery/core`; if still missing, stop and report.

## Steps

1. Add `_display-anchor` to `state.typ`.
2. Add `display-anchor: auto` to `rookery(...)`, its assertion, and the conditional update (`if type(display-anchor) == bool { _display-anchor.update(display-anchor) }`, placed beside the other updates).
3. In `idea.typ`, change the heading's content to the title span (as now, when there is a title) followed, when `_display-anchor.get()` is true, by `[ ]` and `html.elem("span", attrs: (class: _c("anchor"), data-rookery: "anchor"), "<" + _norm(id) + ">")`. Keep the heading `[]` (empty) when there is neither a title nor the anchor, as now.
4. Add the CSS rule.
5. Add `test/display-anchor.typ`: a fixture that sets `#state("rheo-idea-show-anchor").update(true)` BEFORE `#show: rookery.with(...)` (proving `rookery.with` without the flag does not reset it), defines one titled and one untitled note, and compiles. Add its compile line to the `test:` recipe (`--format html`, output `/dev/null`).

## Non-goals

- Do not change the paged/PDF heading or `transclusion.typ`.
- Do not add the flag to `#idea`, `#window` or the `display:` dictionary.
- Do not change the heading's `id` or the anchor figure (a separate bird changes the anchor figure; this one must not touch it).
- Do not touch `core/0.1.0`.

## VERIFY

1. `cd /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1 && just test` passes.
2. `cd /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1 && typst compile --features html --root . --format html test/display-anchor.typ /tmp/display-anchor.html && rg -c 'data-rookery="anchor"' /tmp/display-anchor.html` prints `2` (one per note in the fixture).
3. The same compile with the state update line removed from a copy of the fixture prints no `data-rookery="anchor"` hit (off by default).