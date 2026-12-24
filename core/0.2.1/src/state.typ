// The document-wide state this package publishes and reads back.
//
// One module because these share a discipline rather than a subject: each is a
// `state` (or a `counter`) written once by `#show: rookery` or by a note as it
// registers, and read everywhere else through `.final()`. The comments on the
// individual updates record which ones need the `_ =>` wrapper and why — that
// is the trap this grouping exists to keep in one place.
//
// Imports `base.typ` only.

#import "base.typ": *

//
// A note's id is `<prefix>:<name>`, `idea:` by default; `#show: rookery` (at
// the bottom of this file) changes it.
//
// The prefix is document-wide STATE rather than a parameter on `#idea`,
// because four separate places have to agree on it — `#idea` (minting the
// label), `#window` (looking one up), `_note-file` (deriving a minted page's
// slug from an id) and `.marrow.typ` (minting those pages) — and only
// `#idea`'s call site could ever pass an argument. One wrong reader and the
// id it builds simply does not exist.
//
// Read with `.final()`, NOT `.get()`. `#show: rookery` is applied per FILE
// (imports are per-file), so under rheo a spine sets the same prefix once per
// vertebra; a vertebra that forgot the template would, under `.get()`, mint
// `idea:` ids in the middle of an otherwise `note:` document, and a `#window`
// reaching across that boundary would panic on an id that was never
// registered. `.final()` collapses the whole document to ONE prefix (last
// writer wins), so every reader agrees no matter which file it sits in.
//
// EVERY caller of `_pfx` is therefore inside a `context` block already —
// `#idea`'s deferred body, `#window`, `_note-href` via `#idea`/`#window`/
// `#hyperlink`, and `.marrow.typ`'s own `#context`.
#let _prefix = state("rheo-idea-prefix", "idea")
// `prefix: none` (template.typ) turns the prefix off: `_pfx()` is then `""`,
// and a note's id is its bare name.
#let _pfx() = {
  let p = _prefix.final()
  if p == none { "" } else { p + ":" }
}

// The minted-page directory: `idea-dir:` if the project set one, else `ideas`
// for the built-in `idea` prefix (the historical directory name, kept for
// every site that never touched `prefix:`, and for `prefix: none`), else the
// resolved prefix itself.
// NOT `prefix + "s"` — a project on `prefix: "maths"` gets `maths/`, not
// `mathss/`. Read with `.final()`, for the same reason as `_prefix` above.
#let _idea-dir = state("rheo-idea-dir", none)
#let _dir() = {
  let d = _idea-dir.final()
  let p = _prefix.final()
  if d != none { d } else if p == "idea" or p == none { "ideas" } else { p }
}

//
// `css-prefix:` if the project set one, else the resolved id `prefix` — so a
// project that renames `prefix` gets its classes renamed with it, and one that
// wants the id and the class to diverge sets `css-prefix` to pin the class
// stem independently. `prefix: none` falls back to `idea`. Read with
// `.final()`, for the same reason as `_prefix`.
//
// UNLIKE `_dir()`, there is no singular/plural special case: `idea-title`,
// `idea-tag-<t>` and every other class this package emits are already
// singular, so the built-in `idea` prefix yields exactly today's `idea-*`
// classes with nothing to special-case.
#let _css-prefix = state("rheo-idea-css-prefix", none)
#let _cls() = {
  let c = _css-prefix.final()
  let p = _prefix.final()
  if c != none { c } else if p == none { "idea" } else { p }
}
// The shape every emit site wants: the bare stem for `idea`/`idea-box`, or
// `<stem>-<role>` for everything else, tag classes (`_c("tag-" + t)`) included.
#let _c(role) = if role == "" { _cls() } else { _cls() + "-" + role }

//
// THE SCALE COUNTS LEVELS OF TRANSCLUSION, AND `0` IS NOT THE DEFAULT:
//
//   0   transcludes NOTHING. A `#window` renders as the note's title linked to
//       the note's own page — no summary, no disclosure, no body (see
//       `#window`'s unfurl-0 branch).
//   1   the default, and today's behaviour: the note renders once, and a
//       `#window` found INSIDE it collapses to a bare permalink (`_flatten`'s
//       WK rule).
//   n   unfurls n-1 further levels of nested windows, collapsing at the nth.
//
// Expanding a nested window with no budget is what makes a cycle — a
// self-window, or A-windows-B/B-windows-A — re-expand forever, and the budget
// is what makes bounded expansion safe. So every comparison against a depth in
// this file asks `> 1`, never `> 0`: the question is always "may I unfurl a
// window found INSIDE this one", and one level of that budget is already spent
// on rendering the window itself.
//
// Document-wide state for the same reason `_prefix` is (`#show: rookery` is
// applied per FILE, and a note written in one vertebra can be windowed from
// another), read with `.final()` so every reader agrees. `#window`'s own
// `unfurl:` argument overrides it per call site.
#let _window-depth = state("rheo-idea-window-depth", 1)
//
// Configured on the template, taking Typst's own `#bibliography` arguments so
// there is nothing new to learn:
//
//   #show: rookery.with(bibliography: arguments(
//     bytes(read("refs.bib")),
//     style: "chicago-author-date",
//   ))
//
// BYTES, NOT A PATH, and it is not a stylistic choice. Typst resolves a path
// relative to the FILE THE CALL APPEARS IN, and every call this package makes
// appears inside the package: `bibliography("refs.bib")` spread in here looks
// for the file next to `lib.typ`, and so does `read`. MEASURED —
// `file not found (searched at .../core/0.2.1/src/refs.bib)`. `bytes` carries
// its data rather than a path, so the author's own `read()` resolves at the
// author's own call site and everything downstream just works. `bytes` is one
// of the source types Typst's own `#bibliography` accepts, so this is still
// literally its argument list.
//
// Document-wide state for the same reason `_prefix` is: `#show: rookery` is
// applied per FILE, and a note written in one vertebra can be windowed from
// another. Read with `.final()` so every reader agrees.
//
// Holds an `arguments` value or `none`, spread straight into `bibliography(..)`
// by the beads that render the blocks.
#let _bib = state("rheo-idea-bib", none)

// The key list of the configured bibliography, published once by
// `#show: rookery` so `_own-cited-keys` does not re-parse the whole source
// on every note, window and page. `none` means "not published" — a document
// that writes `_bib` directly (the unit fixture) still gets the answer from
// the fallback parse below.
#let _bib-key-cache = state("rheo-idea-bib-keys", none)

