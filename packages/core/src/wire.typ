// rookery — ideas as JSON events. `events` returns every idea, or those of one
// kind, as plain dictionaries of the shape `schema.json` describes, or as the
// kind's open-standard form.

#import "data.typ": ideas
#import "serial.typ": idea-event
#import "kind.typ": *

// Must run inside `context`. `..args` go to `ideas(values: true, ..)`.
#let events(kind: none, format: "rookery", ..args) = {
  assert(
    format in ("rookery", "standard"),
    message: "@rookery/core: events: `format` must be \"rookery\" or \"standard\" — got " + repr(format),
  )
  if format == "standard" {
    assert(
      kind != none and type(kind.at("standard", default: none)) == function,
      message: "@rookery/core: events: `format: \"standard\"` needs a `kind` whose `standard` is a function",
    )
  }
  let rows = ideas(values: true, ..args)
  if kind != none { rows = rows.filter(r => kind.id in r.at("kinds", default: ())) }
  if format == "standard" { rows.map(kind.standard) } else { rows.map(idea-event) }
}
