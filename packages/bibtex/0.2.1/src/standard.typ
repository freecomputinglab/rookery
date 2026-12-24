// The `citation` kind's open standard: a citation idea as a CSL-JSON item,
// the format citeproc, Pandoc and Zotero read.

#import "@rookery/core:0.2.1": idea-to-json
#import "format.typ": _split-names, _whole-braced, _strip-braces

#let _TYPES = (
  article: "article-journal",
  book: "book",
  inproceedings: "paper-conference",
  conference: "paper-conference",
  incollection: "chapter",
  inbook: "chapter",
  phdthesis: "thesis",
  mastersthesis: "thesis",
  techreport: "report",
  online: "webpage",
  unpublished: "manuscript",
  misc: "document",
)

// A name wholly in braces is a literal; `Family, Given` and `Given Family` are
// split, with any partial braces (`{von} Neumann`) just dropped.
#let _name(s) = {
  let s = s.trim()
  if _whole-braced(s) { return (literal: _strip-braces(s).trim()) }
  let s = _strip-braces(s)
  if "," in s {
    let (family, ..rest) = s.split(",")
    return (family: family.trim(), given: rest.join(",").trim())
  }
  let words = s.split(regex("\s+"))
  if words.len() == 1 { return (family: words.first()) }
  (family: words.last(), given: words.slice(0, -1).join(" "))
}

#let _names(s) = _split-names(s).map(_name)

#let citation-to-csl(row) = {
  let j = idea-to-json(row)
  let t = j.tags
  // CSL-JSON requires `id`, and a custom `mint:` can build a row without a key.
  assert(
    "citation-key" in t,
    message: "@rookery/bibtex: citation '" + str(j.name) + "' has no citation-key tag, so it has no CSL-JSON id.",
  )
  let out = (
    id: t.at("citation-key"),
    type: _TYPES.at(t.at("citation-type", default: "misc"), default: "document"),
  )
  if j.title != none { out.insert("title", j.title) }
  for (tag, key) in (
    ("citation-author", "author"),
    ("citation-editor", "editor"),
    ("citation-translator", "translator"),
  ) {
    if tag in t { out.insert(key, _names(t.at(tag))) }
  }
  if "citation-year" in t {
    let y = t.at("citation-year").trim()
    out.insert("issued", if y != "" and y.codepoints().all(c => c.match(regex("^[0-9]$")) != none) {
      ("date-parts": ((int(y),),))
    } else { (literal: y) })
  }
  for (tag, key) in (
    ("citation-container", "container-title"),
    ("citation-publisher", "publisher"),
    ("citation-volume", "volume"),
    ("citation-pages", "page"),
    ("citation-doi", "DOI"),
    ("citation-url", "URL"),
  ) {
    if tag in t { out.insert(key, t.at(tag)) }
  }
  out
}
