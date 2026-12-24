// The `cfp` and `venue` kinds: the schema this package ships and the kinds a
// cfp and a venue declare. A cfp's standard form is its todo's JSCalendar
// `Task` plus vendor properties for the facts a Task has no property for.

#import "@rookery/core:0.2.1": kind
#import "@rookery/todos:0.2.2": todo-to-jscalendar

#let _SCHEMA = json("../schema.json")

#let cfp-to-jscalendar(row) = {
  let out = todo-to-jscalendar(row)
  let tags = row.tags-dict
  for key in ("cfp-venue", "submission-apply", "submission-work") {
    if key in tags { out.insert("fcl.ohrg.org:" + key, tags.at(key)) }
  }
  if "cfp-event" in tags {
    let related = out.at("relatedTo", default: (:))
    related.insert(tags.at("cfp-event"), ("@type": "Relation"))
    out.insert("relatedTo", related)
  }
  out
}

#let CFP-KIND = kind(_SCHEMA, "cfp", standard: cfp-to-jscalendar)
#let VENUE-KIND = kind(_SCHEMA, "venue")
