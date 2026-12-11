---
id: rookery-read-ideas-from-the-label-index-9eb06881
title: Read ideas from ligaments
priority: 3
labels:
- incremental-compile
deps:
- blocked-by:rookery-emit-ideas-into-the-label-index-d8539031
closed: true
---
## Read ideas from ligaments

rheo's **ligaments** let a package read back, in a
compile that did not evaluate every vertebra, what an absent vertebra would
have attached — keyed strings paired with opaque values, supplied as
`sys.inputs.rheo-ligaments` and read via `rheo-ligament-get(key)`. A sibling
bird in this repository ("Emit ideas as ligaments", new id
`rookery-emit-ideas-into-the-label-index-d8539031`) makes `@rookery/core`
WRITE its idea registry into ligaments, as attaches `idea:<id>`,
`idea-body:<id>`, `tag:<t>`, `backlinks:<x>`, and the flat aggregate key
`ideas` (every note, on its owning vertebra, attaches `ideas` with the SAME
value it gives `idea:<id>` — record minus `raw`/`body`, plus an explicit
`id: id` field; `ideas` is the only way to enumerate every note id that
exists anywhere in the corpus, since there is no wildcard/prefix lookup on
`idea:*`). This bird is the READ side: every place in `@rookery/core` that
currently reads the live, in-document registry (windows, transclusion,
binds, backlinks, tag selectors, and the public `ideas()`,
`core/0.1.1/src/data.typ`) has to also be able to reconstruct a note's record
from ligaments, for a note whose vertebra was NOT part of the current
compile — and, critically, `ideas()` must return the MERGED set (notes
evaluated THIS compile plus notes reconstructed from ligaments), never an
all-or-nothing swap to only one or the other. This bird depends on the
sibling emit bird via `bd` (`blocked-by`) — its writer vocabulary (`idea:`,
`idea-body:`, `tag:`, `backlinks:`, `ideas`) is what this bird's reader
reconstructs from. It separately needs `rheo-ligament-get` to exist
(the rheo-side bird "Ligament-backed cross-vertebra reads",
`rh-index-backed-cross-vertebra-reads-f3dd6f6a`, a different repository —
`bd` records no cross-repository dependency, so this bird's own tests must
supply a hand-built `rheo-ligaments` input directly rather than depending on
a real rheo watch session). The end-to-end speed payoff additionally needs
the rheo-side narrowed-compile bird (`rh-single-vertebra-compile-under-watch-f98d0b40`)
to land, but this bird's own correctness does not depend on that landing.

Touches: core/0.1.1/src/state.typ, core/0.1.1/src/idea.typ, core/0.1.1/src/outline.typ, core/0.1.1/src/window.typ, core/0.1.1/src/transclusion.typ, core/0.1.1/src/data.typ, core/0.1.1/src/urls.typ, core/0.1.1/.marrow.typ

## Why "merge", not "swap" — read this before writing `_reg-final()`

Under rheo's single-vertebra narrowed compile (the rheo-side sibling bird
`rh-single-vertebra-compile-under-watch-f98d0b40`), ONE edited vertebra
actually runs its own Typst code this round; every other vertebra does not.
That means `_registry.update(...)` (idea.typ, decision 3 below) genuinely
DOES still fire, normally, for whatever notes live on the vertebra that is
compiling — the live, in-document `_registry` is never empty just because
ligaments were supplied. The notes that are MISSING are the ones belonging to
every OTHER vertebra, and only those have to come from ligaments. So
`_reg-final()` must return live notes (as registered THIS compile) UNION
ligament-sourced notes (for every id ligaments know about that is NOT
already a live key), not fall back to ligaments wholesale whenever they are
present. An earlier draft of this bird (based on a spike that tested a
different, settled question — see "Prior art" below) said to skip the
`_registry.update` write ENTIRELY whenever ligaments are supplied and read
everything from ligaments instead. That is wrong for a narrowed compile and
must NOT be built: it would make the vertebra that just recompiled invisible
to its own `ideas()` callers on this same pass. **Implement the merge
described in decisions 2–4 below, not a swap.**

## Prior art: a spike already built almost this, for a different question

`docs/spikes/precomputed-idea-graph.md` prototyped a structurally similar
mechanism to test whether a precomputed registry cuts convergence passes (it
does not — that question is settled, do not re-litigate it). Its diff is this
bird's starting point for SHAPE, not for its input mechanism, and NOT for its
all-or-nothing swap (its name for the input, and the function names below,
are this spike's own, superseded — this bird's code must use "ligament"
naming throughout instead, per decisions below):

- A function parsing a supplied precomputed input, `none` when absent.
- A second function rebuilding one note's registry-shaped record from one
  entry of that input.
