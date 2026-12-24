// The `course` note constructor and the `updated` hook that feeds its Atom
// entries. A course is an idea JSON (core's schema) whose scalar facts are
// `course-*` tags and whose `data` holds the nested registrar material; the
// record is loaded from JSON and the owner's prose is the body, so a refresh of
// the JSON never touches the writing.

#import "@rookery/core:0.2.1": idea-from-json, date-from-json, day-of
#import "kind.typ": COURSE-KIND
#import "slug.typ": _slug
#import "view.typ": course-block

// Mints a course note from `json(..)`-loaded `record`. The owner's prose, given
// as a trailing content block or `body:`, renders after the course block.
#let course(record, body: auto, ..args) = {
  let pos = args.pos()
  assert(pos.len() <= 1, message: "@rookery/courses: course takes the record and at most one body")
  if pos.len() == 1 { body = pos.first() }
  let args = args.named()
  assert("kind" not in args, message: "@rookery/courses: course sets its own kind; do not pass `kind:`")
  let tags = if type(record) == dictionary { record.at("tags", default: (:)) } else { none }
  assert(
    type(tags) == dictionary
      and type(tags.at("course-school", default: none)) == str
      and type(record.at("data", default: none)) == dictionary
      and type(record.data.at("name", default: none)) == str,
    message: "@rookery/courses: a course record needs a string `course-school` tag and a `data` object with a string `name`",
  )
  let data = record.data
  let added = (course: none, "school-" + _slug(tags.course-school): none)
  if tags.at("course-term", default: none) != none {
    added.insert("term-" + _slug(tags.course-term), none)
  }
  for (k, v) in added {
    if k not in tags { tags.insert(k, v) }
  }
  let rendered = {
    course-block(tags, data)
    if type(body) == content { body }
  }
  idea-from-json((..record, tags: tags), body: rendered, kind: COURSE-KIND, ..args)
}

// The `updated` function for `idea-source(updated: ..)`: the
// record's own `updatedAt`, else the note's `created`, kept to the day.
#let course-updated(row) = {
  let data = row.at("data", default: none)
  let at = if type(data) == dictionary { data.at("updatedAt", default: none) } else { none }
  if at != none { day-of(date-from-json(at)) } else { row.created }
}
