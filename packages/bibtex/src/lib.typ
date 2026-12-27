// @rookery/bibtex — a BibTeX reader and a `#citation` note constructor for
// @rookery/core notes.
//
// `bibtex(src, mint:, tag:, keywords:, show-fields:, only:)` parses one
// or more `.bib` sources once and closes over the result, returning:
//
//   bib:      the parsed dictionary, `key -> (field: value, ..)`
//   entry:    key -> that entry, asserting the key exists
//   fields:   (key, show-fields: auto) -> its fields, as the HTML `<dl>`
//             `fields-block` builds; `show-fields` falls back to the
//             factory's own when omitted
//   citation: (key, title: auto, tags: none, display-tags: true, ..) -> a note,
//             titled from the entry unless `title:` overrides it
//   all:      (skip: none) -> mints every entry NOT already claimed by a
//             hand-written `citation` call, once per document (see
//             `claim.typ`). `skip:` names the claimed keys lexically —
//             callers who already know them this way skip the late
//             `_claimed.final()` read and its extra convergence pass.
//
// `src` may be a single string or an array of strings — several `.bib` exports
// read as one bibliography, joined with a newline between members so a file
// ending mid-token cannot fuse into the next file's first token.
//
// `parse-bib`, `bib-chunks`, `parse-entry`, `bib-title`, `cite-key`,
// `fields-block` and `keyword-tags` are re-exported so a consumer can reach
// the parts directly rather than only through the factory.

// `_norm-tags` IS ONE OF CORE'S PRIVATE NAMES, imported deliberately: merging keyword
// tags into the caller's own needs both sides to be dictionaries, and `tags:` accepts a
// string, an array or a dictionary. Core has no public equivalent, and a local copy of
// its normalisation would drift silently the day core accepts a fifth shape — where
// this import breaks loudly, at compile time, if the name ever moves.
#import "@rookery/core:0.2.2": idea as _core-idea, tag-data, _merge-base-tags, _norm-tags
#import "parse.typ": *
#import "format.typ": *
#import "view.typ": *
#import "claim.typ": *
#import "keywords.typ": *
#import "kind.typ": *
#import "standard.typ": citation-to-csl

#let _KEYWORDS-MODES = (none, "all", "existing")

// The bibliographic facts of one entry as `citation-*` tags. Values are the
// raw BibTeX strings; a field the entry lacks writes no tag.
#let citation-tags(key, e) = {
  let out = (citation-key: key, citation-type: e.at("entry-type"))
  let container = e.at("journal", default: e.at("booktitle", default: none))
  let fields = (
    author: e.at("author", default: none),
    editor: e.at("editor", default: none),
    translator: e.at("translator", default: none),
    year: e.at("year", default: none),
    container: container,
    publisher: e.at("publisher", default: none),
    volume: e.at("volume", default: none),
    pages: e.at("pages", default: none),
    doi: e.at("doi", default: none),
    url: e.at("url", default: none),
  )
  for (k, v) in fields {
    if v != none { out.insert("citation-" + k, v) }
  }
  out
}

