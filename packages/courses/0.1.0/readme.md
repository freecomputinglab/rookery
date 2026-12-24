# @rookery/courses

One university course section as a [`@rookery/core`](../../core/0.2.1) note.

A course is an idea in core's JSON form (`core/0.2.1/schema.json`). Its
scalar facts are `course-*` tags, and its `data` holds the nested material:
meetings, weekly readings, assignments, registrar extras. The record is a JSON
file that matches `schema.json`; an importer can refresh its registrar-owned
fields without touching anything else. The owner's prose lives in the Typst
file that loads it, so a refresh never touches the writing.

| tag | value |
| --- | --- |
| `course-school` | string (required) |
| `course-term` | string, the registrar's term code |
| `course-term-label` | string |
| `course-code` | string |
| `course-section` | string |
| `course-instructors` | array of strings, absent when there are none |
| `course-url` | string |
| `course-registrar-key` | string |
| `course-withdrawn` | date-time, present only while withdrawn |

`data` keeps camelCase keys: `schemaVersion` (2) and `name` are required,
beside `description`, `fetchedAt`, `detailsFetchedAt`, `updatedAt`, `meetings`,
`registrarExtra`, `weeks` and `assignments`. `just validate-schemas` at the repo root checks every fixture in
`test/fixtures/` against the schema, offline once nix has fetched nixpkgs.

## `course(record, body)`

```typ
#import "@rookery/courses:0.1.0": course, course-updated

#course(json("courses/nyu/1268/econ-ub-2-001.json"))[Owner's notes.]
```

It mints the note through core's `idea-from-json`, adds the flat tags `course`,
`school-<course-school>` and, when `course-term` is set, `term-<course-term>`, and renders
the course block (header, instructors, meetings table, description, link,
registrar extras, weeks with readings, assignments) followed by the body.
Empty blocks are omitted; a withdrawn course carries a marker. Flat tag names
are what core's syndication beacon publishes as Atom categories, so per-school
and per-term feeds can filter on them.

## `course-updated(row)`

The record's `updatedAt`, else the note's `created`. Dates are kept to the day.
Pass it as `idea-source(updated: course-updated)`.

## `courses-table(school: none, term: none)`

Inside `context`, a heading per school, a sub-heading per term and a row per
course: linked title, section, instructors and a meeting summary such as
`Mon/Wed 09:30–10:45`. Withdrawn courses are greyed and marked. `school` and
`term` (a term code) narrow the listing.

## Advertising sections as Atom feeds

`course-sections()` (inside `context`) names every school/term section of the
catalog, sorted by school then term code descending, as
`(school, term, term-label, tag, school-tag, path, title, count)`. A section
without a `course-term` has `term: none` and the path
`courses/<school>/uncategorized.xml`; `course-filter(section)` is a predicate over an `ideas()` row that matches it by
course kind, school tag and the absence of any `term-` tag. The package imports no feeds
package; a project spreads the data into `@rheo/feeds`:

```typ
#import "@rheo/feeds:0.1.1": feed, configure
#import "@rookery/core:0.2.1": idea-source
#import "@rookery/courses:0.1.0": COURSE-KIND, course-sections, course-filter, course-updated
#context configure(feeds: course-sections().map(s => feed(
  path: s.path, title: s.title, base-url: "https://example.org",
  sources: (idea-source(kind: COURSE-KIND, where: course-filter(s), updated: course-updated),),
)))
```

## Tests

`just test` runs the unit fixture, the rendered-markup checks and the panic
checks.