// Every key in the configured source, as an array of strings.
//
// A KEY-EXISTENCE CHECK, NOT A PARSER. It reads no author, no date and no
// title, and nothing downstream may depend on it for rendering — Typst formats
// every citation and every bibliography entry. Its ONLY job is answering "does
// this idea cite anything", so an idea that cites nothing emits no empty block.
// Growing this into a BibTeX parser is an explicit non-goal: the package reuses
// Typst's bibliography infrastructure rather than reimplementing it.
#let _bib-keys() = {
  let cached = _bib-key-cache.final()
  if cached != none { return cached }
  _bib-keys-of(_bib.final())
}
//
// `.marrow.typ` mints one standalone page per note, and those pages are
// separate `#document`s spliced in at the BUNDLE ROOT — outside every
// vertebra, and so outside whatever `#show:` the project applies to its own
// pages. A minted page therefore has no site chrome unless the project hands
// one over, which is what this is for:
//
//   #show: rookery.with(idea-page-template: my-idea-page)
//
//   #let my-idea-page(id: none, note: (:), doc) = {
//     show: chrome.with(current-page: id)
//     doc
//   }
//
// `.marrow.typ` calls it as `tpl(id: <id>, note: <registry record>, page)`,
// wrapping the whole minted page — heading, body and footer — so the template
// sees exactly what a vertebra's own `#show:` would.
//
// WHY A STATE HOLDING A FUNCTION, which nothing else in this package does:
// the project cannot reach `.marrow.typ` and `.marrow.typ` cannot reach the
// project. Marrow's text is inlined into rheo's synthesized bundle root, so a
// relative `#import "template.typ"` there would resolve against the PROJECT
// root and, worse, name a file only one particular project has. A state is
// the only channel that runs from a vertebra to the bundle root.
//
// Register a NAMED top-level function, not an inline closure built inside the
// template that installs it: a fresh closure per vertebra puts a different
// value on the state timeline for each one, and `.final()` is then whichever
// file happens to be last. A named binding is one value however many
// vertebrae reference it.
//
// `.update(_ => f)`, never `.update(f)` — `state.update` treats a FUNCTION
// argument as an updater to call on the old value, so the plain form would
// call the project's template with the old state as its only argument and
// store the result. The wrapper is what makes the function a value.
#let _idea-page-template = state("rheo-idea-page-template", none)

// Whether `.marrow.typ` should emit a `<feeds:item>` beacon alongside each
// minted note page — see the "syndicate" comment in `.marrow.typ` for the
// contract.
#let _syndicate = state("rheo-idea-syndicate", false)

// Whether `.marrow.typ` publishes the static JSON API under `rookery/api/`.
#let _export = state("rookery-export", false)

// Whether a `syndicate:` value turns the beacon on: `true`, or a dictionary
// carrying options.
#let _syndicate-on(cfg) = cfg == true or type(cfg) == dictionary

// The `updated` date for one registry record. A dictionary `cfg` with an
// `updated` function computes it from the row shape timeline's `updated-of`
// reads; otherwise it is the record's `created`.
#let _syndicate-updated(cfg, rec) = {
  if type(cfg) == dictionary and "updated" in cfg {
    (cfg.updated)((
      created: rec.at("created", default: none),
      tags-dict: rec.at("tags", default: (:)),
      data: rec.at("data", default: none),
    ))
  } else {
    rec.at("created", default: none)
  }
}

// Whether `.marrow.typ` should mint an `ideas/index.html` landing page for the
// whole rookery.
//
// DEFAULT ON: `#rookery(..)` (template.typ) always publishes `index-page:
// true` unless a project overrides it. `#rookery(index-page: false)` turns it
// off — the call a project with its own index needs, since ohrg.org's
// homepage is a `#window(tagged: "post", ..)`, weeknotes' is the same, and
// neither wants a second index published under it. This state's own `false`
// initial value is only what a read sees before `#show: rookery` runs.
#let _index-page = state("rheo-idea-index-page", false)

// Whether notes get standalone pages at all.
//
// DEFAULT ON: `#rookery(..)` (template.typ) always publishes
// `standalone-pages: true` unless a project overrides it. `false` stops
// `.marrow.typ` minting any per-note page or the ideas index, and the link
// helpers (urls.typ) then fall back to each note's in-context anchor. This
// state's own `true` initial value is only what a read sees before `#show:
// rookery` runs.
#let _standalone-pages = state("rheo-idea-standalone-pages", true)

// Whether `.marrow.typ` should render the Context section (a link back to
// the vertebra a note was written on) on each minted note page.
//
// DEFAULT ON, unlike `_index-page`: Context is how a reader who landed on a
// note's standalone page finds their way back to where it was written, and
// most projects want that by default.
//
// The binding is `_display-context` but the state key stays
// `rheo-idea-show-context`: the key is a runtime identifier shared across a
// compile, not a name a reader sees, so renaming it alongside the binding
// would be pure churn with a real chance of a silent mismatch.
#let _display-context = state("rheo-idea-show-context", true)

// Whether `.marrow.typ` should render the Backlinks section (every note and
// page that links here) on each minted note page. Same DEFAULT ON reasoning
// as `_display-context` above — this is the OTHER half of a minted page's
// navigational footer, not a separate feature with different defaults. Same
// binding/key naming split as `_display-context`, for the same reason.
#let _display-backlinks = state("rheo-idea-show-backlinks", true)

// Whether `.marrow.typ` should pull a note's `from:` parents, and the ideas
// produced from it (the inverse of `from:`), into its Backlinks list on each
// minted note page. Same DEFAULT ON reasoning and binding/key naming split as
// `_display-context`/`_display-backlinks` above — two more answers to "what
// sits beside this note in the graph", not a separate feature with different
// defaults.
#let _display-parents = state("rheo-idea-show-parents", true)
#let _display-children = state("rheo-idea-show-children", true)
#let _display-ancestors = state("rheo-idea-show-ancestors", true)
#let _display-descendants = state("rheo-idea-show-descendants", true)

// Whether a parent/child window in a minted note's Backlinks wears a
// "parent"/"child" pill in its hat. Default on, like the rows themselves.
#let _show-parent-tag = state("rheo-idea-show-parent-tag", true)
#let _show-child-tag = state("rheo-idea-show-child-tag", true)

// Whether this vertebra harvests the backlink graph at all — each note's
// outbound links at registration and the page's own links. `false` is
// `rookery.with(backlinks: false)`: nothing is harvested, so `.marrow.typ`
// has nothing to invert and no minted page gets a Backlinks section.
// Stronger than `_display-backlinks`, which only hides the section.
#let _backlinks = state("rheo-idea-backlinks", true)

// Whether `.marrow.typ` should print the authored title as the `<h1>` on a
// note's own minted page. Same DEFAULT ON reasoning as
// `_display-context`/`_display-backlinks` above. Same binding/key naming
// split, for the same reason.
//
// MINTED PAGE ONLY. A `#window` summary, an `@ref` and an outline row all
// still call the note by its title (or derived label) regardless of this
// setting — this exists for a page whose own metadata already names the
// note (a reading, a session title) and does not want it repeated as a
// heading.
#let _display-title = state("rheo-idea-show-title", true)

// Whether `#idea`'s HTML heading shows the note's bare name, in angle
// brackets, after its title. A standalone state, NOT a key of the `display-*`
// machinery: every key there is updated unconditionally by `rookery.with`,
// which would overwrite a prelude that set this earlier in the same page.
// `rookery.with(display-anchor:)` updates it only when passed a bool.
#let _display-anchor = state("rheo-idea-show-anchor", false)

// Whether `#idea`'s card and `#window`'s summary render a note's stored
// date, its tag pills, its box frame, and its permalink id — plus, on
// `#window` only, its derived label and its hover background. Same
// binding/key naming split as `_display-context` above. Centralising the
// built-in default here, rather than in `#idea`/`#window` themselves, is
// what lets `rookery(..)` set it once for the whole document instead of at
// every call site. The values match what `#idea`/`#window` always applied:
// only `date` and `tags` start off.
#let _display-background = state("rheo-idea-show-background", true)
#let _display-date = state("rheo-idea-show-date", false)
#let _display-frame = state("rheo-idea-show-frame", true)
#let _display-name = state("rheo-idea-show-name", true)
#let _display-label = state("rheo-idea-show-label", true)
#let _display-tags = state("rheo-idea-show-tags", false)

