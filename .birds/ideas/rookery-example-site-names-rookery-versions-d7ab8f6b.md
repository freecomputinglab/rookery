---
id: rookery-example-site-names-rookery-versions-d7ab8f6b
short-id: d7a
title: Example site names rookery versions only in its lib
created-at: 2026-12-24T10:41:52+01:00
priority: 1
labels:
- feat-courses-feeds
- austringer
deps: []
closed: true
closed-at: 2026-12-24T10:46:29+01:00
---
## Goal

The example site names each rookery version in one place, `example/content/_lib/rookery.typ` (its header: "The one place this project names a rookery version"), apart from the `core`/`search` imports `index.typ`'s header deliberately keeps (a project using `search` imports both in its own files).

Paths are relative to the project root.

## Facts

- `example/content/index.typ` line ~5: `#import "@rookery/courses:0.1.0": COURSE-KIND, course-sections, course-filter, course-updated`. `_lib/rookery.typ` already imports all four names from courses (`rg -nF '@rookery/courses:0.1.0' example/content/_lib/rookery.typ`).
- `example/content/work.typ` line ~3: `#import "@rookery/slipshow:0.2.2": slipshow`. `_lib/rookery.typ` imports `slip, slipshow`.
- Other files import the lib as `#import "/content/_lib/rookery.typ": ...`. Do NOT star-import it into `index.typ`: the lib's star-imports make `idea` timeline's, and `index.typ` uses core's `idea`.

## Steps

1. In `index.typ`, replace the courses import with `#import "/content/_lib/rookery.typ": COURSE-KIND, course-sections, course-filter, course-updated`. Leave the core, search and feeds imports alone.
2. In `work.typ`, replace the slipshow import with `#import "/content/_lib/rookery.typ": slipshow`.

## Non-goals

- No change to `_lib/rookery.typ` or to which versions are pinned.

## Touches

Touches: example/content/index.typ, example/content/work.typ

## Verify

1. `cd example && just build` exits 0.
2. `rg -n '@rookery/(courses|slipshow)' example/content --glob '!_lib/**'` prints nothing.
3. `build/html/courses/nyu/1268.xml` (under `example/`) still has 2 `<entry>` elements.