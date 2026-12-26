// The landing page: what the garden is, every open todo, and a filterable
// panel over the notes. `core` and `search` are named here because a project
// using `search` imports both in its own files.
#import "@rookery/core:0.2.2": idea, idea-source
#import "/content/_lib/rookery.typ": TODO-KIND, EVENT-KIND, CITATION-KIND, CFP-KIND, COURSE-KIND, updated-of, course-sections, course-filter, course-updated
#import "@rookery/search:0.2.3": filter-panel
#import "@rheo/feeds:0.1.3": feed, configure, items
#import "/content/_lib/template.typ": TODAY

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
    sources: (idea-source(kind: EVENT-KIND, tagged: "meeting"),),
  ),
  feed(
    path: "kinds/todo.xml",
    title: "Rookery example — todos",
    base-url: "https://example.invalid",
    advertise: false,
    sources: (idea-source(kind: TODO-KIND, updated: updated-of),),
  ),
  feed(
    path: "kinds/event.xml",
    title: "Rookery example — events",
    base-url: "https://example.invalid",
    advertise: false,
    sources: (idea-source(kind: EVENT-KIND, updated: updated-of),),
  ),
  feed(
    path: "kinds/citation.xml",
    title: "Rookery example — citations",
    base-url: "https://example.invalid",
    advertise: false,
    sources: (idea-source(kind: CITATION-KIND, updated: updated-of, stamp: TODAY),),
  ),
  feed(
    path: "kinds/cfp.xml",
    title: "Rookery example — cfps",
    base-url: "https://example.invalid",
    advertise: false,
    sources: (idea-source(kind: CFP-KIND, updated: updated-of),),
  ),
  feed(
    path: "kinds/course.xml",
    title: "Rookery example — courses",
    base-url: "https://example.invalid",
    advertise: false,
    sources: (idea-source(kind: COURSE-KIND, updated: course-updated),),
  ),
  feed(
    path: "calendars/todo.ics",
    title: "Rookery example — todos",
    base-url: "https://example.invalid",
    format: "ics",
    content: none,
    advertise: false,
    sources: (idea-source(kind: TODO-KIND, calendar: true, stamp: TODAY),),
  ),
  feed(
    path: "calendars/cfp.ics",
    title: "Rookery example — cfps",
    base-url: "https://example.invalid",
    format: "ics",
    content: none,
    advertise: false,
    sources: (idea-source(kind: CFP-KIND, calendar: true, stamp: TODAY),),
  ),
  feed(
    path: "calendars/event.ics",
    title: "Rookery example — events",
    base-url: "https://example.invalid",
    format: "ics",
    content: none,
    advertise: false,
    sources: (idea-source(kind: EVENT-KIND, calendar: true, stamp: TODAY),),
  ),
  feed(
    path: "calendars/meeting.ics",
    title: "Rookery example — meetings",
    base-url: "https://example.invalid",
    format: "ics",
    content: none,
    advertise: false,
    sources: (idea-source(kind: EVENT-KIND, tagged: "meeting", calendar: true, stamp: TODAY),),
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
