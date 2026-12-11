#set document(
  title: "Rookery - @rookery/meetings",
  date: datetime(year: 2026, month: 8, day: 20),
)

#idea(<rookery-meetings>, tag: "package", title: [`@rookery/meetings`])[
  Mints a meeting as an idea, recording who was in the room, when it happened, and what was said.

  A meeting names the people it was with by pointing at the ideas that already stand for them, so the record and the person are the same kind of thing.

  ```typ
  #import "@rookery/core:0.2.0": idea, rookery
  #import "@rookery/meetings:0.2.0": meeting
  #show: rookery

  #idea("doshi-velez-finale", title: [Finale Doshi-Velez])[A person.]

  /* The title is synthesized from the participants and the date, coming out as
     "Meeting with Finale Doshi-Velez on 10.9.26". A reference date has to come
     from somewhere, whether today: here, today: on the factory below, or the
     document's own #set document(date: ..). There is no wall-clock fallback. */
  #meeting(
    <doshi-velez-26-9-10>,
    with: <doshi-velez-finale>,
    on: datetime(year: 2026, month: 9, day: 10),
    today: datetime(year: 2026, month: 9, day: 10),
  )[
    What was said.
  ]
  ```

  == `with:`, `on:` and `today:`

  `with:` names who was in the room.
  It takes a label (`<hagen-blix>`, the form to prefer, since it reads on the page as the reference it is), a bare string (`"hagen-blix"`) or a full id (`"idea:hagen-blix"`), and an array of any mixture of them for a meeting with more than one person.
  One name needs no array: `with: <hagen-blix>` and `with: (<hagen-blix>,)` store the same thing.

  Each name renders as a `ref`, not as text you typed.
  A `ref` takes the resolved title of the note it points at, so a person's name is written once, on their own idea, and a rename reaches every meeting.
  It also earns that person a backlink, so their page ends up listing every meeting they were in.
  Nothing checks that the target is a person; the key names a relation, and a lab or a reading group serves as well.

  `on:` is a `datetime`, the day the meeting happened.
  It is written to two places.
  It becomes the `occurred` entry in the idea's `@rookery/timeline` log, which makes the date an event the rail can draw, and it sets `created:`, which makes the date a field you can filter and sort by.
  Both come from the one value, so they cannot disagree.

  Both `with:` and `on:` feed the title.
  A meeting that gives no `title:` is called `Meeting with Finale Doshi-Velez on 10.9.26`, or `Meeting with Finale Doshi-Velez` without a date, or `Meeting on 10.9.26` without a person.
  A meeting that gives its own `title:` keeps it.
  An unlabelled meeting with `with:` and no `on:` also needs an id, and takes it from the participants: `#meeting(with: <hagen-blix>)[..]` is `idea:meeting-with-hagen-blix`, because a title made only of refs would slug to the same id for everyone.

  Typst has no wall clock, so the rail under the record needs `today:` to say what has happened and what is still booked.
  Give it once on the factory below, or per call, or set `#set document(date: ..)` and give it nowhere.
  With none of the three, `@rookery/timeline` panics and names the fixes rather than guess.

  Two combinations are refused, because each answers one question twice.
  `on:` together with `created:` fails with ``on: and created: are the same date for a meeting``, and `on:` together with a `timeline:` that already holds `occurred` fails with ``on: writes the occurred log entry, and timeline: already names it``.
  `on:` must also be a `datetime`.

  == Binding a page tag

  Where a whole site's meetings share a page tag, bind the constructor once and write the tag nowhere else.

  ```typ
  #import "@rookery/meetings:0.2.0": meetings

  #let meeting = meetings("digital-theory-lab", today: TODAY)
  #meeting(<blix-27-8-26>, with: <hagen-blix>, on: d)[..]
  ```

  == The record, and where it goes

  A meeting opens with a record, then the rail, then what was said, in that order.
  The record is a `Meeting` label over a one-row list, `With` against the refs from `with:` joined by commas.
  A meeting with no `with:` draws no record, only the rail and the body.
  The rail is `@rookery/timeline`'s `timeline-view`, drawn from the meeting's own tags with `today:`.

  All of it lives inside the note's body and not in a page template.
  A `window` renders a note's body wherever it transcludes it and knows nothing of the project's page chrome, so a record drawn by a template would exist on the note's own page and nowhere else.
  The record is HTML only; under a PDF export the prose renders and the record does not.

  What a meeting writes to its tags is small.

  #table(
    columns: (auto, auto, 1fr),
    table.header([Tag], [Constant], [Holds]),

    [`meeting`], [`MEETING-KEY`], [A flat tag on every meeting, so `tags:meeting` finds them all. A call site that names it keeps its own value.],
    [`meeting-with`], [`MEETING-WITH-KEY`], [The array of names `with:` resolved. Absent when there is no `with:`. A valued key, because a tag per person would put every name into an `idea-tag-<key>` class and keep it CSS-safe forever.],
    [`occurred`], [`OCCURRED-STAGE`], [A stage in the timeline log, written by `on:`. Not one of the reserved `scheduled`, `deadline` and `closed`: those are plans, and this is the event.],
  )

  There is no lifecycle beyond that.
  A todo moves through stages because its future is open; a meeting is finished the moment it is written.

  == Arguments `#meeting` passes through

  `#meeting` takes `with:` and `on:` and hands the rest to `#idea`, so every argument of `idea` works here too, `title:` and `created:` among them.
  Five of them it handles itself.

  #table(
    columns: (auto, auto, 1fr),
    table.header([Argument], [Default], [What it does]),

    [`created`], [`on`], [The creation date. Set from `on:` when that is given; giving both is an error.],
    [`deadline`], [`none`], [A due date for something the meeting leaves open, folded into the log as `@rookery/timeline`'s `deadline`.],
    [`scheduled`], [`none`], [A planned date, folded into the log as `scheduled`. A meeting booked for later takes `scheduled:` where one that happened takes `on:`.],
    [`tags`], [`none`], [Tags for this meeting, in any shape a rookery `tags:` takes. They merge under the factory's tags and the derived ones.],
    [`timeline`], [`none`], [A dictionary of stages to dates, in the form `timeline-tags` takes. It must not name `occurred` when `on:` is given.],
  )

  `tag:` is accepted as well, the per-call spelling the factory below uses to fix one more tag onto every meeting.

  ```typ
  #meeting(
    <blix-follow-up>,
    with: <hagen-blix>,
    scheduled: datetime(year: 2026, month: 10, day: 2),
    tags: "follow-up",
    today: datetime(year: 2026, month: 9, day: 10),
  )[
    To talk about the second draft.
  ]
  ```

  The body is the last positional argument, and a name may come before it: `#meeting(<x>)[..]` or `#meeting[..]`.
  Any other count of positionals fails with a message saying so.

  == Reading a meeting back

  `meeting-with-of` and `occurred-of` read the two derived keys.
  Both take the tag dictionary, which is what `tag-data().at("idea:doshi-velez-26-9-10")` returns or what an `ideas(values: true)` row carries as `tags-dict`, so a view over meetings costs no registry read of its own.

  ```typ
  #import "@rookery/core:0.2.0": tag-data
  #import "@rookery/meetings:0.2.0": meeting-with-of, occurred-of

  #context {
    let t = tag-data().at("idea:doshi-velez-26-9-10")
    occurred-of(t)      // datetime(2026, 9, 10)
    meeting-with-of(t)  // ("doshi-velez-finale",)
  }
  ```

  `meeting-with-of` answers `()` for a note with no `with:`, and `occurred-of` answers `none` for one with no `on:`.
  The package also exports `MEETING-KEY`, `MEETING-WITH-KEY` and `OCCURRED-STAGE`, for a query that should not repeat the strings.

  == Styling

  The record is two elements: `.meeting-fields-head` is the label and `.meeting-fields` the list under it.
  Five custom properties theme it, each read as `var(--x, <default>)`, so setting one is enough.

  #table(
    columns: (auto, auto, 1fr),
    table.header([Property], [Default], [What it sets]),

    [`--meeting-fg`], [`inherit`], [The text of a field's value.],
    [`--meeting-muted`], [`gray`], [The label and a field's name.],
    [`--meeting-line`], [`var(--timeline-line, currentColor)`], [The rules between fields.],
    [`--meeting-gap`], [`0.4rem`], [Space between a field's text and the rule under it.],
    [`--meeting-gutter`], [`var(--timeline-gutter, 7.5em)`], [The width of the name column.],
  )

  `--meeting-gutter` reads `--timeline-gutter` first, so setting that one property lines the record up with the rail beneath it.
  The rules sit in `@layer meetings`, which means any unlayered rule in your own stylesheet wins whatever its specificity.
]
