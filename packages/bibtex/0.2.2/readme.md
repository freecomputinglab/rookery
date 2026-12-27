# @rookery/bibtex

A BibTeX reader and a `#citation` note constructor for
[`@rookery/core`](../../core/0.2.2) notes — parse a `.bib` file once, then mint
one note per reference, titled and keyed from the entry itself.

```typst
#import "@rookery/core:0.2.2": idea
#import "@rookery/bibtex:0.2.2": bibtex

#let refs = bibtex(read("refs.bib"))

#(refs.citation)("badiou2002")[
  #(refs.fields)("badiou2002")
]
```

`badiou2002` is the BibTeX key. `citation(..)` mints a note titled
`Badiou, *Ethics* (2002)` — derived from the entry, not typed by hand — tagged
`citation` by default; `fields(..)` renders every field the entry
carries as an HTML definition list, for a body that just wants the record
laid out.

## `bibtex(src, mint:, tag:, keywords:, show-fields:, only:)`

`src` is a `.bib` file's contents, or an array of them — several exports read
as one bibliography, joined with a newline between members so a file ending
mid-token cannot fuse into the next file's first token:

```typst
#let refs = bibtex((read("primary.bib"), read("secondary.bib")))
```

`only:` restricts parsing to a handful of keys — a reference manager export
with thousands of entries costs only what a project actually cites:

```typst
#let refs = bibtex(read("references.bib"), only: ("badiou2002", "smith2020"))
```

`auto` (the default) parses the whole file, exactly as `bibtex` behaved
before this parameter existed. A key `only` names that isn't in `src` is
dropped silently rather than raised as an error here — `entry(key)` (and
`citation`/`fields` through it) is where a missing key becomes an error,
at the point something actually asks for it.

The return value is a dictionary of five functions, all closed over the
parsed bibliography:

| | |
| --- | --- |
| `bib` | the parsed dictionary itself, `key -> (field: value, ..)`, every value a plain string |
| `entry(key)` | that entry, asserting the key exists rather than handing back `none` |
| `fields(key, show-fields: auto)` | that entry's fields, as the `<dl class="citation-fields">` `fields-block` builds; `show-fields` falls back to the factory's own `show-fields:` when omitted |
| `citation(key, title: auto, tags: none, display-tags: true, ..)` | a note titled from the entry (`title:` overrides it) and tagged `tag:` (`"citation"` by default) alongside whatever `tags:` you pass |
| `all()` | mints a note for every entry not already claimed by a hand-written `citation` call |

`citation`'s `key` accepts the form you actually write: `@badiou2002` (a
Typst `ref`, caught by Typst's own reference checking if the key is wrong), a
bare label, or a string computed at build time.

A dictionary field holding a function cannot be called directly under Typst
0.15.1 — `cannot directly call dictionary keys as functions` — so call through
parenthesized field access instead: `#(refs.citation)(..)`, `#(refs.all)()`.

## The `citation` kind and its tags

With the default `tag: "citation"`, every note carries the kind `CITATION-KIND`
(exported; schema in `schema.json`), so it serializes with `kinds` set. A custom
`mint` must forward `kind:` to core's `idea`; a different `tag:` mints no kind.
The entry's facts become string-valued tags, written only when the entry has the
field and the caller's `tags:` lack the key. Values are the raw BibTeX strings.

| Tag | From |
| --- | --- |
| `citation-key` | the key (always) |
| `citation-type` | the entry type, e.g. `article` (always) |
| `citation-author` | `author` |
| `citation-editor` | `editor` |
| `citation-year` | `year` |
| `citation-container` | `journal`, else `booktitle` |
| `citation-publisher` | `publisher` |
| `citation-volume` | `volume` |
| `citation-pages` | `pages` |
| `citation-doi` | `doi` |
| `citation-url` | `url` |

## `all()` — minting the rest of the bibliography

A bibliography is a list of things worth a note. `citation(..)` mints one
where you've written it by hand; `all()` mints the REST — every key `bib`
carries that no `citation` call has claimed, in the bibliography's own
alphabetical key order:

