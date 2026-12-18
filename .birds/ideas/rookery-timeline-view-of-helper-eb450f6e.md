---
id: rookery-timeline-view-of-helper-eb450f6e
short-id: eb
title: timeline-view-of helper
created-at: 2026-12-18T11:08:41+01:00
priority: 2
labels:
- feat-timeline-view-of
- austringer
- parked
deps: []
closed: false
---
## Problem

Drawing one note's timeline rail takes boilerplate that reaches into core's tag registry. `example/content/history.typ` line 6:

```typst
#context timeline-view((:), tag-data().at("idea:water-butts"), today: TODAY)
```

`timeline-view(entry, tags, today: none, ladder: none)` in `timeline/0.2.0/src/view.typ` (`rg -n -F '#let timeline-view(entry, tags' timeline`, one hit, ~line 47) takes a row-like `entry` and one note's tag dict. Callers outside a package have to know that `tag-data()` must run inside `context`, and that its keys are `"idea:<name>"`. Inside the packages, `meetings/0.2.0/src/lib.typ` and `cfps/0.2.1/src/cfp.typ` already hold the tag dict, so they are fine.

## Version constraint (read first)

`timeline/0.2.0` is released and is never edited. A new function is a patch, so this needs `timeline/0.2.1`. `just bump timeline 0.2.0 0.2.1` cascades to `meetings` (0.2.1), `todos` and `cfps`. `todos` and `cfps` are already at an UNRELEASED 0.2.1, so the script would cut them again as 0.2.2. **This bird is parked until the 0.2.1 tags are pushed.** Unpark it after that. The cascade then produces the next patch (todos/cfps 0.2.2), which is correct once 0.2.1 has been published.

## Steps

1. `python3 scripts/versions.py bump timeline 0.2.0 0.2.1`, then `just check-versions`.
2. Create `timeline/0.2.1/src/view-of.typ`. Do NOT put the helper in `view.typ`: `timeline/0.2.0/src/lib.typ`'s header says this package's own core (`fragment.typ`, `read.typ`, `view.typ`) imports `@rookery/core` "not at all", and only surface files such as `upcoming.typ` do (`#import "@rookery/core:0.2.0": idea-row, ideas, _ideas-binds`). The new file's contents:

   ```typst
   // One note's rail by name: `timeline-view` over that note's tags from core's
   // registry. A name with no note draws nothing.
   #import "@rookery/core:0.2.0": tag-data, idea-key
   #import "view.typ": timeline-view

   #let timeline-view-of(name, today: none, ladder: none) = context {
     timeline-view((:), tag-data().at(idea-key(name), default: (:)), today: today, ladder: ladder)
   }
   ```

   Check that core exports `idea-key` from its entrypoint (`rg -n 'idea-key' core/0.2.0/src/lib.typ`). If it does not, build the key inline as `"idea:" + name`, and say so in your report.
3. In `timeline/0.2.1/src/lib.typ`, import `view-of.typ` the same way that file imports `upcoming.typ`, so `timeline-view-of` is exported next to `timeline-view`.
4. Add one case to `timeline/0.2.1/test/units.typ` that calls `timeline-view-of` on an idea defined in that file, plus one on a missing name, both inside the existing test harness's shape.
5. In `example/content/history.typ`, replace the line-6 boilerplate with `#timeline-view-of("water-butts", today: TODAY)`. Repin `example/`'s `@rookery/timeline` imports to 0.2.1.
6. Document `timeline-view-of` in `timeline/0.2.1/readme.md` next to `timeline-view`, in a few lines.

## Non-goals

- Do not change `timeline-view` itself or any `0.2.0` dir.

## VERIFY

```bash
just check-versions
(cd timeline/0.2.1 && just test)
(cd example && just build) && rm -rf example/build
```

Touches: timeline/0.2.1/**, meetings/0.2.1/**, todos/0.2.2/**, cfps/0.2.2/**, example/content/**