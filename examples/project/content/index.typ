// The landing page: every open todo, and a filterable panel over the notes.
// `core` and `search` are named here because a project using `search` imports
// both in its own files.
#import "@rookery/core:0.2.2": idea
#import "@rookery/search:0.2.3": filter-panel
#import "/content/_lib/template.typ": TODAY
#set document(title: "Writing the hypertext paper", date: datetime(year: 2026, month: 9, day: 1))

= Writing the hypertext paper

#idea("paper", title: [The paper], tags: ("project",))[
  A short paper on the lineage from Bush to Berners-Lee, aimed at one
  conference. This site is the plan: the work that remains, the call it
  answers, the meetings that steer it and the notes it draws on.
]

== Open work

#todo-table(today: TODAY)

== Every note

#filter-panel()
