// Everything with no rookery dependency of its own: whether we are compiling
// under rheo and to what, plus a re-export of `pure.typ`. EVERY OTHER MODULE
// IMPORTS THIS ONE, and this imports only `pure.typ`, keeping the graph a
// DAG — a cycle would surface as an unresolvable name, not a warning.

// `std.target()` reports EPUB as "html", unlike rheo's own context. Used
// over a bare `target()` (rheo-injected, vertebra scope only).
#let _rheo-ctx() = sys.inputs.at("rheo-context", default: none)

// The spine, as a list of vertebra dictionaries. Read from rheo's spine store
// (`sys.inputs.rheo-spine`) when it exists, else from `rheo-context`, so the
// reader works on a rheo that keeps the spine in either place.
#let _rheo-spine-flat() = {
  let s = sys.inputs.at("rheo-spine", default: none)
  if s != none { s.get("spine-flat") } else {
    let c = _rheo-ctx()
    if c == none { () } else { c.at("spine-flat", default: ()) }
  }
}

#let _target() = {
  let c = _rheo-ctx()
  if c != none and "target" in c { c.target } else { std.target() }
}

// `pure.typ` holds the functions pure in their arguments, carrying none of
// this file's scope-capture ordering. The wildcard RE-EXPORTS to anything
// importing `lib.typ` in turn. RELATIVE import: unlike `.marrow.typ`,
// spliced into rheo's bundle root, this resolves against the package's own dir.
#import "pure.typ": *

// `.marrow.typ` imports THIRTY-EIGHT names from `"@rookery/core:0.2.2"`,
// thirty-six underscore-private and load-bearing — a broken marrow mints no
// pages but fails silently. RENAME OR RE-SIGN ONLY WITH `.marrow.typ`:
//   _registry-final       note store, built by one query-and-loop; marrow mints pages from it, inverts links
//   _note-page           slug + minted path + handle for one note
//   _pfx                 prefix stripped off a backlink id for `#window`
//   _head                per-page <head> contributions
//   _permalink           a note's `[idea:x]` permalink
//   _permalink-tab       the permalink tab reused on a note's minted page
//   _themed              document theme as inline custom props
//   _handle-title        human title of a vertebra's handle
//   _page-titles         spine title vs. the page's own path
//   _page-links          notes a given page links to
//   _page-href           depth-relative href between two pages
//   _body-at             a note's body at a nested-window budget
//   _footnoted           wraps a body with its own Footnotes block
//   _footnote-mode       the project's "vertical"/"horizontal" choice, for
//                        the page-top mode marker CSS keys the split off
//   _margin-cite         the ONE `show cite:` rule a minted page installs
//   _refs-block          References block for a set of citation keys
//   _own-cited-keys      keys a body cites, minus the windowed ones
//   _window-depth        nested-window budget state
//   _idea-page-template  the project's own minted-page template, if any
//   _visible-tags        tag names minus invisible ones, for index rows
//   window               public; backlinks render as folded windows
//
// Not gathered beside their definitions: moving them would break the closures.

// The human title of the vertebra a handle names, from `rheo-context`'s
// spine-wide `spine-flat` — needs no `ctx:`, no `query()`. `mode` is passed
// in, not read off `_page-titles`, since a state read here would tie the
// value to layout. `"path"` drops the content dir by MATCHING THE HANDLE's
// first segment: a landing page's handle is its own directory.
#let _handle-title(handle, mode: "title") = {
  let c = _rheo-ctx()
  if c == none { return handle }
  for v in _rheo-spine-flat() {
    if v.at("handle", default: none) == handle {
      let title = v.at("title", default: handle)
      if mode != "path" { return title }
      let path = v.at("path", default: none)
      if path == none { return title }
      let stem = if path.ends-with(".typ") { path.slice(0, -4) } else { path }
      let segs = stem.split("/")
      let from = segs.position(s => s == handle.split(":").first())
      return if from == none { stem } else { segs.slice(from).join("/") }
    }
  }
  handle
}

// `spine-flat` lists the vertebrae the author wrote, not the per-note pages
// `.marrow.typ` mints, else a minted page's links get harvested as backlinks.
#let _is-vertebra(handle) = {
  let c = _rheo-ctx()
  if c == none { return false }
  _rheo-spine-flat().any(v => v.at("handle", default: none) == handle)
}

// A note carrying an excluded tag is ABSENT, not hidden: `#idea` never
// builds its marker. Reads `sys.inputs` directly (no `#context`) because the
// gate sits ABOVE the `figure(kind: IK)` marker that several sites walk
// structurally before realization, where a `#context` node's children don't
// yet exist. Channels compose as `excluded = (declared UNION rookery-exclude)
// MINUS rookery-include`: the declared list is the CD baseline,
// `rookery-include` restores notes for a dev build, `rookery-exclude` carves
// a further subsection. Both channels are `sys.inputs` keys, set by `--input`
// on either `typst compile` or `rheo compile`.

