// `#meetings(..)` and `#meeting`: an event with people attached.
//
//   #let meeting = meetings("lab")
//   #meeting(<dv-26-9-10>, with: <doshi-velez-finale>,
//            on: datetime(year: 2026, month: 9, day: 10))[..]
//
// A meeting is an `event` note carrying the presence tag `meeting`, so
// `tags:meeting` is askable corpus-wide. `on:` is the event's `start` (a date
// for an all-day meeting, a datetime for a timed one) and `with:` its `who`.
// `duration:`, `zone:`, `where:`, `repeat:`, `except:` and `status:` pass
// through to the event tag. A meeting writes no timeline log; a caller wanting
// one composes `dated(meeting)` from @rookery/timeline.

#import "@rookery/core:0.2.1" as core
#import "tag.typ": event-tags, event-of, event-start-of
#import "event.typ": timed, _fields

#let MEETING-KEY = "meeting"

// Readers over a tag dictionary: who the meeting was with, and when it began.
#let meeting-with-of(tags) = {
  let e = event-of(tags)
  if e == none { () } else { e.at("who", default: ()) }
}
#let occurred-of(tags) = event-start-of(tags)

#let _CSS-SAFE-RE = regex("^[a-zA-Z0-9]([a-zA-Z0-9-]*[a-zA-Z0-9])?$")
#let _css-safe(name) = assert(
  type(name) == str and name.match(_CSS-SAFE-RE) != none,
  message: "@rookery/events: the page tag "
    + repr(name)
    + " is not usable as a CSS class fragment. Use alphanumerics and interior hyphens only.",
)

// "10.9.26": the short form @rookery/timeline writes its rail dates in, so a
// meeting's title reads like the rest of a rookery.
#let _fmt-day(d) = d.display("[day padding:none].[month padding:none].[year repr:last_two]")

#let _refs(who) = who.map(n => ref(label("idea:" + core._norm(n)))).join(", ")

// The factory: each positional argument is a page tag, in any shape a rookery
// `tags:` takes. `today:` is accepted and unused, as is a per-call `today:`;
// a meeting draws no rail that would need one.
#let meetings(..names, today: none) = {
  assert(
    names.named().len() == 0,
    message: "@rookery/events: #meetings takes the page's tags POSITIONALLY — "
      + "`meetings(TAG_NAME)`. Got the named argument(s) "
      + names.named().keys().join(", ")
      + ", which would be silently dropped.",
  )
  let own = names.pos().fold((:), (acc, t) => acc + core._norm-tags(t))
  for (k, _) in own.pairs() { _css-safe(k) }
  (
    tags: none,
    tag: none,
    with: none,
    on: none,
    today: none,
    created: none,
    duration: none,
    zone: none,
    where: none,
    repeat: none,
    except: none,
    status: none,
    ..args,
  ) => {
    for k in ("scheduled", "deadline", "timeline") {
      assert(
        k not in args.named(),
        message: "@rookery/events: a meeting writes no timeline log, so it takes no `"
          + k + ":`. Compose `dated(meeting)` from @rookery/timeline for one.",
      )
    }
    assert(
      on == none or type(on) == datetime,
      message: "@rookery/events: `on:` is when the meeting takes place and must be a "
        + "datetime — got " + repr(on) + ".",
    )
    // `with:` and the other event fields live in the `event` tag, which needs
    // a start.
    let rest = (with: with, duration: duration, zone: zone, where: where, repeat: repeat, except: except, status: status)
    assert(
      on != none or rest.values().all(v => v == none),
      message: "@rookery/events: a meeting's "
        + rest.pairs().filter(((_, v)) => v != none).map(((k, _)) => "`" + k + ":`").join(", ")
        + " is stored on its event, which needs `on:`. Give the meeting a date.",
    )
    assert(
      not (on != none and created != none),
      message: "@rookery/events: `on:` and `created:` are the same date for a "
        + "meeting — `on:` sets `created:` itself. Give one of them.",
    )
    let pos = args.pos()
    assert(
      pos.len() == 1 or pos.len() == 2,
      message: "@rookery/events: #meeting takes a body, optionally preceded by a "
        + "name — `#meeting(<x>)[..]` or `#meeting[..]` — got "
        + str(pos.len())
        + " positional argument(s).",
    )
    let name = if pos.len() == 2 { pos.at(0) } else { none }
    let body = pos.last()
    // The page's own tags on the right of the caller's; `meeting` merges under all.
    let all-tags = core._merge-base-tags(
      MEETING-KEY,
      core._norm-tags(tags) + core._norm-tags(tag) + own,
    )
    let e = if on == none { none } else {
      event-of(event-tags(
        start: on, duration: duration, zone: zone, repeat: repeat,
        except: except, where: where, who: with, status: status,
      ))
    }
    let who = if e == none { () } else { e.at("who", default: ()) }
    let stamp = if on == none { none } else { _fmt-day(on) }
    // Refs, so a person's name is typed once, on their own note; the plain-text
    // projection resolves each to its target's name.
    let derived = if "title" in args.named() {
      (:)
    } else if who.len() > 0 {
      (title: [Meeting with #_refs(who) on #stamp])
    } else if stamp != none {
      (title: [Meeting on #stamp])
    } else {
      (:)
    }
    let full = {
      if e != none { _fields(e, head: "Meeting", who: "With") }
      body
    }
    // `created` is a row field on every `ideas()` row, so a meeting's date sorts
    // and filters without a tag walk.
    let resolved-created = if created != none { created } else { on }
    let mint = timed(core.idea).with(
      start: on, duration: duration, zone: zone, repeat: repeat,
      except: except, where: where, who: with, status: status,
      tags: all-tags, created: resolved-created,
      ..derived, ..args.named(),
    )
    // A name is positional and Typst cannot pass "no positional here", so an
    // unnamed meeting is called with the body alone.
    if name == none { mint(full) } else { mint(name, full) }
  }
}

// The bare form, for a project with no page tags to fold in.
#let meeting = meetings()
