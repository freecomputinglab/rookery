---
id: rookery-aligns-the-hat-with-the-left-rule-at-f8698894
short-id: f86
title: Aligns the hat with the left rule at fractional DPR
priority: 3
labels:
- fix-hat-rule-alignment
deps: []
closed: true
---
## Problem

On a display with a fractional device-pixel ratio (DPR 1.25 and 1.75 are the common ones: Windows at 125%/175% scaling, or browser zoom), the "hat" of an idea (the `[data-rookery="tab"]` element that sits above an idea box, a window and a page row, carrying the id label and the top-rule stub) sits a fraction of a pixel to the LEFT of the box's left rule. At DPR 1, 1.5 and 2 it lines up exactly. It shows on every site that uses `@rookery/core`.

## Root cause (measured before filing)

This was measured in headless Chromium against a real site built on core 0.1.1 (hacker-archives, default `--idea-rule-width: 2px`, `--idea-pad` resolving to 8px):

| DPR | `border-left-width` as computed | host box left | tab left | hat overhang |
|---|---|---|---|---|
| 1    | 2px       | 36.000 | 36.000 | 0 |
| 1.25 | 1.6px     | 36.000 | 35.600 | 0.4px |
| 1.5  | 2px       | 36.000 | 36.000 | 0 |
| 1.75 | 1.71429px | 36.000 | 35.714 | 0.29px |
| 2    | 2px       | 36.000 | 36.000 | 0 |

Chromium snaps a border's width DOWN to a whole number of device pixels (2px at DPR 1.25 is 2.5 device px, so it gets 2 device px, which is 1.6 CSS px). The hat, though, is placed with `margin-left: calc(-1 * var(--idea-pad) - var(--idea-rule-width))`, which subtracts the full unsnapped 2px. So the hat reaches `2px - 1.6px = 0.4px` past the box's outer left edge. The viewport width does not matter; only the DPR does. This is NOT an `em` or font-size issue: `--idea-pad` resolves identically on both elements.

CSS cannot read a rendered border width, so no `calc()` on the hat can match a border. The fix is to stop drawing the left rule as a `border`, so that nothing gets snapped narrower than the arithmetic assumes.

## The sites (core/0.1.1 only; do not edit core/0.1.0)

All in `/home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1/src/core.css`. Find each with the `rg` shown (run from `/home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1`). Each printed exactly one hit at filing, and the line numbers are hints only.

1. The hat's offset, inside the rule whose selector list begins `[data-rookery="box"] > [data-rookery="head"] > [data-rookery="tab"]` (about line 379):
   `rg -n 'margin-left: calc\(-1 \* var\(--idea-pad, 0.5em\) - var\(--idea-rule-width, 2px\)\)' src`
2. The shared left rule for box and window, the rule `[data-rookery="box"],\n[data-rookery="window"] {` (about line 881). It currently holds `border-left: var(--idea-rule-width, 2px) solid var(--idea-border-color, …)` and `padding-left: var(--idea-pad, 0.5em);`.
   `rg -n -B2 'padding-left: var\(--idea-pad, 0.5em\);$' src/core.css`, then pick the hit whose preceding lines are `[data-rookery="window"] {` and a `border-left:` line.
3. The page row's left rule, the rule `[data-rookery="page-row"] {` (about line 657), which holds a `border-left:` of the same shape and `padding: 2px var(--idea-pad, 0.5em) 2px var(--idea-pad, 0.5em);`. It also has a hat (`[data-rookery="page-row"] > [data-rookery="tab"]::before`, about line 674).
   `rg -n '^\[data-rookery="page-row"\] \{' src/core.css`
4. A stale comment claiming whole-pixel widths always line up, in the comment above `[data-rookery="window-details"]:not([open]) > [data-rookery="window-summary"]` (about line 1353). It is the paragraph beginning `SUB-PIXEL AT A FRACTIONAL`:
   `rg -n 'Whole-pixel widths' src/core.css`
5. For reference only, do not change it: the hat's top-rule stub, `[data-rookery="tab"]::before, [data-rookery-tab]::before { width: calc(var(--idea-pad, 0.5em) + var(--idea-rule-width, 2px)); }` (about line 273). It stays correct after the fix, because it still spans from the content edge back to the box's outer edge.

## Steps

