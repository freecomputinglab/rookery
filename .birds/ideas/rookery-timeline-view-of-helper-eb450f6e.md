---
id: rookery-timeline-view-of-helper-eb450f6e
short-id: eb
title: timeline-view-of helper
created-at: 2026-12-18T11:08:41+01:00
priority: 2
labels:
- feat-timeline-view-of
- austringer
deps:
- blocked-by:rookery-calendar-sources-keep-undated-todos-via-94c5dbe5
closed: true
closed-at: 2026-12-26T15:53:48+01:00
---
## Problem

Drawing one note's timeline rail takes boilerplate that reaches into core's tag registry. `example/content/history.typ` line 6:

```typst
#context timeline-view((:), tag-data().at("idea:water-butts"), today: TODAY)
```

`timeline-view(entry, tags, today: none, ladder: none)` in `packages/timeline/0.2.1/src/view.typ` (`rg -n -F '#let timeline-view(entry, tags' packages/timeline/0.2.1`, one hit, ~line 45) takes a row-like `entry` and one note's tag dict. Callers outside a package have to know that `tag-data()` must run inside `context`, and that its keys are `"idea:<name>"`. Inside the packages, `packages/events/0.1.0/src/` and `packages/cfps/0.2.2/src/cfp.typ` already hold the tag dict, so they are fine.

## Version constraint (read first)

`timeline/0.2.1` is released and is never edited. A new function is a patch, so it goes in `packages/timeline/0.2.2`. That directory is cut, unreleased, by the bird "Calendar sources keep undated todos via stamp" (`rookery-calendar-sources-keep-undated-todos-via-94c5dbe5`), which runs `just bump core 0.2.1 0.2.2` and so also cuts `todos` and `cfps` 0.2.3 with their timeline import already at 0.2.2. This bird depends on that one, so `packages/timeline/0.2.2` exists when it flies: do NOT run `just bump` here. If `packages/timeline/0.2.2` is missing, stop and report it.

## Steps

1. Confirm `packages/timeline/0.2.2/typst.toml` exists and declares `version = "0.2.2"`. Do not bump.
2. Create `packages/timeline/0.2.2/src/view-of.typ`. Do NOT put the helper in `view.typ`: `packages/timeline/0.2.1/src/lib.typ`'s header says this package's own core (`fragment.typ`, `read.typ`, `view.typ`) imports `@rookery/core` "not at all", and only surface files such as `upcoming.typ` do (`#import "@rookery/core:0.2.2": idea-row, ideas, _ideas-binds`). The new file's contents:

   ```typst
   // One note's rail by name: `timeline-view` over that note's tags from core's
   // registry. A name with no note draws nothing.
   #import "@rookery/core:0.2.2": tag-data, idea-key
   #import "view.typ": timeline-view

   #let timeline-view-of(name, today: none, ladder: none) = context {
     timeline-view((:), tag-data().at(idea-key(name), default: (:)), today: today, ladder: ladder)
   }
   ```

   `idea-key` is defined in `packages/core/0.2.2/src/urls.typ` (`rg -n 'let idea-key' packages/core/0.2.2/src/urls.typ`) and exported through `lib.typ`'s `urls.typ: *` import, so it will not show up by name in `lib.typ`. If it is missing from `urls.typ`, build the key inline as `"idea:" + name` and say so in your report.
3. In `packages/timeline/0.2.2/src/lib.typ`, import `view-of.typ` the same way that file imports `upcoming.typ`, so `timeline-view-of` is exported next to `timeline-view`.
4. Add one case to `packages/timeline/0.2.2/test/units.typ` that calls `timeline-view-of` on an idea defined in that file, plus one on a missing name, both inside the existing test harness's shape.
5. In `example/content/history.typ`, replace the line-6 boilerplate with `#timeline-view-of("water-butts", today: TODAY)`. `example/`'s `@rookery/timeline` import (in `example/content/_lib/rookery.typ`) is at 0.2.1 and `just bump` does not repin `example/`, so repin it to 0.2.2. Bird 71 ("Example per-kind feeds") also edits `_lib/rookery.typ` and depends on this one, so it flies after.
6. Document `timeline-view-of` in `packages/timeline/0.2.2/readme.md` next to `timeline-view`, in a few lines.

## Non-goals

- Do not change `timeline-view` itself or any released dir (`timeline/0.2.1`, `todos/0.2.2`, `cfps/0.2.2` and older). Do not touch `packages/todos` or `packages/cfps` at all.

## VERIFY

```bash
just check-versions
(cd packages/timeline/0.2.2 && just test)
(cd example && just build) && rm -rf example/build
```

Touches: packages/timeline/0.2.2/**, example/content/**