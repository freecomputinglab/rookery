// A venue, its call, last year's round, and the panel over them. A cfp is a
// todo, so these rows also appear in the index's todo table.
#set document(title: "Calls")

= Calls

#venue("htconf", title: [Hypertext Conference])[A yearly meeting on links, tools and the history of both.]

#cfp("htconf-26", venue: <htconf>, kind: "conference", deadline: datetime(year: 2026, month: 10, day: 15), today: TODAY)[
  The round this paper targets, not yet sent.
]

#cfp(
  "htconf-25",
  venue: <htconf>,
  kind: "conference",
  deadline: datetime(year: 2025, month: 10, day: 15),
  timeline: (submitted: datetime(year: 2025, month: 10, day: 10), accepted: datetime(year: 2025, month: 12, day: 5)),
  today: TODAY,
)[Last year's round, a related poster, accepted.]

== All rounds

#panel(today: TODAY, state: ("watching", "open", "in-flight", "settled"))
