// The `event` kind's open standard: an event as a JSCalendar `Event` (RFC 8984
// §5.1), plus the pure builders other kinds' converters assemble objects from.
//
// The builders take Typst values and return conformant dictionaries; they know
// nothing about notes or tags. Times are floating `LocalDateTime`s: the object's
// `timeZone`, when there is one, comes from the event's own `zone`. Facts
// JSCalendar has no property for go under `fcl.ohrg.org:<package>`, one
// vendor property per package per object.

#import "@rookery/core:0.2.1" as core
#import "tag.typ": event-of, event-duration-of
#import "occur.typ": occurrences

#let _FREQUENCY = (day: "daily", week: "weekly", month: "monthly", year: "yearly")

// ISO 8601: whole weeks alone, otherwise days then a time part. Zero is `PT0S`.
#let _iso-duration(d) = {
  let n = calc.round(d.seconds())
  if n == 0 { return "PT0S" }
  if calc.rem(n, 604800) == 0 { return "P" + str(calc.quo(n, 604800)) + "W" }
  let rest = calc.rem(n, 86400)
  let h = calc.quo(rest, 3600)
  let m = calc.quo(calc.rem(rest, 3600), 60)
  let s = calc.rem(rest, 60)
  let days = calc.quo(n, 86400)
  let time = (if h > 0 { str(h) + "H" } else { "" }) + (if m > 0 { str(m) + "M" } else { "" }) + (if s > 0 { str(s) + "S" } else { "" })
  "P" + (if days > 0 { str(days) + "D" } else { "" }) + (if time != "" { "T" + time } else { "" })
}

#let _is-date(dt) = dt.hour() == none

// A date `until` closes at the end of that day, so the last day's occurrence is kept.
#let _until(dt) = if _is-date(dt) {
  core.jscal-local(dt).value.slice(0, 10) + "T23:59:59"
} else { core.jscal-local(dt).value }

// One `recurrenceRules` entry from the tag's `repeat` (a shorthand string or a
// dictionary of every/interval/on/until/count).
#let jscal-rule(repeat) = {
  let r = if type(repeat) == str {
    (every: _FREQUENCY.pairs().find(p => p.at(1) == repeat).at(0))
  } else { repeat }
  let out = ("@type": "RecurrenceRule", frequency: _FREQUENCY.at(r.every))
  if "interval" in r { out.insert("interval", r.interval) }
  if "on" in r { out.insert("byDay", r.on.map(d => ("@type": "NDay", day: d))) }
  if "until" in r { out.insert("until", _until(r.until)) }
  if "count" in r { out.insert("count", r.count) }
  out
}

// Zones whose offset is fixed, which `@rheo/feeds` converts itself: UTC-like
// names and `Etc/GMT±N`.
#let _FIXED-ZONE = regex("^(UTC|Etc/UTC|Etc/UCT|UCT|Etc/GMT|GMT|Etc/Zulu|Zulu|Etc/GMT[+-]\\d{1,2})$")

// iCalendar wants a zoned rule's UNTIL in UTC, which needs a zone database
// Typst lacks. Wall-clock counting needs none, so a local `until` in any other
// zone becomes the `count` of occurrences up to it.
#let _count-rules(out) = {
  let tz = out.at("timeZone", default: none)
  if tz == none or tz.match(_FIXED-ZONE) != none { return out }
  let rules = out.at("recurrenceRules", default: ())
  if rules.all(r => "until" not in r) { return out }
  let probe = out
  let _ = probe.remove("recurrenceOverrides", default: none)
  out.insert("recurrenceRules", rules.map(r => {
    if "until" not in r { return r }
    let (y, mo, d, h, mi, s) = r.until.match(regex("^(\\d{4})-(\\d{2})-(\\d{2})T(\\d{2}):(\\d{2}):(\\d{2})$")).captures.map(int)
    let n = occurrences((..probe, recurrenceRules: (r,)), from: datetime(year: 1, month: 1, day: 1), to: datetime(year: y, month: mo, day: d, hour: h, minute: mi, second: s)).len()
    let c = r
    let _ = c.remove("until")
    c.insert("count", n)
    c
  }))
  out
}

