#set document(
  title: "Rookery - @rookery/timeline",
  date: datetime(year: 2026, month: 8, day: 20),
)

#idea(<rookery-timeline>, tag: "package", title: [`@rookery/timeline`])[
  Keeps a dated lifecycle log on the tags of an idea, from when it was created to whatever stages a ladder of its own names, and draws the rail that orders them.

  A lifecycle is a dictionary of stage names to dates, folded into the note's own tags, so it travels with the note and any view that can read tags can read it.

  ```typ
  #import "@rookery/core:0.2.0": idea, rookery
  #import "@rookery/timeline:0.2.0": timeline-tags, timeline-view
  #show: rookery

  #let NOW = datetime(year: 2027, month: 1, day: 5)

  /* Three stage names are reserved: scheduled, deadline and closed. Every other
     rung is vocabulary you invent for the thing you are tracking. A stage may
     also be a dictionary rather than a bare date, needing a timestamp: and
     taking an optional note:. */
  #let wolf = timeline-tags(
    deadline: datetime(year: 2026, month: 11, day: 1),
    timeline: (
      submitted:         datetime(year: 2026, month: 10, day: 28),
      longlisted:        datetime(year: 2026, month: 12, day: 15),
      "first-interview": datetime(year: 2027, month: 1, day: 20),
    ),
  )

  #idea("wolf", tags: wolf)[A round in flight.]
  #timeline-view((created: datetime(year: 2026, month: 10, day: 1)), wolf, today: NOW)
  ```

  == Taking the dates as arguments

  The package also ships a skin, so the stages can be arguments instead of a fragment you merge yourself.

  ```typ
  #import "@rookery/timeline:0.2.0": idea, rookery, window

  /* Writing the same stage twice, once as an argument and again inside
     timeline:, is an error rather than a last-one-wins. Number a stage that
     genuinely happens more than once (review-1, review-2) and match it with a
     review-* family rung. */
  #idea("ship", deadline: d, timeline: (submitted: d2))[Cut the release.]
  ```

  == The log

  A note carries one key, `timeline-log`, holding an array of entries sorted by date at write time.
  Ties keep the order you wrote them in, so the order on the page can never contradict the order of events.
  Because the key is valued it draws no pill, but `#window(tagged: "timeline-log")` still finds every note that has a log.

  Three stage names are reserved, and each is exported so that you never spell it as a string: `scheduled` (`SCHEDULED-STAGE`, written by `timeline-tags(scheduled:)`), `deadline` (`DEADLINE-STAGE`, written by `timeline-tags(deadline:)`) and `closed` (`CLOSED-STAGE`, which you write in `timeline:`).
  Everything else in a log is vocabulary of your own.
  A stage name is alphanumerics and interior hyphens only, because it ends up as a CSS class fragment and an HTML attribute value.

  An entry is either a bare date or a dictionary, and the dictionary is for the sentence that belongs to one event rather than to the note as a whole.
  `timestamp:` is required and `note:` is rendered by the rail; any other key is yours, stored verbatim and ignored here.

  ```typ
  timeline: (
    activated: datetime(year: 2026, month: 9, day: 1),
    closed: (
      timestamp: datetime(year: 2026, month: 9, day: 20),
      note: [Landed as the derived label.],
      estimated: true,
    ),
  )
  ```

  Entries may be dated in the future, which is the ordinary shape of a plan: a deadline has not arrived, and an interview is booked before it is held.
  "What stage is this at" therefore means the last thing that has happened, and the readers that answer it take a `today:`.
  A `note` is content, so it can be rendered but never projected onto a `tag-index` row.

  == Ladders

  Whether `accepted` ends a process depends on the process: it closes a conference submission and sits in the middle of a journal's.
  No package can know that, so the vocabulary is a parameter.
  A ladder has `transit` rungs ordered by progress and `terminal` stages whose membership settles a note.

  ```typ
  #let JOB = stage-ladder(
    transit:  ("submitted", "longlisted", "first-interview", "finalist"),
    terminal: ("offered", "rejected", "declined", "dropped", "missed"),
  )

  #is-settled(wolf, ladder: JOB, today: NOW)   // the current stage is terminal
  #rung(wolf, ladder: JOB, today: NOW)         // 0-based index in transit; transit.len() once terminal
  #next-stage(wolf, ladder: JOB, today: NOW)   // the next transit rung, or none
  ```

  `stage-ladder(transit:, terminal:)` validates once and hands back a plain dictionary, so an inline `(transit: .., terminal: ..)` works anywhere a `ladder:` is taken.
  `assert-ladder(ladder)` is the check itself, exported for a package that validates a ladder nested inside a larger config.
  A stage that appears in both arrays is refused by name, since that is the mistake that would make `is-settled` and `rung` disagree about the same note.
  A stage the ladder has never heard of is not an error: `rung` is `none` and `is-settled` is `false`, so a note written against tomorrow's vocabulary degrades without breaking an unrelated page.
  `next-stage` is an expectation and not a promise, and the ladder has no default because a default would be a vocabulary.

  === Family rungs

  A Typst dictionary rejects a repeated key, so a stage that can happen more than once needs distinct names.
  A rung ending in `-*` matches the whole family.

  ```typ
  #let JOURNAL = stage-ladder(
    transit:  ("submitted", "review-*", "accepted", "revision-*"),
    terminal: ("published", "rejected", "withdrawn"),
  )

  #idea("paper", tags: timeline-tags(timeline: (
    submitted:    datetime(year: 2026, month: 3, day: 2),
    "review-1":   datetime(year: 2026, month: 5, day: 11),
    "review-2":   datetime(year: 2026, month: 7, day: 6),
    accepted:     datetime(year: 2026, month: 8, day: 1),
  )))[A journal article.]
  ```

  `review-*` matches `review-1` and `review-12`, but neither `reviewer` nor a bare `review`.
  A pattern is a prefix and nothing else, since every other form is another way for two rungs to overlap, and overlapping rungs are refused.
  `stage-matches(pattern, stage)` is that rule, exported for code that matches a stage against a ladder outside the three functions above.
  Once any review has happened the family drops out of what the rail draws as still ahead: more are possible, but no longer expected.

  == Readers and predicates

  Every reader takes a note's tag dictionary, which is what `tag-data().at("idea:ship")` returns, so none of them needs a registry read of its own.
  The first group needs no reference date.

  #table(
    columns: (auto, 1fr),
    table.header([Function], [Returns]),

    [`timeline-of(t)`], [The log as an array of `(stage:, timestamp:, ..)`; `()` when there is none.],
    [`stage-date(t, name)`], [That stage's date, the latest where it repeats, else `none`.],
    [`deadline-of(t)`, `scheduled-of(t)`], [The `deadline` and `scheduled` dates.],
    [`entered-of(t)`], [The first entry's date: in flight since.],
    [`has-stage(t, name)`], [Whether the log carries that stage.],
    [`created-of(row)`], [Core's own `created`, read from an `ideas()` row. It is not in the log, so there is no second copy to drift.],
    [`updated-of(row)`], [The log's last entry, else `created`. Needs a row from `ideas(values: true)`.],
    [`history-of(row)`], [`created` followed by the log, for display.],
  )

  The second group asks about the present, so each takes a `today:` and panics without one.
  Typst has no wall clock, and under a reproducible build `datetime.today()` answers 1980-01-01 without complaint, so the package refuses to guess and every date is one you wrote.

  #table(
    columns: (auto, 1fr),
    table.header([Function], [Returns]),

    [`is-overdue(t, today:)`], [A deadline strictly before `today`. A deadline falling on the day is due, not overdue.],
    [`is-upcoming(t, today:, within: 7)`], [A deadline within the window, inclusive at both ends. Overdue rows are excluded, so a row is one or the other.],
    [`is-scheduled-now(t, today:)`], [A `scheduled` entry on or before `today`. `false` where there is none.],
    [`stage-of(t, today:)`], [The last stage on or before `today`; `none` for an empty log or one wholly in the future.],
    [`stage-on(t, today:)`], [That stage's date.],
    [`next-of(t, today:)`], [The first entry after `today`: the next appointment.],
    [`days-at-stage(t, today:)`], [Whole days at the current stage.],
    [`days-in-flight(t, today:)`], [Whole days since the first entry. Negative when the log opens in the future.],
  )

  Two more take dates rather than a tag dictionary.
  `days-until(d, today)` is whole days from `today` to `d`, negative once `d` is behind you, with both arguments positional.
  `countdown(days)` turns that integer into `(text:, level:, tag:)`, or `none` when the date is more than a fortnight off.
  The words are `today`, `tomorrow`, `yesterday`, `in 5 days` and `9 days ago`; the levels are `urgent` (today, tomorrow, anything overdue), `soon` (two to seven days) and `later` (eight to fourteen).
  Overdue has no floor, because a row that went quiet after a fortnight would do so exactly as it got worse.

  A reader can be projected onto an `#ideas()` row through `tag-index`, whose `from:` takes a function of the tag dictionary, which is the readers' own signature.

  ```typ
  #import "@rookery/core:0.2.0": tag-index

  #let INDEX = tag-index((
    stage:    (from: t => stage-of(t, today: NOW)),
    rung:     (from: t => rung(t, ladder: JOB, today: NOW)),
    entered:  (from: entered-of, stamp: true),
  ))
  ```

  `stamp: true` keeps a projected date a scalar by stamping it to a zero-padded `[year][month][day]` string, which sorts in date order and so is a free sort key.

  == The rail in full

  `#timeline-view(row, tags, today:, ladder:)` draws one note's log down a vertical rail.
  `today:` is required.
  `ladder:` defaults to `none`.

  ```typ
  #context timeline-view(row, tag-data().at(row.id), today: NOW)
  #context timeline-view(row, tag-data().at(row.id), today: NOW, ladder: JOURNAL)
  ```

  Without a ladder you get a record: the log's own events and nothing else.
  With one you get a progress indicator, because the rungs not yet reached follow the events, undated and greyed.
  They are expectations, and carry the class `timeline-expected`.

  The rail has a few habits worth knowing.
  A dot is filled for what has happened and hollow for what is booked, with a divider marking today wherever there is something on both sides of it.
  The line ends at the last filled dot, so that it does not imply a record continuing past where it stops.
  The current stage is bold and the rest are greyed.
  Dates are short (`27.8.26`) because a column of them is meant to be scanned.
  Where two events share a day, both show `HH:MM`.
  Whether an event has happened is decided at the coarser of the two precisions, so a bare `today:` means the whole day and an event timed 16:00 on it has happened.
  A rung that has not been reached never carries a `note`.
  `created` leads the rail, so the record opens when the note was written.
  On a paged or EPUB target there is no rail to draw and the same events render as an ordinary list.

  The rail takes no durations, because the reader can subtract and an interval resting on a stand-in date looks more precise than it is.

  == The upcoming queue

  `#timeline-upcoming` draws one row per note across the whole corpus, ordered by what is coming next.
  Where `#timeline-view` reads one log, this reads rookery's registry through `ideas()`, which is the one place the package widens what it touches.

  ```typ
  #import "@rookery/timeline:0.2.0": (
    timeline-upcoming, DEADLINE-STAGE, SCHEDULED-STAGE,
  )

  #timeline-upcoming(
    tags: "submission",
    stage: (DEADLINE-STAGE, SCHEDULED-STAGE),
    today: NOW,
    within: 90,
    show-countdown: true,
  )
  ```

  Selection is rookery's own: `tags:` and `match:` pass straight through to `ideas()`, and `filter:` is a predicate over the tag dictionary, ANDed with them.
  `today:` is required, `from:` drops rows dated before a `datetime`, and `within:` drops rows more than that many days after `today`.
  Neither drops a row with no date, because a note being watched with nothing announced is exactly what a queue should still show.
  `limit:` truncates after sorting, and `title:` labels the list.
  `empty:` is what shows when nothing survives, and defaults to `Nothing upcoming.`

  `stage:` names the entry that dates the row, or an array of names in priority order.
  The first that the log carries wins and renders firm.
  Failing that, the next entry after `today` is used and renders soft, which says only that the date came from a different entry than the one you asked for.
  Failing that, the row shows a dash and sorts after every dated row.
  Rows sort oldest first, so an overdue row sits at the top, where it belongs.

  `name-from:` takes a tag key rather than a callback.
  A tracker's dated note is usually one attempt at something durable (a conference, a journal, a programme), and carries a tag pointing back at it, so the row is named and linked by whatever that tag points at.
  A pointer to a note that does not exist falls back to the dated note's own name, since one typo should not take a site down.

  ```typ
  #timeline-upcoming(tags: "submission", today: NOW, name-from: "submission-of")
  ```

  `show-countdown:` is off by default.
  When on, a row dated within a fortnight gains a chip at its right-hand end, wearing the `countdown` words and levels above.
  The package knows nothing of finished work, because that is a ladder's business, so a caller who wants settled rows gone says so in `filter:`.

  ```typ
  #timeline-upcoming(
    tags: "submission",
    today: NOW,
    filter: t => not is-settled(t, ladder: JOB, today: NOW),
  )
  ```

  `#timeline-upcoming-rows` is the same queue as data, for a project that wants it inside someone else's widget.
  It takes every argument above except `title:`, `empty:` and `show-countdown:`, and returns rookery's own row fields plus `shown`, `link-to`, `when`, `firm`, `key`, `at` and `in-days`.
  `in-days` is whole days to the row's date, negative once it has passed, and `none` for an undated row.
  A project that hands those rows to `filter-panel` must import `@rookery/search` in its own files, because rheo scans only a project's own imports and the panel's stylesheet and script would otherwise never arrive.

  ```typ
  #import "@rookery/search:0.2.0": filter-panel

  #filter-panel(
    rows: timeline-upcoming-rows(tags: "submission", within: 90, today: NOW),
    pills: ("sort-job", "sort-conference"),
    when: r => r.when,
  )
  ```

  The rows are three fixed columns (when, name, current stage), with no render hook.
  A fourth column is a question about the caller's data model, and fixed columns are what let one call over two unrelated corpora read as one table.

  == Styling

  The rail's classes are a published contract.
  `.timeline` is the list and `.timeline-event` each row, which carries exactly one of `.timeline-past`, `.timeline-future` or `.timeline-expected`.
  Inside a row sit `.timeline-stage`, `.timeline-when` and `.timeline-note`; `.timeline-current` joins `.timeline-past` on the current stage, and `.timeline-today` marks the divider.

  The rail is themed through these properties, without overriding a rule:

  #table(
    columns: (auto, 1fr),
    table.header([Property], [What it sets]),

    [`--timeline-line`], [The rule the dots sit on.],
    [`--timeline-fg`], [The current stage.],
    [`--timeline-muted`], [Every other row.],
    [`--timeline-dot`], [The dot.],
    [`--timeline-gap`], [The space between columns.],
    [`--timeline-note`], [An event's note.],
    [`--timeline-gutter`], [The width of the date column, which the line's position is measured from.],
  )

  The queue's row is core's `#idea-row`, so its cells and chips (`.idea-row`, `.idea-row-when`, `.idea-row-title`, `.idea-tag`) are styled once, there.
  Its own hooks are `.upcoming` on the wrapper, with `.upcoming-title`, `.upcoming-list`, `.upcoming-row` and `.upcoming-empty` inside.
  `--upcoming-gutter` widens the date column, and `--upcoming-due-urgent`, `--upcoming-due-soon` and `--upcoming-due-later` colour the countdown chip.
  Those three fall back to `--rookery-heat-urgent`, `--rookery-heat-soon` and `--rookery-heat-later`, so setting the ramp once on `:root` colours every heat surface in the family, `@rookery/todos`' due bands included.

  ```css
  :root {
    --rookery-heat-urgent: #9c3324;
    --rookery-heat-soon: #b05c12;
    --rookery-heat-later: #b08a10;
  }
  ```

  Theming `due-urgent`, `due-soon` or `due-later` through core's `tags-color` wins over both, since the chip is an ordinary `.idea-tag` and those rules live in a later layer.
  The whole stylesheet is in `@layer timeline`, so an unlayered rule of your own beats it whatever the specificity.

  == Coming from core-dates

  This package was `@rookery/core-dates` up to 0.5.0, and the rename is not cosmetic: `dates` named one field of what the package now owns, which is a note's lifecycle.
  The signatures did not change where the name did not.

  #table(
    columns: (auto, 1fr),
    table.header([Was], [Is]),

    [the `date-log` tag key], [`timeline-log`],
    [`dates(scheduled:, deadline:, timeline:)`], [`timeline-tags(..)`],
    [`log-view(..)`], [`timeline-view(..)`],
    [`upcoming(..)`, `upcoming-rows(..)`], [`timeline-upcoming(..)`, `timeline-upcoming-rows(..)`],
    [`updated-of(entry, tags)`], [`updated-of(row)`],
    [`timeline(entry, tags)`], [`history-of(row)`],
    [an entry's `on` field], [`timestamp`],
    [`.date-log`, `--date-log-*`], [`.timeline`, `--timeline-*`],
  )
]