// `auto`, not a built-in boolean default: unlike every other display key,
// `right-gutter`'s `auto` is a real outcome, not a placeholder for one —
// it means "split only when the card holds a note", decided in CSS
// (`:has()`) rather than resolved to a boolean here. So the document-wide
// default `rookery(display-right-gutter:)` sets stays `auto` unless the
// project overrides it outright, and `_display-final` below is allowed to
// hand back `auto` for this one key.
#let _display-right-gutter = state("rheo-idea-show-right-gutter", auto)

// `bibliography`'s `auto` is a real outcome too, for the same reason:
// "follow the citations mode" (vertical shows References, horizontal
// hides it) is decided in CSS, not resolved to a boolean here.
#let _display-bibliography = state("rheo-idea-show-bibliography", auto)

// Every display key mapped to its own document-wide state, for
// `_display-final` below — one table instead of a chain of per-key
// comparisons at each call site.
#let _DISPLAY-STATES = (
  "context": _display-context,
  backlinks: _display-backlinks,
  parents: _display-parents,
  children: _display-children,
  ancestors: _display-ancestors,
  descendants: _display-descendants,
  background: _display-background,
  date: _display-date,
  frame: _display-frame,
  name: _display-name,
  label: _display-label,
  tags: _display-tags,
  title: _display-title,
  "right-gutter": _display-right-gutter,
  "bibliography": _display-bibliography,
)

// Resolves `auto` in an already-merged `display` dictionary (`_resolve-display`,
// pure.typ) against document-wide state, for exactly the keys named. Used at
// the point `#idea`'s card, `#window`'s summary, or a transcluded/minted
// card actually renders — rather than at registration — so what shows
// depends on the document's setting AT RENDER TIME, not on whatever it was
// when the note was written. A key `display` does not carry at all (a
// payload minted before that key existed) resolves the same way `auto`
// does, which is what lets an old payload fall back to today's document-wide
// setting rather than a value frozen at some earlier built-in default.
//
// Must be called inside a `context` block: every state read is `.final()`.
#let _display-final(display, keys) = {
  let r = (:)
  for k in keys {
    let v = display.at(k, default: auto)
    r.insert(k, if v == auto { _DISPLAY-STATES.at(k).final() } else { v })
  }
  r
}

// How `.marrow.typ` should NAME a vertebra in the Context and Backlinks
// sections of a minted note page.
//
//   "title"  rheo's own spine title for the page (the default)
//   "path"   the page's source path, content dir and extension dropped:
//            `digitaltheory/index`, `jobs/cfps`, `institutions`
//
// WHY "path" IS ON OFFER. rheo derives a spine title from the FILE STEM, so in
// a project with a page per directory every `index.typ` is titled "Index" and
// every `cfps.typ` is "Cfps" — while Context exists precisely to answer "where
// was this note written". That answer arrives identical for dozens of
// different pages. A path is longer and less pretty; it is also unique by
// construction.
//
// A PROJECT-LEVEL CHOICE, not a per-note one: this is document-wide state and
// marrow reads `.final()`, so the last vertebra to apply the template settles
// it for every minted page. A project wanting both would be asking one note's
// footer to disagree with another's about what a page is called.
#let _page-titles = state("rheo-idea-page-titles", "title")

// "vertical" (a Footnotes block under each idea) or "horizontal" (margin
// notes beside the text, HTML only). A PROJECT-LEVEL CHOICE for the same
// reason as `_page-titles` above: read with `.final()`, so the last vertebra
// to apply the template settles it for every rendering, marrow's minted pages
// included.
#let _footnote-mode = state("rheo-idea-footnote-mode", "vertical")

// "vertical" or "horizontal" for `@key`/`#cite` markers, same shape and same
// reason as `_footnote-mode` above — `citations: auto` (template.typ)
// resolves to "vertical" before this is published; the two states are
// independent, and a project sets `citations: "horizontal"` explicitly to
// diverge from `_footnote-mode`.
#let _citation-mode = state("rheo-idea-citation-mode", "vertical")

// The CSL (as bytes) a promoted citation's footnote renders in under
// `citations: "notes"` — `none` renders the full bibliography entry instead.
// It must be an IN-TEXT style: a note-class one would mint a native footnote
// inside this package's own.
#let _note-style = state("rheo-idea-note-style", none)

//
//   #show: rookery.with(invisible-tags: ("private",))
//
// The complement to `exclude-tags` (see `_resolve-excluded`, base.typ), for a
// tag used at the BUILD level rather than as a label a reader should ever see.
//
// THE CASE THIS EXISTS FOR. A project has a `protected` tag (kept out of the
// public build) and a `private` tag (also kept out, but authorial — private
// notes must not be distinguishable from protected ones anywhere). `protected`
// KEEPS its pill, because in the dev build it tells the author something.
// `private` goes here, so there is no `private` pill and no `idea-tag-private`
// class in any build.
//
// SUPPRESSES BOTH THE PILL AND THE CLASS: the pill in a card's hat, a window
// summary's hat and a minted note page's hat; the `idea-tag-<tag>` class on the
// heading, the card, a transcluded card and an `ideas/index.html` row; and the
// generated `.idea-tag-<tag>` rule a `theme: (tags-color: ..)` entry would
// otherwise emit for it (`_tags-color-rules`, theme.typ). The tag name is then
// absent from the HTML altogether, which is the point — a class alone is enough
// to tell a reader the tag is there.
//
// DOES NOT TOUCH FILTERING, and must not: `idea-tag-names`, `idea-tag-value`, `tag-data`,
// `ideas(tagged:, match:)` and `#window(tagged: ..)` all still see an invisible tag,
// and so does `@rookery/search`'s index and tag query. That is what makes
// an invisible tag usable as an exclusion key at all — the two features compose
// precisely because this one is presentation-only.
//
// WHY THIS ONE MAY BE A `rookery.with()` STATE WHILE `exclude-tags` MAY NOT.
// Every site listed above already runs inside a `#context` block, so `.final()`
// is available with no restructuring. `exclude-tags` has to be readable with NO
// context, because its gate sits above the `figure(kind: IK)` marker that five
// structural walks depend on (see `#idea`'s gate). The asymmetry is deliberate
// — do not "unify" the two onto one surface.
#let _invisible-tags = state("rheo-idea-invisible-tags", ())