// One `sys.inputs` key as an array of tag names, or `()` when absent. DEFINED
// AT THE BOTTOM: `_split-tag-list` reaches this file only via the import above.
#let _input-tags(key) = {
  let v = sys.inputs.at(key, default: none)
  if v == none { return () }
  assert(
    type(v) == str,
    message: "@rookery/core: `--input " + key + "` must be a string of comma- "
      + "or space-separated tag names — got " + repr(v),
  )
  _split-tag-list(v)
}

// The final excluded set, per the formula above; `declared` accepts the same forms `#idea`'s `tags:` does.
#let _resolve-excluded(declared) = {
  let d = _norm-tags(declared).keys()
  let add = _input-tags("rookery-exclude")
  let drop = _input-tags("rookery-include")
  (d + add).dedup().filter(t => t not in drop)
}

// What a reference to an excluded note does: `strip` (the default) degrades
// it in place, `error` fails the build. Read through `_cross-boundary`.
#let _boundary() = {
  let v = sys.inputs.at("rookery-boundary", default: "strip")
  if v not in ("strip", "error") {
    panic("@rookery/core: rookery-boundary must be \"strip\" or \"error\" — got " + repr(v))
  }
  v
}

// Called where `fn` meets the excluded note `id`, just before it degrades:
// panics under `rookery-boundary=error`, returns nothing under `strip`.
#let _cross-boundary(fn, id) = {
  if _boundary() == "error" {
    panic("@rookery/core: #" + fn + " references excluded note '" + id
      + "' (rookery-boundary=error)")
  }
}

// Whether named silos exclude a note from this build. `silos` maps a silo name
// to `(tags:, kinds:, fallback:)`, all optional; `--input rookery-silo=` names
// the silos the build admits. No selection means no filtering. Under a
// selection the note belongs to the first silo, in dictionary order, sharing a
// tag with `tag-keys` or naming one of `kinds` (each a kind's full id or its
// `$defs` name), else to the fallback silo. No silo at all panics, so an
// untagged note is hidden rather than published. Context-free for the same
// reason `_resolve-excluded` is. `who` names the note in a panic: a string,
// or a function returning one, so a title is flattened only when it is needed.
#let _silo-excluded(silos, tag-keys, kinds, who) = {
  let selected = _input-tags("rookery-silo")
  if selected.len() == 0 { return false }
  assert(
    silos != none,
    message: "@rookery/core: silos: rookery-silo is set but this idea was "
      + "minted without silos: — bind them once with `idea.with(silos: ..)`",
  )
  assert(
    type(silos) == dictionary,
    message: "@rookery/core: silos must be a dictionary from silo name to "
      + "(tags:, kinds:, fallback:) — got " + repr(silos),
  )
  let fallback = none
  for (name, entry) in silos {
    assert(
      type(entry) == dictionary,
      message: "@rookery/core: silos: entry `" + name + "` must be a "
        + "dictionary of tags:, kinds: and fallback: — got " + repr(entry),
    )
    let unknown = entry.keys().filter(k => k not in ("tags", "kinds", "fallback"))
    assert(
      unknown.len() == 0,
      message: "@rookery/core: silos: entry `" + name + "` has unknown key(s) "
        + repr(unknown) + " — only tags:, kinds: and fallback: are read",
    )
    for key in ("tags", "kinds") {
      let v = entry.at(key, default: ())
      assert(
        type(v) == array and v.all(x => type(x) == str),
        message: "@rookery/core: silos: entry `" + name + "`'s " + key
          + ": must be an array of strings — got " + repr(v),
      )
    }
    let fb = entry.at("fallback", default: false)
    assert(
      type(fb) == bool,
      message: "@rookery/core: silos: entry `" + name + "`'s fallback: must "
        + "be a bool — got " + repr(fb),
    )
    if fb {
      assert(
        fallback == none,
        message: "@rookery/core: silos: more than one silo is marked fallback ("
          + fallback + ", " + name + ")",
      )
      fallback = name
    }
  }
  let kind-names = kinds + kinds.map(k => k.split("#/$defs/").last())
  let silo = silos.pairs().find(((_, e)) => (
    tag-keys.any(t => t in e.at("tags", default: ()))
      or kind-names.any(k => k in e.at("kinds", default: ()))
  ))
  let silo = if silo != none { silo.first() } else { fallback }
  if silo == none {
    panic("@rookery/core: silos: idea '"
      + (if type(who) == function { who() } else { who })
      + "' matches no silo and no silo is marked fallback")
  }
  silo not in selected
}