```typst
#let refs = bibtex(read("refs.bib"))

#(refs.citation)(<etal2002>)[The one you want to say something about.]
#(refs.all)()
```

`etal2002` keeps its hand-written body; every other entry mints with an empty
body, titled from the entry the same way `citation` derives its own title.
**Call it once, from one vertebra** — a second call is a compile error
(`all() mints the whole bibliography and must be called once, from one
vertebra`), because it mints the whole bibliography and a second pass would
either double-register every key or silently do nothing, neither of which is
useful. A hand-written `citation` for a key always wins: `all()` never mints
over one, no matter where in the document the two calls sit relative to each
other.

`all()` sweeps the entries the factory knows — which is `bib`, not the whole
`.bib` file, when `only:` narrowed it. This is how `only:` turns a large
library into a small number of notes: sweep a four-key `bib` with `all()`
and four notes mint, not fourteen hundred.

`mint:` defaults to `@rookery/core`'s own `idea`, which is what you want on
plain rookery. **A project on `@rookery/timeline` or `@rookery/todos` should
pass THAT package's own constructor instead** — the version decorated with
its date or todo arguments — because a citation minted through core's
undecorated one would not carry them:

```typst
#import "@rookery/timeline:0.2.2": idea
#let refs = bibtex(read("refs.bib"), mint: idea)
```

`parse-bib`, `bib-chunks`, `parse-entry`, `bib-title`, `cite-key`,
`fields-block` and `keyword-tags` are re-exported from the entrypoint too,
for a consumer that wants the parts directly rather than only through the
factory.

## `keywords:` — a Zotero export's keywords as rookery tags

A Better BibTeX export carries `keywords = {..}` — the Zotero tags on the
record. By default that field renders as an ordinary row in the citation
block and nothing else; `keywords:` also turns it into real rookery tags, so
a citation is reachable through the same tag views as every other note:

```typst
#let refs = bibtex(read("refs.bib"), keywords: "all")
```

Three values, `none` (the default — no consuming project changes behaviour
on upgrade):

| | |
| --- | --- |
| `none` | (default) the `keywords` field is not turned into tags at all |
| `"all"` | every keyword becomes a tag, whether or not the rookery already has it |
| `"existing"` | only a keyword that already matches a tag SOMEWHERE ELSE in the rookery becomes one; the rest are ignored |

A keyword is slugified before it is compared or minted — trimmed, lowercased,
every run of non-alphanumeric characters collapsed to one hyphen, leading and
trailing hyphens stripped — so `Digital Humanities` becomes the tag
`digital-humanities`, and `"existing"` matches against that slug (the tags
already in a rookery are themselves slugs). A keyword that slugifies to the
empty string is dropped. `keywords` may hold several, split on both `,` and
`;` since Better BibTeX emits either depending on export settings.

Keyword tags merge with whatever `tags:` a `citation`/`all()` call already
carries, and with the package's own `tag` (`"citation"` by default) — a
caller's explicit tag always wins on a key collision. The `keywords` row
itself stays in the citation block regardless: it is bibliographic data, and
the tags are an addition to it, not a replacement.

`"existing"` reads the rookery's own tag registry, which is why it can only
run where `#context` is available — `all()` already runs inside one;
`citation` opens one of its own for this mode specifically, rather than for
every mode.

## `show-fields:` — hiding fields from the citation block

`fields-block` (and `fields(..)` through it) renders every field an entry
carries. Some of that is noise on a published page — `urldate` is when the
record was last touched in Zotero, and a `doi` is redundant beside a `url` —
so `show-fields` says which fields to leave out:

```typst
#let refs = bibtex(read("refs.bib"), show-fields: ("urldate": false, "doi": false))
```

or on a single call, without touching the factory default:

```typst
#(refs.fields)("badiou2002", show-fields: ("urldate": false))
```

It's a dictionary mapping a field name to a boolean, and its shape is what
makes it pleasant to write:

