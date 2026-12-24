// Unit fixture: the values `@rookery/courses` derives — the tags `course(..)`
// adds and what `course-updated` returns. A failing `assert` fails the compile.
// The markup is `test/view.typ`'s business and the compiles that must fail are
// `test/panics.sh`'s. Section values live in `test/sections.typ`.
#import "/src/lib.typ": *
#import "/src/view.typ": course-block
#import "@rookery/core:0.2.1": rookery, ideas

#show: rookery

#let sample = json("/test/fixtures/sample.json")
// The sample's `course-*` tags without the presence tags derived from them.
#let facts(..drop) = {
  let out = (:)
  for (k, v) in sample.tags {
    if k.starts-with("course-") and k not in drop.pos() { out.insert(k, v) }
  }
  out
}

// A record without the presence tags still gains all three.
#let bare = (..sample, tags: facts(), name: "bare")
#course(bare)

#context {
  let row = ideas(values: true).find(r => r.name == "bare")
  let tags = row.tags-dict
  assert("course" in tags and "school-nyu" in tags and "term-1268" in tags, message: "course tags missing")
  assert.eq(row.kinds, (COURSE-KIND.id,), message: "course kind missing")
  assert.eq(tags.at("course-code", default: none), "ECON-UB 2", message: "course-code tag missing")
  assert("courseCode" not in row.data, message: "courseCode left in data")
}

// No `course-term`: no term tag.
#let no-term = (..sample, name: "no-term", tags: facts("course-term"))
#course(no-term)

#context {
  let row = ideas(values: true).find(r => r.name == "no-term")
  assert(row.tags-dict.keys().filter(k => k.starts-with("term-")) == (), message: "term tag without course-term")
  assert("school-nyu" in row.tags-dict)
}

// Presence tags and section paths slug school and term like the importer.
#let spaced = (..sample, name: "spaced", tags: (..facts("course-school", "course-term"), "course-school": "NYU", "course-term": "2026 F"))
#course(spaced)

#context {
  let row = ideas(values: true).find(r => r.name == "spaced")
  assert("school-nyu" in row.tags-dict and "term-2026-f" in row.tags-dict, message: "presence tags not slugged")
  let section = course-sections().find(s => s.term == "2026 F")
  assert.eq(section.path, "courses/nyu/2026-f.xml")
  assert.eq((section.school-tag, section.tag), ("school-nyu", "term-2026-f"))
  assert(course-filter(section)(row), message: "filter misses slugged row")
}

#let CREATED = datetime(year: 2026, month: 1, day: 2)
#assert.eq(
  course-updated((created: CREATED, tags-dict: (:), data: sample.data)),
  datetime(year: 2026, month: 12, day: 21),
  message: "updatedAt not used",
)
#assert.eq(course-updated((created: CREATED, tags-dict: (:), data: (name: "x"))), CREATED)
#assert.eq(course-updated((created: CREATED, tags-dict: (:), data: none)), CREATED)

// A course with no instructors and no meetings renders its block without error.
#course-block(facts("course-instructors"), (..sample.data, meetings: ()))
