// A venue, two calls for grants, and the panel over them.
#set document(title: "Calls")

= Calls

#venue("county-seed-fund", title: [County Seed Fund])[A small fund that backs shared growing spaces every year.]

#cfp("seed-fund-26", venue: <county-seed-fund>, kind: "grant", deadline: datetime(year: 2026, month: 7, day: 15), today: TODAY)[
  This year's round, not yet sent.
]

#cfp(
  "seed-fund-25",
  venue: <county-seed-fund>,
  kind: "grant",
  deadline: datetime(year: 2025, month: 7, day: 15),
  timeline: (submitted: datetime(year: 2025, month: 6, day: 1), awarded: datetime(year: 2025, month: 9, day: 1)),
  today: TODAY,
)[Last year's round, awarded.]

== All rounds

#panel(today: TODAY, state: ("watching", "open", "in-flight", "settled"))
