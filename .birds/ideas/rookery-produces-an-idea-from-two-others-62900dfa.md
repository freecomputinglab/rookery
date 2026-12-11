---
id: rookery-produces-an-idea-from-two-others-62900dfa
short-id: '6'
title: Produces an idea from two others
priority: 2
labels:
- feat-idea-from
deps:
- blocked-by:rookery-mints-a-bodyless-named-idea-e694be69
closed: true
---
## What this is

`#idea` gains a named argument `from`. It is an array of names of other
ideas, and it declares that this idea was produced out of an antagonism, or
tension, between them:

```typst
#idea(<vienna-circle>, title: [The Vienna Circle])[…]
#idea(<frankfurt-school>, title: [The Frankfurt School])[…]
#idea(<negative-mathematics>, title: [Negative Mathematics],
      from: (<vienna-circle>, <frankfurt-school>))[…]
```

This is a new kind of relation. It is not a tag, and it is not an ordinary
outbound link. It needs its own **design language** wherever an idea is drawn:
on the minted idea page, and possibly as a distinct pill (akin to a tag pill)
in windows and on links.

**THIS BIRD IS INTERACTIVE.** The data layer below is specified and can be
built straight through. The rendering is deliberately **left open**, to be
worked out with the operator while the bird is flown. Do not invent a final
design unattended. See *Working the design* below. If you are running
unattended (fan-out, no operator to ask), do steps 1–4 only, leave rendering
out, and report back that the design session is still owed.

## Settled (do not relitigate)

- **Name and shape:** `from:` is a declared named parameter of `#idea`,
  default `()`. Each entry accepts every name shape `#idea`'s own name accepts:
  a label `<x>`, a string `"x"`, or a prefixed form `<idea:x>`. Entries
  normalize through `idea-key` (`src/urls.typ`,
  `#let idea-key(name) = _pfx() + _norm(name)`) to full registry ids. That
  helper must run inside `context`.
- **Stored on the record:** the registry record built in `src/idea.typ`
  (`let rec = (`) gains a `from` field: an array of full ids, sibling to
  `links` and `tag-links`. Everything downstream reads the registry, so this
  is the single point that makes the relation real.
- **Forward references are free.** Every registry reader uses `.final()`
  inside `context`, so a `from:` may name an idea declared later in the
  document, or on another vertebra. Do not add ordering logic.
- **A missing target is an error**, with the same excluded-is-not-missing
  carve-out `#hyperlink` uses (`src/hyperlink.typ`, the non-ref branch around
  lines 137–160 that checks `id not in _registry.final()` and `_excluded-ids`).
  Copy that pattern. A target that is excluded from this build is silently
  dropped, not a panic.
- **The inverse relation** ("ideas produced from me") is computed once in
  `core/0.1.1/.marrow.typ`, by inverting every record's `from`, exactly as the
  `backlinks` map there inverts `links`. Anchor:
  `rg -n --hidden 'NOTE backlinks: the inverse' /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1`
  (one hit, `.marrow.typ` ~line 144). This is a separate map, not merged into
  `backlinks`.
- **Exposed to readers:** `ideas()` in `src/data.typ`
  (`#let ideas(tagged: none, match: "any"`) gains a `from` row field of full-id
  strings. Add it to `_ROW-FIELDS` and to the row dict in that function's
  `.map(id => (…))` closure. JSON-safe strings only, as with `tags`.

## Open for the design session (ask the operator; do not decide alone)

Put these to the operator one at a time, with a rendered option or two each.
Build the demo page first (step 5), so every question can be answered by
looking at it.

1. **Arity.** Must `from` name at least two ideas (an antagonism takes two),
   or is one allowed? Should more than two be allowed?
2. **The minted page.** How does a produced idea present its origin? For
   example a header line naming both parents set against each other ("A ⟷ B"),
   a footer section beside backlinks, or something in the permalink tab. How
   does a *parent* page show what it produced (the inverse map)?
3. **The pill.** Should a produced idea carry a distinct pill in the permalink
   tab, windows and cards, like a tag pill but visibly not a tag? What does it
   say: the parents' titles, a glyph, or both? Tag pills funnel through one
   function with two classes, `idea-tag` plus `idea-tag-<tag>` (anchor
   `TWO classes per pill, on purpose` in `src/permalink.typ`; row badges mirror
   it at `TWO CLASSES PER CHIP` in `src/row.typ`). A `from` pill probably
   wants a fixed class such as `idea-from`, and no per-target colour, since
   targets are unbounded. `_tags-color-rules` in `src/theme.typ` is the wrong
   generator for it.
