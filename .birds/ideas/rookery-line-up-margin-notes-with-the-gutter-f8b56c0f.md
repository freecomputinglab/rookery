---
id: rookery-line-up-margin-notes-with-the-gutter-f8b56c0f
short-id: f8
title: Line up margin notes with the gutter column
priority: 3
labels:
- fix-sidenote-column-align
deps: []
closed: true
---
Touches: core/0.1.1/src/core.css

## Goal

A margin note (`[data-rookery="sidenote"]`) and a `gutter` block sit in the same right-hand column, so their left borders line up. As a reader scrolls, a sticky contents panel in the gutter then passes exactly over the notes' left rules. Today the note's border sits 10.5px further left. Measured on weeknotes.ohrg.org `/ideas/26w27` at 1600px: the panel's border is at x=1008.5, the note's at x=998. The blog uses the same core rule.

## Cause

The rule sharing the column's geometry, `[data-rookery="box"] [data-rookery="gutter"], [data-rookery="sidenote"] { --_g: …; width: calc(var(--_g) - var(--idea-sidenote-gap, 1.5rem)); margin-right: calc(-1 * var(--_g)); }` (`rg -n 'width: calc\(var\(--_g\) - var\(--idea-sidenote-gap' core/0.1.1/src`, one hit), sets a CONTENT width. The sidenote's own base rule (`rg -n '^\[data-rookery="sidenote"\] \{' core/0.1.1/src`, the first hit, with `display: none; float: right;`) adds `border-left: 2px` and `padding-left: 0.5em`. Under the default `box-sizing: content-box`, those extend the note's border box leftwards past the column's start.

## Steps

1. In the sidenote's base rule, the one containing `border-left: 2px solid var(--idea-border-color`, add `box-sizing: border-box;`, with a one-line comment: the shared column width is a border-box width, so the note's rule starts where a gutter block's does.

## VERIFY

```
cd core/0.1.1/demo/sidenotes && just check
cd ../rheo && just check
cd ../notes && just check
```

All three pass.