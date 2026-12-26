// Mints one output page per registered note, at ideas/<id>.html, so a note
// gets a real URL instead of only an in-page fragment anchor on whatever page
// it happens to be written in. Reachable purely by importing this package —
// no rheo.toml entry, no project file needed — because rheo inlines a
// package's `.marrow.typ` verbatim at the bundle root (see typst_manifest.rs
// in rheo core). Skipped automatically for the combined PDF target, which
// rejects `document()`/`asset()` outright.
//
// Reach the package's own code by package spec, never a relative import: this
// text is spliced into rheo's synthesized bundle root, so a relative path
// would resolve against the PROJECT root, not this file's own directory.
//
// The `<prefix>:` stripped off each id to get a slug comes from `_pfx` (the
// document-wide prefix state), never a literal — a project running
// `#show: rookery.with(prefix: "note")` must mint at the same paths lib.typ
// links to. The `<prefix>:` stripping for the minting path is `_note-page`'s
// job, not this file's: it returns the slug, the file and the handle
// together, reading that one state on this file's behalf.
//
// Deliberately does NOT re-declare the note's `<prefix>:<id>` Typst label on the
// minted page. Two elements sharing one label break every #link/#window/
// #hyperlink resolution to it as soon as either is referenced (labels only
// error on ambiguous lookup, not on declaration — see the epic's "Verified
// facts"). The label stays owned by the anchor #idea creates at the note's
// original call site; #link/#window/#hyperlink keep resolving there. The
// permalink on the minted page is a plain same-page HTML fragment
// (`href="#" + id` against this page's own heading `id` attribute), not a
// second declaration of the Typst label.
//
// Minted with `rheo-document`, not a bare `document()`, per rheo core's own
// guidance (crates/core/src/typ/rheo.typ): a bare `document()` skips
// `rheo-page-init`, so the page never publishes a handle of its own and
// inherits whatever `state("rheo-handle")` the spine left behind. Every
// depth-relative href computed ON this page then rides on that inherited
// value — rheo's cross-vertebra link rule, and lib.typ's `_note-href`.
// MEASURED on this package's own demo: the bare form happens to emit the same
// `../` prefix, because the inherited handle is one level deep just as
// `ideas/<slug>` is. That is a coincidence of this spine's shape, not a
// guarantee. Passing the handle makes the depth this page's own property. It
// mirrors the path — `ideas/<slug>.html` <-> `ideas:<slug>` — with both halves
// coming from lib.typ's `_note-page`, so minting and linking cannot drift.
// The permalink comes from lib.typ's `_permalink-tab` — the same top rule a
// note wears inside a card — with the href forced to this page's own fragment,
// because a minted page must not link to itself. Building the <a> by hand here
// instead is how it came to miss the configurable hover property that every
// other permalink carries.
// CONTEXT FOOTER. A minted page shows the note stripped of everything around
// it, which is the point — but a reader who lands on one has no way back to
// the argument it was written inside. The footer names that page and links to
// the note's own anchor within it, not merely to the top of it.
//
// The link is `#link(label(id))`, i.e. Typst's own cross-document label
// resolution, which exports as `<origin>.html#loc-N` — the anchor `#idea`
// declared at the call site. Two rules could have intercepted it and neither
// does: rheo's `show link:` rewrite only touches links whose target is a
// `rheo-handle` figure (this one is a `rheo-idea-anchor`), and it is exactly
// that rewrite which DROPS the fragment and lands on the top of a page. So
// `#link(<index>)` would have been the wrong tool here despite being the
// obvious one — it goes to the page, not to the note in it.
// BACKLINKS. The inverse of every note's recorded outbound links (see
// `_outbound` in lib.typ): the notes that point AT this one, in registry order.
// Built once for the whole run rather than per page — inverting the map costs
// one pass over the registry, doing it inside the loop would cost one per note.
//
// Only notes appear here. A link written in a page's ordinary prose, outside
// any `#idea`, cannot: nothing records it, because the registry is the only
// thing this package can see and it holds notes, not pages. That is also why
// the list can be rendered as `#window`s at all — every entry is by construction
// a thing there is a note to show.
// PAGE TEMPLATE. A minted page is a `#document` spliced in HERE, at the bundle
// root, so it is outside every vertebra and inherits none of the project's own
// `#show:` chrome — no site header, no nav. `#show: rookery.with(
// idea-page-template: ...)` is how a project hands one over; this file applies
// applied. `none` (the default) mints the bare page this always produced.
// Every name here is INTERNAL to `@rookery/core` and load-bearing for this
// file. lib.typ carries the matching "CONSUMED BY .marrow.typ" banner; renaming
// or re-signing any of them means changing both files in the same commit.
// SYNDICATION BEACON. Opt-in via `#show: rookery.with(syndicate: true)`
// (default off — a package must not emit into another package's label
// namespace unasked). When on, each minted note page also carries a
// `#metadata((..)) <feeds:item>` beacon shaped to the contract
// `@rheo/feeds`'s `items()` reads (see that package's readme and the
// `<feeds:item>` label — `feeds:item` is `items()`'s own default
// `label-name`). Emitted whether or not `@rheo/feeds` is installed at
// all: this file never imports it, and an unread `#metadata` beacon is
// inert — `#metadata` renders nothing on any target, so a project with no
// feeds in its dependency tree pays nothing for a beacon nobody queries.
// This is the SECONDARY syndication path — a project's own `.marrow.typ` (or
// any package) sourcing `ideas(tags:, match:)` straight into feeds's
// `items()` is the primary one; this exists for what that route cannot
// reach, e.g. a hand-authored page syndicating itself.
#import "@rookery/core:0.2.2": _registry-final, _reg-final, _note-page, _pfx, _dir, _c, _index-page, _standalone-pages, ideas, _head, _permalink, _permalink-tab, _themed, _tags-color-rules, _handle-title, _page-links, _page-tag-selectors, _page-href, _body-at, _footnoted, _refs-block, _own-cited-keys, _window-depth, _idea-page-template, _syndicate, _export, IDEA-SCHEMA-ID, idea-event, idea-summary, _api-segment, _syndicate-on, _syndicate-updated, _display-context, _display-backlinks, _display-parents, _display-children, _display-ancestors, _display-descendants, _display-title, _assert-no-descends-cycle, _show-parent-tag, _show-child-tag, _display-final, _page-titles, _plain, _visible-tags, _tags-attr, window, hyperlink, _ref-text, _ref-text-live, _rec-label, _assert-unique-names, _dup-warning-content, _tag-pred, _footnote-mode, _citation-mode, _margin-cite, _bind, _idea-ligaments, _LIG-IDEA, _LIG-IDEA-BODY, _LIG-TAG, _LIG-IDEAS, _LIG-PAGE-LINKS, _LIG-PAGE-LINK, _LIG-OUTLINE, _outline-live-by-page, _attach, _page-links-live, _norm-tags, _excluded-ids, _fn-block

