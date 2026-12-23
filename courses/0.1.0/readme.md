# @rookery/courses

One university course section as a [`@rookery/core`](../../core/0.2.1) note.

A course is an idea in core's JSON form (`core/0.2.1/schema/idea.schema.json`)
whose `data` is the course record: code, term, instructors, meetings, weekly
readings, assignments. The record is a JSON file that matches
`schema/course.schema.json`; an importer can refresh its registrar-owned fields
without touching anything else. The owner's prose lives in the Typst file that
loads it, so a refresh never touches the writing.

The record keeps camelCase keys; only `schemaVersion`, `school` and `name` are
required in `data`.

## `course(record, body)`

```typ
#import "@rookery/courses:0.1.0": course, course-updated

#course(json("courses/nyu/1268/econ-ub-2-001.json"))[Owner's notes.]
```

It mints the note through core's `idea-from-json`, adds the flat tags `course`,
`school-<school>` and, when `termCode` is set, `term-<termCode>`, and renders
the course block (header, instructors, meetings table, description, link,
registrar extras, weeks with readings, assignments) followed by the body.
Empty blocks are omitted; a withdrawn course carries a marker. Flat tag names
are what core's syndication beacon publishes as Atom categories, so per-school
and per-term feeds can filter on them.

## `course-updated(row)`

The record's `updatedAt`, else the note's `created`:

```typ
#show: rookery.with(syndicate: (updated: course-updated))
```

## Tests

`just test` runs the unit fixture, the rendered-markup checks and the panic
checks.
