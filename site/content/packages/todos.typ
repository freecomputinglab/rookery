#set document(
  title: "Rookery - @rookery/todos",
  date: datetime(year: 2026, month: 8, day: 20),
)

#idea(<rookery-todos>, tag: "package", title: [`@rookery/todos`])[
  Writes todos and epics as ideas with a dependency graph over them, so a rookery can say for itself what is ready to work, what is blocked, and what has gone stale.

  A todo is an idea with a priority, a state and a list of the todos it waits on.
  Nothing computes what to do next, as the graph already knows.

  ```typ
  #import "@rookery/core:0.2.0": rookery
  #import "@rookery/todos:0.2.0": todo, todos-ready, todo-graph-view
  #show: rookery

  #let TODAY = datetime(year: 2026, month: 8, day: 25)

  /* Name any todo something else depends on. An auto-named #todo[..] takes a
     sequence id that shifts the moment a note is inserted earlier in the file,
     silently repointing every dependency on it. */
  #todo("fetch", title: [Fetch the source], priority: 0, done: datetime(year: 2026, month: 8, day: 1))[..]

  /* Priorities run the way birds' do, a higher number being more important with
     no ceiling, so escalating something never means renumbering everything
     below it. */
  #todo("parse", title: [Parse it], priority: 9, type: "bug", descends: ("fetch",))[..]

  /* parse waits on fetch, fetch is closed, so parse is what surfaces here.
     Every view needing a now takes today: explicitly and panics without one. */
  #todos-ready(today: TODAY)
  #todo-graph-view(today: TODAY)
  ```

  == Grouping todos into an epic

  An epic is a tag with a constructor bound to it rather than a container.
  Two todos in one epic stay unrelated until one names the other in `descends:`, as the epic groups them without ordering them.

  ```typ
  #let launch = epic("launch")
  #launch("plan", priority: 5)[Kick-off.]
  #launch("post", descends: ("plan",))[Follows the plan.]
  ```

  == A todo in full

  `#todo` takes a body and, before it, an optional name, so `#todo[..]`, `#todo("fetch")[..]` and `#todo(<fetch>)[..]` all work.
  Everything else it takes is a named argument, and every `#idea` argument it does not consume (`title`, `level`, `created`) passes straight through.

  #table(
    columns: (auto, auto, 1fr),
    table.header([Argument], [Default], [What it sets]),

    [`priority`], [`none`], [A number, higher being more important with no ceiling. `0` or absent is unprioritised. It becomes a `todo-p<n>` tag.],
    [`type`], [`none`], [One of `task`, `bug`, `feature`, `epic`, `chore`, `docs` or `question`, adopted from `br` so that a reader coming from beads meets the same words. Anything else is refused.],
    [`status`], [`none`], [`"in-progress"`, `"deferred"` or `"draft"`. A closed todo is written with `done:` and a blocked one is derived, so neither is a status.],
    [`active`], [`false`], [The shorthand for `status: "in-progress"`.],
    [`descends`], [`()`], [The names of the todos this one comes after, and waits on. It is core's ordering relation, passed through to `#idea`. See "Dependencies" below.],
    [`tags`], [`none`], [Plain rookery tags, which are the todo's labels. They are not namespaced, so they keep filtering and theming like any other tag.],
    [`metadata`], [`(:)`], [A dictionary for what a todo carries that nothing here reads: an estimate, an assignee, a close reason. It is stored as the valued `todo-metadata` tag and reaches `filter:` callbacks and the JSON export.],
    [`scheduled`, `deadline`], [`none`], [Dates, taken from `@rookery/timeline`, which `#todo` is built on.],
    [`timeline`], [`none`], [A dictionary of stage names to dates, again `@rookery/timeline`'s. See below.],
    [`done`], [`none`], [The date the todo closed.],
  )

  ```typ
  #todo(
    "ship",
    title: [Ship the release],
    priority: 4,
    type: "feature",
    tags: ("phd",),
    metadata: (assignee: "lox", estimate: 3),
    deadline: datetime(year: 2026, month: 9, day: 1),
  )[Cut and tag it.]
  ```

  === Closing a todo

  A close is a date, because it is an entry in the todo's log and an entry needs one.
  `done: true` is refused with a message saying so: nothing here can stamp the date for you, as Typst has no wall clock and `datetime.today()` answers 1980-01-01 under a reproducible build without complaint.
  There are three spellings, and they fold into one log entry before anything reads them.

  ```typ
  #todo("fetch", timeline: (closed: d))[..]   // the log, written directly
  #todo("fetch", done: d)[..]                 // the shorthand
  #let shipped = done(d)                      // a factory, for a shared date
  #shipped("fetch", priority: 2)[..]
  ```

  `done:` takes whatever a log entry takes, so a close can carry its own prose: `done: (timestamp: d, note: [Landed as the derived label.])`.
  `done(d)` is a factory in the way `epic(name)` is, returning a `#todo` that keeps the whole call surface with the date bound.
  It curries because `#todo`'s first positional is the note's name, and a date placed in front would take that slot.
  Writing `done:` together with `timeline: (closed: ..)` is refused, since the date the todo closed on would then be unknowable.

  === Marking a todo in progress

  `active: true` and `status: "in-progress"` are one field, and writing both is refused.
  Being under way is a state, where a close is a dated event, so `active:` is a flag.
  A todo that wants to record when it was picked up writes the stage beside it: `#todo("fetch", active: true, timeline: (activated: d))[..]`.
  `active: false` emits nothing, because absence means "not said" and not "not in progress".

  === Dates are one log

  Every date a todo carries lives in a single timeline: `scheduled`, `deadline`, `closed`, and `activated`, the stage this package adds for the moment a todo went from ready to being worked on.
  Rookery's own `created` stays where it was, as a field of the row rather than an entry in the log.
  There is no `updated`, since `@rookery/timeline` derives last-touched from the log's final entry.
  Passing `updated:` to `#todo` does nothing, and does it silently, because the argument lands in `#idea`'s positional sink.

  A `todo-closed` tag also appears on a closed todo, valued `none` and carrying no date.
  It is there for the sake of queries: rookery's tag predicate and `@rookery/search` both test keys, so `tags:todo&!tags:todo-closed` lists the open todos only because the key exists.
  The date itself is read from the log.

  == Dependencies

  A todo names what it comes after in `descends:`, and that is the only edge there is that blocks.
  It is core's ordering relation, which `#todo` passes straight through to `#idea`, so it takes one name or an array.
  `from:` (lineage) is also accepted on `#todo` and goes to core in the same way, but it never blocks.
  The old `deps:` argument is gone, and passing it panics with a pointer to `descends:`.
  There is no parent key and no containment tree: an epic is a tag, and two todos in the same epic are unrelated until one names the other.

  ```typ
  #todo("docs", descends: ("ship",))[Write the user guide.]
  ```

  A todo that descends from others opens with a one-row `Blocked by` record linking to each blocker, in the same two-column shape `@rookery/meetings` gives its `with:` record.
  It lists only blockers that are open and resolvable, so a closed dependency and a dangling one (a name nothing mints) leave the record absent and not empty.
  It appears on the note's own page and inside a `#window` of it, and only on HTML and EPUB.
  Restyle it with `--todo-fields-gutter`, `--todo-fields-line` and `--todo-fields-gap`; the gutter falls back to `--timeline-gutter`, so setting that one property lines it up with a meeting's record.

  Four functions read the graph, each taking a row from `todos()` and the graph from `todo-graph()`.

  #table(
    columns: (auto, 1fr),
    table.header([Function], [Returns]),

    [`blockers-of(row, graph)`], [The dependencies that exist and are not closed.],
    [`is-blocked(row, graph)`], [Whether `blockers-of` is non-empty. A dangling dependency can never close, so it never blocks.],
    [`is-ready(row, graph, today:)`], [Open, unblocked, and not deferred past `today`. A `scheduled` date in the future defers a todo; no `scheduled` entry defers nothing.],
    [`todos()`], [Every todo as a row, with `priority`, `kind`, `status`, `closed`, `closed-on`, `descends` and `metadata` already read.],
  )

  Blocked, ready and stale are never stored as tags.
  They are questions about the graph and the calendar as they stand now, and a tag would drift out of step with the `descends` and dates that define it without anything reporting the drift.

  A cycle is a build error, but it cannot be caught where you write the `#todo`, because `descends: ("b",)` is legal before `b` exists.
  The graph only exists once the registry is final, so every view runs the cycle check before it renders and panics with the full path: `dependency cycle: c -> d -> c`.
  A todo something else depends on should be named.
  An unnamed `#todo[..]` takes a sequence id, and that number shifts when a note is inserted earlier in the file while a `descends` entry naming it stays put.

  == The views

  Each view reads the whole registry and derives its answer at build time.
  Those that need a "now" take `today:`, falling back to the document's `#set document(date:)`, and panic when neither exists.

  #table(
    columns: (auto, 1fr),
    table.header([View], [What it lists]),

    [`#todos-list(..)`], [Todos by priority, then name. The general view, and the one whose arguments mirror `#ideas-outline`.],
    [`#todos-ready(today:, limit:)`], [Open, unblocked todos that are not deferred.],
    [`#todos-blocked()`], [Open todos with an unclosed dependency, each naming what blocks it.],
    [`#todos-stale(today:, older-than: 30)`], [Open todos whose log has been quiet for that many days. A todo with no dated entry is never stale, as silence is not staleness.],
    [`#todos-stats(today:)`], [Counts: total, open, closed, blocked and ready, then one per priority and per type in use.],
  )

  Every one takes a `title:`.
  `#todos-list` also takes the selectors below, and the four list views take `windows:`.

  #table(
    columns: (auto, auto, 1fr),
    table.header([Argument], [Default], [What it sets]),

    [`tags:`], [`none`], [A tag name or an array of them to select by.],
    [`match:`], [`"any"`], [`"any"` keeps a todo carrying one of the `tags:`, `"all"` requires every one.],
    [`filter:`], [`none`], [A function over the tag dictionary, so it can select on a value: `t => t.at("todo-metadata", default: (:)).at("assignee", default: none) == "lox"`.],
    [`limit:`], [`none`], [Keeps the first n after sorting.],
    [`closed:`], [`true`], [`false` drops closed todos.],
    [`windows:`], [`false`], [Renders each row as a folded `#window` of the todo's own body, in place, in place of a link to its page.],
  )

  ```typ
  #todos-list(tags: ("phd", "urgent"), match: "all", closed: false)
  #todos-ready(today: TODAY, limit: 5, windows: true)
  #todos-stale(today: TODAY, older-than: 60)
  ```

  `windows:` defaults to `false`, so a project that never sets it gets the same markup as before.
  On a paged or EPUB target there is no fold to click, so the views fall back to the plain link list.
  The flag lives here because `ready` and `blocked` are derived and never tags, so no `#window(tagged: ..)` can express them; only code that has computed the rows can hand `#window` their names.
  A `windows: true` view also gives every todo it lists a backlink from the page holding the view, which is worth remembering before putting one on a busy index.

  On a paged target every view renders as plain Typst content (a list, or a comma-joined line for the stats), so a PDF and a page never report different counts.

  === The graph

  `#todo-graph-view(today:, closed: true)` draws the dependency graph as an SVG, client-side, from a JSON payload.
  The drawing reads top-down, unblocked work on the top row, so an arrow means "unblocks" and not "depends on".
  That reverses the direction `descends:` points in, and only in the picture.
  With JavaScript off, the linked list beside the payload stays in place.

  `closed: false` draws open todos only, which paired with that top row is exactly the ready work.
  Edges into closed todos go with their boxes, since a satisfied dependency would point at nothing.
  Status is still computed against the whole graph, because a slice would report a todo unblocked for being invisible when it is unblocked for being done.
  `graph-slice(graph, closed:)` is exported for a view of your own.

  == Filtering in the page

  `#todos-search` is a text input that fuzzy-filters the page's todos as you type, with matches listed below as links to each todo's page.

  #table(
    columns: (auto, auto, 1fr),
    table.header([Argument], [Default], [What it sets]),

    [`title:`], [`none`], [A heading above the widget.],
    [`placeholder:`], [`"Filter todos"`], [The input's placeholder text.],
    [`today:`], [`none`], [The reference date `ready` is measured against.],
    [`closed:`], [`false`], [Whether closed todos are searched. It is the reverse of `#todos-list`'s default, as a filter box is for finding live work.],
    [`sync:`], [`none`], [A namespace that mirrors the box and pills into the URL. Lowercase letters, digits and hyphens only.],
  )

  Below the input sit toggleable pills: `ready`, `blocked`, and one for each type that a listed todo has.
  Values within a facet OR and facets AND, so `blocked` with `docs` leaves todos that are both.
  The search covers the title, the name and the body.

  With `@rookery/search` on the page the input also takes its `tags:` expression (`tags:todo-p9 window`), the expression choosing the rows and the remaining text ranking them.
  Nothing here imports that package; the script feature-detects it when the page loads.
  Without it the input stays a plain fuzzy filter, and `tags:todo` is scored as literal text.

  `sync: "t"` puts the typed query in `?t.q=`, each pressed status pill in a repeated `?t.status=`, and each type pill in `?t.type=`, so a reload or a shared link opens on the same view.
  It also relies on `@rookery/search`, and does nothing without it.
  With JavaScript off the input and pills are hidden and every todo is an ordinary link.

  == The todo table

  `#todo-table` is `@rookery/search`'s `#panel` taught the todo graph, so its pills know what `ready` and `blocked` mean.

  ```typ
  #todo-table(today: TODAY)
  ```

  #table(
    columns: (auto, auto, 1fr),
    table.header([Argument], [Default], [What it sets]),

    [`rows:`], [`none`], [The todos to list, in `todos()` shape. `none` takes every open todo.],
    [`corpus:`], [`none`], [The set the dependency graph is built from. `none` means the same as `rows:`.],
    [`today:`], [`none`], [The reference date for readiness, the countdown and the bands.],
    [`facets:`], [`("epic", "tag", "state", "priority")`], [Which pill groups exist.],
    [`pill-rows:`], [`epic`, then `tag`, then `state` and `priority`], [The lines the groups sit on: `(label:, facets:)` entries, one per line. A line whose groups are all absent from `facets:` is dropped.],
    [`tag-filter:`], [`none`], [A predicate over a tag key, narrowing which tags earn a pill.],
    [`filter:`], [`none`], [Decides which todos are rows at all. `none` lists the open ones.],
    [`hoist:`], [`none`], [A predicate over a row that puts it in band 0.],
    [`order:`], [`"urgency"`], [`"urgency"`, `"soonest"`, `"newest"` or `"deps"`.],
    [`bands:`], [`auto`], [An array of band numbers to keep.],
    [`show-countdown:`], [`true`], [Bands the date cell by how close the date is. Needs `today:`.],
    [`overdue:`], [`true`], [`false` drops rows whose deadline is behind you.],
    [`undated-priority:`], [`true`], [Shows an undated row's priority where its date would go, and sorts such rows by it.],
    [`badge-pills:`], [`false`], [Turns every badge into a pressable pill and adds the tag group to the strip.],
    [`placeholder:`], [`"Filter"`], [The input's placeholder.],
    [`empty:`], [`[Nothing here.]`], [Content shown when no row survives.],
    [`visible:`], [`8`], [Rows visible before the list scrolls; `none` removes the scroll box.],
    [`noun:`], [`"todos"`], [The word in the panel's count.],
    [`haystack:`], [`none`], [Extra searchable text per row, forwarded to `#panel`.],
    [`sync:`], [`none`], [Mirrors the box and every pill group into the URL.],
    [`render:`], [`none`], [Replaces the row, for a caller with a genuinely different one.],
    [`when:`], [`none`], [Replaces the date adapter. The default is the deadline, else the scheduled date.],
  )

  Pass `corpus:` whenever you narrow `rows:`.
  A listed todo's blocker is very often closed, and a graph missing that blocker reads the row as unblocked because it is invisible and not because it is done, which quietly promotes a blocked todo to ready.

  ```typ
  #todo-table(rows: rheo-todos, corpus: todos(), today: TODAY)
  ```

  === Pills

  The `epic` and `tag` groups say what a todo is about; `state` and `priority` say how far along it is.
  Within a group the values OR.
  Between `state` and `priority` they AND, so `blocked` with `p9` leaves blocked priority-nine todos.
  Between `epic` and `tag` they OR, because those two are one question in two projections: pressing `rheo` (an epic) and `birds` (a tag) shows both.

  The `tag` group is every plain tag on a listed todo, so a tag written today has a pill on the next build.
  It leaves out valued keys, the `todo` and `todo-*` namespace (which `state` and `priority` already decode), and `epic-*` along with the bare tag whose `epic-<tag>` is also present.
  `tag-filter:` narrows the group further and cannot widen it; it is a predicate and not a list because what a site wants to drop is a family.

  ```typ
  #todo-table(
    today: TODAY,
    tag-filter: k => not k.starts-with("venue-") and not k.starts-with("sort-"),
  )
  ```

  Tags are not chipped on the row by default.
  The row grid ends in an `auto` badge strip, and a chip per tag makes it as wide as the widest row's tag list, squeezing every title to pay for it.
  Each row still wears every tag as an `.idea-tag-<tag>` class.
  `badge-pills: true` is worth it where the list is a handful of rows read whole.

  The input also takes a `tags:` expression, such as `tags:todo&!tags:todo-closed`, evaluated against every tag a todo carries and not only the pills.
  That reaches `tags:todo-p9` and `tags:epic-jobs`, which no pill here offers.

  === The date column and the bands

  A dated row shows its date, washed by how long is left, and solid red once the deadline is behind you.
  `@rookery/timeline`'s `countdown()` calls overdue and due-today alike `urgent`, which suits a chip saying how long you have and not a worklist, where late and due today are different instructions.
  An undated row shows its priority (`P9`) where the date would go, coloured by rung: its index among the three highest priorities this panel lists.
  The top priority takes the ramp's red, the second orange, the third yellow, and every one below shares the coolest.

  `order: "urgency"` interleaves the two ladders.
  A row sits in the lowest-numbered band it qualifies for by either.

  #table(
    columns: (auto, auto, auto),
    table.header([Band], [Countdown level], [Priority rung]),

    [0], [`urgent`: overdue, today or tomorrow], [The hottest priority in use],
    [1], [`soon`: two to seven days], [The second hottest],
    [2], [`later`: eight to fourteen days], [The third hottest],
    [3], [No level: further out, or undated], [The fourth and below, or unprioritised],
  )

  An in-progress row is band 0 outright, being the one fact neither ladder can express.
  `hoist:` adds a reason of your own, such as `hoist: r => "today" in r.tags-dict`, and it can only promote.
  Within a band, rows read in-progress first, then dated rows earliest first, then undated rows by priority.
  Without `today:` the date band is always the coolest and the order falls back to the priority bands, which is coarser and not an error.

  `order: "soonest"` and `"newest"` keep the older unbanded order, earliest or latest date first, with in-progress rows hoisted and undated ones last.
  `order: "deps"` reads the list as a tree, stacking a todo under each open dependency that is itself listed, with a whole subtree following its row.
  A cycle among the listed rows panics.
  The filter box does not know about the stacking, so hiding a parent leaves its children indented under nothing.

  `bands: (0,)` keeps band 0 only.
  A row's band is decided against the whole panel first, so trimming never redraws the priority scale.
  That is a day view, once the other arguments change its shape.

  ```typ
  #todo-table(
    today: TODAY,
    bands: (0,),
    badge-pills: true,
    visible: none,
    placeholder: "Filter today",
    empty: [Nothing for today.],
  )
  ```

  `sync: "t"` mirrors the box into `?t.q=` and each group into its own repeated parameter, `?t.epic=`, `?t.tag=`, `?t.state=` and `?t.priority=`.
  The key must be unique on the page.
  `@rookery/search`'s readme is the reference for the shape of the parameters.

  == A deck of todos

  `#todo-slipshow()` lays the whole todo corpus out as an `@rookery/slipshow` deck, read depth-first and stacking down the screen.

  ```typ
  #import "@rookery/slipshow:0.2.0": slipshow
  #import "@rookery/todos:0.2.0": todo-slipshow

  #todo-slipshow()
  ```

  You must import `@rookery/slipshow` in your own file as well.
  Rheo detects package assets by scanning a project's own imports and never a package's internal ones, so without it the deck compiles and every slide shows, but with none of the styling or camera.

  Naming no selection (`slips:`, `tags:` or `where:`) defaults it to `tags: "todo"`.
  It takes only named arguments, forwards the rest to `#slipshow`, and adds three of its own.

  #table(
    columns: (auto, auto, 1fr),
    table.header([Argument], [Default], [What it sets]),

    [`today:`], [`none`], [The reference date for `ready`.],
    [`done:`], [`"inline"`], [Where closed todos sort. `"first"` and `"last"` pull them out of their graph position to one end, which fragments any row they belonged to.],
    [`direction:`], [`"down"`], [What todos with no parent do. `"down"` stacks them one under the next; `"across"` makes them one row. Todos released by the same parent always share a row either way.],
  )

  The deck is fed four key functions, none of them a tag on any todo.

  #table(
    columns: (auto, 1fr),
    table.header([Key], [What it is]),

    [`row:`], [The sibling group. Todos one parent releases share a row; a group of one gets none, so a chain stacks all the way down.],
    [`order:`], [The depth-first position, zero-padded so it sorts as a string. It keeps a group's members adjacent and a connector curve short, and it is a matched pair with `row:`: without it every group fragments into rows of one.],
    [`class:`], [The status rail: `todo-slip-ready`, `todo-slip-blocked` or `todo-slip-closed`.],
    [`edges:`], [`blockers-of`, so a blocked slide is fed by a curve from each open blocker.],
  )

  `edges:` is `blockers-of` and not `descends`, which means a satisfied dependency and a dangling one draw nothing.
  Every curve therefore starts at an open todo, green to red where the blocker is ready and red to red where it is blocked itself.
  Your own `row:`, `order:`, `class:` or `edges:` wins outright.
  A slide that is not a todo gets none of the four and sorts last, so a classed non-todo slide in a todo deck needs its own `class:`, or it loses its `slip-class`.

  `todo-slip-keys(graph, today:, done:, direction:)` returns the same four keys as a dictionary, for assembling a `slips:` array yourself.
  Call a member with parentheses around it, `(keys.order)(r)`, since Typst refuses to call a dictionary key directly.
  `order:` and `slips:` conflict, so when you name your slips you sort them on the page first.

  == Validating, and the JSON export

  `#todos-validate()` runs the cycle check for a project that renders no view.
  Drop it at the bundle root and it renders nothing.
  It also reports two smells, a dependency on an auto-numbered note and a dependency naming nothing.
  Typst gives package code no `warn()` and only `panic`, so by default the report is written hidden into the compiled output and the build still passes.
  `strict: true` makes it an error.

  Every build, including each `rheo watch` rebuild, also writes the decoded corpus to `rookery/todos/index.json`, so a dashboard, a CI check or another static site can read the todos without evaluating any Typst.

  #table(
    columns: (auto, 1fr),
    table.header([Key], [Value]),

    [`id`], [Rookery's full id, such as `idea:65`.],
    [`name`], [The short name `descends:` refers to.],
    [`title`], [Flattened plain text.],
    [`closed`], [A boolean, always present.],
    [`priority`], [An integer, omitted when unprioritised.],
    [`type`], [Omitted when none.],
    [`status`], [`"open"`, `"in-progress"`, `"deferred"`, `"draft"` or `"closed"`.],
    [`closed-on`], [ISO `YYYY-MM-DD`, omitted when open.],
    [`descends`], [An array of names, omitted when empty.],
    [`tags`], [An array of tag names, omitted when untagged.],
    [`metadata`], [Scalar entries only, omitted when empty. A value that is not a plain scalar is dropped and not forced into JSON.],
    [`created`], [ISO `YYYY-MM-DD`, omitted when undated.],
    [`href`], [The site-root output path, omitted when the note mints no page.],
  )

  A todo's body is never included.

  == The skin, and the tag readers

  Import `idea`, `window` and the rest from this package and you get versions that know about todos.
  It sits over `@rookery/timeline`'s skin, so `idea` here is already dated and a note written through it takes the log arguments as well as the todo ones.

  ```typ
  #import "@rookery/todos:0.2.0": idea, rookery, todo, window
  ```

  `window` is the one name this layer overrides: a closed todo is not transcluded.
  `#window("some-todo")` renders nothing once it is closed, and `#window("some-todo", closed: true)` opts it back in.
  Only the named case is filtered.
  A `tags:` or `match:` selection is made inside rookery, whose predicate has no negation, so a tag-selected window still shows closed todos; fixing that belongs in rookery.
  A closed todo is also greyed on its own card, as the `todo-closed` class is on it already, and hovering restores it.
  `--todo-closed-opacity` sets how far.

  The readers take a note's tag dictionary, `tag-data().at(id)`, or a row's `tags-dict`.

  #table(
    columns: (auto, 1fr),
    table.header([Function], [Returns]),

    [`is-todo(t)`], [Whether the note carries the `todo` tag.],
    [`is-closed(t)`], [Whether the log has a `closed` entry.],
    [`closed-on(t)`], [The close date from the log, or `none`.],
    [`priority-of(t)`], [The priority as an integer; `0` when unprioritised.],
    [`type-of(t)`], [The todo's type, or `none`.],
    [`status-of(t)`], [`"closed"`, `"in-progress"`, `"deferred"`, `"draft"` or `"open"`.],
    [`metadata-of(t)`], [The metadata dictionary; `(:)` when there is none.],
    [`epic-of(t)`], [The name of the epic the todo belongs to, or `none`.],
  )

  == Styling

  Everything ships in `@layer todos`.
  Rheo collects stylesheets in package resolution order, so this package cannot count on landing after rookery's, and a layer settles the matter regardless of source order.
  An unlayered stylesheet of your own beats every layer.
  Colours are custom properties with fallbacks, so restyle by setting the property and not by out-specifying a selector.

  #table(
    columns: (auto, 1fr),
    table.header([Property], [What it sets]),

    [`--todo-ready-color`, `--todo-blocked-color`, `--todo-stale-color`, `--todo-muted-color`], [The status colours.],
    [`--todo-graph-line`, `--todo-graph-edge-color`], [The graph's boxes and edges.],
    [`--todo-closed-opacity`], [How far a closed todo's card recedes.],
    [`--todo-slip-rule-width`, `--todo-slip-rule-gap`], [The deck's status rail, `4px` and `0.5rem` by default.],
    [`--todo-fields-gutter`, `--todo-fields-line`, `--todo-fields-gap`], [The `Blocked by` record.],
  )

  Rows and graph nodes wear the note's own `.idea-tag-<key>` classes, so `.idea-tag-todo-p9` styles a priority-nine todo on its card, in a list row and in the graph alike.

  === The heat ramp

  `#todo-table` bands the date cell of every row dated within a fortnight, using the three bands `@rookery/timeline` defines.
  The colour is the quick reading; the words (`today`, `in 5 days`, `9 days ago`) ride as a tooltip on hover and focus and as the cell's `aria-label`.
  It is on by default here, where `#timeline-upcoming`'s `show-countdown:` is off, because a panel of outstanding work is read for what is due next.

  Priority is the fallback where the countdown is silent.
  A todo three weeks out earns no countdown band, and without this a high-priority one would read like a low-priority one beside it.
  Where both apply the countdown wins.
  The band follows the todo's rung, a touch lighter than the countdown band of the same hue, and a row with no date is never banded.

  #table(
    columns: (auto, 1fr),
    table.header([Property], [What it sets]),

    [`--rookery-heat-urgent`, `--rookery-heat-soon`, `--rookery-heat-later`], [The family's three steps, `#b3261e`, `#b3611e` and `#b38f1e` by default.],
    [`--todo-band-urgent`, `--todo-band-soon`, `--todo-band-later`], [The countdown wash on the date cell, replacing the mix of the ramp.],
    [`--todo-band-rung-0`, `--todo-band-rung-1`, `--todo-band-rung-2`], [The priority wash, likewise.],
    [`--todo-pri-fg-rung-0`, `--todo-pri-fg-rung-1`, `--todo-pri-fg-rung-2`], [The ink on an undated row's priority label.],
    [`--todo-band-fg`], [The ink on a banded `soft` date.],
    [`--todo-tooltip-bg`, `--todo-tooltip-fg`, `--todo-tooltip-border`, `--todo-tooltip-outline`], [The tooltip, falling back to rookery's `--idea-*`.],
  )

  Setting the three `--rookery-heat-*` properties once on `:root` recolours every heat surface in the family, this package's date bands and `#timeline-upcoming`'s chips alike.
  The rung properties are for a site that wants urgency in time and urgency in priority to read differently, and each replaces its colour whole.

  ```css
  :root {
    --rookery-heat-urgent: #9c3324;
    --rookery-heat-soon: #b05c12;
    --rookery-heat-later: #b08a10;
    /* only if the two should come apart: */
    --todo-band-rung-0: color-mix(in oklab, #6a3ab2 34%, transparent);
    --todo-pri-fg-rung-0: #6a3ab2;
  }
  ```

  == Coming from the alpha

  The 0.2.0 release restarted the version numbers, and the alpha lineage up to 0.6.0 is retired.
  What a project coming off it has to change is the shape of a todo's dates, which used to be spread over rookery core's `minted` and `updated`, `@rookery/timeline`'s two date keys, and a valued `todo-closed` tag.
  They are one log now.

  Change every `closed: true` to `done:` with the date it closed, and every `closed: <datetime>` to `done: <datetime>`.
  The `closed:` argument is gone, and `closed: true`, which meant closed on an unknown date, is refused.
  If you read `closed-on` it now comes from the log; if you filtered on `tags:todo-closed` that still works.
  `tags: timeline-tags(deadline: d)` keeps working as well.
  `#todos-stale` measures the log's last entry and not the age of the document, which is what core's `updated` fell back to.
]
