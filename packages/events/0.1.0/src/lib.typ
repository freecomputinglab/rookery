// @rookery/events — notes that say when and where something takes place.
//
//   #import "@rookery/events:0.1.0": event
//   #event("talk", datetime(year: 2027, month: 3, day: 4, hour: 16, minute: 0, second: 0),
//          duration: duration(hours: 1), where: "Room 201")[..]
//
// The package contributes one tag, `event`, through core's tag dictionary, and
// the kind that constrains it. `#meeting` is an event with people attached:
// the same tag plus the presence tag `meeting`. It imports `@rookery/core` and
// nothing else: it never writes a timeline log, because when a thing happens is
// not what happened to it.
//
// `occurrences` expands any JSCalendar object into dated instances, and
// `#agenda` draws those of every kind it is handed, a heading per day.
//
// Both imports are aliased in the source files, so this module exports only the
// names below.

#import "tag.typ": EVENT-KEY, event-tags, event-of, event-start-of, event-end-of, event-duration-of, event-all-day
#import "kind.typ": EVENT-KIND
#import "event.typ": timed, event
#import "meeting.typ": MEETING-KEY, meetings, meeting, meeting-with-of, occurred-of
#import "standard.typ": event-to-jscalendar, jscal-event, jscal-task, jscal-group, jscal-rule
#import "occur.typ": occurrences
#import "agenda.typ": agenda, agenda-rows