#context {
  // Two notes sharing a name, checked once here at bundle root rather than
  // per note or per page — see `validate.typ`'s own banner for why a
  // resolved id alone cannot tell a collision from a replay. Panics on a
  // real collision; otherwise hands back a warning per id whose one
  // repeated payload turns out to have two or more genuine call sites.
  //
  // KEPT AS DATA, not rendered here: bundle-root content has nowhere safe to
  // go (a bare paragraph here hard-errors, "text is not allowed at the
  // top-level in bundle export") — the mint loop below renders each
  // warning on the affected note's OWN page instead, once it exists.
  let dup-warnings = (:)
  for w in _assert-unique-names() { dup-warnings.insert(w.id, w) }
  let registry = _registry-final()
  // Relations read the merged registry: a narrowed compile's live one holds
  // only the recompiled vertebrae. Minting stays on the live `registry`.
  let merged = _reg-final()
  let tpl = _idea-page-template.final()
  let syndicate = _syndicate.final()
  let standalone-pages = _standalone-pages.final()
  let display-context = _display-context.final()
  let display-backlinks = _display-backlinks.final()
  let display-parents = _display-parents.final()
  let display-children = _display-children.final()
  let display-ancestors = _display-ancestors.final()
  let display-descendants = _display-descendants.final()
  let display-title = _display-title.final()
  let show-parent-tag = _show-parent-tag.final()
  let show-child-tag = _show-child-tag.final()
  // Resolved HERE, in the one context that already resolves every other
  // document-wide key, and handed to `_handle-title` as a plain string — that
  // function is package scope with no context of its own (see its banner).
  let page-titles = _page-titles.final()

  // THE PER-TAG THEME, which every page below has to carry for itself.
  //
  // `theme: (tags-color: ..)` is delivered as generated `.idea-tag-<tag>` rules
  // (`_tags-color-rules`, src/theme.typ), and `rookery()` emits them once per
  // VERTEBRA — which cannot reach a page THIS file mints, because a minted page
  // is a separate `#document` that never calls `rookery()` again (the same fact
  // recorded at src/template.typ's emission). Without this the pages where tag
  // colour matters MOST would be the only ones without it: every minted note
  // page renders its tags as pills unconditionally (see `tags:` below), and
  // `ideas/index.html` puts `idea-tag-<tag>` on every row and carries the site's
  // search modal, whose chips wear the same classes.
  //
  // Read ONCE, outside both loops, like `minted-depth` and the backlink maps:
  // `_tags-color-rules()` reads one document-wide `.final()` theme, so every
  // minted page gets the identical block. `none` — no themed tag — must produce
  // no `<style>` element at all, keeping the "an unthemed document emits nothing
  // extra" promise on these pages too.
  //
  // The `:root` block is deliberately NOT emitted here: minted pages already
  // carry the rest of the theme as inline custom properties through `_themed`
  // on `.idea-head`, and that mechanism is unchanged.
  let tag-style = {
    let rules = _tags-color-rules()
    if rules == none { [] } else { html.elem("style", rules) }
  }

  // LIGAMENTS (rheo's generic dependency-graph protocol, docs/contract.md's
  // "Ligaments" in the rheo repository — rheo assigns no meaning to a key).
  // The per-record emission (`_idea-ligaments`, state.typ — every
  // attach/bind decision is documented there, once, rather than duplicated
  // here) is called once per record below, inside each note's own MINTED
  // PAGE content (`let page = [ .. ]`, further down) — NOT bare at this
  // bundle-root scope, and NOT per-note in-flow in `#idea`'s own
  // registration either:
  //
  //   - In-flow in `#idea`'s registration: ANY added per-note element
  //     there, even a content-free dummy `#metadata(..)`, broke Typst's
  //     5-pass introspection convergence — on `demo/notes` (note-style
  //     citations) and on the real waterline build (1767 pages, "document
  //     did not converge within five attempts" / "failed to resolve
  //     cross-link" on `template.typ`'s `show FNK: ..`).
  //   - Bare at this bundle-root scope: every ligament value this package
  //     attaches carries real content (a note's `title`, `body`) inside its
  //     dict, and Typst refuses any content — even nested inside an
  //     otherwise-inert `#metadata(..)` dict — directly at bundle root:
  //     "text/ref/smartquote/elem is not allowed at the top-level in
  //     bundle export", the same constraint `dup-warnings` above works
  //     around by staying pure data up here and rendering only once a real
  //     page exists. So each record's ligaments are emitted inside THAT
  //     record's own minted page — a genuine `#document` (`rheo-document`,
  //     below) — not bare at bundle root, and not inside the original
  //     vertebra's own rendering.
  //
  // `page:` throughout `_idea-ligaments` is `rec.origin` — the OWNING
  // VERTEBRA's handle, never a note id and never THIS minted page's own
  // handle. Confirmed against `_handle-title(origin, ..)`'s use further
  // down in this file (expects a vertebra handle) and against rheo's own
  // harvest (`crates/core/src/build.rs`'s `known_handles`, built from
  // `virtual_spine.vertebrae` ONLY — a marrow-minted page is never a
  // member, so a ligament keyed on a minted page's own handle is silently
  // dropped as "malformed", MEASURED via the harvest's own `dropped=N`
  // warning). A minted page is rebuilt alongside the vertebra that wrote
  // its note, so attributing its ligaments to `rec.origin` is correct, not
  // a compromise — and it is why this can still live in the MINTED page's
  // markup while naming a DIFFERENT page (`rec.origin`) as `page:`: nothing
  // requires the element doing the emitting to sit on the page it emits
  // for.

  // NOTE backlinks: the inverse of every note's recorded outbound links.
  let backlinks = (:)
  for (src, rec) in merged.pairs() {
    for target in rec.at("links", default: ()) {
      if target not in merged { continue }
      let seen = backlinks.at(target, default: ())
      if src not in seen { backlinks.insert(target, seen + (src,)) }
    }
    // A tag-selected window inside this note's body: `_outbound-tag-selectors`
    // deferred it to a `(tagged, match)` selector at registration, and the
    // registry is final here, so it can be resolved against every note's
    // tags now. Skipped: `target == src` (a note's own tags routinely match
    // its own window, and that must not be a backlink to itself) and any
    // target already recorded by the named-link loop above.
    for sel in rec.at("tag-links", default: ()) {
      let pred = _tag-pred(sel.tagged, sel.at("match", default: "any"))
      if pred == none { continue }
      for (target, trec) in merged {
        if target == src { continue }
        if not pred(trec.at("tags", default: (:))) { continue }
        let seen = backlinks.at(target, default: ())
        if src not in seen { backlinks.insert(target, seen + (src,)) }
        // LIGAMENTS: a matched note's body is transcluded
        // into the window this selector expanded, so the vertebra HOLDING
        // the window (`rec.origin` — the note's own OWNING page, never
        // `src`, a note id) depends on that body. `page:` explicit, since
        // marrow runs outside any vertebra's own `#context`.
        if rec.origin != none {
          _bind(_LIG-IDEA-BODY + target, page: rec.origin)
        }
      }
    }
  }

  // LIGAMENTS: a note's minted page is rebuilt with its note's owning
  // vertebra and transcludes each backlinker's body in its footer, so that
  // vertebra depends on each backlinker's record and body.
  for (target, srcs) in backlinks {
    let origin = merged.at(target).at("origin", default: none)
    if origin == none { continue }
    for src in srcs {
      _bind(_LIG-IDEA + src, page: origin)
      _bind(_LIG-IDEA-BODY + src, page: origin)
    }
  }

  // NOTE produced-from: the inverse of every note's recorded `from`, exactly
  // as `backlinks` above inverts `links`. A separate map, not merged into
  // `backlinks` — a `from` antagonism is not an ordinary outbound link.
  //
  // A TARGET THAT NAMES NO NOTE IS SKIPPED, whether it is missing or was
  // dropped from this build by its own `exclude-tags`: `from` is lineage
  // only, and a note may name work not yet written. The check lives here,
  // not inside `#idea`'s own registration — the registry is genuinely final
  // at this bundle-root pass, so it costs nothing a note's own registration
  // would otherwise pay in convergence (see `resolved-from`'s banner,
  // idea.typ).
  let produced-from = (:)
  for (src, rec) in merged.pairs() {
    for parent in rec.at("from", default: ()) {
      if parent not in merged { continue }
      let seen = produced-from.at(parent, default: ())
      if src not in seen { produced-from.insert(parent, seen + (src,)) }
    }
  }

  // NOTE descended-by: the inverse of every note's recorded `descends`, the
  // ORDERING relation (`from` is lineage only). Built exactly like
  // `produced-from`: a target naming no note contributes no edge.
  let descended-by = (:)
  for (src, rec) in merged.pairs() {
    for anc in rec.at("descends", default: ()) {
      if anc not in merged { continue }
      let seen = descended-by.at(anc, default: ())
      if src not in seen { descended-by.insert(anc, seen + (src,)) }
    }
  }
  // CYCLE CHECK, over `descends` alone (`from` cycles stay unchecked): panics
  // naming the ids on a cycle. The walk is `_assert-no-descends-cycle`
  // (pure.typ), where the panic test can reach it without a rheo build.
  _assert-no-descends-cycle(merged)

  // PAGE backlinks: pages that link to a note in their own right, rather than
  // through a note they contain. Each page appears ONCE per note however many
  // times it links to it, and a page whose only links are inside its notes
  // does not appear at all — those links already belong to the notes, and
  // listing both would be counting the same link twice.
  //
  // LIGAMENTS: attach this pass's own page-level links per compiled vertebra
  // (`page-links`), so a narrowed compile that does not run this vertebra
  // reads them back through `_page-links()`'s fallback instead of guessing
  // from its notes' links. Attached even when empty, so a page that dropped
  // its last link overwrites its old entry.
  let live-links = _page-links-live()
  for el in query(<rookery-page-links>) {
    let v = el.value
    if type(v) != dictionary { continue }
    let h = v.at("handle", default: none)
    if type(h) != str { continue }
    let h-targets = live-links.at(h, default: ())
    _attach(_LIG-PAGE-LINKS, h-targets, page: h)
    // One `page-link:<target>` key per outbound target, so a note's owning
    // page can bind just the pages linking to it (see the bind below).
    for t in h-targets { _attach(_LIG-PAGE-LINK + t, h, page: h) }
  }
  // LIGAMENTS: likewise this pass's own outline run per compiled vertebra
  // (`outline`), read back by `_ideas-outline-data` for the vertebrae a
  // narrowed compile did not run. Attached even when empty, so a page that
  // lost its last idea overwrites its old run. Every vertebra that ran:
  // those with a beacon, plus any holding ideas without one.
  let live-outline = _outline-live-by-page()
  let outline-pages = query(<rookery-page-links>).map(el => el.value.at("handle", default: none)).filter(h => type(h) == str)
  for h in live-outline.keys() { if h not in outline-pages { outline-pages.push(h) } }
  for h in outline-pages {
    _attach(_LIG-OUTLINE, live-outline.at(h, default: ()), page: h)
  }
  let page-backlinks = (:)
  for (handle, targets) in _page-links() {
    for target in targets {
      if target not in merged { continue }
      let seen = page-backlinks.at(target, default: ())
      if handle not in seen { page-backlinks.insert(target, seen + (handle,)) }
      // LIGAMENTS: `_page-links()` reads the
      // `<rookery-page-links>` beacon outline.typ's `_page-links-beacon`
      // already publishes per vertebra, final here — so this is the SAME
      // vertebra-level outbound-link data the beacon carries, picked up at
      // bundle root rather than bound in-flow on the vertebra's own page
      // (which MEASURED the same convergence failure the long banner above
      // describes). One `idea:<x>` bind per target, on the vertebra that
      // carries the link. Also binds `idea-body:<target>`: a plain link and a
      // transclusion look identical here, so both are bound rather than
      // guessed — the same over-bind `_idea-ligaments` makes for a note-level
      // link (state.typ).
      _bind(_LIG-IDEA + target, page: handle)
      _bind(_LIG-IDEA-BODY + target, page: handle)
    }
  }

  // LIGAMENTS: a note's minted page lists its page backlinks from
  // `_page-links()`, so the vertebra owning the note (`origin`) binds
  // `page-link:<id>` for that note's own id. A page gaining or losing a
  // link to the note attaches or drops that one key, so only the target's
  // owner recompiles, not every note-owning page. (`page-links` stays the
  // data channel `_page-links()` reads; it is attached, not bound.)
  for (id, rec) in merged {
    let origin = rec.at("origin", default: none)
    if origin == none { continue }
    _bind(_LIG-PAGE-LINK + id, page: origin)
  }

  // A page-level window's tag selector binds the tags it selects, so a note
  // gaining or losing one recompiles the page: `tag:<t>` per selected tag, or
  // the `ideas` aggregate for a `filtered` selector, whose predicate nobody
  // can inspect from here.
  for (handle, selectors) in _page-tag-selectors() {
    for sel in selectors {
      if sel.filtered {
        _bind(_LIG-IDEAS, page: handle)
      } else {
        for t in _norm-tags(sel.tagged).keys() {
          _bind(_LIG-TAG + t, page: handle)
        }
      }
    }
  }

  // THE DEPTH A MINTED PAGE RENDERS ITS NOTE AT, and it is `window-unfurl` PLUS
  // ONE rather than `window-unfurl` itself.
  //
  // A minted page shows the note as the page's own top level — it is not a
  // transclusion of it. So a `#window` written directly in the note's body is
  // a TOP-LEVEL window there, exactly as it is on the page the note was
  // hatched in, and it gets a top-level window's own budget. What
  // `window-unfurl` governs is windows nested inside a transcluded body, and on
  // a minted page the first body that is genuinely transcluded is the one
  // inside that top-level window — one level in, which is why the budget is
  // shifted by one rather than merely floored at 1.
  //
  // Unchanged by the depth-0 rebasing of the scale (see `_window-depth`), and
  // the arithmetic is why: `+ 1` says "windows in this body get the budget a
  // TOP-LEVEL window has", which is `window-unfurl` itself whatever number that
  // is. At the default of 1 the body is flattened at 2 — its windows render,
  // theirs collapse — exactly as it was flattened at 1 when the default was 0.
  // At `window-unfurl: 0` it is flattened at 1, so a window on a minted page
  // collapses to its `[idea:x]` permalink: still a link, as that setting asks
  // for, though the permalink rather than the `.idea-page-row` shape `#window`
  // itself uses at 0.
  //
  // MEASURED DEFECT this fixes: `ideas/idea.html` on rookery.ohrg.org ended in
  // two bare `[idea:hatching-ideas]` / `[idea:referencing-ideas]` permalinks,
  // directly under prose reading "Try unfolding these windows below by
  // clicking on their title panel" — there was nothing to unfold. Passing
  // `depth: auto` here treated the note's own body as if it were being
  // windowed, so its windows spent a budget that had never been meant for
  // them and collapsed.
  //
  // Read ONCE, outside the loop: it is one document-wide state for every page
  // this file mints.
  let minted-depth = _window-depth.final() + 1

  // This page's footnote AND citation modes, read the same way: a minted
  // page never calls `rookery()`, so it cannot see the `footnotes:`/
  // `citations:` parameters template.typ's own emission reads directly, and
  // reads `_footnote-mode.final()`/`_citation-mode.final()` instead — the
  // one state read of the html mode marker's value; every other read of
  // either mode happens in template.typ's emission of the same element,
  // which is where to look for why.
  let footnote-mode = _footnote-mode.final()
  let citation-mode = _citation-mode.final()

  // THE ONE `show cite: _margin-cite` INSTALLATION for every page this file
  // mints — see template.typ's own installation of the same rule for why a
  // note's `_footnoted` call (bib.typ) never installs one of its own: a
  // second, nested installation around a `#window`'s transcluded body
  // double-wraps its citations. One installation here, before the loop,
  // covers every `page` built inside it.
  show cite: _margin-cite

  // CONTAINMENT: `note id -> containing note id or none`, for the Context
  // section below. Built ONCE for the whole run, like the backlink maps above —

  // `standalone-pages: false` (template.typ) mints no per-note page.
  for (id, rec) in (if standalone-pages { registry.pairs() } else { () }) {
    // Slug, minted path and minted handle from ONE helper, so this file cannot
    // disagree with what rookery links to (`_note-page`, and the comment above
    // it in lib.typ).
    let page-at = _note-page(id)
    let slug = page-at.slug
    // The note's body as this page renders it, flattened once and reused by
    // all three of the things that need it — the rendering below, the footnote
    // wrapper around it, and the citation walk. `_flatten` is pure, so a
    // second call would only repeat the work; sharing one value also makes it
    // impossible for the walks to disagree with what is on the page.
    let flat = _body-at(id, rec, depth: minted-depth)
    // PER-NOTE OVERRIDE, same shape as `use-context`/`use-backlinks` further
    // down: `rec.display.title` is `auto` unless `#idea(display: (title: ..))`
    // or `#idea(display-title: ..)` set one, and `auto` falls back to the
    // document-wide `rookery.with(display-title:)` setting.
    let use-title = {
      let v = rec.at("display", default: (:)).at("title", default: auto)
      if v == auto { display-title } else { v }
    }
    // Built as a value rather than passed straight to `rheo-document`, so the
    // project's template can wrap the WHOLE page — heading, body and footer —
    // and see exactly what a vertebra's own `#show:` would.
    let page = [
      // LIGAMENTS: this record's whole emission (`idea:<id>`, `ideas`,
      // `idea-body:<id>`, `tag:<t>`, `backlinks:<x>` attaches, their
      // matching binds, and this note's own `backlinks:<id>` bind) — all
      // keyed `page: rec.origin`, the OWNING VERTEBRA, never this minted
      // page's own handle. See the LIGAMENTS banner above the NOTE-backlinks
      // loop for why it is emitted HERE, inside this record's own minted
      // page, rather than bare at bundle root or in-flow on the vertebra's
      // own rendering.
      #_idea-ligaments(id, rec)
      // Names this page's modes for CSS, same element and same
      // `data-rookery="mode"` selector template.typ's own pages carry — see
      // `footnote-mode`/`citation-mode` above for why this one reads the
      // state instead of a parameter.
      #html.elem(
        "div",
        attrs: (
          data-rookery: "mode",
          data-rookery-footnotes: footnote-mode,
          data-rookery-citations: citation-mode,
          hidden: "hidden",
        ),
      )
      // The per-tag theme, first thing on the page — see `tag-style` above for
      // why a minted page has to carry it itself. Empty when nothing is themed.
      #tag-style
      // The id as this page's top rule, above the <h1> rather than inside it —
      // the same treatment a note gets in a card or a window summary, so a
      // minted page reads as the same object.
      //
      // `href: "#" + id` is the whole reason this call passes one: a note's own
      // page must permalink to itself as a FRAGMENT, not to the page it is.
      //
      // `_head` for the same reason every other header uses it: two loose
      // siblings in a content block are not reliably siblings in the HTML, and
      // MEASURED here they were not — the tab came out inside a `<p>` of its
      // own, breaking the stylesheet's `.idea-tab + h*.idea` rule. See `_head`.
      //
      // The theme goes on `.idea-head` rather than on the <h1>: a minted page has
      // no `.idea-box`, so something has to be the container, and this is the
      // only element enclosing BOTH the tab and the heading. On the <h1> alone, a
      // project that themed `border-color` got the package default on every note
      // page's tab, since a sibling inherits nothing.
      // THE DATE IS ALWAYS SHOWN HERE, unlike on a card or in a window, where it
      // is opt-in behind `display-date:`. A minted page has no call site to carry
      // that argument — nobody writes `#idea` for this page, `.marrow.typ` mints
      // it from the registry — and a note's OWN page is the one place the date is
      // not clutter: it is the page's metadata, not a decoration on someone
      // else's prose. `created` is the one date core resolves — it
      // falls back to the document's own date, so a note that names none still
      // shows something rather than nothing. A note's lifecycle is
      // @rookery/timeline's dated log, and a project wanting last-touched on
      // this page reads it from there through its own `idea-page-template`.
      #_head(
        _permalink-tab(
          id,
          href: "#" + id,
          // ALWAYS SHOWN, for the same reason the date is always shown here
          // (see above): a minted page has no call site to carry a
          // `display-tags:` argument, and a note's OWN page is the one place
          // its tags are not clutter. An untagged note's `rec.tags` is `(:)`,
          // which `_permalink-tab` already renders as nothing.
          //
          // FLAT TAGS ONLY — those whose value is `none` — matching what
          // `#idea` and `_window-content` put in their own hats. A valued tag
          // still earns its `idea-tag-<key>` class on the page below; what it
          // does not earn is a pill showing its name and none of its value.
          // Passing the whole dictionary here is what broke this page when the
          // store became a dictionary: `_permalink-tab` maps over an ARRAY OF
          // STRINGS and hard-errors on anything else.
          tags: rec.at("tags", default: (:)).pairs().filter(p => p.at(1) == none).map(p => p.at(0)),
          date: if rec.created == none { none } else {
            rec.created.display("[year]-[month]-[day]")
          },
        ),
        // The <h1> carries this page's anchor — the destination of
        // `#link(label(id))` from a Context footer — and the `idea` class
        // every heading rule matches on. `use-title` resolving false omits
        // the element entirely rather than leaving it empty: an empty
        // heading still keeps its margins and leaves a hole where the title
        // was. The anchor then moves onto `.idea-head` itself (`attrs:`
        // below), the one element still enclosing the tab either way, so a
        // Context link still lands here.
        if use-title {
          html.elem(
            "h1",
            // `data-rookery: "idea"` carries the role for a consumer OUTSIDE
            // this package — `@rookery/search`'s `preview.js` fetches this
            // page and locates this heading by role, since it cannot rely on
            // a project's configurable `css-prefix:` class. core.css itself
            // needs none of it: every rule that keys on this heading's own
            // role keys on its enclosing `[data-rookery="head"]` instead
            // (see the banners there), since a heading direct child of that
            // div is, by construction, always the idea's own.
            attrs: (id: id, class: _c(""), data-rookery: "idea"),
            // Title in a span, exactly as `#idea` does it — a hook, not a
            // requirement.
            // THE AUTHORED TITLE, so a titleless note's <h1> stays empty. The derived label goes in this page's `<title>`
            // instead (see `rheo-document(title:)` below) — putting it here printed
            // the body twice.
            // A minted note page never calls `rookery()` again (`src/template.typ:267-269`),
            // so the document-wide `show ref: hyperlink` a vertebra installs is absent
            // here — without this `show` a reference inside `rec.title` renders as its
            // anchor figure's own Typst-assigned counter, a bare number, rather than the
            // name of the note it points at. Installed unconditionally: `refs:`/
            // `ref-target:` are not carried in state (`src/state.typ`), so this cannot
            // honor a project's `refs: false`, and a resolved link is still better than a
            // raw counter under that setting.
            (if rec.title == none { [] } else {
              html.elem("span", attrs: (class: _c("title"), data-rookery: "title"), {
                show ref: hyperlink
                rec.title
              })
            }),
          )
        } else { [] },
        attrs: _themed(if use-title { (:) } else { (id: id) }),
      )
      // A DUPLICATE-NAME WARNING, when this id has one: rendered here, on the
      // note's own minted page, rather than at bundle root where it was
      // computed — bundle-root content has nowhere safe to go under rheo
      // (see the `dup-warnings` comment above).
      #if id in dup-warnings { _dup-warning-content(dup-warnings.at(id)) }
      // `flat`, not `rec.body`: the note is rendered at `minted-depth` (see
      // above), so a `#window` written in its body shows in full here and a
      // window nested inside THAT one follows the document's `window-unfurl`.
      //
      // ONE WRAPPER around the body and its References block, carrying
      // `[data-rookery="page-body"]` — the minted page's own standing as an
      // "own card" for core.css: margin notes get somewhere to show, and the
      // page gets a gutter to show them in, exactly as `#idea`'s
      // `[data-rookery="box"]` does for a vertebra's own card (`idea.typ`).
      // Emitted in BOTH footnote modes — Typst's output must not depend on
      // the mode, only CSS reads it, because varying the markup itself costs
      // convergence passes on a large, deeply windowed project (the same
      // reasoning the split rule's own banner gives, core.css).
      // `data-rookery-gutter` mirrors the resolved flag ONLY when it is a
      // concrete `true`/`false`, the same rule `#idea`'s own card applies
      // (idea.typ) — an `auto` result adds nothing, leaving the split to
      // CSS's own `:has([data-rookery="sidenote"])` detection (core.css).
      // `rec.display` carries the note's own override; `_display-final`
      // falls back to the document-wide `rookery(display-right-gutter:)`
      // state for whichever key is `auto`.
      //
      // THEMED, like the head and the footer beside it — `--idea-right-
      // gutter` (a project's `right-gutter:` percentage) is a themed
      // custom property (theme.typ), set as an inline style on whichever
      // container reads it, and custom properties do not inherit sideways:
      // the head and footer each carry their own copy (`_head`'s and the
      // footer's own `_themed(..)` calls, above and below), so the body
      // needs its own too, or it falls back to core.css's bare default
      // instead of the project's own width, which then differs from theirs.
      // `data-rookery-bibliography` mirrors `data-rookery-gutter`'s own rule
      // one paragraph up: only a concrete `true`/`false` result adds the
      // attribute, leaving `auto` to core.css's mode-keyed default. Resolved
      // the same way — the note's own override, falling back to the
      // document-wide `rookery(display-bibliography:)` state.
      #{
        let resolved = _display-final(rec.at("display", default: (:)), ("right-gutter", "bibliography"))
        let gutter = resolved.at("right-gutter")
        let gutter-attrs = if gutter == true { ("data-rookery-gutter": "on") }
          else if gutter == false { ("data-rookery-gutter": "off") }
          else { (:) }
        let bib = resolved.at("bibliography")
        let bib-attrs = if bib == true { ("data-rookery-bibliography": "on") }
          else if bib == false { ("data-rookery-bibliography": "off") }
          else { (:) }
        html.elem(
          "div",
          // Pagefind indexes only elements marked `data-pagefind-body`; the
          // meta carries the note id back to `@rookery/search`.
          attrs: _themed((class: _c("page-body"), data-rookery: "page-body", "data-pagefind-body": "", "data-pagefind-meta": "id:" + id) + gutter-attrs + bib-attrs),
          {
          // Wrapped in `_footnoted` — the same wrapper `#idea` and `#window` use —
          // so the note's footnote markers are claimed HERE and listed in a block
          // of this page's own. A minted page is a separate `#document` at the
          // bundle root, outside every vertebra, so `#show: rookery`'s
          // document-wide fallback never reaches it: without this the markers were
          // claimed by nothing and rendered as nothing, silently dropping the
          // note's footnotes from its own page.
          //
          // It also puts the block between the body and the footer, which is where
          // it belongs: the note's own apparatus stays attached to the note, and
          // Context/Backlinks remain last as the navigational layer. Typst's stock
          // endnote section would have landed BELOW the footer instead.
          //
          // Walks what it renders — `flat` rather than `rec.body` — so a window
          // this page unfurls contributes its footnotes to its own block rather
          // than being missed. A rendered window wraps its body in `_footnoted` of
          // its own, and that inner wrapper claims its markers before this outer
          // one sees them (the inner-rule-wins fact recorded at `_flatten`), so
          // the two do not fight over a window's footnotes.
          _footnoted(flat)
          // REFERENCES. A minted page renders the note's body, so it renders the
          // note's citations — and until this existed it had no bibliography of its
          // own. A citation with no bibliography FOLLOWING it does not error; it
          // falls back to the nearest PRECEDING one. Minted pages are contributed
          // at the bundle root, after the whole spine, so every minted-page
          // citation was landing in the LAST bibliography on the last vertebra — a
          // sweep block belonging to an unrelated page, which then listed an entry
          // that no citation on that page pointed at. MEASURED.
          //
          // Walks what it renders (`flat`, not `rec.body`) so a window this page
          // unfurls contributes its citations here too.
          //
          // `id` gives the block a stable cross-page address —
          // `ideas/<slug>.html#refs-<slug>`. A plain HTML id, NOT a second
          // declaration of the note's Typst label; see the note at the top of this
          // file on why two elements must never share one label.
          //
          // Before the footer, deliberately: the note's own apparatus stays
          // attached to the note, and Context/Backlinks stay last as the
          // navigational layer.
          // `windows-claim` follows the depth budget, and asks it the same question
          // every comparison in `lib.typ` does — `> 1`, "is there a level left over
          // for a window found in this body" (see `_window-depth`). At the default
          // `minted-depth` is 2, so a window on this page renders, carries a
          // References block of its own, and therefore claims the citations written
          // after it. It was `_window-depth.final() > 0` while the body was built
          // at `depth: auto` and had to change with it: leave it false and the page
          // lists an entry for a citation that the window below it is already
          // listing. The inverse error is the one the note above records — claiming
          // for a window that collapsed, so the page emits no bibliography while
          // still citing, and the citation lands on another minted page's block.
          // MEASURED. At `window-unfurl: 0`, `minted-depth` is 1, the windows on
          // this page collapse and claim nothing, and this correctly goes false.
          _refs-block(_own-cited-keys(flat, windows-claim: minted-depth > 1), card: (bib: bib, gutter: gutter), id: "refs-" + slug)
        },
        )
      }
      #{
        let origin = rec.at("origin", default: none)
        let back = backlinks.at(id, default: ())
        // The note's own page is named by Context and must not be named again
        // by Backlinks. It very often qualifies for both — an index page that
        // holds a note and also `#window`s it links to it directly — but the two
        // sections would then be saying the same thing about the same page,
        // and Context says it more precisely: it links to the note's own
        // anchor there, where a backlink row links to the top of the page.
        // Sorted by handle: the loop above appends in `_page-links()` key
        // order, which depends on which pages compiled this pass, so a
        // narrowed rebuild would otherwise list the same pages differently.
        let back-pages = page-backlinks.at(id, default: ()).filter(h => h != origin).sorted()

        // PER-NOTE OVERRIDE. `rec.display.context`/`rec.display.backlinks` are
        // `auto` unless `#idea(display: (context: .., backlinks: ..))` (or the
        // matching `display-*` flags) set one — see the banner beside `rec` in
        // idea.typ. `auto` falls back to the document-wide
        // `rookery.with(display-context:, display-backlinks:)` setting;
        // `true`/`false` overrides it for this note's page alone.
        let use-context = {
          let v = rec.at("display", default: (:)).at("context", default: auto)
          if v == auto { display-context } else { v }
        }
        let use-backlinks = {
          let v = rec.at("display", default: (:)).at("backlinks", default: auto)
          if v == auto { display-backlinks } else { v }
        }
        let use-parents = {
          let v = rec.at("display", default: (:)).at("parents", default: auto)
          if v == auto { display-parents } else { v }
        }
        let use-children = {
          let v = rec.at("display", default: (:)).at("children", default: auto)
          if v == auto { display-children } else { v }
        }
        let use-ancestors = {
          let v = rec.at("display", default: (:)).at("ancestors", default: auto)
          if v == auto { display-ancestors } else { v }
        }
        let use-descendants = {
          let v = rec.at("display", default: (:)).at("descendants", default: auto)
          if v == auto { display-descendants } else { v }
        }

        // Both parts are the SAME shape — a titled section, heading first —
        // so the stylesheet can treat them as one thing and lay them out
        // side by side. Neither is a special case of the other: "written
        // here" and "pointed at from here" are two answers to the same
        // question about where a note sits.
        let section(class, role, title, body) = html.elem(
          "div",
          attrs: (class: class, data-rookery: role),
          html.elem("h2", attrs: (class: _c("footer-title"), data-rookery: "footer-title"), title) + body,
        )

        // Each part is omitted, not left blank, when it has nothing to say —
        // no origin (a note registered where no page published a handle), no
        // backlinks (nothing points here yet) — and the whole footer with them.
        // A row naming a PAGE. A page cannot literally be a `#window` — there is
        // no note behind it to fold open — so it is a plain link, but it wears
        // the row shape `#window` gives a note (`.idea-page-row` carries the same
        // left rule and indent as `.idea-window`). Both places a page appears
        // use this, so Context and the page half of Backlinks cannot drift.
        let page-list(rows) = html.elem(
          "ul",
          attrs: (class: _c("page-list"), data-rookery: "page-list"),
          rows.map(r => html.elem("li", attrs: (class: _c("page-row"), data-rookery: "page-row"), r)).join(),
        )

        // Context reads as one entry under its heading, exactly as a backlink
        // does — not as a banner across the top. It links to the note's own
        // anchor on that page rather than to the top of it.
        //
        //
        // ALWAYS THE PAGE, never a window of the containing note. A note nested
        // inside another was tried here and reverted: Context answers "where was
        // this hatched", and the answer is the vertebra it was written on, whether
        // or not another note happens to enclose it. A window would answer a
        // different question and bury this one.
        //
        // BUILT FROM `_page-href` PLUS `id` AS A FRAGMENT, not from
        // `link(label(id), ..)` — the note's own anchor on the origin page
        // carries `id` as its literal HTML `id` attribute (see `#idea`'s own
        // figure), so this needs no Typst label search at all. That search is
        // what `page-rows` below (the backlinks half of this same footer)
        // already avoids the same way. `link(label(id), ..)` still works when
        // `id` is derived rather than pinned — a title slug's collision
        // suffix, or an unnamed note's own content-derived slug and digest —
        // but Typst's own cross-#document label resolution for a
        // DYNAMICALLY COMPUTED label needs the whole spine's worth of state to
        // have settled first — MEASURED: two derived-id notes minted from
        // one vertebra of a multi-vertebra spine took more attempts to resolve
        // that way than Typst allows. A plain computed href needs none of
        // that: `origin` and `id` are both already-resolved strings by the
        // time this runs.
        // Falls back to `label(id)` only where `_page-href` cannot answer at
        // all (the combined PDF target, where a fragment means nothing
        // anyway) rather than changing behavior there.
        // BUILT FROM `_page-href` PLUS `id` AS A FRAGMENT, not from
        // `link(label(id), ..)` — the note's own anchor on the origin page
        // carries `id` as its literal HTML `id` attribute (see `#idea`'s own
        // figure), so this needs no Typst label search at all. That search is
        // what `page-rows` below (the backlinks half of this same footer)
        // already avoids the same way. `link(label(id), ..)` still works when
        // `id` is derived rather than pinned — a title slug's collision
        // suffix, or an unnamed note's own content-derived slug and digest —
        // but Typst's own cross-#document label resolution for a
        // DYNAMICALLY COMPUTED label needs the whole spine's worth of state to
        // have settled first — MEASURED: two derived-id notes minted from
        // one vertebra of a multi-vertebra spine took more attempts to resolve
        // that way than Typst allows. A plain computed href needs none of
        // that: `origin` and `id` are both already-resolved strings by the
        // time this runs.
        // Falls back to `label(id)` only where `_page-href` cannot answer at
        // all (the combined PDF target, where a fragment means nothing
        // anyway) rather than changing behavior there.
        let context-part = if origin == none or not use-context { [] } else {
          let context-href = _page-href(origin, here: page-at.handle)
          let context-dest = if context-href != none { context-href + "#" + id } else { label(id) }
          section(_c("context"), "context", [Context],
            page-list((link(context-dest, _handle-title(origin, mode: page-titles)),)))
        }

        // Parents and Children are a SPECIAL KIND OF BACKLINK, not an
        // ordinary one — a `from:` antagonism, not a link written in prose —
        // so they are listed first within Backlinks, each window wearing a
        // "parent"/"child" pill in its hat (when `show-parent-tag`/
        // `show-child-tag` allow), rather than argued into ordinary backlinks
        // by coincidence of also being linked in prose. Parents answers "what
        // was this produced out of": the ids `#idea`'s own `from:` resolved,
        // read straight off this note's record. Children answers the inverse
        // — "what was produced out of this" — from `produced-from`, built
        // above next to `backlinks`.
        let parents = if not use-parents { () } else { rec.at("from", default: ()).filter(p => p in merged) }
        let children = if not use-children { () } else { produced-from.at(id, default: ()) }
        // One id per group, kept in its first (highest) group: a note that is
        // both a parent and an ordinary backlink (its body also links here in
        // prose) is listed once, as a parent — `from:` is the more specific
        // claim about the relationship.
        // `descends:` is the ordering relation and is listed after Parents and
        // Children, with Ancestors read off this record and Descendants off
        // `descended-by`. De-duplicated the same way: first group wins.
        let ancestors = if not use-ancestors { () } else {
          rec.at("descends", default: ()).filter(a => a in merged)
        }
        let descendants = if not use-descendants { () } else { descended-by.at(id, default: ()) }
        let marked = parents + children.filter(c => c not in parents)
        let marked = marked + ancestors.filter(a => a not in marked)
        let marked = marked + descendants.filter(d => d not in marked)
        let ancestors = ancestors.filter(a => a not in parents and a not in children)
        let descendants = descendants.filter(d => d not in parents and d not in children and d not in ancestors)
        // `use-backlinks` gates ONLY the ordinary, unmarked half of this
        // section — a parent or child still appears with `display-backlinks:
        // false`, because that flag answers "does this note's body get
        // backlinked", not "does its `from:` graph get shown".
        let plain-back = if not use-backlinks { () } else { back.filter(b => b not in marked) }
        let gated-back-pages = if not use-backlinks { () } else { back-pages }

        let relation-window(bare-id, role) = window(
          (bare-id,), folded: true, unfurl: 1,
          relation: if (role == "parent" and show-parent-tag) or (role == "child" and show-child-tag) or (role == "ancestor" and show-parent-tag) or (role == "descendant" and show-child-tag) { role } else { none },
        )

        let backlinks-part = if (
          parents.len() == 0 and children.len() == 0 and ancestors.len() == 0 and descendants.len() == 0 and plain-back.len() == 0 and gated-back-pages.len() == 0
        ) { [] } else {
          let parent-rows = parents.map(p => relation-window(p.trim(_pfx(), at: start), "parent")).join()
          let child-rows = children.map(c => relation-window(c.trim(_pfx(), at: start), "child")).join()
          let ancestor-rows = ancestors.map(a => relation-window(a.trim(_pfx(), at: start), "ancestor")).join()
          let descendant-rows = descendants.map(d => relation-window(d.trim(_pfx(), at: start), "descendant")).join()
          // FOLDED and `unfurl: 1`, always: a backlink list is an index of what
          // points here, and a reader following one wants to see which notes
          // those are before reading any of them in full. `unfurl` is pinned
          // for the same reason `folded` is, and NOT left at `auto` — a
          // document that set `window-unfurl` to unfurl its prose would
          // otherwise unfurl every entry of every index too, several levels
          // into notes the reader has not chosen yet. MEASURED on a
          // `window-unfurl: 2` project: `ideas/leaf.html`'s Backlinks showed
          // its one entry (Mid) unfurled down to a window of Leaf — the very
          // page it was on. `window` takes bare names and re-adds the prefix
          // itself, hence the trim.
          //
          // `unfurl: 1`, NOT `0` (see `_window-depth` for the scale): `1`
          // renders each entry once and unfurls nothing inside it. `0` means
          // "no transclusion at all", which would turn this whole list into
          // bare links.
          let note-rows = if plain-back.len() == 0 { [] } else {
            window(plain-back.map(b => b.trim(_pfx(), at: start)), folded: true, unfurl: 1)
          }
          // Pages come after the notes: a note is the more specific answer to
          // "what points here", and a page entry means only that the link was
          // written outside any note on it.
          // Each href in its OWN `context`, deferred to where the row actually
          // renders. `_page-href` measures depth from `state("rheo-handle")`,
          // and out here — in the loop that BUILDS the pages, at the bundle
          // root — that state still holds the last spine vertebra's handle,
          // not the minted page's. MEASURED: computed eagerly it emitted
          // `index.html` from `ideas/rookery.html`, one level short. A nested
          // context resolves after `rheo-document` has published this page's
          // own handle, which is why `#window`'s permalinks were right all along.
          let page-rows = if gated-back-pages.len() == 0 { [] } else {
            page-list(gated-back-pages.map(handle => context {
              let href = _page-href(handle, here: page-at.handle)
              let shown = _handle-title(handle, mode: page-titles)
              if href == none { shown } else { link(href, shown) }
            }))
          }
          section(_c("backlinks"), "backlinks", [Backlinks], parent-rows + child-rows + ancestor-rows + descendant-rows + note-rows + page-rows)
        }

        if context-part != [] or backlinks-part != [] {
          html.elem(
            "footer",
            // Themed in its own right: the footer is a SIBLING of the <h1>
            // above, not a descendant, so it inherits nothing from it.
            attrs: _themed((class: _c("footer"), data-rookery: "footer")),
            context-part + backlinks-part,
          )
        }
      }
      // The beacon itself. Skipped when `syndicate` is off (the default), and
      // skipped per-note when the note has no `created` date: feeds drops an
      // undated entry anyway (Atom's `<updated>` is required, and Typst cannot
      // stat a file to invent one), so emitting one here would only produce an
      // entry the feed silently discards.
      // Skips the BEACON only — the page above is still minted regardless.
      //
      // Field mapping, matched to what `.marrow.typ`'s own `rheo-document`
      // call below is given, so beacon and page cannot drift apart:
      //   - `id`: the note's full id, unique because it keys the registry.
      //   - `page`: `page-at.file` — the exact path/expression this loop
      //     passes `rheo-document` as its own output path (see below), not a
      //     second, independently-derived call to `_note-file`/`_note-path`.
      //   - `title`: `slug` when the note has no title, matching the
      //     `rheo-document(title: ...)` call below, so a titleless note
      //     syndicates under the name its own page shows; otherwise the
      //     title flattened to a string with `_plain` (feeds's `items()`
      //     requires a `str`, not content).
      //   - `categories`: `rec.at("tags", ..).keys()` with a default, not
      //     `rec.tags`, so a stale record cannot hard-fail this. `.keys()`
      //     because the store is a DICTIONARY and a feed category
      //     is a tag NAME — every key, valued tags included.
      //   - `published`: the note's `created`.
      //   - `updated`: `_syndicate-updated`, which is the project's
      //     `syndicate: (updated: ..)` function if given, else `created`.
      //     Atom requires it.
      #let upd = _syndicate-updated(syndicate, rec)
      #if _syndicate-on(syndicate) and rec.created != none and upd != none {
        [#metadata((
          id: id,
          // A LABEL again, for the same reason as `rheo-document(title:)` below: a
          // feed entry names the note, it does not render it. Resolved live, as
          // `ideas()` does, so a reference in the title reads as its target's name
          // rather than as nothing; the stored `label` was flattened with no
          // registry to resolve against. A plain `str`, as feeds's `items()` requires.
          title: _rec-label(rec, _ref-text-live, fallback: slug),
          page: page-at.file,
          published: rec.created,
          updated: upd,
          categories: rec.at("tags", default: (:)).keys(),
        ))#label("feeds:item")]
      }
    ]

    // `id` is the note's full id (`idea:rookery`), which is what a template
    // wants as its "which page am I on" key — the same string `#window` and
    // `@idea:rookery` name it by. `note` is the registry record, so a template
    // can reach the title, dates, origin and outbound links without querying
    // anything.
    rheo-document(
      page-at.file,
      handle: page-at.handle,
      format: "html",
      // THE BROWSER TAB, so a LABEL rather than the authored title: this is never
      // rendered beside the note's body, which is what makes a derived name safe
      // here and wrong on the `<h1>` above (see `#idea`'s title-vs-label banner).
      // A titleless note's page is therefore called by its opening words instead
      // of by `1`. `slug` survives as the fallback for a note whose label is
      // somehow absent. Resolved through `_ref-text-live` rather than read
      // straight off the stored record, so a title holding a reference names
      // the note it points at here too, instead of contributing the empty
      // string `_plain` (the registration-time projection) gives a `ref`.
      title: {
        // LIGAMENTS: `_ref-text-live` reads `_reg-final()` — `rec`'s own
        // title may reference a note on a vertebra that did not run this
        // pass, same reason every other `_ref-text-live` call site in this
        // package resolves this way.
        let l = _rec-label(rec, _ref-text-live)
        if l == none or l == "" { slug } else { l }
      },
      // Restarts the footnote/sidenote block counter (`_fn-block`, state.typ)
      // at the start of this page, so a narrowed rebuild assigns the same ids
      // a full build would.
      //
      // The `<rheo-mint:owner>` metadata is what rheo's `rheo-document(owner:)`
      // would emit (docs/contract.md, "Minted pages under narrowed rebuilds"),
      // written out here instead so this package still compiles on a rheo that
      // predates that parameter, which ignores the metadata.
      {
        _fn-block.update(0)
        if tpl == none { page } else { tpl(id: id, note: rec, page) }
        let owner = rec.at("origin", default: none)
        if owner != none [#metadata((path: page-at.file, owner: owner)) <rheo-mint:owner>]
      },
    )
  }

  // THE LANDING PAGE, on by default; opt out with
  // `#show: rookery.with(index-page: false)`.
  //
  // `ideas/` is the parent directory of every permalink this file mints and the
  // URL a reader will guess, and without this it is a 404 (or a raw directory
  // listing on a server that allows one). Opt out if a project has its own
  // index and doesn't want a second one published under it.
  //
  // `_dir()`, never the literal "ideas", for the same reason the loop above
  // takes its paths from `_note-page` — a project running
  // `#show: rookery.with(prefix: "note")` mints at the paths lib.typ links to,
  // and a hardcoded directory here would put the index somewhere else.
  //
  // ROWS BUILT FROM `ideas()`, not from `#ideas-outline`. The outline links each
  // row to the note's ANCHOR on the vertebra that authored it
  // (`../index.html#loc-1`), which is right for a table of contents sitting on
  // that page and wrong for this one: `ideas/index.html` is the index OF the
  // minted pages, so its rows must point AT them.
  //
  // BUT NOT FROM `ideas()`'s OWN `href`, and this is the trap. `href` is
  // `_note-href`, which measures depth from `state("rheo-handle")` — and `ideas()`
  // is called HERE, at marrow scope, OUTSIDE the `rheo-document` below. The state
  // still holds the last spine vertebra's handle, which is depth 0, so every href
  // came back `ideas/<slug>.html`: right for a page at the site root, and from
  // `ideas/index.html` a resolution to `ideas/ideas/<slug>.html`. MEASURED on a
  // 82-note site: all 82 rows 404. The same hazard, seen from the other side, is
  // the comment above the backlink list further up this file — a nested `context`
  // resolves after `rheo-document` has published this page's own handle, which is
  // why `#window`'s permalinks were always right.
  //
  // The fix is not a nested `context` here, though it would work: this page is the
  // deepest document in the bundle, and a site whose introspection chain is
  // already near Typst's five-iteration cap cannot spare the round. It does not
  // need one. Every minted note page is a SIBLING of this one — both live under
  // `_dir()` — so the correct href is the note's bare file basename, with no
  // depth arithmetic and no state to read at all. `_note-page` is the same helper
  // the mint loop above takes its paths from, so the rows still cannot drift from
  // what was minted.
  //
  // It wears `#ideas-outline`'s classes — `.idea-outline`, `.idea-outline-row`,
  // `.idea-tag-<tag>` — so the stylesheet already knows this page and it needs
  // no CSS of its own. Not a folded `#window` per note: a folded window over
  // EVERY note on one page is the shape that made a real site's homepage 5.1 MB.
  //
  // ID ORDER, which is what `ideas()` returns. The outline's spine order reads
  // better and is not reachable here without the anchors that come with it.
  //
  // `note: (:)` for the template, and `id: none`: this page is the rookery, not
  // a note, so a fabricated record would be a lie a template could act on. A
  // template that assumes a string id fails here — `demo/rheo/content/lib.typ`
  // shows the two-line branch that handles it.
  // The index lists only standalone pages, so `standalone-pages: false` drops it too.
  // Writes the static JSON API (opt-in `export: true`); its contract is the
  // "JSON API" section of core's readme.
  if _export.final() {
    let full = ideas(values: true).map(idea-event).sorted(key: i => i.name)
    let summaries = full.map(idea-summary)
    let api = "rookery/api/"
    let enc = x => json.encode(x, pretty: false)
    asset(api + "manifest.json", enc((
      api: 1,
      schema: IDEA-SCHEMA-ID,
      count: full.len(),
      kinds: full.map(i => i.kinds).flatten().dedup().sorted(),
      capabilities: ("index", "idea", "tag"),
    )))
    asset(api + "index.json", enc((api: 1, count: full.len(), ideas: summaries)))
    for i in full { asset(api + "ideas/" + _api-segment(i.name) + ".json", enc(i)) }
    for t in summaries.map(s => s.tags).flatten().dedup().sorted() {
      let hits = summaries.filter(s => t in s.tags)
      asset(api + "tags/" + _api-segment(t) + ".json", enc((api: 1, tag: t, count: hits.len(), ideas: hits)))
    }
  }

  if _index-page.final() and standalone-pages and merged.len() > 0 {
    // NOT `.filter(e => e.href != none)` any more, even though `e.href` (an
    // `ideas()` row's `_note-href`) is exactly the UNMINTED GUARD that reads
    // as — `_note-href` returns `none` under plain `typst compile` and under
    // the combined-PDF target, where no per-note page exists to link to.
    // This whole block is unreachable under either: `.marrow.typ` is spliced
    // in only where rheo mints HTML/EPUB pages (this file's own banner), so
    // by the time `_index-page.final()` gates us in, every registry entry
    // already gets a page and the guard never once triggers. Evaluating
    // `e.href` anyway costs a `state("rheo-handle")` read per row for
    // nothing — the exact stale read the banner above `rows` warns about,
    // just for a value this filter throws away, and one Typst reports as
    // "did not converge" the moment a titleless note anywhere in the spine
    // needs `context` to name its own id. Dropping the filter removes that
    // read entirely instead of merely tolerating its staleness.
    let rows = ideas()
    let page = [
      // The per-tag theme, as on every minted note page above: this page gives
      // every row the `idea-tag-<tag>` classes, and carries the search modal
      // whose chips wear them too.
      #tag-style
      // No permalink tab: this page is the rookery, not a note, and there is
      // nothing for it to permalink to. `_head` still wraps the heading so the
      // page carries the same `.idea-head` container — and the same themed
      // border — every minted note page does.
      #_head([], html.elem("h1", attrs: (class: _c(""), data-rookery: "idea"), [Ideas]), attrs: _themed((:)))
      #html.elem("p", attrs: (data-rookery: "index-count", class: _c("index-count")), [#rows.len() ideas])
      #html.elem(
        "ul",
        attrs: (data-rookery: "outline", class: _c("outline")),
        rows
          .map(e => {
            // `created`, the same date the minted page's own hat uses, so one
            // note does not date itself two ways on two pages. A note without
            // one shows none, rather than a blank element the stylesheet would
            // still space.
            let when = e.at("created", default: none)
            let visible = _visible-tags(e.tags)
            html.elem(
              "li",
              // `e.tags` is an `ideas()` row's field, which is ALREADY a flat
              // array of names — no `.keys()` here. The dictionary lives on
              // the registry record, not the row. Invisible tags drop out
              // here too.
              attrs: (data-rookery: "outline-row")
                + _tags-attr(visible)
                + (class: ((_c("outline-row"),) + visible.map(t => _c("tag-" + t))).join(" ")),
              // The BASENAME, not `e.href`: a sibling under `_dir()`, so no
              // depth arithmetic and no `state("rheo-handle")` read — which at
              // this scope would be the last spine vertebra's, not this page's.
              // `e.label` — an index row NAMES the note. Never empty (it falls back
              // to the note's own name), so there is no branch left here at all.
              link(_note-page(e.id).slug + ".html", e.label)
                + if when == none { [] } else {
                  html.elem("span", attrs: (data-rookery: "date", class: _c("date")), when.display("[year]-[month]-[day]"))
                },
            )
          })
          .join(),
      )
    ]
    rheo-document(
      _dir() + "/index.html",
      handle: _dir() + ":index",
      format: "html",
      title: "Ideas",
      // Restarts the footnote/sidenote block counter (`_fn-block`, state.typ)
      // at the start of this page, so a narrowed rebuild assigns the same ids
      // a full build would.
      _fn-block.update(0) + if tpl == none { page } else { tpl(id: none, note: (:), page) },
    )
  }
}
