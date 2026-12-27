# Spike: the waterline rookery's cold build, prototyped down

**Verdict:** the 30s cold build is four expensive convergence passes over
2,453 pages. Pass 1 is registration and link walks, pass 2 citation work,
and passes 3 and 4 mostly re-render the 1,605 minted note pages, whose
footnote numbering and side-note citations are redone every pass. Three
small package changes are proven and worth filing. Together they take
`typst-compile` from **29.7s to 26.5s (-3.3s, 11%)** and a narrowed rebuild
from 4.4s to 3.6s. Each is byte-identical except one: hoisting
`_number-footnotes` out of `context` changes a word count on 2 site pages,
and only because the site counts words from `repr()` (explained below).
Hoisting `_number-footnotes` is the largest win (about 1.8s in the
combination). Filtering `@rookery/todos`' `ideas()` call to todo notes saves
about 1.1s, and a set lookup for `_is-vertebra` about 0.7s. Fusing the two
outbound-link walks is byte-identical but saves nothing measurable. Gating
`_promote-cites` made the build slower, so it is rejected. Side-note
citations cost at most about 1.7s, and no byte-identical way to cut that
cost was found. The pass count stays at 5 under every change and every
bisection tried, so no single construct could be isolated as the cause.

## Harness

Run as the bird describes: an rsync copy of `~/code/waterline/rookery` in
`/var/tmp/wc-site`, built with
`rheo compile /var/tmp/wc-site --html --input today=2026-12-26 --build-dir …`
under rheo 0.7.1. Each prototype is a copy of the flight's `packages/`, with
the copy's `[packages.rookery] path` pointed at it. Times are the
`typst-compile` figure from rheo's summary line on a plain build. Pass lines
come from separate `--iterations` builds, whose own wall time is not
reported. "Byte-identical" means `diff -rq` of the `html/` tree against the
reference build prints nothing. Two reference builds were byte-identical
to each other, so the output is deterministic.

**Step 1, reproduced.** `2453 page(s), 52.4 MB in 29.9s — typst-compile 29.7s`
and `5 convergence iteration(s) — iter(1) 14.9s, iter(2) 9.2s, iter(3) 13.7s,
iter(4) 8.3s, iter(5) 760ms`. Both are within 2% of the bird's figures. Over
five plain reference builds `typst-compile` ran 29.5 to 30.0s, a mean of
**29.7s**, so run-to-run noise is about ±0.3s. A saving under about 0.4s is
noise.

## Every build

`typst-compile` lists each plain build of that package set, in order.
Pass-1 `--iterations` times wander by ±2s between identical builds, so read
the pass columns for passes 3 and 4 and the pass count.

