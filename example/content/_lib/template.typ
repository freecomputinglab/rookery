// The garden's page chrome and the constructors every page shares: the show
// rule, a fixed `TODAY`, the bibliography, and the meeting and cfp factories.
#import "/content/_lib/rookery.typ": *

// Typst has no wall clock, so every dated view takes its reference date from
// here and the site builds the same way every time.
#let TODAY = datetime(year: 2026, month: 6, day: 1)

#let BIBTEX = bibtex(read("../references.bib"))
#let citation = BIBTEX.citation

#let meeting = meetings("garden", today: TODAY)

#let (venue, cfp, cfp-state, panel) = cfps(kinds: (
  grant: (
    sort: "grant",
    ladder: (transit: ("submitted",), terminal: ("awarded", "declined")),
  ),
))

#let NAV = (
  ("index", "Index"), ("beds", "Beds"), ("soil", "Soil"), ("work", "Work"),
  ("meetings", "Meetings"), ("calls", "Calls"), ("board", "Board"),
  ("deck", "Deck"), ("history", "History"),
)

#let site-header() = html.elem("header", attrs: (class: "site-header"))[
  #html.elem("nav")[
    #for (handle, name) in NAV [#link(label(handle))[#name] ]
  ]
  #search-modal()
]

#let template(doc) = {
  show: rookery.with(
    bibliography: arguments(bytes(read("../references.bib")), style: "chicago-author-date"),
    syndicate: (updated: updated-of),
  )
  context if target() == "html" { site-header() }
  doc
}
