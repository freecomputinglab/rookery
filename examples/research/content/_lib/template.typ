// The bibliography, the citation constructors and the show rule every page
// shares. Citation notes are tagged `lineage` from the `keywords` field of
// each entry in `references.bib`.
#import "/content/_lib/rookery.typ": *

#let BIBTEX = bibtex(read("../references.bib"), keywords: "all")
#let citation = BIBTEX.citation

#let NAV = (("index", "Reading"), ("written", "Written"), ("references", "References"), ("deck", "Deck"))

#let site-header() = html.elem("header", attrs: (class: "site-header"))[
  #html.elem("nav")[
    #for (handle, name) in NAV [#link(label(handle))[#name] ]
  ]
  #search-modal()
]

// A named top-level function: the page template is read back from
// document-wide state, so an inline closure would differ per page. It appends
// the bibliographic record to every citation note and leaves written ideas
// alone.
#let citation-page(id: none, note: (:), doc) = {
  doc
  if id != none and "citation" in note.at("tags", default: ()) {
    (BIBTEX.fields)(id.split(":").last())
  }
}

#let template(doc) = {
  show: rookery.with(
    idea-page-template: citation-page,
    bibliography: arguments(bytes(read("../references.bib")), style: "chicago-author-date"),
  )
  context if target() == "html" { site-header() }
  doc
}