| Build | Change | `typst-compile` (runs) | `--iterations` line | Byte-identical |
| --- | --- | --- | --- | --- |
| ref | flight `packages/`, unmodified | 29.7, 29.5, 29.6, 30.0, 29.9 (mean 29.7s) | 5 — 14.9s, 9.2s, 13.7s, 8.3s, 760ms | — |
| P1 | `_is-vertebra` as a set lookup | 28.9, 29.2, 29.0, 29.0 (**-0.7s**) | 5 — 16.3s, 9.1s, 13.3s, 7.6s, 772ms | yes |
| P2a | `_outbound` + `_outbound-tag-selectors` fused, still over `fields()` | 29.5, 29.3 (-0.3s, noise) | 5 — 12.6s, 9.1s, 13.4s, 8.3s, 809ms | yes |
| P2b | P2a, descending only children/body/child/`_field-parts` | 29.5, 29.2 (-0.4s, noise) | 5 — 14.0s, 9.4s, 13.7s, 8.6s, 766ms | yes |
| P3 | `_number-footnotes` hoisted out of `context` (html branch) | 28.5, 28.9 (**-1.0s**) | 5 — 16.5s, 9.1s, 12.6s, 6.6s, 822ms | 4 files differ, explained (word count) |
| P4 | `_promote-cites` gated on the body having a promotable key | 30.4, 30.1 (+0.5s, **slower**) | 5 — 15.8s, 9.7s, 13.9s, 8.4s, 756ms | yes |
| P4b | `_promote-cites` recursing through an inner closure over `keys` | 30.7 (+1.0s, **slower**) | 5 — 16.3s, 9.3s, 13.9s, 8.1s, 758ms | yes |
| P5 | upper bound only: promoted citation footnotes carry the bare key, not `_full-cite` | 28.0 (-1.7s ceiling) | 5 — 15.6s, 9.1s, 13.7s, 6.8s, 619ms | no (203 files, by design) |
| P6 | todos' `todos()` calls `ideas(tagged: TODO-KEY)` | 28.5, 28.6 (**-1.1s**) | 5 — 15.9s, 9.0s, 12.8s, 7.6s, 757ms | yes |
| P6b | P6, plus `todo-dep-binds` reading `tag-data()` in place of `todo-graph()` | 29.0 (no gain over P6) | 5 — 16.3s, 9.3s, 12.9s, 7.8s, 795ms | yes |
| C1 | P1 + P2b + P6 (strictly byte-identical set) | 28.3, 27.6 (**-1.8s**) | 5 — 14.6s, 9.4s, 12.2s, 7.0s, 752ms | yes |
| C2 | C1 + P3 | 26.5, 26.6, 26.3, 26.8 (watch initial) (**-3.3s**, mean 26.5s) | 5 — 14.6s, 9.4s, 10.9s, 5.3s, 838ms | 4 files differ, explained (word count) |
| B1 | C2, `_fn-block.get().first()` replaced by `1` (bisect) | — | 5 — 14.7s, 9.2s, 11.2s, 5.3s, 747ms | not checked |
| B2 | C2, `_footnoted(body) = body` (bisect) | build fails: `failed to determine link anchor` in rheo's link rule | — | — |
| B3 | C2, `todo-blocked-by`/`todo-dep-binds` render nothing (bisect) | — | 5 — 14.0s, 9.3s, 11.6s, 5.3s, 842ms | not checked |
| B4 | C2, no bibliography rendered at all (`_bib-call`, `_full-cite`, `_margin-cite` stubbed) (bisect) | — | 5 — 14.5s, 8.9s, 11.3s, 3.5s, 517ms | not checked |
| B5 | C2, core and search `.marrow.typ` emptied: no minted pages, 848 pages (bisect) | 34.8 instrumented | 5 — 14.2s, 9.0s, 3.8s, 2.3s, 409ms | n/a |
| B6 | B5, todos `.marrow.typ` emptied too (bisect) | 35.3 instrumented | 5 — 14.5s, 9.2s, 3.8s, 2.3s, 378ms | n/a |

### The one explained difference (P3, C2)

P3 changes four HTML files: the two job-application dissertation samples,
each as a vertebra and as its minted note page. In each, one line differs:
`Word count: 2796 words.` becomes `2798 words.` Nothing else in those files
changes, and every other page is identical. The count is site code
(`nest/jobs/25-26/*/Kermode_DissertationSample*.typ`). It `query`s the
laid-out `par`s, `repr()`s their bodies and splits the result on
whitespace. Before P3, every footnote marker sat inside one opaque `context`
for the whole body. After P3, each marker is its own small `context` element
inside the paragraph, and that element `repr`s as two more tokens. The
rendered page is otherwise the same. Treat this as a fragility in the
site's word counter, not in core. Counting with `wordometer` or
`plain-text`, as `_lib/templates/paper.typ` already does elsewhere, would
not see the difference.

## Prototypes

### P1 — `_is-vertebra` as a set lookup (byte-identical, -0.7s)

`_vertebra-set` is a module-level `let`, so it is built once per compile.
A non-string handle keeps the old scan, so behaviour for `none` is
unchanged.

```diff
diff -ru a/packages/core/0.2.2/src/base.typ b/packages/core/0.2.2/src/base.typ
--- a/packages/core/0.2.2/src/base.typ
+++ b/packages/core/0.2.2/src/base.typ
@@ -82,9 +82,18 @@
 
 // `spine-flat` lists the vertebrae the author wrote, not the per-note pages
 // `.marrow.typ` mints, else a minted page's links get harvested as backlinks.
+#let _vertebra-set = {
+  let d = (:)
+  for v in _rheo-spine-flat() {
+    let h = v.at("handle", default: none)
+    if type(h) == str { d.insert(h, true) }
+  }
+  d
+}
 #let _is-vertebra(handle) = {
   let c = _rheo-ctx()
   if c == none { return false }
+  if type(handle) == str { return handle in _vertebra-set }
   _rheo-spine-flat().any(v => v.at("handle", default: none) == handle)
 }
 
```

