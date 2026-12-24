// The catalog's school/term sections, for advertising one Atom feed per
// section. Everything here is plain data: a project spreads it into
// `@rheo/feeds`'s `feed(..)`, so this package carries no feeds import.

#import "@rookery/core:0.2.1": ideas
#import "kind.typ": COURSE-KIND

// Every distinct (school, termCode) among course notes, sorted by school then
// term code descending (a section without a term last). Call inside `context`.
#let course-sections() = {
  let seen = (:)
  for row in ideas(tagged: "course", values: true) {
    let data = row.at("data", default: none)
    if type(data) != dictionary or type(data.at("school", default: none)) != str { continue }
    let term = data.at("termCode", default: none)
    let key = data.school + "/" + if term == none { "" } else { term }
    if key in seen {
      seen.at(key).count += 1
      continue
    }
    let label = data.at("termLabel", default: none)
    let shown = if term == none { "uncategorized" } else if label != none { label } else { term }
    seen.insert(key, (
      school: data.school,
      term: term,
      term-label: if term == none { none } else if label != none { label } else { term },
      tag: if term == none { none } else { "term-" + term },
      school-tag: "school-" + data.school,
      path: "courses/" + data.school + "/" + if term == none { "uncategorized" } else { term } + ".xml",
      title: data.school + " — " + shown,
      count: 1,
    ))
  }
  // Two stable sorts: term descending (none last), then school ascending.
  // Term codes compare as strings; registrar codes are fixed-width.
  let by-term = seen.values().sorted(key: s => if s.term == none { "" } else { s.term }).rev()
  by-term.sorted(key: s => s.school)
}

// A predicate over an `ideas()` row, for `idea-source(where: ..)`. The row
// must be a course. A section with a term accepts its school tag and term tag.
// A section without one accepts its school tag when the row carries no `term-`
// tag at all.
#let course-filter(section) = row => {
  if COURSE-KIND.id not in row.at("kinds", default: ()) { return false }
  let tags = row.at("tags", default: ())
  if section.school-tag not in tags { return false }
  if section.tag != none { section.tag in tags } else {
    tags.filter(c => c.starts-with("term-")).len() == 0
  }
}
