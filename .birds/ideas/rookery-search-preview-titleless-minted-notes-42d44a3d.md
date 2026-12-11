---
id: rookery-search-preview-titleless-minted-notes-42d44a3d
short-id: '4'
title: 'Search preview: titleless minted notes fall back to keywords'
priority: 2
labels:
- fix-search-preview-titleless
deps: []
closed: true
---
## Problem

`@rookery/search`'s modal preview pane cannot render a rich preview for any note whose
minted page was built with `display-title: false` (or `display: (title: false)`). It
falls back to the keyword-chip row instead, with the message "This note's page could
not be loaded — showing its keywords instead." — even when the page fetched fine and
is a genuine minted note. This was found on a consuming site (`maths.ohrg.org`, a
`waterline` sub-site, NOT in this repo) where every session/meeting note uses
`display-title: false`, so every one of them shows keywords instead of a real preview.

## Root cause (already located, both sides)

**Side A — `@rookery/core`'s minted page omits the `<h1>` entirely when titleless.**

`rg -n 'attrs: _themed(if use-title' /home/lox/code/_tangled/fcl.ohrg.org/rookery/core` finds one hit, in
`core/0.1.1/.marrow.typ:340` (also present verbatim in `core/0.1.0/.marrow.typ:340` —
same code, older version):

```
attrs: _themed(if use-title { (:) } else { (id: id) }),
```

