# examples/teaching

A small rheo project for a term's teaching, over `@rookery/core`, `courses`,
`events`, `timeline` and `bibtex`: two course sections in the registrar's JSON
shape, the readings each assigns from a `.bib`, the meetings around them, and
the Atom feeds and calendars every kind publishes. It needs none of the JS
packages, so there is nothing to build first. `just build` compiles it and runs
`check.sh`; from the repo root, `just example teaching compile` or
`just example teaching serve`.

| Page | Exercises |
| --- | --- |
| `content/_lib/` | The hub importing the packages, the per-page prelude, the `bibtex` reader and the `meetings` factory. |
| `content/index.typ` | `courses-table`, and the feeds configured through `@rheo/feeds`. |
| `content/courses.typ` | `courses`' `#course`, minted from `content/courses/*.json`, with prose that links the reading notes. |
| `content/readings.typ` | `bibtex`: a citation note per `references.bib` entry, tagged from its `keywords`, each page ending in the entry's record. |
| `content/meetings.typ` | `events`' `#meeting`, with people as notes. |
| `content/history.typ` | `timeline`'s `timeline-view-of` and `timeline-upcoming`. |

Feeds and calendars, all under `build/html/`:

- every note: `feed.xml`
- events: `kinds/event.xml`, `calendars/event.ics`
- meetings: `tags/meeting.xml`, `calendars/meeting.ics`
- citations: `kinds/citation.xml`
- courses: `kinds/course.xml`, and a feed per school and term

`check.sh` asserts that the meeting feed resolves attendee names (a "Meeting
with Ines Calder" item and never an empty "Meeting with ,"), that every page
and feed exists, and that a citation note carries its bibliographic record.

To copy it out of this repo, replace `[packages.rookery]`'s
`path = "../../packages"` in `rheo.toml` with
`releases = "fcl.ohrg.org/rookery"`.
