// `occurrences(obj, from:, to:)`: the dated instances of a JSCalendar object.
//
// It reads objects, not notes, so every kind whose `standard` converter yields
// an `Event`, a `Task` or a `Group` of them is expanded by the same code. The
// recurrence subset is the one the `event` tag's `repeat` can express, read the
// way `standard.typ` writes it: a bare-date `until` arrives as 23:59:59 of that
// day, and an `except` date arrives as an override keyed at the start's time.
//
// Times are wall-clock in the object's own `timeZone`; Typst has no zones, so
// nothing is converted. Every instance's `start` and `end` is a full datetime,
// midnight for an all-day one, so instances of any kind compare and sort.

#import "@rookery/core:0.2.1" as core

#let _DAYS = ("mo", "tu", "we", "th", "fr", "sa", "su")
#let _RULE-KEYS = ("@type", "frequency", "interval", "byDay", "byHour", "byMinute", "until", "count", "firstDayOfWeek", "rscale", "skip")
#let _PATCH-KEYS = ("excluded", "start", "duration", "title", "locations")
#let _UNSUPPORTED = ("excludedRecurrenceRules", "recurrenceId", "recurrenceIdTimeZone")
#let _LOCAL-RE = regex("^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})$")
#let _DURATION-RE = regex("^P(?:(\d+)W)?(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?$")

#let _fail(uid, what) = panic(
  "@rookery/events: occurrences: " + repr(uid) + " uses " + what
    + ", outside the recurrence subset an agenda can draw; the object still exports",
)

#let _parse-local(s, uid) = {
  let m = if type(s) == str { s.match(_LOCAL-RE) } else { none }
  if m == none { _fail(uid, "the date-time " + repr(s) + " (only a LocalDateTime is read)") }
  let (y, mo, d, h, mi, se) = m.captures.map(int)
  datetime(year: y, month: mo, day: d, hour: h, minute: mi, second: se)
}

#let _parse-duration(s, uid) = {
  let m = if type(s) == str { s.match(_DURATION-RE) } else { none }
  if m == none { _fail(uid, "the duration " + repr(s)) }
  let (w, d, h, mi, se) = m.captures.map(c => if c == none { 0 } else { int(c) })
  duration(weeks: w, days: d, hours: h, minutes: mi, seconds: se)
}

#let _key(dt) = core.jscal-local(dt).value

#let _midnight(y, m, d) = datetime(year: y, month: m, day: d, hour: 0, minute: 0, second: 0)

#let _days-in(y, m) = if m == 2 {
  if calc.rem(y, 4) == 0 and (calc.rem(y, 100) != 0 or calc.rem(y, 400) == 0) { 29 } else { 28 }
} else if m in (4, 6, 9, 11) { 30 } else { 31 }

// Every day of month `m` that falls on one of `days`.
#let _weekdays-in-month(y, m, days) = range(1, _days-in(y, m) + 1)
  .map(d => _midnight(y, m, d))
  .filter(dt => _DAYS.at(dt.weekday() - 1) in days)

#let _check-rule(uid, r) = {
  for k in r.keys() { if k not in _RULE-KEYS { _fail(uid, "`" + k + "` in a recurrence rule") } }
  if r.at("rscale", default: "gregorian") != "gregorian" { _fail(uid, "`rscale` " + repr(r.rscale)) }
  if r.at("skip", default: "omit") != "omit" { _fail(uid, "`skip` " + repr(r.skip)) }
  if r.at("firstDayOfWeek", default: "mo") != "mo" { _fail(uid, "`firstDayOfWeek` " + repr(r.firstDayOfWeek)) }
  if r.frequency not in ("daily", "weekly", "monthly", "yearly") { _fail(uid, "`frequency` " + repr(r.frequency)) }
  for nd in r.at("byDay", default: ()) {
    for k in nd.keys() { if k not in ("@type", "day") { _fail(uid, "`" + k + "` in `byDay`") } }
  }
}

