---
id: rookery-honour-display-bibliography-on-a-group-0fc4aa17
short-id: '0'
title: 'Honour display-bibliography on a group #window'
priority: 3
labels:
- feat-horizontal-footnotes
deps:
- blocked-by:rookery-add-a-display-bibliography-flag-23f9b155
closed: true
---
Touches: core/0.1.1/src/window.typ, core/0.1.1/src/transclusion.typ, core/0.1.1/src/core.css, core/0.1.1/demo/sidenotes/content/index.typ, core/0.1.1/demo/sidenotes/check.sh, core/0.1.1/demo/rheo/content/index.typ, core/0.1.1/demo/rheo/check.sh

## Goal

`#window(..)` can render several ideas at once: named ones, `tagged:`, `filter:`. Make it honour `display-bibliography` (the flag added by the prerequisite bird "Add a display-bibliography flag") as a GROUP setting. Every path below is relative to the repo root `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

- `auto` (the default): unchanged. Each rendered window carries its own References block after its body, as today.
- `true`: no per-window References blocks. ONE References block after the LAST rendered window lists every work cited across all the rendered windows, de-duplicated.
- `false`: the same single combined block is emitted but carries `data-rookery-bibliography="off"`, and CSS hides it.

  It must still be EMITTED. Typst assigns a citation to the next bibliography that follows it, and in html a citation with none following falls back to the nearest PRECEDING one, which would put the entry on an unrelated page's block. That behaviour was measured when core's minted-page References were added.

This changes element structure, but only through the `#window` call's own PARAMETER, a value known lexically at the call site. It never goes through state or the footnote/citation modes. That is what keeps it free of convergence cost; do not route it through state.

## What exists (researched; anchors run from core/0.1.1)

- **window.typ.** `#let window(` (~63) resolves its selection into `full-ids` (~333: `named + tagged`, optionally sorted) and loops over it.
  - Per id: an exhausted budget (`if d <= 0`) renders a bare link row and `continue`s. These rows cite nothing.
  - Otherwise it computes `let body = _body-at(rec, depth: unfurl)` and `let split = _truncate-split(body, limit)`, then emits `_bracket(figure(kind: WK, …, [#marker#_window-content(id, rec, split.shown, folded, display, foldable: …, reserve-title: …, windows-claim: d > 1, rest: split.rest)]), WK)` (~401).
  - The flag is `display-bibliography`. The prerequisite bird declares it on `#window` for parity, not honoured yet; it resolves into the `display` dict under key `"bibliography"`, via `_resolve-display`.
- **transclusion.typ.** `#let _window-content(id, rec, shown, folded, display, foldable: true, reserve-title: true, windows-claim: false, rest: none)` (~101) emits each window's References itself:
  - `_refs-block(_own-cited-keys(shown, windows-claim: windows-claim))` (~287);
  - `_refs-block(_own-cited-keys(shown + parbreak() + rest, windows-claim: windows-claim))` (~297), the folded/unfolded variant;
  - the paged branch (~321).
- **bib.typ.**
  - `#let _refs-block(keys, id: none)` emits `<div class="idea-references" data-rookery="references">` around `_bib-call([References])` on html/epub (a bare bibliography on paged), and nothing when `keys` is empty.
  - `_own-cited-keys(body, windows-claim:)` returns this body's claimable keys.
  - Typst partitions citations POSITIONALLY: a block after all the windows claims every citation before it that no earlier bibliography claimed. So suppressing the per-window blocks and emitting one at the end is enough for the combined block to list them all.
- **core.css.** Windows always render vertically, and their References show. There is a `[data-rookery-bibliography="off"]` hide rule for cards (from the prerequisite bird); extend it to the combined block.
- **Demos.**
  - `core/0.1.1/demo/sidenotes/content/index.typ`: `host-note` holds `#window(<margin-note>)`, and `margin-note` cites `@knuth1984`.
  - `core/0.1.1/demo/rheo/content/index.typ` has vertical ideas with citations (`@knuth1984`, `@lamport1994`).

## Steps

1. Give `_window-content` a named parameter `refs: true`. When it is `false`, emit none of its `_refs-block` calls, in every branch.
2. In `#window`'s loop, if the resolved `display.at("bibliography")` is `auto`, keep today's behaviour exactly. Otherwise:
   - pass `refs: false`;
   - accumulate each rendered window's keys with the same call `_window-content` used, i.e. `_own-cited-keys(split.shown, windows-claim: d > 1)`, adding `+ parbreak() + split.rest` when it is not `none`, matching the variant `_window-content` would have used;
   - after the loop, emit ONE `_refs-block(keys.dedup())` if any window rendered.

   On html, wrap it so it can carry `data-rookery-bibliography: "on"` / `"off"` (the bool flag). The simplest way is to give `_refs-block` an optional `attrs:` parameter merged into its div. The wrapper must be its own element after the last window's figure, NOT inside any window.
3. **CSS.** `[data-rookery="references"][data-rookery-bibliography="off"] { display: none; }` if the prerequisite bird's rule does not already match it. A combined `"on"` block is visible in every mode.
4. **Demos.**
   - In `demo/rheo/content/index.typ` (vertical), add a `#window(<root-note>, <plain-note>, display-bibliography: true)`, or two ideas known to cite different works (check which do; `root-note` cites `@knuth1984`).
   - In `demo/sidenotes`, add a `#window(<margin-note>, <with-bib>, display-bibliography: false)`, using ideas the prerequisite bird added.
5. **Assertions.**
   - `demo/rheo/check.sh`: in that group, no `data-rookery="references"` sits inside any `data-rookery="window"` of the group. Exactly one References div follows the last window of the group and contains both cited works' entries.
   - `demo/sidenotes/check.sh`: the combined block exists with `data-rookery-bibliography="off"`, and there are no per-window blocks in that group.

## Non-goals

- No change for `auto`.
- Do not change single-window rendering beyond passing `refs:`.
- No state reads.
- Do not touch footnotes: each window keeps its own Footnotes block.

## VERIFY

1. `cd core/0.1.1/demo/rheo && just check` passes.
2. `cd core/0.1.1/demo/rheo && just check-typst` passes. Point `TYPST_PACKAGE_PATH` at a scratch dir holding `rookery/core/0.1.1 -> <flight>/core/0.1.1`, and do not touch ~/.cache.
3. `cd core/0.1.1/demo/sidenotes && just check` passes.
4. `rg -n 'refs: true' core/0.1.1/src/transclusion.typ` finds the new parameter.