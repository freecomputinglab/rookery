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

// Terms that slug alike share one section, shown with the first spelling.
#course((..sample, name: "merge-a", tags: (..facts("course-school", "course-term"), "course-school": "MergeU", "course-term": "2027 F")))
#course((..sample, name: "merge-b", tags: (..facts("course-school", "course-term"), "course-school": "MergeU", "course-term": "2027-f")))

#context {
  let merged = course-sections().filter(s => s.school == "MergeU")
  assert.eq(merged.len(), 1)
  assert.eq(merged.first().count, 2)
  assert.eq(merged.first().path, "courses/mergeu/2027-f.xml")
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

// The JSCalendar form: a Group of meeting Events, week Events and assignment Tasks.
#import "/src/standard.typ": course-to-jscalendar
#let std-row(tags: sample.tags, data: sample.data) = (
  name: sample.name, tags-dict: tags, data: data, created: datetime(year: 2026, month: 12, day: 23),
)
#let with-tags(extra) = sample.tags + extra

#let g = course-to-jscalendar(std-row(tags: with-tags(("course-start": "2026-09-02", "course-end": "2026-12-16", "course-url": "https://example.edu/econ-ub-2"))))
#assert.eq(g.at("@type"), "Group")
#assert.eq(g.uid, sample.name)
#assert.eq(g.title, "Intro to Macroeconomics")
#assert.eq(g.description, "Output, inflation and unemployment.")
#assert.eq(g.updated, "2026-12-21T09:30:00Z")
#assert.eq(g.keywords, ("school-nyu": true, "term-1268": true))
#assert.eq(g.links.l1.href, "https://example.edu/econ-ub-2")
#assert.eq(g.links.l1.rel, "describedby")
#assert.eq(g.at("fcl.ohrg.org:courses").courseCode, "ECON-UB 2")
#assert.eq(g.at("fcl.ohrg.org:courses").registrarExtra, (credits: "4"))
// One meeting Event (both slots share a time and room), one week, one assignment.
#assert.eq(g.entries.map(e => e.at("@type")), ("Event", "Event", "Task"))
#let m = g.entries.first()
#assert.eq(m.uid, sample.name + "/meeting-1")
#assert.eq(m.start, "2026-09-02T09:30:00")
#assert.eq(m.duration, "PT1H15M")
#assert.eq(m.recurrenceRules.first().byDay.map(d => d.day), ("mo", "we"))
#assert.eq(m.recurrenceRules.first().until, "2026-12-16T23:59:59")
#assert.eq(m.locations.at("1").name, "Tisch 201")
#assert.eq(m.participants.p1.roles, (chair: true))
#assert.eq(m.participants.p2.name, "Alan Turing")
#assert("status" not in m and "timeZone" not in m)
#let w = g.entries.at(1)
#assert.eq(w.uid, sample.name + "/week-1")
#assert.eq((w.start, w.duration, w.showWithoutTime), ("2026-09-02T00:00:00", "P1W", true))
#assert.eq(w.title, "Week 1: National accounts")
#assert.eq(w.description, "Bring a calculator.")
#assert.eq(w.at("fcl.ohrg.org:courses").week, 1)
#assert.eq(w.at("fcl.ohrg.org:courses").readings.len(), 2)
#let a = g.entries.at(2)
#assert.eq((a.uid, a.title, a.due, a.showWithoutTime), (sample.name + "/assignment-1", "Problem set 1", "2026-10-01T00:00:00", true))
#assert.eq(a.at("fcl.ohrg.org:courses").weight, 0.2)
#assert("relatedTo" not in a, message: "an assignment relates only to a week that is exported")

// Two slots with different times give two meeting Events; weeks chain with `next`
// and an assignment names its week with `parent`; the start moves to the first
// matching weekday on or after the anchor.
#let slots = (
  (weekday: "tue", start: "10:00", end: "11:00", location: "A"),
  (weekday: "thu", start: "13:00", end: "14:30", location: none),
)
#let two = course-to-jscalendar(std-row(
  tags: with-tags(("course-start": "2026-09-02")),
  data: (
    ..sample.data, meetings: slots,
    weeks: (
      (number: 1, date: "2026-09-02"), (number: 2, date: "2026-09-09"), (number: 3),
    ),
    assignments: ((title: "P", due: "2026-09-20", week: 2),),
  ),
))
#assert.eq(two.entries.map(e => e.at("@type")), ("Event", "Event", "Event", "Event", "Task"))
#assert.eq(two.entries.at(0).start, "2026-09-08T10:00:00")
#assert.eq(two.entries.at(1).start, "2026-09-03T13:00:00")
#assert.eq(two.entries.at(0).recurrenceRules.first().until, "2026-09-09T23:59:59")
#assert("locations" not in two.entries.at(1))
#assert.eq(two.entries.at(2).relatedTo.at(sample.name + "/week-2"), ("@type": "Relation", relation: (next: true)))
#assert.eq(two.entries.at(4).relatedTo.at(sample.name + "/week-2").relation, (parent: true))
#assert(sample.name + "/week-3" not in two.entries.map(e => e.uid), message: "an undated week is dropped")

// A withdrawn course cancels its meetings.
#let gone = course-to-jscalendar(std-row(tags: with-tags(("course-start": "2026-09-02", "course-withdrawn": "2026-12-01T00:00:00Z"))))
#assert.eq(gone.entries.first().status, "cancelled")

// No start/end tags: the first and last dated week anchor the meetings.
#let weekly = course-to-jscalendar(std-row())
#assert.eq(weekly.entries.first().start, "2026-09-02T09:30:00")
#assert.eq(weekly.entries.first().recurrenceRules.first().until, "2026-09-02T23:59:59")

// No anchor at all: no meeting Events, and the meetings ride under the vendor property.
#let loose = course-to-jscalendar(std-row(data: (..sample.data, weeks: ())))
#assert.eq(loose.entries.map(e => e.at("@type")), ("Task",))
#assert.eq(loose.at("fcl.ohrg.org:courses").meetings.len(), 2)

// A row minted through `#course` and read back from `ideas(values: true)` exports
// the same Group; its `course-start`/`course-end` tags arrive as the minted values.
#let minted = (..sample, name: "minted", tags: (..facts(), "course-start": "2026-09-02", "course-end": "2026-12-16"))
#course(minted)

#context {
  let row = ideas(values: true).find(r => r.name == "minted")
  let g = course-to-jscalendar(row)
  assert.eq(g.uid, "minted")
  let m = g.entries.first()
  assert.eq(m.uid, "minted/meeting-1")
  assert.eq(m.start, "2026-09-02T09:30:00")
  assert.eq(m.recurrenceRules.first().until, "2026-12-16T23:59:59")
}