- `_reg-final()` — a drop-in replacement for `_registry.final()`, returning
  the real registry when nothing was supplied, or (per this bird, NOT the
  spike) a MERGE of the real registry with reconstructed ligament entries
  when ligaments were.
- Every real reader of `_registry.final()` switched to `_reg-final()`
  instead — as of filing, `rg --hidden --no-ignore -c '_registry\.final\(\)'
  core/0.1.1/src/*.typ core/0.1.1/.marrow.typ` shows call sites in
  `idea.typ`, `outline.typ`, `window.typ`, `transclusion.typ`, `data.typ`
  (the public `ideas()`, anchor `rg --hidden --no-ignore -n 'let reg =
  _registry.final\(\)' core/0.1.1/src/data.typ`, one hit, line 297, inside
  `#let ideas(tagged: none, ...)`, a dozen-odd lines below its signature),
  `hyperlink.typ`, `permalink.typ`, `pure.typ`, and `.marrow.typ` — re-run
  that grep fresh rather than trusting this count, since it is a snapshot
  and a reader may have been added or removed since filing. `ideas()` is
  named explicitly here because it is the one most waterline call sites use
  directly (`/home/lox/code/waterline/rookery/index.typ`,
  `/home/lox/code/waterline/rookery/_lib/template.typ`), and because the
  merge-not-swap requirement is easiest to get backwards exactly here: a
  swap would make `ideas()` on a narrowed compile return ONLY
  ligament-sourced notes, silently dropping the vertebra that is actually
  compiling from its own results.
- `idea.typ`'s `_registry.update(...)` write (anchor `rg --hidden
  --no-ignore -n '_registry.update' core/0.1.1/src/idea.typ`, one hit,
  around line 478) — and the duplicate-id panic it guards — runs
  UNCONDITIONALLY, the same whether or not ligaments are supplied (this
  bird corrects the spike's "skip the write" choice — see "Why merge, not
  swap" above).
- The body carrier (a separate `#metadata((raw: body))` label, unrelated to
  the registry) was UNCHANGED and ran unconditionally in both modes, because
  content has no route through `sys.inputs` — this bird does not touch it
  either.

**The one correctness lesson from that spike that is load-bearing, not
optional:** it used `json.encode`/`json(bytes(..))` to pass its precomputed
input and found this silently turns a `datetime` tag value into a `repr()`
string,
breaking a downstream `datetime`-typed read. This bird does NOT inherit that
problem: `rheo-ligaments` is a NATIVE Typst dictionary (the rheo-side bird's
decision), so `rheo-ligament-get` returns real Typst values with no
`json(bytes(..))` step anywhere, and the spike's
`_encode-tag-value`/`_decode-tag-value` pair must NOT be copied in — it
exists only because that spike chose JSON.

## Decisions already made — implement these, do not revisit

1. **Read via `rheo-ligament-get`, not a hand-rolled `sys.inputs` read.**
   Confirm its exact signature and `none`-vs-empty-array behavior against
   the rheo-side bird's LANDED code (`rg -n 'rheo-ligament-get'
   /home/lox/code/_fcl/rheo/crates/core/src/typ/rheo.typ`, read-only) before
   writing `_ligaments()` below — `rheo-ligament-get(key)` returns `none`
   when no ligaments were supplied at all, distinct from an empty array
   meaning "ligaments were supplied, nothing was attached for this key".
   Note that this package cannot `#import "/typ/rheo.typ"` for this read
   either (package code cannot reach that file, per the sibling emit bird's
   intro) — read `rheo-ligament-get` via whatever route the landed rheo
   bird exposes it to package code (confirm against its landed code; if it
   is genuinely unreachable from package scope, this bird must read
   `sys.inputs.rheo-ligaments` directly instead, and should say so plainly
   in its bank message).
