// The `citation` kind: the schema this package ships and the kind it declares.

#import "@rookery/core:0.2.2": kind
#import "standard.typ": citation-to-csl

#let _SCHEMA = json("../schema.json")
#let CITATION-KIND = kind(_SCHEMA, "citation", standard: citation-to-csl)
