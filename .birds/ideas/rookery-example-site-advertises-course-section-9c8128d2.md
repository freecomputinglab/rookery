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
- blocked-by:rookery-core-idea-source-for-feeds-51983414
- blocked-by:rookery-courses-adopt-the-kind-contract-d8c86740
closed: true
closed-at: 2026-12-24T10:41:07+01:00
---
## Goal

The example site publishes one Atom feed per course section (school and term), built from `@rookery/courses`'s `course-sections()` and core's `idea-source`. Course entries carry a real `updated` date from `course-updated`; the existing feeds and timeline notes are untouched.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Read `courses/0.1.0/readme.md` "Advertising sections as Atom feeds" first; it is the recipe this bird applies. Preconditions: the birds "Example site uses feeds 0.1.1", "Core idea source for feeds" and "Courses adopt the kind contract" have landed. Check that `rg -nF '#let idea-source(' core/0.2.1/src` hits, that `rg -nF 'COURSE-KIND' courses/0.1.0/src/kind.typ` hits, and that the readme recipe uses `idea-source`. If not, stop and report.

Facts:
- `example/content/index.typ` makes the site's ONE `#configure(feeds: (..))` call (`rg -nF '#configure(feeds: (' example/content`), with two feeds: `feed.xml` (`sources: (items(),)`, all ideas via the `syndicate:` beacon) and `tags/meeting.xml`. Course feeds must join that same call, not a second `configure`.
- `course-sections()` must be called inside `context`. Each section has `path` (e.g. `courses/nyu/1268.xml`, or `courses/<school>/uncategorized.xml`), `title`, `count` and the other fields listed in the readme. `course-filter(s)` is a predicate over an `ideas()` row, meant for `idea-source(where: ..)`.
- `idea-source(kind:, where:, updated:)` takes its own `updated` function, so `example/content/_lib/template.typ`'s `syndicate: (updated: updated-of)` stays as it is; do not compose a combined `updated` function.
- `example/content/_lib/rookery.typ` is the one place the example names rookery versions and re-exports `course-sections`, `course-filter`, `course-updated`. The example's two courses are in `example/content/courses/*.json`.

## Steps

1. In `example/content/_lib/rookery.typ`, add `COURSE-KIND` to the courses import list, and `idea-source` to core's if core is imported by name there.
2. In `index.typ`, wrap the `configure` call in `#context` and append `course-sections().map(s => feed(path: s.path, title: s.title, base-url: "https://example.invalid", sources: (idea-source(kind: COURSE-KIND, where: course-filter(s), updated: course-updated),)))` to the existing two feeds. Import what the file does not already see.
3. If `configure` cannot be called inside `context` (a compile error saying so), stop and report the exact message. Do not restructure `@rheo/feeds`.

## Non-goals

- Do not touch `template.typ` or the `syndicate:` option.
- Do not change the two existing feeds.

## Touches

Touches: example/content/index.typ, example/content/_lib/rookery.typ

## Done when

`cd example && just build` exits 0, and:
- each section path that `course-sections()` yields exists under `build/html/courses/`, and its entry count matches that section's `count`;
- `build/html/feed.xml` and `build/html/tags/meeting.xml` keep their entry counts (5 and 2 at filing; compare against a build taken before this bird rather than trusting the numbers). Count with `grep -o '<entry>' FILE | wc -l`, because the XML is a single line;
- a course entry's `<updated>` equals its JSON `data.updatedAt` day (check `example/content/courses/econ-2-001.json`).
