#import "lib.typ": demo, idea, note, vertebra-link
#import "@rookery/core:0.2.1": footnote, ideas-outline, window

// `idea` AND `note` COME FROM `lib.typ`, not from the package, and that is the
// exclusion pattern rather than a style preference: both are bound there with
// `exclude-tags: ("private",)`, and importing the package's own `idea` here
// would silently opt this vertebra out of the project's exclusions.
#show: demo

= Rookery under rheo

A page-level link, written in ordinary prose OUTSIDE any note, because that is
the only thing that produces a page backlink:
#vertebra-link("sub:page")[the nested vertebra].

#idea("root-note", title: [Root note])[
  A note written on the ROOT vertebra, citing @knuth1984 from inside a note.

  #idea("inner-note", title: [Inner note])[
    A note nested inside another note's body — the containment `#ideas-outline`
    nests by, and the case `_flatten` has to keep out of the parent's own body.
  ]

  A window pointing ACROSS vertebrae, at a note written on the nested page:
  #window(<sub-note>)
]

#idea("wide-code", title: [Wide code])[
  A note that pins code-block overflow: the block below is wider than any page.

  ```rust
  let long = "abcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefghij";
  ```
]

// A window selecting notes ACROSS vertebrae by TAG rather than by name — the
// page-level backlink for a tag-selected window is what this pins. `#window(tagged:
// "phd")` here picks up `tag-t-both` (on the `tags` vertebra, a different page
// from this one), so `tag-t-both`'s own minted page must list THIS page in its
// Backlinks, exactly as `#window(<sub-note>)` above already does for a named one.
#window(tagged: "phd")

#note("plain-note", title: [Plain note], created: datetime(year: 2026, month: 5, day: 2))[
  A `#note`, so the registry carries a prepended `note` tag and the heading a
  `idea-tag-note` class.

  Its only citation sits inside a footnote, and the idea's own references
  block still claims a citation from there: the marker renders and the
  references block is emitted alongside it.
  #footnote[A second work, cited from inside the footnote @lamport1994.]

  Two more footnotes with IDENTICAL bodies, on purpose: a naive by-content
  match (`notes.position(n => n == it)`) gives both the SAME number, always
  the first one's — this pair is the regression fixture for numbering by
  position instead. Transcluded into `sub:page` as a `#window`
  (`content/sub/page.typ`), so `check.sh` can assert the same two numbers on
  both this note's own minted page and the window's page.
  #footnote[Repeated note.]#footnote[Repeated note.]
]

// A CLEAN citation, for the group window below — `root-note`'s own
// @knuth1984 is claimed by its nested `inner-note`/`#window(<sub-note>)`
// before it ever reaches a transcluding window's own walk (`_own-cited-keys`
// keeps only what follows the LAST nested claim), so a group pairing it with
// `plain-note` would list Lamport alone. This note nests nothing, so its
// citation survives to be claimed by whatever window shows it.
#idea("knuth-note", title: [Knuth note])[
  A note citing @knuth1984 directly, with no nested note or window of its own
  to claim the citation first.
]

// GROUP `display-bibliography`, honoured on `#window`: `knuth-note` cites
// @knuth1984 and `plain-note` cites @lamport1994 from inside a footnote, so
// one combined References block, after both windows, lists both works —
// neither window renders a block of its own.
#window((<knuth-note>, <plain-note>), display-bibliography: true)

