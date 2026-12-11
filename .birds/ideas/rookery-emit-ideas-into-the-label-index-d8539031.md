---
id: rookery-emit-ideas-into-the-label-index-d8539031
title: Emit ideas as ligaments
priority: 3
labels:
- incremental-compile
deps: []
closed: true
---
## Emit ideas as ligaments

rheo is gaining a generic mechanism called **ligaments**. Name it that
throughout this bird's code, tests, and changelog entry: after a
compile, rheo records, per vertebra, the keys it ATTACHES (each with an
opaque value) and the keys it BINDS, and can later feed a previously-harvested
set of ligaments back into a narrower compile. rheo assigns no meaning to a
key — a package decides what a key name like `tag:post` or `backlinks:etal`
means. This bird is `@rookery/core`'s half: make it emit the idea registry's
data (note records, tags, links, backlinks, page-level links, and the
whole-corpus readers below) as ligament attaches and binds, using the
string-keyed vocabulary `idea:<id>`, `idea-body:<id>`, `tag:<t>`,
`backlinks:<x>`, and the aggregate key `ideas` this bird establishes.
Nothing in this bird reads ligaments back (a sibling bird does that); this
bird only emits.

**Why this matters in practice, measured on waterline (`rheo watch`, 1767
pages):** an edit INSIDE an existing idea currently costs 14–24s under watch
— adding a `#todo` 24.4s, rewording prose inside it 19.9s, adding body prose
to an existing CfP 22.0s — against 1.3s for a no-byte-change save. The
operator's most common edit is adding or editing an idea. The aggregate
`ideas` key below is what keeps a prose-only edit (the common case) from
recompiling every page that calls the whole-registry reader `ideas()` — only
a title, tag, or add/remove changes `ideas`'s value.

**This bird cannot fly before the rheo-side harvest bird lands.** That bird
is "Ligament harvest" (id `rh-label-index-harvest-5e1bcf90`, repository
`/home/lox/code/_fcl/rheo`) — it defines the exact `#metadata(..)` shapes
(`<rheo-ligament:attach>` / `<rheo-ligament:bind>`, each carrying `page`,
`key`, and for an attach a `value`). `bd` records no cross-repository
dependency, so read that bird's LANDED code in the rheo repository (read-only
— do not edit anything there) before writing anything here, in case a field
name changed from its own bird text during implementation.