This is the last argument to the `_head(...)` call that builds a minted page's header,
a few lines above (`core/0.1.1/.marrow.typ:276-341`). When `use-title` is `false` (i.e.
`display-title: false` or `display: (title: false)` was set on the `#idea`/session/etc.
that minted this page), the `<h1>` element is omitted from the page ENTIRELY — see the
comment right above it, `core/0.1.1/.marrow.typ:298-317` ("`use-title` resolving false
omits the element entirely rather than leaving it empty ... The anchor then moves onto
`.idea-head` itself (`attrs:` below)"). Instead, the enclosing header `<div>`
(`class="idea-head" data-rookery="head"`, built by `_head` in
`core/0.1.1/src/permalink.typ:198-202`) carries the note's `id` attribute directly, so
`[data-rookery="head"][id]` (or the project's own `.<prefix>-head[id]`) is still a
reliable, unique anchor for "this is note `<id>`'s own head" — there is just no `<h1>`
inside it.

The comment at `core/0.1.1/.marrow.typ:309-315` says explicitly:

```
// `data-rookery: "idea"` carries the role for a consumer OUTSIDE
// this package — `@rookery/search`'s `preview.js` fetches this
// page and locates this heading by role, since it cannot rely on
// a project's configurable `css-prefix:` class.
```

So core's own authors already knew search depends on this `data-rookery="idea"`
heading — but titleless mode drops it anyway. This bird is on the search side (Side B)
to make the consumer tolerate that, not on the core side, because core's choice to drop
an empty heading (rather than render an empty one, which core also documents as a
worse option — leaves a hole in the layout) is a legitimate rendering decision search
should adapt to, not something core should undo.

**Side B — `@rookery/search`'s `preview.js` requires an `<h1>` to find anything at all.**

`rg -n 'h1.idea, h1\[data-rookery="idea"\]' /home/lox/code/_tangled/fcl.ohrg.org/rookery/search` finds
one hit, in `search/0.1.1/src/preview.js:72`, inside `extractNote(doc, pageUrl)`:

```js
const h1 = doc.querySelector('h1.idea, h1[data-rookery="idea"]');
if (h1 === null) return null;
const head = h1.closest('.idea-head, [data-rookery="head"]') ?? h1;
```

(`preview.js:66-104` is the whole function; `73` is the early return, `74` is the
`head` lookup that already knows about `.idea-head`/`[data-rookery="head"]` — it just
never gets there when there is no `<h1>` to start from.)

`fetchNote` (`preview.js:110-125`) calls `extractNote` and turns any `null` into "no
rich content", which `keywords.js:39-70`'s `renderKeywords` renders as the "could not
be loaded" fallback — so a `null` here is indistinguishable, to the reader, from a
genuine 404 or CORS failure, even though the page loaded fine and is a real note.

## The fix

In `search/0.1.1/src/preview.js`, `extractNote`, change the lookup so a titleless
minted page's head wrapper is a valid anchor on its own, not only a landmark reached
via an `<h1>`:

1. Keep the existing `h1` lookup first.
2. When `h1` is `null`, fall back to looking for the head wrapper directly by its own
   `id` attribute: `doc.querySelector('.idea-head[id], [data-rookery="head"][id]')`.
   (The `[id]` qualifier matters: an untitled-but-shown-`<h1>` page's head wrapper
   carries no `id` of its own per `core/0.1.1/.marrow.typ:340` — the `id` only lands on
   the wrapper when `use-title` is false — so requiring `[id]` here keeps this branch
   from ever matching a page that has no note at all, e.g. the plain page in the
   existing "not a minted page" test below.)
3. If NEITHER the `h1` lookup nor this fallback finds anything, return `null` exactly
   as today.
4. Everything downstream (walking `head.nextElementSibling` to the footer, building
   the wrapper `<div>`, carrying over `style`, stripping `<script>`, resolving
   relative URLs) is unchanged — it already only cares about `head`, not about `h1`
   itself, except for reading `h1.getAttribute("style")` as the style fallback
   (`preview.js:79`: `head.getAttribute("style") ?? h1.getAttribute("style")`), which
   must tolerate `h1` being `null` in this new branch (`null?.getAttribute` /
   equivalent guard — a titleless page's style, if any, is already on the head
   wrapper per `core/0.1.1/.marrow.typ:340`'s `_themed(...)`, so `head`'s own
   attribute is the only one that can carry it here anyway).

## Non-goals

- Do NOT change anything in `core/` — the decision to omit an empty `<h1>` rather than
  render one is core's own documented tradeoff (`core/0.1.1/.marrow.typ:300-303`), not
  a bug.
- Do NOT change the `maths.ohrg.org` site (a different repository, `waterline`) — this
  bird is the upstream fix; the site is just where the symptom was noticed.
- Do NOT touch `core/0.1.0` — only the currently-imported `0.1.1` copy needs the
  consuming-side fix, and this bird only touches `search/`.
- Do NOT add a version bump to `search/0.1.1/typst.toml` / `package.json` — this repo's
  packages are resolved by git ref, not by published version number (see this repo's
  own `CLAUDE.md`, "coordinates never change"); editing the file in place is the
  established convention here.

## Steps

1. Edit `search/0.1.1/src/preview.js`'s `extractNote` (anchor:
   `rg -n 'h1.idea, h1\[data-rookery="idea"\]' search/0.1.1/src/preview.js`, currently
   line 72) to add the fallback described above.
2. Add a test case to `search/0.1.1/test/extractnote.test.mjs` (anchor:
   `rg -n 'not a minted page' search/0.1.1/test/extractnote.test.mjs`, the test at line
   40, `"extractNote: null when there is no h1.idea at all (not a minted page)"` —
   leave that test exactly as it is, it covers a genuinely different case) — a new
   test asserting that a titleless minted page's body IS still extracted:

   ```js
   test("extractNote: titleless minted page — head wrapper carries the id, no <h1> at all", () => {
     const doc = parse(`<!doctype html><body>
       <div class="idea-head" data-rookery="head" id="maths:26-09-30">
         <span class="idea-tab">tab</span>
       </div>
       <p>Body</p>
       <footer class="idea-footer">f</footer>
     </body>`);
     const box = extractNote(doc, "https://example.org/maths/26-09-30.html");
     assert.notEqual(box, null);
     assert.equal(box.querySelector(".idea-window-body").textContent.trim(), "Body");
   });
   ```

   This mirrors exactly what `core/0.1.1/.marrow.typ:276-341` emits for a
   `display-title: false` note: a `.idea-head`/`data-rookery="head"` wrapper carrying
   the note's own `id`, no `<h1>` inside it, followed by the body and a
   `footer.idea-footer`.
3. Run the package's own check.

## VERIFY

```
cd search/0.1.1
just check
```

This runs `node --test test/*.test.mjs` (which picks up the new test above alongside
every existing `extractnote.test.mjs` case, all of which must still pass unchanged —
in particular the "not a minted page" test at line 40, which must still return `null`)
and `node test/parity.mjs`. All tests pass; `just check` exits 0.

Confirm the new test actually exercises the new code path, not a pre-existing one, by
checking it fails against the CURRENT `preview.js` before your edit — i.e. verify the
bug is real before verifying the fix, by running `node --test test/extractnote.test.mjs`
once before touching `preview.js` and confirming the new test fails, then again after
your edit and confirming it (and everything else) passes.