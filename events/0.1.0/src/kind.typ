// The `event` kind: the schema this package ships and the kind a note declares
// when it carries an `event` tag.

#import "@rookery/core:0.2.1": kind

#let _SCHEMA = json("../schema.json")
#let EVENT-KIND = kind(_SCHEMA, "event")
