// The `todo` kind: the schema this package ships and the kind a todo declares.

#import "@rookery/core:0.2.2": kind
#import "standard.typ": todo-to-jscalendar

#let _SCHEMA = json("../schema.json")
#let TODO-KIND = kind(_SCHEMA, "todo", standard: todo-to-jscalendar)
