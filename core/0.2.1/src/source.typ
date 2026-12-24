// rookery — `idea-source`, a `@rheo/feeds` source built on `ideas()`.
//
// A source is a plain function `cfg => array of entries`; core does not import
// `@rheo/feeds`. Entries carry the same `id`, `title` and `page` as the
// `<feeds:item>` beacon, so a feed switched between the two keeps its entries'
// identity. With `calendar: true` each entry also carries the kind's
// `standard` output, which an iCalendar feed reads.

#import "data.typ": ideas
#import "urls.typ": idea-key

// Pure: takes `ideas(values: true)` rows, returns feed entries.
#let _idea-entries(rows, kind: none, where: none, updated: none, calendar: false) = {
  let out = ()
  for row in rows {
    if kind != none and kind.id not in row.at("kinds", default: ()) { continue }
    if where != none and not where(row) { continue }
    if row.page == none or row.created == none { continue }
    let label = row.at("label", default: none)
    let entry = (
      id: idea-key(row.name),
      title: if label == none { row.name } else { label },
      page: row.page,
      published: row.created,
      updated: if updated == none { row.created } else { updated(row) },
      categories: row.tags,
    )
    if calendar {
      let cal = (kind.standard)(row)
      if cal == none { continue }
      entry.insert("calendar", cal)
    }
    out.push(entry)
  }
  out
}

#let idea-source(kind: none, tagged: none, match: "any", where: none, updated: none, calendar: false) = {
  assert(
    kind == none or (type(kind) == dictionary and type(kind.at("id", default: none)) == str),
    message: "@rookery/core: idea-source: `kind` must be none or a kind (a dictionary with a string `id`) — got " + repr(kind),
  )
  assert(where == none or type(where) == function, message: "@rookery/core: idea-source: `where` must be none or a function")
  assert(updated == none or type(updated) == function, message: "@rookery/core: idea-source: `updated` must be none or a function")
  assert(type(calendar) == bool, message: "@rookery/core: idea-source: `calendar` must be a bool")
  if calendar {
    assert(
      kind != none and type(kind.at("standard", default: none)) == function,
      message: "@rookery/core: idea-source: `calendar: true` needs a `kind` whose `standard` is a function",
    )
  }
  cfg => _idea-entries(
    ideas(values: true, tagged: tagged, match: match),
    kind: kind, where: where, updated: updated, calendar: calendar,
  )
}
