// The `dated` kind: the schema this package ships and the kind a note
// declares when it carries a timeline log.

#import "@rookery/core:0.2.1": kind

#let _SCHEMA = json("../schema.json")
#let DATED-KIND = kind(_SCHEMA, "dated")
