---
id: rookery-example-site-advertises-course-section-9c8128d2
short-id: 9c8
title: Example site advertises course section feeds
created-at: 2026-12-23T18:40:52+01:00
priority: 2
labels:
- feat-courses-feeds
deps:
- blocked-by:rookery-example-site-uses-feeds-0-1-1-fe2299de
closed: false
---
## Goal

The example site publishes one Atom feed per course section (school and term), built from `@rookery/courses`'s `course-sections()`. Course entries carry a real `updated` date from `course-updated`, and the existing timeline notes keep theirs from `updated-of`.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Read `courses/0.1.0/readme.md` "Advertising sections as Atom feeds" first. It is the recipe this bird applies.

Facts:
- `example/content/index.typ` makes the site's ONE `#configure(feeds: (..))` call, with two feeds: `feed.xml` (all ideas) and `tags/meeting.xml`. Course feeds must join that same call, not a second `configure`.
- `course-sections()` must be called inside `context`. Each section has `path` (e.g. `courses/nyu/1268.xml`, or `courses/<school>/uncategorized.xml`), `title`, and the other fields listed in the readme. `course-filter(s)` is the `items(filter: ..)` predicate.
- `example/content/_lib/template.typ` applies `rookery.with(.., syndicate: (updated: updated-of))`. The `updated` function takes one row `(created, tags-dict, data)`. `course-updated(row)` returns `data.updatedAt` (kept to the day) or `row.created`. `updated-of(row)` returns the last timeline log entry's timestamp, or `created`.
- The example's two courses are in `example/content/courses.typ`, loaded from `example/content/courses/*.json`. `example/content/_lib/rookery.typ` re-exports the courses names.

## Steps

1. In `template.typ`, compose the two `updated` functions: course rows (`"course" in row.tags-dict`) use `course-updated`, and every other row uses `updated-of`. Write it as a small named `#let` in `_lib/rookery.typ` or `template.typ`, with a one-line comment saying why there is one function.
2. In `index.typ`, wrap the `configure` call in `#context` and append `course-sections().map(s => feed(path: s.path, title: s.title, base-url: "https://example.invalid", sources: (items(filter: course-filter(s)),)))` to the existing two feeds. Import `course-sections` and `course-filter` if the file does not already see them.
3. If `configure` cannot be called inside `context` (a compile error saying so), stop and report the exact message. Do not restructure `@rheo/feeds`.

## Touches

Touches: example/content/index.typ, example/content/_lib/template.typ, example/content/_lib/rookery.typ

## Done when

`cd example && just build` exits 0, and:
- each section path that `course-sections()` yields exists under `build/html/courses/`, and its entry count matches that section's `count`;
- `build/html/feed.xml` and `build/html/tags/meeting.xml` keep their entry counts (3 and 2). Count with `grep -o '<entry>' FILE | wc -l`.
- a course entry's `<updated>` equals its JSON `data.updatedAt` day (check `example/content/courses/econ-2-001.json`).