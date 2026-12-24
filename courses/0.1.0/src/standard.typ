// The `course` kind's open standard: a course as a JSCalendar `Group` (RFC 8984
// §5.3) of meeting Events, one Event per dated week and one Task per
// assignment. Nothing is stored for it: scalar facts come from the `course-*`
// tags, nested material from `data`.
//
// Times are floating. Meetings are anchored on the section's first and last
// day (`course-start`/`course-end`), else on the first and last dated week;
// with no anchor the meetings ride verbatim under the Group's vendor property
// and no meeting Events are emitted. Facts JSCalendar has no property for go
// under `fcl.ohrg.org:courses`.

#import "@rookery/core:0.2.1": jscal-utc, date-from-json, day-of
#import "@rookery/events:0.1.0": jscal-event, jscal-task, jscal-group, jscal-rule

#let _VENDOR = "fcl.ohrg.org:courses"
#let _DAYS = ("mon", "tue", "wed", "thu", "fri", "sat", "sun")
#let _NDAY = ("mo", "tu", "we", "th", "fr", "sa", "su")

#let _present(v) = v != none and v != "" and v != () and v != (:)

// A tag or data date, written as a string or already a datetime, as a bare date.
#let _date(v) = if v == none { none } else if type(v) == str { day-of(date-from-json(v)) } else { day-of(v) }

#let _clock(s, on) = datetime(
  year: on.year(), month: on.month(), day: on.day(),
  hour: int(s.slice(0, 2)), minute: int(s.slice(3, 5)), second: 0,
)

#let _relation(rel) = ("@type": "Relation", relation: ((rel): true))

// The first date on or after `anchor` that falls on one of `days` (indices into `_DAYS`).
#let _first-on(anchor, days) = {
  let ahead = days.map(d => calc.rem(d - (anchor.weekday() - 1) + 7, 7))
  anchor + duration(days: calc.min(..ahead))
}

#let course-to-jscalendar(row) = {
  let tags = row.tags-dict
  let data = row.at("data", default: none)
  assert(
    type(data) == dictionary,
    message: "@rookery/courses: note " + repr(row.name) + " has no course `data`",
  )
  let name = row.name
  let created = row.at("created", default: none)
  let updated-at = date-from-json(data.at("updatedAt", default: none))
  let updated = if updated-at != none { updated-at } else { created }
  let title = data.name

  let weeks = data.at("weeks", default: ()).filter(w => _date(w.at("date", default: none)) != none)
  let start = _date(tags.at("course-start", default: none))
  let end = _date(tags.at("course-end", default: none))
  if start == none and weeks.len() > 0 { start = _date(weeks.first().date) }
  if end == none and weeks.len() > 0 { end = _date(weeks.last().date) }

  let chairs = tags.at("course-instructors", default: ()).enumerate().map(((i, n)) => (
    "p" + str(i + 1),
    ("@type": "Participant", name: n, roles: (chair: true)),
  )).to-dict()
  let status = if tags.at("course-withdrawn", default: none) != none { "cancelled" } else { none }

  let entries = (:)
  let meetings = data.at("meetings", default: ())
  if start != none {
    // One Event per distinct (start, end, location), weekly on the weekdays sharing it.
    let slots = ()
    for m in meetings {
      let key = (m.start, m.end, m.at("location", default: none))
      let at = slots.position(s => s.key == key)
      if at == none { slots.push((key: key, days: (_DAYS.position(d => d == m.weekday),))) } else {
        slots.at(at).days.push(_DAYS.position(d => d == m.weekday))
      }
    }
    for (i, s) in slots.enumerate() {
      let (from, to, where) = s.key
      let day = _first-on(start, s.days)
      let first = _clock(from, day)
      let ends = _clock(to, day)
      let rule = jscal-rule((every: "week", on: s.days.sorted().map(d => _NDAY.at(d))) + if end != none { (until: end) } else { (:) })
      let event = jscal-event(
        name + "/meeting-" + str(i + 1),
        title,
        first,
        duration: ends - first,
        rules: (rule,),
        locations: if where == none { () } else { (where,) },
        status: status,
        extra: if chairs.len() > 0 { (participants: chairs) } else { (:) },
      )
      entries.insert("meeting-" + str(i + 1), event)
    }
  }

  let week-key(w) = "week-" + str(w.number)
  for (i, w) in weeks.enumerate() {
    let topic = w.at("topic", default: none)
    let notes = w.at("notes", default: none)
    let vendor = (week: w.number)
    let readings = w.at("readings", default: ())
    if readings.len() > 0 { vendor.insert("readings", readings) }
    let extra = (:)
    if _present(notes) { extra.insert("description", notes) }
    if i + 1 < weeks.len() {
      extra.insert("relatedTo", (name + "/" + week-key(weeks.at(i + 1)): _relation("next")))
    }
    extra.insert(_VENDOR, vendor)
    entries.insert(week-key(w), jscal-event(
      name + "/" + week-key(w),
      "Week " + str(w.number) + if _present(topic) { ": " + topic } else { "" },
      _date(w.date),
      duration: duration(weeks: 1),
      extra: extra,
    ))
  }

  for (i, a) in data.at("assignments", default: ()).enumerate() {
    let extra = (:)
    let desc = a.at("description", default: none)
    if _present(desc) { extra.insert("description", desc) }
    let wk = a.at("week", default: none)
    let parent = if wk == none { none } else { weeks.find(w => w.number == wk) }
    if parent != none { extra.insert("relatedTo", (name + "/" + week-key(parent): _relation("parent"))) }
    let weight = a.at("weight", default: none)
    if weight != none { extra.insert(_VENDOR, (weight: weight)) }
    let key = "assignment-" + str(i + 1)
    entries.insert(key, jscal-task(name + "/" + key, a.title, due: _date(a.at("due", default: none)), extra: extra))
  }

  let vendor = (:)
  for (key, tag) in (
    school: "course-school", termCode: "course-term", termLabel: "course-term-label",
    registrarKey: "course-registrar-key", courseCode: "course-code", section: "course-section",
  ) {
    let v = tags.at(tag, default: none)
    if v != none { vendor.insert(key, v) }
  }
  if _present(data.at("registrarExtra", default: none)) { vendor.insert("registrarExtra", data.registrarExtra) }
  if start == none and meetings.len() > 0 { vendor.insert("meetings", meetings) }

  let extra = (:)
  let url = tags.at("course-url", default: none)
  if url != none { extra.insert("links", (l1: ("@type": "Link", href: url, rel: "describedby"))) }
  extra.insert(_VENDOR, vendor)
  jscal-group(
    name,
    title,
    entries.values(),
    updated: updated,
    description: if _present(data.at("description", default: none)) { data.description } else { none },
    keywords: tags.keys().filter(k => k.starts-with("school-") or k.starts-with("term-")),
    extra: extra,
  )
}