// The days of the period `k` intervals after the one holding `start`, before
// times are applied: midnights.
#let _period-days(r, start, k) = {
  let n = k * r.at("interval", default: 1)
  let by-day = r.at("byDay", default: ()).map(nd => nd.day)
  let (y, m, d) = (start.year(), start.month(), start.day())
  if r.frequency == "daily" {
    let day = _midnight(y, m, d) + duration(days: n)
    if by-day.len() == 0 or _DAYS.at(day.weekday() - 1) in by-day { (day,) } else { () }
  } else if r.frequency == "weekly" {
    let monday = _midnight(y, m, d) + duration(days: 7 * n - (start.weekday() - 1))
    if by-day.len() == 0 { (monday + duration(days: start.weekday() - 1),) } else {
      range(7).map(i => monday + duration(days: i)).filter(dt => _DAYS.at(dt.weekday() - 1) in by-day)
    }
  } else if r.frequency == "monthly" {
    let months = m - 1 + n
    let (yy, mm) = (y + calc.quo(months, 12), calc.rem(months, 12) + 1)
    if by-day.len() > 0 { _weekdays-in-month(yy, mm, by-day) }
    // RFC 5545: a month with no such day has no occurrence.
    else if d <= _days-in(yy, mm) { (_midnight(yy, mm, d),) } else { () }
  } else {
    let yy = y + n
    if by-day.len() > 0 { range(1, 13).map(mm => _weekdays-in-month(yy, mm, by-day)).flatten() }
    else if d <= _days-in(yy, m) { (_midnight(yy, m, d),) } else { () }
  }
}

// The first period worth walking for a window opening at `first`: one whole
// period before the one holding it, in the rule's own unit so months and years
// jump by calendar, not by day count. A `count` rule walks from period 0.
#let _first-period(r, start, first) = {
  let step = r.at("interval", default: 1)
  let gap = if first <= start { 0 }
  else if r.frequency == "daily" { calc.floor((_midnight(first.year(), first.month(), first.day()) - _midnight(start.year(), start.month(), start.day())).days()) }
  else if r.frequency == "weekly" { calc.floor((_midnight(first.year(), first.month(), first.day()) - _midnight(start.year(), start.month(), start.day())).days() / 7) }
  else if r.frequency == "monthly" { (first.year() - start.year()) * 12 + first.month() - start.month() }
  else { first.year() - start.year() }
  calc.max(0, calc.quo(gap, step) - 1)
}

// Every start a rule yields, from `start` up to `until`, `count` or `last`,
// whichever comes first. `start` is always the first and counts toward `count`.
// Without `count` the walk begins near `first`, the window's opening, and
// starts before it are not generated.
#let _expand(uid, r, start, first, last) = {
  _check-rule(uid, r)
  let until = if "until" in r { _parse-local(r.until, uid) } else { none }
  let count = r.at("count", default: none)
  let hours = r.at("byHour", default: (start.hour(),))
  let minutes = r.at("byMinute", default: (start.minute(),))
  let out = (start,)
  let k = if count == none { _first-period(r, start, first) } else { 0 }
  let done = false
  while not done {
    let days = _period-days(r, start, k)
    // A period wholly after the window ends the walk, whatever `count` still allows.
    if k > 0 and days.len() > 0 and days.first() > last { break }
    for day in days {
      for h in hours.sorted() {
        for mi in minutes.sorted() {
          let t = day + duration(hours: h, minutes: mi, seconds: start.second())
          if t <= start or done { continue }
          if until != none and t > until { done = true; continue }
          if t > last { done = true; continue }
          out.push(t)
          if count != none and out.len() >= count { done = true }
        }
      }
    }
    if count != none and out.len() >= count { done = true }
    k += 1
    // Monthly on the 31st or yearly on 29 February can yield nothing for a
    // while; a bound keeps a malformed rule from walking forever.
    if k > 100000 { break }
  }
  if count != none { out.slice(0, calc.min(count, out.len())) } else { out }
}

#let _locations(obj) = obj.at("locations", default: (:)).values().map(l => l.at("name", default: none)).filter(n => n != none)

