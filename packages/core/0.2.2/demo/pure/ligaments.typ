// LIGAMENTS (rheo's generic dependency-graph protocol,
// docs/contract.md's "Ligaments" in the rheo repository): proves the
// `idea:`/`idea-body:`/`tag:`/`backlinks:`/"ideas" shapes `_idea-ligaments`
// (state.typ) attaches and binds for a registry record.
//
// NOT `#idea` itself. Emission is not in-flow: ANY added per-note element
// next to the hidden anchor, even a content-free dummy `#metadata(..)`, breaks
// Typst's 5-pass
// introspection convergence: first on `demo/notes` (note-style citations),
// then confirmed on a large real site (1767 pages). So emission
// lives in `.marrow.typ`, bundle root, off the FINAL registry — which is
// itself only spliced in by an actual rheo compile, so a plain `typst
// compile` fixture can no longer observe it by writing `#idea[..]` and
// querying afterward.
//
// So this tests `_idea-ligaments` DIRECTLY instead: two hand-built records,
// shaped exactly like `#idea`'s own registry entry (title, label, raw,
// body, created, origin, links, tag-links, tags, display — see idea.typ's
// `rec` literal), fed straight to the one function `.marrow.typ` calls per
// record. This is the real logic, not a second copy of it: marrow.typ's
// own per-record loop is now just `_idea-ligaments(id, rec)`.
//
// NOT COVERED HERE, because testing them needs an actual multi-vertebra
// rheo bundle that this package has no automated way to run and inspect
// (rheo's own ligament harvest is Rust-side only, no CLI dump):
// `.marrow.typ`'s vertebra-level `_page-links()` bind loop and its
// tag-link-expansion match loop (the `idea-body:<id>` bind on a matched
// note). Both were verified by hand against a real rheo compile instead.
//
// Build (HTML only — this fixture asserts on the query results, not on
// output):
//   typst compile --features html --format html --root ../.. ligaments.typ build/ligaments.html

#import "../../src/lib.typ": _idea-ligaments, _reg-final, _reg-merge, _drop-stale-page-ids, _spine-order, _registry-final, _ligament-rec, _ligament-body, _rec-raw, _body-at, _page-links, _label-exists, _window-content, idea, ideas-view, window, idea-body, ideas-outline

// `raw`/`body` deliberately DIFFER — `#idea`'s own `body: _flatten(raw)`
// never produces identical content to its input, but a fixture where both
// happen to read the same would not catch an attach that quietly carried
// `body` instead of `raw`. The `idea-body:` assertion below checks against
// `raw` by value for exactly that reason.
#let etal = (
  title: [Etal],
  label: "etal",
  raw: [Etal body text.],
  body: [Etal body text. (flattened)],
  created: none,
  origin: "page-a",
  links: (),
  tag-links: (),
  tags: (post: none),
  display: (:),
)

#let cites-etal = (
  title: [Cites],
  label: "cites-etal",
  raw: [See Etal.],
  body: [See Etal.],
  created: none,
  origin: "page-b",
  links: ("idea:etal",),
  tag-links: ((tagged: "post", match: "any"),),
  tags: (draft: none),
  display: (:),
)

// No handle to simulate and no registration to run — `_idea-ligaments`
// always passes `page:` explicitly (never `auto`), so these calls need no
// `#context` of their own; only the `query()` below does.
#_idea-ligaments("idea:etal", etal)
#_idea-ligaments("idea:cites-etal", cites-etal)

// The note with NO origin (plain `typst compile`, or a caller that never
// bound `handle:`) emits nothing at all — asserted below by its absence
// from every query, rather than by a separate case.
#_idea-ligaments("idea:no-origin", (..etal, origin: none))

