# @rookery/search

Fuzzy search over the notes in a [`@rookery/core`](../../core/0.2.2) — by
id and title, and by full text — a Typst primitive that ranks them, a JSON
index of the corpus, an inline search bar, a site-wide overlay modal, and a
faceted filter panel.

It is a separate package rather than part of rookery because search is only
worth having with JavaScript, and rookery is deliberately the one package here
that ships none. Splitting keeps rookery buildless and puts the JavaScript in a
package built like every other one in this repo.

Two things follow from that, and both catch people out. This package **is
built**: it resolves through `dist/`, so an edit to `src/` does nothing until
you run `just build` — rookery's edits are live, these are not. And only its
Typst ranking works without rheo; the index and the bar need it. Both are
spelled out below.

```typst
#import "@rookery/core:0.2.2": idea, rookery
#import "@rookery/search:0.2.3": search-bar
#show: rookery

#search-bar()
```

## 0.2.0

The first release of this package, alongside `@rookery/core`,
`@rookery/timeline` and `@rookery/todos`, which share the number
deliberately. An alpha lineage preceded it and has been
retired wholesale; what it worked out is described below as the package rather
than as a sequence of deltas.

**ROOKERY AND ROOKERY-SEARCH MOVE IN LOCKSTEP, and this is a real footgun
rather than a version-pinning nicety.** The note registry's state key is not
versioned, so a document that ends up with one version of rookery and a
different version of this package has two readers disagreeing about the record
shape, and the build fails inside a `state` read rather than anywhere that
names the mismatch. Install the two at the same version, always.

### Migrating from the alpha lineage

**The JSON island's date key is `created`, not `updated`.** Rookery has no
`updated` field at all any more — the question it answered belongs to
`@rookery/timeline`'s log — and a key named `updated` carrying a creation
date is exactly the drift the rest of this package's comments exist to prevent.
The empty-query browse listing sorts on `created` for the same reason: left
reading the old key it would have found `none` on every row, dropped every note
into the undated bucket, and quietly reverted the default listing to id order,
with no error and the wrong answer. If you built your own UI on `readIndex`,
read `row.created`.

**The island's `body` field is not prose.** It used to be a prefix of the
note's own text; it is a weight-ordered list of the note's most distinctive
terms — keyword soup, and unreadable as a summary. Anything rendering `body` as
text renders soup. Read a note's prose from its own minted page instead,
`idea-href()` plus a `fetch`, which is what `#search-modal`'s own preview pane
does; see "The preview pane fetches the note's page" below.

## Import both packages, in your own files

**A project using search must import `@rookery/core` AND `@rookery/search`
in its own `.typ` files.** This is a requirement, not a tidiness preference.

rheo only scans a project's own files for package imports — not the packages
those files' packages import in turn. So importing only `rookery-search` and
reaching rookery through it does not register rookery with the build. The cost
is not cosmetic: rookery's `.marrow.typ` never runs, **no note pages are minted
at all**, and with no minted pages there are no hrefs, so the index comes out
empty and the bar has nothing to link to. Its stylesheet is missing too.

In practice this is free — a project with notes in it writes `#idea`, and so
imports rookery already. It is stated here because the failure is silent: a
build with no rookery import succeeds, and produces a search bar that finds
nothing.

For the same reason this package does **not** re-export rookery's functions.
There is no arrangement in which importing rookery-search alone is correct, so
it does not offer one.

## What needs rheo

Four functions, and they do not all need the same things:

- **`search-ideas(query)` — no rheo, no JavaScript.** It ranks the corpus and
  hands you the matches; you render them however you like. Works under plain
  `typst compile`, and a static list of results is a real answer, not a
  fallback.
- **`search-index()` — rheo only.** Its rows link to minted note pages, and
  only rheo mints them. Without rheo every link would be `none`, so it emits
  nothing at all rather than shipping a browser a list of nulls.
- **`search-bar()` and `search-modal()` — rheo only**, twice over each: the
  same minted pages, plus a script that rheo injects from this package's
  manifest. Both emit nothing without rheo, rather than rendering an input or
  a trigger that could never work.

None of the last three is useful in a single-document build anyway — a PDF has
no pages to navigate between and nothing to run a script.

Where rheo is what you build with, it must be **rheo >= 0.5.2**. All three
rheo-only functions are downstream of the note pages rookery mints from its
`.marrow.typ`, and inlining a package's `.marrow.typ` landed in 0.5.2. On an
older rheo nothing errors — no pages are minted, so the index comes out empty
and the bar/modal have nothing to link to, which is the same silent failure as
forgetting to import rookery at all.

OBSERVED (rheo 0.5.2, built from source at tag `v0.5.2`; typst 0.15.1), on a
project importing both this package and rookery: `dist/lib.js` and
`dist/search.css` are copied to `build/html/rookery/search/` and
linked from every page's `<head>` at the correct depth-relative prefix
(`rookery/…` at the root, `../rookery/…` one level down), and the JSON index
parses with one row per note, every `href` resolving to a minted page that
exists on disk. So both manifest keys this package depends on —
`[tool.rheo.html] js_scripts` and `css_stylesheet` — and its `.marrow.typ`
corpus cache all work on the declared floor.

ONE SURFACE IS NEWER, and the manifest's `min_version = "0.6.2"` already covers
it: `mode: "asset"` writes its index with Typst's bundle-target `asset(path,
data)`, which rheo routes into the output directory. VERIFIED (rheo 0.6.2;
typst 0.15.1) on a 360-page project: `rookery/search/index.json` lands beside
this package's own scripts, and re-basing its rows the way `src/island.js` does
reproduces the inline island's JSON exactly, on a root page and a nested one
alike.

## Searching, without JavaScript

`#search-ideas(query)` ranks the corpus and hands you the matches as data. It
is pure Typst — no rheo, no JavaScript, nothing in the browser — which is why
it is a layer of its own rather than something the search bar hides inside.

```typst
#import "@rookery/search:0.2.3": search-ideas
#context {
  for e in search-ideas("") {
    let shown = if e.text == "" { e.name } else { e.text }
    if e.href == none [ - #link(label(e.id), shown) ]
    else [ - #link(e.href, shown) ]
  }
}
```

That is a whole static index of the rookery, rendered at compile time. An empty
query matches everything, so the same function does double duty as "list them
all". Pass `limit: 10` to cap it.

**It has to be called inside `#context`** — it reads rookery's registry, and
reading a Typst state whole is only legal there. It is not a context function
itself, because a context function can only return content, and this returns
data you can filter and count.

Each entry is everything rookery's `#ideas()` gives you — `id`, `name`,
`title`, `text`, `label`, `tags`, `body`, `href`, `page`, `created` — plus `score`
and `kind`. Sorted TWO TIERS deep: every `kind: "name"` row (matched on id or title)
before every `kind: "body"` row (matched only on body text), best score first
within each tier, ties falling back to id order, so a build is reproducible.
`href` is `none` without rheo, since nothing mints note pages there; link to
`label(e.id)` instead, as above.

**`body-search: false` drops the second tier**, leaving ids and titles: no row
comes back `kind: "body"`, and a note findable only by a word buried in its own
prose stops being findable at all. That is a judgement about a particular
corpus, not a default worth picking — for a rookery whose notes are looked up
by name, a four-word query landing on the one note that mentions all four in
passing, above the note actually called that, is noise. The same switch is
carried through `#search-index`, `#search-bar` and `#search-modal`, where it
also stops shipping body text to the browser at all; see "Ids and titles only"
below.

**`tags: "phd"` narrows the corpus instead**, so `#search-ideas("", tags: "phd")`
is a static index of just the notes tagged `phd`. It changes what is searched,
not what the query matches; see "Scoping the corpus by tag" below.

**A `tags:` CLAUSE in the QUERY narrows it too**, on a different axis — the
reader's rather than the author's. `#search-ideas("tags:draft window")` keeps
the notes tagged `draft` and ranks those by the text clause `window`, and the
same expression works typed into the bar or the modal. See "Filtering by tag"
below.

### What matches, and what doesn't

**id and title** match by **subsequence** — the note's better-scoring one of
the two. So "wnd" finds `windows`, and a note is findable both by the name you
type into `#window` and by the title you read on the page.

Scoring rewards, in rough order of weight: characters matched in a contiguous
run, a prefix match, matching near the start, and the note being close in
length to the query. That last one is why "window" ranks `windows` above
`window-depth` rather than tying them.

`-` and `_` fold to a space **on both sides**, so `flat-ids` is findable as
"flat ids" — and still as "flat-ids", because the query folds too.

**The body matches too, but by a different rule.** A subsequence match over a
2000-character body is close to useless — it matches almost every query
against almost every note, and the length term above collapses to zero for
all of them, so the surviving score is noise. `body-score` is instead an
**AND** match: split the (folded) query on whitespace, and EVERY term has to
appear somewhere in the body, or the note does not match on body at all — one
term missing is a miss, not a partial credit. Among notes that do match,
earlier and more frequent term occurrences score higher, and the whole phrase
appearing contiguously scores a bonus on top.

**A body match never outranks an id/title match** — that is the two tiers
above, not a blended number. A reader looking for a note by name should never
have it pushed below some other note that happens to mention the word six
times; a weighted sum only approximates that and needs constant retuning,
where two tiers say it plainly. `kind` on each result is what tells a caller
(and the modal's preview pane) which rule matched.

**A tag is never a search TERM**, on id/title or on body. A bare "phd" finds
the note *called* that, not the notes *tagged* with it. What tags do instead is
choose the corpus, by two routes that both run before anything is scored: the
author's `tags:` parameter (see "Scoping the corpus by tag" below) and a
reader's own `tags:` clause anywhere in the query (see "Filtering by tag"
below). Neither turns a tag into something the query scores against.

**Accents are not folded**, on id/title or on body: "cafe" does not match
"Café". Fixing it means Unicode normalisation that the JavaScript half of this
package would have to reproduce character for character, and a rule that
disagreed with itself between the static list and the live bar would be worse
than one that is simply narrow.

No stemming and no stop words either, on either rule — a plural, a different
tense or a word like "the" has to be typed as it appears in the note.

`#fuzzy-score(hay, query)` and `#body-score(body, query)` are public too —
`none` for no match, otherwise an
integer. Rank something other than notes with it, or sort matches your own way,
without inventing a second rule that disagrees with the bar's.

## Filtering by tag

A query is one boolean CLAUSE TREE. A `field:value` atom (`tags:draft`) is a
**gating** clause — it decides which notes are candidates and contributes no
score; a bare word is a **scoring** clause — it is ranked the way "What
matches, and what doesn't" above describes, and it gates too, on whether it
matched at all. `&`, `|` and `!` compose either kind exactly the same way, so
a tag and a text term can share ONE expression rather than opening two
separate queries:

```
tags:draft window depth     among my drafts, ranked by "window depth"
tags:draft                  every draft, newest-dated first, then by title in natural order
window depth                no tag clause, just two ranked terms — unchanged
tags:                       a field with nothing after its colon is no filter: everything
```