**Package code cannot reach rheo's convenience helpers, so this bird emits
the raw protocol directly.** The harvest bird's landed implementation put
`rheo-ligament-attach`/`rheo-ligament-bind` in rheo's virtual `/typ/rheo.typ`,
visible automatically only at bundle-root (marrow) scope; a vertebra can
`#import "/typ/rheo.typ": rheo-ligament-attach, rheo-ligament-bind`, but
PACKAGE code — this bird's own `@rookery/core` — cannot import that file at
all. So every emission below is the raw metadata shape, not a call to those
helpers:
`#metadata((page: <handle>, key: <k>, value: <v>))<rheo-ligament:attach>` and
`#metadata((page: <handle>, key: <k>))<rheo-ligament:bind>`, with `page`
read from `state("rheo-handle").get()` inside a `context` (or passed
explicitly where marrow needs an override — see decision 3's marrow bullet).
Build two small private rookery helpers (e.g. `_attach(key, value, page:
auto)` / `_bind(key, page: auto)`, resolving `page` from
`state("rheo-handle").get()` when `auto`) so the label strings
(`rheo-ligament:attach`, `rheo-ligament:bind`) live in exactly one place in
this package rather than being repeated at every call site.

Touches: core/0.1.1/src/idea.typ, core/0.1.1/src/outline.typ, core/0.1.1/src/data.typ, core/0.1.1/.marrow.typ

## Where the record is already built, and what it carries

Every note's record is built once, here: anchor `rg --hidden --no-ignore -n
'raw: body,' core/0.1.1/src/idea.typ`, one hit, line 461, inside the `let rec
= (...)` literal (landmark: the `idea` function's body, a few lines above
`_registry.update`) that gets inserted into the document-wide `_registry`
state keyed by the note's id. `rec` already carries `title`, `label`, `raw`
(unflattened body), `body` (flattened), `created`, `origin` (the owning
vertebra's handle string, or `none` outside a rheo compile — anchor `rg
--hidden --no-ignore -n 'let origin = if type' core/0.1.1/src/idea.typ`, one
hit, line 405, fed from `let resolved-handle = if handle != auto { handle }
else { state("rheo-handle").get() }` immediately above it, line 404),
`links` (deduped outbound note ids, self-link dropped — anchor `rg --hidden
--no-ignore -n '_outbound\(body\)' core/0.1.1/src/idea.typ`, one hit, line
429), `tags` (normalized dict), and `tag-links` (deferred tag-selector
targets, built via `_outbound-tag-selectors` — anchor `rg --hidden
--no-ignore -n '_outbound-tag-selectors\(node\)' core/0.1.1/src/links.typ`,
one hit, line 102). It does NOT carry which PAGE (vertebra handle) owns the
note in the sense of an output URL — that is read separately via
`state("rheo-handle").get()`, inside the same `context` block a few lines
below `_registry.update` where the note's hidden anchor figure is emitted
(anchor `rg --hidden --no-ignore -n 'rheo-idea-anchor' core/0.1.1/src/idea.typ`,
one hit, line 501-502: `show figure.where(kind: "rheo-idea-anchor"): none` /
`[#figure([], kind: "rheo-idea-anchor", supplement: none)#label(id)]`).

Deferred tag-link expansion already happens once, at marrow time, after the
registry is final: anchor `rg --hidden --no-ignore -n 'for sel in rec.at'
core/0.1.1/.marrow.typ`, one hit, line 158:
`for sel in rec.at("tag-links", default: ()) { ... }` — this is where a
tag-selector's matched notes become concrete, and `page:` has to be passed
explicitly here, since marrow code runs outside any vertebra's own `context`
and has no `state("rheo-handle").get()` of its own to read.

Vertebra-level outbound targets (a page's own links, separate from any one
note's) are built and beaconed once per vertebra: anchor `rg --hidden
--no-ignore -n '_page-links-beacon' core/0.1.1/src/outline.typ`, one hit,
line 105, called from `core/0.1.1/src/template.typ` gated on `backlinks`
(anchor `rg --hidden --no-ignore -n '_page-links-beacon' core/0.1.1/src/template.typ`,
one hit, line 862). It already builds `(handle:, targets:)` and emits it
under the existing `<rookery-page-links>` label — this bird adds ligament
binds ALONGSIDE that beacon, not instead of it; `_page-links()`
(same file, line 117) must keep working unmodified for any build not
reading ligaments.

Cross-reference to a minted page: `@idea:<id>` is a native Typst
ref/`link(label(id))` to the hidden anchor figure above (`idea.typ` line
501-502); `_resolve-dest` (anchor `rg --hidden --no-ignore -n '_resolve-dest'
core/0.1.1/src/urls.typ`, one hit, line 48) hands rheo a `rheo-page:` string
for minted pages instead, where that scheme applies.

## `ideas()`, the whole-registry reader, and who calls it

`ideas(tagged:, match:, filter:, sort:, index:, values:)` (anchor `rg
--hidden --no-ignore -n '#let ideas\(tagged: none' core/0.1.1/src/data.typ`,
one hit, the function's own signature line, a handful of lines above the
`let handle = state("rheo-handle").get()` line this bird's filing message
named as the anchor, around line 280–307) reads `_registry.final()` and
returns one row per surviving note. It is a package-level public function and three waterline call sites
use it directly: `/home/lox/code/waterline/rookery/index.typ` line 31
(`ideas().filter(...)`, no `tagged:`, the site's ideas tab), and
`/home/lox/code/waterline/rookery/_lib/template.typ` lines 282 (`let all =
ideas(values: true)` inside `_cfp-index()`) and 1030 (`ideas(tagged: want,
match: "all", index: CFP-INDEX, values: true)` inside `cfps()`). Both
template.typ call sites sit inside named functions (`_cfp-index()`,
`cfps()`), invoked only by the specific waterline pages that call `cfps()`
(the grad/jobs cycle pages), not by every page's chrome — confirmed by
reading how `_cfp-index`/`cfps` are reached; nothing at template.typ's module
top level calls `ideas()` unconditionally. So none of the three sites
currently makes "every page" a dependent of `ideas`; each site's bind below
lands only on the page(s) that actually call it. If a future chrome change
calls `ideas()` from code that genuinely runs on every page (e.g. an
unconditional nav/search widget), that page depends on `ideas()`'s emitted
bind the same way — correct, not a bug, and worth a one-line note in your
bank message if you find such a call while implementing.

**Read the code before trusting this, rather than this bird's claim about
tiers:** `values: true` does NOT gate whether a row carries the body. Every
row `ideas()` returns always includes a `body:` field (`body:
_body-plain-with(rec.at("raw", default: none), ref-text)`, unconditional,
same anchor region as the row literal, a few lines below the `let keep =
_tag-pred(...)` line) — `values: true` only adds a *separate* `tags-dict:`
field (the note's whole tag value dictionary). So **every** call to
`ideas()`, regardless of `values:`, returns bodies for every row, and the
bind rule below is unconditional on `values:` — it was wrong to assume
otherwise; do not gate `idea-body:<id>` binds behind `values:`. They
are gated behind a new `body:` parameter instead (decision 4).

## Decisions already made — implement these, do not revisit

1. **Key prefixes are rookery's own choice, fixed as constants in one
   place:** `idea:`, `idea-body:`, `tag:`, `backlinks:`. Also fix the
   aggregate key `ideas` (no colon, no id — one flat key shared by every
   note) beside them. Define them once (e.g. beside `_pfx()` or wherever
   other rookery-internal string conventions already live) rather than
   repeating the literal strings at each call site.
2. **At note registration (the same place `rec` is built), on the OWNING
   vertebra** (`state("rheo-handle").get()`, read in the same `context` the
   hidden anchor already runs in), emit these ATTACHES:
   - `idea:<id>` → the record minus `raw` and `body`, WITH an explicit
     `id: id` field added (title, origin, tags, created, display, `id`, and
     whatever `_note-href` needs to build the note's URL). The body/content
     is NEVER part of this attach. The `id` field is redundant with the key
     string here (the key already is `"idea:" + id`), but it is not optional
     — see the `ideas` bullet immediately below for why it has to be there.
   - `ideas` → the SAME value as `idea:<id>` above (record minus `raw` and
     `body`, WITH `id: id`), attached by every note on its owning vertebra.
     Because ligaments group all attaches under one key across every
     vertebra that attaches it, `rheo-ligament-get("ideas")` is a reader's
     ONLY way to enumerate every note id that exists anywhere in the corpus
     (there is no wildcard/prefix lookup on `idea:*`) — which is why the
     value must carry `id` explicitly, even though `idea:<id>`'s own key
     already encodes it. This makes `ideas` an aggregate: it changes value
     (triggering recompile of every bound page) exactly when a note is
     added, removed, or its title/tags/created/display changes — and does
     NOT change when only a note's prose changes, since `idea-body:<id>` is
     a separate key carrying the body.
   - `idea-body:<id>` → the raw body content, as its own separate attach, so
     editing only a note's prose changes only this one key's value, not
     `idea:<id>`'s or `ideas`'s.
   - One `tag:<t>` → `id`, per tag `t` the note carries.
   - One `backlinks:<x>` → `id`, per outbound link target `x` (from the
     note's own `links`, i.e. what `_outbound(body)` already found) — this
     is how a reverse edge (backlinks) is expressed as a forward attach: the
     LINKING note attaches `backlinks:<target>`, and the target's own page
     later binds that same key to read its backlinks.
3. **And BINDS, from the same page, same context:**
   - `idea:<x>` for every link target `x` in the note's `links`. For a
     TRANSCLUSION (a window showing `x`, not just a plain link/ref to it)
     also bind `idea-body:<x>`. If `_outbound` cannot cheaply
     distinguish a window from a plain reference, bind BOTH
     `idea:<x>` and `idea-body:<x>` for every target rather than guessing —
     over-binding only means an unnecessary recompile later, never a
     correctness bug.
   - `tag:<t>` for every tag named in a tag-link selector (`tag-links`). At
     MARROW expansion time (the `.marrow.typ` loop found above, line 158),
     additionally bind `idea-body:<id>` for each note the selector
     matched, attributed to the vertebra owning the note that HOLDS the
     window (marrow has to pass `page:` explicitly here, since it runs
     outside any vertebra's own `context` — this is why the private `_bind`
     helper from the intro takes an optional `page:` override).
   - For every note a vertebra owns (mints a page for): bind
     `backlinks:<that note's own id>` — this is what lets the minted page
     show its own backlinks, and why minted pages must be rebuilt alongside
     their owning vertebra, never independently.
   - Vertebra-level page links (`_page-links()` / `_page-links-beacon`,
     `outline.typ`): one `idea:<x>` bind per target `x` in the
     vertebra's own outbound set — added beside the existing
     `<rookery-page-links>` emission in `_page-links-beacon`, not replacing
     it.
4. **`ideas()` itself emits a bind on the calling page** (the page
   whose `state("rheo-handle").get()` `ideas()` already reads once per call,
   for `href`), inside its own `context`:
   - When called with no `tagged:` (the default, `none`): bind the
     aggregate key `ideas`.
   - When called WITH `tagged:`: bind `tag:<t>` for each tag named in
     `tagged`, instead of `ideas` — narrower, since a call scoped to one or
     two tags should not recompile on an unrelated note's title change.
   - Add a `body: true` named parameter to `ideas()`. With the default
     (`body: true`) rows carry `body:` exactly as today, and the call also
     binds `idea-body:<id>` for every id it returns (every surviving
     row). With `body: false` rows OMIT the `body:` field and the call
     emits NO `idea-body:` binds. This is what keeps a listing page
     (one that shows titles, tags or dates, never bodies) from recompiling
     on every prose edit anywhere in the corpus. The default stays `true`
     so no existing caller changes behaviour; `values:` is unrelated (it
     controls `tags-dict` only) and must not gate anything here.
     Switching waterline's callers that never read `.body` to
     `body: false` (for example `/home/lox/code/waterline/rookery/index.typ`
     around line 31, and `_cfp-index()` in
     `/home/lox/code/waterline/rookery/_lib/template.typ` around line 282)
     is a separate waterline change, NOT part of this bird.
5. **Emit via two small private rookery helpers wrapping the raw protocol**
   (`_attach(key, value, page: auto)` / `_bind(key, page: auto)`, per the
   intro's "Package code cannot reach rheo's convenience helpers" section),
   never `rheo-ligament-attach`/`rheo-ligament-bind` directly and never any
   import from `/typ/rheo.typ` — this package cannot reach that file.
   Confirm the exact landed label shapes
   (`<rheo-ligament:attach>`/`<rheo-ligament:bind>`, their `page`/`key`/
   `value` fields) against the sibling harvest bird's LANDED code before
   writing these helpers.

## Steps

All paths relative to the flight's repository root.

1. Confirm the sibling rheo bird's landed ligament label shapes and `page`
   field conventions by reading
   `/home/lox/code/_fcl/rheo/crates/core/src/typ/rheo.typ` and
   `/home/lox/code/_fcl/rheo/crates/core/src/typ/metadata.typ` (read-only).
   If anything differs from what this bird describes, follow what actually
   landed and note the difference in your bank message.
2. Define the key-prefix constants (`idea:`, `idea-body:`, `tag:`,
   `backlinks:`) and the flat aggregate key constant `ideas` from decision 1,
   plus the two private `_attach`/`_bind` helpers from decision 5, in one
   place in `core/0.1.1/src/idea.typ` (or a shared location all touched
   files can import from, if one already exists for similar constants).
3. In `core/0.1.1/src/idea.typ`, in the same `context` block where the
   hidden anchor figure is emitted (around line 501, right after
   `_registry.update`), add the attaches and binds from decisions 2 and
   3's first two bullets, including the new `ideas` aggregate attach — both
   `idea:<id>` and `ideas` carry the same augmented value, `rec` minus
   `raw`/`body` plus `id: id`.
4. In `core/0.1.1/src/outline.typ`'s `_page-links-beacon` (around line 105),
   add the page-level bind emission from decision 3's last bullet,
   alongside the existing `<rookery-page-links>` metadata, without removing
   or altering that existing beacon.
5. In `core/0.1.1/.marrow.typ`, at the tag-link expansion loop (around line
   158), add the `idea-body:<id>` bind per matched note, attributed via
   an explicit `page:` to the vertebra holding the window, and the
   per-owned-note `backlinks:<id>` bind described in decision 3's third
   bullet.
6. In `core/0.1.1/src/data.typ`'s `ideas()` (around line 307), inside its
   existing `context`/the same block that reads `let handle =
   state("rheo-handle").get()`, add the bind emission from decision 4:
   `ideas` or per-tag `tag:<t>` depending on whether `tagged:` was passed,
   plus, unless `body: false` was passed, `idea-body:<id>` for every
   returned row. Add the `body: true` parameter from decision 4: with
   `body: false`, skip computing the row's `body:` field (the
   `body: _body-plain-with(` line) entirely and leave it out of the row.
7. Add a test (model it on whatever existing fixture in `core/0.1.1/test`
   already exercises `_page-links`/the registry — `rg --hidden --no-ignore
   -n 'rookery-page-links' core/0.1.1/test` to find one) compiling a small
   fixture project through the sibling rheo bird's real harvest, and
   asserting the harvested ligaments have the expected attaches and binds for
   a note with a tag, a link, and a transclusion, PLUS the `ideas` aggregate
   attach and a page calling `ideas()` binding to it. Add a second test
   editing ONLY a note's prose (not its tags or links) and asserting only
   that note's `idea-body:<id>` value changes — `idea:<id>` and `ideas`
   unchanged. Add a third test calling `ideas(tagged: "x")` from a page and
   asserting it binds `tag:x`, not `ideas`.
   Include one case for the `body:` switch: a page calling
   `ideas(body: false)` has no `idea-body:` binds in the harvested
   ligaments and its rows have no `body` field, while a page calling
   `ideas()` binds `idea-body:<id>` for each row.
8. Update `core/0.1.1/changelog.md` if that file exists at the repository
   root (it did not exist at filing time — check first; if absent, follow
   whatever convention `CLAUDE.md` or the Justfile names for recording
   user-visible changes, or state plainly in your bank message that no
   changelog mechanism was found) noting that `@rookery/core` now emits its
   idea registry (including the whole-registry `ideas()` reader) as
   ligaments, and that this adds no new public API — existing readers are
   unaffected until a sibling bird starts reading ligaments back.

## Non-goals

- Do not read ligaments back for any registry consumer (`_registry.final()`,
  `_page-links()`, windows, transclusion, `ideas()`) — a sibling bird's job.
- Do not remove or alter the existing `<rookery-page-links>` beacon, the body
  carrier, or any existing public function's reading behavior.
- Do not add a user-facing toggle for emission — it is unconditional, the
  same as the existing beacons.
- Do not implement anything in rheo itself — that already-landed sibling
  bird, a separate repository.
- Do not deduplicate the (pre-existing, unrelated) duplicate Org-mode note
  issue, if you notice it.
- Do not add a new field to `ideas()`'s returned rows (e.g. an `origin:`
  field) — a different, later bird's job if one is ever filed for it; this
  bird only adds ligament attaches/binds, the row shape itself is untouched.
- Do not import or call `rheo-ligament-attach`/`rheo-ligament-bind` (or
  anything from `/typ/rheo.typ`) directly — package code cannot reach them;
  emit the raw `#metadata(..)<rheo-ligament:attach>` /
  `<rheo-ligament:bind>` shape instead, per decision 5.

## VERIFY

From `core/0.1.1` (or wherever `just test` runs — confirm with `rg -n
'^test:' core/0.1.1/Justfile`):

1. `just test` passes, including the three new/changed fixtures from step 7.
2. `rg --hidden --no-ignore -n 'idea-body:' core/0.1.1/src/idea.typ
   core/0.1.1/src/data.typ` — at least one hit in each file.
3. `rg --hidden --no-ignore -n 'backlinks:' core/0.1.1/src/idea.typ core/0.1.1/.marrow.typ` —
   at least one hit across the two files.
4. `rg --hidden --no-ignore -n '"ideas"' core/0.1.1/src/idea.typ core/0.1.1/src/data.typ` —
   at least one hit in each file (the aggregate key constant used on both
   the attaching and the binding side).
5. `rg --hidden --no-ignore -n 'rookery-page-links' core/0.1.1/src/outline.typ` —
   still present (the existing beacon this bird must not remove).
6. `rg --hidden --no-ignore -n 'rheo-ligament:attach|rheo-ligament:bind' core/0.1.1/src core/0.1.1/.marrow.typ` —
   at least one hit (the raw metadata shape, confirming no import of
   `/typ/rheo.typ` was attempted).