// A JSCalendar `Event`. `start` is a datetime, written with no time for an
// all-day event. Every other argument is omitted from the object when `none`
// (`duration` also when zero, `status` when "confirmed").
//
// `locations` is an array of names, `participants` an array of `(id, name)`
// pairs, `overrides` an array of excluded occurrence starts, and `extra` a
// dictionary of further properties merged in unchanged.
#let jscal-event(
  uid,
  title,
  start,
  updated: none,
  duration: none,
  zone: none,
  rules: (),
  excluded: (),
  locations: (),
  participants: (),
  status: none,
  extra: (:),
) = {
  let out = ("@type": "Event", uid: uid, title: title, start: core.jscal-local(start).value)
  if updated != none { out.insert("updated", core.jscal-utc(updated)) }
  if _is-date(start) { out.insert("showWithoutTime", true) }
  if duration != none and calc.round(duration.seconds()) != 0 { out.insert("duration", _iso-duration(duration)) }
  let tz = core.jscal-zone(zone)
  if tz != none { out.insert("timeZone", tz) }
  if rules.len() > 0 { out.insert("recurrenceRules", rules) }
  out = _count-rules(out)
  if excluded.len() > 0 {
    out.insert("recurrenceOverrides", excluded.map(dt => (core.jscal-local(dt).value, (excluded: true))).to-dict())
  }
  if locations.len() > 0 {
    out.insert("locations", locations.enumerate().map(((i, n)) => (str(i + 1), ("@type": "Location", name: n))).to-dict())
  }
  if participants.len() > 0 {
    out.insert("participants", participants.map(((id, name)) => (id, ("@type": "Participant", name: name, roles: (attendee: true)))).to-dict())
  }
  if status != none and status != "confirmed" { out.insert("status", status) }
  for (k, v) in extra { out.insert(k, v) }
  out
}

// A JSCalendar `Task`. `start` and `due` are datetimes or `none`; the task is
// shown without a time only when every date it has is a bare date.
#let jscal-task(uid, title, start: none, due: none, updated: none, zone: none, progress: none, extra: (:)) = {
  let out = ("@type": "Task", uid: uid, title: title)
  let dates = ()
  for (key, dt) in (("start", start), ("due", due)) {
    if dt != none {
      out.insert(key, core.jscal-local(dt).value)
      dates.push(_is-date(dt))
    }
  }
  if dates.len() > 0 and dates.all(x => x) { out.insert("showWithoutTime", true) }
  if updated != none { out.insert("updated", core.jscal-utc(updated)) }
  let tz = core.jscal-zone(zone)
  if tz != none { out.insert("timeZone", tz) }
  if progress != none { out.insert("progress", progress) }
  for (k, v) in extra { out.insert(k, v) }
  out
}

// A JSCalendar `Group` of event and task objects. §5.3 allows only the
// properties set here (plus `extra`, which a caller keeps to that list).
#let jscal-group(uid, title, entries, updated: none, description: none, keywords: none, extra: (:)) = {
  let out = ("@type": "Group", uid: uid, title: title, entries: entries)
  if updated != none { out.insert("updated", core.jscal-utc(updated)) }
  if description != none { out.insert("description", description) }
  if keywords != none { out.insert("keywords", keywords.map(k => (k, true)).to-dict()) }
  for (k, v) in extra { out.insert(k, v) }
  out
}

// A note's authored title as plain text, refs resolved, else `fallback`.
#let _titled(row, fallback: none) = {
  let t = core.idea-to-json(row).title
  if t == none { fallback } else { t }
}

#let event-to-jscalendar(row) = {
  let tags = row.tags-dict
  let e = event-of(tags)
  let created = row.at("created", default: none)
  assert(
    created != none,
    message: "@rookery/events: note " + repr(row.name) + " has no `created`, which JSCalendar requires as `updated`",
  )
  let who = e.at("who", default: ())
  let titles = if who.len() == 0 { (:) } else {
    core.ideas(values: true).map(r => (r.name, _titled(r))).to-dict()
  }
  let where = e.at("where", default: ())
  let start = e.start
  jscal-event(
    row.name,
    _titled(row, fallback: row.name),
    start,
    updated: created,
    duration: event-duration-of(tags),
    zone: e.at("zone", default: none),
    rules: if "repeat" in e { (jscal-rule(e.repeat),) } else { () },
    // An excluded date names the occurrence, so a bare date borrows the start's time.
    excluded: e.at("except", default: ()).map(dt => if _is-date(dt) and not _is-date(start) {
      datetime(year: dt.year(), month: dt.month(), day: dt.day(), hour: start.hour(), minute: start.minute(), second: start.second())
    } else { dt }),
    locations: if type(where) == array { where } else { (where,) },
    participants: who.map(n => (n, if titles.at(n, default: none) == none { n } else { titles.at(n) })),
    status: e.at("status", default: none),
  )
}
