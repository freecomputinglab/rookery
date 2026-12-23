// `courses-table`: the catalog as one table per school and term.

#import "@rookery/core:0.2.1": ideas
#import "sections.typ": course-sections
#import "el.typ": _el

#let _DAYS = (
  mon: "Mon", tue: "Tue", wed: "Wed", thu: "Thu", fri: "Fri", sat: "Sat", sun: "Sun",
)

// "Mon/Wed 09:30–10:45" — weekdays sharing a time slot join with "/", slots
// with "; ", in order of first appearance.
#let _meeting-summary(meetings) = {
  let slots = (:)
  for m in meetings {
    let slot = m.start + "–" + m.end
    let day = _DAYS.at(m.weekday, default: m.weekday)
    if slot in slots { slots.at(slot).push(day) } else { slots.insert(slot, (day,)) }
  }
  slots.pairs().map(((slot, days)) => days.join("/", default: "") + " " + slot).join("; ", default: "")
}

#let _row(row) = {
  let d = row.data
  let withdrawn = d.at("withdrawnAt", default: none) != none
  _el("tr", attrs: (class: "rookery-courses-row" + if withdrawn { " rookery-courses-withdrawn" } else { "" }), {
    _el("td", {
      if row.href == none { row.title } else { link(row.href, row.title) }
      if withdrawn { [ (withdrawn)] }
    })
    _el("td", d.at("section", default: ""))
    _el("td", d.at("instructors", default: ()).join(", ", default: ""))
    _el("td", _meeting-summary(d.at("meetings", default: ())))
  })
}

// A heading per school, a sub-heading per term (`termLabel`) and a row per
// course: linked title, section, instructors, meeting summary. `school` and
// `term` (a term code) narrow the listing. Call inside `context`.
#let courses-table(school: none, term: none) = {
  let rows = ideas(tagged: "course", values: true).filter(r => type(r.at("data", default: none)) == dictionary)
  let sections = course-sections().filter(s => (school == none or s.school == school) and (term == none or s.term == term))
  let last-school = none
  for s in sections {
    if s.school != last-school {
      _el("h2", s.school)
      last-school = s.school
    }
    _el("h3", if s.term == none { "Uncategorized" } else { s.term-label })
    let mine = rows.filter(r => {
      let d = r.data
      d.at("school", default: none) == s.school and d.at("termCode", default: none) == s.term
    })
    _el("table", attrs: (class: "rookery-courses-table"), {
      _el("tr", for h in ("Course", "Section", "Instructors", "Meets") { _el("th", h) })
      for r in mine { _row(r) }
    })
  }
}
