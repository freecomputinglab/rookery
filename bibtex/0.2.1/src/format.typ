// Deriving a citation note's title from a parsed BibTeX entry, and reading
// back the key a `#citation` call was written with.

// The BibTeX key a `#citation` was written with. `@key` is the form to write —
// Typst parses it as a `ref`, so a key that is not in the bibliography is caught
// by Typst's own checking as well as by the missing-key assert once the
// bibliography is consulted — with a bare label or a string taken too, for a
// call that computes its key.
#let cite-key(r) = {
  if type(r) == str { return r }
  if type(r) == label { return str(r) }
  if type(r) == content and r.func() == ref { return str(r.target) }
  panic("citation: expected `@key`, a label or a string, got " + repr(r))
}

// Whether the whole of `s` is one brace group: `{World Health Organization}`,
// but not `{von} Neumann` or `{A} and {B}`, whose first brace closes early.
#let _whole-braced(s) = {
  let s = s.trim()
  if not (s.starts-with("{") and s.ends-with("}")) { return false }
  let depth = 0
  let cs = s.clusters()
  for (i, c) in cs.enumerate() {
    if c == "{" { depth += 1 } else if c == "}" {
      depth -= 1
      if depth == 0 and i < cs.len() - 1 { return false }
    }
  }
  depth == 0
}

#let _strip-braces(s) = s.replace("{", "").replace("}", "")

// Splits an author list on ` and ` outside braces.
#let _split-names(s) = {
  let out = ()
  let cur = ""
  for part in s.split(" and ") {
    cur = if cur == "" { part } else { cur + " and " + part }
    let open = cur.clusters().filter(c => c == "{").len()
    let close = cur.clusters().filter(c => c == "}").len()
    if open == close {
      out.push(cur)
      cur = ""
    }
  }
  if cur != "" { out.push(cur) }
  out
}

// Splits on whitespace outside brace groups, so `{Le Guin}` is one word.
#let _words(s) = {
  let out = ()
  let cur = ""
  let depth = 0
  for c in s.clusters() {
    if c == "{" { depth += 1 } else if c == "}" { depth -= 1 }
    if depth == 0 and c.match(regex("^\\s$")) != none {
      if cur != "" { out.push(cur) }
      cur = ""
    } else { cur += c }
  }
  if cur != "" { out.push(cur) }
  out
}

// The last word of an unsplit name, plus a braced word just before it:
// `{von} Neumann` is one surname.
#let _last-word(s) = {
  let ws = _words(s)
  if ws.len() == 0 { return "" }
  let tail = ws.pop()
  if ws.len() > 0 and _whole-braced(ws.last()) { tail = ws.last() + " " + tail }
  _strip-braces(tail)
}

// Surnames, in the order the entry lists them. BibTeX writes an author list as
// `Last, First and Last, First`, but a Zotero export can also emit `First Last`
// where the record has no split name — hence the two branches. The unsplit one
// takes the LAST WORD, so `Ursula Le Guin` reads as `Guin`: a particle is only
// knowable from the comma form, which is what a record with a split name gives.
#let _surnames(names) = {
  if names == none { return () }
  _split-names(names)
    .map(a => {
      let a = a.trim()
      if _whole-braced(a) { return _strip-braces(a).trim() }
      if a.contains(",") { _strip-braces(a).split(",").first().trim() } else { _last-word(a) }
    })
    .filter(s => s != "")
}

// Two names read as a pair, three or more as the first plus `et al.` — the same cut
// a reader's eye makes, and the note's title is a shelf label rather than a
// reference.
#let _byline(names) = {
  if names.len() == 0 {
    none
  } else if names.len() == 1 {
    names.first()
  } else if names.len() == 2 {
    names.join(" and ")
  } else {
    names.first() + " et al."
  }
}

// What a citation note is CALLED: `Badiou, Ethics (2002)`.
//
// `shorttitle` FIRST, which is why Better BibTeX's own field is worth having: the
// full title of the Badiou is `Ethics: An Essay on the Understanding of Evil`, and
// a rookery row, a browser tab and an `@idea:` link all want the two syllables the
// book is known by. The full title is the fallback, not the other way round.
//
// `editor` stands in for a missing `author` — an edited collection is cited by the
// people who made it — and every part is optional: an entry with nothing but a
// title yields the title, and one with no title at all yields `none`, which is
// rookery's own "this note has no authored title" and leaves it to derive a label
// from the body.
#let bib-title(entry) = {
  let work = entry.at("shorttitle", default: entry.at("title", default: none))
  if work == none { return none }
  let by = _byline(_surnames(entry.at("author", default: entry.at("editor", default: none))))
  let year = entry.at("year", default: none)
  [#if by != none [#by, ]#emph(work)#if year != none [ (#year)]]
}
