// The `course` kind: the schema this package ships and the kind it declares.

#import "@rookery/core:0.2.2": kind
#import "standard.typ": course-to-jscalendar

#let _SCHEMA = json("../schema.json")
#let COURSE-KIND = kind(_SCHEMA, "course", standard: course-to-jscalendar)
