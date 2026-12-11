---
id: rookery-adds-a-stay-camera-action-b83ccce2
short-id: b8
title: Adds a stay camera action
priority: 3
labels:
- feat-slipshow-stay
deps:
- blocked-by:rookery-adds-slip-lines-62deb2ea
closed: true
---
**A `"stay"` camera action: entering a slip leaves the camera exactly where it is.**

This is groundwork for overlay slips (a slip drawn on top of an earlier one, filed separately), whose camera must not move when they appear. It is also useful by itself for a slip that should appear without the view moving.

Touches: slipshow/0.1.1/src/camera.js, slipshow/0.1.1/src/tags.typ, slipshow/0.1.1/test/camera.test.mjs, slipshow/0.1.1/readme.md

All paths are relative to the flight root.

**Locations (anchors run at filing; one hit each).** Search with `rg -n -F '<anchor>' slipshow/0.1.1/src`.
- `src/camera.js`: `const ACTIONS = ` (line 14), the list of 8 actions. `export const targetFor =` (line 29) has signature `(action, rect, viewport, opts)` and a `switch` over the actions, e.g. `case "center-x": {`. It throws on an unknown action (around line 88). It returns `{ scrollLeft, scrollTop, scale }`.
- `viewport` carries `{ height, width, scrollLeft, scrollTop }` (see `const VP = ` in `test/camera.test.mjs`).
- `src/tags.typ`: `#let ENTERS` (line 28), whose first line is `"scroll", "up", "down", "center", "focus",`. Both `#slip(enter:)` and `#slipshow(enter:)` validate against it, so adding `"stay"` there admits it in both.
- The readme: heading `## Keyboard and mouse controls` (line 625), which lists the actions.
- `src/slipshow.js` needs NO change. It reads a slip's `data-enter` and hands the action string to `targetFor`. Confirm with `rg -n 'targetFor\(' slipshow/0.1.1/src/slipshow.js`.

**Steps.**
1. `camera.js`: add `"stay"` to `ACTIONS` and a `case "stay":` returning `{ scrollLeft: viewport.scrollLeft, scrollTop: viewport.scrollTop, scale: 1 }`.
2. `tags.typ`: add `"stay"` to `ENTERS`.
3. `test/camera.test.mjs`: add a test using `targetFor("stay", { top: 5000, height: 100, left: 0, width: 100 }, { ...VP, scrollTop: 123, scrollLeft: 7 }, { margin: 20 })` that expects `{ scrollLeft: 7, scrollTop: 123, scale: 1 }`.
4. readme: add `stay` to the list of actions under "Keyboard and mouse controls": "leaves the camera where it is; the slip appears wherever it is in the page".

**Non-goals.** No overlay logic and no change to `slipshow.js`, the CSS, or `#slip`'s parameters.

**VERIFY.** Run from `slipshow/0.1.1`:
- `just test-js` passes, including the new test.
- `just test` passes. The existing `expect_panic test/panic-enter.typ "scroll"` still passes, since its message lists ENTERS.
- `just check` passes.