| | |
| --- | --- |
| omitted entirely | (default) every field is shown — `show-fields: (:)` and no argument at all behave identically, so upgrading to this doesn't change any existing project |
| a partial dictionary | hides only what it names `false`; a field it doesn't mention is shown — the dictionary is a list of exceptions, not a whitelist, so you name the two fields you don't want rather than the twenty you do |
| `true` | shown, same as absent — worth accepting so a project can flip a field back on and keep the line as a record of the decision, instead of deleting it |

`"entry-type"` is a valid key here too, even though it names no real BibTeX
field — it's the parser's own synthesized key behind the `Type` row, and
`("entry-type": false)` hides that row like any other.

Only the *values* are validated (each must be a boolean); the keys are not
checked against any known field list, because the block deliberately renders
any field a `.bib` carries, including ones this package has never heard of —
so a misspelt key (`"urldata"` for `"urldate"`) is legitimate syntax that
silently hides nothing.

Hiding every field an entry carries makes `fields-block` emit nothing at all —
no label, no empty `<dl>`.

`show-fields:` pairs well with `keywords:` above: tag from `keywords` while
hiding the `keywords` row itself, so the citation block shows the tags rather
than the raw comma-separated field they came from:

```typst
#let refs = bibtex(read("refs.bib"), keywords: "all", show-fields: ("keywords": false))
```

## Rendering the record on every citation page

A project's `idea-page-template` runs on every idea page, not only the
citation notes, and `fields(..)` on a key with no entry fails at `entry(key)`.
So a template that appends the record guards on the note's tag first:

```typst
#let citation-page(id: none, note: (:), doc) = {
  doc
  if id != none and "citation" in note.at("tags", default: ()) {
    (refs.fields)(id.split(":").last())
  }
}

#show: rookery.with(idea-page-template: citation-page)
```

The guard is needed because a plain idea has no bibliography entry to render.
Use the factory's `tag:` in place of `"citation"` if it was set to something
else.

## What the parser does not handle

A hand-rolled scanner over `@type{key, field = {..} | "..." | bare}`, with
nested braces and `{{Protected Words}}` unwrapped to the words themselves —
BibTeX uses an interior brace to protect capitalization from a citation
style, not to say anything about the text. It does not:

- expand `@string` macros;
- resolve `#` string concatenation;
- translate LaTeX escapes (`\&`, `{\'e}`, …) — they come through as literal
  text.

Export from your reference manager with macros expanded and Unicode rather
than LaTeX escapes (Zotero and most others do this by default) and the parser
sees exactly what you'd expect.

## CSL-JSON

`CITATION-KIND` carries `citation-to-csl` (exported) as its `standard`, so
`events(kind: CITATION-KIND, format: "standard")` is a CSL-JSON bibliography.
Keys whose tag is absent are omitted.

| tag | CSL-JSON key |
| --- | --- |
| `citation-key` | `id` |
| the note's title, as plain text | `title` |
| `citation-type` | `type`: article to `article-journal`; book; inproceedings and conference to `paper-conference`; incollection and inbook to `chapter`; phdthesis and mastersthesis to `thesis`; techreport to `report`; online to `webpage`; unpublished to `manuscript`; misc and anything else to `document` |
| `citation-author`, `citation-editor` | `author`, `editor`: arrays of `{family, given}`; names split on ` and `, written `Family, Given` or `Given Family`; a name wrapped in braces is `{literal}` |
| `citation-year` | `issued`: `{"date-parts": [[year]]}` when all digits, else `{"literal": year}` |
| `citation-container` | `container-title` |
| `citation-publisher`, `citation-volume`, `citation-pages` | `publisher`, `volume`, `page` |
| `citation-doi`, `citation-url` | `DOI`, `URL` |

## Requirements

No build step and no JavaScript: `typst.toml`'s `entrypoint` points straight
at `src/`, so an edit takes effect immediately. `citation(..)` calls into
`@rookery/core` 0.2.0 for `idea`; nothing else here imports it.

## Development

```sh
cd bibtex/0.2.2
just test
```

`examples/research` at the repo root is a small rookery whose notes come
straight from a `.bib` file: `all()` sweeps the bibliography into citation
notes, `keywords:` tags them, and hand-written ideas cite them.
