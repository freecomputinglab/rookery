// Unit fixture for @rookery/events. Run with `just test` from `events/0.1.0`.
// An `assert` that fails fails the compile with a line number.

#import "/src/lib.typ": *
#import "@rookery/core:0.2.1": idea, ideas, events, rookery

#show: rookery

#let t(h, m) = datetime(year: 2027, month: 3, day: 4, hour: h, minute: m, second: 0)
#let d(y, m, dd) = datetime(year: y, month: m, day: dd)

// Nothing given: an empty fragment, which merges into any `tags:`.
#assert.eq(event-tags(), (:))
#assert.eq(EVENT-KEY, "event")

// Form one: a bare datetime is an instant.
#assert.eq(event-tags(start: t(16, 0)), (event: t(16, 0)))
#assert.eq(event-of((event: t(16, 0))), (start: t(16, 0)))
#assert.eq(event-end-of((event: t(16, 0))), t(16, 0))
#assert.eq(event-duration-of((event: t(16, 0))), duration(seconds: 0))
#assert.eq(event-all-day((event: t(16, 0))), false)

// Form two: a dictionary, keys in the order the builder writes them, `none`s dropped.
#let talk = event-tags(start: t(16, 0), duration: duration(hours: 1), where: "Room 201", who: (<ada>, "idea:grace"))
#assert.eq(talk, (event: (start: t(16, 0), duration: duration(hours: 1), where: "Room 201", who: ("ada", "grace"))))
#assert.eq(event-of(talk), talk.event)
#assert.eq(event-start-of(talk), t(16, 0))

// The end is derived from start and duration.
#assert.eq(event-end-of(talk), t(17, 0))
#assert.eq(event-end-of(event-tags(start: t(23, 30), duration: duration(hours: 1))), datetime(year: 2027, month: 3, day: 5, hour: 0, minute: 30, second: 0))

// A date with no time is all-day, and its duration defaults to one day.
#let day = event-tags(start: d(2027, 6, 10), where: "Lisbon")
#assert.eq(event-all-day(day), true)
#assert.eq(event-duration-of(day), duration(days: 1))
#assert.eq(event-end-of(day), d(2027, 6, 11))
#assert.eq(event-end-of(event-tags(start: d(2027, 6, 10), duration: duration(days: 3))), d(2027, 6, 13))
// A bare date is the all-day form of an instant.
#assert.eq(event-all-day(event-tags(start: d(2027, 6, 10))), true)
#assert.eq(event-end-of(event-tags(start: d(2027, 6, 10))), d(2027, 6, 11))

// The readers answer none for a note with no event.
#assert.eq(event-of((:)), none)
#assert.eq(event-start-of((:)), none)
#assert.eq(event-end-of((:)), none)
#assert.eq(event-all-day((:)), false)

// `repeat`: shorthand and dictionary are stored as written.
#assert.eq(event-tags(start: t(9, 0), repeat: "weekly").event.repeat, "weekly")
#let weekly = event-tags(
  start: t(9, 30), duration: duration(minutes: 75),
  repeat: (every: "week", on: ("mo", "we"), until: d(2027, 12, 10)),
  except: (d(2027, 11, 25),),
)
#assert.eq(weekly.event.repeat, (every: "week", on: ("mo", "we"), until: d(2027, 12, 10)))
#assert.eq(weekly.event.except, (d(2027, 11, 25),))
#assert.eq(event-end-of(weekly), t(10, 45))
#assert.eq(event-tags(start: t(9, 0), repeat: (every: "month", interval: 2, count: 6)).event.repeat.count, 6)

// Zones: an IANA name and "AoE" are both accepted.
#assert.eq(event-tags(start: t(9, 0), zone: "AoE").event.zone, "AoE")
#assert.eq(event-tags(start: t(9, 0), zone: "Europe/Lisbon").event.zone, "Europe/Lisbon")

// Status and `where` as an array.
#assert.eq(event-tags(start: t(9, 0), status: "cancelled").event.status, "cancelled")
#assert.eq(event-tags(start: t(9, 0), where: ("a", "b")).event.where, ("a", "b"))

// The wire form of the duration is ISO 8601 (core's serializer).
#import "@rookery/core:0.2.1": idea-to-json

// `timed` merges the fragment into the caller's tags and declares the kind.
#let timed-note = timed(idea)
#timed-note("units-timed", created: d(2027, 1, 2), start: t(16, 0), duration: duration(hours: 1), tags: "talks")[Body.]
#timed-note("units-untimed", tags: "talks")[Body.]
#event("units-event", t(16, 0), duration: duration(hours: 1), where: "Room 201", who: <units-timed>, created: d(2027, 1, 2))[Body.]
#context {
  let rows = ideas(values: true)
  let row(n) = rows.filter(r => r.name == n).at(0)
  let timed-row = row("units-timed")
  assert.eq(timed-row.tags-dict.at("event"), (start: t(16, 0), duration: duration(hours: 1)))
  assert("talks" in timed-row.tags-dict)
  assert.eq(timed-row.kinds, (EVENT-KIND.id,))
  assert.eq(row("units-untimed").kinds, ())
  assert("event" not in row("units-untimed").tags-dict)
  let ev = row("units-event")
  assert.eq(ev.kinds, (EVENT-KIND.id,))
  assert.eq(
    idea-to-json(ev).tags.event,
    (start: "2027-03-04T16:00:00", duration: "PT1H", where: "Room 201", who: ("units-timed",)),
  )
}

