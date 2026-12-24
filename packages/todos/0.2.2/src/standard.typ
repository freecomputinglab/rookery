// The `todo` kind's open standard: a todo as a JSCalendar `Task` (RFC 8984
// §2.2), the JSON form of iCalendar's VTODO. Facts JSCalendar has no property
// for go under the `fcl.ohrg.org:` vendor prefix.

#import "@rookery/core:0.2.1": idea-to-json, jscal-local, jscal-utc, jscal-zone
#import "@rookery/timeline:0.2.1": deadline-of, scheduled-of, zone-of
#import "tags.typ": priority-of, status-of, type-of

// Rookery priority is unbounded and higher is hotter; JSCalendar's is 1-9 with
// 1 hottest and 0 undefined.
#let _priority(p) = if p <= 0 { 0 } else { calc.max(1, 10 - p) }

#let todo-to-jscalendar(row) = {
  let tags = row.tags-dict
  let title = idea-to-json(row).title
  let out = (
    "@type": "Task",
    uid: row.name,
    title: if title == none { row.name } else { title },
  )
  let dates = ()
  for (key, dt) in (("start", scheduled-of(tags)), ("due", deadline-of(tags))) {
    if dt != none {
      let local = jscal-local(dt)
      out.insert(key, local.value)
      dates.push(local.date-only)
    }
  }
  if dates.len() > 0 and dates.all(x => x) { out.insert("showWithoutTime", true) }

  let p = priority-of(tags)
  out.insert("priority", _priority(p))
  let status = status-of(tags)
  out.insert("progress", if status == "closed" { "completed" } else if status == "in-progress" { "in-process" } else { "needs-action" })
  out.insert("keywords", tags.keys().map(k => (k, true)).to-dict())
  let created = row.at("created", default: none)
  if created != none { out.insert("created", jscal-utc(created)) }
  let zone = jscal-zone(zone-of(tags))
  if zone != none { out.insert("timeZone", zone) }

  if p > 0 { out.insert("fcl.ohrg.org:priority", p) }
  let type = type-of(tags)
  if type != none { out.insert("fcl.ohrg.org:type", type) }
  if status in ("deferred", "draft") { out.insert("fcl.ohrg.org:status", status) }
  let href = row.at("href", default: none)
  if href != none { out.insert("fcl.ohrg.org:href", href) }
  out
}
