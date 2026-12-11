---
id: rookery-colour-footnote-numbers-with-the-idea-5beee495
short-id: 5b
title: Colour footnote numbers with the idea border
priority: 3
labels:
- fix-footnote-number-colour
deps: []
closed: true
---
Touches: core/0.1.1/src/core.css

## Goal

A footnote's superscript in the text (`[data-rookery="fn-ref"] a`) and its number in the margin note (`[data-rookery="sidenote-number"]`) take the idea border colour, `var(--idea-border-color, var(--idea-link-color, rgba(128, 0, 255, 0.12)))`. That is the fallback chain every other rule in core.css already uses for a border. Today both use `--idea-link-color`, which most themes set to a translucent highlight fill (e.g. `rgba(30, 130, 90, 0.16)`), so the numbers all but vanish. The margin note's left border already uses `--idea-border-color`, so the number now matches the rule beside it.

## Steps

1. In `core/0.1.1/src/core.css`, the rule `[data-rookery="sidenote-number"] {` (`rg -n '^\[data-rookery="sidenote-number"\] \{' core/0.1.1/src`, one hit): change its `color:` to the chain above.
2. The `@media (min-width: 769px)` rule under the comment starting `The footnote marker keeps its accent colour` (`rg -n 'The footnote marker keeps its accent colour' core/0.1.1/src`, one hit): change its `color:` to the same chain, and reword the comment to say the marker and the margin note's number share the border colour.

## Non-goals

- Do not touch any `background-color: var(--idea-link-color ..)` rule: those are highlight fills, which is what link-color is for.

## VERIFY

```
cd core/0.1.1/demo/sidenotes && just check
cd ../notes && just check
rg -c 'color: var\(--idea-link-color, rgba\(128, 0, 255, 0.12\)\);' core/0.1.1/src/core.css
```

Both checks pass. The `rg` prints nothing, since no plain `color:` reads link-color any more.