#assert.eq(EVENT-KIND.tag, "event")
#assert.eq(EVENT-KIND.id, "https://tangled.org/fcl.ohrg.org/rookery/events/0.1.0/schema.json#/$defs/event")

// The JSCalendar form: floating LocalDateTimes, `timeZone` from `zone`.
#let std(name) = event-to-jscalendar(ideas(values: true).filter(r => r.name == name).at(0))
#event("std-pin", t(16, 0), duration: duration(hours: 1), where: "Room 201", who: <units-timed>, status: "tentative", created: d(2027, 1, 2))[Pin.]
#event("std-span", d(2027, 6, 10), duration: duration(days: 3), where: ("Lisbon", "online"), zone: "AoE", created: d(2027, 1, 2))[Span.]
#event("std-weekly", t(9, 30), duration: duration(minutes: 75), zone: "Europe/Lisbon",
  repeat: (every: "week", on: ("mo", "we"), until: d(2027, 12, 10)),
  except: (d(2027, 11, 25),), created: d(2027, 1, 2))[Weekly.]
#event("std-lisbon", datetime(year: 2027, month: 3, day: 1, hour: 18, minute: 0, second: 0), zone: "Europe/Lisbon",
  repeat: (every: "week", on: ("mo",), until: d(2027, 6, 28)), except: (d(2027, 3, 8),), created: d(2027, 1, 2))[Lisbon.]
#event("std-floating", datetime(year: 2027, month: 3, day: 1, hour: 18, minute: 0, second: 0),
  repeat: (every: "week", until: d(2027, 6, 28)), created: d(2027, 1, 2))[Floating.]
#event("std-utc", datetime(year: 2027, month: 3, day: 1, hour: 18, minute: 0, second: 0), zone: "Etc/GMT+5",
  repeat: (every: "week", until: d(2027, 6, 28)), created: d(2027, 1, 2))[Fixed.]
#event("std-daily", t(9, 0), repeat: "daily", created: d(2027, 1, 2))[Daily.]
#context {
  let pin = std("std-pin")
  assert.eq(pin, (
    "@type": "Event", uid: "std-pin", title: "std-pin", start: "2027-03-04T16:00:00",
    updated: "2027-01-02T00:00:00Z", duration: "PT1H",
    locations: ("1": ("@type": "Location", name: "Room 201")),
    participants: ("units-timed": ("@type": "Participant", name: "units-timed", roles: (attendee: true))),
    status: "tentative",
  ))
  // `uid` is the note name, the id other kinds' `relatedTo` entries point at.
  assert.eq(pin.uid, "std-pin")
  let span = std("std-span")
  assert.eq(span.start, "2027-06-10T00:00:00")
  assert.eq(span.showWithoutTime, true)
  assert.eq(span.duration, "P3D")
  assert.eq(span.timeZone, "Etc/GMT+12")
  assert.eq(span.locations.keys(), ("1", "2"))
  assert("status" not in span)
  let weekly = std("std-weekly")
  assert.eq(weekly.timeZone, "Europe/Lisbon")
  assert.eq(weekly.duration, "PT1H15M")
  assert.eq(weekly.recurrenceRules, (("@type": "RecurrenceRule", frequency: "weekly", byDay: (("@type": "NDay", day: "mo"), ("@type": "NDay", day: "we")), count: 81),))
  assert.eq(weekly.recurrenceOverrides, ("2027-11-25T09:30:00": (excluded: true)))
  // Mondays 2027-03-01..06-28 are 18, the excluded 8 March still counting; only a zoned rule drops `until`.
  let lisbon = std("std-lisbon")
  assert.eq(lisbon.recurrenceRules, (("@type": "RecurrenceRule", frequency: "weekly", byDay: (("@type": "NDay", day: "mo"),), count: 18),))
  assert.eq(std("std-floating").recurrenceRules.first().until, "2027-06-28T23:59:59")
  assert.eq(std("std-utc").recurrenceRules.first().until, "2027-06-28T23:59:59")
  let daily = std("std-daily")
  assert.eq(daily.recurrenceRules, (("@type": "RecurrenceRule", frequency: "daily"),))
  assert("duration" not in daily)
  assert("showWithoutTime" not in daily)
  // The converter is the kind's standard, so `events(format: "standard")` yields one object per event note.
  assert.eq(EVENT-KIND.standard, event-to-jscalendar)
  let out = events(kind: EVENT-KIND, format: "standard")
  assert(out.all(o => o.at("@type") == "Event"))
  assert(out.map(o => o.uid).contains("std-weekly"))
}

// The builders.
#assert.eq(jscal-group("g", "Course", (jscal-task("t", "Essay", due: d(2027, 5, 1)),)).entries.at(0).showWithoutTime, true)
#assert.eq(jscal-group("g", "Course", ()).at("@type"), "Group")

// A meeting's derived title resolves its `with:` ref to the participant's name.
#let meet = meetings("std", today: d(2027, 3, 1))
#idea("std-ada", title: [Ada])[A person.]
#meet("std-meet", with: <std-ada>, on: d(2027, 3, 2))[Notes.]
#context {
  let m = std("std-meet")
  assert.eq(m.title, "Meeting with Ada on 2.3.27", message: m.title)
  assert.eq(m.participants.at("std-ada").name, "Ada")
}
