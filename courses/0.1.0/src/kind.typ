// The `course` kind: the schema this package ships and the kind it declares.

#import "@rookery/core:0.2.1": kind

#let _SCHEMA = json("../schema.json")
#let COURSE-KIND = kind(_SCHEMA, "course")
