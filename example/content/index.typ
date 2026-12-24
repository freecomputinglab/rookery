// The landing page: what the garden is, every open todo, and a filterable
// panel over the notes. `core` and `search` are named here because a project
// using `search` imports both in its own files.
#import "@rookery/core:0.2.1": idea, idea-source
#import "/content/_lib/rookery.typ": COURSE-KIND, course-sections, course-filter, course-updated
#import "@rookery/search:0.2.2": filter-panel
#import "@rheo/feeds:0.1.1": feed, configure, items

#context configure(feeds: (
  feed(
    path: "feed.xml",
    title: "Rookery example — all ideas",
    base-url: "https://example.invalid",
    sources: (items(),),
  ),
  feed(
    path: "tags/meeting.xml",
    title: "Rookery example — meetings",
    base-url: "https://example.invalid",
    sources: (items(filter: it => "meeting" in it.at("categories", default: ())),),
  ),
  ..course-sections().map(s => feed(
    path: s.path,
    title: s.title,
    base-url: "https://example.invalid",
    sources: (idea-source(kind: COURSE-KIND, where: course-filter(s), updated: course-updated),),
  )),
))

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