// Tag names minus the invisible ones.
//
// ONE HELPER FOR EVERY SITE, deliberately: the pill a note wears, the
// `idea-tag-<tag>` class it carries and the generated CSS rule for that class
// must never disagree about what is invisible, and a second copy of
// `t not in hidden` is how they would come to.
//
// DEFINED IN THIS FILE rather than beside its first caller, because the callers
// span the module graph — `theme.typ`'s `_tags-color-rules`, `permalink.typ`'s
// `_permalink-tab`, `idea.typ`, `transclusion.typ` and `.marrow.typ` — and
// `state.typ` is imported before all of them. A `#let` closure captures the
// scope visible AT DEFINITION time, so anywhere later would be invisible to
// something.
//
// Needs `#context`: it reads `_invisible-tags.final()`. Every caller is already
// inside one, which is the property that lets this be a state at all.
#let _visible-tags(names) = {
  let hidden = _invisible-tags.final()
  names.filter(t => t not in hidden)
}
//
// `#idea[body]`, `#idea("name")[body]`, and `#idea(<name>)[body]` all work via
// an argument sink, since `#idea[body]` passes body as the first positional
// argument. A named note is pinned to `<prefix>:<name>` outright. An unnamed
// note with a title mints the slug of that title. An unnamed note with no
// title (or a title too bare to slug) mints a slug of its own BODY instead,
// suffixed with a short digest so two notes with the same opening words
// still land on different ids — see `idea.typ`'s main mint for the full
// ladder. Either way the note gets: an `idea:<id>` Typst label on a hidden
// referenceable anchor, an HTML heading (only when `title` is given)
// carrying that id and an `idea`/`idea-tag-<tag>` class list, and a
// registry entry other beads (#window, #hyperlink) read from.
//
// Built by one query and one loop rather than a per-note state fold: each
// `#idea` (idea.typ) emits a single `<rookery-rec>` metadata carrier instead
// of updating an accumulated dictionary, so this function reads every one
// back in document order and inserts each into a dictionary it owns alone —
// a loop body is not memoized, unlike a state fold's update closure, so
// building the registry this way costs one pass over the notes, not one
// pass per note.
#let _registry-final() = {
  let out = (:)
  for elem in query(<rookery-rec>) {
    let (id, rec) = (elem.value.id, elem.value.rec)
    let existing = out.at(id, default: none)
    if id in out and existing != rec {
      panic(
        "@rookery/core: duplicate note id " + id + " — already registered"
          + (if existing.origin != none { " in " + existing.origin } else { "" })
          + ", registered again" + (if rec.origin != none { " in " + rec.origin } else { "" })
          + ". An id must be unique whether it was pinned by name or derived"
          + " from a title — a pinned id and a title-derived id collide just"
          + " like two pinned ids would. Retitle or rename one of the two"
          + " notes, or pin the derived one explicitly with #idea(<some-name>, title: [..]).",
      )
    }
    out.insert(id, rec)
  }
  out
}

// Whether the label string `t` names a note. With a prefix, every note id and
// no other label starts with `<prefix>:`. With `prefix: none` a note id is a
// bare name, indistinguishable from a heading or bibliography label by its
// shape, so the answer is whether the registry holds it. Context-only, like
// `_pfx`.
#let _is-note(t) = {
  if _prefix.final() == none { t in _registry-final() } else { t.starts-with(_pfx()) }
}

//
// A title-derived slug that collides with an earlier one gets a numeric
// `-<n>` suffix, counted in document order, and this dict is what counts it:
// slug string to the OCCUPANTS that
// have taken it so far, each an `occupant` value describing the note that
// took a slot (see `idea.typ`'s main mint for what one holds). A PINNED id
// (`#idea(<name>, ..)`) never touches this state at all — see `idea.typ`'s
// main mint, where `slug` is `none` whenever `named` is true — so two pinned
// notes sharing a name still panic exactly as before.
//
// SLUG TO A LIST OF OCCUPANTS, not slug to a bare count: a note's body is
// re-laid-out wherever `@rookery/core`'s own transclusion places it — a
// `#window`, a minted page, a nested `_flatten` — and each of those
// placements re-runs this same mint block for the SAME note. A bare counter
// cannot tell that replay apart from a genuinely new colliding note, so it
// counted every replay as one more occupant and handed the replayed note a
// fresh, ever-growing suffix — MEASURED on a real site: a single untitled
// dated meeting, transcluded from more than one page, gained a `-2` it had
// not earned, and the number kept climbing across compile attempts as
// Typst's own convergence loop replayed it again. A list of occupants fixes
// this by recording WHO holds each slot: `_slug-peek` finds this note's own
// prior slot before minting a new one, and `_slug-record` appends only when
// this note is not already in the list — so replaying a note any number of
// times leaves it in the SAME slot it first took.
#let _slug-count = state("rookery-idea-slug-count", (:))

// Split into a peek and a record, because `_slug-count.update()`'s return
// value is CONTENT that has to join whatever the caller is placing, never a
// plain value bound alongside `id`, so a single function cannot both hand
// back a number AND perform the write.
//
// `_slug-peek(slug, occupant)` counts from 1 — the note asking is always the
// Nth to want this slug, so `n == 1` mints bare and `n > 1` mints `-<n>`.
// `occupant` is checked against every occupant already recorded under this
// slug: a match returns THAT occupant's own position (1-based), unearned by
// a replay, and no match returns the next free position, exactly as a first
// arrival always has. `occupant` must be a plain value built from what the
// note IS — never from where or when it is being rendered — or a replay
// would fail to match its own earlier occupant and this fix would not hold.
//
// Typst content equality cannot tell two occupants holding perfectly
// identical values apart from one occupant seen twice (`.position()` finds
// the first match either way) — so two notes sharing a title AND every field
// `occupant` carries collapse onto the same slot instead of minting a second
// one. Accepted: nothing about such a pair distinguishes them to a reader
// either, and the alternative — falling back to document position to tell
// them apart — is the exact instability this rewrite removes.
#let _slug-peek(slug, occupant) = {
  let occupants = _slug-count.get().at(slug, default: ())
  let i = occupants.position(o => o == occupant)
  if i == none { occupants.len() + 1 } else { i + 1 }
}

// Pure function of ITS OWN ARGUMENTS ONLY (`s` and `occupant`), never of the
// `n` `_slug-peek` already read from a separate, earlier `.get()` —
// MEASURED: an updater that closes over a value read from the same state a
// moment earlier costs one more Typst compile attempt per note sharing the
// key before the state converges; rederiving the position from `s` itself
// costs none, however many notes share one slug.
//
// Appends `occupant` only when it is not already on this slug's list —
// idempotent per note, so a note replayed any number of times still
// contributes exactly one occupant and keeps the slot `_slug-peek` first
// handed it.
#let _slug-record(slug, occupant) = {
  _slug-count.update(s => {
    let occupants = s.at(slug, default: ())
    if occupants.any(o => o == occupant) {
      s
    } else {
      s.insert(slug, occupants + (occupant,))
      s
    }
  })
}

//
// Every NAMED note `#idea`'s exclusion gate dropped from this build, as a plain
// ARRAY OF STRINGS of full ids — no bodies, titles, tags or dates, which is
// what keeps an excluded note genuinely free rather than merely invisible.
// See `_resolve-excluded` (base.typ) for what excludes a note and why.
//
// ITS ONLY JOB is telling a consumer a note the build removed on purpose from
// one that never existed: `#window`, `#hyperlink` and `#idea-body` otherwise
// treat both identically and panic `unknown note`, so this lets them render
// nothing (or the bare id) for an excluded target while a genuine typo still
// panics.
//
// UNNAMED NOTES ARE NOT HERE, and cannot be: an auto-numbered note has no id
// anything could name it by.
//
// Read with `.final()`, like `_prefix` above, and read via `_registry-final()`'s
// own cross-pass query for the same reason: a note may be excluded in one
// file and linked from another.
#let _excluded-ids = state("rheo-ideas-excluded", ())

