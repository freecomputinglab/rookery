#set document(
  title: "Rookery - @rookery/bibtex",
  date: datetime(year: 2026, month: 8, day: 20),
)

#idea(<rookery-bibtex>, tag: "package", title: [`@rookery/bibtex`])[
  Reads a `.bib` file and mints one idea per reference, keyed and titled from the entry itself, so a work is a note like any other and anything that cites it says so with a backlink.

  Write a citation by hand where you have something to say about the work, and sweep the rest of the bibliography with `all()`.

  ```typ
  #import "@rookery/core:0.2.0": rookery
  #import "@rookery/bibtex:0.2.0": bibtex
  #show: rookery

  /* Typst cannot call a dictionary key directly, so bind the factory's
     functions once rather than writing #(refs.citation)(..) at every call. */
  #let refs = bibtex(read("references.bib"))
  #let citation = refs.citation
  #let citations-as-ideas = refs.all

  /* The BibTeX key names the note, written as a ref, a bare label or a string.
     The title comes off the entry as "Badiou, Ethics (2002)", and the note is
     tagged `citation` alongside whatever tags: you add. */
  #citation(<badiou2002>, tags: "essay")[
    Read against Handelman, since it treats the same refusal of mathematics as
    a question of ethics rather than of method.

    /* The entry's own fields, as a definition list. */
    #refs.fields("badiou2002")
  ]

  /* Every entry no hand-written citation has claimed, in key order. Call this
     once, from one vertebra — a register page the bar never lists, which the
     pages a reader browses transclude by tag. */
  #citations-as-ideas()
  ```

  == Reading a reference manager's export

  Zotero writes rows that belong to the library rather than to the work, and a library holds far more than a project cites.
  Narrow and trim at the factory, once.

  ```typ
  #let refs = bibtex(
    read("references.bib"),
    /* Parse these keys alone, so a fourteen-hundred-entry export costs what
       the project actually cites and mints as many notes. */
    only: ("badiou2002", "handelman2019"),
    /* Turn Zotero's own keywords into rookery tags, then hide the raw row
       they came from. */
    keywords: "all",
    show-fields: ("keywords": false, "urldate": false, "file": false),
  )
  ```

  == Minting the rest

  A bibliography is a list of things worth a note, and most of them you will never write a word about.
  `citation(..)` mints the note you write by hand.
  `all()` mints the rest: every key the factory holds that no `citation` call has claimed, in alphabetical key order, each with an empty body and a title derived the same way `citation` derives its own.

  ```typ
  #let refs = bibtex(read("references.bib"))

  #(refs.citation)(<etal2002>)[The one you want to say something about.]
  #(refs.all)()
  ```

  A hand-written `citation` always wins, wherever the two calls sit in the document, so `etal2002` keeps its body and every other entry mints bare.
  Call `all()` once, from one vertebra.
  It mints the whole bibliography, so a second call would either register every key twice or quietly do nothing, and the package refuses with a compile error rather than choose.

  `all()` sweeps the entries the factory knows, which is the parsed `bib` and not the whole file.
  Narrow with `only:` first and a four-key `bib` mints four notes, not fourteen hundred.

  Notes are minted through `mint:`, which defaults to core's own `idea`.
  A project on `@rookery/timeline` or `@rookery/todos` passes that package's constructor instead, because a citation minted through core's undecorated one would not carry the dates or todo arguments.

  ```typ
  #import "@rookery/timeline:0.2.0": idea
  #let refs = bibtex(read("references.bib"), mint: idea)
  ```

  == Several files, one bibliography

  `src` may be an array of `.bib` sources.
  They are joined with a newline between members, so a file that ends mid-token cannot fuse into the first token of the next.

  ```typ
  #let refs = bibtex((read("primary.bib"), read("secondary.bib")))
  ```

  A key that `only:` names and the source lacks is dropped without a word.
  The error comes later, from `entry(key)`, and so from `citation` and `fields` through it, at the point something asks for the missing entry.

  == Keywords as tags

  A Better BibTeX export carries `keywords = {..}`, the Zotero tags on the record.
  By default that field is one more row in the citation block and nothing else.
  `keywords:` turns it into rookery tags as well, so a citation is reachable through the same tag views as every other note.

  #table(
    columns: (auto, auto, 1fr),
    table.header([Value], [Default], [What it does]),

    [`none`], [yes], [The `keywords` field is not turned into tags. Nothing changes for a project that upgrades.],
    [`"all"`], [], [Every keyword becomes a tag, whether or not the rookery already has it.],
    [`"existing"`], [], [Only a keyword matching a tag already somewhere else in the rookery becomes one; the rest are ignored.],
  )

  ```typ
  #let refs = bibtex(read("references.bib"), keywords: "all")
  ```

  A keyword is slugified before it is compared or minted: trimmed, lowercased, every run of non-alphanumeric characters collapsed to one hyphen, and the hyphens at either end stripped.
  `Digital Humanities` becomes `digital-humanities`, and `"existing"` matches against that slug because the tags in a rookery are themselves slugs.
  A keyword that slugifies to nothing is dropped, and the field is split on both `,` and `;`, since Better BibTeX emits either depending on its export settings.

  Keyword tags merge with the `tags:` a `citation` call carries and with the factory's own `tag:` (`"citation"` by default).
  An explicit tag of yours wins a collision.
  The `keywords` row stays in the citation block regardless, as bibliographic data that the tags add to rather than replace.
  `"existing"` reads the tag registry, which is why `citation` opens a `#context` of its own for that mode alone.

  == Hiding fields

  `fields(..)` renders every field an entry carries, and some of that is noise on a published page.
  `urldate` is when the record was last touched in Zotero, and a `doi` is redundant beside a `url`.
  `show-fields:` names what to leave out, either on the factory or on one call.

  ```typ
  #let refs = bibtex(read("references.bib"), show-fields: ("urldate": false, "doi": false))

  /* On a single call, leaving the factory's default alone. */
  #(refs.fields)("badiou2002", show-fields: ("urldate": false))
  ```

  The dictionary is a list of exceptions and not a whitelist.
  A field it does not mention is shown, so you name the two you don't want rather than the twenty you do, and `true` means shown, which lets a project flip a field back on and keep the line as a record of the decision.
  `"entry-type"` is a valid key too: it is the parser's own name for the `Type` row, and `("entry-type": false)` hides it.

  Only the values are checked (each must be a boolean).
  The keys are not, because the block renders any field a `.bib` carries, including ones this package has never heard of, so a misspelt `"urldata"` is legitimate syntax that hides nothing.
  Hide every field and the block emits nothing at all, with no label and no empty `<dl>`.

  The two parameters pair naturally: tag from `keywords` and hide the row it came from.

  ```typ
  #let refs = bibtex(read("references.bib"), keywords: "all", show-fields: ("keywords": false))
  ```

  == What the parser does not handle

  The parser is a hand-rolled scanner over `@type{key, field = {..} | "..." | bare}`.
  It unwraps nested braces and `{{Protected Words}}` to the words themselves, since an interior brace in BibTeX protects capitalisation from a citation style and says nothing about the text.
  It stops there.

  - `@string` macros are not expanded.
  - `#` string concatenation is not resolved.
  - LaTeX escapes (`\&`, `{\'e}`) are not translated, and come through as literal text.

  Export from your reference manager with macros expanded and Unicode in place of LaTeX escapes (Zotero and most others do this by default) and the parser sees what you would expect.

  The parts are also exported for a consumer who wants them without the factory: `parse-bib`, `bib-chunks`, `parse-entry`, `bib-title`, `cite-key`, `fields-block` and `keyword-tags`.
]
