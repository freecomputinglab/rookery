// The page chrome and the constructors every page shares: the show rule, a
// fixed `TODAY`, the bibliography and the meeting factory.
#import "/content/_lib/rookery.typ": *

// Typst has no wall clock, so every dated view takes its reference date from
// here and the site builds the same way every time.
#let TODAY = datetime(year: 2026, month: 9, day: 1)

// Each entry's `keywords` field becomes a tag on its citation note, so a
// course's readings are the notes tagged with its keyword.
#let BIBTEX = bibtex(read("../references.bib"), keywords: "all")
#let citation = BIBTEX.citation

#let meeting = meetings("teaching")

#let NAV = (
  ("index", "Term"), ("courses", "Sections"), ("readings", "Readings"), ("meetings", "Meetings"), ("history", "History"),
)

#let site-header() = html.elem("header", attrs: (class: "site-header"))[
  #html.elem("nav")[
    #for (handle, name) in NAV [#link(label(handle))[#name] ]
  ]
]

// A named top-level function: the page template is read back from
// document-wide state, so an inline closure would differ per page. It appends
// the bibliographic record to every citation note.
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
    syndicate: (updated: updated-of),
  )
  context if target() == "html" { site-header() }
  doc
}