#context {
  let attaches = query(<rheo-ligament:attach>).map(e => e.value)
  let binds = query(<rheo-ligament:bind>).map(e => e.value)
  let by-key(arr, k) = arr.filter(x => x.key == k)

  // `idea:<id>` attach, on the note's OWNING page, carrying an explicit `id`
  // and never the body/raw content.
  let idea-etal = by-key(attaches, "idea:idea:etal")
  assert.eq(idea-etal.len(), 1, message: "expected exactly one idea:idea:etal attach")
  assert.eq(idea-etal.first().page, "page-a")
  assert.eq(idea-etal.first().value.id, "idea:etal")
  assert("body" not in idea-etal.first().value, message: "idea: attach must not carry body")
  assert("raw" not in idea-etal.first().value, message: "idea: attach must not carry raw")

  // The flat `"ideas"` aggregate: every note (with an origin) attaches
  // under it, each on its own owning page — the only way to enumerate
  // every note id in the corpus. `idea:no-origin` must NOT be among them.
  let ideas-agg = by-key(attaches, "ideas")
  assert.eq(ideas-agg.len(), 2, message: "expected one ideas attach per originated note")
  assert.eq(
    ideas-agg.map(x => x.value.id).sorted(),
    ("idea:cites-etal", "idea:etal"),
  )

  // `idea-body:<id>` is its OWN key, separate from `idea:<id>` — a prose-only
  // edit changes this value, not the record `idea:<id>`/`ideas` carry.
  let body-etal = by-key(attaches, "idea-body:idea:etal")
  assert.eq(body-etal.len(), 1)
  assert.eq(
    body-etal.first().value, etal.raw,
    message: "idea-body: must carry raw, not the flattened body",
  )
  // `titleless-bodies` carries titleless notes only; both fixtures are titled.
  assert.eq(by-key(attaches, "titleless-bodies").len(), 0)

  // One `tag:<t>` attach per tag a note carries, valued with the note's id.
  assert.eq(by-key(attaches, "tag:post").len(), 1)
  assert.eq(by-key(attaches, "tag:post").first().value, "idea:etal")
  assert.eq(by-key(attaches, "tag:draft").len(), 1)
  assert.eq(by-key(attaches, "tag:draft").first().value, "idea:cites-etal")

  // `backlinks:<x>` — the forward half of a backlink — attached on the
  // LINKING note's own page (cites-etal, on page-b), valued with the
  // linking note's id.
  let bl = by-key(attaches, "backlinks:idea:etal")
  assert.eq(bl.len(), 1)
  assert.eq(bl.first().page, "page-b")
  assert.eq(bl.first().value, "idea:cites-etal")

  // BINDS, on page-b (cites-etal), which links to etal (over-bound
  // regardless, since `_outbound` cannot cheaply tell a transclusion from
  // a plain link/ref apart) and selects it again via a tag-selector:
  assert.eq(binds.filter(x => x.key == "idea:idea:etal" and x.page == "page-b").len(), 1)
  assert.eq(binds.filter(x => x.key == "idea-body:idea:etal" and x.page == "page-b").len(), 1)
  assert.eq(binds.filter(x => x.key == "tag:post" and x.page == "page-b").len(), 1)

  // Every note's own minted page binds its own backlinks, attributed to
  // its OWNING VERTEBRA — never a minted page's own handle, which is not a
  // member of rheo's `known_handles` (see `.marrow.typ`'s own banner).
  assert.eq(binds.filter(x => x.key == "backlinks:idea:etal" and x.page == "page-a").len(), 1)
  assert.eq(binds.filter(x => x.key == "backlinks:idea:cites-etal" and x.page == "page-b").len(), 1)

  // page-a (etal) has no outbound links or tag-selectors of its own beyond
  // its own backlinks bind just asserted above.
  assert.eq(binds.filter(x => x.page == "page-a").len(), 1)

  // The no-origin note contributes nothing anywhere.
  assert.eq(attaches.filter(x => "idea:no-origin" in repr(x)).len(), 0)
  assert.eq(binds.filter(x => "idea:no-origin" in repr(x)).len(), 0)

  [ligaments: #attaches.len() attach(es), #binds.len() bind(s)]
}

// `ideas-view` (data.typ) — proves it joins `fn`'s rendered content with the
// binds the query implies. Three disjoint ids/tags, one per scenario, so one
// scenario's binds are never mistaken for another's below: `_bind`'s own
// metadata carries only a key and a page, never which caller emitted it, so
// isolating scenarios by key/tag is the only way to tell them apart. Uses
// real `#idea(..)` registrations and `ideas-view`'s own `_reg-final()` query
// path, not the hand-built `_idea-ligaments` records above.
#idea("iv-unfiltered", tags: ("iv-unfiltered-tag",))[IV unfiltered body.]
#idea("iv-tagged", tags: ("iv-filter-tag",))[IV tagged body.]
#idea("iv-nobody", tags: ("iv-nobody-tag",))[IV no-body body.]
// `idea-body`/`ideas-outline` get their own note and tag, disjoint from the
// `ideas-view` scenarios above, for the same reason those are disjoint from
// each other: a shared key would make one scenario's bind indistinguishable
// from another's.
#idea("io-tagged", tags: ("io-filter-tag",))[IO outline body.]
#idea("ib-body")[IB body note.]
// A page showing `wb-outer` owes binds for what the outer note's body refs,
// since those binds otherwise sit on the outer note's own page.
#idea("wb-ref")[WB ref target.]
#idea("wb-outer")[WB outer body names @idea:wb-ref.]

