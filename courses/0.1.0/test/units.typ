// Unit fixture: the values `@rookery/courses` derives — the tags `course(..)`
// adds and what `course-updated` returns. A failing `assert` fails the compile.
// The markup is `test/view.typ`'s business and the compiles that must fail are
// `test/panics.sh`'s. Section values live in `test/sections.typ`.
#import "/src/lib.typ": *
#import "/src/view.typ": course-block
#import "@rookery/core:0.2.1": rookery, ideas

#show: rookery

#let sample = json("/test/fixtures/sample.json")

// A record without the tags still gains all three.
#let bare = (..sample, tags: (:), name: "bare")
#course(bare)

#context {
  let row = ideas(values: true).find(r => r.name == "bare")
  let tags = row.tags-dict
  assert("course" in tags and "school-nyu" in tags and "term-1268" in tags, message: "course tags missing")
  assert.eq(row.kinds, (COURSE-KIND.id,), message: "course kind missing")
}

// No termCode: no term tag.
#let rest = (:)
#for (k, v) in sample.data { if k != "termCode" { rest.insert(k, v) } }
#let no-term = (..sample, name: "no-term", tags: (:), data: rest)
#course(no-term)

#context {
  let row = ideas(values: true).find(r => r.name == "no-term")
  assert(row.tags-dict.keys().filter(k => k.starts-with("term-")) == (), message: "term tag without termCode")
  assert("school-nyu" in row.tags-dict)
}

#let CREATED = datetime(year: 2026, month: 1, day: 2)
#assert.eq(
  course-updated((created: CREATED, tags-dict: (:), data: sample.data)),
  datetime(year: 2026, month: 12, day: 21),
  message: "updatedAt not used",
)
#assert.eq(course-updated((created: CREATED, tags-dict: (:), data: (school: "nyu", name: "x"))), CREATED)
#assert.eq(course-updated((created: CREATED, tags-dict: (:), data: none)), CREATED)

// A course with no instructors and no meetings renders its block without error.
#course-block((..sample.data, instructors: (), meetings: ()))