//
// Ligament key vocabulary this package emits (rheo's generic ligament
// protocol, docs/contract.md's "Ligaments" section in the rheo repository —
// rheo assigns no meaning to a key, these are rookery's own choice). Fixed
// here, once, rather than repeated as literals at every attach/bind site:
// `idea:<id>` a note's own record (minus body), `idea-body:<id>` its raw
// body alone, `tag:<t>` one tag, `backlinks:<x>` an outbound edge recorded
// on the LINKING note (so the target can later bind it to read its own
// backlinks), and `ideas` the flat aggregate every note also attaches under
// — its only purpose is letting a reader enumerate every note id that
// exists anywhere in the corpus, since ligaments have no prefix/wildcard
// lookup.
// `page-links` one vertebra's own page-level link targets, attached on that vertebra.
// `outline` one vertebra's own outline run — `(id, depth)` per idea, in
// document order — attached on that vertebra (`.marrow.typ`), so a narrowed
// `#ideas-outline` lists the vertebrae that did not compile. ONE aggregate
// key, like `page-links`, not `outline:<handle>`: every reader wants every
// page's run, so a per-page key would only be bound back by prefix.
#let _LIG-IDEA = "idea:"
#let _LIG-IDEA-BODY = "idea-body:"
#let _LIG-TAG = "tag:"
#let _LIG-BACKLINKS = "backlinks:"
#let _LIG-IDEAS = "ideas"
#let _LIG-PAGE-LINKS = "page-links"
#let _LIG-OUTLINE = "outline"
// `titleless-bodies` every TITLELESS note's raw body, `(id, raw)`, under one
// aggregate key beside its own `idea-body:<id>`: `_lig-built` reads all of
// them through one token instead of one per note — see its own banner.
#let _LIG-TITLELESS-BODIES = "titleless-bodies"

// Raw ligament emission. Package code cannot reach rheo's own
// `rheo-ligament-attach`/`rheo-ligament-bind` (crates/core/src/typ/rheo.typ
// in the rheo repository): those live in rheo's virtual `/typ/rheo.typ`,
// visible automatically only at bundle-root (marrow) scope, and a package
// import cannot reach that file at all. So these emit the same raw
// `<rheo-ligament:attach>`/`<rheo-ligament:bind>` metadata shape directly —
// label-compatible with rheo's own helpers, since rheo's Rust-side harvest
// reads the label, not which Typst function produced it.
//
// `page: auto` resolves to `state("rheo-handle").get()` — valid only when
// the CALLER is already inside a `#context` block, same discipline as
// `_page-links-beacon` (outline.typ) above: no `#context` of its own here,
// so no needless nested context at call sites already in one. `.marrow.typ`
// runs outside any vertebra's own context and has no state to read there,
// so it always passes `page:` explicitly.
#let _attach(key, value, page: auto) = {
  let p = if page != auto { page } else { state("rheo-handle").get() }
  [#metadata((page: p, key: key, value: value)) <rheo-ligament:attach>]
}
#let _bind(key, page: auto) = {
  let p = if page != auto { page } else { state("rheo-handle").get() }
  [#metadata((page: p, key: key)) <rheo-ligament:bind>]
}

// The binds one `ideas-view` query implies. `filter`/`index` are opaque
// predicates, so they bind the `ideas` aggregate like an unfiltered query;
// `tagged` binds `tag:<t>` per tag under either `match` — membership only, so
// each returned row also binds `idea:<id>` (title, tag values) and, unless
// `body: false`, `idea-body:<id>`. Off a vertebra there is nothing to bind
// on, so this emits nothing: a paged build has no handle, and a minted page's
// `ideas:<slug>` is no spine handle (its owning vertebra binds the same keys).
// An empty array's `.join()` is `none`, not empty content.
#let _join-content(arr) = if arr.len() == 0 { [] } else { arr.join() }

// Whether a page handle can carry a bind: a string, and — WHERE THERE IS A
// SPINE TO ASK — one of its vertebrae, which is what keeps a minted page from
// binding. With no rheo context there is no spine, and `_is-vertebra` answers
// false for every handle; asking it there suppressed the binds of a handle
// stood in by hand, which is exactly what `demo/pure/ligaments.typ` does under
// plain Typst, failing its first assertion. Off rheo nothing is minted, so
// there is nothing to skip.
#let _bindable(p) = type(p) == str and (_rheo-ctx() == none or _is-vertebra(p))

#let _ideas-binds(tagged: none, filter: none, index: none, ids: (), body: true, page: auto) = {
  let p = if page != auto { page } else { state("rheo-handle").get() }
  if not _bindable(p) { return [] }
  let out = if filter != none or index != none or tagged == none {
    _bind(_LIG-IDEAS, page: p)
  } else {
    _join-content(_norm-tags(tagged).keys().map(t => _bind(_LIG-TAG + t, page: p)))
  }
  out += _join-content(ids.map(id => _bind(_LIG-IDEA + id, page: p)))
  if body {
    out += _join-content(ids.map(id => _bind(_LIG-IDEA-BODY + id, page: p)))
  }
  out
}

// The bind a rookery-wide `#ideas-outline` places on its page: the `outline`
// aggregate, so any vertebra gaining, losing, reordering or re-nesting an
// idea recompiles it. Off a vertebra, nothing (as `_ideas-binds`).
#let _outline-bind(page: auto) = {
  let p = if page != auto { page } else { state("rheo-handle").get() }
  if not _bindable(p) { return [] }
  _bind(_LIG-OUTLINE, page: p)
}

