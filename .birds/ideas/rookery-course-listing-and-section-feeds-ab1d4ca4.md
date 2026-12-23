---
id: rookery-course-listing-and-section-feeds-ab1d4ca4
short-id: ab1
title: Course listing and section feeds
created-at: 2026-12-23T15:10:16+01:00
priority: 2
labels:
- feat-courses
deps:
- blocked-by:rookery-courses-package-9a19289a
closed: true
closed-at: 2026-12-23T17:50:42+01:00
---
## Goal

Give `@rookery/courses` (at `courses/0.1.0/`) two things a site of many courses needs. First, a listing view that groups course ideas by school and term. Second, a helper that names every school/term "section" of the catalog, so a project can advertise one Atom feed per section through `@rheo/feeds`, the way fledgling published `<school>/<term>.atom`.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Precondition: `courses/0.1.0/src/course.typ` exists and mints courses tagged `course`, `school-<school>`, `term-<termCode>` with the course record in the idea's `data` (`rg -nF 'school-' courses/0.1.0/src`). If not, stop and report. Core 0.2.1 must be in the Typst package cache (`ls ~/.cache/typst/packages/rookery/core/0.2.1/typst.toml`).

Facts:

- Core's `ideas(tagged: .., values: true)` (in `core/0.2.1/src/data.typ`, `rg -nF '#let ideas(' core/0.2.1/src`) returns rows; each row carries `name`, `title`, `href`, `tags-dict` and `data` (the course record). Must be called inside `#context`.
- Core's syndication beacon (`<feeds:item>`) publishes tag NAMES as `categories`. `@rheo/feeds`'s `items(filter: it => "<tag>" in it.at("categories", default: ()))` therefore selects one section's courses. `@rheo/feeds` lives at `/home/lox/code/_tangled/fcl.ohrg.org/rheo/packages/feeds/0.1.1/` (read-only reference).
- Courses must NOT import `@rheo/feeds` (keeps the package free of an external pin); the helper returns plain data a project spreads into `feed(..)`.

## Steps

1. `courses/0.1.0/src/sections.typ`: `course-sections()` (call inside `#context`) returns an array, sorted by school then term code descending, of `(school: "nyu", term: "1268", term-label: "Fall 2026", tag: "term-1268", school-tag: "school-nyu", path: "courses/nyu/1268.xml", title: "nyu — Fall 2026", count: <n>)`, one per distinct (school, termCode) among course rows. Courses without `termCode` form a section with `term: none`, `path: "courses/<school>/uncategorized.xml"`, and filter on the school tag alone plus the absence of any `term-` tag (document this).
2. `course-filter(section)`: returns `it => section.school-tag in it.at("categories", default: ()) and (<term tag test>)`, for use as `items(filter: course-filter(s))`.
3. `courses/0.1.0/src/table.typ`: `courses-table(school: none, term: none)` renders, inside `#context`, a heading per school, sub-heading per term (`termLabel`), and one row per section: linked title (`href`), section, instructors, meeting summary (e.g. `Mon/Wed 09:30–10:45`). Withdrawn courses greyed/marked. Filters by `school`/`term` when given.
4. Export `course-sections`, `course-filter`, `courses-table` from `src/lib.typ`.
5. Readme section "Advertising sections as Atom feeds" with this exact usage:

   ```typ
   #import "@rheo/feeds:0.1.1": feed, configure, items
   #context configure(feeds: course-sections().map(s => feed(
     path: s.path, title: s.title, base-url: "https://example.org",
     sources: (items(filter: course-filter(s)),),
   )))
   ```

   plus `#show: rookery.with(syndicate: (updated: course-updated))`.
6. Tests in `test/units.typ`: mint three fixture courses (two terms at one school, one at another) via `course(json("fixtures/…"))` and assert `course-sections()` length, order and paths, and that `course-filter` accepts/rejects hand-built `(categories: (..))` dicts. Add a `courses-table` render to `test/view.typ` with a `check.sh` grep for each section heading.

## Non-goals

- Do not import `@rheo/feeds` in `src/`.
- No importer, no registration in CI/site/example.
- Do not modify core.

## Verify

```
cd courses/0.1.0 && just test
just check-versions
```

(second from repo root) both exit 0.

Touches: courses/0.1.0/src/sections.typ, courses/0.1.0/src/table.typ, courses/0.1.0/src/lib.typ, courses/0.1.0/test/, courses/0.1.0/readme.md, courses/0.1.0/src/courses.css