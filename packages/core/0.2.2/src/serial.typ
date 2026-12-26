// rookery — the JSON form of an idea, as described by `schema.json`.
//
// `idea-to-json` takes one row from `ideas(values: true)` and returns plain
// data: strings, arrays and dictionaries, never content. A kind package puts
// its own payload under `data:` and extends the schema through `allOf`.

#import "pure.typ": _norm, _plain
#import "idea.typ": idea
#import "kind.typ": IDEA-SCHEMA-ID

// `none` stays `none`; a date-only datetime is `YYYY-MM-DD`, one with a time
// is floating local time, `YYYY-MM-DDTHH:MM:SS`: a Typst datetime has no zone,
// so a trailing `Z` would claim UTC falsely. A zone travels as its own key.
#let _date-to-json(d) = {
  if d == none { none } else if d.hour() == none {
    d.display("[year]-[month]-[day]")
  } else {
    d.display("[year]-[month]-[day]T[hour]:[minute]:[second]")
  }
}

// A duration as ISO 8601: whole weeks alone (`P1W`), otherwise days then a time
// part (`P3D`, `PT1H15M`, `P1DT2H`). Sub-second precision is rounded away and
// zero is `PT0S`.
#let _duration-to-json(d) = {
  let total = calc.round(d.seconds())
  let sign = if total < 0 { "-" } else { "" }
  let n = calc.abs(total)
  if n == 0 { return "PT0S" }
  if calc.rem(n, 604800) == 0 { return sign + "P" + str(calc.quo(n, 604800)) + "W" }
  let days = calc.quo(n, 86400)
  let rest = calc.rem(n, 86400)
  let h = calc.quo(rest, 3600)
  let m = calc.quo(calc.rem(rest, 3600), 60)
  let s = calc.rem(rest, 60)
  let time = (if h > 0 { str(h) + "H" } else { "" }) + (if m > 0 { str(m) + "M" } else { "" }) + (if s > 0 { str(s) + "S" } else { "" })
  sign + "P" + (if days > 0 { str(days) + "D" } else { "" }) + (if time != "" { "T" + time } else { "" })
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
  else if t == duration { _duration-to-json(v) }
  else if t == symbol or t == label or t == version { str(v) }
  else if t == color { v.to-hex() }
  // Unit values keep Typst unit syntax by design: "12pt", "45deg", "50%", "1fr".
  else if t == length or t == angle or t == ratio or t == fraction { repr(v) }
  else { v }
}

// A content title reads as the row's `label`, which `ideas()` resolves with
// refs flattened to their targets' names; `_plain` alone drops them. A row
// without a label (hand-built) falls back to `_plain`.
#let idea-to-json(row) = {
  let title = row.at("title", default: none)
  let label = row.at("label", default: none)
  let title = if type(title) == content {
    if type(label) == str and label != "" { label } else { _plain(title) }
  } else { title }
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
    data: _json-value(row.at("data", default: none)),
    kinds: row.at("kinds", default: ()),
  )
}

// The wire form of one row: `idea-to-json` plus the schema it conforms to.
#let idea-event(row) = ("$schema": IDEA-SCHEMA-ID, ..idea-to-json(row))

// One path segment of the static API, written to disk as-is: every character
// stays except ASCII controls, DEL and `/ \ : * ? " < > | % ~`, each of which
// becomes `~XX` with uppercase hex. `~` is escaped too, so the map is
// injective and two names never share a file (apart from case, on a
// case-insensitive file system). A client percent-encodes the segment once
// for the URL. `segment` in `tools/crates/api/src/lib.rs` applies the same
// rule.
#let _api-segment(s) = {
  let hex = "0123456789ABCDEF"
  let unsafe = "/\\:*?\"<>|%~"
  s.codepoints().map(c => {
    let n = str.to-unicode(c)
    if n < 32 or n == 127 or unsafe.contains(c) {
      "~" + hex.at(calc.quo(n, 16)) + hex.at(calc.rem(n, 16))
    } else {
      c
    }
  }).join()
}

// A full idea (`idea-event` output) reduced to the listing form: no tag
// values, relations, body or data.
#let idea-summary(full) = (
  name: full.name,
  title: full.title,
  tags: full.tags.keys().sorted(),
  kinds: full.kinds,
  created: full.created,
  href: full.href,
)

// Inverse of `_date-to-json`. A time with no zone, `Z` or `+00:00` is taken
// as written: shifting a zone silently would change the day a note is filed under.
#let date-from-json(s) = {
  if s == none { return none }
  let bad = () => panic("@rookery/core: cannot parse date " + repr(s) + "; expected YYYY-MM-DD or YYYY-MM-DDTHH:MM:SS, optionally with Z or +00:00")
  if type(s) != str { bad() }
  let m = s.match(regex("^(\d{4})-(\d{2})-(\d{2})$"))
  if m != none {
    let c = m.captures
    return datetime(year: int(c.at(0)), month: int(c.at(1)), day: int(c.at(2)))
  }
  let m = s.match(regex("^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})(?:\.\d+)?(Z|[+-]\d{2}:\d{2})?$"))
  if m == none { bad() }
  let c = m.captures
  if c.at(6) not in (none, "Z", "+00:00") { bad() }
  datetime(
    year: int(c.at(0)), month: int(c.at(1)), day: int(c.at(2)),
    hour: int(c.at(3)), minute: int(c.at(4)), second: int(c.at(5)),
  )
}

// A date truncated to its day, the precision `created` has everywhere else.
// Mixed precisions do not compare, so a feed sorting notes by date needs one.
#let day-of(d) = if d == none { none } else { datetime(year: d.year(), month: d.month(), day: d.day()) }

#let _idea-json-keys = ("$schema", "name", "title", "tags", "created", "from", "descends", "href", "body", "data", "kinds")

// Mints a note from a dictionary shaped like `schema.json`. `mint`
// lets a kind package supply its own minting function in place of `idea`.
// `body: auto` evaluates the JSON `body` string as markup, else the note is empty.
#let idea-from-json(d, mint: idea, body: auto, ..args) = {
  assert(
    type(d) == dictionary and type(d.at("name", default: none)) == str,
    message: "@rookery/core: idea-from-json needs a dictionary with a string `name`",
  )
  assert(
    args.pos().len() == 0,
    message: "@rookery/core: idea-from-json takes no positional arguments; pass the prose as `body:`",
  )
  for k in d.keys() {
    assert(k in _idea-json-keys, message: "@rookery/core: idea-from-json: unknown key `" + k + "` in note " + repr(d.name))
  }
  let b = if type(body) == content { body } else if type(d.at("body", default: none)) == str {
    eval(d.body, mode: "markup")
  } else { [] }
  mint(
    d.name,
    title: d.at("title", default: none),
    tags: d.at("tags", default: (:)),
    created: day-of(date-from-json(d.at("created", default: none))),
    from: d.at("from", default: ()),
    descends: d.at("descends", default: ()),
    data: d.at("data", default: none),
    ..args,
    b,
  )
}
