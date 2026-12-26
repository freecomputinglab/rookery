// Transclusion: the edge markers that bracket a transcluded body, the content a
// window renders, `_flatten` and `_body-at`.
//
// This is the machinery `#window` and `#idea-body` are thin public faces over,
// and it is where the recursion budget is spent — `_flatten`'s own comments
// carry what each depth costs.

#import "base.typ": *
#import "state.typ": *
#import "theme.typ": *
#import "urls.typ": *
#import "permalink.typ": *
#import "hyperlink.typ": *
#import "bib.typ": *

// A link that sits DIRECTLY in a page — in its prose, or a page-level `#window`
// — is a backlink from that page. A link inside a note is a backlink from the
// note, and must not also be counted for the page or for any note enclosing
// it. So the question is only ever "how deep am I", and these two invisible
// markers answer it: `#idea` brackets its rendered body with them, `#window`
// brackets each note it transcludes, and `_page-links` walks the document in
// order keeping a depth count. Depth 0 is the page itself.
//
// Bracketing `#window` is what makes a TRANSCLUDED body behave: a note shown on
// five pages renders its links on all five, and without the brackets each of
// those pages would look like it linked directly to whatever the note links
// to. Inside the brackets they are at depth 1 and belong to the note.
//
// Rejected: `show metadata: none` inside `_flatten`,
// to strip a stored body's markers instead of nesting them. A
// metadata element hidden by a show rule is still returned by `query`, so it
// strips nothing that matters and the duplicates survive.
//
// Defined BEFORE `_flatten`: its IK rule brackets a reconstructed nested
// header+box itself now, so it needs `_bracket` in scope at definition time.
//
// `container` (IK or WK) rides along on top of `edge` ("open"/"close") so a
// reader of the marker (currently just `#ideas-outline`) can tell an IDEA's
// own bracket apart from a WINDOW's — `_page-links`/`_outbound` don't care
// which, only "how deep", so this is purely additive: an extra key on the
// same dict, ignored by every existing reader.
//
// Carries `<rookery-edge>` so `_ideas-outline-data` can query the edges
// directly instead of fetching every `metadata` element in the bundle; the
// label is shared by every edge because nothing ever `ref`s one.
#let _edge(edge, container) = [#metadata((rookery-edge: edge, rookery-container: container))<rookery-edge>]
#let _bracket(body, container) = _edge("open", container) + body + _edge("close", container)

