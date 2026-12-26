# @rookery/core

Atomic, interlinked, transcludable notes for Typst.

## Relations between ideas

`#idea` takes two relations to other ideas. Each accepts one name or an array
of them (a label, a string, or a prefixed form like `<idea:x>`).

- `from:` is lineage only: this idea was produced out of the ones it names.
- `descends:` is ordering: this idea comes after the ones it names and waits on them.

The two are independent; an idea that needs both names its target in both.
Both tolerate a target that names no idea (it is kept on the record and draws
nothing), so a note may name work not yet written. Only `descends:` is checked
for cycles, and a cycle panics with `descends cycle` and the ids on it.

A minted page lists Parents and Children (from `from:`), then Ancestors and
Descendants (from `descends:`). Each window is toggled with `display-parents`,
`display-children`, `display-ancestors` and `display-descendants`. Core records
and draws `descends:`; what blocking means is left to packages built on it.

## Labels inside a body

A body may carry ordinary Typst labels and references to them:

```typ
#idea("intro-note")[
  = Intro <intro>
  See @intro.
]
```

A body is placed several times in one compile: where `#idea` is written, on
its minted page, and in every `#window`. The labels belong to the first of
these, and every copy drops them, so a reference from any copy links back to
the place the note is written. A labelled `metadata` beacon is the exception
and keeps its label in every copy.

For content with no element to hang a label on, `#labelled(name, it)` places
`it` with a hidden, labelled marker after it, under the same rule.

## Full-text indexing

