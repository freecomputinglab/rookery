---
id: rookery-anchor-ids-0ddf2323
short-id: 0d
title: anchor ids
created-at: 2026-12-07T17:15:16+01:00
priority: 3
labels:
- feat-anchor-ids
deps: []
closed: true
closed-at: 2026-12-08T20:36:10+01:00
---
## Problem

Every in-document link to a note in HTML output points at a generated fragment such as `#loc-62` instead of the note's own name. A link to `#idea("concept-sigil")[...]` should read `#concept-sigil`, so URLs are readable and stable across rebuilds.

Cause (researched, Typst 0.15.1 / typst-html 0.15.0): Typst gives a link target an HTML id in `create_link_anchors` (`typst-html` `src/link.rs`). It reuses an `id` attribute the target's first HTML element already has; otherwise it calls `AnchorGenerator::identify` (`typst-library` `src/model/link.rs`), which uses the element's Typst label as the id only when `can_use_label_as_id` holds: letters, digits, `-`, `_` only, not starting with a digit or `-`. A note's label is `idea:<name>`, and the `:` fails that test, so Typst falls back to `loc-N`. Because the anchor figure renders nothing (`show ...: none`), Typst also inserts an empty `<span id="loc-N">` to carry the id.

Fix (verified in a minimal rheo 0.6.4 project): in HTML, render the hidden anchor figure as an empty block element that already carries the note's bare name as its `id`. Typst then reuses that id, and both `#link(<idea:x>)` and `@idea:x` come out as `href="#x"`. It must be a BLOCK element (`div`): an inline `span` is wrapped by Typst in a `<p>`, and the `<p>` becomes the first element and is given `loc-N` instead.

Touches: core/0.1.1/src/idea.typ, core/0.1.1/demo/rheo/check.sh

## Locate

1. The anchor. Anchor (one hit, `core/0.1.1/src/idea.typ`, about line 529):
   ```
   rg -n 'show figure.where\(kind: "rheo-idea-anchor"\): none' /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1/src
   ```
   Landmark: the block commented "Hidden referenceable anchor" inside `#let idea(`, followed by the line `[#figure([], kind: "rheo-idea-anchor", supplement: none)#label(id)]`. `id` there is the full label text (`idea:<name>`); `_norm(id)` (from `pure.typ`, already imported in `idea.typ`) gives the bare name.
2. The demo checks that assume `loc-N`. Anchor (`core/0.1.1/demo/rheo/check.sh`):
   ```
   rg -n 'loc-' /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1/demo/rheo/check.sh
   ```
   Expected hits: the `idea-outline-row"><a href="[^"]*#loc-` grep (about line 160, inside the ideas/index.html checks) and the `#loc-\d+` regex (about line 495, the `relations.html` "Tagged phd outline" check) with its explanatory comment above it.

If an anchor misses, widen the `rg` to `/home/lox/code/_tangled/fcl.ohrg.org/rookery/core`; if still missing, stop and report.

## Steps

1. Replace the `show figure.where(kind: "rheo-idea-anchor"): none` rule with one that renders, in HTML only, an empty div carrying the bare name, and nothing otherwise:
   ```typst
   show figure.where(kind: "rheo-idea-anchor"): it => if target() == "html" {
     html.elem("div", attrs: (id: _norm(id)))
   } else { none }
   ```
   Keep the labelled figure line unchanged: `hyperlink.typ` recognises anchors by `e.kind == "rheo-idea-anchor"` and must keep working. Update the comment above the block ("it exports as <span id=\"loc-N\">") to say it now exports as `<div id="<name>">` and why a div (the `<p>` wrapping above).
2. Do NOT change the heading's own `id` (`attrs: (id: id, ...)` on the `html.elem("h" + ...)`, which is `idea:<name>`); two elements may not share an id, and the heading keeps its existing one.
3. Update `demo/rheo/check.sh`: in the `idea-outline-row` grep, the vertebra-anchor test can no longer key on `#loc-`; change it to detect an in-page fragment link (`href="#`) in an outline row instead, keeping its intent ("a row links at a vertebra anchor, not at a minted page"). In the `relations.html` regex, replace `#loc-\d+` with the note's name fragment (`#pinned` if that note's name is `pinned`; read the demo's source for the `Pinned` note to get its name, `rg -n 'Pinned' /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1/demo/rheo`) and rewrite the comment above it, which explains why `loc-N` was matched loosely.

## Non-goals

- Do not rename the `idea:` label prefix or change how notes are referenced.
- Do not touch `core/0.1.0`.
- Do not change paged (PDF) output; the rule returns `none` there as before.

## VERIFY

1. `cd /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1 && just test` passes.
2. `cd /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1/demo/rheo && just check` passes (needs `rheo` on PATH; if it is not, say so).
3. In that demo's built HTML, `rg -c 'href="#loc-' build/html` reports no file whose in-page links to notes still use `loc-` (footnote and bibliography links may legitimately keep generated ids; report any remaining `#loc-` hits and what they point at rather than chasing them).