// Each scenario emits its own content as its own top-level `#context` call,
// same shape as `#_idea-ligaments(..)` above — NOT computed inside the one
// `#context` that queries them below. A bind only exists for `query()` once
// its content is actually realized in the document, and realizing it in the
// SAME context invocation that then immediately queries it is one pass
// behind: folding emission and query into one `#context` block
// here made the very first assertion below fail on an early, not-yet-
// converged pass, panicking before Typst's later passes could stabilize.
//
// `body: false` on the unfiltered scenario keeps it from also binding every
// id in the corpus — otherwise it would collide with the `body: false`
// scenario's own absence check below.
// `_ideas-binds` emits nothing without a page handle, which rheo sets per
// vertebra; stand one in.
#state("rheo-handle").update("iv-page")
#context ideas-view(body: false, rows => [Unfiltered marker. <iv-marker-a>])
// `tagged:` narrows to a `tag:<t>` bind, never the aggregate, and still
// binds the surviving row's body under the default `body: true`.
#context ideas-view(tagged: "iv-filter-tag", rows => [Tagged marker. <iv-marker-b>])
// `body: false` on a tagged query binds no `idea-body:` key at all.
#context ideas-view(tagged: "iv-nobody-tag", body: false, rows => [No-body marker.])
// `idea-body`/`ideas-outline` scenarios, same note/tag as above and same
// top-level-call discipline: emission and query in one `#context` is one
// pass behind.
#context idea-body("ib-body")
#context window("wb-outer")
#context ideas-outline(tagged: "io-filter-tag")

#context {
  let binds = query(<rheo-ligament:bind>).map(e => e.value)
  assert.eq(
    binds.filter(b => b.key == "ideas").len(), 1,
    message: "unfiltered ideas-view must bind the aggregate ideas key exactly once",
  )
  assert.eq(
    binds.filter(b => b.key == "tag:iv-filter-tag").len(), 1,
    message: "tagged ideas-view must bind tag:<t>",
  )
  assert.eq(
    binds.filter(b => b.key == "idea-body:idea:iv-tagged").len(), 1,
    message: "a tagged query with body: true must bind the surviving row's own body",
  )
  assert.eq(
    binds.filter(b => b.key == "idea-body:idea:iv-nobody").len(), 0,
    message: "body: false must bind no idea-body key at all",
  )
  assert(
    binds.any(b => b.key == "idea:idea:iv-nobody"),
    message: "a query binds each returned row's record, body or not",
  )
  assert(
    binds.any(b => b.key == "idea-body:idea:ib-body"),
    message: "#idea-body must bind the note's own idea-body: key",
  )
  assert(
    binds.any(b => b.key == "idea:idea:wb-ref"),
    message: "#window must bind the notes its transcluded body refs",
  )
  assert(
    binds.any(b => b.key == "tag:io-filter-tag"),
    message: "#ideas-outline(tagged:) must bind the tag: key it filters on",
  )

  // `fn`'s own content is actually present in the realized document, not
  // just computed and discarded — the same trap the LIGAMENTS banner above
  // `_ideas-binds` warns about for a dropped `_bind` call.
  assert.eq(query(<iv-marker-a>).len(), 1, message: "ideas-view's return must carry fn's own content")
  assert.eq(query(<iv-marker-b>).len(), 1, message: "ideas-view's return must carry fn's own content")

  [ideas-view tests: OK]
}

