// Fixture for `course-sections` and `course-filter`: the courses those
// functions count. Each `typst compile` is its own document, so `units.typ`
// additions do not reach here.
#import "/src/lib.typ": *
#import "@rookery/core:0.2.1": rookery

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

// The nyu/1268 section counts this course, as does any other one in the file.
#course((..sample, name: "bare", tags: facts()))

// No `course-term`: a term-less nyu section.
#course((..sample, name: "no-term", tags: facts("course-term")))

// Sections: two terms at nyu, one at another school.
#let mk(name, school, term, label) = {
  let t = (..facts(), course-school: school, course-term: term, course-term-label: label)
  course((..sample, name: name, tags: t))
}
#mk("sec-a", "nyu", "1264", "Spring 2026")
#mk("sec-b", "nyu", "1268", "Fall 2026")
#mk("sec-b2", "nyu", "1268", "Fall 2026")
#mk("sec-c", "columbia", "20261", "Spring 2026")

#context {
  let ss = course-sections().filter(s => s.school != "nyu" or s.term != none)
  let paths = ss.map(s => s.path)
  // The `bare` and `no-term` courses above also sit in nyu/1268 and nyu/uncategorized.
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
  assert(course-filter(fall)((tags: ("course", "school-nyu", "term-1268"), kinds: (COURSE-KIND.id,))))
  assert(not course-filter(fall)((tags: ("course", "school-nyu", "term-1264"), kinds: (COURSE-KIND.id,))))
  assert(not course-filter(fall)((tags: ("school-columbia", "term-1268"), kinds: (COURSE-KIND.id,))))
  assert(not course-filter(fall)((:)))
  assert(not course-filter(fall)((tags: ("course", "school-nyu", "term-1268"), kinds: ())))
  assert(course-filter(un)((tags: ("course", "school-nyu"), kinds: (COURSE-KIND.id,))))
  assert(not course-filter(un)((tags: ("course", "school-nyu", "term-1268"), kinds: (COURSE-KIND.id,))))
  assert(not course-filter(un)((tags: ("school-columbia",), kinds: (COURSE-KIND.id,))))
}
