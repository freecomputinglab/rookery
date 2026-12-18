// The landing page: what the garden is, every open todo, and a filterable
// panel over the notes. `core` and `search` are named here because a project
// using `search` imports both in its own files.
#import "@rookery/core:0.2.0": idea
#import "@rookery/search:0.2.1": filter-panel

#set document(title: "Elderfield Community Garden", date: datetime(year: 2026, month: 6, day: 1))

= Elderfield Community Garden

#idea("elderfield", title: [Elderfield], tags: ("garden",))[
  A fictional allotment shared by forty households. Every page of this site is
  a view over the same notes: the beds and the soil under them, the work
  waiting to be done, the meetings that decide it, and the grants that pay for
  it.
]

== Open work

#todo-table(today: TODAY)

== Every note

#filter-panel()
