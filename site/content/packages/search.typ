#set document(
  title: "Rookery - @rookery/search",
  date: datetime(year: 2026, month: 8, day: 20),
)

#idea(<rookery-search>, tag: "package", title: [`@rookery/search`])[
  Provides a full-text search interface for rookery ideas, as seen in #link("https://rookery.ohrg.org")[rookery's docsite], or #link("https://ohrg.org")[one] of #link("https://weeknotes.ohrg.org")[these] #link("https://maths.ohrg.org")[sites].

  Ideas are ranked by name, by title, and by full text.
  This index can power a search modal or an inline filter panel.

  ```typ
  #import "@rookery/core:0.2.0": rookery
  #import "@rookery/search:0.2.0": search-bar, filter-panel
  #show: rookery

  /* Modal-based search bar with a limited number of ideas in the base view. */
  #search-bar(placeholder: "Find a note", limit: 12)

  /* Inline search panel with clickable pills as preset searches for certain tags. */
  #filter-panel(tag: "todo", pills: ("ready", "blocked", "epic-jobs"))
  ```

  == Scoping searches

  You can specify `tags:` when using the UX elements to narrow the search space at compile time:

  ```typ
  #search-bar(tags: "phd", elem-id: "phd-index", placeholder: "phd notes")
  #search-bar(tags: "trip", elem-id: "trip-index", placeholder: "trip notes")
  ```

  The package works in two layers.
  `search-ideas` is plain Typst: it ranks the corpus at compile time and hands you the matches as data, with no JavaScript and no rheo.
  Everything else (`search-bar`, `search-modal`, `search-index`, `panel` and `filter-panel`) needs rheo, because the script comes from the package's manifest and the results link to note pages that only rheo mints.
  Without rheo those widgets emit nothing, since a search box that can only ever be a dead input is worse than no box.

  The package is built, unlike `@rookery/core`.
  Install it at the same version as core, always: the note registry's state key is not versioned, and two versions disagreeing about the record shape fail inside a `state` read rather than anywhere that names the mismatch.
  Import the package in your own files, too, since rheo scans a project's imports and never a package's own, and a widget wrapped by some third package would render its markup and silently do nothing.

  == The search modal

  `search-bar` belongs inside a page; `search-modal` belongs to every page.
  It draws a trigger button, typically in a topbar, that opens a full-height overlay with a result list and a preview pane side by side.
  Both read one island and rank by one rule, so a site can offer both without them disagreeing about the best match.

  ```typ
  #import "@rookery/search:0.2.0": search-modal

  #search-modal()
  #search-modal(placeholder: "Search ideas", limit: 30, trigger-label: "Search")
  #search-modal(trigger: false) // markup only; open it from your own button
  ```

  `trigger:` is `true` by default and decides whether the button is emitted at all.
  `trigger-label:` is that button's `aria-label`, `"Search"` unless you say otherwise.
  The modal otherwise takes the parameters of `search-bar`, described below, with a `limit:` of 30 where the bar's is 8: a full-height list has no need of a dropdown's small cap.

  The dialog is a real `<dialog>` opened with `showModal()`, so focus trapping, the inert page behind it and Escape-to-close come from the browser, and it sits in the top layer above even a sticky header.
  An empty query lists the whole corpus, since a modal is as much a browsable index as a search box.
  The preview pane fetches the selected note's own minted page the first time you select its row and keeps it for the session, which means it shows links, footnotes and highlighted code as the note actually renders them, at no cost to the build.
  A note that carries tags shows them as a second line of pills on its row.
  The dropdown of `search-bar` has the same pills but hides them; one rule turns them on:

  ```css
  .rookery-search-results .rookery-search-tags { display: flex }
  ```

  A tag you have coloured with `theme: (tags-color: ..)` in `#show: rookery.with(..)` colours its pill here as well, because the pill wears the same `idea-tag-<tag>` class.

  == What the bar and the modal search

  `search-bar` is the inline widget: an input and a results list.
  It takes `placeholder:` (also the input's `aria-label`), `limit:`, and `class:`, which is appended to the wrapper's own `rookery-search` class so one bar can be styled apart from the rest.
  Pass `index: false` on every bar after the first on a page, so that one JSON island serves them all.
  Two bars over different corpora need two islands instead, each named by its own `elem-id:`.

  A query is matched in two tiers.
  The first tier is id and title, by subsequence, so `wnd` finds `windows`; characters in a contiguous run, a prefix, an early match and a length close to the query's all raise the score.
  `-` and `_` fold to a space on both sides, which makes `flat-ids` findable as `flat ids`.
  The second tier is the body, by a different rule: every whitespace-separated term of the query has to appear somewhere in the body, or the note does not match there at all.
  A body match never outranks a name match.
  A subsequence rule over a long body matches nearly everything, and a note looked up by name should not be pushed below another that merely mentions the word six times.
  Neither tier folds accents or stems, and a tag is never a search term: `phd` finds the note called that, and `tags:phd` (next section) finds the notes tagged with it.

  ```typ
  #search-bar(body-search: false)
  #search-bar(body-terms: 24, df-ceiling: 25)
  #search-bar(mode: "inline", class: "topbar-search")
  ```

  - `body-search:` is `true` by default. `false` leaves body text out of the island entirely, so the widget searches ids and titles only. On a 56-note site this took the island from 54,610 bytes to 5,456. A note findable only by a word in its prose then becomes unfindable, which is the point, and the modal's pane says "No preview" wherever it cannot fetch the page (`file://`).
  - `body-terms:` is how many terms of each note's body the island keeps, 48 by default. The body is a weight-ordered list of its most distinctive terms rather than prose, so it is no use as a summary. A term the budget cuts stays findable through `search-ideas`, which never truncates.
  - `df-ceiling:` is a percentage, 40 by default. A term shared by more of the corpus than that is dropped first, being the least distinctive.
  - `mode:` is `"asset"` or `"inline"`. The default `"asset"` writes one `rookery/search/index.json` for the whole build and has each page carry a pointer to it. `"inline"` copies the island into every page and is for `file://` and nothing else, since a `file://` page cannot fetch. On a 320-note rookery emitting 360 pages the asset built in 2.2s against 29.4s, and 5.0 MB of output against 45 MB.
  - `tags:` and `match:` choose which notes are in the island at all, and are covered below after the query grammar.

  The corpus is compressed once per build, in the package's `.marrow.typ`, rather than once per page.
  Two cases compress inline instead, and both are correct: a build without rheo, which has no bundle root, and an index scoped by `tags:` or given a non-default `body-terms:` or `df-ceiling:`, whose document frequencies are its own.

  == The tag query grammar

  A reader's query is one boolean clause tree.
  A `field:value` atom such as `tags:draft` gates: it decides which notes are candidates and adds nothing to the score.
  A bare word scores, as above, and gates too, on whether it matched.
  `&`, `|` and `!` compose either kind in the same way, so a tag and a text term share one expression.

  ```
  tags:draft window depth    my drafts, ranked by "window depth"
  tags:draft                 every draft, newest first, then by title
  tags:                      a field with nothing after the colon filters nothing
  ```

  `!` binds tightest, then `&`, then `|`, and `()` groups.
  An unescaped space is an implicit `&`, so `tags:draft window` reads as `tags:draft&window`.
  `AND`, `OR` and `NOT` (case-insensitive, whole atoms only) spell the same operators, and a `-` that opens a fresh atom spells `!`, while one inside an atom stays a hyphen.

  ```
  tags:a|b&c                 a, or (b and c)
  tags:(a|b)&c               (a or b) and c
  !tags:draft window         not tagged draft, and matching "window"
  NOT tags:draft window      the same tree
  window -depth              matching "window" and not matching "depth"
  tags:in-progress           one atom; the hyphen is not leading a fresh one
  ```

  `tags:` is a field name like any other, so it may sit anywhere in the query: `window tags:draft` and `tags:draft window` are the same tree.
  A backslash takes the next character literally, and the characters that need it are exactly `( ) | & !` and the backslash itself.
  That set is frozen, because promoting some further character to an operator would silently change what queries already written mean.

  ```
  tags:a\&b                  the single tag a&b
  tags:a\ b                  the tag "a b"; an escaped space does not end the expression
  ```

  Three rules are worth knowing before you build on it.
  An atom matches a tag by prefix, so `tags:note` finds `note`, `notebook` and `notes`, and there is no way to say "exactly `note`".
  I chose that because the box is incremental, and with exact matching every keystroke but the last would show an empty list.
  Case, hyphens and underscores fold, so `in-progress`, `in_progress` and `In\ Progress` are one tag.
  And parsing never fails: a live box types every prefix of a valid query on the way to it, so `tags:(a|` repairs to something sensible (here, the tagged rows scored by `a`) instead of raising an error.

  A gating clause is never a scorer.
  A tree with no scoring clause at all lands every survivor in the name tier at score 0, newest first.
  A negation adds no penalty, an `|` branch that missed costs nothing, and highlighting marks scoring clauses only.

  The same parser is public in both languages, as `parse-tag-query`, `eval-clauses`, `eval-tag-query` and `split-query`, and as `parseTagQuery`, `evalClauses`, `evalTagQuery` and `splitQuery` on the `RookerySearch` global.
  A site with its own search UI should run these rather than write a second rule that disagrees with the bar about what `!tags:draft` means.
  `split-query` is the usual entry point and returns `(rpn, repaired)`.

  === Scoping the corpus at build time

  The author's `tags:` and `match:` are a separate axis from the reader's expression: they decide what is in the corpus on every page it renders, and the reader's expression filters within that.
  Both are passed straight through to core's `ideas()`, so `tags:` is `none` (the whole rookery), a tag, or an array of tags, and `match:` is `"any"` (the default) or `"all"`.
  Every widget and `search-ideas` and `search-index` accept the pair.

  ```typ
  #search-bar(tags: "phd", placeholder: "Search phd notes")
  #search-bar(tags: ("phd", "draft"), match: "all", elem-id: "phd-draft-index")
  ```

  A note outside the scope is never scored and never pays for its body conversion, and the island is smaller for it, on every page.
  The island still carries each note's own `tags`, about 18 bytes a note, which is what the reader's expression is evaluated against.

  == The panel

  The bar ranks the whole corpus and drops a list under an input.
  `panel` filters a list that is already on the page, by facets you declare as a `tag-index` projection, and reorders it as the reader types.
  It takes the projected rows and never builds the projection itself, so a page with four widgets walks the registry once.

  ```typ
  #import "@rookery/core:0.2.0": ideas, tag-index
  #import "@rookery/search:0.2.0": panel

  #let INDEX = tag-index((
    sort: (family: "sort-"),
    state: (from: state-of),
  ))

  #context panel(
    rows: ideas(tagged: "submission", index: INDEX),
    facets: ("sort", "state"),
    sort: "deadline",
    visible: 5,
    noun: "submissions",
    render: r => [#r.label],
  )
  ```

  Each faceted field rides as a `data-<field>` attribute on its row, so the markup and the payload cannot disagree, and there is no JSON island.
  A faceted or sorted field must therefore be a scalar; the build fails with a message naming the field if it holds content.

  #table(
    columns: (auto, auto, 1fr),
    table.header([Parameter], [Default], [What it sets]),

    [`rows`], [`()`], [The projected rows to list.],
    [`facets`], [`()`], [The projected fields to offer as groups of pills, in order. A field no row carries gets no pills.],
    [`facet-rows`], [`none`], [Layout only: an array of `(label: none, facets: (..))`, one line of pills each. Which facets exist is still `facets:` alone.],
    [`multi`], [`()`], [The facets whose value is an array of scalars. One pill per distinct value any row carries, and a row survives the group if it carries any pressed one. A value may not contain whitespace, and `sort:` may not name such a field.],
    [`union`], [`()`], [Groups that answer one question, and so combine with each other by "or" instead of "and". A row must satisfy every pressed ordinary group and at least one pressed union group.],
    [`sort`], [`none`], [A projected field to order by, ascending, with unset values last. A date projected with `stamp: true` sorts as a plain string.],
    [`descending`], [`false`], [Reverses `sort:`; unset values still come last.],
    [`render`], [the row's label], [How to draw one row, as content, given the row.],
    [`row-class`], [`none`], [Extra classes on each `<li>`, as a function of the row. This is what lets a custom `render:` still wear `.idea-row`.],
    [`haystack`], [`none`], [What the text box filters on, per row. The default is the label, the name and the body.],
    [`tags`], [`none`], [An adapter returning every tag name a row's note carries, so the box can take a `tags:` expression. The default reads core's two tag shapes.],
    [`noun`], [`"rows"`], [The plural in the live count, as in "12 submissions".],
    [`empty`], [`[Nothing here.]`], [What shows when nothing matches.],
    [`visible`], [`8`], [How many rows show before the list scrolls. `none` removes the box and lets the list flow.],
    [`placeholder`], [`"Filter"`], [The text box's placeholder.],
    [`sync`], [`none`], [Mirrors the box and the pressed pills into the URL; see below.],
  )

  Within a facet the pressed values "or"; across facets they "and", save the groups `union:` names.
  Nothing pressed means everything shows.
  `visible:` is a scroll cap and never a data cap: every row stays in the markup, because a box that previews the corpus makes the thirty-third row unreachable to a reader who does not know its name.
  `multi:` exists because a note's tags are a set, not a value, and `union:` because one question sometimes arrives as two projections.
  `@rookery/todos` splits what a todo is about into `epic` and `tag`, and pressing `rheo` and `birds`, two subjects on one line, would otherwise ask for an epic of `rheo` and a tag of `birds`, which nothing satisfies.

  The box takes the clause-tree language of the previous section, evaluated against every tag the row's note carries, not just the pills.
  A panel filters on the tree and does not rank by it: a matching row keeps the order the build gave it.
  It "and"s with the pills, so a button never reads as pressed while no longer filtering.
  Without JavaScript the panel is a complete list of every row; with a paged or EPUB target it is a Typst list.

  == The filter panel

  `filter-panel` is the same chrome over tags.
  Its rows are the ideas carrying one tag, read for you; its pills are tag names; and pressing a second pill widens the result.

  ```typ
  #filter-panel(tag: "todo", pills: ("ready", "blocked", "epic-jobs"))

  #filter-panel(
    tag: none,
    pills: auto,
    tag-filter: t => not t.starts-with("venue-"),
    chips: ("todo", "meeting", "cfp"),
  )
  ```

  An authored `pills:` list is right where the pills are a vocabulary, the kinds a note can be, in an order a reader expects.
  `pills: auto` is right where they are an inventory: it derives every flat tag any listed row carries, sorted.
  Only flat tags qualify, since a valued tag holds a date or a URL and is something to filter by key; an authored list may still name one.
  A pill no row carries is dropped either way.

  #table(
    columns: (auto, auto, 1fr),
    table.header([Parameter], [Default], [What it sets]),

    [`tag`], [`none`], [Only ideas carrying this tag become rows. `none` means every idea.],
    [`rows`], [`none`], [Rows from elsewhere, in place of the ideas read here; a `timeline` queue, say. Pair it with `when:`.],
    [`when`], [`r => r.at("created", default: none)`], [Reads a row's date, as a `datetime` or `none`.],
    [`pills`], [`()`], [Tag names, or `auto`.],
    [`tag-filter`], [`none`], [A predicate `t => bool` over tag names. It narrows an authored or derived list, never widens it. `@rookery/todos` takes the same argument, so one predicate can serve both.],
    [`chips`], [`auto`], [The tags drawn as chips on rows. `auto` is the authored pill list, and nothing when the pills are derived, because a chip per derived tag widens the row's last grid column and squeezes every title.],
    [`chip-pills`], [`false`], [Draws each chip as a pressable pill. Every chip must then also be a pill, which the build asserts; the usual culprit is a valued tag, which `auto` never derives.],
    [`tag-display`], [hyphens become spaces], [How a tag reads in a pill or chip. Display only: the `idea-tag-<tag>` classes and the pill's `data-panel-tag` keep the real tag.],
    [`pill-match`], [`"any"`], [`"all"` keeps only rows carrying every pressed tag. `"any"` is the default because the tags worth pressing tend to be mutually exclusive, and a filter whose commonest two-press result is empty teaches a reader not to press twice.],
    [`order`], [`"newest"`], [`"soonest"` puts the earliest date first, which suits deadlines. Undated rows come last in both.],
    [`visible`], [`8`], [As for `panel`; `none` lets the list flow down the page.],
    [`body-index`], [`none`], [Names a `search-index` pointer on the page (normally `"rookery-search-index"`). Rows then stop binding their body, and the body tier matches the index's compressed terms, fetched once. Editing a note's prose no longer recompiles the panel, at the price of recall: only the top terms match.],
    [`haystack`], [`none`], [What the box filters on, per row. An explicit value wins over either default.],
    [`noun`], [`"ideas"`], [The plural in the live count.],
    [`empty`], [`[Nothing here.]`], [What shows when nothing matches.],
    [`placeholder`], [`"Filter"`], [The text box's placeholder.],
    [`render`], [`none`], [Replaces the whole row. The default is core's `idea-row`, and this is for a genuinely different row.],
    [`sync`], [`none`], [Mirrors the box and the pressed tags into the URL; see below.],
  )

  The box takes the same query language, evaluated against every tag the note carries, so `tags:venue-postdoc` works on a panel whose `tag-filter:` dropped the whole `venue-` family.
  Not to be confused with `match:` above, which scopes which notes are rows before any pill is pressed.

  == Keeping filter state in the URL

  A reload starts every panel from a clean slate, whether it was a refresh, a link someone sent you, or `rheo watch` rebuilding the page.
  `sync:` takes a short key, unique on the page, and writes the box and the pressed pills into the query string under that key.
  It is shared by `panel` and `filter-panel`; the default `none` emits nothing and reads nothing.
  State is restored before the panel flips to ready, so the first paint is already the filtered one.

  ```typ
  #panel(rows: rows, facets: ("state", "priority"), sync: "todos")
  ```

  A panel keyed `todos` and a filter panel keyed `ideas` on one page can leave the address bar reading:

  ```
  ?todos.q=rheo&todos.state=ready&todos.state=blocked&ideas.t=cfp
  ```

  `<key>.q` is the box.
  `<key>.<field>` is one of a panel's facet groups, repeated once per pressed value, and `<key>.t` is a filter panel's pressed tags.
  Values are repeated rather than joined by commas because a comma is legal in a facet value or a tag name, and a joined string would corrupt it with no escape to fall back on.
  For the same reason a synced `panel` reserves the facet names `q` and `t`, and fails to compile if you use one.

  The key must match `^[a-z0-9-]+$`, since it becomes a literal prefix inside the query string.
  Two widgets asking for one key cannot be caught by Typst; the browser refuses the second with a console warning, and that widget keeps working without syncing.
  The address bar is written with `history.replaceState`, so Back leaves the page as it always did, and typing is debounced while a pill press or Escape writes at once.
  Only the widget's own `<key>.*` parameters are rewritten; everything else in the query string survives.
  A parameter naming a pill the markup no longer offers presses nothing, so a stale link gives the full list rather than an empty one.

  A CSS-only tab strip can use the same machinery.
  Put `data-rookery-url-radio="tab"` on an element containing radios that each carry a `value` attribute, and the selection lives in a bare `?tab=` parameter, with no script of your own.
  The helpers behind this (`readSync`, `writeSync`, `readParam`, `writeParam`, `commit`, `claimKey`, `debounce`) are on the `RookerySearch` global for a widget of your own.

  == Keyboard controls

  The bar's dropdown and the modal take the same keys.

  #table(
    columns: (auto, 1fr),
    table.header([Key], [What it does]),

    [`↓` or `Ctrl+N`], [Moves down the results.],
    [`↑` or `Ctrl+P`], [Moves up.],
    [`↵`], [Opens the highlighted result.],
    [`esc`], [Clears the input, closes the list and blurs it. In the modal it closes the dialog and keeps the query for the next time.],
    [`Ctrl+K` or `Cmd+K`], [Opens the first modal on the page, except while you are typing in another input.],
  )

  Selection is clamped at the ends, never wrapped, because in a list whose length changes on every keystroke a wrap loses your place.
  The dropdown highlights nothing until the first `↓`, and `↵` with nothing highlighted is left alone so a bar inside a form still submits.
  The modal opens on a selected row, since its preview needs one, and hovering moves the selection there.
  Highlights are `data-rookery-search-selected="true"` on the row, with `aria-activedescendant` and `aria-selected` for a screen reader.

  == Search indices

  `search-ideas(query)` is public and is the supported route without rheo.
  It must be called inside `#context`, because it reads the registry, and it returns data you can filter and count rather than content.

  ```typ
  #import "@rookery/search:0.2.0": search-ideas

  #context {
    for e in search-ideas("") {
      let shown = if e.text == "" { e.name } else { e.text }
      if e.href == none [ - #link(label(e.id), shown) ]
      else [ - #link(e.href, shown) ]
    }
  }
  ```

  An empty query matches everything, `limit:` caps the list, and `body-search:`, `tags:` and `match:` behave as above.
  Each entry carries every field core's `ideas()` gives, plus `score` and `kind` (`"name"` or `"body"`), sorted name tier first and then by score, with ties falling to id order so a build is reproducible.
  `href` is `none` without rheo, so link to `label(e.id)` instead.

  `search-index()` emits the island that the bar and modal share, and the bar and modal call it for you.
  Call it directly when you build your own interface, or when several bars share one.
  It takes `elem-id:`, `mode:`, `body-terms:`, `df-ceiling:`, `body-search:`, `tags:` and `match:`, and a tag-scoped index is always written inline.
  Each row holds `id`, `name`, `text`, `tags` (absent when the note has none), `body` and `href`.

  ```js
  const rows = JSON.parse(
    document.getElementById("rookery-search-index").textContent,
  );
  ```

  Rank rows with `RookerySearch.score(hay, query)`, the browser port of `fuzzy-score(hay, query)`, and `body-score(body, query)` is public on the Typst side.
  Each returns `none` for no match and an integer otherwise.
]