### P2 — one outbound walk (byte-identical, no measurable saving)

P2a fuses the two walks over `fields()`. P2b, shown here, also narrows the
descent to `_field-parts`/children/body/child, the same order `_footnotes`
uses. P2b is byte-identical, so no field it skips carries a link on this
site (`link.body`, `ref.supplement` and the rest). Both changes are within
noise. Typst memoizes closure calls, so the second walk over the same body
was already cheap. The profile's 12% of pass 1 is summed thread time, not
wall time. Not worth filing for speed. It might still be worth filing as a
simplification, with a unit test covering links in fields the narrower
descent skips.

```diff
diff -ru a/packages/core/0.2.2/src/idea.typ b/packages/core/0.2.2/src/idea.typ
--- a/packages/core/0.2.2/src/idea.typ
+++ b/packages/core/0.2.2/src/idea.typ
@@ -471,15 +471,12 @@
       // RAW body, before `_flatten`: flattening rewrites `#window` markers into
       // permalinks, which would turn every transclusion into an
       // indistinguishable `link` and lose the ones nested inside other notes.
-      let links = if harvest {
-        _outbound(body)
-          .filter(t => t != id and _is-note(t))
-          .dedup()
-      } else { () }
+      let (raw-links, tag-links) = if harvest { _outbound-both(body) } else { ((), ()) }
+      let links = raw-links.filter(t => t != id and _is-note(t)).dedup()
 
       // Tag-selected windows in this note's body, deferred to `.marrow.typ`
       // for expansion once the registry is final — see `_outbound-tag-selectors`.
-      let tag-links = if harvest { _outbound-tag-selectors(body) } else { () }
+
 
       // `from` entries resolved to full registry ids through `idea-key`, the
       // same helper `#window` and `#hyperlink` use to turn any accepted name
diff -ru a/packages/core/0.2.2/src/links.typ b/packages/core/0.2.2/src/links.typ
--- a/packages/core/0.2.2/src/links.typ
+++ b/packages/core/0.2.2/src/links.typ
@@ -124,3 +124,40 @@
   for (_, v) in node.fields() { out += _outbound-tag-selectors(v) }
   out
 }
+
+// Both walks above in one pass: (links, tag-selectors).
+#let _outbound-both(node) = {
+  if type(node) == array {
+    let l = ()
+    let s = ()
+    for n in node { let (a, b) = _outbound-both(n); l += a; s += b }
+    return (l, s)
+  }
+  if type(node) != content { return ((), ()) }
+  let f = node.func()
+  if f == figure and node.at("kind", default: none) == IK { return ((), ()) }
+  if f == metadata and type(node.value) == dictionary {
+    let v = node.value
+    if "rookery-window" in v {
+      if not v.at("backlink", default: true) { return ((), ()) }
+      let sel = if v.at("filtered", default: false) or v.at("tagged", default: none) == none { () } else {
+        ((tagged: v.tagged, match: v.at("match", default: "any")),)
+      }
+      return (v.rookery-window.map(n => _pfx() + n), sel)
+    }
+    if "rookery-link" in v { return ((_pfx() + v.rookery-link,), ()) }
+    if "rookery-fn" in v { return _outbound-both(v.rookery-fn) }
+  }
+  let l = ()
+  let s = ()
+  if f == link and type(node.dest) == label { l.push(str(node.dest)) }
+  if f == ref { l.push(str(node.target)) }
+  let parts = _field-parts(node)
+  let kids = if parts.len() > 0 { parts.map(p => p.at(1)) }
+    else if node.has("children") { node.children }
+    else if node.has("body") { (node.body,) }
+    else if node.has("child") { (node.child,) }
+    else { () }
+  for v in kids { let (a, b) = _outbound-both(v); l += a; s += b }
+  (l, s)
+}
```

### P3 — hoist `_number-footnotes` out of `context` (-1.0s alone, about -1.8s in C2; byte-identical but for the word count above)

The walk now runs once, keyed on the body alone. Each marker it mints
carries its own `context` that reads `_fn-block` for `b`, and the footnote
block reads it in a second small `context`. The mint closure no longer
captures `b`, so it is the same value on every pass, and Typst's
closure-call memoization can reuse the whole walk. Passes 3 and 4 fall from
13.7/8.3s to 12.6/6.6s on their own, and to 10.9/5.3s in C2. Only the html
branch was changed. The paged branch has the same shape and should get the
same change when this is filed.

```diff
diff -ru a/packages/core/0.2.2/src/bib.typ b/packages/core/0.2.2/src/bib.typ
--- a/packages/core/0.2.2/src/bib.typ
+++ b/packages/core/0.2.2/src/bib.typ
@@ -392,18 +392,18 @@
       _fn-block-html(notes, b)
     }
   } else {
-    context {
-      let b = _fn-block.get().first()
-      _number-footnotes(
-        body,
-        1,
-        n => _fn-ref(b, n) + _fn-side(
+    _number-footnotes(
+      body,
+      1,
+      n => context {
+        let b = _fn-block.get().first()
+        _fn-ref(b, n) + _fn-side(
           b, n, notes.at(n - 1),
           refs: if notes-mode { () } else { _footnote-cite-keys(notes.at(n - 1)) },
-        ),
-      ).node
-      _fn-block-html(notes, b)
-    }
+        )
+      },
+    ).node
+    context _fn-block-html(notes, _fn-block.get().first())
   }
 }
 