This is the READER's axis, typed into a bar or a modal. The `tags:`/`match:`
PARAMETERS on `#search-bar`, `#search-modal`, `#search-index` and
`#search-ideas` are the AUTHOR's, fixed at build time — see "Scoping the corpus
by tag" below. Both exist, both narrow before anything is scored, and they
compose: a reader's expression filters within whatever the parameter already
selected.

The rule is written twice, once per language — `parse-tag-query`/
`eval-clauses`/`split-query` in `src/lib.typ` and `parseTagQuery`/
`evalClauses`/`splitQuery` in `src/search.js` — so `#search-ideas`
and the live bar answer the same query identically. `just parity` pins the two
over dozens of cases in `test/parity.typ`, diffing the parsed expression itself
as data rather than only its final verdict.

### The grammar

`&` binds tighter than `|`, `!` binds tightest of all, and `()` groups. An
unescaped SPACE is an implicit `&` between two clauses — the rule SQLite's
FTS5 states in its own grammar (<https://www.sqlite.org/fts5.html>) — so
`tags:draft window` reads as `tags:draft&window` without the reader ever
typing the operator:

```
tags:draft&window         tagged draft AND matching "window" — same as tags:draft window
tags:draft|window         tagged draft OR matching "window"
tags:a|b&c                a OR (b AND c) — `&` first, without parentheses
tags:(a|b)&c              the grouped form: (a OR b) AND c
!tags:draft window        NOT tagged draft AND matching "window"
!(tags:draft|tags:todo)&note   matching "note", and neither tagged draft nor todo
```

`AND`, `OR` and `NOT` (case-insensitive, and only as a whole atom — `android`
is untouched) spell `&`, `|` and `!`, and `field:value` plus that keyword
spelling is Lucene's classic query syntax
(<https://lucene.apache.org/core/8_0_0/queryparser/org/apache/lucene/queryparser/classic/package-summary.html>).
A `-` that opens a fresh atom spells `!` too; one that lands inside an atom
already started stays a literal hyphen:

```
tags:draft AND window     same tree as tags:draft&window
tags:draft OR window      same tree as tags:draft|window
NOT tags:draft window     same tree as !tags:draft window
-tags:draft window        same tree as !tags:draft window
window -depth             matching "window" and NOT matching "depth"
in-progress                one atom — the `-` here is not leading a fresh one
\AND                       the literal atom "and", `\` exempting it from the keyword
```

`!` is right-associative, which is what makes a stacked negation parse rather
than emit a `!` with nothing under it: `tags:!!draft` is `tags:draft`, and
`tags:!!!draft&note` is `tags:!draft&note` — note `note` there is a BARE WORD,
scored as text, because `tags:` no longer opens a whole sub-expression that a
later bare atom implicitly joins. A second field clause under one negation, or
one `&`/`|`, needs its own `tags:`: `!tags:draft&!tags:todo`, not
`!tags:draft&!todo`.

### Where a clause ends

Nowhere — the whole query is one tree, and `tags:` is a field name like any
other rather than a prefix that has to open the string. `tags:draft` inside a
bigger query is still a gating clause on the tags it names, wherever it sits:

```
window tags:draft      matching "window" AND tagged draft
tags:draft window      the same tree, read the other way round
```

The one thing that still ends a clause the way it always did is UNESCAPED
whitespace inside a run of them: repeated spaces cost nothing, `parse-tag-query`
absorbing them instead of emitting an empty clause between two `&`s.

### The escape set, and it is frozen

`\` takes the next cluster literally into the current atom. The characters that
need it are exactly `( ) | & !` and `\` itself:

```
tags:a\&b         the single tag `a&b`
tags:a\|b|c       the tag `a|b`, OR the tag `c`
tags:\(paren\)    the tag `(paren)`
tags:a\ b         the tag `a b` — an escaped space does not end the expression
```

**The set is frozen, and that is part of the contract rather than an
implementation detail.** Promoting some further character to an operator later
would silently change what queries already written mean — a tag containing it
would stop being addressable, and no error would say so. That sentence is why
`!` shipped in the first version instead of being added when someone wanted it.

### Prefix matching, and the honest consequence

An atom matches a tag **by prefix** on the folded form. `tags:note` matches
`note`, `notebook` and `notes` alike, and **there is no way to spell "exactly
note"**.

That is deliberate. The bar and the modal are incremental: with exact matching,
every keystroke of a tag until the last one shows an empty list, so a reader
typing `draft` would see nothing at all four times out of five.

The mitigation is legibility rather than precision — each row in the MODAL
shows that note's own tags as pills on a second line, so a `notebook` hit
explains itself instead of looking like a mystery. **The dropdown ships them
hidden**, and a site that wants the same mitigation in the bar writes one rule:

```css
.rookery-search-results .rookery-search-tags { display: flex }
```

See "Tag pills on a result row" below for why that is the default.

### Folding: `a-b`, `a_b` and `a b` are one tag

Atoms and tags both go through the same `_fold` the rest of the package uses —
lowercase, `-` and `_` read as a space — and on both sides, so all three of

```
tags:in-progress
tags:in_progress
tags:In\ Progress
```

match a tag written `in-progress`, `in_progress`, `In Progress` or `In-Progress`.
It follows that `a-b`, `a_b` and `a b` are the SAME tag as far as search is
concerned; no query distinguishes them.

### Nothing typeable is an error

**Parsing never fails.** A live search box types every prefix of a valid query
on the way to it — `tags:(a|` is what a reader has typed one keystroke before
`tags:(a|b)` — so an incomplete expression cannot be treated as a failure.
Every malformed form REPAIRS instead. MEASURED, these are the actual answers —
`a` and `b` are BARE WORDS, so each still SCORES as text once the dangling
operator or group around it is gone:

```
tags:draft(a|          unclosed group; the dangling `|` is skipped for want of
                       operands, matching tagged-draft rows scored by "a"
tags:draft&a           dangling operand and operator both work — matches
                       what tags:draft&a matches, gated and scored the same
tags:draft&            dangling operator, the same skip: matches `tags:draft`
tags:)a                unmatched close, discarded: matches what `a` alone matches
a\                     a trailing `\` has nothing to escape and is dropped: `a`
tags:draft&&a          the doubled `&` collapses: matches `tags:draft&a`
tags:((draft))         redundant groups: matches `tags:draft`
tags:                  a field with nothing after its colon: no filter, every note matches
```

The parser does record WHY it repaired (`unclosed-open`, `unmatched-close`,
`trailing-backslash`) on the `repaired` field of its result. Nothing reads that
field yet; it is there for an affordance in the bar.

This holds on the Typst side too — `#search-ideas("tags:draft(a|")` returns
matches rather than failing the build. One lenient rule shared by both
languages is also the only version of this that could be parity-tested: two
different error paths cannot be diffed against each other.

### A gating clause is a predicate, never a scorer

A `tags:` clause adds **no third tier and no score bonus**, and leaves the
two-tier ranking above exactly as it was: it always resolves to score `0`, so
`&`'s sum and `|`'s max both pass a scoring clause's own score straight
through. A tree with NO scoring clause at all — `tags:draft` alone — has
nothing to rank by, and every survivor lands in the name tier at score 0 —
which is THAT tie breaks by date, newest first, undated notes falling to the
end. Ties that remain break by title in natural order, so `§2` comes before
`§10`, then by id (the same default browse order described above).

**Highlighting uses scoring clauses only.** MEASURED in a browser, `tags:phd
alpha` marks "Alpha" in a title and "alpha" in an id and nothing else — the
`tags:phd` clause is an instruction, not something any note contains, so
marking it would highlight the query rather than the match. A bare
`tags:draft` still opens the dropdown, the raw input being non-empty, and
marks nothing.

This is the model Lucene's `BooleanClause.Occur` names — MUST gates and
scores, FILTER gates with zero score, SHOULD scores when it matches,
MUST_NOT excludes with zero score
(<https://lucene.apache.org/core/6_2_1/core/org/apache/lucene/search/BooleanClause.Occur.html>).
`tags:` plays FILTER; a bare word plays MUST.

**Two composition rules are easy to get wrong, and both are deliberate.** A
negated clause never contributes a score penalty: `!a`'s score is always `0`,
whatever `a` would have scored had it matched — the same rule Xapian's
`OP_FILTER` follows, taking its weight from the left side only
(<https://xapian.org/docs/apidoc/html/classXapian_1_1Query.html>). And an `|`
branch that did not match costs nothing: `a|b`'s score is the max over
whichever side(s) actually matched, never a sum that punishes the side that
missed.

**An unknown field falls back to a text clause** over the reconstructed
`field:value` string, rather than matching nothing. A rookery's own ids are
shaped `idea:flat-ids`, so `idea:flat` — `idea` naming no field this package
knows — still scores as the text "idea:flat" against a note's id, which is
what keeps an id typed with its own colon findable.

**A row's tier is the best tier any of its matched text clauses reached.**
`window depth` can score "window" against a title and "depth" only against a
body, on the same row — each text clause tries the name tier first and falls
to the body tier only on a miss there — and the row still lands in exactly
one tier: name if any matched clause did, body otherwise. A gating clause
never moves that needle, carrying no tier of its own.

### What it costs

Filtering happens BEFORE scoring, which makes a `tags:`-only tree **cheaper**
than one carrying a scoring clause rather than dearer: the pool the body tier
walks shrinks before it is walked. MEASURED in node over a synthetic corpus
with 1200-cluster bodies, per keystroke:

| corpus | `window depth` | `tags:note&tags:draft` |
| --- | --- | --- |
| 500 notes | 1.734 ms | 0.096 ms |
| 5000 notes | 15.1 ms | 0.850 ms |

Parsing itself is 1-2 microseconds, which is why it does not show up in those
numbers.

**A negation is the exception**, keeping most of the corpus: `!tags:draft
window depth` costs the baseline, 13.2 ms at 5000 notes. No speedup, and no
regression either.

Typst-side a parse is about 60 microseconds, and a build parses once — the
split happens before the ranking loop rather than per row.

Carrying each note's tags in the JSON island costs about **18 bytes a note**.
MEASURED at 40 tagged notes, before bodies became a term budget (they were then
capped at a 1200-cluster prefix): 51.1 KB -> 51.8 KB, so +723 B, +1.4%. The per-note
cost is unchanged by the term budget; the percentage is larger, the rest of the row
having shrunk.
**That is why there is no `tag-search: false` switch to match `body-search:
false`**: 18 bytes a note does not earn a knob, where `body-search: false`
removes the largest field in the row — a tenth of the island, measured above —
and settles a real per-project question about whether full-text hits are noise.

### The limits of a tag query

- **No way to express an exact tag match.** See prefix matching above:
  `tags:note` cannot be narrowed to exclude `notebook`.
- **A tag containing a space produces a broken class, here and in rookery
  alike.** `#idea` validates tags nowhere, so a tag written `my tag` already
  emits a two-class `idea-tag-my tag` in rookery's own output; the pills this
  package renders reproduce that rather than sanitising it. A package quietly
  disagreeing with rookery about what class a tag carries would be worse than
  reproducing a hazard rookery already has.
- **The whitespace test is each language's own `trim`**, and JavaScript trims
  U+FEFF where Rust does not. A query containing a zero-width no-break space
  therefore parses one clause further in the browser than in Typst. Stated for
  completeness: it cannot arise from typing.
- **A note whose title or body contains the literal string "tags:draft"** can
  still be found by typing it: nothing here recognises a substring mid-clause,
  only a token that begins a fresh atom (an unescaped space, `&`, `|`, `!`,
  `(` or `)`) can start a new field. `tags:draft` as one contiguous run of
  characters inside a bare word is just that word.

### Building your own UI on the same rule

`#parse-tag-query(src)`, `#eval-clauses(rpn, resolve)`, `#eval-tag-query(rpn,
tags)` and `#split-query(q)` are public, and so are their ports
`parseTagQuery`, `evalClauses`, `evalTagQuery` and `splitQuery` on the
`RookerySearch` global — the same reason the ranking is exported there. A
site with its own search UI should run the reader's own rule rather than
fork it or write a second one that disagrees with the bar about what
`!tags:draft` means.

The global stands **however the package was installed** — from a release, where
vite's IIFE assigns it, or straight off a git ref, where `src/search.js` assigns
it itself. It used to appear only in the first case, so the same site code
worked or did not depending on which coordinate a project happened to use.

`split-query` is the entry point a UI wants: it returns `(rpn, repaired)` —
the WHOLE query as one clause tree, gating and scoring clauses both, and no
text sits outside it, because a bare word is itself a scoring clause
`eval-clauses` composes with a field clause exactly as it composes two field
clauses. `parse-tag-query` is `split-query`'s own
implementation and returns the same shape. `eval-clauses(rpn, resolve)` walks
that tree over a caller-supplied `resolve(field, value)` returning `(matched,
score)` — this is what `_rank`/`search` call once per row, with a `resolve`
scoring a bare word (`field == ""`) against the row's own text and gating a
`tags:` field against its tags; see `src/rank.typ`'s `_resolve` for the exact
shape, including its fallback for a field this module does not know.
`eval-tag-query(rpn, tags)` is the narrower, tag-only convenience atop it —
every clause read as a tag name regardless of field, matched by PREFIX — for
a caller with no text to rank. It expects tags **you have folded yourself** —
the expression's atoms are folded when parsed, and folding one side only
would make `in-progress` unfindable as "in progress". JavaScript exports
`fold` for it; the Typst `_fold` is private, so a Typst caller spells out the
same three steps: `lower(t).replace("-", " ").replace("_", " ")`.

## Scoping the corpus by tag: `tags:` and `match:`

This is the AUTHOR's `tags:`, a build-time parameter, and it is a different
thing from the reader's `tags:` expression in a query string — see "Filtering by
tag" above. The parameter decides what is in the corpus at all, on every page it
renders on; the reader's expression filters within that, at each keystroke.

The parameter narrows WHICH notes are searched. **It does not make the query
match tags** — ranking still looks at id and title, and at body text when
`body-search` is on, and never at a tag, whichever axis put a note in the pool.

Both parameters are rookery's own, passed straight through to its `#ideas()`:

- `tags` — `none` (the whole rookery; the default), one tag as a string, or an
  array of tags.
- `match` — `"any"` (the default) or `"all"`. Given an array, `"any"` keeps a
  note carrying at least one of those tags, `"all"` only a note carrying every
  one of them.

`#search-ideas`, `#search-index`, `#search-bar` and `#search-modal` all accept
the pair. `tags: none` indexes the whole rookery exactly as it did before this
existed, so no existing call changes behaviour.

**The predicate is not reimplemented here.** This package does not filter by tag
itself and does not import `#idea-tag-names`: rookery owns the rule — the same one
`#window(tagged: …)` applies — and this is a pass-through. One rule written twice
drifts, and it would drift silently, a bar and a window quietly disagreeing
about what "tagged phd" means.

Two things follow from narrowing in Typst rather than in the browser. An excluded
note is never scored, and never pays for its plain-text body conversion either,
because `#ideas()` filters before it builds each row. And the JSON island holds
only the notes that survived, so a scoped bar ships a smaller island — inline on
every page, so the saving is multiplied by the page count, the same arithmetic as
the `body-search: false` measurement below.

The island DOES carry each note's own `tags`, and that is the reader's axis
rather than this one: the parameter's selection is settled in Typst, but a
reader's `tags:` expression is evaluated per row in the browser, so the field
has something left to read it. It costs about 18 bytes a note — see "What it
costs" above.

### A bar over one tag

```typst
#import "@rookery/search:0.2.3": search-bar
#search-bar(tags: "phd", placeholder: "Search phd notes")
```

That bar finds the notes tagged `phd` and nothing else. A note without that tag
is not in its island at all, so no query typed into it can reach one.

### Two bars, two tags, one page

Two scopes are two corpora, so they are two islands — `elem-id:` names them, and
both bars keep `index: true`:

```typst
#search-bar(tags: "phd", elem-id: "phd-index", placeholder: "phd notes")
#search-bar(tags: "trip", elem-id: "trip-index", placeholder: "trip notes")
```

Nothing new is needed for this. `elem-id:` already names the island a bar reads
(the wrapper's `data-rookery-search` carries that name), and the markup carries
no other id, so the pair coexists on one page. Note how it differs from the
`index: false` case below: two bars over the SAME corpus share one island and the
second passes `index: false`, where two bars over DIFFERENT corpora are two
islands and each emits its own.

`match: "all"` scopes to an intersection instead of a union:

```typst
#search-bar(tags: ("phd", "draft"), match: "all", elem-id: "phd-draft-index")
```

## The corpus in the browser

A compile-time search is not a search box. For that the browser needs the
corpus, and `#search-index()` gives it one. Under the default `mode: "asset"`
the build writes ONE file and each page carries a pointer at it:

```html
<!-- rookery/search/index.json, written once by this package's .marrow.typ -->
[{"id":"idea:flat-ids","name":"flat-ids","text":"Flat ids, and why","tags":["phd"],"body":"flat ids …","href":"ideas/flat-ids.html"}, ...]

<!-- on a page one directory down -->
<script type="application/json" id="rookery-search-index"
        data-rookery-search-src="../rookery/search/index.json"
        data-rookery-search-base="../"></script>
```

Under `mode: "inline"` the same rows go into the page itself, which is what
this package did for every page before the asset existed:

```html
<script type="application/json" id="rookery-search-index">[{"id":"idea:flat-ids", ...}, ...]</script>
```

**Prefer the asset. `"inline"` is for `file://` and nothing else.** A `file://`
page cannot fetch, so it must carry its own copy; over `http(s)://` the asset
is better, and the gap widens with the site, because an inline island is
duplicated once per emitted page. MEASURED on a 320-note rookery emitting 360
pages, where the island had grown to 112 KB:

| | build | peak RSS | output |
| --- | --- | --- | --- |
| `mode: "inline"` | 29.4s | 5.5 GB | 45 MB |
| `mode: "asset"` | **2.2s** | **0.75 GB** | **5.0 MB** |

Nothing that makes the per-page work cheaper closes that gap, and it is worth
knowing which dead ends were measured on the same site before reaching for one:
`body-search: false` still costs 20.5s, `body-terms: 8` (a 4 KB island) costs
28.6s, and hoisting the whole row set to the bundle root costs 19.6s. The cost
is the duplication.

**Predicting the inline cost.** An island is roughly `notes x bytes-per-row`,
and a row is dominated by its `body` — 48 terms averaging about 9 characters,
so ~450 B, plus ~80 B for the id, name, title, tags and href. Call it 500 B a
note, and the inline total is that times the number of pages carrying a bar
(every vertebra, plus every minted note page):

| notes | island | x 100 pages | x 400 pages |
| ----- | ------ | ----------- | ----------- |
|    40 |  20 kB |      2.0 MB |      8.0 MB |
|   100 |  50 kB |      5.0 MB |       20 MB |
|   320 | 112 kB |       11 MB |       45 MB |

The bottom-right cell is the site that prompted the asset mode. Past 8 MB the
package says so itself: `#search-index` emits a hidden
`.rookery-search-budget-report` div naming the three numbers and the switch —
a report, never a panic, because inline is a legitimate choice and a `file://`
project has no other. `rheo compile`'s own one-line build summary carries the
page count and total output bytes for every project regardless.

**A row's `href` is page-relative in both modes.** The shared file carries
site-root paths, because it cannot hold a path measured from each of 360 pages;
each page publishes its own depth prefix as `data-rookery-search-base`, and
`src/island.js` joins the two on read. Everything downstream of that read —
the bar, the modal, the preview pane — sees the same `row.href` either way.

**A tag-filtered index is always inline.** Note count and document frequency
are properties of the corpus, so a `tags:`-scoped index's terms are genuinely
different terms; one shared file cannot serve them. `#search-index(tags: "phd")`
falls through to the inline path whatever `mode:` says.

One row per note: `id`, `name`, `text` (the plain-text title, `""` when there
is none), `tags` (the note's own tag array — **the key is absent** when it has
none, rather than written as `[]` per row), `body` (the plain-text body, `""`
when there is none) and `href`.
The field is `text` and not `title` deliberately — it is the same name,
meaning and type as `search-ideas` returns, and a name that meant content in
Typst and a string in JSON is how a consumer gets it wrong.

**`tags:`/`match:` decide which notes reach the island**, and the `tags` field is
what a READER's own `tags:` expression is evaluated against, per row, once they
are there — the two axes again, and see "Filtering by tag" above. The author's
selection is settled in Typst; the field is the reader's to filter with.

**`body` is a term budget, not the whole note.** `search-index`'s `body-terms`
parameter (48 by default) keeps each row's most distinctive terms and drops the
rest, and `df-ceiling` (40 by default) drops terms shared across more than that
percentage of the corpus first. MEASURED for rookery.ohrg.org: its
`content/*.typ` sources total ~31 KB across roughly 40 notes, so an uncapped
index would cost on the order of 20-25 KB of JSON per row-set (it compresses
well, being prose). A term the budget cuts stays findable through the
Typst-side `#search-ideas`, which never truncates. The budget matters most
under `mode: "inline"`, where the row-set is duplicated per page; under
`mode: "asset"` it is paid once.

### The corpus is compressed once per build, not once per page

Under `mode: "inline"`, `#search-index` runs on every page that carries the
island, and the corpus pass behind `body-search` costs far more than the
island's own JSON. Under rheo the whole compression is hoisted into this
package's `.marrow.typ`, which runs ONCE at the bundle root, and every page
reads the finished terms back out of a state keyed by note id. Under
`mode: "asset"` the same marrow pass writes the finished index straight to
`rookery/search/index.json` and no page runs any of this.

MEASURED on a synthetic rookery — 200 notes of 1500 words, 40 vertebrae, one
`#search-modal` each:

| | build |
| --- | --- |
| before, compressed per page | 10.9s |
| after, compressed once | 6.3s |
| `body-search: false` (no corpus pass at all) | 1.0s |

The island's bytes are identical either way — this is a timing change and
nothing else. What is left is the one corpus pass, which is the irreducible
part.

Two cases fall back to compressing inline, and both are correct rather than
merely tolerated:

- **Without rheo.** There is no bundle root, the marrow never runs, and the
  state keeps its empty default. Plain `typst compile` behaves exactly as it
  did.
- **A tag-filtered index**, `#search-index(tags: "post")`. Note count and
  document frequency are properties of the CORPUS, so a filtered index's terms
  are genuinely different terms and have to be computed over the notes it
  selected. Same for a non-default `body-terms`/`df-ceiling`, which the marrow
  does not know to precompute.

### Skipping the body pass: `rookery-search-body=off`

`rheo compile --input rookery-search-body=off` skips the body pass for the whole build; `on`, the default, changes nothing, and any other value is an error. No note body is tokenized or compressed into terms, and no index row carries a `body` field. The per-call `body-search: false` cannot do this in the default asset mode, because the shared index is built once at the bundle root whatever any one modal asks for. On a 1,604-row index the pass costs about 1.4s of a cold build. Use the input in a development loop that wants the fastest rebuild, or on a site whose full-text search is served by Pagefind from the built HTML and needs none of these terms. Ids, titles and tags stay searchable.

### Ids and titles only: `body-search: false`

`body-search: false` leaves the `body` field OUT of every row, so the island
carries `id`, `name`, `text`, `href` and a tagged note's `tags` and nothing
else — a reader's `tags:` filter keeps working with body text gone, having never
read that field. It is the one switch
for "search this rookery by name, not full text", and it is accepted by
`#search-ideas`, `#search-index`, `#search-bar` and `#search-modal` alike —
configure it where you invoke the package in your own files:

```typst
#import "@rookery/search:0.2.3": search-modal
#search-modal(placeholder: "Search weeknotes", body-search: false)
```

MEASURED on weeknotes.ohrg.org (56 indexed notes, 69 output pages): the island
goes from **54,610 bytes to 5,456**, a tenth of the size, and the whole build
from 17 MB to 14 MB — the island ships inline on every page, so its bytes are
multiplied by the page count. The `body-terms` budget bounds that cost; this
removes it.

No JavaScript counterpart is needed, and that is by construction rather than
luck: the browser reads a missing `body` as `""`, and the body matcher returns
no score for an empty haystack, so no row can reach the body tier.

Two consequences, both intended. A note findable only by a word in its body
becomes unfindable — that is the point. And the modal's keyword-row fallback is
built from this same field, so with it gone the pane shows "No preview" wherever
it cannot fetch the note's own page: `file://`. Over http the fetched preview is
unaffected, so a served site loses nothing but the bytes.

The hrefs are **relative to the page the call sits on**, so an index emitted
from a site's shared template comes out right on a nested page too — `../ideas/…`
there, `ideas/…` at the root. The rows are id-ordered, so the island is
byte-stable between builds and a diff of the output means something.

`#search-bar()` emits this for you; call it directly only when you are building
your own UI, or when several bars share one index. Reading it is one line:

```js
const rows = JSON.parse(
  document.getElementById("rookery-search-index").textContent,
);
```

Rank those rows with `RookerySearch.score(hay, query)` — the same rule
`#fuzzy-score` applies at compile time, ported. Use it rather than writing a
second one, so a custom UI and the built-in bar agree about what "best match"
means.

**HTML under rheo, and nothing else.** Every row needs an `href` and only rheo
mints the pages those point at, so under plain `typst compile` the rows filter
to nothing and no island is emitted at all — rather than shipping a browser a
list of `null`s. Under a paged or EPUB target nothing is emitted either: a
`<script>` is meaningless in a PDF, and EPUB readers may refuse or strip it.

## Full-text search with Pagefind

Running `pagefind --site <build>/html` after `rheo compile` makes the modal
and the bar search the full text of every note, with no configuration. The
browser loads Pagefind's own `pagefind/pagefind.js` from the site root and
merges its hits in after the name and term results. Core marks each minted
note page with `data-pagefind-body`, which is what lets Pagefind index it and
report the note's id.
The provider relies on the `data-pagefind-body` and `data-pagefind-meta`
attributes that `@rookery/core` 0.2.2 adds to minted pages, so an older core
yields no full-text hits.

- Without an index, search falls back to the built-in 48-term index.
- Only plain word queries use Pagefind; queries with `|`, `-`, OR or NOT use
  the built-in index. Tag clauses still apply.
- Pagefind needs `http(s)://`, so it does not work from `file://`.
- A development loop can skip the Pagefind step; search then uses the
  built-in index, or the last Pagefind run's files if they are still in the
  build directory.
- Install Pagefind through Nix (`nixpkgs#pagefind`) and add it to a devShell
  or CI image.

## The search bar

`#search-bar()` is the whole UI: the island, an input, and a results list the
package's JavaScript wires together.

```typst
#import "@rookery/search:0.2.3": search-bar
#search-bar()
#search-bar(placeholder: "Find a note", limit: 12, class: "topbar-search")
#search-bar(index: false)   // a second bar, sharing the first one's island
```

- `placeholder` — the input's placeholder, and its `aria-label`.
- `limit` — how many results to show. A positive integer; 8 by default.
- `class` — appended to the wrapper's own `rookery-search` class, so a project
  can target one bar without touching the rest.
- `index` — emit the JSON island alongside the bar. `true` by default; pass
  `false` on every bar after the first on a page, so one island serves them all.
- `body-terms` — forwarded to `#search-index`: how many of a note's most distinctive
  terms its row keeps as `body`. 48 by default; a positive integer.
- `df-ceiling` — forwarded to `#search-index`: terms shared by more than this
  percentage of the indexed notes are dropped first. 40 by default; an integer from 1
  to 100.
- `body-search` — forwarded to `#search-index`. `false` leaves body text out of
  the island entirely, so the bar searches ids and titles only. See "Ids and
  titles only" above.
- `tags` / `match` — forwarded to `#search-index`, which forwards them to
  rookery's `#ideas()`. They scope which notes are in this bar's island at all;
  they do not make the query match tags. `tags: none` (the default) indexes the
  whole rookery. See "Scoping the corpus by tag" above.

**It is rheo only, and it emits nothing at all without it.** Twice over: the
script comes from this package's `js_scripts` manifest key, which only rheo
reads, and the results link to minted note pages, which only rheo produces. A
bar without both could only ever be a dead input, so rather than render one it
renders nothing — the same way the index does. Without rheo, use
`#search-ideas` and render a static list; that path is not a consolation prize,
it is the supported one.

### Put it anywhere, more than once

The bar emits **phrasing content only** — a `<span>` wrapper around an `<input>`
and a `<span role="listbox">`, never a `<div>` or a `<ul>`. That is deliberate:
a `<div>` inside a paragraph is invalid HTML, and it would rule out exactly the
placements this is for. Put a bar mid-sentence, in a heading, in a table cell,
in your site's topbar.

Nor does the emitted markup carry any `id`, apart from the island's. Markup with
a hardcoded id cannot appear twice on a page; the listbox ids are assigned at
runtime instead, and `aria-controls` is wired to them there. So a second bar
costs you `index: false` and nothing else.

### The classes it emits

Style them from your own stylesheet; they are the contract.

| | |
| --- | --- |
| `.rookery-search` | the wrapper span (plus your `class:`) |
| `.rookery-search-input` | the `<input type="search">` |
| `.rookery-search-results` | the listbox span |
| `.rookery-search-row` | one result, an `<a>` |
| `.rookery-search-title` | the note's title, or its name when untitled |
| `.rookery-search-id` | the note's full id, bracketed — `[idea:etal]` |
| `.rookery-search-tags` | a tagged row's second line of pills — `display: none` outside the modal |
| `.rookery-search-tag` | one tag pill, also carrying rookery's own `idea-tag-<tag>` |

The wrapper also carries `data-rookery-search-open="true|false"`, flipped as the
results open and close — that is the hook to show and hide the list, so the CSS
does not have to guess at emptiness.

### Working it from the keyboard

The dropdown is reachable without a pointer, and by the same keys as the modal —
one search, one set of keys:

| key | what it does |
| --- | --- |
| `↓` / `Ctrl+N` | move down the results |
| `↑` / `Ctrl+P` | move up |
| `↵` | open the highlighted result |
| `esc` | clear the input, close the list, blur |

**Nothing is highlighted until you ask.** The dropdown opens under a field you
are still typing in, so pre-selecting its first row would claim `↵` goes
somewhere before you had looked; the first `↓` lands on the first result. The
modal is the other way round — it opens on a selected row, because its preview
pane needs something to show. A fresh query clears the highlight rather than
keeping the old index.

The selection is **clamped, never wrapped**: arrowing past the last result keeps
the last result. In a list whose length changes on every keystroke, a wrap loses
your place.

`↵` with nothing highlighted is **left alone** — a bar can sit inside a form, and
swallowing a submit you did not ask us to swallow is worse than doing nothing.
The arrow keys are only taken while the list is open; with it shut they are the
text caret's again.

For a screen reader, the input carries `aria-activedescendant` naming the
highlighted row (ids assigned at runtime, as the listbox's is) and each row
carries `aria-selected`, so the current option is announced rather than merely
drawn. The highlight itself is `data-rookery-search-selected="true"` on the row,
styled with `--rookery-search-hover` — the same rule the modal uses, so the two
surfaces cannot drift apart. Hovering does **not** move the keyboard highlight
here, unlike in the modal, where hovering drives the preview pane.

Clicking anywhere outside the bar closes it too, but **leaves what you typed in
the field** — dismissing a dropdown is not the same as abandoning a search. It
stays shut while that query sits there, including if you click back into the
input; typing again is what brings it back, being the one gesture that
unambiguously asks for it.

Result titles are set with `textContent`, never `innerHTML`, so nothing in a
note title can inject markup.

The dropdown is **wider than the input** by default, and deliberately: a row
carries a title and an id on one line, and an input sized for typing into is
too narrow to hold both without the title wrapping against its own id. It sizes
to its widest row, never narrower than the input and never wider than
`--rookery-search-max-width`. It hangs from the input's left edge and grows
rightward; for a bar at the right-hand end of a header, flip it with
`left: auto; right: 0`.

### Styling it: your CSS always wins

The package's default styling is thin — enough that the input and its dropdown
read correctly out of the box, and no fonts, sizes or page colours.

**Every rule it ships lives in a cascade layer called `rookery-search`, and that
is what guarantees you can override it.** rheo links a package's stylesheet
*after* the project's own, so on equal specificity the package would win every
tie and there would be no "later" for you to write your rule in. Layers invert
that: an unlayered rule anywhere in your stylesheet beats a layered one whatever
its specificity or position. So this is all it takes, in your own `style.css`,
even though it is linked first:

```css
.rookery-search-input { border: 2px solid red; }
```

No `!important`, no specificity games, no `:where()`. If you use layers
yourself, note that unlayered still beats layered — keep your overrides
unlayered, or order your layers after `rookery-search`.

For the common cases you do not need a rule at all, only a property:

```css
.rookery-search {
  --rookery-search-hover: rgb(0, 128, 0);
  --rookery-search-width: 24em;
}
```

| property | default |
| --- | --- |
| `--rookery-search-fg` | `inherit` |
| `--rookery-search-bg` | `white` |
| `--rookery-search-border` | `rgba(0, 0, 0, 0.25)` |
| `--rookery-search-radius` | `4px` |
| `--rookery-search-hover` | `--idea-link-color`, else `rgba(128, 0, 255, 0.12)` |
| `--rookery-search-name-color` | `--idea-name-color`, else `gray` |
| `--rookery-search-width` | `16em` |
| `--rookery-search-max-width` | `28em` (a ceiling; the dropdown hugs its longest row below it) |
| `--rookery-search-max-height` | `20em` |
| `--rookery-search-z` | `1000` |

The last two colours fall back to **rookery's own theme properties** before
their literals. So a site that sets `#show: rookery.with(theme: (link-color:
…))` gets a search bar tinted to match its notes without configuring anything
twice — an agreement made in CSS, by name, so the two packages stay uncoupled
in Typst.

## The search modal

`#search-bar` is not deprecated by this — it is the inline, in-page
affordance, and stays exactly what it was. `#search-modal` is the site-wide
one: a trigger button (for a topbar, typically) that opens a full-height
telescope-style overlay with a results list and a preview pane side by side.
One sentence to tell them apart: reach for the bar when the search belongs
INSIDE a page, and for the modal when it should be reachable from EVERY page.
Both share one island and one ranking rule, so a site is free to offer both
without them ever disagreeing about what "best match" means.

```typst
#import "@rookery/search:0.2.3": search-modal
#search-modal()
#search-modal(placeholder: "Search ideas", limit: 30, trigger-label: "Search")
#search-modal(trigger: false)   // markup only; open it from your own button
```

- `placeholder` — the input's placeholder, and its `aria-label`.
- `limit` — how many results to show. A positive integer; 30 by default — a
  modal is a full-height list rather than a dropdown under an input, so it
  does not need the bar's smaller cap.
- `class` — appended to the dialog's own `rookery-search-modal` class.
- `trigger` — emit the trigger button. `true` by default; `false` for markup
  only, when you want to open the dialog from your own button.
- `trigger-label` — the trigger's `aria-label` ("Search" by default).
- `index` / `elem-id` / `body-terms` / `df-ceiling` / `body-search` / `tags` / `match` — the
  same parameters `#search-bar` takes, forwarded to `#search-index` unchanged.
  With `body-search: false` the modal searches ids and titles only, and its pane
  shows "No preview" rather than a keyword row wherever the note's page cannot be
  fetched. With `tags:` set, a site-wide modal in a shared header is scoped to
  that tag's notes on every page it renders on.

There is no knob for the preview pane, because the preview costs the build
nothing to produce: it is the note's own minted page, fetched when a reader
selects the row. See "The preview pane fetches the note's page" below.

**It is rheo only, and it emits nothing at all without it** — the same two
reasons as the bar: the script comes from this package's `js_scripts`, and the
results link to minted note pages.

### What it emits

A trigger button and a `<dialog>`, found and paired by island name — the
trigger's `data-rookery-search-modal` equals the dialog's
`data-rookery-search`, the same attribute `#search-bar` uses to find its own
island. So several triggers can open one modal, and nothing needs a hardcoded
id. **A page should carry at most one modal per island name**; the script
wires the first matching dialog.

| | |
| --- | --- |
| `.rookery-search-trigger` | the trigger `<button>` |
| `.rookery-search-icon` | its magnifier `<svg>` |
| `.rookery-search-key` | its `Ctrl K` hint, `aria-hidden` |
| `.rookery-search-modal` | the `<dialog>` |
| `.rookery-search-modal-inner` | column: input, panes, hint |
| `.rookery-search-panes` | the two-column grid |
| `.rookery-search-list` | the left pane, one `.rookery-search-row` per hit |
| `.rookery-search-preview` | the right pane |
| `.rookery-search-hint` | the `↑↓ navigate · ↵ open · esc close` line |

The JSON island, the trigger and the dialog: that is the whole of it. Nothing
is emitted for the preview pane — see below.

A `<dialog>` and `showModal()`, deliberately, rather than a hand-rolled overlay
`<div>`: focus trapping, page inertness behind it, `::backdrop` dimming and
Escape-to-close all come for free, and it renders in the browser's TOP LAYER,
which escapes every stacking context — including a sticky, z-indexed site
header that would trap a plain absolutely-positioned overlay underneath it.

### Behaviour

**`Ctrl+K` / `Cmd+K` opens the first modal on the page from anywhere** —
ignored while typing in another input, textarea or contenteditable element, so
a reader's literal keystroke still lands where they meant it to. Clicking a
trigger opens its own paired dialog directly.

**An empty query lists the whole corpus**, unlike the bar's dropdown, which
stays shut until you type: a full-height modal is a browsable index as much as
a search box, the way `nvim-telescope`'s own pickers behave with nothing
typed.

Arrow keys (and `Ctrl+N`/`Ctrl+P`) move the selection, clamped at the ends —
no wrapping. Hovering a row selects it too, so pointer and keyboard always
agree on what the preview is showing. Enter opens the selected row; Escape or
a click on the backdrop closes the dialog, leaving the query in place so a
reopen (`Ctrl+K` again, or the trigger) resumes exactly where you left off.

The bar's dropdown takes the **same keys**, off the same implementation — see
"Working it from the keyboard" above for the two places the surfaces differ on
purpose (the modal opens on a selected row and lets hover move it; the dropdown
does neither).

### The preview pane fetches the note's page

**The pane shows the matched note's REAL content** — links, styling, footnotes,
citations, figures, a real syntax-highlighted `<pre><code>` for a note that
quotes any — and it gets it by `fetch`ing that note's own minted page
(`ideas/<slug>.html`, which `@rookery/core` already emits) the first time the
row is selected, then holding it for the rest of the session. Everything
between the fetched page's `<h1 class="idea">` and its `<footer
class="idea-footer">` comes across — the note, its footnotes and its
references, not the heading the result row already shows and not the page's
Context/Backlinks navigation. Relative links and image sources are resolved
against the note's own URL on the way in, so they still point where they did.
Every matched term is wrapped in `<mark>` by walking the fetched content's own
text nodes, never `innerHTML`.

**Why fetch rather than build it in.** An earlier version of this package
emitted a hidden container holding `#idea-body`'s rendering of every note, and
because `#search-modal` lives in a site's header, that ran on every page:
`notes × pages` Typst renders. MEASURED on a 57-note, 69-page site, that cost
14.6s against a 2.65s baseline, and 312 MB of output (301 MB of it base64, Typst's
HTML export inlining every `#image`). The cost was per CALL, not per byte —
rendering the same bodies near-empty at `limit: 1` still cost 10.3s — so no
truncation knob could have fixed it. A page rheo already emits costs the build
nothing, which is why there is no `preview-limit` any more and why figures can
now reach the pane at all.

**The trade: rich previews need http.** `fetch` does not work from `file://`, so
a build opened straight off disk falls back to a **keyword row** built from the
island's own `body` field — that note's most distinctive terms, in the weight
order the index put them in, most distinctive first, each one its own chip. Terms
the query matched are marked with the same `<mark>` a result row uses, and hoisted
to the front so the cap cannot cut the matched one off; the row shows twelve at
most, because the field can run to dozens and a wall of boxes is not a preview.
A short muted line above it says the note's page could not be loaded, so a bag of
words is never left looking like the intended rendering.

That fallback is what the pane shows whenever the request cannot succeed: a
`file://` build, a note whose page 404s, a hit with no minted page at all. A note
with no terms at all shows a muted "No preview" line instead of an empty row.
Nothing breaks in any of these cases; the pane is simply plainer. The row is
`.rookery-search-keywords` with a `.rookery-search-keyword` per chip, both styled
in the package's layer like everything else here.

It is chips rather than a sentence because the field is no longer prose. It used
to be a prefix of the note's body and the pane excerpted it, centred on the
match; since the index began carrying compressed terms there is nothing to
excerpt, and setting those terms as running text reads as debug output that
leaked into the UI. `snippet` — the excerpt window — is gone from
`src/search.js` with it.

**Nothing is shown before the fetch lands.** While a request is in flight the pane
holds a small muted spinner in its corner and no text — the fetched rendering is
the first and only text it shows. The excerpt used to render synchronously first,
which meant every selection visibly reflowed from plain text to the same note as
real content a few milliseconds later: a worse rendering of the thing that was
about to replace it.

A query that matches NOTHING is a different state again, and the pane says so:
a muted "No match found" line, rather than the previous query's preview left
sitting beside an empty result list.

### Styling: the telescope layout, and the same escape hatch

The modal's rules live in the same `@layer search` as the bar's, so the
same unlayered-rule-always-wins escape hatch applies — see "Styling it: your
CSS always wins" above. It reuses the bar's `--rookery-search-fg`/`-bg`/
`-border`/`-radius`/`-hover`/`-id-color` properties, and adds:

**The preview pane's fetched content styles itself, mostly for free.** A note
lifted out of its page arrives wrapped in rookery's own `.idea-window
.idea-window-plain` pair, wearing the theme custom properties the minted page
set on its `<h1>` — so link colours, raw/code styling and footnote layout come
from `@rookery/core`'s stylesheet, in that note's own theme, including a
project's `#show: rookery.with(theme: (...))`. `.idea-window-plain` is
rookery's own modifier for "not a box": it strips the left accent rule and
hover tint core.css draws around an actual `#window`, because a search
preview is the pane's own content, not a window transcluded onto a page, and
should not draw a second box inside the pane's first. Images are held to
`max-width: 100%` — Typst writes literal `width`/`height` attributes, and a
figure at its intrinsic size would overflow the column.

| property | default |
| --- | --- |
| `--rookery-search-modal-width` | `min(56rem, calc(100vw - 2rem))` |
| `--rookery-search-modal-height` | `min(32rem, calc(100vh - 8rem))` |
| `--rookery-search-backdrop` | `rgba(0, 0, 0, 0.5)` |
| `--rookery-search-mark` | `--idea-link-color`, else `rgba(128, 0, 255, 0.25)` |
| `--rookery-search-tag-color` | a tag pill's text: `--idea-tag-color`, else `--rookery-search-name-color`, else `--idea-name-color`, else `gray` |
| `--rookery-search-tag-bg` | that pill's fill: `--idea-tag-bg`, else a 14% `currentColor` tint (`rgba(128, 128, 128, 0.18)` without `color-mix`) |
| `--rookery-search-tag-size` | that pill's text size, a factor of the row's own — `0.85em`, a chosen default and not a measurement |
| `--rookery-search-tag-radius` | that pill's corners — `999px` is a pill, `0` is a rectangle |
| `--rookery-search-tag-gap` | the space between two pills on a row — `0.3em` |

Below a 40em (≈640px) viewport width the preview pane and the `Ctrl K` hint
both disappear and the list takes the full width — a preview column that
narrow shows about four words and is worse than none. That breakpoint is a
literal in the package's CSS, not a custom property (a `@media` condition
cannot read one); a site wanting a different breakpoint overrides the whole
`@media` block, unlayered, like any other rule here.

### Tag pills on a result row

A note that has tags gets a **second line** on its result row, beneath the title
and the bracketed id: one filled, fully rounded pill per tag, in the author's own
tag order. In the **modal's list only**, and only for a note that has tags — an
untagged row stays one line tall, so the modal's fixed-height list keeps its
result count.

The dropdown's DOM carries the same pills and hides the container, because the
row builder is shared between the two surfaces on purpose: building rows two ways
is exactly what that sharing prevents, and visibility is something CSS can
express without breaking it. One rule turns them on in the bar:

```css
.rookery-search-results .rookery-search-tags { display: flex }
```

That is not the default because a dropdown is a few titles hanging under an
input, and doubling every row's height there is a cost the modal's fixed-height
two-pane list does not pay.

**One shape at one size, colour the only difference between tags.** A pill reads
as a discrete thing in a list where every other line is prose. It is
deliberately not the shape of `.rookery-search-keyword` in the preview pane —
that is an unfilled `--rookery-search-radius` rectangle with a border — because
the two are different KINDS of thing (a keyword is a term lifted out of the
note's compressed body, a tag is something the author wrote) and they never
appear in the same pane.

Every pill also carries rookery's own `idea-tag-<tag>` class alongside
`.rookery-search-tag`, the same class rookery puts on a note's heading and box.
So per-tag styling written for a note's own page applies in the modal with no new
selectors — and that, rather than a custom property per tag, is the intended way
to colour tags by kind. Pill text is set with `textContent`, never `innerHTML`,
like every other string this package renders.

**A tag themed in rookery colours its chip here too.** `theme: (tags-color:
(draft: rgb("#3366ff")))` in `#show: rookery.with(..)` is delivered as a
generated `.idea-tag-draft` rule setting `--idea-tag-bg` and `--idea-tag-color`,
and this package's chip reads both — so a chip picks the colour up even though
JavaScript inserts it long after Typst has run, because the rule matches the
class the chip already wears. Precedence, in order: `--rookery-search-tag-bg` /
`--rookery-search-tag-color`, which a project sets for EVERY chip in the modal,
still win; a rookery-themed tag comes next; this package's own defaults last. A
project that wants uniform chips keeps setting the `--rookery-search-tag-*`
properties and sees no change.

The shape is not this package's invention.
[hacker-archives](https://ficarelli.github.io/hacker-archives/) shipped these
chips in its own stylesheet before the package had any, and its `.listing-tag`
is where the defaults above were taken from (its two pinks stayed its own).

## `#panel` — a faceted filter over a projection

The bar and the modal rank the whole corpus against a query and pop a dropdown.
A panel does something else: it filters a list that is **already on the page**, by
facets you DECLARE as a `tag-index` projection, and it reorders that list as you
type.

```typst
#import "@rookery/core:0.2.2": ideas, tag-index
#import "@rookery/search:0.2.3": panel

#let INDEX = tag-index((
  sort:  (family: "sort-"),
  state: (from: state-of),
))

#context panel(
  rows: ideas(tagged: "submission", index: INDEX),
  facets: ("sort", "state"),
  sort: "deadline",
  visible: 5,
  noun: "submissions",
  render: r => [#r.label],
)
```

**PANELS TAKE AN INDEX, THEY NEVER BUILD ONE.** Build one projection per page and
pass the projected rows to everything on it. A self-building panel would put back
the very cost `tag-index` exists to remove — a project with four widgets on one
page was opening each with its own `#tag-data()` walk to read a handful of fields.

**NO JSON ISLAND.** Every faceted field rides as a `data-<field>` attribute on the
row carrying it, so the payload and the markup cannot disagree — and with no
JavaScript the rendering is a complete readable list rather than an empty container
waiting to be filled. The projection's scalar guarantee is exactly what makes that
generic instead of hand-written per widget.

One more attribute rides on every row, and it is not a facet: **`data-panel-all-tags`**
holds every tag the row's note carries, space-padded, so the input can take a `tags:`
expression. It is deliberately *not* the pills — `tag-filter:` and `pills: auto` between
them leave most of a note's tags unpressable, and a query must still be able to name
them. `#panel` fills it from its `tags:` adapter (rookery's `tags-dict` keys, else the
flat `tags` array; pass your own for a projection that kept neither), and it is emitted
unconditionally, empty string included — a row missing it and a row with no tags must be
indistinguishable to the script.

That guarantee is enforced HERE, at the attribute boundary, and the message names
the field:

```
panel field `stage` holds content, which cannot become an HTML attribute. A
faceted or sorted field must be a scalar — project it through `tag-index(..)`
first, and note that `ideas(values: true)`'s `tags-dict` is for Typst-side
rendering only.
```

That is the division: `ideas(values: true)` may carry arbitrary values for
Typst-side rendering, and this is where such a value would otherwise be
stringified into an attribute and read back as nonsense.

### `multi:` — one facet holding a SET

A scalar facet can only ask *which one is it* — one sort, one state, one epic. A
note's **tags** are not that shape, and the pill row that is (`#filter-panel`
below) has no groups at all. `multi:` is the third case: name a facet there and its
projected value is an ARRAY of scalars.

```typst
#context panel(
  rows: rows,                         // each row: (.., tag: ("frontend", "phd"))
  facets: ("state", "tag"),
  multi: ("tag",),
)
```

- **One pill per distinct value ANY listed row carries** — the union, deduped and
  sorted. So the group needs no vocabulary declared anywhere: a value one new row
  introduces has a pill on the next build, and one nothing carries has none.
- **A row survives the group if it carries ANY pressed value**, which is the same
  within-group OR stated over a set instead of a scalar. Such a group still ANDs
  with every other, so a tag and a state narrow together.
- **The values ride as one space-padded attribute** (`data-tag=" frontend phd "`),
  the shape `#filter-panel`'s `data-panel-tags` already had, and the panel emits
  `data-panel-multi` so the script knows which attributes to tokenize — a padded
  `" a b "` and a scalar are the same string once written.
- **A value may not contain whitespace**, asserted rather than escaped: a space
  splits one value into two tokens no pill can match. Project a slug.
- **`sort:` may not name a multi-valued field.** A set has no single value to order
  rows by.

`@rookery/todos`' `#filter-panel` is the case this was written for — its `tag` group
is every plain tag the listed todos carry, and nothing declares the list.

### `union:` — groups that answer one question

Groups AND across by default, which is right when each asks a different question: a
state and a priority narrow together, and a reader pressing `ready` and `p9` means
both. It is wrong when ONE question arrives as two projections.

```typst
#context panel(
  rows: rows,
  facets: ("epic", "tag", "state", "priority"),
  multi: ("tag",),
  union: ("epic", "tag"),             // one question: what is this about
)
```

`@rookery/todos` is the case, and the bug is worth stating because it was invisible.
Its panel splits what a todo is *about* across `epic` and `tag`, and a todo carrying
`epic-rheo` is given no `rheo` pill in the tag group — the epic group already says
it. So pressing `rheo` and `birds`, two subjects side by side on one line, asked for
a todo whose epic is `rheo` AND whose tags include `birds`: nothing, on every corpus
there is, from two pills that each worked alone.

- **A row must satisfy every pressed ordinary group, and at least ONE union group**
  — when any union group has a pill pressed at all. Nothing pressed there
  constrains nothing.
- **One pressed union group is exactly what it was.** This only ever changes the
  case where two of them are pressed.
- **It is not `multi:`.** That is one group holding a set per row; this is how a
  group composes with the groups beside it. A group is freely both.
- **It does not merge the groups.** They stay separately derived, separately
  chipped, and separately laid out — the grouping was never what was wrong.

### The rules it follows

- **Pills are one per value a listed row actually has**, never one per value the
  vocabulary permits. A pill for a value nothing carries is a filter that could
  only ever return nothing.
- **Within a facet the values OR; across facets they AND** — bar the groups
  `union:` names, which OR with each other too. An empty set is unconstrained,
  which is what makes "no pills pressed" show everything rather than nothing.
- **`visible:` is a SCROLL CAP, not a data cap.** Every row stays in the markup and
  the count rides as a CSS custom property. A consuming site had capped its list
  and hidden the rest; its own comment records why that was abandoned — it "made
  the box a preview of the corpus rather than the corpus", and you could not reach
  the thirty-third row without narrowing the query enough to lift it into the top
  five, which you could not do if you did not know its name.
- **A hidden row uses the `hidden` ATTRIBUTE, not a class**, which is what tells
  assistive technology the row is gone rather than merely invisible.
- **`sort:` orders by a projected field, unset LAST.** A missing date is not an
  early one, and an undated row floating to the top of a list sorted by deadline
  reads as urgent when it is merely unset. A date projected with `stamp: true` is a
  zero-padded `[year][month][day]` string, so this is a plain string sort in date
  order.
- **Ids are generated at runtime**, so two panels on one page both work. Markup
  carrying a hardcoded id cannot be placed twice.

### The input takes the same clause-tree language

The same query language the search bar takes — see [Filtering by
tag](#filtering-by-tag) — works in a panel's filter box, `tags:` and a bare
word ANDed by an implicit space exactly as they compose there:

```
tags:todo&!tags:todo-closed       the open todos
tags:(a|b)&c                      `&` binds tighter than `|`; `()` groups
tags:draft window                 tagged draft AND matching "window"
```

- **`tags:` is a field name, not a prefix that must open the string.** It is
  recognised anywhere a `field:value` atom can start, so `window tags:draft`
  and `tags:draft window` are the same tree read the other way round.
- **Evaluated against `data-panel-all-tags`** — every tag the row's note carries —
  **not against the pills.** Under `tag-filter:` or `pills: auto` most of a note's tags
  have no pill, and on a `@rookery/todos` panel the whole `todo-*` namespace has none;
  the query can still name all of them.
- **The panel FILTERS on the tree, it does not RANK by it.** A row that
  matches keeps the build-time order the Typst side sorted it into; a bare
  word still has to match — `score(row.text, ..)` returning `null` hides the
  row exactly as a `tags:` clause failing to gate does — but a matching row's
  score is discarded rather than used to reorder the list. No third tier, no
  bonus for a tag hit. `#panel`'s own comment in `src/panel.js` states this
  for the code; the search bar's `search()` still ranks, which is the one
  place the two surfaces differ.
- **It ANDs with the pills.** A pressed pill is a visible commitment and so is a typed
  query, so a row must satisfy both. A query that silently released the pills would
  leave buttons reading as pressed while no longer filtering.
- **Every prefix of a valid query works**, because a live input types them all on the
  way to one: `tags:todo&` behaves as `tags:todo`, and `tags:(tags:todo` as
  `tags:todo`. The parser repairs and never throws.
- **Matching folds case and hyphens** and is by prefix, so `tags:todo` also matches
  `todo-closed` — which is why the negation in the first example above needs its own
  `tags:` (`!tags:todo-closed`, not `!todo-closed`) — a bare word under a negation is
  a negated TEXT clause, not a negated tag.

### `sync:` — keeping the box and the pills in the URL

`sync: "keyname"` (`none` by default) mirrors the filter box and the pressed pills
into the URL's query string, and rehydrates both from there before the first
paint. It reserves the facet names `q` and `t` for its own use — see "Keeping
filter state in the URL" below for the parameter shape and the rest of what a
synced page has to know.

### Without JavaScript

The container is emitted with `data-panel-ready="false"` and the stylesheet hides
the input, the pills and the scroll cap while it says so. What is left is an
ordinary complete list of every row — the chrome that would do nothing never
appears. On a paged or EPUB target the same rows render as a Typst list.

### What it replaced

One fuzzy subsequence scorer was being written three times across two packages and
a consuming site: `src/score.js` here, `todo-search.js` in `@rookery/todos`,
and a site's own copy whose comment said outright that it was "Ported from
`todo-search.js`". Above them sat three near-identical Typst halves, each existing
because `#todos-search` renders its pill row internally with no hook to add a facet
to it.

`#panel` closes both gaps: facets are declared rather than baked in, and a DERIVED
value reaches a facet through a projection. `panel.js` imports `score` rather than
porting it a fourth time.

## `#filter-panel` — the same chrome, over tags

`#panel` above facets on PROJECTED FIELDS, and two values of one facet mean *either*.
`#filter-panel` is the other shape, and both halves differ:

- its rows are **the ideas carrying one tag**, read here rather than passed in;
- its pills are **tag names you write down**, not values derived from a projection;
- pressing two pills keeps a row carrying **either** — so a second pill widens.
  `pill-match: "all"` intersects instead, keeping only a row that carries both.

```typst
#import "@rookery/search:0.2.3": filter-panel

#filter-panel(tag: "todo", pills: ("ready", "blocked", "epic-jobs"))
```

That is the whole call. There is no index to build and no wrapper to write, which is
the point of the export: the widget a site kept re-implementing was this one.

### `pills: auto` — derived instead of authored

An authored list is right where the pills are a **vocabulary**: the kinds a note can be,
in an order a reader expects, named before the first note of each exists. It is wrong
where they are an **inventory** — the things the corpus is actually about — because that
list is only ever as current as the last person to edit it.

`pills: auto` derives them: every **flat** tag any listed row carries, sorted (so the
order is stable across builds — `ideas()` is ordered by id, the set of tags it turns up
is not).

```typst
#filter-panel(
  tag: none,                                   // every idea
  pills: auto,
  tag-filter: t => not t.starts-with("venue-"),
  chips: ("todo", "meeting", "cfp"),
)
```

- **Flat tags only.** A valued tag renders no pill, which is rookery's own convention
  rather than a rule invented here: a flat key IS the fact, while a valued one holds a
  date, a URL, an id or a bag of metadata — something to filter *by key*, not a name a
  pill can wear. So `timeline-log`, `cfp-venue` and `submission-work` stay out by
  construction. An **authored** list may still name a valued key; only the derivation
  cares. And a tag with no pill is still reachable from the input — see below.
- **The input takes a `tags:` expression**, exactly as `#panel`'s does (that section has
  the rules). It reads every tag the row's note carries rather than the pill list, which
  is what keeps the tags this panel deliberately leaves unpressable still *nameable*:
  `tags:venue-postdoc` works on a panel whose `tag-filter:` dropped that whole family.
- **`tag-filter:`** is a predicate over the tag name, `t => bool`. It narrows and cannot
  widen, and it applies to an authored list too, so a blacklist beats a pill written by
  hand. A predicate rather than a list of exclusions, because the whole value of `auto`
  is that nothing declares the list — and what a caller wants to drop is a *family*,
  whose naming scheme is its own business. `@rookery/todos`' `#filter-panel` takes the
  same argument name for its own derived `tag` group, so a site can hold one predicate
  in one `let` and hand it to both panels.
- **A pill every row carries** is not dropped automatically, though it can never narrow
  anything — the scoping `tag:` is the common case. Use `tag-filter:` for it.
- **`chips:`** names the tags that become chips on the rows. It defaults to the authored
  pill list, and to **nothing** when the pills are derived: `#idea-row` is
  `<gutter> 1fr auto auto` and the chip strip is that last `auto`, so a chip per derived
  tag makes the strip as wide as the widest row's whole tag list and squeezes every title
  on the page. Naming it separately is what lets one panel have both — pills as the
  inventory, chips as the vocabulary. Every row still wears every tag it has as an
  `idea-tag-<tag>` class, so theming is untouched either way.

### `chip-pills:` — a chip a reader can press

`chip-pills: true` draws every chip on a row as a **pill** — `tag-pill`, the same button
the block above the list draws — instead of as `@rookery/core`'s chip. Pressing one
filters exactly as pressing its twin above does, and both copies show the same
`aria-pressed`; no script of this package's own is involved.

```typst
#filter-panel(
  tag: "todo",
  pills: auto,
  chips: ("meeting", "cfp", "venue"),
  chip-pills: true,
)
```

It is the twin of `@rookery/todos`' `badge-pills:` on `#todo-table` and rests on the
same observation: a tag a reader can *see* on a row is a tag they want to press, so a
chipped tag that filters nothing is a tease, and a strip mixing chip-shaped tags with
pill-shaped ones says two things in two conventions on one line.

**Off by default**, because a pill is no narrower than a chip and the strip's width
comes out of every title on the page — the cost `chips:` above is already rationed
against. This knob does not change how many chips there are, only what they are, so a
panel whose chip list is already short pays nothing to turn it on.

**Every chip must also be a pill**, asserted at build time: a pill for a tag outside the
pill set matches no row and empties the list the moment it is pressed. The commonest
cause is a *valued* tag — `pills: auto` derives from the flat tags only, so a chip
naming `submission-of` or `cfp-id` is a legal chip that can never be a pill.

**Colour survives the change.** A pill wears `idea-tag-<tag>` beside `panel-pill`, and
this package's stylesheet chains `--idea-tag-line` / `--idea-tag-color` ahead of its own
muted default — so a tag the project themed through `theme: (tags-color: ..)` keeps its
hue as a pill, pressed or not. `#panel`'s `facet-pill` does the same for a facet value,
which is what colours a `ready` state pill on `#todo-table`'s badge strip.

### How a tag reads: `tag-display:`

Pills and chips show the tag name with its hyphens turned into spaces. A project whose
tags share a namespacing prefix strips it here:

```typst
#filter-panel(
  tag: "todo",
  pills: ("epic-jobs", "epic-writing"),
  tag-display: t => if t.starts-with("epic-") { t.slice(5) } else { t },
)
```

```
(jobs)(writing)          <- pills
 —   Apply to Cornell Society for the Humanities   JOBS
```

**Display only.** The row's `idea-tag-<tag>` classes, the chip's own class and the
pill's `data-panel-tag` all keep the real tag, so theme rules and the script are
untouched by anything written here. Two tags that display alike make two pills that
read alike, which the panel cannot detect — that one is yours to avoid.

### `visible:` is a height, and `none` removes it

`visible: 8` shows eight rows and scrolls the rest; `visible: none` lets the list flow
down the page for as long as there are matching rows. Neither is a data cap — every row
is in the markup either way.

A scroll box earns its place in a widget opened to find one thing. It does not earn it
in a page's main list, where the row at the cap is cut in half and the rest sits behind
a gesture nothing on the page advertises.

**IT READS `ideas()` ITSELF**, which is a deliberate departure from `#panel`'s "panels
take an index, they never build one". That rule exists to stop a per-view walk of the
value store; keeping it here would have cost every consuming site a wrapper. One walk
per panel, and a caller that already has rows passes them instead (below).

**A PILL NO ROW CARRIES IS DROPPED.** `pills` is authored rather than derived, so a
typo or a tag nothing has yet would otherwise ship as a button that can only ever
return nothing.

### `pill-match:` — how two pressed pills compose

`"any"` (the default) keeps a row carrying EITHER pressed tag, so a second pill widens
the result. `"all"` keeps only a row carrying every pressed tag, so a second pill
narrows it.

```typst
#filter-panel(tag: "todo", pills: ("epic-jobs", "epic-code"))                    // either
#filter-panel(tag: "todo", pills: ("urgent", "epic-jobs"), pill-match: "all")     // both
```

**"any" is the default because of what a pill row usually holds.** The tags worth
making pills of tend to be mutually exclusive in practice — one epic per todo, one sort
per submission — so intersecting two of them returns nothing at all. A filter whose
commonest two-press outcome is an empty list teaches a reader not to press twice.
`"all"` is right where tags genuinely stack: `urgent` and `epic-jobs` are both true of
one todo.

Not to be confused with `match:` above, which scopes WHICH NOTES ARE ROWS before any
pill is pressed. Two questions, two arguments.

### The date column, and rows from elsewhere

The left column is an ADAPTER, not a field name. Its default is rookery's own
`created`, which is what an index of open work wants; a caller ordering by something
derived hands in both the rows and the reader:

```typst
#import "@rookery/timeline:0.2.2": upcoming-rows
#import "@rookery/search:0.2.3": filter-panel

#filter-panel(
  rows: timeline-upcoming-rows(tags: "submission", within: 90),
  when: r => r.when,
  pills: ("sort-job", "sort-conference", "sort-journal"),
)
```

**A project doing this must import `@rookery/search` in its OWN files** — see
"Import both packages, in your own files" above. rheo scans only a project's imports,
never a package's, so if `@rookery/timeline` wrapped this widget for you, the
pills would render and silently do nothing: no script, no stylesheet, no warning. That
is why the composition is shaped this way round — rows there, rendering here, and no
edge between the two packages.

### `order:` — which end of the date column leads

`"newest"` (the default) puts the most recent date first, which is what a `created`
column wants. `"soonest"` puts the earliest first, which is what a **deadline** column
wants: a date already behind you belongs at the top, because an overdue row is the most
urgent thing on the page and next week's should not sit below next year's.

```typst
#filter-panel(
  rows: todos(),
  when: r => deadline-of(r.tags-dict),
  order: "soonest",
)
```

**Undated rows are last in both orders.** An undated row is not a recent one, and
floating it to the top of a list sorted by date would read as urgent when it is merely
unset.

### `sync:` — keeping the box and the pressed tags in the URL

`sync: "keyname"` (`none` by default) mirrors the filter box and the pressed tags
into the URL's query string — one repeated `<key>.t` parameter per tag, rather
than one value joined by commas, because a tag name carries no rule against
having one itself — and rehydrates both before the first paint. Unlike `#panel`,
there is no reserved-name check here: this widget's pills are bare tag names in
one undifferentiated row, not facets a caller named, so the collision that check
guards against cannot arise. See "Keeping filter state in the URL" below for the
rest.

### `body-index:` — matching the body against the search index, not a copy in the row

By default a row's text filter matches label, name and the note's **full body**,
rendered lowercased into `data-panel-text` on every `<li>` — which is how a reader
finds a note by a phrase inside it rather than by its title, but also means the
panel binds `idea-body:<id>` per row, so editing any listed note's prose
recompiles the whole panel under rheo's narrowed watch, and the full body of
every row ships in the page's HTML.

`body-index: "rookery-search-index"` (`none` by default) trades that for the
same compressed top terms the site search box already body-matches against,
read from the page's own `#search-index` pointer at runtime instead:

```typst
#search-index()
#filter-panel(tag: "todo", pills: auto, body-index: "rookery-search-index")
```

- The default haystack drops to label + name, and no row binds its body —
  so a note's prose changing no longer recompiles this panel at all.
- The body tier of the text filter now matches a row's entry in `index.json`
  (fetched once by `panel.js`, the same file the search bar loads) rather than
  scoring the row's own markup.
- **The recall changes.** A query that matched any word anywhere in a note's
  full body now matches only its compressed top terms — the same recall the
  site search box already has. A note with no minted page of its own (absent
  from `index.json`) matches by name only.
- Needs a `#search-index()` pointer on the same page — rookery's own chrome
  already emits one, normally under the id `"rookery-search-index"`.
- An explicit `haystack:` still wins over either default.

### The row is not this package's

Each row is `#idea-row` from [`@rookery/core`](../../core/0.2.2) — the same row
`#timeline-upcoming` draws — so its markup, its date column and its chips are documented there,
and a project that has themed `.idea-tag-<tag>` for a note's hat has already themed
the chips here. What this package styles is the panel's own chrome around them: the
input, the pills, the count and the scroll box.

## Filtering a `#window`

`@rookery/core`'s `#window` takes `display-filter: true` and `display-filter-tags:
(..)` and draws a text box and a pill per tag — but core ships no JavaScript, so
without this package the controls sit on the page inert. Importing
`@rookery/search` is what wires them:

```typst
#import "@rookery/core:0.2.2": window
#window(tagged: ("todo", "meeting"), unfurl: 0, display-filter: true, display-filter-tags: ("todo", "meeting"))
```

- Typing narrows to windows whose title contains the text (case-insensitive).
- Pressing a pill narrows to windows carrying it; pressing a second **widens** —
  the same "any" rule `#filter-panel`'s pills use, not an intersection.
- Text and pills compose with AND.
- There is no `pill-match: "all"` and no `sync:` — this widget is `#window`'s
  own chrome, not `#filter-panel`'s, and stays exactly as small as core's markup.
- The input and pills wear `#filter-panel`'s exact look and follow the same
  `--rookery-search-*` theming as its bar.
- Clicking a tag chip in an entry's hat toggles the same filter as its pill —
  pressing it again releases it, exactly like the pill. Only a chip whose tag
  has a pill in this container reacts; any other chip stays inert.

## Keeping filter state in the URL: `sync:`

A page reload starts every panel from a clean slate — an empty box, no pill
pressed — whichever kind of reload it is: a reader hitting refresh, a link
someone else sent them, or `rheo watch` tearing the page down and rebuilding it
whole. `sync:` puts a panel's state into the query string instead of only in a
closure, so a reload restores it and a filtered view becomes something you can
copy out of the address bar and hand to someone else.

Rehydration happens before the panel's own `data-panel-ready` flips to `"true"`,
so a restored filter shows on the first paint instead of flashing the whole list
and narrowing it a moment later.

It is opt-in, and changes nothing for a call that does not ask for it. `sync:
none` is the default on both `#panel` and `#filter-panel`; at that default the
widget emits no `data-panel-sync` attribute, and `panel.js` reads no parameter
for it — a project on this package before `sync:` existed keeps behaving
exactly as it did.

```typst
#panel(
  rows: rows,
  facets: ("state", "priority"),
  sync: "todos",
)
```

`sync:` takes a short string, unique on the page, and that string becomes the
widget's own namespace inside the query string.

### The parameter shape

A `#panel` keyed `"todos"` and a `#filter-panel` keyed `"ideas"` on the same
page can leave the address bar reading:

```
?todos.q=rheo&todos.state=ready&todos.state=blocked&ideas.t=cfp
```

`<key>.q` is the filter box, a scalar. `<key>.<field>` is one of `#panel`'s
facet groups, repeated once per pressed value rather than written once —
`todos.state` appears twice above because both `ready` and `blocked` are
pressed, and that is as true of an ordinary scalar facet as of a `multi:` one,
since a group ORs its own pressed pills either way. `<key>.t` is
`#filter-panel`'s tag-pill set: it has no facet of its own to key off, because
that widget has no facets at all.

### Why repeated parameters, and not one value joined by commas

`_attr` lets a facet value be any scalar, and only `_multi-attr` — the join
behind a `multi:` field's own attribute — forbids whitespace in one. A comma
is legal in a facet value or a tag name, so a query string that joined two
pressed values with `,` would corrupt the one that already had a comma in it,
with no escaping rule anywhere to fall back on. Repeating the parameter
instead means a value never has to be told apart from whatever joined it to
its neighbours, because nothing does.

### `q` and `t` are reserved

A synced `#panel` cannot declare a facet named `q` or `t` — those are already
the text box and, on a synced `#filter-panel`, the tag-pill set. `#panel`
checks it at build time and names the field:

```
a synced panel reserves `t` — `<key>.q` is the filter box and `<key>.t`
is the tag-pill set. Rename the projected field, or drop `sync:`.
```

`#filter-panel` carries no equivalent assert, and that is not an oversight:
its pills are bare tag names in one undifferentiated row, not facets a caller
named, so there is no field of its own that could collide with `q` or `t` in
the first place.

### The key's charset

A `sync:` key must match `^[a-z0-9-]+$` — lowercase letters, digits and
hyphens, nothing else. The key becomes a literal prefix inside the query
string, and a key carrying `.`, `&` or `=` would break out of its own
namespace: `sync: "a.b"` would leave `<key>.q` indistinguishable from a facet
actually named `b`, on top of whatever else `.`, `&` or `=` already mean in a
query string.

### One key per page

Typst cannot see across two separate calls to `#panel` or `#filter-panel` to
assert that neither was handed the same `sync:` key, so the check runs in the
browser instead. The first widget to ask for a key gets it; every later one
asking for the same key is refused, with a console warning —

```
"todos" is already synced to the URL by another widget — this one will
not sync.
```

— and otherwise keeps working exactly as it would with no `sync:` at all. It
just never reads or writes the URL.

### `history.replaceState`, not `pushState`

A filter change is not a navigation, so committing state to the URL uses
`history.replaceState`. Back leaves the page exactly as it always did; it
does not step back through every keystroke first. Typing into the filter box
is debounced before it writes, so a fast typist does not call `replaceState`
once per character; pressing a pill, or Escape, writes at once, because both
are one deliberate act rather than a stream of them.

### Parameters merge

Committing a widget's state rewrites only that widget's own `<key>.*`
parameters. Whatever else is in the query string — a second panel's own key, a
`data-rookery-url-radio` tab, anything the site itself put there — survives
untouched.

### A stale value is ignored

A parameter naming a pill the markup no longer offers — a value dropped from
the corpus since the link was made, say — presses nothing, rather than
filtering the list down to nothing. A reader who followed a link like that
gets the full, unfiltered panel: not an empty one with no pill on screen to
explain it or to press to undo it.

### Without JavaScript

A synced panel's only extra markup is the `data-panel-sync` attribute itself.
With no script to read or write it, that attribute is inert, and the panel is
exactly the readable list it always was — see "Without JavaScript" above.

### `data-rookery-url-radio`: a radio group with no script of its own

Put `data-rookery-url-radio="<key>"` on any element containing a radio group
and give each radio a `value`, and that group's selection lives in the bare
`?<key>=` parameter — not `<key>.q` or a dotted namespace, because this is one
value rather than a whole panel.

```html
<div data-rookery-url-radio="tab">
  <label><input type="radio" name="tab" value="overview" checked> Overview</label>
  <label><input type="radio" name="tab" value="details"> Details</label>
</div>
```

This exists for a CSS-only tab strip: a site can keep its active pane across a
reload — `rheo watch` included — with `:checked` selectors and no script of
its own, just this one attribute.

The trap it is built to avoid: a radio with no `value` attribute reports
`.value === "on"` in the DOM, which would sync a whole group to the literal
string `"on"`. `wireRadioGroup` reads the `value` *attribute*, never the
property, and skips a radio that does not carry one — so a group whose radios
carry no `value` at all syncs nothing, rather than writing `?tab=on` three
times over as each one fires.

### The public JS surface

`readSync`, `writeSync`, `readParam`, `writeParam`, `commit`, `claimKey` and
`debounce` sit on `globalThis.RookerySearch` — see "Building your own UI on
the same rule" above — for a site wiring a `sync:`-shaped widget of its own
rather than either of these two. `readSync`/`writeSync` read and write a
whole namespace's `{ q, values }`; `readParam`/`writeParam` are the scalar
form `data-rookery-url-radio` is itself built on. `commit` is the one
function that touches the address bar; every other one takes and returns a
plain string, which is what lets the parity suite call them under node with
no `location` or `history` to hand them. `claimKey` and `debounce` are the
two pieces of bookkeeping every widget built this way needs — one key per
page, and a keystroke that does not call `replaceState` once per character.

## Working on it locally

Unlike rookery, this package is **built**. `typst.toml` points at `dist/`, and
`dist/` is produced by vite:

```sh
cd search/0.2.3
just build          # pnpm install && pnpm run build
```

That copies `src/lib.typ` and `src/search.css` into `dist/` unchanged
and bundles `src/search.js` into `dist/lib.js`.

**Editing `src/` does nothing until you rebuild.** This is the one place
rookery's habits mislead: there, `src/` *is* the published package and an edit
is live immediately. Here the loop is edit `src/`, `just build`, then rebuild
the consuming project. `dist/` is a build artifact and is gitignored.

### Keeping the two copies of each ranking rule honest

Each ranking rule exists twice: `fuzzy-score`/`score` for id and title, and
`body-score`/`bodyScore` for the body — a Typst copy for the compile-time
search, a JavaScript copy for the live bar and modal. Two implementations of
one rule drift silently — a static list and a search box would simply start
ranking differently, and nothing would fail.

There is no longer an exception. `snippet`, the excerpt window, was one — no
Typst counterpart and none wanted, a static listing showing titles rather than
excerpts — and it went when the preview's plain-text fallback became a keyword
row, which needs no ranking of its own: the terms arrive already in weight order
from the index.

```sh
just parity
```

feeds each list of cases through both languages and diffs every score, failing
loudly when they disagree. The cases live in `test/parity.typ`, as labelled
metadata arrays; extend them when you extend a rule, and change both copies in
the same commit. It needs no build — the fixture imports `src/` on both sides.

The query parser is the one pair whose output is not a number, and it is
diffed the same way: `<tag-parity>` compares the parsed expression as a
flattened RPN string and one boolean per fixed tag set, and `<clause-parity>`
diffs `eval-clauses`/`evalClauses` directly, an RPN plus a resolve table
against the `(matched, score)` it returns — both, because a parser agreeing
only on the final verdict could still have drifted on precedence. That is why
the parser is shunting-yard and emits a token array; see "Filtering by tag"
above.

To develop against a live rheo project, symlink the package into the Typst
package cache:

```sh
mkdir -p ~/.cache/typst/packages/rookery/search
ln -s "$PWD" ~/.cache/typst/packages/rookery/search/0.2.3
```
