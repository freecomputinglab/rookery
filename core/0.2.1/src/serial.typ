// rookery — the JSON form of an idea, as described by `schema/idea.schema.json`.
//
// `idea-to-json` takes one row from `ideas(values: true)` and returns plain
// data: strings, arrays and dictionaries, never content. A kind package puts
// its own payload under `data:` and extends the schema through `allOf`.

#import "pure.typ": _norm, _plain

// `none` stays `none`; a date-only datetime is `YYYY-MM-DD`, one with a time
// is RFC 3339 in UTC.
#let _date-to-json(d) = {
  if d == none { none } else if d.hour() == none {
    d.display("[year]-[month]-[day]")
  } else {
    d.display("[year]-[month]-[day]T[hour]:[minute]:[second]Z")
  }
}

// A tag value reduced to what JSON can hold. Functions have no JSON form and
// yield `none`; `_tag-to-json` callers drop them before the key is kept.
#let _json-value(v) = {
  let t = type(v)
  if t == content { _plain(v) }
  else if t == datetime { _date-to-json(v) }
  else if t == array { v.filter(x => type(x) != function).map(_json-value) }
  else if t == dictionary {
    let out = (:)
    for (k, x) in v { if type(x) != function { out.insert(k, _json-value(x)) } }
    out
  }
  else if t == symbol or t == label or t == version or t == duration or t == length or t == angle or t == ratio or t == fraction or t == color { repr(v) }
  else { v }
}

#let idea-to-json(row) = {
  let title = row.at("title", default: none)
  let title = if type(title) == content { _plain(title) } else { title }
  let tags = (:)
  for (k, v) in row.at("tags-dict", default: (:)) {
    if type(v) != function { tags.insert(k, _json-value(v)) }
  }
  (
    name: row.name,
    title: title,
    tags: tags,
    created: _date-to-json(row.at("created", default: none)),
    from: row.at("from", default: ()).map(_norm),
    descends: row.at("descends", default: ()).map(_norm),
    href: row.at("href", default: none),
    body: none,
    data: row.at("data", default: none),
  )
}