// `mint:` defaults to core's own `idea`, which covers a project on plain
// rookery. IT STAYS A PARAMETER because a project on `@rookery/timeline` or
// `@rookery/todos` mints its notes through THAT package's own constructor —
// the one decorated with its date or todo arguments — and a citation minted
// through core's undecorated version would not take them.
//
// `keywords:` turns an entry's `keywords` field into rookery tags, on top of
// whatever `tags:` a `citation`/`all()` call already carries:
//
//   none        (default) no tags from keywords — unchanged behaviour
//   "all"       every keyword becomes a tag, whatever the rookery already has
//   "existing"  only a keyword that already matches a tag somewhere in the
//               rookery becomes one; the rest are ignored
//
// `"existing"` reads `tag-data()` to learn what tags exist, which needs
// `#context`. That is safe here specifically because the sweep only ever adds
// tags that ALREADY exist — the known-tag set is a fixed point under its own
// writes — so reading it mid-sweep still converges. See `note` below for how
// that read reaches both minting paths.
//
// `only:` parses just the named keys out of `src`, so a large library costs
// what it's USED rather than what it contains. `auto` (the default) parses
// the whole file — not `none`, which would read as "parse nothing". A key
// `only` names that `src` doesn't carry is dropped silently; nothing here
// errors on it, because `entry(key)` already asserts on a missing key at the
// point something asks for it, which is a more useful place to fail than
// factory construction.
#let bibtex(
  src,
  mint: _core-idea,
  tag: "citation",
  keywords: none,
  show-fields: (:),
  only: auto,
) = {
  assert(
    keywords in _KEYWORDS-MODES,
    message: "@rookery/bibtex: `keywords` must be none, \"all\" or \"existing\" — got "
      + repr(keywords),
  )
  assert(
    only == auto or type(only) == array,
    message: "@rookery/bibtex: `only` must be auto or an array of keys — got " + repr(only),
  )
  // Captured under its own name because `fields:` below takes a per-call
  // parameter of the same name — inside that closure, `show-fields` is the
  // per-call one, and this is the only way back to the factory's.
  let _show-fields = show-fields
  let src = if type(src) == array { src.join("\n") } else { src }
  // `only:` filters the source before parsing, not the parsed result after
  // — see the header comment above for why, and for the missing-key
  // contract.
  let bib = if only == auto { parse-bib(src) } else {
    let chunks = bib-chunks(src)
    let kept = only.filter(k => k in chunks).map(k => chunks.at(k))
    if kept.len() == 0 { (:) } else { parse-bib(kept.join("\n")) }
  }
  let entry = key => {
    let e = bib.at(key, default: none)
    assert(e != none, message: "no `" + key + "` in the bibliography")
    e
  }
  // One entry's keyword slugs, filtered against the rookery's known tags in
  // "existing" mode. Needs `#context` only for that mode — `all()` already
  // calls `note` from inside one; `citation` wraps its own call below, only
  // when `keywords` is "existing", rather than becoming a context function
  // for every mode.
  let kw-tags-for(key, known: none) = {
    if keywords == none { return (:) }
    let slugs = keyword-tags(entry(key).at("keywords", default: none))
    let kept = if keywords == "existing" {
      let known = if known != none {
        known
      } else {
        tag-data().values().map(t => t.keys()).flatten().dedup()
      }
      slugs.filter(s => s in known)
    } else {
      slugs
    }
    kept.fold((:), (d, t) => { d.insert(t, none); d })
  }
  // The mint, with no claim. `all()` below calls this directly, for every key
  // the sweep reaches — `citation`'s claim would make the sweep both write and
  // read `_claimed` in the same pass, and Typst's state resolution does not
  // converge on that (see `claim.typ`).
  //
  // Keyword tags merge UNDER the caller's own `tags:` — dictionary `+` lets
  // the right side win a key collision, so an explicit tag always wins over
  // one derived from `keywords`. The package's own `tag` then merges under
  // BOTH of those, through `_merge-base-tags`, so neither the keyword tags nor
  // a caller's own `tags:` can displace it.
  //
  // The `citation-*` tags sit at the same level as the keyword tags, under the
  // caller's. `kind:` is passed only for the default base tag, since core
  // checks that a kind's tag is among the note's tags. A custom `mint` must
  // forward `kind:` to core's `idea`.
  let note = (key, title: auto, tags: none, display-tags: true, known: none, ..args) => {
    let kind-args = if tag == "citation" { (kind: CITATION-KIND) } else { (:) }
    // An empty body `[]`, not omitted: core's `#idea` reads a single
    // positional argument as the note's BODY (idea.typ, the `pos.len() == 1`
    // branch), so a bodyless `note(key)` would make the key itself the body,
    // leaving the note unnamed — or, with a title, named by a slug of it
    // rather than by the key. The empty body keeps `key` in the name slot.
    let body = if args.pos().len() == 0 { ([],) } else { () }
    mint(
      key,
      ..body,
      title: if title == auto { bib-title(entry(key)) } else { title },
      tags: _merge-base-tags(
        tag,
        citation-tags(key, entry(key)) + kw-tags-for(key, known: known) + _norm-tags(tags),
      ),
      display-tags: display-tags,
      ..kind-args,
      ..args,
    )
  }
  (
    bib: bib,
    entry: entry,
    fields: (key, show-fields: auto) => fields-block(
      entry(key),
      show-fields: if show-fields == auto { _show-fields } else { show-fields },
    ),
    // The authoring form: claims its key — so `all()` skips it — then mints.
    // The claim is idempotent, so writing `citation` for one key twice still
    // reads as one claimed key, not a collision.
    citation: (key, title: auto, tags: none, display-tags: true, ..args) => {
      let key = cite-key(key)
      _claimed.update(c => { c.insert(key, none); c })
      if keywords == "existing" {
        context note(key, title: title, tags: tags, display-tags: display-tags, ..args)
      } else {
        note(key, title: title, tags: tags, display-tags: display-tags, ..args)
      }
    },
    // Mints a note for every bibliography key not already claimed by a
    // hand-written `citation`, in the bibliography's own alphabetical key
    // order. Must be called ONCE, from one vertebra, inside a `#show: rookery`
    // document — a second call panics rather than re-minting.
    //
    // `.get()` on `_swept`, NOT `.final()`: `.final()` would see the increment
    // this very call makes and panic on the FIRST call too. `.get()` sees only
    // what ran before this point, so the guard fires on a genuine second call
    // and nothing else.
    //
    // `skip:` gives the claimed keys lexically, bypassing `_claimed.final()`
    // — a state read that only settles a pass after `citation`'s writes.
    // Omit it to fall back to that read; `_claimed` still guards it against
    // a caller who mixes `citation` with a lexical `skip:`.
    all: (skip: none) => context {
      if _swept.get() > 0 {
        panic(
          "@rookery/bibtex: all() mints the whole bibliography and must be "
            + "called once, from one vertebra",
        )
      }
      _swept.update(n => n + 1)
      // Computed once for the whole sweep, not once per key: "existing" mode
      // only ever adds a tag that already exists elsewhere, so the known-tag
      // set is a fixed point under its own writes and one read up front
      // answers every key in the loop below.
      let known = if keywords == "existing" {
        tag-data().values().map(t => t.keys()).flatten().dedup()
      } else {
        none
      }
      let claimed = if skip != none { skip } else { _claimed.final() }
      for key in bib.keys().sorted() {
        if key not in claimed {
          note(key, known: known)
        }
      }
    },
  )
}