4. **Links.** Should `@idea:x` pointing at a produced idea carry a marker? The
   ref span is built in `src/hyperlink.typ`'s ref branch
   (`class: _c("ref"), data-rookery: "ref"`), and nothing is drawn there today.
5. **Opt-out.** Is a `display-from` flag wanted? If so, it follows the
   `display-tags` pattern: a declared param on `#idea` (and on `#window`),
   wired into the `_resolve-display` call (`#let _resolve-display` in
   `src/pure.typ`), and added to the list of flags in the unknown-argument
   assert's message (`#idea got unknown named argument`).
6. **Search.** Should `from` reach the `@rookery/search` index
   (`search/0.1.1/src/corpus.typ`, the row builders that
   `row.insert("tags", …)`)? That would be a second package. Default is no,
   and a follow-up bird if wanted.

CSS goes in `src/core.css`, beside the pill block (anchor
`border-radius: var(--idea-tag-radius`, ~line 1601), using `--idea-from-*`
custom properties that fall back to the `--idea-tag-*` ones.

## Steps

1. In `src/idea.typ`, add `from: ()` to the signature
   (`#let idea(level: 1, title: none`, line 72). Put it after `handle: auto`.
   Assert it is an array whose entries are labels or strings, with a
   `@rookery/core: #idea …` message in the style of the existing asserts.
2. In the registration `context` block of the same file, resolve the entries
   through `idea-key`, apply the missing/excluded check copied from
   `#hyperlink`, and add `from: <resolved ids>` to `let rec = (`.
3. In `.marrow.typ`, build the inverse map next to `backlinks`, but do not
   render it yet.
4. In `src/data.typ`, expose `from` on `ideas()` rows as described above.
   Then add a `test/units.typ` section, in the file's existing style, that
   declares two ideas and a third `from:` them. It asserts through `ideas()`
   that the third's `from` is the two full ids in order. Put the third
   **before** the other two in the fixture, so forward references are pinned
   too.
5. Add a worked example to the demo at
   `core/0.1.1/demo/rheo/content/relations.typ` (heading
   `= Relations: auto-ids, references, prune and promote`): two antagonistic
   ideas and one produced `from:` them, with the produced idea placed first.
   This page is the canvas for the design session.
6. **Design session with the operator** (see the open list). Implement what is
   agreed on the minted page, pills, links and CSS, and add a `check.sh`
   assertion (in `demo/rheo/check.sh`, same style as its neighbours) for each
   class or element the agreed design emits.
7. Update comments per the repo's comment style (`CLAUDE.md` → "Comment
   style"). Describe the present. There are no interior `// ---- ----`
   banners in source files, and never a bird id.

## Non-goals

- No change to `ideate`. It does not take `from`.
- No new package dependency edge. `core` depends on nothing.
- No change to `search/`. It is an open question for a follow-up.
- No version bump and no `core/0.1.2/`. No change to `core/0.1.0/`.
- Do not fold `from` into `links` or `backlinks`. It is its own relation.

## VERIFY

1. `cd /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1 && just test` prints `units OK`,
   including the new `from` section.
2. `cd /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1/demo/rheo && just check` passes.
   The demo resolves `@rookery/core` through a path override in its own
   `rheo.toml`, so it builds against this flight's source. `rheo` must be on
   PATH; it is not in the devShell. If it is missing, report that rather than
   skip the check.
3. `rg -n 'from: \(\)' /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1/src/idea.typ` hits
   the signature.
4. A `#idea(<z>, from: (<does-not-exist>,))[]` added temporarily to the demo
   makes `rheo compile .` fail with an `@rookery/core` message naming the
   missing id. Remove it afterwards.
5. The operator has signed off on the rendered design in the demo, or, if
   unattended, the report says the design session is still owed.

Touches: core/0.1.1/src/idea.typ, core/0.1.1/.marrow.typ, core/0.1.1/src/data.typ, core/0.1.1/src/permalink.typ, core/0.1.1/src/window.typ, core/0.1.1/src/hyperlink.typ, core/0.1.1/src/pure.typ, core/0.1.1/src/core.css, core/0.1.1/test/units.typ, core/0.1.1/demo/rheo/content/relations.typ, core/0.1.1/demo/rheo/check.sh