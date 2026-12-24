// How a course record is drawn. `course-block` takes a course record's `tags`
// and `data` dictionaries and omits every block whose value is empty.

#import "el.typ": _el

#let _WEEKDAYS = (
  mon: "Mon", tue: "Tue", wed: "Wed", thu: "Thu", fri: "Fri", sat: "Sat", sun: "Sun",
)

#let _has(v) = v != none and v != "" and v != () and v != (:)

#let _div(cls, body) = _el("div", attrs: (class: "rookery-course-" + cls), body)

#let _meetings(ms) = _el("table", attrs: (class: "rookery-course-meetings"), {
  _el("tr", {
    for h in ("Day", "Time", "Location") { _el("th", h) }
  })
  for m in ms {
    _el("tr", {
      _el("td", _WEEKDAYS.at(m.weekday, default: m.weekday))
      _el("td", m.start + "–" + m.end)
      _el("td", { let l = m.at("location", default: none); if l == none { "" } else { l } })
    })
  }
})

#let _reading(r) = _el("li", attrs: (class: "rookery-course-reading"), {
  let label = r.at("text", default: none)
  if label == none { label = r.at("id", default: none) }
  label
  let loc = r.at("locator", default: none)
  if loc != none { [, #loc] }
  if r.at("required", default: none) == true { [ (required)] }
})

#let _week(w) = _el("li", attrs: (class: "rookery-course-week"), {
  _el("strong", "Week " + str(w.number))
  let date = w.at("date", default: none)
  if date != none { [ #date] }
  let topic = w.at("topic", default: none)
  if topic != none { [ — #topic] }
  let notes = w.at("notes", default: none)
  if notes != none { _el("p", attrs: (class: "rookery-course-week-notes"), notes) }
  let rs = w.at("readings", default: ())
  if _has(rs) { _el("ul", rs.map(_reading).join(default: [])) }
})

#let _assignment(a) = _el("li", attrs: (class: "rookery-course-assignment"), {
  a.title
  let due = a.at("due", default: none)
  if due != none { [, due #due] }
  let weight = a.at("weight", default: none)
  if weight != none { [, #calc.round(weight * 100, digits: 1)%] }
})

#let course-block(tags, data) = {
  let tag(k) = tags.at("course-" + k, default: none)
  let get(k) = data.at(k, default: none)
  _div("block", {
    let head = (tag("code"), tag("section"), tag("term-label")).filter(_has)
    if head.len() > 0 {
      _el("p", attrs: (class: "rookery-course-header"), head.join(" · ", default: ""))
    }
    if tag("withdrawn") != none {
      _el("p", attrs: (class: "rookery-course-withdrawn"), "withdrawn")
    }
    if _has(tag("instructors")) {
      _el("p", attrs: (class: "rookery-course-instructors"), tag("instructors").join(", ", default: ""))
    }
    if _has(get("meetings")) { _meetings(get("meetings")) }
    if _has(get("description")) {
      _el("p", attrs: (class: "rookery-course-description"), get("description"))
    }
    if _has(tag("url")) {
      _el("p", attrs: (class: "rookery-course-url"), link(tag("url")))
    }
    if _has(get("registrarExtra")) {
      _el("dl", attrs: (class: "rookery-course-extra"), {
        for (k, v) in get("registrarExtra") {
          _el("dt", k)
          _el("dd", v)
        }
      })
    }
    if _has(get("weeks")) {
      _el("ol", attrs: (class: "rookery-course-weeks"), get("weeks").map(_week).join(default: []))
    }
    if _has(get("assignments")) {
      _el("ul", attrs: (class: "rookery-course-assignments"), get("assignments").map(_assignment).join(default: []))
    }
  })
}
