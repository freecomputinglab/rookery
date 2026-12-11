#set document(
  title: "Rookery - @rookery/cfps",
  date: datetime(year: 2026, month: 8, day: 20),
)

#idea(<rookery-cfps>, tag: "package", title: [`@rookery/cfps`])[
  Models a venue and the calls it puts out.
  Each call is a single idea carrying its deadline, its portal, and what happened when it was answered.

  The venue is the thing that recurs and the call is the round, so a programme you apply to three years running is one `#venue` and three `#cfp`s pointing at it by label.

  ```typ
  #import "@rookery/core:0.2.0": rookery
  #import "@rookery/cfps:0.2.0": cfps
  #show: rookery

  #let TODAY = datetime(year: 2026, month: 6, day: 1)

  /* Every call names one of these kinds, so a typo fails at the call rather
     than minting a round no ladder governs. */
  #let (venue, cfp, cfp-state, panel) = cfps(kinds: (
    postdoc: (sort: "job", ladder: (transit: ("submitted",), terminal: ("offered", "rejected"))),
  ))

  #venue("acme", title: [Acme University])[A programme that runs every year.]

  /* State comes from the dates rather than a field. A future deadline with
     nothing sent is open. */
  #cfp(
    "acme-postdoc-26",
    venue: <acme>,
    kind: "postdoc",
    deadline: datetime(year: 2026, month: 1, day: 1),
    today: TODAY,
  )[A round that lapsed with nothing sent.]

  /* A submitted stage and no terminal rung is in flight, and a terminal rung
     settles the round. Stage names are checked against the kind's ladder. */
  #cfp(
    "acme-postdoc-25",
    venue: <acme>,
    kind: "postdoc",
    deadline: datetime(year: 2025, month: 1, day: 1),
    timeline: (
      submitted: datetime(year: 2024, month: 12, day: 1),
      offered: datetime(year: 2025, month: 2, day: 1),
    ),
    today: TODAY,
  )[A round that was answered, and settled.]

  /* Panels filter on exactly those words. Pass today: everywhere, as it has no
     fallback. */
  #panel(state: "settled", today: TODAY)
  ```

  == A call and its answer are one note

  A call for papers or applications and whatever came back from it are one attempt, seen before and after.
  Two notes would mean two places for a deadline or a decision to disagree, and "what became of this" would be an edge to walk rather than a fact on the note.
  `#cfp` keeps both on one note, and its log (the dated history from `@rookery/timeline`) carries the story from wire to verdict.

  A `#venue` is the other half, and it is thin on purpose.
  It is the durable place a call recurs from, a programme or a conference series or a journal, and it carries no dates and closes nothing.
  Two rounds of one programme are two `#cfp`s sharing one `#venue`.

  Every `#cfp` is also a `#todo` from `@rookery/todos`.
  An open call is outstanding work, so it turns up in `#todo-table` with no wiring, and it carries `priority:` exactly as any todo does.
  It closes when it is answered or when its deadline lapses unanswered: `#cfp` works out that date itself (the earliest real answer, else the deadline) and passes it as the todo's `done:`.
  Closing is therefore a dated entry in the log, and `is-closed`, `#todo-table` and your own worklists all read the one entry.

  == The factory

  The package cannot know that `offered` ends a job application while `accepted` ends a conference submission and sits in the middle of a journal's review.
  That vocabulary is yours, project by project, so `cfps(kinds:)` is a factory: you bind it to your kinds once and it hands back the functions that vocabulary makes possible.

  ```typ
  #let (venue, cfp, cfp-state, panel) = cfps(kinds: (
    job: (
      sort: "job",
      ladder: (transit: ("submitted", "interview"), terminal: ("offered", "rejected", "dropped")),
    ),
    journal: (
      sort: "journal",
      ladder: (transit: ("submitted", "review-*"), terminal: ("accepted", "desk-rejected")),
    ),
  ))
  ```

  `kinds:` maps a kind name to `(sort:, ladder:)`.
  The `ladder:` is a `@rookery/timeline` ladder, with `transit:` and `terminal:` arrays of stage names, and a trailing `-*` names a family (`review-*` matches `review-1`, `review-2`, and so on).
  A malformed `kinds:` fails at the factory call rather than on whichever `#cfp` first names a bad kind.

  #table(
    columns: (auto, 1fr),
    table.header([Name], [What it is]),

    [`venue`], [Mints a venue note.],
    [`cfp`], [Mints a call, bound to your kinds.],
    [`cfp-state`], [Reads a note's tags as one of four states, covered below. It is a plain function: pass it `ladder:` and `today:` yourself.],
    [`panel`], [Draws the rounds table, bound to the same kinds.],
  )

  `real-stage-of(tags, today:)` is exported by the package itself rather than returned by the factory, since it needs no kinds.
  It gives the last stage actually reached, with `deadline`, `scheduled` and `closed` set aside, or `none`.

  A `#cfp` takes its `kind:` from this dictionary and checks it, and it checks every stage in `timeline:` against the ladders too.
  A call with no `kind:`, or one you did not declare, stops the build with the list of kinds you do have.

  ```
  @rookery/cfps: #cfp's `kind` must be one of ("job", "journal") — got "grant".
  ```

  == `#venue` in full

  ```typ
  #venue(
    "eth",
    title: [ETH Zürich],
    call: "https://example.org/calls",
    school: ("eth",),
    tags: ("europe",),
  )[A school.]
  ```

  #table(
    columns: (auto, auto, 1fr),
    table.header([Argument], [Default], [What it does]),

    [`name`], [required], [The venue's id, which a `#cfp` names in `venue:` by label.],
    [`title:`], [`auto`], [Titles the venue by its id. Pass content to override it.],
    [`call:`], [`none`], [The venue's standing submissions page. A URL, drawn as a link in a small table at the head of the note.],
    [`school:`], [`none`], [The host institution, as an idea name, or an array of them for a joint programme. The panel reads it for its school column.],
    [`tags:`], [`none`], [Your own tags. The package's `venue` marker is merged under them, so you cannot displace it.],
    [`display-tags:`], [`true`], [Whether the note shows its tags.],
  )

  Any other named argument goes straight to `#idea`, and the one positional argument is the body.
  The todo arguments (`done:`, `priority:`, `scheduled:` and the rest) belong to `#cfp`, which is the part of the pair that is a todo.

  A `#cfp` carries them as follows, alongside `venue:`, `kind:`, `title:`, `deadline:`, `timeline:` and `tags:`.

  #table(
    columns: (auto, auto, 1fr),
    table.header([Argument], [Default], [What it does]),

    [`venue:`], [`none`], [The label of the venue this round belongs to. The note's title is the venue's id unless you pass `title:`, and the note ends with a backlink to the venue.],
    [`kind:`], [required], [One of your `kinds:`.],
    [`deadline:`], [`none`], [The date the call closes.],
    [`scheduled:`], [`none`], [A date to start on, as any todo has.],
    [`timeline:`], [`none`], [What happened and when, as a dictionary of stage to date.],
    [`apply:`], [`none`], [This round's own portal. A venue's `call:` is the standing page and this is the one reissued each cycle.],
    [`work:`], [`none`], [The path or URL of the application you sent, shown at the head of the note and in the panel.],
    [`estimated:`], [`false`], [Marks a body carried over from a past cycle rather than read off this round.],
    [`priority:`], [`none`], [The todo's own priority, unchanged.],
    [`today:`], [required], [The reference date. See below.],
  )

  == The panel

  `panel` draws one row per call in date order, as `when`, `title`, `school` and `verdict`.

  ```typ
  #panel(state: ("open", "in-flight"), countdown: true, today: TODAY)
  ```

  #table(
    columns: (auto, auto, 1fr),
    table.header([Argument], [Default], [What it does]),

    [`state:`], [`"open"`], [One of the four states, or an array of them.],
    [`tags:`], [`none`], [A tag name or an array of them, narrowing the rows further by whatever grouping your site uses, such as a cycle.],
    [`countdown:`], [`false`], [Washes the date cell by how many days remain, over the same three-week band `#todo-table` reads.],
    [`empty:`], [`[Nothing here.]`], [What to draw when no row matches.],
    [`today:`], [required], [The reference date.],
  )

  The date in a row is the deadline while a call is unanswered, and after an answer it is whatever is still ahead on the log, such as an interview or a resubmission.
  A settled call has nothing ahead, so its date is empty.
  Rows without a date fall to the end, and on a paged target the rows are a plain list.

  A site that wraps `@rookery/todos`' `#window` with its own hiding logic has one thing to get right.
  Your wrapper must pass `closed: true` through on whichever branch decides to show the note, because `#window` hides any closed todo on its own.
  Every `#cfp` closes on a real answer or a lapsed deadline, so without it that second check overrides your decision the day the deadline passes.

  == Every `today:` is explicit

  Typst has no clock, and the package does not borrow the document's date.
  `#cfp`, `#panel` and `cfp-state` take `today:` and stop the build, naming the problem, when it is missing or is not a `datetime`.
  Define it once at the head of the file (`TODAY` above) and pass it everywhere.

  == The four states

  `cfp-state(tags, ladder:, today:)` reads a call as one of four words.

  #table(
    columns: (auto, 1fr),
    table.header([State], [When]),

    [`"watching"`], [Nothing is on the log at all.],
    [`"open"`], [A deadline or schedule is set, and nothing has been answered. This includes a deadline that has lapsed.],
    [`"in-flight"`], [A real answer is in, and it is a transit rung.],
    [`"settled"`], [A real answer is in, and it is a terminal rung.],
  )

  The reading is net of the reserved stages, which means `deadline`, `scheduled` and `closed` are stripped before it asks what has happened.
  A raw log answers a different question.
  Its latest reached entry for an overdue call is the deadline, which looks like no transit rung and so reads as in flight when nothing was ever sent.
  A call dropped early, with a terminal stage dated before its deadline, reads as still sitting at `deadline` because that is the later date, and the real answer is masked.
  Stripping first gives the first case `"open"` and the second `"settled"`.
]