// One record's whole ligament emission — every `idea:`/`idea-body:`/`tag:`/
// `backlinks:` attach and bind this package makes for a single registry
// entry, PLUS its own minted page's `backlinks:<id>` bind. Factored out of
// `.marrow.typ`'s per-record loop so this ONE function is both what marrow
// calls and what a test can call directly with a hand-built record — no
// second, drifting copy of the logic. `page: rec.origin` throughout: the
// OWNING VERTEBRA's handle, never a note id and never a minted page's own
// handle (a minted page is never a member of rheo's `known_handles` — see
// `.marrow.typ`'s own LIGAMENTS banner for how that was MEASURED — so a
// minted page's bind is attributed to the vertebra that is rebuilt
// alongside it instead).
//
// `none` when `rec.origin` is `none` — a note registered outside any rheo
// compile has no vertebra to page a ligament on.
//
// NOT called from `#idea`'s own registration: this is the whole reason it
// is a separate, bundle-root-only call rather than inline in `idea.typ` —
// see that file's LIGAMENTS banner for the convergence failure that moved
// it here.
#let _idea-ligaments(id, rec) = {
  let origin = rec.at("origin", default: none)
  if origin == none { return }
  let lig-rec = (..rec, id: id)
  // `.remove()` RETURNS the removed value — MEASURED the hard way: two bare
  // (unassigned) `.remove()` calls here, each returning CONTENT (the note's
  // `raw`/`body`), were themselves bare statements in a content-producing
  // block, so Typst JOINED those removed bodies right back into whatever
  // this function's caller shows — silently re-emitting a note's own prose
  // a second time whichever page calls this. That is what actually broke
  // convergence on a large real site, not placement or convergence
  // fragility as such: `let _ = ..` discards the return instead.
  let _ = lig-rec.remove("raw")
  let _ = lig-rec.remove("body")
  _attach(_LIG-IDEA + id, lig-rec, page: origin)
  _attach(_LIG-IDEAS, lig-rec, page: origin)
  // The raw body, its own key, so a prose-only edit changes only this —
  // RAW, not the flattened `body`, so a narrowed compile's nested windows
  // can re-flatten at whatever depth the enclosing scope asks for, exactly
  // as a live record's `raw` already lets them (see `_body-at`,
  // transclusion.typ).
  _attach(_LIG-IDEA-BODY + id, rec.at("raw", default: none), page: origin)
  // A titleless note's body again, under the one aggregate `_lig-built`
  // reads (its record carries `raw`; a titled one's does not).
  if rec.at("title", default: none) == none {
    _attach(_LIG-TITLELESS-BODIES, (id: id, raw: rec.at("raw", default: none)), page: origin)
  }
  // One `tag:<t>` attach per tag this note carries.
  for t in rec.at("tags", default: (:)).keys() {
    _attach(_LIG-TAG + t, id, page: origin)
  }
  // One `backlinks:<x>` attach per outbound target — the forward half of a
  // backlink: the LINKING note attaches it, the target's own page binds it
  // later to read its backlinks. Also binds `idea:<x>` AND `idea-body:<x>`
  // on `origin` for the same target: `_outbound` (the walk that built
  // `links` at registration, links.typ) cannot cheaply tell a transclusion
  // from a plain link/ref apart, so both are bound rather than guessed —
  // an over-bind only costs an unneeded recompile later, never a
  // correctness bug.
  for x in rec.at("links", default: ()) {
    _attach(_LIG-BACKLINKS + x, id, page: origin)
    _bind(_LIG-IDEA + x, page: origin)
    _bind(_LIG-IDEA-BODY + x, page: origin)
  }
  // A deferred tag-selector window (`tag-links`) binds the tags it selects
  // on, from the page holding the window (`origin`) — so a note
  // gaining/losing that tag recompiles it. `.marrow.typ`'s own expansion of
  // the selector (once the registry is final) additionally binds the
  // matched notes' bodies — see its own NOTE-backlinks loop.
  for sel in rec.at("tag-links", default: ()) {
    for t in _norm-tags(sel.tagged).keys() {
      _bind(_LIG-TAG + t, page: origin)
    }
  }
  // This note's own minted page is where its backlinks render.
  _bind(_LIG-BACKLINKS + id, page: origin)
}

// LIGAMENTS — the READ side, built against `_idea-ligaments`'s vocabulary
// above. Package code cannot import rheo's `/typ/rheo.typ`
// (`rheo-ligament-get` lives there — see that file's own comment), so these
// read the raw `sys.inputs.rheo-ligaments` shape directly, exactly as
// docs/contract.md's "Feeding ligaments back through sys.inputs" spells out
// for package code.
//
// `none` distinct from `(:)`/`()` throughout: `none` means no ligaments were
// supplied at all — an ordinary full build, or `[watch] narrow` off — and
// `_reg-final()` below must then behave EXACTLY as `_registry-final()` alone
// always has. Anything else means ligaments WERE supplied, even where a
// particular key attached nothing.
// `override: auto` throughout this section reads the real `sys.inputs` —
// every production call site (window.typ, data.typ, outline.typ,
// transclusion.typ, .marrow.typ) passes no argument and gets exactly that.
// A concrete value is for `demo/pure/ligaments-read.typ` alone: `rheo
// watch`'s harvest is Rust-side and feeds a NATIVE Typst dictionary into
// `sys.inputs` no `typst compile` invocation can reproduce (`--input` is
// strings only, and `rheo-ligaments` is rejected from it outright, the same
// as `rheo-context` — see docs/contract.md), so a test supplies one directly
// as a value instead of depending on a real rheo watch session. This is NOT
// a user-facing toggle on rookery's own API — nothing public threads it.
#let _ligaments(override: auto) = {
  if override != auto { return override }
  sys.inputs.at("rheo-ligaments", default: none)
}

// One key's attaches: `()` when ligaments were supplied but nothing was
// attached under this key, `none` when ligaments were not supplied at all.
// A dictionary is the explicit override, or a rheo that still feeds one;
// anything else is rheo's per-key store, whose `get` returns `none` on a
// compile with no ligaments.
#let _lig-get(key, override: auto) = {
  let l = _ligaments(override: override)
  if l == none { return none }
  if type(l) == dictionary {
    l.at("attaches", default: (:)).at(key, default: ())
  } else {
    l.get(key)
  }
}

// One note's RAW body, reconstructed from its `idea-body:<id>` attach alone
// — `none` when ligaments carry nothing under that key. First entry only: a
// note attaches its own raw exactly once, on its one owning vertebra. Also
// called from `_ligament-rec` below, which folds the result into `raw` on
// every merged record — cheap (one more dict lookup on an already-resolved
// ligaments value), unlike flattening it, which no caller pays for until it
// actually asks for a body.
//
// RAW, not flattened: `_idea-ligaments` now attaches `rec.raw`, so this
// returns the same value a live record's own `raw` field holds, and a
// caller that needs the flattened form derives it with `_flatten` itself
// (transclusion.typ, where that function lives — state.typ cannot import
// it without a cyclic import, since transclusion.typ already imports
// state.typ).
#let _ligament-body(id, override: auto) = {
  let hits = _lig-get(_LIG-IDEA-BODY + id, override: override)
  if hits == none or hits.len() == 0 { none } else { hits.first().value }
}

// A merged record carries `raw` when it is live or titleless; otherwise its body comes from its own `idea-body:` attach.
#let _rec-raw(id, rec) = if "raw" in rec { rec.raw } else { _ligament-body(id) }

// One note's record, reconstructed from one `(page: .., value: ..)` entry of
// `rheo-ligament-get("ideas")` (or an equivalent `idea:<id>` entry — same
// value shape). `value` is `_idea-ligaments`'s `lig-rec`: a live record minus
// `raw`/`body`, plus an explicit `id` field added only so `"ideas"` could be
// enumerated — stripped back out here so a reconstructed record cannot be
// told apart from a live one by key set alone, except for `raw`: that comes
// back from the SEPARATE `idea-body:<id>` attach, via `_ligament-body`, and
// is folded in here so a caller of `_reg-final()`/`_reg-merge` gets a record
// whose `raw` reads the same way whether it came from this pass or a
// ligament. No `body` key: deriving the flattened form needs `_flatten`
// (transclusion.typ), which state.typ cannot import without a cyclic import
// (transclusion.typ already imports state.typ) — so a caller that needs the
// flattened body flattens `raw` itself, exactly where `_flatten` already
// lives (see `_body-at`, transclusion.typ).
//
// Takes the whole ligaments dictionary as an argument, so Typst hashes it in
// full (every note's raw body included) to memoise the call — fine for
// `_reg-merge`'s explicit-override path below, which runs at most once per
// compile, but ruinous called once per note from a hot path with the real
// `sys.inputs.rheo-ligaments`: `_lig-built` inlines this same lookup instead.
#let _ligament-rec(entry, ligaments) = {
  let rec = entry.value
  let id = rec.id
  let _ = rec.remove("id", default: none)
  rec.raw = _ligament-body(id, override: ligaments)
  rec
}