1. In site 2, replace the `border-left` declaration with a background strip, and fold the rule's width into the padding so the content does not move:

   ```css
   background-image: linear-gradient(var(--idea-border-color, var(--idea-link-color, rgba(128, 0, 255, 0.12))), var(--idea-border-color, var(--idea-link-color, rgba(128, 0, 255, 0.12))));
   background-size: var(--idea-rule-width, 2px) 100%;
   background-repeat: no-repeat;
   background-position: left top;
   padding-left: calc(var(--idea-pad, 0.5em) + var(--idea-rule-width, 2px));
   ```

   Why a background and not a `::before` pseudo-element: a pseudo would need `position: relative` on the box, which changes the containing block for the `position: absolute` rules already in this sheet (around lines 1710, 2102 and 2113). Why not `box-shadow: inset`: it works too, but a background image is simpler and sits in the same paint layer order as the border did (above the element's own `background-color`, below its content), so hover tints composite exactly as before. The strip's left edge IS the box's left edge, which is also where the hat lands, so any snapping moves both together.
2. Do the same in site 3 (`[data-rookery="page-row"]`): remove its `border-left`, add the same four `background-*` declarations, and change the left component of its `padding` shorthand to `calc(var(--idea-pad, 0.5em) + var(--idea-rule-width, 2px))`.
3. Search the whole sheet for anything that sets the `background` SHORTHAND, or `background-image`, on a selector that also matches `[data-rookery="box"]`, `[data-rookery="window"]` or `[data-rookery="page-row"]` (including `:hover`, `:has(...)` and the `[data-rookery-…]` opt-out variants such as the `#idea-body` one near line 1128). A shorthand there would wipe the strip. Change any such shorthand to `background-color`. At filing, the only `background:` shorthands (lines 2092, 2107, 2118) were on gutter elements, not on these. Confirm that still holds.
4. Search for rules that override the left rule of these three elements: `rg -n 'border-left' src/core.css`. Any other `border-left` / `border-left-width` / `border-left-color` / `border-left: none` that targets a box, window or page row (at filing, `rg` also hit `border-left: none;` at about lines 1143 and 1178, which include the `#idea-body` opt-out, `border-left: 2px solid` at about line 1907, and `border-left-style`/`border-left-width` at about lines 2029–2030 inside a media query. For each one, read its selector and decide whether it matches one of the three hosts) must be rewritten to act on the strip instead: `background-size: <width> 100%` for a width change, `background-image: none` to remove it, and a matching `padding-left` change so the content does not shift. Leave `[data-rookery="outline"]`'s `border-left` alone (about line 2408). It has no hat.
5. Leave site 1 (the hat's `margin-left`) unchanged. With `padding-left` now `pad + rule`, subtracting `pad + rule` lands the hat exactly on the box's outer left edge.
6. Rewrite the stale paragraph at site 4 so it describes the present. The wash's left reach (`margin-left: calc(-1 * var(--idea-pad))`) now ends on the strip's inner edge at every DPR, with no sub-pixel wart. Per the repo's CLAUDE.md, a comment describes only the present: no "used to", no issue ids.
7. Update any other comment in the sheet that says the left rule is a `border` of a box or window, where that is now false. Run `rg -n 'border-left|the rule.s OUTER edge|left rule' src/core.css` and fix what is wrong. Do not rewrite comments that are still true.
8. Add a geometry check at `core/0.1.1/demo/rheo/geom.sh` (new file, executable). Model it on the existing `core/0.1.1/demo/sidenotes/geom.sh`, which copies a built page, injects a `<script>` that writes JSON into `document.body`'s `data-out` attribute, and reads it back with `chromium --headless=new --disable-gpu --no-sandbox --window-size=W,H --dump-dom`. Add `--force-device-scale-factor=$dpr`. For `build/html/index.html` (it contains a window, a box and a page row), loop `dpr` over `1 1.25 1.5 1.75 2`. For every element matching `[data-rookery="box"], [data-rookery="window"], [data-rookery="page-row"]` that has a `[data-rookery="tab"]` descendant, compare the first tab's `getBoundingClientRect().left` with the host's, and fail (exit non-zero, print `FAIL: <dpr> <selector> host=<x> tab=<y>`) if they differ by more than `0.01`. Print `geom OK` on success. Add a recipe to `core/0.1.1/demo/rheo/Justfile`:

   ```
   geom: build
       ./geom.sh
   ```

## Non-goals

- Do NOT touch `core/0.1.0/`, `search/`, or any other package.
- Do NOT change the default values of `--idea-rule-width` or `--idea-pad`, and do not round them.
- Do NOT change the closed window's `border-bottom` (the "floor"). A bottom border's snapping does not move the hat horizontally.
- Do NOT change `[data-rookery="outline"]`.
- Do NOT touch the window summary's height/padding. That is a separate bird which depends on this one.
- Do NOT add JavaScript to the package itself. `geom.sh` is a test tool only.

## Verify

Run from `/home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1`:

1. `just test` prints `units OK`.
2. `cd demo/rheo && just check` passes (it runs `clean build` then `./check.sh`).
3. `cd demo/rheo && just geom` prints `geom OK`. Before the change it would have failed at DPR 1.25 and 1.75.
4. `cd demo/pure && just build` succeeds (CI runs this recipe).
5. `rg -n 'border-left: var\(--idea-rule-width' src/core.css` shows no hit on a `[data-rookery="box"]`, `[data-rookery="window"]` or `[data-rookery="page-row"]` rule (the outline's hit may remain).

If step 3 still fails at a fractional DPR by the same 0.4px, report that back rather than tweaking numbers: it would mean Chromium also snaps a background strip's size, and the fallback is the `::before` approach from step 1's rationale, which needs a decision about `position: relative`.

Touches: core/0.1.1/src/core.css, core/0.1.1/demo/rheo/geom.sh, core/0.1.1/demo/rheo/Justfile