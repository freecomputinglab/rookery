// The landing page: the course listing, and the Atom feeds and calendars every
// kind publishes. The feeds are configured here, where `@rheo/feeds` is
// imported.
#import "@rookery/core:0.2.2": idea-source
#import "@rheo/feeds:0.1.3": feed, configure, items
#import "/content/_lib/rookery.typ": EVENT-KIND, CITATION-KIND, COURSE-KIND, updated-of, course-sections, course-filter, course-updated, courses-table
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
    path: "kinds/course.xml",
    title: "Rookery example — courses",
    base-url: "https://example.invalid",
    advertise: false,
    sources: (idea-source(kind: COURSE-KIND, updated: course-updated),),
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

#set document(title: "Fall 2026 teaching", date: datetime(year: 2026, month: 9, day: 1))

= Fall 2026 teaching

Two course sections in the registrar's JSON shape, the readings each one
assigns, and the meetings and dates around them.

#context courses-table()
