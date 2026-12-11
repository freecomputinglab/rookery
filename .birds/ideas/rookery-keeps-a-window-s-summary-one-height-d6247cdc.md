---
id: rookery-keeps-a-window-s-summary-one-height-d6247cdc
short-id: d6
title: Keeps a window's summary one height open and closed
priority: 3
labels:
- fix-window-summary-height
deps:
- blocked-by:rookery-aligns-the-hat-with-the-left-rule-at-f8698894
closed: true
---
## Problem

An idea window is a `<details data-rookery="window-details">` whose `<summary data-rookery="window-summary">` carries the hat and title. When the window is CLOSED, the whole window is just that summary row. When it is OPENED, the summary row should stay exactly the height the closed window's interior was, so that only the body appears below it. Today the top part gets 4px shorter on opening, so the header visibly shrinks every time a window is toggled.

## Measured before filing

This was measured in headless Chromium on a site built with core 0.1.1, at DPR 1. Heights are in CSS px; `window` is the `[data-rookery="window"]` element.

| state | window height | summary height | summary top − window top |
|---|---|---|---|
| closed | 30.81 (28.81 interior + 2px floor `border-bottom`) | 28.81 | 0 |
| open   | 99.25 | 22.81 | 0 (plus the window's 2px `padding-top` above the summary's content) |

Closed, the interior is 28.81. Open, the region from the window's top edge to the summary's bottom edge is 24.81. The 4px gap is the `padding-bottom: 0.25em` that only the CLOSED summary carries.

## The sites

All in `/home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1/src/core.css`. Run each `rg` from `/home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1`. Each printed exactly one hit at filing, and the line numbers are hints only.

1. The closed summary (the "wash") is the rule `[data-rookery="window-details"]:not([open]) > [data-rookery="window-summary"] {` (about line 1355). It ends with `padding-bottom: 0.25em;` under a comment paragraph beginning `BALANCE, and it is a different sum`.
   `rg -n 'BALANCE, and it is a different sum' src/core.css`
2. The open summary is the rule `[data-rookery="window-details"][open] > summary[data-rookery="window-summary"] {` (about line 1119). It currently sets only `margin-left`/`padding-left`/`margin-right`/`padding-right`.
   `rg -n '^\[data-rookery="window-details"\]\[open\] > summary\[data-rookery="window-summary"\] \{' src/core.css`
3. For context only: the closed window drops its own `padding-top`/`padding-bottom` to 0 in `[data-rookery="window"]:has(> [data-rookery="window-details"]:not([open])) {` (about line 1321). The open window keeps the base `padding-top: 2px` from `[data-rookery="window"] {` (about line 1046). The tab's lift differs between states for the same reason (`[data-rookery="window-summary"] > [data-rookery="tab"]` has `margin-top: calc(-1 * var(--idea-hat-lift) - 2px)`, about line 384, with a closed-state override elsewhere). Do not change these.

## Steps

1. Add `padding-bottom: 0.25em;` to the open summary rule (site 2). The same `em` is resolved against the same summary font-size in both states, so this adds the identical 4px back.
2. Rebuild and measure (step 4 below). If the open header height (window top to summary bottom) still differs from the closed window's interior height (`clientHeight`, which excludes the floor border), print both numbers and adjust ONLY the open rule's `padding-bottom` (e.g. `calc(0.25em - 2px)` if the window's 2px top padding turns out to double-count). Do not touch the closed-state rules, because the closed look is the reference.
3. Rewrite the `BALANCE` comment (site 1) so it describes the present: the closed summary's bottom padding matches the open summary's, so the header row is one height in both states and does not jump on toggle. Add a one-line comment on the open rule's new declaration pointing at that reason. Per the repo's CLAUDE.md, comments describe only the present: no "used to", no issue ids.
4. Extend `core/0.1.1/demo/rheo/geom.sh`, which is created by the bird this one depends on (it measures the hat at several DPRs using `chromium --headless=new … --force-device-scale-factor=$dpr --dump-dom` and a script that writes results into `document.body`'s `data-out` attribute). Add a second measurement over `build/html/index.html`, `build/html/relations.html` and `build/html/tags.html` (each contains at least one window), at DPR `1` and `1.25`. For every `[data-rookery="window-details"]`, let `w` be its closest `[data-rookery="window"]` and `s` its `summary`. Set `details.open = false` and read `closed = w.clientHeight`. Set `details.open = true` and read `open = s.getBoundingClientRect().bottom - w.getBoundingClientRect().top`. Restore the original `open` state. Fail with `FAIL: summary <page> <dpr> closed=<c> open=<o>` if `|closed - open| > 0.01`. Keep the existing `geom OK` success line, printed only when both checks pass.
   If `geom.sh` does not exist in the flight, stop and report: it means the dependency did not land first.

## Non-goals

- Do NOT change the closed window's appearance: its padding, its floor `border-bottom`, the wash's colour, or its left/right reach.
- Do NOT change the tab/hat position rules or anything about the left rule (another bird handles that).
- Do NOT change the `::after` title reservation for titleless closed rows (the `data-rookery-no-title-reserve` rule, about line 1444).
- Do NOT touch `core/0.1.0/` or other packages.

## Verify

Run from `/home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1`:

1. `just test` prints `units OK`.
2. `cd demo/rheo && just check` passes.
3. `cd demo/rheo && just geom` prints `geom OK`, with the new summary check included (temporarily removing the step 1 declaration should make it print a `FAIL: summary` line, a quick sanity check that the assertion bites; put it back afterwards).
4. `cd demo/pure && just build` succeeds.

Touches: core/0.1.1/src/core.css, core/0.1.1/demo/rheo/geom.sh