#set document(
  title: "Rookery - meetings in @rookery/events",
  date: datetime(year: 2026, month: 12, day: 24),
)

#idea(<rookery-meetings>, tag: "package", title: [Meetings, in `@rookery/events`])[
  A meeting is an event with people attached, and `@rookery/events` mints one with `#meeting`.
  It records who was in the room, when and where it took place, and what was said.

  A meeting names the people it was with by pointing at the ideas that already stand for them, so the record and the person are the same kind of thing.

  ```typ
  #import "@rookery/core:0.2.1": idea, rookery
  #import "@rookery/events:0.1.0": meeting
  #show: rookery

  #idea("doshi-velez-finale", title: [Finale Doshi-Velez])[A person.]

  /* Untitled, so it is called "Meeting with Finale Doshi-Velez on 10.9.26". */
  #meeting(
    <doshi-velez-26-9-10>,
    with: <doshi-velez-finale>,
    on: datetime(year: 2026, month: 9, day: 10, hour: 16, minute: 0, second: 0),
    duration: duration(hours: 1),
    where: "Room 201",
  )[
    What was said.
  ]
  ```

  == `on:` and `with:`

  `on:` is the event's start.
  A `datetime` with no time gives an all-day meeting; one with a time gives a timed one, read as wall-clock time wherever the meeting was.
  It also sets the note's `created:`, so a meeting's date sorts and filters like any other note's; giving both is an error.

  `with:` is the event's `who`.
  It takes a label (`<hagen-blix>`, the form to prefer), a bare string or a full id, and an array of any mixture of them.
  Each name renders as a `ref`, so a person's name is written once, on their own idea, and their page lists every meeting they were in.

  `duration:`, `zone:`, `where:`, `repeat:`, `except:` and `status:` pass straight to the event, as they would to `#event`.
  All of them, `with:` included, live on the event, so each needs `on:`.

  A meeting that gives no `title:` is called `Meeting with Finale Doshi-Velez on 10.9.26`, or `Meeting on 10.9.26` without a person.

  == Binding a page tag

  Where a whole site's meetings share a page tag, bind the constructor once and write the tag nowhere else.

  ```typ
  #import "@rookery/events:0.1.0": meetings

  #let meeting = meetings("digital-theory-lab")
  #meeting(<blix-27-8-26>, with: <hagen-blix>, on: d)[..]
  ```

  == What a meeting stores

  A dated meeting is kind `event` and carries two tags: `event`, holding the start and everything passed through to it, and `meeting` (`MEETING-KEY`), a flat tag so `tags:meeting` finds them all.
  A meeting with no `on:` carries only `meeting`.

  It opens with a record, a `Meeting` label over When, Where and With rows, in the same markup and classes `#event` uses (`.event-fields-head`, `.event-fields`).
  The record is HTML only.

  A meeting writes no timeline log, and refuses `scheduled:`, `deadline:` and `timeline:`.
  One that needs a log is composed with `@rookery/timeline`'s `dated`: `dated(meeting)`.

  == Reading a meeting back

  `meeting-with-of` and `occurred-of` take a tag dictionary, as `tag-data().at(..)` returns it.

  ```typ
  #import "@rookery/core:0.2.1": tag-data
  #import "@rookery/events:0.1.0": meeting-with-of, occurred-of

  #context {
    let t = tag-data().at("idea:doshi-velez-26-9-10")
    occurred-of(t)      // the event's start
    meeting-with-of(t)  // ("doshi-velez-finale",)
  }
  ```

  `meeting-with-of` answers `()` for a meeting with no `with:`, and `occurred-of` answers `none` for one with no `on:`.
]