```

### P4 — skip `_promote-cites` for citation-free bodies (rejected: slower)

The gate is exact: it collects the keys `_promote-cites` could act on, under
the same descent rules, and skips the rewrite when none is a bibliography
key. Output is byte-identical, but the build is 0.4 to 0.7s **slower**. The
memoized `_promote-cites(body, keys)` call is already cheap on repeat
passes, so the extra gate walk costs more than it saves. P4b tests the
other idea from the profile, that hashing the 1,630-key `keys` array on
every recursive call is the cost. It keeps `keys` in a closure capture.
That is 1.0s slower, because a fresh inner closure per call defeats
memoization across passes. Neither is worth filing.

```diff
diff -ru a/packages/core/0.2.2/src/bib.typ b/packages/core/0.2.2/src/bib.typ
--- a/packages/core/0.2.2/src/bib.typ
+++ b/packages/core/0.2.2/src/bib.typ
@@ -324,6 +324,24 @@
   node
 }
 
+// The keys `_promote-cites` could act on in `node`, under its exact descent
+// rules but with no key filtering, so the result is independent of the
+// 1,600-key bibliography and the walk takes one argument.
+#let _promotable-keys(node) = {
+  if type(node) != content { return () }
+  let f = node.func()
+  if f == metadata or f == std.footnote { return () }
+  if f == figure and node.at("kind", default: none) in (IK, WK) { return () }
+  if f == ref { return (str(node.target),) }
+  if f == cite and node.at("form", default: "normal") == "normal" { return (str(node.key),) }
+  let parts = _field-parts(node)
+  if parts.len() > 0 { return parts.map(p => _promotable-keys(p.at(1))).flatten() }
+  if node.has("children") { return node.children.map(_promotable-keys).flatten() }
+  if node.has("body") { return _promotable-keys(node.body) }
+  if node.has("child") { return _promotable-keys(node.child) }
+  ()
+}
+
 // Wrap one idea box's body: number its markers locally, then append the block.
 //
 // `_footnoted` runs FRESH every place a note's body is rendered: once for the
@@ -414,6 +432,9 @@
 // requires.
 #let _footnoted(body) = context {
   let notes-mode = _citation-mode.get() == "notes"
-  let body = if notes-mode { _promote-cites(body, _bib-keys()) } else { body }
+  let body = if notes-mode {
+    let keys = _bib-keys()
+    if _promotable-keys(body).any(k => k in keys) { _promote-cites(body, keys) } else { body }
+  } else { body }
   _footnoted-inner(body, notes-mode: notes-mode)
 }
