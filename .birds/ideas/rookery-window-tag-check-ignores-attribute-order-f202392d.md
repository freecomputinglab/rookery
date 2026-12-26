---
id: rookery-window-tag-check-ignores-attribute-order-f202392d
short-id: f2
title: Window tag check ignores attribute order
created-at: 2026-12-26T20:00:14+01:00
priority: 0
labels:
- austringer
- feat-search-pagefind
deps: []
closed: true
closed-at: 2026-12-26T20:02:23+01:00
---
## Goal

`packages/core/0.2.2/demo/rheo/check.sh` asserts a window's tags with a grep that needs `data-rookery="window"` and `data-rookery-tags="note"` to be adjacent in the built HTML. Any attribute added between them breaks the check even though the output is correct. Make the check independent of attribute order.

## Background (checked)

- `rg -n 'data-rookery="window" data-rookery-tags="note"' packages/core/0.2.2/demo/rheo/check.sh` gives one hit, about line 586: `grep -q '...' "$H/sub/page.html" ||`.
- Window attributes are built in `src/transclusion.typ` (the chromed window's attrs dictionary next to `data-rookery: "window"`) and in `src/window.typ`. Attribute order in the HTML follows dictionary insertion order.

Touches: packages/core/0.2.2/demo/rheo/check.sh

## Steps

1. Replace the adjacent-pair grep with one that matches both attributes on the same element in either order, with anything between them. For example, `grep -Eq '<[^>]*data-rookery="window"[^>]*data-rookery-tags="note"|<[^>]*data-rookery-tags="note"[^>]*data-rookery="window"'`. Keep the existing failure message.
2. Run `just check` in `packages/core/0.2.2/demo/rheo`. It must end `demo/rheo OK`.

## Done when

`just check` passes, and the check still fails if you temporarily drop the window's tags attribute. Revert that test edit afterwards.