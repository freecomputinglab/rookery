// The `event` tag: its builder, the validation that fixes the vocabulary, and the
// readers over a tag dictionary.
//
// One valued key, in one of two forms. A bare datetime is an instant. A
// dictionary carries `start` and any of `duration`, `zone`, `repeat`, `except`,
// `where`, `who`, `status`. Nothing else is stored: the end is start plus
// duration, and a note is all-day when `start` carries no time.
//
// A Typst datetime has no zone, so a time is wall-clock in the event's own
// `zone`; absent means floating. `"AoE"` is Anywhere-on-Earth.

#import "@rookery/core:0.2.1" as core

#let EVENT-KEY = "event"

#let _REPEAT-SHORT = ("daily", "weekly", "monthly", "yearly")
#let _REPEAT-EVERY = ("day", "week", "month", "year")
#let _REPEAT-KEYS = ("every", "interval", "on", "until", "count")
#let _WEEKDAYS = ("mo", "tu", "we", "th", "fr", "sa", "su")
#let _STATUSES = ("confirmed", "tentative", "cancelled")
#let _ZONE-RE = regex("^[A-Za-z][A-Za-z0-9_+-]*(/[A-Za-z0-9_+-]+)*$")

#let _expect(ok, msg) = assert(ok, message: "@rookery/events: " + msg)

#let _is-date(v) = type(v) == datetime and v.hour() == none

#let _seconds(d) = calc.round(d.seconds())

#let _check-repeat(r) = {
  if type(r) == str {
    _expect(
      r in _REPEAT-SHORT,
      "`repeat` " + repr(r) + " is not one of " + _REPEAT-SHORT.map(repr).join(", ") + " or a dictionary",
    )
    return
  }
  _expect(type(r) == dictionary, "`repeat` is a string or a dictionary, got " + repr(r))
  for k in r.keys() {
    _expect(k in _REPEAT-KEYS, "`repeat` has no key " + repr(k) + "; the keys are " + _REPEAT-KEYS.join(", "))
  }
  let every = r.at("every", default: none)
  _expect(
    every in _REPEAT-EVERY,
    "`repeat.every` is " + repr(every) + "; it must be one of " + _REPEAT-EVERY.map(repr).join(", "),
  )
  if "interval" in r {
    _expect(type(r.interval) == int and r.interval >= 1, "`repeat.interval` is a positive integer, got " + repr(r.interval))
  }
  if "on" in r {
    _expect(
      type(r.on) == array and r.on.len() > 0 and r.on.all(d => d in _WEEKDAYS),
      "`repeat.on` is an array of " + _WEEKDAYS.map(repr).join(", ") + ", got " + repr(r.on),
    )
  }
  if "until" in r {
    _expect(type(r.until) == datetime, "`repeat.until` is a datetime, got " + repr(r.until))
  }
  if "count" in r {
    _expect(type(r.count) == int and r.count >= 1, "`repeat.count` is a positive integer, got " + repr(r.count))
  }
  _expect(not ("until" in r and "count" in r), "`repeat` takes at most one of `until` and `count`")
}

#let _who(who) = {
  let given = if type(who) == array { who } else { (who,) }
  given.map(core._norm)
}

// The fragment to merge into `tags:`. `start` is a datetime, written with a time
// for a timed event and without one for an all-day event. With only `start` the
// tag is the bare datetime; given anything else, a dictionary. Given nothing at
// all the fragment is empty.
#let event-tags(
  start: none,
  duration: none,
  zone: none,
  repeat: none,
  except: none,
  where: none,
  who: none,
  status: none,
) = {
  let rest = (duration, zone, repeat, except, where, who, status)
  if start == none {
    _expect(rest.all(v => v == none), "an event needs a `start`")
    return (:)
  }
  _expect(type(start) == datetime, "`start` is a datetime, got " + repr(start))
  if rest.all(v => v == none) { return ((EVENT-KEY): start) }

  let out = (start: start)
  if duration != none {
    _expect(type(duration) == std.duration, "`duration` is a duration, got " + repr(duration))
    _expect(_seconds(duration) >= 0, "`duration` is not negative")
    if _is-date(start) {
      _expect(
        calc.rem(_seconds(duration), 86400) == 0,
        "an all-day event (a `start` with no time) takes a duration of whole days, got " + repr(duration),
      )
    }
    out.insert("duration", duration)
  }
  if zone != none {
    _expect(type(zone) == str and (zone == "AoE" or zone.match(_ZONE-RE) != none), "`zone` is an IANA name or \"AoE\", got " + repr(zone))
    out.insert("zone", zone)
  }
  if repeat != none {
    _check-repeat(repeat)
    out.insert("repeat", repeat)
  }
  if except != none {
    _expect(
      type(except) == array and except.all(d => type(d) == datetime),
      "`except` is an array of datetimes, got " + repr(except),
    )
    out.insert("except", except)
  }
  if where != none {
    let ok = type(where) == str or (type(where) == array and where.all(w => type(w) == str))
    _expect(ok, "`where` is a string or an array of strings, got " + repr(where))
    out.insert("where", where)
  }
  if who != none { out.insert("who", _who(who)) }
  if status != none {
    _expect(status in _STATUSES, "`status` " + repr(status) + " is not one of " + _STATUSES.map(repr).join(", "))
    out.insert("status", status)
  }
  ((EVENT-KEY): out)
}

// The tag's dictionary form, or `none` when the note carries no event.
#let event-of(tags) = {
  let v = tags.at(EVENT-KEY, default: none)
  if v == none { none } else if type(v) == datetime { (start: v) } else { v }
}

#let event-start-of(tags) = {
  let e = event-of(tags)
  if e == none { none } else { e.start }
}

#let event-all-day(tags) = {
  let s = event-start-of(tags)
  s != none and s.hour() == none
}

// The stored duration, else zero for a datetime and one day for a date.
#let event-duration-of(tags) = {
  let e = event-of(tags)
  if e == none { return none }
  e.at("duration", default: if e.start.hour() == none { std.duration(days: 1) } else { std.duration(seconds: 0) })
}

// Start plus duration. For an all-day event this is the day after the last, so
// `[start, end)` holds for both kinds.
#let event-end-of(tags) = {
  let e = event-of(tags)
  if e == none { none } else { e.start + event-duration-of(tags) }
}
