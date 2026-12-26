// Where a note's page lives, spelled three ways: the file rookery mints, the
// href from HERE, and the path from the SITE ROOT. `#idea-href` and
// `#idea-path` are the public pair, kept with the private helpers they wrap.

#import "base.typ": *
#import "state.typ": *

// `.marrow.typ` mints one page per note through this same function, so the
// two sides cannot drift. The extension is literally "html" even under
// EPUB (`ext` is "xhtml" there): `.marrow.typ` passes `document()` that
// literal path regardless of format. `_dir()` (state.typ) keeps
// `<dir>/<slug>.html` and `<dir>:<slug>` mirrors of each other.
#let _note-file(id) = _dir() + "/" + id.trim(_pfx(), at: start) + ".html"

// Must be called from inside `context`: `_pfx` reads the prefix state.
#let _note-page(id) = {
  let slug = id.trim(_pfx(), at: start)
  (slug: slug, file: _note-file(id), handle: _dir() + ":" + slug)
}

// Depth-relative href from the CURRENT page to a note's page, or `none` when
// none is minted (plain `typst compile`, or rheo's combined-PDF target) —
// callers then fall back to `#link(label(id))`. Mirrors rheo's cross-vertebra
// rule: the handle comes from `state("rheo-handle")`, each `:` level costs
// one `../`. `handle: auto` reads that state itself; a caller that already
// resolved its own handle passes it through instead, since
// `state("rheo-handle")` is unstable on a second same-context read
// once two auto-numbered notes share a vertebra.
#let _note-href(id, handle: auto) = {
  // `standalone-pages: false` (template.typ): no page is minted, so none to
  // point at.
  if not _standalone-pages.final() { return none }
  let c = _rheo-ctx()
  if c == none or c.at("ext", default: none) == none { return none }
  let h = if handle != auto { handle } else { state("rheo-handle").get() }
  if type(h) != str { return none }
  _rel-prefix(h) + _note-file(id)
}

// Shared href resolution: `hyperlink-target-minted: true` prefers the note's
// minted page, falling back to the Typst label when none is minted; `false`
// forces that fallback always. Handed to rheo UNRESOLVED, as
// `rheo-page:<handle>`, because a note body is REPLAYED onto every
// transcluding `#window` and its own minted page — where `_note-href`'s
// per-context read would collapse to one shared value on a non-converging
// document — and a show rule on the enclosing `#document` re-applies
// correctly per realization instead. A STRING, not a label: Typst 0.15
// attaches labels syntactically, so only rheo, synthesizing bundle source in
// Rust, can mint the real anchor. REQUIRES the rheo that rewrites this
// scheme; an older rheo ships the literal `rheo-page:…` string.
// LIGAMENTS: `query(label(id))` is a SAFE existence test, unlike touching
// `it.element` (hyperlink.typ) or laying out `link(label(id))` itself — a
// label genuinely absent from this compile returns an empty match here
// rather than panicking "label does not exist". Must be called from inside
// `context`, same as `_resolve-dest` itself.
#let _label-exists(id) = query(label(id)).len() > 0

#let _resolve-dest(id, hyperlink-target-minted) = {
  let c = _rheo-ctx()
  // `standalone-pages: false` (template.typ) leaves no page to route to, so
  // the in-context anchor is the only destination, `hyperlink-target-minted`
  // or not.
  let minted-route = _standalone-pages.final() and c != none and c.at("ext", default: none) != none
  if not hyperlink-target-minted {
    // LIGAMENTS: the caller asked for the in-context anchor specifically,
    // but on a narrowed compile a ligament-known note's anchor may not
    // exist in THIS compile at all — its vertebra did not run, so
    // `label(id)` would hard-fail the moment it is laid out. The minted-page
    // route is the only destination ligaments can still resolve, so fall
    // back to it rather than handing back an unresolvable label. Unchanged
    // for a note whose anchor IS present here (the ordinary case, and every
    // full build): `label(id)` still wins. With `standalone-pages: false`
    // `minted-route` is off, so a ligament-known note whose anchor is absent
    // from a narrowed compile has no destination here at all: that case is
    // left unsolved.
    if minted-route and not _label-exists(id) {
      return "rheo-page:" + _dir() + ":" + id.trim(_pfx(), at: start)
    }
    return label(id)
  }
  if not minted-route { return label(id) }
  "rheo-page:" + _dir() + ":" + id.trim(_pfx(), at: start)
}
//   #context idea-key("etal")   // -> "idea:etal"
// The label name for a note: the configured prefix plus the normalized
// name — the same string that is the Typst label, the registry key, and the
// key `#tag-data` returns a note's dictionary under. Needs `#context`, same
// as `idea-href`/`idea-path` below, which both compose it. Public so a
// caller building a `label(..)` or a `#tag-data()` lookup does not have to
// hardcode the prefix, which a project can change.
#let idea-key(name) = _pfx() + _norm(name)

//   #context idea-href("etal")   // -> "../ideas/etal.html", or none
// Public because `@rookery/search` builds links to minted pages. RELATIVE TO
// WHERE IT IS CALLED — a caller must not cache the result across pages. An
// excluded note has no page: `none`, or a panic under `rookery-boundary=error`.
#let idea-href(name) = {
  let id = idea-key(name)
  if id in _excluded-ids.final() {
    _cross-boundary("idea-href", id)
    return none
  }
  _note-href(id)
}

//   #context idea-path("etal")   // -> "ideas/etal.html", or none
// The same page, from the site root — for a caller with none of its own.
#let _note-path(id) = {
  let c = _rheo-ctx()
  if c == none or c.at("ext", default: none) == none { return none }
  _note-file(id)
}
#let idea-path(name) = _note-path(idea-key(name))
