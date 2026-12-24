// The catalog's school/term sections, for advertising one Atom feed per
// section. Everything here is plain data: a project spreads it into
// `@rheo/feeds`'s `feed(..)`, so this package carries no feeds import.

#import "@rookery/core:0.2.1": ideas
#import "kind.typ": COURSE-KIND
#import "slug.typ": _slug

// Every distinct (`course-school`, `course-term`) among course notes, merging
// spellings that slug alike (the first spelling is displayed), sorted by school then
// term code descending (a section without a term last). Call inside `context`.
#let course-sections() = {
  let seen = (:)
  for row in ideas(tagged: "course", values: true) {
    let tags = row.tags-dict
    let school = tags.at("course-school", default: none)
    if type(school) != str { continue }
    let term = tags.at("course-term", default: none)
    let key = _slug(school) + "/" + if term == none { "" } else { _slug(term) }
    if key in seen {
      seen.at(key).count += 1
      continue
    }
    let label = tags.at("course-term-label", default: none)
    let shown = if term == none { "uncategorized" } else if label != none { label } else { term }
    seen.insert(key, (
      school: school,
      term: term,
      term-label: if term == none { none } else if label != none { label } else { term },
      tag: if term == none { none } else { "term-" + _slug(term) },
      school-tag: "school-" + _slug(school),
      path: "courses/" + _slug(school) + "/" + if term == none { "uncategorized" } else { _slug(term) } + ".xml",
      title: school + " — " + shown,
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
