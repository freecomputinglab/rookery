---
id: rookery-align-a-minted-page-s-head-beside-a-c5bb5773
short-id: c5b
title: Align a minted page's head beside a floated gutter
priority: 3
labels:
- fix-minted-head-gutter
deps: []
closed: true
---
Touches: core/0.1.1/src/core.css

## Goal

On a minted note page with a right gutter, the head row (tab with the date, and the title) must end at the text column's right edge. Right now it ends a whole gutter-width short whenever a `gutter` block is floated before it. Example: weeknotes.ohrg.org `/ideas/26w32` at 1600px, where the site's `wrap: gutter.with(sticky: true)` contents panel floats right as the first child of the page, before `[data-rookery="head"]`. Measured there: the text column ends at x=985, but the date and title end at x=625.

## Cause

`[data-rookery="head"] { display: flow-root; }` (`rg -n 'display: flow-root;' core/0.1.1/src/core.css`, under the comment starting "`flow-root`, NOT `block`") makes the head a block formatting context, so it shrinks to sit beside the float: 1152px becomes 792px. Then the split rule `[data-rookery="head"]:has(~ [data-rookery="page-body"]…) { padding-right: calc(var(--idea-right-gutter) * 100%) }` pads it by the gutter again (384px). The `flow-root` exists only to keep a card's LIFTED tab from collapsing its margin out through the card. A minted page's head is not in a card and its tab is not lifted.

## Steps

1. In `core/0.1.1/src/core.css`, directly after the `[data-rookery="head"] { display: flow-root; }` rule, add a rule for the minted page's head, `[data-rookery="head"]:has(~ [data-rookery="page-body"]) { display: block; }`. Give it a comment: a minted page's head has no card and no lifted tab, and as a block it overlaps a floated gutter instead of shrinking beside it, so the split's padding is the only thing narrowing it.

Verified by injecting exactly that rule into the built weeknotes page: the date and title both moved to x=985, and no element's top moved.

## VERIFY

```
cd core/0.1.1/demo/sidenotes && just check
cd ../rheo && just check
cd ../notes && just check
```

All three pass (`geom.sh` already measures a minted page's date and title right edges).