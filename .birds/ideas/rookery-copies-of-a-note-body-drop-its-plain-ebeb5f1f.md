---
id: rookery-copies-of-a-note-body-drop-its-plain-ebeb5f1f
short-id: ebe
title: Copies of a note body drop its plain labels
created-at: 2026-12-26T23:14:15+01:00
priority: 2
labels:
- silos
- feat-body-labels
deps: []
closed: true
closed-at: 2026-12-26T23:22:08+01:00
---
## Goal

Let a note body carry ordinary Typst labels (`= Intro <intro>`, `#figure(..) <fig>`) and references to them (`@intro`), even though core places the body several times in one compile. The canonical placement keeps every label. Every copy rebuilds the labelled nodes without their label. Today that is done only for the markers `#labelled` creates, so a plain label in a body that is also minted or windowed fails the build with "label occurs multiple times".

## Background (checked; read these before editing)

`packages/core/0.2.2` is unreleased. Edit it in place.

- **The canonical placement is the in-situ one**: the body `#idea` places directly, which never goes through `_flatten`. The minted page and every `#window`/`#idea-body` copy go through `_flatten`. See the banner above `#let labelled(name, it)` in `src/transclusion.typ` (`rg -n '^#let labelled\(' packages/core/0.2.2/src`, about line 413). It explains this split and why the walk is a construction-time tree rewrite rather than a `context` decision. Typst's convergence budget, `MAX_ITERS = 5`, rules out the `context` approach. Keep it a tree rewrite.
- **The hook**: `_flatten` ends by calling `_strip-labelled(body)` (`rg -n '_strip-labelled\(body\)' packages/core/0.2.2/src`). `#let _strip-labelled(node)` (`rg -n '^#let _strip-labelled' packages/core/0.2.2/src`, about line 427) walks the `children`/`body`/`child` cases. It drops only figures of kind `_LK-labelled`, and it stops at nested IK/WK figures. In its `body` and `child` cases it rebuilds the node with `_relabel(..., node)`, which re-attaches the node's own label. In the unchanged case it returns `node` as it is, label included.
- **The rebuild helpers** are in `src/pure.typ`: `_relabel` (`rg -n '^#let _relabel' packages/core/0.2.2/src`, about line 675), `_rechild` and `_rebody`. The comment above `_relabel` explains that `.fields()` carries a `label` entry for any labelled content, that no constructor accepts `label`, and that `_rebody`/`_rechild` already remove it from the fields before rebuilding (`fields.remove("label", default: none)`). So rebuilding without calling `_relabel` produces the node with no label.
- **References in copies**: `_flatten` installs `show ref: hyperlink`, so an `@intro` inside a copy resolves against the one surviving label, the canonical placement, and links there. Check the `#let _flatten(body, depth: 1)` header comment for how refs behave on minted pages before you rely on this.
- **Tests that pin current behaviour**: `test/units.typ` imports `_strip-labelled` and asserts it is the identity on label-free content (`rg -n '_strip-labelled\(c\), c' packages/core/0.2.2/test`). `test/positional.typ` holds positional-element fixtures that must survive untouched. `demo/rheo/content/labelled.typ` plus check item 36 in `demo/rheo/check.sh` (`rg -n '^# 36\.' packages/core/0.2.2/demo/rheo/check.sh`) pin `#labelled`: `id="lbl-eg"` appears exactly once, and the minted page links `../labelled.html#lbl-eg`.

Touches: packages/core/0.2.2/src/transclusion.typ, packages/core/0.2.2/test/units.typ, packages/core/0.2.2/demo/rheo/content/labelled.typ, packages/core/0.2.2/demo/rheo/check.sh, packages/core/0.2.2/readme.md

## Steps

1. In `_strip-labelled`, a labelled node, of any element type, reached inside a copy is rebuilt without its label. In each of the `children`/`body`/`child` cases, use the rebuilt node without `_relabel` when `node.has("label")`, and keep `_relabel` otherwise. Also handle a labelled node whose contents did not change: today it returns `node` unchanged, label included. Rebuild it through the matching helper so the label goes. A labelled leaf with no `children`/`body`/`child` must lose its label too. If no helper can rebuild one, report which element type it is rather than guessing. Keep the IK/WK stop, and keep dropping `_LK-labelled` figures.
2. Update the comment above `_strip-labelled` and the `labelled` banner so they describe the new rule: copies drop every label, and `labelled` remains the way to label content that has no element to hang a label on. Follow the repo's comment style: present tense, no history.
3. In `test/units.typ`, next to the existing `_strip-labelled` identity test, add assertions that `_strip-labelled([= Intro <intro>])` and `_strip-labelled(strong[Hi] + [<x>])` (or a form that attaches the label to the strong) have no `label` anywhere in their result. Write a small recursive `has-label` helper in the test for this. Keep the identity test passing.
4. In `demo/rheo/content/labelled.typ`, add a plain-labelled heading inside `labelled-note`'s body, for example `= Plain anchor <plain-eg>`, plus a reference to it (`@plain-eg`) in the same body. The file already windows that note.
5. In `demo/rheo/check.sh`, beside item 36, assert that `id="plain-eg"` occurs exactly once across `$H` (in `labelled.html`), and that the build did not fail. Mirror item 36's style.
6. In `readme.md`, find where `#labelled` is documented (`rg -n 'labelled' packages/core/0.2.2/readme.md`). Say that plain labels inside a body are allowed: they belong to the in-situ placement, and copies drop them.

## Non-goals

- Do NOT make the minted page the label's owner, and do not add any `context`-based decision.
- Do NOT remove `#labelled` or change its output.
- Do NOT touch `example-rfd/`. A separate bird restores its anchors.

## Done when

`cd packages/core/0.2.2 && just test` ends `units OK`, `sh test/panics.sh` exits 0, and `just check` in `demo/rheo` ends `demo/rheo OK`.