// The syndication beacons, read back on a VERTEBRA. `#metadata` renders no HTML,
// so a beacon is invisible to `check.sh`'s greps unless something puts its
// payload on a page — and rendering it here is also the assertion that the
// beacons `.marrow.typ` emits inside each MINTED page are reachable by a query
// from outside it. MEASURED: this count tracks the number of dated notes exactly
// (1 with one dated note, 2 with two), so cross-document introspection is what
// carries them, not a per-page accident.
//
// NOTHING HERE IMPORTS `@rheo/feeds`, which is the point of the beacon
// protocol: the emitting package and the reading package never see each other.
#context {
  let items = query(<feeds:item>).map(m => m.value).sorted(key: v => v.id)
  html.elem(
    "ul",
    attrs: (class: "demo-beacons"),
    items
      .map(v => html.elem("li", [#v.id | #v.title | #v.page | #v.categories.join(",")]))
      .join(),
  )
  // `updated` as its own list, so the `idea:` rows above keep one shape.
  html.elem(
    "ul",
    attrs: (class: "demo-beacon-updated"),
    items
      .map(v => html.elem("li", [updated:#v.id=#if v.updated == none { "none" } else { v.updated.display("[year]-[month]-[day]") }]))
      .join(),
  )
}

// ---- EXCLUDED AND INVISIBLE TAGS, which only a rheo build can check -------
//
// `demo/pure` proves an excluded note is absent from ONE page's HTML. What needs
// rheo is everything downstream of the registry: `.marrow.typ` mints one page per
// registered note and an `ideas/index.html` listing all of them, and an excluded
// note must be missing from BOTH — no `ideas/private-note.html` at all, and no
// row for it on the index.
// ITS BODY NAMES NO TAG AND NO CLASS, deliberately: `check.sh` asserts that
// certain strings appear NOWHERE in the built tree, and prose explaining which
// strings those are would put them back — MEASURED, an earlier draft of this file
// tripped its own assertions from inside a note body. The explanation lives in
// these comments, which render nothing.
#idea("private-note", title: [Private note], tags: ("private",))[
  PRIVATEBODY — this note is dropped by the build, so it mints no page and takes
  no row on the index.
]

// A note carrying the INVISIBLE tag, plus a visible one, so every assertion is a
// difference between two tags on one note rather than the absence of all of them.
// It survives the build; only the tag's name disappears. The minted page is the
// place that matters most: it renders its note's tags UNCONDITIONALLY, with no
// `display-tags:` argument to gate them, because nothing writes an `#idea` call for
// a page `.marrow.typ` mints.
// Same rule about its body as above: no tag name, no class name, no backticked
// example — only the marker `check.sh` greps for.
#note("secret-note", title: [Secret note], tags: ("secret",), created: datetime(year: 2026, month: 6, day: 1))[
  SECRETBODY — this note survives the build in full. What disappears is one of its
  two tags: the pill, the class and the generated rule for it are all absent, here
  and on its own minted page and on the index row, while its other tag keeps all
  three.
]

// ---- A DERIVED TITLE ON A MINTED PAGE, which no `demo/pure` root can show ---
//
// A note with no `title:` takes the first 60 characters of its body as plain text
// (`_derived-title`, src/pure.typ). `demo/pure` asserts that on a CARD; what needs
// rheo is the minted page, whose `<title>` and `<h1>` come from that derived
// title rather than falling back to the note's SLUG.
//
// Named rather than auto-numbered, so `check.sh` has a stable path to grep. The
// slug is what the fallback WOULD have produced, which is exactly what makes the
// assertion meaningful: `derived-note` vs. the body's opening words.
#idea("derived-note")[
  DERIVEDBODY and this text is what the note's own page must be titled by, rather
  than by its slug, and it runs past sixty characters so the ellipsis shows too.
]

// ---- A CONTENT-DERIVED ID ON A MINTED PAGE, which no `demo/pure` root can
// show either — a minted page is a SECOND rendering of a note's own body, so
// its id has to reach the same string on both renderings, which a
// counter-based ordinal cannot guarantee. A note with NEITHER a name NOR a
// title mints under a body slug plus a content digest instead of a counter,
// and the id printed here, on the vertebra that wrote it, has to be the same
// string as the minted page's own filename.
#idea[CONTENTIDBODY and this is a titleless, unnamed note, so its id comes
  from its own body rather than from a counter.]

#ideas-outline()
