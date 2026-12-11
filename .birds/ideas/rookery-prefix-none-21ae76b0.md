---
id: rookery-prefix-none-21ae76b0
short-id: '21'
title: prefix none
created-at: 2026-12-08T20:32:33+01:00
priority: 3
labels:
- feat-prefix-none
deps:
- blocked-by:rookery-anchor-ids-0ddf2323
- blocked-by:rookery-display-anchor-334f14af
closed: true
closed-at: 2026-12-08T20:41:19+01:00
---
Touches: core/0.1.1/src/template.typ, core/0.1.1/src/state.typ, core/0.1.1/src/pure.typ, core/0.1.1/src/idea.typ, core/0.1.1/src/bib.typ, core/0.1.1/readme.md, core/0.1.1/test/prefix-none.typ, core/0.1.1/Justfile

## Goal

`#show: rookery.with(prefix: none)` turns the note label prefix off. A note named `concept-sigil`
is then the label `<concept-sigil>`, referenced as `@concept-sigil`, and its HTML anchor is
`#concept-sigil`. The prefix stays the default (`prefix: "idea"`, giving `<idea:concept-sigil>`)
for projects that want notes kept apart from the rest of the label namespace. A project such
as bower, whose notes are its only labels, can turn it off.

Today `prefix` must be a non-empty string without `:`. The assertion is in
`core/0.1.1/src/template.typ` (anchor
`rg -n 'type\(prefix\) == str and prefix != ""' core/0.1.1/src`, one hit, in the template's
argument validation), and `_pfx()` always appends `:`.

Bird `rookery-anchor-ids-0ddf2323` (land it first; this bird depends on it) makes each note's
single HTML anchor its full label string. With no prefix, that label is the bare name, so
`#concept-sigil` follows from that bird with no anchor work here.

## What is known (pre-researched)

The prefix lives in `core/0.1.1/src/state.typ`:
- `#let _prefix = state("rheo-idea-prefix", "idea")` and `#let _pfx() = _prefix.final() + ":"`
  (anchor `rg -n '#let _pfx\(\)' core/0.1.1/src`).
- `_dir()` (the minted-page directory): `idea-dir` if set, else `ideas` when the prefix is
  `idea`, else the prefix (anchor `rg -n '#let _dir\(\)' core/0.1.1/src`).
- `_cls()` (the CSS class stem): `css-prefix` if set, else the prefix (anchor
  `rg -n '#let _cls\(\)' core/0.1.1/src`).

There are about 30 call sites of `_pfx()`. Most are `_pfx() + name`, which is correct with
`_pfx() == ""`, and `x.trim(_pfx(), at: start)`, which is a no-op for `""` (checked:
`"abc".trim("", at: start)` is `"abc"`). The ones that use the prefix to TELL A NOTE LABEL
FROM ANY OTHER LABEL break when it is empty, because every string starts with `""`:
1. `core/0.1.1/src/idea.typ`, outbound links in `#let idea(`:
   `.filter(t => t.starts-with(_pfx()) and t != id)` (anchor
   `rg -n 'filter\(t => t.starts-with\(_pfx\(\)\) and t != id\)' core/0.1.1/src`). With no
   prefix, every heading, figure or bibliography label a note refers to would be counted as a
   link to a note.
2. `core/0.1.1/src/bib.typ`, `#let _footnote-cite-keys`:
   `not e.key.starts-with(pfx)` (anchor `rg -n 'not e.key.starts-with\(pfx\)' core/0.1.1/src`).
   This excludes note refs from the cite keys. With no prefix it would exclude every key, and
   footnotes would lose their references.
3. `core/0.1.1/src/outline.typ`, `#let _page-links-beacon`:
   `if t.starts-with(pfx) { t } else { pfx + t }`. This is correct with `""`; leave it.
4. `_norm` in `core/0.1.1/src/pure.typ` (anchor `rg -n '#let _norm\(name\)' core/0.1.1/src`)
   strips everything up to the first `:`. With no prefix, a bare name has no `:`, so this is
   harmless for notes. Leave it, but note it in the readme: with `prefix: none`, note names
   must not contain `:`.

