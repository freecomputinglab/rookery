// The page chrome and the constructors every page shares: the show rule, a
// fixed `TODAY`, and the meeting and cfp factories.
#import "/content/_lib/rookery.typ": *

// Typst has no wall clock, so every dated view takes its reference date from
// here and the site builds the same way every time.
#let TODAY = datetime(year: 2026, month: 9, day: 1)

#let meeting = meetings("paper")

#let (venue, cfp, cfp-state, panel) = cfps(kinds: (
  conference: (
    sort: "conference",
    ladder: (transit: ("submitted", "review"), terminal: ("accepted", "rejected")),
  ),
))

#let NAV = (
  ("index", "Index"), ("work", "Work"), ("calls", "Calls"), ("meetings", "Meetings"),
  ("history", "History"), ("board", "Board"), ("deck", "Deck"),
)

#let site-header() = html.elem("header", attrs: (class: "site-header"))[
  #html.elem("nav")[
    #for (handle, name) in NAV [#link(label(handle))[#name] ]
  ]
  #search-modal()
]

#let template(doc) = {
  show: rookery
  context if target() == "html" { site-header() }
  doc
}
