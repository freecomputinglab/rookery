// Unit fixture for `#meeting`: the tags it stores, the date it sets, the title
// it derives. An `assert` that fails fails the compile with a line number.
#import "/src/lib.typ": *
#import "@rookery/core:0.2.1": idea, ideas, rookery, tag-data

#show: rookery

#let ON = datetime(year: 2026, month: 9, day: 10)
#let AT = datetime(year: 2026, month: 9, day: 10, hour: 16, minute: 0, second: 0)
#let meeting = meetings("lab", today: ON)

#idea("doshi-velez-finale", title: [Finale Doshi-Velez])[A person.]
#idea("hagen-blix", title: [Hagen Blix])[Another person.]

#meeting("dv", with: <doshi-velez-finale>, on: ON)[What was said.]
#meeting("plain")[Nothing declared.]
#meeting("titled", with: <doshi-velez-finale>, on: ON, title: [Own title])[Titled.]
#meeting("dated", on: ON)[Nobody named.]
#meeting("timed", with: (<doshi-velez-finale>, "idea:hagen-blix"), on: AT,
  duration: duration(hours: 1), where: "Room 201")[An hour in a room.]
// Unnamed and dated: the id comes from the derived title, whose refs carry no
// plain text, so it reads as the date alone.
#meeting(with: <doshi-velez-finale>, on: ON)[Dated, unnamed.]

#context {
  let rows = ideas().map(r => (r.name, r)).to-dict()

  // `on:` sets `created`, the row field every date-sorted view reads.
  assert.eq(rows.dv.created, ON, message: "created is " + repr(rows.dv.created))
  assert.eq(rows.dated.created, ON)
  assert.eq(rows.plain.created, none)

  // The derived title, as plain text: a ref resolves to its target's name.
  assert.eq(rows.dv.label, "Meeting with Finale Doshi-Velez on 10.9.26", message: "label is " + repr(rows.dv.label))
  assert.eq(rows.dated.label, "Meeting on 10.9.26")
  // Every participant is named, so the label a feed item carries is never
  // "Meeting with , on ..".
  assert.eq(rows.timed.label, "Meeting with Finale Doshi-Velez, Hagen Blix on 10.9.26", message: "label is " + repr(rows.timed.label))
  assert.eq(rows.titled.label, "Own title")

  // A dated meeting is kind `event` and carries the `meeting` tag.
  assert.eq(rows.dv.kinds, (EVENT-KIND.id,), message: "kinds are " + repr(rows.dv.kinds))
  // A dateless one has no event, so no kind.
  assert.eq(rows.plain.at("kinds", default: ()), ())

  let dv = tag-data().at("idea:dv")
  assert("meeting" in dv, message: "no meeting tag: " + repr(dv.keys()))
  assert("lab" in dv, message: "the factory's page tag is missing")
  assert.eq(event-of(dv).start, ON)
  assert.eq(event-of(dv).who, ("doshi-velez-finale",))
  assert.eq(occurred-of(dv), ON)
  assert.eq(meeting-with-of(dv), ("doshi-velez-finale",))
  assert("meeting-with" not in dv)
  assert("timeline" not in dv, message: "a meeting wrote a log: " + repr(dv.keys()))

  // `on:` alone is the bare-datetime form, all-day.
  let dated = tag-data().at("idea:dated")
  assert.eq(dated.event, ON)
  assert(event-all-day(dated))
  assert.eq(meeting-with-of(dated), ())

  // A time and a duration pass through to the event.
  let timed = tag-data().at("idea:timed")
  assert.eq(event-of(timed).duration, duration(hours: 1))
  assert.eq(event-of(timed).where, "Room 201")
  assert.eq(event-end-of(timed), datetime(year: 2026, month: 9, day: 10, hour: 17, minute: 0, second: 0))
  assert.eq(meeting-with-of(timed), ("doshi-velez-finale", "hagen-blix"))
  assert.eq(occurred-of(timed), AT)

  // A meeting with neither argument stores no event.
  let plain = tag-data().at("idea:plain")
  assert.eq(event-of(plain), none)
  assert.eq(occurred-of(plain), none)
  assert.eq(meeting-with-of(plain), ())
  assert("meeting" in plain)

  let unnamed = tag-data().at("idea:meeting-with-on-10-9-26")
  assert.eq(meeting-with-of(unnamed), ("doshi-velez-finale",))
  assert.eq(occurred-of(unnamed), ON)
}