// ---- THE READ SIDE: `_reg-final()` / `_reg-merge()` (src/state.typ) -------
//
// Everything above is the WRITE side. Below proves `_reg-final()` and the
// small helpers it is built from — the functions every real reader in this
// package calls, built atop `_registry-final()` (see `rg --hidden
// --no-ignore -c '_registry-final\(\)' src/state.typ`), which reads every
// note's `<rookery-rec>` back in one query-and-loop rather than resolving a
// per-note state.
//
// `_reg-final()` ITSELF takes no argument — every production call site
// (window.typ, data.typ, outline.typ, transclusion.typ, idea.typ,
// hyperlink.typ, permalink.typ, .marrow.typ) calls it bare, reading the real
// `sys.inputs.rheo-ligaments`. `_reg-merge(ligaments)` is the pure merge
// logic underneath it, taking an already-resolved ligaments value directly —
// a NATIVE Typst dictionary, never through `--input` (rejected outright for
// `rheo-ligaments`, and `--input` is strings-only regardless — see
// state.typ's own banner above `_ligaments`) and never round-tripped through
// `json.encode`/`json(bytes(..))` — a hand-built value matching the shape
// `_reg-merge` expects, standing in for what a real `rheo watch` harvest
// would otherwise feed through `sys.inputs`.
#idea("a", title: [Fresh A])[Fresh A body, registered live in THIS compile.]
// A real anchor for `idea:ligament-note`, purely so this fixture's own
// `_permalink`/`_resolve-dest` (which fall back to `label(id)` with no rheo
// context) have a label to resolve — `_window-content` is called directly,
// further down, with a DIFFERENT, hand-built ligament-style record and body
// for this same id, which is what actually exercises the heading/label
// collision when a transcluded body defines its own label matching a live
// one.
#idea("ligament-note")[Placeholder.]

// A REAL `#window` nested inside a ligament-sourced `raw`, proving `_body-at`
// re-`_flatten`s at whatever depth it is asked for now that `raw` ships
// through ligaments — rather than, as before this change, returning the
// SAME flattened body at any depth because ligaments never carried `raw` at
// all. `win-nested-target` is a live idea so the nested `#window` has a real
// record to resolve; `nested-host` is never itself live-registered, only
// reconstructed by `_reg-merge` from a hand-built `idea-body:` attach, the
// same way `idea:b` is below.
// The marker is a `metadata` beacon because a copy keeps only those labels.
#idea("win-nested-target")[Target prose. #metadata(none) <nested-target-marker>]

#let nested-host-ligaments = (
  attaches: (
    ideas: (
      (page: "other-vertebra", value: (
        title: [Nested Host],
        label: "nested-host",
        created: none,
        origin: "other-vertebra",
        links: (),
        tags: (:),
        tag-links: (),
        display: (:),
        id: "idea:nested-host",
      )),
    ),
    "idea-body:idea:nested-host": (
      (page: "other-vertebra", value: [Outer prose. #window("win-nested-target")]),
    ),
  ),
)

// Displayed here, OUTSIDE the assertion `#context` below, for the reason
// `ideas-view`'s own scenarios already carry a banner for: querying what a
// statement just realized, in the SAME `#context` pass that realizes it,
// sees a not-yet-converged result. `<nested-target-marker>`
// is asserted on, by count, once both depths below have had a chance to
// converge.
#context {
  let nested-host-rec = _reg-merge(nested-host-ligaments).at("idea:nested-host")
  // depth 1: collapses to a link — the target's body is never embedded.
  _body-at("idea:nested-host", nested-host-rec, depth: 1)
  // depth 3: budget to spare — the target's body (and its marker) is
  // embedded in full.
  _body-at("idea:nested-host", nested-host-rec, depth: 3)
}