Minted pages carry [Pagefind](https://pagefind.app) markup as plain HTML
attributes. `data-pagefind-body` marks each note page's body, so Pagefind
indexes note bodies and skips vertebra pages, listings and nav.
`data-pagefind-meta="id:<note id>"` returns the note id with each result, and
`data-pagefind-ignore="all"` on every window keeps transcluded text out of the
embedding page. After `rheo compile`, `pagefind --site <build>/html` builds the
index.

## Silos

Silos split a rookery's ideas into named groups and let a build admit only
some of them. Bind them once in a project's prelude, on `#idea` itself and on
every constructor built from it:

```typ
#let idea = idea.with(silos: (
  public:  (tags: ("public",)),
  private: (fallback: true),
))
```

Each entry takes three optional keys: `tags` (tag names), `kinds` (a kind's
full id or its `$defs` name) and `fallback` (a bool, on at most one entry).
Any other key panics.

A build names the silos it admits with `--input rookery-silo=public` (several
are comma-separated). With no such input nothing is filtered, so a dev build
sees everything. Under a selection each idea belongs to the first silo, in the
order written, that shares one of its tags or kinds, and otherwise to the
fallback silo. An idea that matches none, with no fallback declared, panics,
and so does any idea minted without `silos:` while a selection is set. The
list is an allow-list: an idea nobody tagged is hidden, never published.

An idea in a silo the build does not admit is absent, exactly as an excluded
tag makes it: no card, page, registry entry, search row, feed item or
backlink. `#hyperlink` to it keeps its text and drops the link, `#window` and
`#idea-body` draw nothing, and `#idea-href` returns `none` (it already needs
`context`). An `@idea:x` reference in markup cannot degrade that way: Typst
reports a missing label as an error no package can intercept. Links that may
cross a silo boundary should use `#hyperlink`, `#window` or `#idea-href`.

### Boundary

`--input rookery-boundary=` chooses what a reference to an excluded idea does,
whether a silo, `exclude-tags` or `--input rookery-exclude=` excluded it:

- `strip`, the default, degrades the reference in place as described above.
- `error` fails the build at the first such reference from `#hyperlink`,
  `#window`, `#idea-body` or `#idea-href`, naming the function and the id. Use
  it for a build where any reference across a privacy boundary is a mistake.

Any other value panics. A misspelt name panics with `unknown note` in both
modes, and an `@idea:x` markup reference to an excluded idea fails the build
in both modes.

## Syndication

`syndicate: true` emits an Atom-ready beacon per note, with `updated` equal to
`created`. To carry a real `updated`, pass a dictionary holding a function; core
calls it with `(created:, tags-dict:)` and expects a datetime (or `none` to
leave the note out). `@rookery/timeline` derives it from the lifecycle log:

```typ
#import "@rookery/timeline:0.2.2": updated-of
#show: rookery.with(syndicate: (updated: updated-of))
```

`updated` is the only key the dictionary accepts.

## Serialization

`schema.json` (JSON Schema 2020-12) describes an idea's JSON form.
`idea-to-json(row)` turns one row of `ideas(values: true)` into a dictionary
matching it; call it inside `#context`. `body` is `null`, since a row does not
keep the markup source.

`idea-event(row)` is `idea-to-json(row)` plus `"$schema"` (core's schema id) and
`kinds`, the form a static API or any other consumer reads. Inside `#context`,
`events(kind: none, format: "rookery", ..args)` returns those events as a plain
array, only the ideas having `kind` when it is given; `format: "standard"` returns
that kind's `standard` converter output instead. Datetimes with a time are
written as floating `YYYY-MM-DDTHH:MM:SS`, never with a `Z`. `jscal-local(dt)`
and `jscal-utc(dt)` format datetimes for JSCalendar, and `jscal-zone(z)` maps a
rookery zone to JSCalendar's `timeZone`.

`#idea(.., data: (..))` stores a kind-owned dictionary, surfaced as `row.data`
and passed to a syndicate `updated` function. Core places no constraint on it.
A kind extends the schema by composing it:

```json
{ "allOf": [
  { "$ref": "https://tangled.org/fcl.ohrg.org/rookery/core/0.2.2/schema.json" },
  { "properties": { "data": { "...": "the kind's payload" } } }
] }
```

`idea-from-json(d)` is the inverse: it mints a note from a dictionary matching
the schema, parsing `created` (`YYYY-MM-DD`, or an RFC 3339 UTC time) and
evaluating a string `body` as markup. `href` is accepted and ignored; any other
unknown key panics. The `json()` call belongs in the project's own file, since
a package cannot read project files:

```typ
#idea-from-json(json("notes/x.json"))
```

`date-from-json(s)` is the date parser behind it, exported for packages that read dates from JSON: `none` stays `none`, `YYYY-MM-DD` gives a date and a time gives a floating datetime. `day-of(d)` truncates a datetime to its day, the precision `created` is stored at.

`mint:` swaps in another minting function, such as one a kind package wraps
with `dated`: `#idea-from-json(json("notes/x.json"), mint: my-kind-idea)`.

### Kinds

A package that defines a kind of note ships `<pkg>/<version>/schema.json` next to
its `typst.toml`. The kind is a `$defs/<kind>` entry that constrains the note's
tags only, listed under a top-level `x-rookery.kinds` with the tag that marks it.
`kind(schema, name, standard: none)` reads that declaration and returns
`(id, tag, standard)`; `#idea(kind: K)` takes one kind or an array of them,
asserts the note carries each kind's tag, and records the ids as `row.kinds`
(always an array). Kinds compose on one note because each constrains only its own
namespaced tags and none restates core's shape. A package loads its own schema,
since Typst can only read files inside the package:

```typ
// src/kind.typ
#import "@rookery/core:0.2.2": kind
#let _SCHEMA = json("../schema.json")
#let THING-KIND = kind(_SCHEMA, "thing")
```

Filter by kind with `ideas(filter: r => THING-KIND.id in r.kinds)`.

## JSON API

`#show: rookery.with(export: true)` makes a rheo build publish the ideas as
static files under `rookery/api/`, API version 1. A static host serves them
as-is; `rookery-server` serves the same paths and adds search; `rookery-tui`
reads them. Plain `typst query` cannot resolve `@rookery/*` packages, so the
build is the only place the ideas exist as data.

All paths are relative to the site root. A path SEGMENT made from an idea name
or tag name is the name as it is, except that ASCII control characters, DEL and
`/ \ : * ? " < > | % ~` each become `~XX`, uppercase hex of the character. `~`
is escaped too, so two names never share a file. The file on disk has exactly
that name (`cafe notes` is `ideas/cafe notes.json`), and a client builds the URL
by percent-encoding the segment once, so a plain static host finds it
(`ideas/cafe%20notes.json`, `ideas/a~2Fb.json`). Rust and Typst must agree.

- `rookery/api/manifest.json`: `{"api": 1, "schema": "<core idea schema $id>", "count": N, "kinds": [<every distinct kind URI among the ideas, sorted>], "capabilities": ["index", "idea", "tag"]}`. A server adds `"search"` and `"stamp"`: the 16-hex-digit FNV-1a hash (64-bit) over every `ideas/` file in name order, each as its path, a NUL byte, its bytes and a NUL byte, so any edit to an idea changes the manifest and its `ETag`. The static export omits `stamp`: Typst has no cheap content hash, so a static host's viewer sees body edits only through `index.json`.
- `rookery/api/index.json`: `{"api": 1, "count": N, "ideas": [Summary, ..]}`, sorted by `name`.
- `rookery/api/ideas/<name>.json`: one full idea, exactly `idea-event(row)`: core's schema (`schema.json`) plus a `kinds` array of the kinds it also conforms to. A client renders the kinds it knows and treats the rest as plain ideas; every kind constrains only its own namespaced tags, so kinds compose on one idea.
- `rookery/api/tags/<tag>.json`: `{"api": 1, "tag": "<tag>", "count": n, "ideas": [Summary, ..]}`, one file per distinct tag name.
- `Summary` = `{"name", "title", "tags": [tag names, sorted], "kinds", "created", "href"}`: the full idea minus tag values, `$schema`, `from`, `descends`, `body`, `data`.
- Server-only: `GET rookery/api/ideas?q=<query>&limit=<n>&offset=<n>&full=<bool>` returns `{"api": 1, "total": T, "offset": o, "limit": l, "ideas": [Summary or full idea, ..]}`. `limit` defaults to 100 (max 1000), `offset` to 0, `full` to false. `q` uses the `bd watch` search grammar: plain words are case-insensitive substrings of name, title, or the JSON text of `data`; `+word` keeps ideas with a tag name starting with `word`; `!` negates either; `"a phrase"` in quotes is one word.

Every `href` inside this contract is relative to the site root too, never to the
JSON file that carries it: a client resolves `ideas/<name>.json` from the site root,
not from `rookery/api/ideas/`.

Names that differ only by case map to distinct API paths, but they collide as files
on a case-insensitive file system (macOS, Windows). A site served from one must not
rely on case alone to tell ideas apart.

## Atom feeds

With `syndicate:` on, `@rheo/feeds` turns the beacons into Atom files, one per
`feed(..)`:

```typ
#import "@rheo/feeds:0.1.1": feed, configure, items

#configure(feeds: (
  feed(
    path: "feed.xml",
    title: "All ideas",
    base-url: "https://example.com",
    sources: (items(),),
  ),
  feed(
    path: "tags/meeting.xml",
    title: "Meetings",
    base-url: "https://example.com",
    sources: (items(filter: it => "meeting" in it.at("categories", default: ())),),
  ),
))
```

Each beacon's `categories` are the note's tag names, so `items(filter: ..)` on
`categories` makes a feed per tag. A kind package (a future `@rookery/courses`,
say) advertises its sections the same way. A note with no `updated` is left out
of every feed.

### Idea sources

`idea-source(..)` is the recommended source: it reads `ideas()` directly, so it
needs no `syndicate:` and no beacon. Filter by `kind:`, `tagged:`/`match:` or a
`where:` row predicate; `updated:` takes the same functions as
`syndicate: (updated: ..)`. A per-kind feed and a calendar feed:

```typ
feed(path: "todos.xml", title: "Todos", base-url: "https://example.com",
  sources: (idea-source(kind: TODO-KIND, updated: updated-of),))
feed(path: "todos.ics", title: "Todos", base-url: "https://example.com", format: "ics", content: none,
  sources: (idea-source(kind: TODO-KIND, calendar: true),))
```

`stamp:` takes a datetime and is used as an entry's `updated` date when its
row has none of its own, so undated todos and cfps still reach a calendar
(`idea-source(kind: TODO-KIND, calendar: true, stamp: today)`). It only fills
`updated`; `published` stays empty. An Atom feed is unchanged when `stamp:` is
omitted.

`items()` over the `syndicate:` beacon still works and is for pages without an
accessor. `format: "ics"` needs `@rheo/feeds` 0.1.2.