// Every note this compile's ligaments can reconstruct. A zero-argument
// function, not a top-level `#let`, so that a closure stored in a fed note
// body, created in an earlier compile, still reads THIS compile's feed: a
// module-level value is captured into such a closure as it stood in the
// compile that made it, whereas this call resolves `_lig-get` (hence
// `sys.inputs`) at call time. Typst memoises the call, so it still builds
// once per compile for the about thirty `_reg-final()` call sites across
// every page — none of which passes the whole `rheo-ligaments` dictionary
// as an argument Typst would otherwise hash to memoise the call. `none` when `sys.inputs` carries no
// `rheo-ligaments` at all, matching `_reg-merge`'s own "no ligaments"
// branch below; otherwise a dictionary `id -> record`, built from the
// `ideas` aggregate the same way `_reg-merge` walks it, duplicate ids
// keeping the FIRST occupant — the same `if id not in merged` rule.
//
// Only a TITLELESS note's record carries `raw` (its label is derived from
// its body, so it genuinely depends on it). A titled note's body is fetched
// per note through `_rec-raw` instead: a prose edit changes only that
// note's `idea-body:<id>` attach, so `_lig-built().recs` — and every
// `_reg-final()` result built from it — must not change with it.
//
// The loop inlines `_ligament-rec`'s lookups instead of calling it, and reads
// every key through `_lig-get` rather than holding the whole ligaments value,
// so no call ever takes it as an argument: a call like that hashes every
// note's raw body to memoise it, on every one of about 1,100 notes.
//
// Two keys read, never one per note: titleless bodies come from the
// `titleless-bodies` aggregate, not each note's `idea-body:<id>`. Every key
// `get` reads is a constraint comemo replays on each memo hit of every call
// that reached this one (`_reg-final()`, `_ref-text-live`, an `ideas()`
// row), so one token per titleless note (327 on a large site) would be
// re-read thousands of times per narrowed compile — about a third of it.
// Invalidation is the same either way: any titleless body changing re-runs
// this whole function.
#let _lig-built() = {
  let hits = _lig-get(_LIG-IDEAS)
  if hits == none {
    (recs: none, page-ids: none)
  } else {
    let bodies = (:)
    for entry in _lig-get(_LIG-TITLELESS-BODIES) {
      let v = entry.value
      if v.id not in bodies { bodies.insert(v.id, v.raw) }
    }
    let recs = (:)
    let page-ids = (:)
    for entry in hits {
      let rec = entry.value
      let id = rec.id
      page-ids.insert(entry.page, page-ids.at(entry.page, default: ()) + (id,))
      if id not in recs {
        let _ = rec.remove("id", default: none)
        if rec.at("title", default: none) == none {
          rec.raw = bodies.at(id, default: none)
        }
        recs.insert(id, rec)
      }
    }
    (recs: recs, page-ids: page-ids)
  }
}
// `page-ids`: page handle -> ids fed under it, from each `ideas` entry's
// `page`, built in the same pass as `recs`. `none` exactly when `recs` is.

// Removes from `merged` every id fed under `handle` that `live` lacks: the
// page being recompiled re-registers its notes, so a fed id it no longer
// registers was deleted there and must not be resurrected from the stale
// feed. Touches `handle`'s own ids only, so the cost is that page's note
// count, not the corpus. A `none` handle (marrow) filters nothing.
#let _drop-stale-page-ids(merged, page-ids, handle, live) = {
  if page-ids == none or type(handle) != str { return merged }
  for id in page-ids.at(handle, default: ()) {
    if id not in live { let _ = merged.remove(id, default: none) }
  }
  merged
}

// The merged id order a full compile's live registry would have: spine
// order. `live-origins` is `((id, origin), …)` in live order, `fed-ids` every
// fed id in feed order, `page-ids` page -> fed ids in feed order, `spine` the
// spine's handles in order. Walking the spine, a handle with live records
// contributes those (in live order); any other handle contributes its fed ids
// that are neither live nor already placed. Then every remaining live id, then
// every remaining fed id (notes with no spine origin, e.g. marrow's). Ids only,
// no records, so a caller memoising it hashes strings, not note bodies.
#let _spine-order(live-origins, fed-ids, page-ids, spine) = {
  let by-origin = (:)
  let is-live = (:)
  for (id, origin) in live-origins {
    is-live.insert(id, true)
    if type(origin) == str {
      by-origin.insert(origin, by-origin.at(origin, default: ()) + (id,))
    }
  }
  let out = ()
  let seen = (:)
  for h in spine {
    if type(h) != str { continue }
    let ls = by-origin.at(h, default: none)
    if ls != none {
      for id in ls {
        if id not in seen { seen.insert(id, true); out.push(id) }
      }
    } else {
      for id in page-ids.at(h, default: ()) {
        if id not in seen and id not in is-live { seen.insert(id, true); out.push(id) }
      }
    }
  }
  for (id, _) in live-origins {
    if id not in seen { seen.insert(id, true); out.push(id) }
  }
  for id in fed-ids {
    if id not in seen { seen.insert(id, true); out.push(id) }
  }
  out
}

// The live registry merged with the feed, in `_spine-order`. Zero-argument so
// Typst memoises it per compile: every `_reg-final(handle: …)` call shares one
// ordering pass instead of regrouping per reference or window. Only called
// once `_lig-built().recs` is known non-`none`.
#let _reg-ordered() = {
  let live = _registry-final()
  let built = _lig-built()
  let order = _spine-order(
    live.pairs().map(((id, rec)) => (id, rec.at("origin", default: none))),
    built.recs.keys(),
    built.page-ids,
    _rheo-spine-flat().map(v => v.at("handle", default: none)),
  )
  let out = (:)
  for id in order {
    out.insert(id, if id in live { live.at(id) } else { built.recs.at(id) })
  }
  out
}

// Drop-in replacement for `_registry-final()` everywhere a reader
// wants every note THIS COMPILE knows about, whether or not its vertebra
// actually ran this pass. This is a MERGE, never an all-or-nothing swap:
// live records win over ligament-sourced ones because they are freshest,
// and swapping wholesale would drop every note registered this pass down to
// a ligament-only view on any narrowed compile.
//
//   - No ligaments supplied: returns the live registry unchanged (see
//     `_reg-merge` below). An ordinary full build (or narrowing turned off)
//     is completely unaffected — this branch is the whole reason a package
//     author never has to care whether narrowing exists.
//   - Ligaments supplied: starts from `live`, the live registry — whatever
//     this compile's own vertebra (or vertebrae) actually registered THIS
//     pass, which on a narrowed compile is real and non-empty for the
//     vertebra that is recompiling. For every id `rheo-ligament-get("ideas")`
//     knows about that is NOT already a key in `live`, inserts a
//     `_ligament-rec` reconstruction. An id present in `live` is NEVER
//     overwritten by a ligament entry — the live, just-evaluated version
//     always wins, since it is the freshest.
//
// Every `#idea` (idea.typ) keeps emitting its `<rookery-rec>` unconditionally
// either way — this function only ever reads, never gates that emission.
//
// Split into `_reg-merge` (the actual merge, a pure function of an already-
// resolved `ligaments` value) and `_reg-final` (the zero-argument production
// entrypoint every real reader calls) so `demo/pure/ligaments.typ`'s
// read-side tests can hand `_reg-merge` a hand-built dictionary directly —
// the same reason `_ligaments`/`_lig-get`/`_ligament-body` take an
// `override:` — without `_reg-final` itself taking a parameter no production
// call site ever passes.
#let _reg-merge(ligaments) = {
  let live = _registry-final()
  if ligaments == none { return live }
  let merged = live
  let hits = ligaments.at("attaches", default: (:)).at(_LIG-IDEAS, default: ())
  for entry in hits {
    let id = entry.value.id
    if id not in merged {
      merged.insert(id, _ligament-rec(entry, ligaments))
    }
  }
  merged
}

