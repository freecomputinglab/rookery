// `timed(mint)` and `#event`: the constructors over the `event` tag.

#import "@rookery/core:0.2.1" as core
#import "kind.typ": EVENT-KIND
#import "tag.typ": event-tags, event-of, event-end-of, event-all-day

// `timed(idea)` is a minting function that also takes the event arguments.
// The caller's own `tags:` is kept whole with the event fragment merged on top.
// Like timeline's `dated(mint)`, it takes the constructor as an argument so a
// consumer can stack its own tag family underneath.
#let timed(mint) = {
  assert(
    type(mint) == function,
    message: "@rookery/events: `timed` takes a minting FUNCTION — rookery's `idea`, an `idea.with(..)` constructor, or another decorated one. Got " + repr(mint),
  )
  (
    start: none,
    duration: none,
    zone: none,
    repeat: none,
    except: none,
    where: none,
    who: none,
    status: none,
    tags: none,
    kind: none,
    ..args,
  ) => {
    let fragment = event-tags(
      start: start, duration: duration, zone: zone, repeat: repeat,
      except: except, where: where, who: who, status: status,
    )
    let kinds = if kind == none { () } else if type(kind) == array { kind } else { (kind,) }
    if fragment.len() > 0 { kinds = kinds + (EVENT-KIND,) }
    mint(
      tags: core._norm-tags(tags) + fragment,
      kind: if kinds.len() == 0 { none } else { kinds },
      ..args,
    )
  }
}

#let _DATE = "[day padding:none] [month repr:long] [year]"
#let _CLOCK = "[hour]:[minute]"

// "4 March 2027", "10 June 2027 – 12 June 2027", "4 March 2027, 16:00–17:00".
#let _when(e) = {
  let tags = (event: e)
  let start = e.start
  let end = event-end-of(tags)
  let zone = if "zone" in e { " " + e.zone } else { "" }
  if event-all-day(tags) {
    let last = end - duration(days: 1)
    let first = start.display(_DATE)
    if last == start { first } else { first + " – " + last.display(_DATE) }
  } else if end == start {
    start.display(_DATE) + ", " + start.display(_CLOCK) + zone
  } else if (end.year(), end.month(), end.day()) == (start.year(), start.month(), start.day()) {
    start.display(_DATE) + ", " + start.display(_CLOCK) + "–" + end.display(_CLOCK) + zone
  } else {
    start.display(_DATE + ", " + _CLOCK) + " – " + end.display(_DATE + ", " + _CLOCK) + zone
  }
}

#let _repeat-text(r) = {
  if type(r) == str { return r }
  let n = r.at("interval", default: 1)
  let unit = r.every
  let base = if n == 1 { "every " + unit } else { "every " + str(n) + " " + unit + "s" }
  let on = if "on" in r { " on " + r.on.join(", ") } else { "" }
  let end = if "until" in r {
    " until " + r.until.display(_DATE)
  } else if "count" in r {
    ", " + str(r.count) + " times"
  } else { "" }
  base + on + end
}

#let _field(label, value) = {
  html.elem("dt", label)
  html.elem("dd", value)
}

// HTML only, as every record block in this family: `html.elem` contributes
// nothing on a paged target. `head` and `who` relabel the block for a meeting.
#let _fields(e, head: "Event", who: "Who") = {
  html.elem("div", attrs: (class: "event-fields-head"), head)
  html.elem("dl", attrs: (class: "event-fields"), {
    _field("When", _when(e))
    if "repeat" in e { _field("Repeats", _repeat-text(e.repeat)) }
    if "where" in e {
      _field("Where", if type(e.where) == array { e.where.join(", ") } else { e.where })
    }
    if "who" in e {
      _field(who, e.who.map(n => ref(label("idea:" + n))).join(", "))
    }
    if e.at("status", default: "confirmed") != "confirmed" { _field("Status", e.status) }
  })
}

// `#event("talk", datetime(..), duration: duration(hours: 1), where: "Room 201")[body]`
// is `timed(idea)` plus a when/where/who block above the body.
#let event(
  name,
  start,
  duration: none,
  zone: none,
  repeat: none,
  except: none,
  where: none,
  who: none,
  status: none,
  tags: none,
  kind: none,
  ..args,
) = {
  let body = args.pos().at(0, default: none)
  let e = event-of(event-tags(
    start: start, duration: duration, zone: zone, repeat: repeat,
    except: except, where: where, who: who, status: status,
  ))
  // `e` is `none` only for a `start` of none, which `event-tags` has already rejected.
  let full = { _fields(e); body }
  timed(core.idea)(
    name,
    start: start, duration: duration, zone: zone, repeat: repeat,
    except: except, where: where, who: who, status: status,
    tags: tags, kind: kind,
    ..args.named(),
    full,
  )
}