2. **`_reg-final()` is a MERGE of live and ligament-sourced records, keyed by
   id, never an all-or-nothing swap:**
   - When `_ligaments() == none` (none supplied): return `_registry.final()`
     exactly, unchanged — ordinary full builds are completely unaffected.
   - When ligaments ARE supplied: start from `let live = _registry.final()`
     (whatever notes this compile actually registered — on a narrowed
     compile, the recompiling vertebra's own notes). Read
     `rheo-ligament-get("ideas")`, the aggregate key the sibling emit bird
     attaches on every note's owning vertebra — its array of `(page, value)`
     pairs is how this function enumerates every note id anywhere in the
     corpus, since `value.id` is present on each entry (the emit bird adds
     it for exactly this purpose) and there is no wildcard lookup on
     `idea:*`. For every entry whose `value.id` is NOT already a key in
     `live`, reconstruct a record via `_ligament-rec` (decision 4) and
     insert it under that id. Ids present in `live` are NOT overwritten by a
     ligament entry — the live, just-evaluated version always wins, since it
     is the freshest. Return the merged dict.
3. **`_registry.update(...)`'s write, including its duplicate-id panic, is
   NEVER skipped — it runs exactly as it does today, whether or not
   ligaments are supplied.** (This corrects an earlier plan based on the
   spike's all-or-nothing swap; see "Why merge, not swap" above for why
   skipping it would be wrong here.)
4. **Reconstruct a note's record from the sibling bird's TWO note-shaped
   keys**, not one: `_ligament-rec(entry)` builds a record from an
   `idea:<id>` (or an `ideas`-sourced, per decision 2) attach (title, origin,
   tags, created, display, href inputs, `id` — everything except body), with
   the body added SEPARATELY from an `idea-body:<id>` attach only when the
   record's body is actually needed by the caller (a transclusion, say) —
   do not eagerly fetch a body no caller asked for.
5. **Page-to-note links also branch.** `_page-links()`
   (`core/0.1.1/src/outline.typ`, anchor `rg --hidden --no-ignore -n
   '_page-links\(\)' core/0.1.1/src/outline.typ`, one hit, line 117) today
   builds its map by querying `<rookery-page-links>` beacons. Add a branch:
   when ligaments are supplied, build the same map from `backlinks:<x>`
   attaches instead (the sibling emit bird's reverse-edge vocabulary) — do
   not leave `_page-links()` reading only the live beacon while
   `_reg-final()` reads ligaments, or backlinks on a narrowed compile would
   silently go stale.
6. **Tag selection reads `tag:<t>` attaches** when ligaments are supplied,
   instead of walking the live `_registry` for matching tags.
7. **No `_encode-tag-value`/`_decode-tag-value`, no JSON step anywhere** —
   repeated here because it is the single easiest thing to carry over from
   the spike by habit and the one thing that must NOT be.
8. **A cross-page `@idea:x` / `link(label(x))` whose anchor is absent from
   this compile** must be resolved to a URL from ligaments BEFORE Typst
   resolves the label, via a `show link:`/`show ref:` rule that replaces the
   destination first — an experiment recorded elsewhere (bare
   `#link(<missing>)`/`@missing` hard-fails with "label does not exist",
   but a show rule that substitutes the destination before resolution
   compiles clean) confirms this is possible; find the existing show
   rule/destination-resolution code this package already has for a link or
   ref (`_resolve-dest`, `core/0.1.1/src/urls.typ`, anchor `rg --hidden
   --no-ignore -n '_resolve-dest' core/0.1.1/src/urls.typ`, one hit, around
   line 48) and extend it rather than adding a second mechanism.
9. **`.marrow.typ` must not mint a page for a ligament-sourced note** — a
   note reconstructed from ligaments belongs to a vertebra that did not
   compile this round, so no new page should be created for it; only the
   vertebra that owns it, when it DOES compile, mints its page. Note that
   per decision 3, the live registry still gets ordinary writes for notes
   that DID compile this round, so this is purely about not ALSO minting a
   page for a ligament-sourced (not-live) id.
10. **Uncertainty to state, not resolve:** content carrying locatable
    elements (Typst labels, figures, headings) replayed from ligaments into
    another page MAY collide with the hosting page's own numbering or
    labels — this bird adds a test for a transcluded body containing a
    heading and a label, and reports what actually happens (clean, a
    silent misnumbering, or a hard error) rather than asserting a specific
    outcome up front.

## Steps

All paths relative to the flight's repository root.

1. Read the sibling emit bird's landed diff in this same repository to
   confirm the exact field names inside `idea:<id>`/`ideas` attaches
   (including the `id` field added to both) before writing anything below —
   this bird's reconstruction must match that bird's writer exactly.
2. Add `_ligaments()` to `core/0.1.1/src/state.typ`, beside `_registry`
   (anchor `rg --hidden --no-ignore -n '_registry = state'
   core/0.1.1/src/state.typ`, one hit, around line 403): returns whatever
   `rheo-ligament-get` gives back for a representative key, or wraps
   multiple `rheo-ligament-get` calls into one "were ligaments supplied at
   all" check — `none` when none were supplied.
3. Add `_ligament-rec(entry)` and `_reg-final()` to the same file, per
   decisions 2 and 4: `_reg-final()` returns `_registry.final()` unchanged
   when `_ligaments() == none`; otherwise it builds the MERGE described in
   decision 2 — live registry entries as-is, plus one reconstructed entry
   per `rheo-ligament-get("ideas")` id not already live, each built by
   `_ligament-rec` from the matching `idea:<id>` ligament entry.
4. Re-locate every `_registry.final()` call site with a FRESH `rg --hidden
   --no-ignore -n '_registry\.final\(\)' core/0.1.1/src core/0.1.1/.marrow.typ`
   (do not trust the count given above, a snapshot that predates this bird)
   and switch each to `_reg-final()` — explicitly confirm `data.typ`'s
   `ideas()` (line 297's `let reg = _registry.final()`) is among them, since
   it is the call site most waterline pages use directly and the one where
   a leftover swap-not-merge bug would be most visible (a narrowed compile's
   `ideas()` silently omitting the very vertebra that just recompiled).
5. Confirm `_registry.update(...)` in `core/0.1.1/src/idea.typ` (around line
   478) is left running UNCONDITIONALLY — do not add a guard here; this
   bird does not gate it on whether ligaments were supplied (decision 3).
6. In `_page-links()` (`outline.typ`, around line 117), add the
   ligament-sourced branch from decision 5, reading `backlinks:<x>` entries.
7. Wherever tag selection currently walks `_registry.final()`/`_reg-final()`
   for matching tags, add the `tag:<t>`-sourced branch from decision 6.
8. Extend `_resolve-dest` (or wherever the package's existing
   show-rule/destination logic for `@idea:x` lives) per decision 8, so a
   target absent from this compile but present in ligaments still resolves
   to a working href.
9. Confirm `.marrow.typ` mints pages only for notes present in the live
   registry (`_registry.final()`, not `_reg-final()`, for the minting
   decision specifically) so a ligament-sourced note is never minted twice —
   read the marrow page-minting loop before changing anything here, since
   getting this backwards would duplicate every note's page on a narrowed
   compile.
10. Add tests: (a) compile the same fixture once with no ligaments input and
    once with a hand-built `rheo-ligaments` native dict supplied directly in
    the test (never round-tripped through JSON), asserting the two builds
    produce identical note records, tag selections, and page-to-note maps;
    (b) a MERGE test — a hand-built ligament set describing notes A and B,
    plus a fixture that ALSO registers a live note A (same id, different
    content, simulating "A's vertebra just recompiled") — asserting
    `ideas()` (or `_reg-final()` directly) returns BOTH A (the live,
    just-registered version, not the stale ligament one) AND B
    (ligament-sourced only), never only one or the other; (c) a transcluded
    body containing a heading and a label, read from ligaments, with the
    outcome reported in your bank message per decision 10; (d) a cross-page
    `@idea:x` reference to a note absent from the compile but present in
    ligaments resolves to a working href.
11. Update `core/0.1.1/changelog.md` if it exists (check first, same caveat
    as the sibling emit bird — state plainly in your bank message if no
    changelog mechanism was found) noting that `@rookery/core` can now read
    previously-computed ligaments supplied as `rheo-ligaments`, merging them
    with whatever the current compile evaluated live, with no change to an
    ordinary full-bundle build (no ligaments supplied means `_reg-final()`
    behaves exactly as `_registry.final()` always did).

## Non-goals

- Do not touch the body carrier (the separate `#metadata((raw: body))`
  label) — content has no route through `sys.inputs` and stays queried live
  from the document in both modes.
- Do not add `_encode-tag-value`/`_decode-tag-value` or any JSON
  encode/decode step anywhere — decision 7.
- Do not implement anything in rheo — a separate repository's bird.
- Do not make "ligaments were supplied" a user-facing toggle in rookery's own
  API — it is entirely a property of how the build was invoked.
- Do not solve the hard Typst "unknown label" error for a label genuinely
  absent from the current compile's source beyond what decision 8 already
  covers — that is the rheo-side bird's problem for a raw, unresolved label.
- Do not skip or gate `_registry.update(...)`'s write on whether ligaments
  were supplied — decision 3 and the "why merge, not swap" section above.

## VERIFY

From `core/0.1.1`:

1. `just test` passes, including the no-ligaments/with-ligaments equivalence
   test, the merge test (decision/step 10b), the transcluded-heading-and-
   label test, and the absent-note href test.
2. `rg --hidden --no-ignore -n '_reg-final\(\)' core/0.1.1/src/state.typ` —
   at least one hit, the function's own definition.
3. `rg --hidden --no-ignore -c '_registry\.final\(\)' core/0.1.1/src/state.typ` —
   exactly one hit (only `_reg-final()`'s own no-ligaments fallback branch
   may still call it directly).
4. `rg --hidden --no-ignore -n '_reg-final\(\)' core/0.1.1/src/data.typ` —
   at least one hit (the `ideas()` call site switched from
   `_registry.final()`).
5. `rg --hidden --no-ignore -n 'json.encode|json\(bytes' core/0.1.1/src/state.typ` —
   prints nothing; any hit means decision 7 was not followed.