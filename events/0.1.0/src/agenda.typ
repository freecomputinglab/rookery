// `#agenda`: every occurrence and due date in a range, a heading per day.
//
// Rows come from each kind's own JSCalendar converter through core's
// `events(kind: K, format: "standard")`, expanded by `occurrences`. That is how
// events, meetings, todos, cfps and courses appear side by side without this
// package importing any of them. HTML only, like the record block `#event` draws.

#import "@rookery/core:0.2.1" as core
#import "kind.typ": EVENT-KIND
#import "occur.typ": occurrences

#let _DATE = "[weekday repr:long] [day padding:none] [month repr:long] [year]"
#let _CLOCK = "[hour]:[minute]"

#let _day(dt) = datetime(year: dt.year(), month: dt.month(), day: dt.day())

#let _time(o) = if o.all-day { "all day" } else if o.type == "Task" {
  "due " + o.start.display(_CLOCK)
} else if o.end == o.start { o.start.display(_CLOCK) } else if _day(o.end) == _day(o.start) {
  o.start.display(_CLOCK) + "–" + o.end.display(_CLOCK)
} else {
  o.start.display(_CLOCK) + " – " + o.end.display("[day padding:none] [month repr:short], " + _CLOCK)
}

// Every occurrence of every note of `kinds` from `from` to `to`, sorted by
// start. A note several of `kinds` cover (a cfp is also a todo) appears once,
// in the form of the first kind that lists it.
#let agenda-rows(kinds: (EVENT-KIND,), from: none, to: none) = {
  let seen = (:)
  let rows = ()
  for k in kinds {
    for obj in core.events(kind: k, format: "standard") {
      assert(
        obj.at("@type", default: none) in ("Event", "Task", "Group"),
        message: "@rookery/events: agenda: kind " + repr(k.tag) + "'s standard is not JSCalendar",
      )
      for o in occurrences(obj, from: from, to: to) {
        let key = o.uid + "@" + o.start.display()
        if key in seen { continue }
        seen.insert(key, true)
        rows.push(o + (kind: k.tag))
      }
    }
  }
  rows.sorted(key: o => o.start)
}

// `today:` is required, as Typst has no clock: a row whose day is before it is
// marked past.
#let agenda(kinds: (EVENT-KIND,), from: none, to: none, today: none, empty: [Nothing scheduled.]) = context {
  assert(
    type(today) == datetime,
    message: "@rookery/events: agenda needs an explicit `today:` datetime, e.g. `today: datetime(year: 2027, month: 3, day: 4)`. Got " + repr(today),
  )
  let rows = agenda-rows(kinds: kinds, from: from, to: to)
  let names = core.ideas(values: true).map(r => (r.name, true)).to-dict()
  let now = _day(today)
  html.elem("div", attrs: (class: "agenda"), {
    if rows.len() == 0 { html.elem("p", attrs: (class: "agenda-empty"), empty) }
    let days = ()
    for o in rows {
      let d = _day(o.start)
      if days.len() == 0 or days.last().day != d { days.push((day: d, rows: ())) }
      days.last().rows.push(o)
    }
    for (day, rows) in days {
      let past = day < now
      html.elem("section", attrs: (class: "agenda-day"), {
        html.elem("h3", attrs: (class: "agenda-date"), day.display(_DATE))
        html.elem("ul", attrs: (class: "agenda-rows"), for o in rows {
          html.elem("li", attrs: (class: "agenda-row agenda-" + o.kind + if past { " agenda-past" } else { "" }), {
            html.elem("span", attrs: (class: "agenda-time"), _time(o))
            html.elem("span", attrs: (class: "agenda-title"),
              if o.uid in names { link(label("idea:" + o.uid), o.title) } else { o.title })
            if o.locations.len() > 0 {
              html.elem("span", attrs: (class: "agenda-where"), o.locations.join(", "))
            }
          })
        })
      })
    }
  })
}