```

```diff
diff -ruw a/packages/core/0.2.2/src/bib.typ b/packages/core/0.2.2/src/bib.typ
--- a/packages/core/0.2.2/src/bib.typ
+++ b/packages/core/0.2.2/src/bib.typ
@@ -279,6 +279,7 @@
 // `idea.typ`, which imports THIS file, so importing it back here would be a
 // cycle.
 #let _promote-cites(node, keys) = {
+  let walk(node) = {
   if type(node) != content { return node }
   if node.func() == metadata { return node }
   // `std.footnote`, explicitly — bib.typ's own scope may already see
@@ -301,28 +302,30 @@
   if parts.len() > 0 {
     let changes = (:)
     for (k, v) in parts {
-      let r = _promote-cites(v, keys)
+        let r = walk(v)
       if r != v { changes.insert(k, r) }
     }
     if changes.len() == 0 { return node }
     return _refield(node, changes)
   }
   if node.has("children") {
-    let kids = node.children.map(k => _promote-cites(k, keys))
+      let kids = node.children.map(walk)
     if kids == node.children { return node }
     return _relabel(_rechild(node, kids), node)
   }
   if node.has("body") {
-    let r = _promote-cites(node.body, keys)
+      let r = walk(node.body)
     if r == node.body { return node }
     return _relabel(_rebody(node, r), node)
   }
   if node.has("child") {
-    let r = _promote-cites(node.child, keys)
+      let r = walk(node.child)
     return _relabel((node.func())(r, node.styles), node)
   }
   node
 }
+  walk(node)
+}
 
 // Wrap one idea box's body: number its markers locally, then append the block.
 //