## Steps

1. `template.typ`: accept `prefix: none` as well as a non-empty string without `:`. Update the
   assertion and its message. Update the doc comment that lists `prefix` (around the
   `//     prefix: "note",` example, anchor `rg -n 'prefix: "note",' core/0.1.1/src`) to describe
   `none`.
2. `state.typ`:
   - `_pfx()` returns `""` when the prefix is `none`, and `prefix + ":"` otherwise.
   - `_dir()` falls back to `ideas` when the prefix is `none`, as for `idea`.
   - `_cls()` falls back to `idea` when the prefix is `none`, so the CSS classes are today's
     `idea-*`.
   - Add a helper `#let _is-note(t)` (context-only, like `_pfx`). It answers "is the label
     string `t` a note?": `t.starts-with(_pfx())` when a prefix is set; when the prefix is
     `none`, whether `t` is a key of the final registry, read through `_registry-final()`.
     Read that function's comment before using it; it is the one sanctioned way to read every
     note record.
3. Replace the two prefix tests in sites 1 and 2 with `_is-note(t)` / `not _is-note(e.key)`.
   **Convergence risk:** idea.typ's comments warn that adding per-note queryable elements
   breaks Typst's 5-pass convergence. `_is-note` adds no element, only a read of final state,
   but a per-note read of the whole registry may still slow or destabilise the layout. If
   VERIFY 3 does not converge, or is much slower, try a cheaper test for the no-prefix case:
   build the registry's key set once per note body, not once per label. If that also fails,
   STOP and report the measurement rather than shipping it.
4. Add `core/0.1.1/test/prefix-none.typ`, a compile test like the package's other tests. It
   sets `#show: rookery.with(prefix: none)`, defines two notes `a` and `b` where `a`'s body
   references `@b` and also a heading label `<sec>` defined in the document, and asserts
   through `context` and the package's public data accessors that:
   - `b` is a note with id `"b"`;
   - `a`'s outbound links are exactly `("b",)`, with no `sec`.
   Add the file to the `test` recipe in `core/0.1.1/Justfile`, the same way the other test
   files are listed there.
5. `core/0.1.1/readme.md`: document `prefix: none`. Notes become bare labels sharing the
   document's label namespace, so a note named the same as a heading label will clash. Note
   names must not contain `:`. Minted pages still go to `ideas/` and classes stay `idea-*`
   unless `idea-dir`/`css-prefix` say otherwise.

## Not to do

- Do not change the default (`prefix: "idea"`) or any behaviour when a prefix is set.
- Do not touch `core/0.1.0`, or `@rookery/search`'s `score.js` (its comment that
  `row.id` is always `"idea:" + name` is only a comment; ids still match).
- Do not change bower; that is a separate bower bird.

## Verify

From `/home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1`:

1. `just test` runs the new `prefix-none.typ` and it passes. The only other failure allowed is
   the one already failing before this bird: "unfiltered ideas-view must bind the aggregate
   ideas key exactly once" in `demo/pure/ligaments.typ`. Report it if it still fails.
2. `demo/rheo`: `just check`. The only allowed failure is the one already failing before this
   bird: "sub/deeper/page.html renders w-inner's body 5 times, expected exactly 8". The
   default-prefix build must otherwise behave exactly as before.
3. Convergence on a large real project, default prefix. Build waterline against this flight
   and compare it with a build against the commit the flight started from:
   ```bash
   S=/tmp/claude-1000/prefix-none; mkdir -p $S; cd /home/lox/code/waterline
   sed 's#^repo = "/home/lox/code/_tangled/fcl.ohrg.org/rookery"#path = "<FLIGHT PATH>"#; /^branch = "dev"/d' rookery/rheo.toml > $S/rheo.toml
   rheo compile rookery --config $S/rheo.toml --html --build-dir $S/new --input today=$(date +%F)
   ```
   It must succeed in roughly the same time as before (about 46s). Compare against a build
   with `rev = "<flight base commit>"` in place of `branch`: `diff -rq` must show no
   difference. Replace `<FLIGHT PATH>` with the flight's path, and get the base commit from
   the flight's parent.