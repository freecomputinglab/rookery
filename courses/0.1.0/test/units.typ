// Unit fixture: the values `@rookery/courses` derives — the tags `course(..)`
// adds and what `course-updated` returns. A failing `assert` fails the compile.
// The markup is `test/view.typ`'s business and the compiles that must fail are
// `test/panics.sh`'s.
#import "/src/lib.typ": *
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
  datetime(year: 2026, month: 12, day: 21, hour: 9, minute: 30, second: 0),
  message: "updatedAt not used",
)
#assert.eq(course-updated((created: CREATED, tags-dict: (:), data: (school: "nyu", name: "x"))), CREATED)
#assert.eq(course-updated((created: CREATED, tags-dict: (:), data: none)), CREATED)

// Sections: two terms at nyu, one at another school, plus a term-less course.
#let mk(name, school, term, label) = {
  let d = (..sample.data, school: school, termCode: term, termLabel: label)
  course((..sample, name: name, tags: (:), data: d))
}
#mk("sec-a", "nyu", "1264", "Spring 2026")
#mk("sec-b", "nyu", "1268", "Fall 2026")
#mk("sec-b2", "nyu", "1268", "Fall 2026")
#mk("sec-c", "columbia", "20261", "Spring 2026")

#context {
  let ss = course-sections().filter(s => s.school != "nyu" or s.term != none)
  let paths = ss.map(s => s.path)
  // The earlier `bare` and `no-term` fixtures also sit in nyu/1268 and nyu/uncategorized.
  assert.eq(
    paths,
    ("courses/columbia/20261.xml", "courses/nyu/1268.xml", "courses/nyu/1264.xml"),
    message: "section order or paths wrong",
  )
  let fall = ss.find(s => s.term == "1268")
  assert.eq(fall.count, 3, message: "section count")
  assert.eq(fall.title, "nyu — Fall 2026")
  assert.eq((fall.tag, fall.school-tag, fall.term-label), ("term-1268", "school-nyu", "Fall 2026"))
  let all = course-sections()
  assert.eq(all.len(), 4, message: "section count wrong")
  let un = all.find(s => s.term == none)
  assert.eq(un.path, "courses/nyu/uncategorized.xml")
  assert.eq(all.last().path, "courses/nyu/uncategorized.xml", message: "term-less section not last in its school")
  assert(course-filter(fall)((categories: ("course", "school-nyu", "term-1268"))))
  assert(not course-filter(fall)((categories: ("course", "school-nyu", "term-1264"))))
  assert(not course-filter(fall)((categories: ("school-columbia", "term-1268"))))
  assert(not course-filter(fall)((:)))
  assert(course-filter(un)((categories: ("course", "school-nyu"))))
  assert(not course-filter(un)((categories: ("course", "school-nyu", "term-1268"))))
  assert(not course-filter(un)((categories: ("school-columbia",))))
}