// ONE rendering of ONE window — summary row, disclosure, body — shared by
// `#window` itself and by `_flatten`'s WK rule when `depth` lets it expand a
// nested window instead of collapsing it. Shared so the two cannot drift: an
// expanded nested window must be indistinguishable from the same `#window`
// written at the top level, or `depth:` would introduce a second, lesser
// rendering of the same thing.
//
// Takes `shown` already truncated (the caller owns `limit:`) and emits NO
// `figure`/`_bracket` wrapper — the two callers wrap differently. `#window`
// needs the `figure(kind: WK)` so an enclosing `_flatten` can find and
// collapse it; the expansion deliberately emits no such figure, since it has
// already been claimed.
//
// `folded` sets only the INITIAL disclosure state — `false` (the default)
// renders `<details open>`, `true` renders it closed. It is not a second
// layout: a folded window and an unfolded one are the same block, so a reader
// who opens one sees exactly what a `#window` beside it already shows.
// `limit:` is therefore meaningful in both (it truncates the body that folding
// hides) and the two are orthogonal.
//
// CLICK BUDGET (HTML/EPUB), modelled on Forester (www.forester-notes.org)'s
// `<details>`/`<summary>` rendering of a transcluded tree:
//
//   - clicking ANYWHERE in the summary — title, date, the whitespace between
//     them — folds or unfolds, and does nothing else;
//   - clicking the `[idea:etal]` permalink, and only that, opens the note's
//     own page.
//
// So the transcluded body is NOT a link: an outer `<a>` around it is invalid
// the moment the body contains its own link (browsers and typst's HTML
// export both truncate the outer anchor where the inner one starts and never
// resume it, so only "the first bit" stays clickable).
//
// The disclosure is native `<details>`/`<summary>`, since this package ships
// no JS. An `<a>` INSIDE `<summary>` does not break the toggle — only an
// `<a>` around the whole summary does — so the permalink navigates on its
// own click while the summary keeps the rest.
//
// `display.date` is OFF by default, same as `#idea`'s own — a date is always
// RESOLVED and stored on the note's registry record regardless, so passing
// `display.date: true` here can surface it even for a note whose own `#idea`
// call left it hidden; the two are independent per call site, not one shared
// setting.
//
// `display` is the dictionary `#window` (or `_flatten`'s WK rule) already
// produced — this function reads its six keys (`date`, `tags`, `frame`,
// `name`, `label`, `background`) and ignores the other three, which ride along
// unused.
//
// Must be called from inside a `context` block: `_permalink` reads the page
// handle and the prefix state, and `_display-final` reads document-wide
// state. Both callers already are.
//
// `refs: false` omits this window's own References block entirely. `#window`
// passes it when a GROUP call resolved `display-bibliography` to a concrete
// `true`/`false` — the whole selection then gets one combined block after the
// last window instead of one per window, and this flag is what keeps the
// per-window block from also rendering. `_flatten`'s WK rule never passes it,
// so a nested/expanded window keeps its own block regardless of what the
// enclosing group decided — the group setting is a `#window` call-site
// concern, not an expansion one.
#let _window-content(id, rec, shown, folded, display, foldable: true, reserve-title: true, windows-claim: false, rest: none, refs: true, relation: none) = {
  // Resolves `auto` against document-wide state — covers both `#window`
  // leaving a key unset and a WK marker from an older rookery version,
  // which carries no `display` key at all (`_flatten`'s WK rule passes
  // `(:)` for one): `_display-final` treats a missing key the same as
  // `auto`.
  let display = _display-final(display, ("date", "tags", "frame", "name", "label", "background"))
  // `created`, matching `#idea`'s own hat. A hand-maintained `updated:` field
  // would be a second date that can contradict the note's actual history, so
  // core carries none: `@rookery/timeline` stores a dated log and derives
  // last-touched from it. A project wanting that in a window hat passes it,
  // or reads `updated-of(row)` there.
  let date = if display.date and rec.created != none {
    rec.created.display("[year]-[month]-[day]")
  } else { none }

  // THE NAME THIS WINDOW SHOWS, hoisted above the target branch because BOTH
  // arms need it — bound only inside the HTML arm it was out of scope in the
  // paged one, which `demo/pure/paged.typ` catches.
  //
  // A `#window` is normally a REFERENCE to another note, and `folded: true`
  // (the common case, and what every index built out of windows uses) shows
  // the summary ALONE with no body under it — so it needs a name, which is
  // exactly the situation a derived name is for. Unfolded, a derived label
  // does sit above the body it came from and prints it twice; accepted here,
  // since the alternative is an unnamed disclosure control nobody can
  // recognise or click with intent. `.at` with a default, so a record
  // written by an older rookery in the same document degrades to no name
  // rather than panicking.
  //
  // `display.label: false` PICKS THE OTHER FIELD instead (see `#idea`'s
  // title-vs-label banner in idea.typ): `label` is the derived name — the
  // authored title where there is one, else the body's own first sixty
  // characters — and `title` is only ever the AUTHORED one, `none` on a note
  // nobody titled. Wanted where a window is a RENDERING rather than a
  // reference — a slipshow's slide — where the derived label would repeat
  // the body's own first line; the cost is a titleless slide's summary going
  // empty. `label` is a str, `title` is content, and both arms below take
  // either without conversion.
  //
  // `_rec-label` RESOLVES A REFERENCE IN THE TITLE, which is why the registry
  // is read here rather than the record's own `label` field taken as final:
  // a note titled [Meeting with #ref(<idea:x>)] has a registration-time
  // label of "Meeting with " and nothing more, computed before there was a
  // registry to resolve against.
  let name = if display.label {
    // LIGAMENTS: `_ref-text-live` reads `_reg-final()` — the title being
    // resolved may reference a note belonging to a vertebra that did not run
    // this pass.
    _rec-label(rec, _ref-text-live)
  } else {
    rec.at("title", default: none)
  }

  // A WINDOW WEARS THE NOTE'S OWN VISIBLE TAGS, the same set and the same
  // filter `#idea`'s card uses (`_visible-tags`, state.typ) — an invisible
  // tag leaves no trace on a card, so it leaves none on the window that
  // shows the same note either. `_c("tag-" + l)` through the stem helper,
  // never a hardcoded `idea-tag-`, so a project's configured class prefix
  // still reaches the window.
  let visible = _visible-tags(rec.at("tags", default: (:)).keys())

  if _target() == "html" or _target() == "epub" {
    // The id leads the summary as the window's own top rule, so a titleless
    // note needs no special case: the tab is there either way, and the title
    // span is simply absent beneath it. `#idea`'s own heading does the same.
    let title-span = if name == none { [] } else {
      html.elem("span", attrs: (class: _c("window-title"), data-rookery: "window-title"), name)
    }
    // The tab stays INSIDE the `<summary>`, as its first child. Moving it into
    // the `<details>` body would hide the id whenever the window is folded, and
    // it has to be visible and clickable in both states.
    //
    // THE DATE GOES IN THE TAB, not beside the title as a third item in this
    // row: a date is the same object on a card and on a window, so it wears
    // the same class in the same place, and the summary row stays a tab plus
    // a title.
    // `div` rather than `summary` when nothing can toggle: a `<summary>` outside
    // a `<details>` is not a control, and leaving the tag behind would promise a
    // click that does nothing. THE ROLE IS UNCHANGED either way, so every
    // `[data-rookery="window-summary"]` rule in core.css still dresses this row.
    //
    // `data-rookery-no-title-reserve` only when `reserve-title` is off, exactly
    // as `data-rookery-bare` is emitted only when the frame is off: an attribute
    // present with a falsy VALUE would still match the `:not([...])` gate in
    // core.css and switch the reservation off for everyone.
    let summary = html.elem(
      if foldable { "summary" } else { "div" },
      attrs: (class: _c("window-summary"), data-rookery: "window-summary")
        + (if reserve-title { (:) } else { ("data-rookery-no-title-reserve": "none") }),
      _permalink-tab(
        id,
        // Flat tags only, matching `#idea`'s own hat: a valued tag's name alone
        // says nothing useful in a pill, so `display.tags` shows the plain ones.
        tags: if display.tags {
          rec.at("tags", default: (:)).pairs().filter(((_, v)) => v == none).map(((k, _)) => k)
        } else { () },
        date: date,
        display-name: display.name,
        relation: relation,
      ) + title-span,
    )
    // `open` is a BOOLEAN html attribute: present means present and there is no
    // value meaning closed, so the attrs dictionary itself has to differ
    // between the two states. `open: "false"` would read as open.
    //
    // A NON-FOLDABLE WINDOW KEEPS `open`, on a `div`, and that is load-bearing
    // rather than tidy: three rules in core.css key the FOLDED look off
    // `[data-rookery="window-details"]:not([open])`, and a bare `div` matches
    // that selector. Carrying `open` puts it on the unfolded side of every one
    // of them, which is what a window with no disclosure is. `folded` is
    // therefore inert here — the same inertness it already has on the `unfurl: 0`
    // link path and in the paged branch below.
    let d-attrs = if folded and foldable {
      (class: _c("window-details"), data-rookery: "window-details")
    } else {
      (class: _c("window-details"), data-rookery: "window-details", open: "open")
    }
    // `_footnoted(shown)`, not `shown`: a transcluded body carries the origin
    // note's footnote markers, and without a rule of its own here they would be
    // claimed by whatever idea box encloses THIS window and numbered against a
    // block that does not list them — dangling anchors, as happens with a
    // `#window` written inside another note's body. Installing the same wrapper
    // `#idea` uses gives the window its own block and its own numbering, and
    // being nested it wins over the enclosing rule.
    //
    // References go in the window's own body too, for the same reason its
    // footnotes do: a transcluded body carries the origin note's citations, a
    // citation link is a same-page fragment, and a window on page B therefore
    // needs its target on page B. Without a block of its own the citations
    // would be claimed by whatever bibliography follows on the host page —
    // an enclosing idea's list, or a sweep block belonging to no one.
    //
    // Cross-page citation links to the note's own minted page are REJECTED:
    // redirecting one means de-registering it, and Typst renders a
    // de-registered citation as nothing, so the package would have to format
    // the marker itself — reimplementing Typst's own bibliography.
    //
    // Both take `shown`, not the untruncated body — the caller already applied
    // `limit:`, and a window must not list a footnote or a citation whose
    // reference it truncated away. Both blocks sit INSIDE
    // `.idea-window-body`, so they fold away with the window.
    // The tag classes and `data-rookery-tags` go on THIS wrapper only — one
    // element per note, matching how a card (`idea.typ`) carries them once —
    // not on the summary or the body nested inside it.
    let win-cls = (_c("window"),) + visible.map(l => _c("tag-" + l))
    html.elem(
      "div",
      // `data-rookery-bare`/`data-rookery-static`/`data-rookery-no-bg` only
      // when frame/foldable/background are off respectively, for the reason
      // stated above (`reserve-title`): a falsy VALUE still matches the
      // selector. `data-rookery-static` is what core.css keys the pointer
      // cursor off, `data-rookery-no-bg` the tint.
      // A transclusion is indexed on its own note's page, not the embedding
      // one, so Pagefind ignores the window's contents.
      attrs: _themed(
        (class: win-cls.join(" "), data-rookery: "window")
          + (if display.frame { (:) } else { ("data-rookery-bare": "bare") })
          + (if foldable { (:) } else { ("data-rookery-static": "static") })
          + (if display.background { (:) } else { ("data-rookery-no-bg": "none") })
          + _tags-attr(visible)
          + ("data-pagefind-ignore": "all"),
      ),
      // A truncated window nests a SECOND `<details>` inside its body: the
      // shown blocks sit in that inner `<summary>`, so clicking anywhere in
      // them — not only the ellipsis — unfurls the rest in place.
      //
      // The summary carries PLAIN `shown`, not `_footnoted(shown)`, and the
      // body footnotes `shown + rest` together in ONE call rather than
      // `shown` and `rest` each through their own: `_footnoted` numbers from
      // 1 within whatever it is given and closes its own footnote list at
      // the end of it, so two separate calls over one body's two halves
      // restart the count at the split and print two footnote lists instead
      // of one: seen with a two-footnote fixture, one footnote in each half.
      // A footnote inside `shown` therefore renders twice, once as a bare
      // reference in the summary (nothing claims its `<rkfn>` there, so
      // Typst's own document-wide footnote mechanism picks it up) and once
      // correctly inside the numbered list below — the cost of one
      // consistent numbering rather than two inconsistent ones. Citations
      // share the same reasoning: one `_refs-block` over `shown + rest`.
      //
      // THE TWO HALVES ARE REJOINED WITH A `parbreak`, for the reason
      // `_truncate-split` joins the blocks WITHIN each half with one: the
      // split dropped the separator that stood between the last shown block
      // and the first hidden one, and Typst's HTML export decides paragraphs
      // by the `parbreak`s it finds. On a real site, with a
      // two-paragraph note behind `limit: 1`: the opened body came out as
      // `…like any other in the rookery.A second paragraph…`, one run with
      // no break and no `<p>` wrappers at all.
      html.elem(if foldable { "details" } else { "div" }, attrs: d-attrs,
        summary + html.elem("div", attrs: (class: _c("window-body"), data-rookery: "window-body"),
          if rest == none {
            _footnoted(shown) + if refs { _refs-block(_own-cited-keys(shown, windows-claim: windows-claim)) } else { [] }
          } else {
            html.elem("details", attrs: (class: _c("window-more"), data-rookery: "window-more"),
              html.elem(
                "summary",
                attrs: (class: _c("window-more-summary"), data-rookery: "window-more-summary"),
                shown
                  + html.elem("span", attrs: (class: _c("window-ellipsis"), data-rookery: "window-ellipsis"), [ … ]),
              )
                + _footnoted(shown + parbreak() + rest)
                + if refs { _refs-block(_own-cited-keys(shown + parbreak() + rest, windows-claim: windows-claim)) } else { [] },
            )
          })))
  } else {
    // No disclosure in a paged target — nothing to click, so a fold that
    // could not be opened would just hide the body: `folded` is ignored
    // here and the body always shows. The head still renders and the
    // permalink is still the only link, so both targets read the same.
    let head = {
      // The label, as the HTML arm above — a paged window summary names its note
      // for the same reason.
      if name != none { strong(name); [ ] }
      _permalink-paged(id)
      if date != none { [ ]; text(gray, date) }
    }
    // `align(start)` because `#window` puts this inside a `figure`, and a
    // Typst figure CENTRES its body — see the note on `#idea`'s own paged
    // branch, which this shares the defect and the fix with.
    //
    // `rest` is never rendered here — there is nothing to click it open with
    // — so `shown` grows the same grey ellipsis `_truncate` bakes in on its
    // own, and a paged window's rendering matches a window with no `rest` to
    // speak of.
    let ellipsis = if rest == none { [] } else { [#text(gray)[ ... ]] }
    let own-refs = if refs { _refs-block(_own-cited-keys(shown, windows-claim: windows-claim)) } else { [] }
    align(start, block[#head#parbreak()#_footnoted(shown)#ellipsis#own-refs])
  }
}

// `depth` is the nested-window budget described at `_window-depth`: how many
// further levels of `#window` the returned content may unfurl before falling
// back to the collapsed permalink. It is a CLOSURE-CAPTURED CONSTANT, not
// state, and that is the whole termination argument — each expansion below
// recurses with `depth - 1` baked into a fresh scope, so a self-window or an
// A-windows-B/B-windows-A cycle bottoms out at 0 rather than re-expanding
// forever. A `state` depth counter cannot replace this: a self-window still
// hits the nesting cap before its timeline converges.
//
// The second half of the termination argument: when both an outer
// `_flatten(.., depth: n)` scope and an inner `_flatten(.., depth: n-1)` scope
// carry a rule for the same selector, the INNER one wins and the outer does
// NOT re-fire on content the inner already claimed (verified with a two-level
// `show figure.where(kind: K)` reproduction). Since every expansion below
// wraps its body in a fresh `_flatten` scope — including at `depth: 1`,
// where the rule collapses — every generated WK figure is always claimed by
// a strictly smaller budget.
//
// `depth` here is the budget of the note whose body this IS, so a window found
// in it may only unfurl when there is a level left over for it: hence `depth >
// 1` throughout, and `depth: 1` (the default, and what registration flattens a
// body at) is the collapse. See the scale at `_window-depth`.
//
// `labelled`'s own discriminator: the `kind` a marker figure carries so
// `_strip-labelled` can find and drop exactly the figures `labelled` built,
// and nothing an author placed by any other means.
#let _LK-labelled = "rheo-labelled"

// The way to put a referenceable label inside an idea body. A plain
// `<label>` written straight into a body breaks the moment that body is
// placed twice in one compile (the minted page, a `#window`) — Typst then
// reports the label as occurring multiple times, because `_flatten` is what
// places every copy but the canonical one, and a label cannot tell those
// copies apart on its own.
//
// `labelled` does NOT decide this the way `_window-depth` or the WK/IK show
// rules do — reading a `context`-held signal at the position the label
// would attach — because THAT decision feeds straight into whether a
// referenceable label exists at all, and a reference resolving across a
// mint boundary already needs several of Typst's own introspection passes
// to settle; stacking a second introspective decision on top of it is what
// the demo under `demo/rheo` actually measures does not always converge
// within Typst's own fixed attempt budget (`MAX_ITERS = 5`,
// typst-library/src/introspection/convergence.rs — the same ceiling
// `outline.typ`'s own banner on `_page-outbound` names for the same
// reason). `_promote-cites`/`_number-footnotes` (bib.typ, pure.typ) sidestep
// exactly this by rewriting the CONTENT TREE once, at construction time,
// rather than asking a `context` question at layout time — `labelled`
// follows that same, already-proven approach instead.
//
// So `labelled` always emits `it` immediately followed by an invisible
// marker figure (kind `_LK-labelled`, hidden by a LOCALLY scoped `show`,
// same trick as `#idea`'s own hidden anchor in `idea.typ`) carrying the
// real label. That marker survives into whatever `body` `#idea` places
// directly — the canonical site, which never goes through `_flatten` — so
// the canonical placement keeps its label with no further work. Every
// COPY does go through `_flatten`, which now rewrites its `body` with
// `_strip-labelled` before placing it: a plain, deterministic tree walk
// (modelled on `_promote-cites`) that finds this exact marker and removes
// it, so a copy carries `it` with no label at all — never introspection,
// so no convergence question to fail.
//
// `name` is a GLOBAL label, exactly like any other Typst label — it is not
// scoped to the idea `it` sits inside. A body of any length should prefix
// its names (e.g. with the idea's own id) to keep them from colliding with
// another idea's.
//
// Figure numbers are NOT kept in sync between the canonical body and its
// copies — a copy's figure claims the next number in the shared counter, so
// the same figure can read "Figure 1" in situ and "Figure 2" on a minted
// page. That is existing, out-of-scope behaviour of the one-compile bundle.
#let labelled(name, it) = {
  it
  show figure.where(kind: _LK-labelled): none
  [#figure([], kind: _LK-labelled, supplement: none) #label(name)]
}

// Rebuilds `node`, dropping every `labelled`-marker figure it finds — the
// same `children`/`body`/`child` cases and `_relabel`/`_rechild` reuse
// `_promote-cites` (bib.typ) already established for this exact shape of
// walk. Stops at a nested IK/WK marker, like `_promote-cites` does, for the
// same reason: that note or window strips its OWN `labelled` markers when
// ITS OWN `_flatten` call runs, not here — descending into it here would
// just repeat that work (harmlessly, since the marker would already be
// intact) but the boundary is kept anyway to mirror the established pattern
// exactly.
#let _strip-labelled(node) = {
  if type(node) != content { return node }
  if node.func() == figure and node.at("kind", default: none) == _LK-labelled { return [] }
  if node.func() == figure and node.at("kind", default: none) in (IK, WK) { return node }
  if node.has("children") {
    let kids = node.children.map(_strip-labelled)
    if kids == node.children { return node }
    return _rechild(node, kids)
  }
  if node.has("body") {
    let r = _strip-labelled(node.body)
    if r == node.body { return node }
    return _relabel(_rebody(node, r), node)
  }
  if node.has("child") {
    let r = _strip-labelled(node.child)
    return _relabel((node.func())(r, node.styles), node)
  }
  node
}

#let _flatten(body, depth: 1) = {
  // `show ref: hyperlink` is installed by `#show: rookery` on the VERTEBRA,
  // and a minted page is a separate `#document` that `.marrow.typ`
  // contributes at the bundle root — outside every vertebra's show-rule
  // scope. Without a rule of its own, a `@idea:other` inside a note's body
  // renders as a bare figure number on the note's minted page even though it
  // renders correctly in situ, so the stored body has to carry the rule
  // with it, the same way it carries the IK/WK rules below. Always the
  // page-preferring default here regardless of the vertebra's own `show
  // ref:` configuration — a nested reference inside a transcluded/minted
  // body has no access to that outer choice, so it gets the same default an
  // unconfigured document would.
  //
  // Attaching it here also covers a `#window` rendered anywhere else the
  // document-level rule happens not to reach, and cannot double-apply: the
  // inner rule turns the `ref` into a `link`, so an outer `show ref:` no
  // longer matches it.
  //
  // (`hyperlink` is defined ABOVE this function for exactly this reason —
  // a `#let` closure captures the scope visible at definition time.)
  show ref: hyperlink
  show figure.where(kind: IK): it => context {
    let m = it.body.children.find(c => c.func() == metadata)
    let v = m.value
    // The id was resolved at the note's ORIGINAL site and rides on the
    // payload, rather than being recomputed here — an auto-numbered note's
    // id is a counter value frozen at that site, and recomputing it here
    // would read the counter's value at THIS (later, transcluded) position
    // instead. `.at(.., default: ..)`: a payload minted before `id` existed
    // carries no such key.
    let id = v.at("id", default: if v.named { _pfx() + v.base } else { none })
    // Invisible tags drop out here as they do on a note hatched in place —
    // a transcluded card must not name a tag its own card would hide.
    let visible = _visible-tags(v.tags.keys())
    let cls = (_c(""),) + visible.map(l => _c("tag-" + l))
    // `.at(.., default: (:))`: a payload minted before `display` existed
    // carries no such key, and `_display-final` resolves each read below
    // against document-wide state — the same treatment a missing key gets
    // as an explicit `auto`.
    let d = v.at("display", default: (:))
    let rd = _display-final(d, ("tags", "name", "frame"))
    // A count of REPLAYS: every time this rule rebuilds a note's card
    // instead of the note's own direct rendering, it stamps the id being
    // replayed. `placements - stamps` (`_assert-unique-names`, validate.typ)
    // is what tells a genuine second authoring of identical content apart
    // from an ordinary transclusion of the one note.
    let stamp = [#metadata((rookery-replay: id)) <rookery-replay>]
    stamp + if _target() == "html" or _target() == "epub" {
      let attrs = (class: cls.join(" "), data-rookery: "idea") + _tags-attr(visible)
      // Tab before the heading, and the `id == none` guard travels with it: a
      // payload minted before `id` existed carries no such key, so that note
      // gets no tab either and its card simply has no top rule.
      let header = _head(
        if id == none { [] } else {
          _permalink-tab(
            id,
            tags: if rd.tags {
              v.tags.pairs().filter(((_, val)) => val == none).map(((k, _)) => k)
            } else { () },
            display-name: rd.name,
          )
        },
        html.elem(
          "h" + str(v.level + 1),
          attrs: attrs,
          // Reads the `#metadata` payload, which carries the DERIVED title too
          // — see `resolved-title`'s banner in idea.typ for why the
          // derivation is hoisted above the figure to reach both channels.
          (if v.title == none { [] } else {
            html.elem("span", attrs: (class: _c("title"), data-rookery: "title"), v.title)
          }),
        ),
      )
      let box-cls = (_c("box"),) + visible.map(l => _c("tag-" + l))
      // Sweep first, OUTSIDE the bracket: it belongs to the page, claiming
      // prose citations written before this note. The references block goes
      // inside the bracket, so the back-references Typst puts in its entries
      // count as this note's links rather than the page's — and inside the CARD
      // as well, for the reason `#idea`'s own branch records: the card's rule and
      // indent are what make a block read as this note's apparatus, exactly as
      // its footnotes do, and a sibling of the card gets neither.
      _sweep-block()
      // THE NOTE'S FRAGMENT, ON A REPLAY TOO. `#idea` emits `<div
      // id="idea:x">` where the note is hatched (idea.typ's hidden anchor),
      // but a card rebuilt here had none, so `#idea:x` resolved nowhere on a
      // page that only REPLAYS the note. On a real site: a
      // minted week page (`/ideas/26w49`) replays every section of the week
      // through this rule, and `@rheo/contents-panel`, whose rows link to
      // `#idea:<section>`, found none of its four targets, so the panel never
      // tracked the reader — on all 27 minted weeks.
      //
      // A PLAIN ATTRIBUTE, NOT A LABEL. The note's Typst label lives at its
      // hatching site and must stay unique across the bundle; this is only the
      // html `id`, scoped to this one output page. HTML only, as the hatching
      // anchor is.
      //
      // ONCE PER PAGE, as idea.typ's anchor is "the note's ONE fragment". The
      // same note can reach one output page several ways, and each would
      // otherwise write the id again, as seen in this package's own
      // `demo/rheo`, where four pages carried a duplicate: a tag window
      // replaying a note hatched on the same page, a minted page whose own
      // note a window replays back onto it, and two replays on one minted
      // page. So the anchor is skipped when this page already has the id:
      //   - the page is the note's own minted page, whose `<h1>` carries it;
      //   - the note's hatching anchor (its label) is on this page;
      //   - an earlier replay on this page already wrote it, read off the
      //     `<rookery-replay>` stamps, which exist anyway — no new element.
      // "This page" is `state("rheo-handle")`, which rheo publishes per
      // vertebra and `rheo-document` per minted page. Off rheo it is `none`
      // everywhere, so the whole document counts as one page, which it is.
      if id != none and _target() == "html" {
        let page = state("rheo-handle").get()
        let on-page(loc) = state("rheo-handle").at(loc) == page
        let own-minted = page != none and page == _note-page(id).handle
        let hatched-here = query(label(id)).any(e => on-page(e.location()))
        let replayed-here = query(selector(<rookery-replay>).before(here(), inclusive: false))
          .any(e => e.value.at("rookery-replay", default: none) == id and on-page(e.location()))
        if not (own-minted or hatched-here or replayed-here) { html.elem("div", attrs: (id: id)) }
      }
      _bracket(
        html.elem(
          "div",
          // `rd.frame`, resolved the same way as `rd.id`/`rd.tags` above: a
          // nested note rebuilt here must wear the frame its own call site
          // asked for, resolved against the document's setting if it asked
          // for none.
          attrs: _themed(
            (class: box-cls.join(" "), data-rookery: "box")
              + (if rd.frame { (:) } else { ("data-rookery-bare": "bare") })
              + _tags-attr(visible),
          ),
          header + _footnoted(v.body) + _refs-block(_own-cited-keys(v.body, windows-claim: depth > 1)),
        ),
        IK,
      )
    } else {
      _sweep-block()
      _bracket({
        // Metadata payload again, derived title included — as the HTML arm above.
        if v.title != none { heading(depth: v.level, v.title) }
        _footnoted(v.body)
      } + _refs-block(_own-cited-keys(v.body, windows-claim: depth > 1)), IK)
    }
  }
  // A `#window` nested inside a transcluded body. With no recursion budget left
  // over for it (`depth: 1`, the default — and `depth: 0`, where nothing is
  // transcluded anywhere) it bottoms out to `_window-link`, THE SAME row
  // `#window` itself emits at depth 0. One rendering for one meaning: the
  // one-link rule holds at every depth, and the row names the note by its title
  // rather than by its id.
  //
  // With budget left, it renders as a real window instead, identical to the
  // same `#window` written at the top level — same summary, same disclosure,
  // same `folded`/`limit`/`display`, which is why `#window` records all
  // three on the WK marker.
  //
  // Bracketed as a WINDOW, not left bare: the expanded body's links belong to
  // the note it came from, and its nested `#idea`s are echoes rather than this
  // page's own structure (`_page-links`, `_ideas-outline-data`). On a minted
  // note page there is no enclosing window bracket to inherit that from.
  //
  // Emits NO `figure(kind: WK)` of its own — nothing needs to match the
  // expansion again, and the inner `_flatten` below has already claimed
  // whatever it contains.
  //
  // Wrapped in `context` for `_permalink`/`_pfx`, which read the page handle
  // and the prefix state.
  show figure.where(kind: WK): it => context {
    let m = it.body.children.find(c => c.func() == metadata)
    let v = m.value
    let id = v.rookery-window-id
    // LIGAMENTS: `_reg-final()` — the nested window's target may belong to a
    // vertebra that did not run this pass.
    if depth <= 1 {
      _window-link(id, _reg-final().at(id), display: v.at("display", default: (:)))
    } else {
      let rec = _reg-final().at(id)
      // The nested `#window` has already run in full by the time this rule
      // sees its figure — including building a body at ITS budget, which is
      // then thrown away for the one built here at the ENCLOSING budget. That
      // is the right answer (the enclosing scope owns how deep its own
      // transclusion goes) at the cost of one discarded body per level; free
      // at the default, where both sides are the cached `rec.body`. `_flatten`
      // is pure — no counter steps, no registration — so discarding it costs
      // nothing but the work.
      //
      // `depth == 2` reuses the record's already-flattened body rather than
      // re-flattening at the same budget, where there is one: a LIVE
      // record's `rec.body` IS `_flatten(raw)` at depth 1, computed once at
      // registration. A ligament-sourced record carries `raw` but no cached
      // `body` (see `_ligament-rec`, state.typ — deriving it there needs
      // `_flatten`, which state.typ cannot import without a cyclic import),
      // so it flattens fresh here instead — the one place that needs it,
      // the one place that pays for it. NOT a call to `_body-at` (defined
      // further down this file, after `_flatten` — and `_body-at` itself
      // calls `_flatten`, so the two cannot reference each other without a
      // `#let` forward-reference, which a `#let` closure's definition-time
      // scope capture does not allow; see lib.typ's own ordering banner) —
      // the same two-way branch instead, inlined.
      let raw = _rec-raw(id, rec)
      let inner = if depth == 2 {
        rec.at("body", default: _flatten(raw))
      } else {
        _flatten(raw, depth: depth - 1)
      }
      let split = _truncate-split(inner, v.limit)
      // `.at(..., default: (:))`: a WK marker from an older rookery version
      // carries no `display` key at all, and `_window-content` fills every
      // gap in whatever comes back from its own defaults.
      _bracket(
        _window-content(
          id,
          rec,
          split.shown,
          v.folded,
          v.at("display", default: (:)),
          foldable: v.at("foldable", default: true),
          reserve-title: v.at("reserve-title", default: true),
          windows-claim: depth - 1 > 1,
          rest: split.rest,
        ),
        WK,
      )
    }
  }
  _strip-labelled(body)
}

// A note's body at a given nested-window budget. `auto` takes the
// document-wide default (`#show: rookery.with(window-unfurl: n)`), which is what
// lets a `#window` unfurl by the document's setting without naming a number.
//
// `.marrow.typ` passes an EXPLICIT depth instead, `window-unfurl + 1`: a minted
// page shows the note at the page's own top level rather than transcluding it,
// so a window written in that body is a top-level window and must render in
// full even at the default of 1. See the note beside `minted-depth` there.
//
// `d <= 1` short-circuits to the cached body rather than re-flattening at the
// same budget: `rec.body` IS `_flatten(rec.raw)` at depth 1 (registration's
// own default), and depth 0 transcludes nothing at all, so neither has any
// nested window to unfurl. See the scale at `_window-depth`.
//
// Must be called from inside `context`: `.final()` on both states.
//
// A ligament-sourced `rec` (state.typ's `_reg-final()`) carries `raw` the
// same way a live one does (`_ligament-rec`, state.typ) — just no cached
// `body`, since deriving it there would need `_flatten`, which state.typ
// cannot import without a cyclic import (this file already imports
// state.typ). So this is the one place that fetches/derives it: `d <= 1`
// falls back to flattening `raw` fresh when there is no cache to reuse,
// which is `_flatten(raw, depth: 1)` either way — same answer a live
// record's cached `body` already holds, just computed here instead of at
// registration. `id` is used again: a titled ligament-sourced `rec` carries
// no `raw` (see `_lig-built`, state.typ), so `_rec-raw` fetches it per note
// from `idea-body:<id>`. `ligaments` stays unused, kept on the signature
// for call-site stability (window.typ, `demo/pure/ligaments.typ`).
#let _body-at(id, rec, depth: auto, ligaments: auto) = {
  let d = if depth == auto { _window-depth.final() } else { depth }
  let raw = _rec-raw(id, rec)
  if d <= 1 { rec.at("body", default: _flatten(raw)) } else { _flatten(raw, depth: d) }
}
