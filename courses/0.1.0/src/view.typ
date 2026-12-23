// How a course record is drawn. `course-block` takes the `data` dictionary of a
// course record and omits every block whose data is empty.

#let _WEEKDAYS = (
  mon: "Mon", tue: "Tue", wed: "Wed", thu: "Thu", fri: "Fri", sat: "Sat", sun: "Sun",
)

#let _has(v) = v != none and v != "" and v != () and v != (:)

#let _div(cls, body) = html.elem("div", attrs: (class: "rookery-course-" + cls), body)

#let _meetings(ms) = html.elem("table", attrs: (class: "rookery-course-meetings"), {
  html.elem("tr", {
    for h in ("Day", "Time", "Location") { html.elem("th", h) }
  })
  for m in ms {
    html.elem("tr", {
      html.elem("td", _WEEKDAYS.at(m.weekday, default: m.weekday))
      html.elem("td", m.start + "–" + m.end)
      html.elem("td", { let l = m.at("location", default: none); if l == none { "" } else { l } })
    })
  }
})

#let _reading(r) = html.elem("li", attrs: (class: "rookery-course-reading"), {
  let label = r.at("text", default: none)
  if label == none { label = r.at("id", default: none) }
  label
  let loc = r.at("locator", default: none)
  if loc != none { [, #loc] }
  if r.at("required", default: none) == true { [ (required)] }
})

#let _week(w) = html.elem("li", attrs: (class: "rookery-course-week"), {
  html.elem("strong", "Week " + str(w.number))
  let date = w.at("date", default: none)
  if date != none { [ #date] }
  let topic = w.at("topic", default: none)
  if topic != none { [ — #topic] }
  let notes = w.at("notes", default: none)
  if notes != none { html.elem("p", attrs: (class: "rookery-course-week-notes"), notes) }
  let rs = w.at("readings", default: ())
  if _has(rs) { html.elem("ul", rs.map(_reading).join(default: [])) }
})

#let _assignment(a) = html.elem("li", attrs: (class: "rookery-course-assignment"), {
  a.title
  let due = a.at("due", default: none)
  if due != none { [, due #due] }
  let weight = a.at("weight", default: none)
  if weight != none { [, #calc.round(weight * 100, digits: 1)%] }
})

#let course-block(data) = {
  let get(k) = data.at(k, default: none)
  _div("block", {
    let head = (get("courseCode"), get("section"), get("termLabel")).filter(_has)
    if head.len() > 0 {
      html.elem("p", attrs: (class: "rookery-course-header"), head.join(" · ", default: ""))
    }
    if get("withdrawnAt") != none {
      html.elem("p", attrs: (class: "rookery-course-withdrawn"), "withdrawn")
    }
    if _has(get("instructors")) {
      html.elem("p", attrs: (class: "rookery-course-instructors"), get("instructors").join(", ", default: ""))
    }
    if _has(get("meetings")) { _meetings(get("meetings")) }
    if _has(get("description")) {
      html.elem("p", attrs: (class: "rookery-course-description"), get("description"))
    }
    if _has(get("url")) {
      html.elem("p", attrs: (class: "rookery-course-url"), link(get("url")))
    }
    if _has(get("registrarExtra")) {
      html.elem("dl", attrs: (class: "rookery-course-extra"), {
        for (k, v) in get("registrarExtra") {
          html.elem("dt", k)
          html.elem("dd", v)
        }
      })
    }
    if _has(get("weeks")) {
      html.elem("ol", attrs: (class: "rookery-course-weeks"), get("weeks").map(_week).join(default: []))
    }
    if _has(get("assignments")) {
      html.elem("ul", attrs: (class: "rookery-course-assignments"), get("assignments").map(_assignment).join(default: []))
    }
  })
}