// `_reg-merge(_ligaments())` without the per-call merge. Spreading `live`
// first and again last reproduces `_reg-merge` exactly: live ids keep their
// leading positions and live values, ligament-only ids follow in attach order.
//
// The feed holds every page's entries, the recompiled page's own included.
// Given the calling page's `handle:`, that page's fed ids it no longer
// registers are dropped (`_drop-stale-page-ids`), so a listing never
// resurrects a note just deleted from it. Only listings pass one: reading
// `state("rheo-handle")` here would tie every reference and window to its
// location and cost them their memoisation. So a reference to a note deleted
// from its own page still resolves for one rebuild, and a note deleted from
// page P can still appear on a DIFFERENT page compiled in the same round as P
// and in marrow-minted views compiled that round. The next compile of those
// pages corrects it.
#let _reg-final(handle: none) = {
  let live = _registry-final()
  let built = _lig-built()
  if built.recs == none { return live }
  _drop-stale-page-ids(_reg-ordered(), built.page-ids, handle, live)
}

// `_sort-ids(ids, reg, sort)` with `reg` read from `_reg-final()` inside the
// body instead of taken as an argument, for the same reason `_ref-text-live`
// exists below: a Typst dictionary caches no hash, so passing the registry
// into a memoized call costs time proportional to the whole corpus.
#let _sort-ids-live(ids, sort) = {
  let by-id = ids.sorted()
  if sort != "date" { return by-id }
  let stamp-of(id) = {
    let m = _reg-final().at(id).at("created", default: none)
    if m == none { none } else { m.display("[year][month][day]") }
  }
  let buckets = (:)
  let undated = ()
  for id in by-id {
    let s = stamp-of(id)
    if s == none { undated.push(id) } else {
      buckets.insert(s, buckets.at(s, default: ()) + (id,))
    }
  }
  let ordered = ()
  for s in buckets.keys().sorted().rev() { ordered += buckets.at(s) }
  ordered + undated
}

// `_ref-text(reg)` with `reg` read from `_reg-final()` inside the body instead
// of taken as an argument. Typst memoizes every closure call by hashing the
// closure together with everything it captures, and a Typst dictionary caches
// no hash, so `_ref-text(_reg-final())` costs time proportional to the whole
// registry on every call. This closure captures nothing large, so its own
// memo key is cheap to hash.
#let _ref-text-live = it => {
  if it.at("supplement", default: auto) != auto {
    _plain(it.supplement)
  } else {
    let id = str(it.target)
    let rec = _reg-final().at(id, default: none)
    if rec == none { "" } else {
      let l = rec.at("label", default: none)
      if l == none or l == "" { _norm(id) } else { l }
    }
  }
}

// Stepped ONCE per rendered idea box. It exists only so two renderings of the
// SAME body on one output page (its own `#idea`, plus a `#window` on it) get
// distinct HTML ids — uniqueness within a page is all that is asked of it.
// Restarted to 0 at the start of every output page (the `rookery(..)` template
// in template.typ, and both `rheo-document(..)` bodies in .marrow.typ), so a
// narrowed rebuild of a few pages produces the same ids as a full build: each
// page starts counting from the same place either way.
#let _fn-block = counter("rheo-idea-fn-block")

// There is no counter of any kind for the visible footnote number: it is not
// a position in a laid-out document, only a position within one body's own
// footnotes, which is already known the moment that body is in hand — see
// `_footnoted` (bib.typ) and `_number-footnotes` (pure.typ), which decide it
// there, once, rather than through a `context`-gated read.

// The inline reference. `b` is this rendering's block number, `n` the
// footnote's number within it; together they name both anchors.
#let _fn-ref(b, n) = {
  let tag = str(b) + "-" + str(n)
  if _target() == "html" or _target() == "epub" {
    html.elem(
      "sup",
      attrs: (class: _c("fn-ref"), id: "fnref-" + tag, data-rookery: "fn-ref"),
      html.elem("a", attrs: (href: "#fn-" + tag), str(n)),
    )
  } else {
    super(str(n))
  }
}

// The margin note beside a footnote marker, emitted alongside
// `_fn-block-html` (bib.typ) rather than instead of it — core.css decides
// which of the two a reader sees. Its id is prefixed `sn-`, not `fn-`: the
// bottom block's own `<li>` keeps `id="fn-{tag}"`, and the two must stay
// distinct since both are always in the document. A `span`, not a `div`: it
// is placed inline, inside the paragraph the marker sits in, and CSS
// `float`s it into the margin from there.
// `refs` names the works a citation INSIDE this footnote's own body cites
// (`_footnote-cite-keys`, bib.typ) — its citation marker already sits
// mid-sentence in `body`, so CSS cannot move it to the note's end, and this
// appends the full references there instead. Emitted whenever `refs` is
// non-empty, in every mode: core.css decides whether a reader sees it.
#let _fn-side(b, n, body, refs: ()) = {
  let tag = str(b) + "-" + str(n)
  let refs-block = if refs.len() == 0 { [] } else {
    html.elem(
      "span",
      attrs: (class: _c("sidenote-refs"), data-rookery: "sidenote-refs"),
      refs
        .map(k => html.elem("span", attrs: (data-rookery: "sidenote-ref"), cite(label(k), form: "full")))
        .join(),
    )
  }
  html.elem(
    "span",
    attrs: (class: _c("sidenote"), id: "sn-" + tag, data-rookery: "sidenote"),
    html.elem("span", attrs: (class: _c("sidenote-number"), data-rookery: "sidenote-number"), str(n))
      + [ ]
      + body
      + refs-block,
  )
}

// The block itself, at the end of the idea's body. Empty content when there is
// nothing to list: an idea with no footnotes emits no block and no heading.
#let _fn-block-html(notes, b) = {
  if notes.len() == 0 { return [] }
  if _target() == "html" or _target() == "epub" {
    html.elem(
      "div",
      attrs: (class: _c("footnotes"), data-rookery: "footnotes"),
      html.elem("h4", attrs: (class: _c("footnotes-title"), data-rookery: "footnotes-title"), [Footnotes])
        + html.elem(
          "ol",
          attrs: (class: _c("footnote-list"), data-rookery: "footnote-list"),
          notes
            .enumerate()
            .map(((i, body)) => {
              let tag = str(b) + "-" + str(i + 1)
              html.elem(
                "li",
                attrs: (class: _c("footnote"), id: "fn-" + tag, data-rookery: "footnote"),
                html.elem(
                  "a",
                  attrs: (class: _c("fn-backlink"), href: "#fnref-" + tag, data-rookery: "fn-backlink"),
                  "^",
                )
                  + " "
                  + body,
              )
            })
            .join(),
        ),
    )
  } else {
    // Paged target: no ids and no anchors, neither of which means anything in
    // a PDF. The block still renders, so an idea reads the same everywhere.
    block(strong[Footnotes]) + enum(..notes)
  }
}