```

### P5 — side-note citation rendering (no byte-identical prototype; ceiling about 1.7s)

Each side note does format its citation through Typst's own
bibliography machinery. Under `citations: "notes"`, `_promote-cites` turns a
citation into a rookery footnote whose payload is `_full-cite(key, sup)`,
a `context` around `cite(key, form: "full")`. `_footnoted-inner` places
that payload twice: in the margin `_fn-side` and in the `_fn-block-html`
list. Every `cite` element then joins Typst's document-wide
`bibliography`/`cite-group` work, which Typst redoes every pass. That work
is the `bibliography` and `cite-group` rows that lead pass 4 (45% and 10%
of its self time in C2's trace). Userland Typst has no way to format a key
once and reuse the formatted text: the only formatter is `cite`, and every
placed `cite` is its own element. The prototype below is a ceiling, not a
fix. It replaces the payload with the bare key, which is not identical
(203 files differ). It saves 1.7s, mostly in pass 4 (8.3s to 6.8s). B4,
which renders no bibliography at all, shows the same thing on top of C2
(pass 4 from 5.3s to 3.5s). Rendering each promoted citation once, in
either the margin or the list but not both, would recover part of that.
It changes the HTML, so it is a design decision for the operator, not a
proven speed-up.

```diff
diff -ru a/packages/core/0.2.2/src/bib.typ b/packages/core/0.2.2/src/bib.typ
--- a/packages/core/0.2.2/src/bib.typ
+++ b/packages/core/0.2.2/src/bib.typ
@@ -289,7 +289,7 @@
   if node.func() == std.footnote { return node }
   if node.func() == figure and node.at("kind", default: none) in (IK, WK) { return node }
   let mint(target, supplement) = {
-    [#metadata((rookery-fn: _full-cite(target, supplement)))#FNK]
+    [#metadata((rookery-fn: [#str(target)]))#FNK]
   }
   if node.func() == ref and str(node.target) in keys {
     return mint(node.target, node.at("supplement", default: auto))
```

### P6 — `todos()` builds rows for todo notes only (byte-identical, -1.1s)

`ideas()` takes the calling page's handle, so its rows (which carry
page-relative `href`s) cannot be shared between pages. A cache is
therefore the wrong fix. What can change is that `todos()` asked `ideas()`
for all 1,604 rows and then kept the todos. `ideas(tagged: TODO-KEY)`
applies the same `TODO-KEY in tags` test before rows are built, in the
same order. P6b also drops `todo-graph()` from `todo-dep-binds`, which needs
only name-to-id. It gains nothing over P6, so it is not worth the extra
code.

```diff
diff -ru a/packages/todos/0.2.3/src/graph.typ b/packages/todos/0.2.3/src/graph.typ
--- a/packages/todos/0.2.3/src/graph.typ
+++ b/packages/todos/0.2.3/src/graph.typ
@@ -29,7 +29,7 @@
 // data.
 #let todos() = {
   let store = tag-data()
-  ideas()
+  ideas(tagged: TODO-KEY)
     .map(e => {
       let tags = store.at(e.id, default: (:))
       (
```

```diff
diff -ru a/packages/todos/0.2.3/src/fields.typ b/packages/todos/0.2.3/src/fields.typ
--- a/packages/todos/0.2.3/src/fields.typ
+++ b/packages/todos/0.2.3/src/fields.typ
@@ -64,10 +64,16 @@
 #let todo-dep-binds(deps) = if deps.len() > 0 {
   context {
     if _is-markup() and type(state("rheo-handle").get()) == str {
-      let graph = todo-graph()
+      // Name -> id over the todo notes, straight off the tag store: no rows,
+      // so no per-page `ideas()` build just to learn which deps resolve.
+      let ids = tag-data()
+        .pairs()
+        .filter(((_, tags)) => is-todo(tags))
+        .map(((id, _)) => (_norm(id), id))
+        .to-dict()
       deps
-        .filter(d => d in graph.nodes)
-        .map(d => _bind(_LIG-IDEA + graph.nodes.at(d).id))
+        .filter(d => d in ids)
+        .map(d => _bind(_LIG-IDEA + ids.at(d)))
         .join()
     }
   }
diff -ru a/packages/todos/0.2.3/src/graph.typ b/packages/todos/0.2.3/src/graph.typ
--- a/packages/todos/0.2.3/src/graph.typ
+++ b/packages/todos/0.2.3/src/graph.typ
@@ -29,7 +29,7 @@
 // data.
 #let todos() = {
   let store = tag-data()
-  ideas()
+  ideas(tagged: TODO-KEY)
     .map(e => {
       let tags = store.at(e.id, default: (:))
       (
```

## Pass count (step 4)

With C2 in place the build still takes **5 passes**. **No single construct
could be isolated.** Each bisection below was built on C2 and left the count
at 5:

- **The footnote block counter.** Every `_fn-block.get().first()` replaced by
  a constant (B1). Passes 3 and 4 do not move, so `_fn-block` is not what
  converges late.
- **The todos dependency contexts.** `todo-blocked-by` and `todo-dep-binds`
  render nothing (B3).
- **All bibliography and citation rendering** (B4). This makes pass 4 cheaper
  (5.3s to 3.5s) but does not remove it.
- **Every minted page.** The core and search marrows are emptied, leaving 848
  vertebra pages (B5), and the todos marrow too (B6). Passes 3 and 4 shrink
  from 10.9/5.3s to 3.8/2.3s but still run.
- Removing `_footnoted` entirely (B2) cannot be built: rheo's link rule
  fails to resolve the now-missing footnote anchors.

Together with the prior spikes (`minted-page-pass.md`,
`precomputed-idea-graph.md`, `data-only-registry.md`,
`registry-update-cost.md`, `settings-without-state.md`), this leaves the
remaining chain inside the vertebra pages themselves. Its likely shape is
registry state (pass 1), then the final registry read by windows and
`ideas()` (pass 2), then rheo's own cross-page link resolution and
whatever reads it (passes 3 and 4), then a check pass (5). It was not
bisected further. B5 says more about cost than count: **two thirds of
passes 3 and 4 are minted-page work**. So making a minted page cheaper to
re-render (P3 does this) is worth more than taking a pass away.

C2's per-pass trace (`--timings`, 7.1 GB, read with
`pass-cost-profile.py`) shows what is still re-evaluated late:

- **Pass 3** (11.1s instrumented): `_number-footnotes` is still 12.8% of self
  time, with 95,660 calls under `_footnoted` (5,161 calls) and
  `_footnoted-inner` (2,436 calls). So the bodies handed to `_footnoted`
  still differ from pass 2's on many pages, probably window and minted-page
  bodies rebuilt from the registry. P3 only removes the part of the cost
  that came from `b`. `ideas()` row building takes 8.4% inclusive over 43
  calls (`data.typ:307`), and the search filter panel 3.8%
  (a closure near `filter-panel.typ:362`, 222k calls).
- **Pass 4** (5.3s): `bibliography` 45% and `cite-group` 10% of self time.
  `ideas()` is 5.6% inclusive.
- **Pass 5** (0.8s): HTML emission and `cite-group`. Nothing in the packages
  is re-evaluated.

## Rebuilds (step 5)

`rheo watch` can be driven non-interactively. `--events <file>` appends a
JSON line per finished build, so a script waits for the initial build,
appends a comment to `nest/blog/birdkeeping.typ` and waits for the next
event. The edit narrows to **2 vertebrae in 2 rounds**
(`nest:blog:birdkeeping`, `nest:blog:taming-jagged-intelligence-with-beads-and-jj`).

| Packages | Initial (`ms`) | Narrowed rebuild (`ms`) |
| --- | --- | --- |
| reference | 30,287 | **4,409** |
| C2 | 27,028 | **3,608** |

The rebuild is not 10s for this edit. A note that is windowed or cited
widely narrows to more vertebrae and will take longer, and that case was
not measured. The `--timings` trace of the reference rebuild writes one
file per round. Round 1 (2.7s of passes) and round 2 (1.7s) each run
about 5 passes, mostly pass 2. Pass 2's inclusive time in round 1 sits in
rheo's generated bundle code (`rheo_spine.typ:548`, 65%, with 240,750 calls
at `rheo_spine.typ:1502` and 1,604 calls at `:1538`). That is ligament
reconstruction of every note in the registry. Under it is `ideas()`
(`data.typ:307`, 4 calls, 31%), which builds all 1,604 rows for the
narrowed page, and `_note-page` (`urls.typ:16`, 1,605 calls, 30%). So a narrowed rebuild
is dominated by rebuilding the whole registry from ligaments and listing it
once more. The cost scales with corpus size, not with the edit. A rebuild
that skipped reconstructing notes the edited page never reads would be the
lever. That is a rheo/core design question, outside this spike.

## Worth filing, ranked

1. **Hoist `_number-footnotes` out of `_footnoted-inner`'s `context`** (P3),
   in both the html and paged branches. Saves 1.0s alone and about 1.8s on
   top of the others (C1 27.9s to C2 26.5s). Passes 3 and 4 fall from
   12.2/7.0s to 10.9/5.3s. Byte-identical except the word count produced
   by the site's `repr()`-based counter (fix that counter in the site, or
   accept it).
2. **`todos()` asks `ideas(tagged: TODO-KEY)`** (P6). Saves 1.1s, a one-line
   change, byte-identical.
3. **`_is-vertebra` as a module-level set lookup** (P1). Saves 0.7s,
   byte-identical.

All three together: **29.7s to 26.5s cold (-3.3s, 11%)**, and a narrowed
rebuild from 4.4s to 3.6s. Not worth filing for speed: P2 (fused or
narrowed outbound walk, within noise), P4/P4b (gating or re-plumbing
`_promote-cites`, slower) and P6b (no gain). P5 (render each promoted
citation once rather than twice) is worth up to about 1.7s but changes the
HTML, so it needs a design decision first.

## Reproducing

```bash
rsync -a --exclude build ~/code/waterline/rookery/ /var/tmp/wc-site/
rsync -a --exclude node_modules <FLIGHT>/packages/ /var/tmp/wc-pkgs-p3/   # then apply a diff above
sed -i 's#^path = .*#path = "/var/tmp/wc-pkgs-p3"#' /var/tmp/wc-site/rheo.toml
rheo compile /var/tmp/wc-site --html --input today=2026-12-26 --build-dir /var/tmp/wc-proto
diff -rq /var/tmp/wc-ref/html /var/tmp/wc-proto/html
```

For a rebuild:
`rheo watch /var/tmp/wc-site --html --input today=2026-12-26 --build-dir /var/tmp/wc-watch --events ev.jsonl`.
Wait for the first `build_finished` line, edit one note, then read the
second line's `ms`.