#let _bound(dt, end) = if dt.hour() != none { dt } else if end {
  datetime(year: dt.year(), month: dt.month(), day: dt.day(), hour: 23, minute: 59, second: 59)
} else { _midnight(dt.year(), dt.month(), dt.day()) }

#let _instance(obj, start, dur, title: auto, locations: auto) = (
  uid: obj.uid,
  type: obj.at("@type"),
  title: if title == auto { obj.at("title", default: obj.uid) } else { title },
  start: start,
  end: start + dur,
  all-day: obj.at("showWithoutTime", default: false),
  zone: obj.at("timeZone", default: none),
  locations: if locations == auto { _locations(obj) } else { locations },
)

#let _event(obj, from, to) = {
  let uid = obj.uid
  for k in _UNSUPPORTED { if k in obj { _fail(uid, "`" + k + "`") } }
  let start = _parse-local(obj.start, uid)
  let all-day = obj.at("showWithoutTime", default: false)
  let dur = if "duration" in obj { _parse-duration(obj.duration, uid) } else if all-day { duration(days: 1) } else { duration(seconds: 0) }
  let rules = obj.at("recurrenceRules", default: ())
  if all-day and rules.any(r => "byHour" in r or "byMinute" in r) { _fail(uid, "`byHour` or `byMinute` on an all-day object") }
  let starts = (start,)
  for r in rules { starts += _expand(uid, r, start, from, to) }
  let by-key = starts.map(s => (_key(s), s)).to-dict()
  let overrides = obj.at("recurrenceOverrides", default: (:))
  for (key, patch) in overrides {
    for k in patch.keys() { if k not in _PATCH-KEYS { _fail(uid, "`" + k + "` in a recurrence override") } }
    if not patch.at("excluded", default: false) and key not in by-key { by-key.insert(key, _parse-local(key, uid)) }
  }
  let out = ()
  for (key, s) in by-key {
    let patch = overrides.at(key, default: (:))
    if patch.at("excluded", default: false) { continue }
    let s2 = if "start" in patch { _parse-local(patch.start, uid) } else { s }
    let d2 = if "duration" in patch { _parse-duration(patch.duration, uid) } else { dur }
    if s2 < from or s2 > to { continue }
    out.push(_instance(
      obj, s2, d2,
      title: patch.at("title", default: auto),
      locations: if "locations" in patch { _locations(patch) } else { auto },
    ))
  }
  out.sorted(key: i => i.start)
}

#let _task(obj, from, to) = {
  let uid = obj.uid
  for k in _UNSUPPORTED + ("recurrenceRules", "recurrenceOverrides") { if k in obj { _fail(uid, "`" + k + "` on a Task") } }
  if "due" not in obj { return () }
  let due = _parse-local(obj.due, uid)
  if due < from or due > to { () } else { (_instance(obj, due, duration(seconds: 0)),) }
}

// `from` and `to` are inclusive datetimes; a bare date `from` is that day's
// start and a bare date `to` its end. Instances come back sorted by start.
#let occurrences(obj, from: none, to: none) = {
  assert(
    type(from) == datetime and type(to) == datetime,
    message: "@rookery/events: occurrences takes datetimes `from:` and `to:`, got " + repr(from) + " and " + repr(to),
  )
  assert(
    type(obj) == dictionary and "@type" in obj,
    message: "@rookery/events: occurrences takes a JSCalendar object, got " + repr(obj),
  )
  let (lo, hi) = (_bound(from, false), _bound(to, true))
  let t = obj.at("@type")
  if t == "Event" { _event(obj, lo, hi) }
  else if t == "Task" { _task(obj, lo, hi) }
  else if t == "Group" {
    obj.entries.map(e => {
      assert(
        e.at("@type", default: none) in ("Event", "Task"),
        message: "@rookery/events: occurrences: a Group's entries are Events and Tasks, got " + repr(e.at("@type", default: none)),
      )
      occurrences(e, from: lo, to: hi)
    }).flatten().sorted(key: i => i.start)
  } else {
    panic("@rookery/events: occurrences takes an Event, a Task or a Group, got " + repr(t))
  }
}