#context {
  // (a) EQUIVALENCE: ligaments supplied but describing no notes at all must
  // leave an ordinary build completely unaffected — the branch every
  // existing full build takes, now reached via an explicit (rather than
  // absent) ligaments value instead of `sys.inputs`' real absence.
  let reg-no-ligaments = _reg-final()
  // No `rheo-ligaments` input at all (as this fixture compiles) means
  // `_lig-built().recs` (state.typ) is `none`, so `_reg-final()` must fall straight
  // back to the live registry with nothing merged in.
  assert.eq(
    reg-no-ligaments, _registry-final(),
    message: "with no rheo-ligaments input, _reg-final() must equal _registry-final()",
  )
  let reg-empty-ligaments = _reg-merge((attaches: (ideas: ())))
  assert.eq(
    reg-empty-ligaments,
    reg-no-ligaments,
    message: "ligaments supplied but empty must equal the no-ligaments registry",
  )

  // (b) MERGE, NOT SWAP: a ligament set describing a STALE "a" (this
  // compile's own vertebra just re-registered it, fresher) plus a
  // ligament-ONLY "b" (a note whose vertebra did not run this pass at all).
  // `_reg-final()` must return the LIVE "a" and the ligament "b" — never only
  // one of the two, and never the stale ligament "a".
  let stale-a = (
    title: [Stale A — from a compile before this one],
    label: "a",
    created: none,
    origin: "other-vertebra",
    links: (),
    tags: (:),
    tag-links: (),
    display: (:),
    id: "idea:a",
  )
  let ligament-b = (
    title: [B, known only to ligaments],
    label: "b",
    created: none,
    origin: "other-vertebra",
    links: (),
    tags: (post: none),
    tag-links: (),
    display: (:),
    id: "idea:b",
  )
  let ligaments = (
    attaches: (
      ideas: (
        (page: "other-vertebra", value: stale-a),
        (page: "other-vertebra", value: ligament-b),
      ),
      "idea-body:idea:b": ((page: "other-vertebra", value: [B's raw prose.]),),
    ),
  )
  // A fed id on the current page that the live registry lacks was deleted
  // there: the page filter drops it, and only for that page's own handle.
  let gone-fed = ligaments
  gone-fed.attaches.ideas.push((page: "cur-page", value: (..ligament-b, id: "gone")))
  let gone-merged = _reg-merge(gone-fed)
  let live-now = _registry-final()
  assert("gone" in gone-merged, message: "fixture: the fed `gone` entry must merge in")
  assert(
    "gone" not in _drop-stale-page-ids(gone-merged, (cur-page: ("gone",)), "cur-page", live-now),
    message: "a fed id absent from the live registry must be dropped for its own page",
  )
  assert(
    "gone" in _drop-stale-page-ids(gone-merged, (cur-page: ("gone",)), "other-page", live-now),
    message: "another page's handle must not filter it",
  )
  assert(
    "gone" in _drop-stale-page-ids(gone-merged, (cur-page: ("gone",)), none, live-now),
    message: "no handle (marrow) filters nothing",
  )
  // Spine order, not feed order: the feed lists page `z` before page `m`
  // (rheo sorts its pages by handle), the spine puts `m` first. The live note
  // on `r` keeps its spine slot; the originless live note and a fed id under
  // no spine handle trail, live before fed.
  assert.eq(
    _spine-order(
      (("r1", "r"), ("marrow-note", none)),
      ("z1", "z2", "m1", "stray"),
      (z: ("z1", "z2"), m: ("m1",), elsewhere: ("stray",)),
      ("m", "r", "z"),
    ),
    ("m1", "r1", "z1", "z2", "marrow-note", "stray"),
    message: "merged ids must follow the spine, not the feed's page order",
  )
  let merged = _reg-merge(ligaments)
  assert(
    merged.at("idea:a").title == [Fresh A],
    message: "the LIVE idea:a must win over a same-id ligament entry, not the stale ligament title",
  )
  assert("idea:b" in merged, message: "a ligament-only note must be present in the merge")
  assert.eq(merged.at("idea:b").title, [B, known only to ligaments])
  // `_ligament-rec` strips the `id` field `_idea-ligaments`'s `lig-rec` added
  // for `"ideas"` enumeration — a reconstructed record must not be tellable
  // apart from a live one by key set alone, except that it now carries
  // `raw` (folded in from the SEPARATE `idea-body:<id>` attach) where a live
  // record would too.
  assert("id" not in merged.at("idea:b"), message: "_ligament-rec must strip the id field back out")
  assert.eq(
    merged.at("idea:b").raw, [B's raw prose.],
    message: "_ligament-rec must fold the idea-body: attach back in as raw",
  )
  // No cached `body`: deriving the flattened form needs `_flatten`
  // (transclusion.typ), which state.typ cannot import — see `_ligament-rec`'s
  // own banner. A caller that needs it flattens `raw` itself (`_body-at`,
  // below).
  assert("body" not in merged.at("idea:b"))

  // `_ligament-body` — fetches the SAME raw value, on its own.
  assert.eq(_ligament-body("idea:b", override: ligaments), [B's raw prose.])
  assert.eq(
    _ligament-body("idea:nowhere", override: ligaments),
    none,
    message: "a key ligaments carry nothing under must answer none, not panic or ()",
  )

  // `_rec-raw` — a record carrying `raw` returns it untouched; one without
  // falls through to its own `idea-body:` attach (absent in this fixture).
  assert.eq(_rec-raw("idea:x", (title: [X], raw: [X body.])), [X body.])
  assert.eq(_rec-raw("idea:nowhere", (title: [N])), none)

  // A LIVE record (body/raw both present, from `#idea` above) is completely
  // unaffected by any of this.
  let live-a = reg-no-ligaments.at("idea:a")
  assert.eq(_body-at("idea:a", live-a, depth: 1), live-a.body)

  // `_body-at` at two different depths over a ligament-sourced `raw`
  // containing a nested `#window`, displayed above: `win-nested-target`'s
  // own direct `#idea(..)` rendering puts the marker in the document once;
  // the depth-1 display adds no more (link only); the depth-3 display adds
  // exactly one more (the window actually expanded). Two, not one or
  // three, is the only count consistent with the two depths differing.
  assert.eq(
    query(<nested-target-marker>).len(), 2,
    message: "a nested window inside a ligament-sourced raw must expand only at a depth that allows it",
  )

  // `_page-links()`: on a narrowed compile the live beacon/mark
  // queries see only THIS pass's own vertebra, so a page-level outbound edge
  // from any other vertebra has to come from that vertebra's own
  // `page-links` attach instead. No live window/beacon exists in this
  // plain-compile fixture at all, so every edge below is necessarily
  // ligament-sourced — proving the branch runs, not that it coexists with a
  // live edge (that coexistence is exercised end-to-end only by a real rheo
  // watch session, same caveat this file's WRITE-side tests already carry
  // for `.marrow.typ`'s own page-links attach/bind loop). A
  // `backlinks:<x>` hit is a NOTE-level edge and must no longer count as a
  // page link: `linking-vertebra-2` links `idea:a` only from inside a note.
  let backlink-ligaments = (
    attaches: (
      ideas: ((page: "other-vertebra", value: stale-a),),
      "page-links": ((page: "linking-vertebra-1", value: ("idea:a",)),),
      "backlinks:idea:a": (
        (page: "linking-vertebra-2", value: "idea:elsewhere-too"),
      ),
    ),
  )
  let links = _page-links(ligaments: backlink-ligaments)
  assert("idea:a" in links.at("linking-vertebra-1", default: ()))
  assert("linking-vertebra-2" not in links)

  // `_label-exists` — the safe existence test hyperlink.typ's href
  // resolution is built on: `query(label(..))` for a label genuinely present
  // in THIS compile, and no panic for one absent, unlike touching
  // `it.element` or laying out `link(label(..))` directly.
  assert(_label-exists("idea:a"), message: "idea:a's own hidden anchor exists in this compile")
  assert(
    not _label-exists("idea:nothing-minted-this-label-anywhere"),
    message: "a label nothing in this compile carries must answer false, not panic",
  )

  // (c) A TRANSCLUDED BODY CARRYING ITS OWN HEADING AND LABEL — a hand-built
  // body passed straight to `_window-content` (not reconstructed via
  // `_reg-merge`, so `raw`/`body` are beside the point here) — rendered
  // exactly as a real `#window` on a ligament-only note
  // would — alongside ANOTHER heading alias sharing the same label name, to
  // provoke the heading/label collision directly rather than assume its
  // behavior. REPORTED, not asserted: see the paragraph following this
  // block for what was actually observed.
  let collide-rec = (
    title: [Ligament Note With A Heading],
    label: "ligament-note",
    created: none,
    origin: "other-vertebra",
    links: (),
    tags: (:),
    tag-links: (),
    display: (:),
  )
  let collide-body = [
    = Nested Heading <dup-heading-label>
    Prose transcluded from a vertebra that did not run this pass.
  ]
  _window-content("idea:ligament-note", collide-rec, collide-body, false, (:))

  [read-side ligament tests: OK]
}

// A second, real heading sharing the SAME label name as the transcluded
// one above — set up to observe Typst's actual behavior on the collision
// rather than assume it.
//
// OBSERVED (compile this file with `typst compile --features html --format
// html --root ../.. ligaments.typ /dev/null` to reproduce): the compile
// completes cleanly. Typst permits two elements to share one label text —
// it is only a `@ref`/`link(label(..))` TO that label that becomes
// ambiguous ("label occurs multiple times"), and this fixture never
// references `<dup-heading-label>` by name. Nothing here misnumbers either:
// the transcluded heading renders as its own, independent `<h1>`/heading
// element, carrying no shared counter with the page's own headings — this
// package's own heading numbering (where it has any, on the paged target)
// is per-idea, not a single document-wide sequence, so a reconstructed body
// from an unvisited vertebra introducing a heading does not perturb the
// hosting page's own. The one untested edge, flagged rather than silently
// assumed clean: an actual `@dup-heading-label` reference written somewhere
// in the hosting page's own prose WOULD panic "label occurs multiple
// times, which Typst cannot resolve" — the same ambiguity two ordinary,
// non-transcluded headings sharing a label would already cause with no
// ligaments involved at all, so this is an existing Typst constraint, not a
// new failure mode introduced by transclusion from ligaments.
= Nested Heading <dup-heading-label>
