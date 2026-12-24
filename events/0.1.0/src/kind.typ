// The `event` kind: the schema this package ships, its JSCalendar converter, and the kind a note declares
// when it carries an `event` tag.

#import "@rookery/core:0.2.1": kind
#import "standard.typ": event-to-jscalendar

#let _SCHEMA = json("../schema.json")
#let EVENT-KIND = kind(_SCHEMA, "event", standard: event-to-jscalendar)
