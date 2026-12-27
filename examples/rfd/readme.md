# examples/rfd

A small site modelled on an RFD (Request for Discussion) archive such as
Oxide's. It copies the information architecture only: numbered documents with
a state, authors, labels and a discussion link, a list of all of them, and
cross-references between them. It copies no visual design.

## Layout

- `content/all.typ` is the one host vertebra. It includes every RFD
  definition from `content/_lib/rfds/`.
- Each RFD is a core note named by its zero-padded number, with ids prefixed
  `rfd`, so its page is minted at `build/html/rfd/<number>.html`.
- `content/index.typ` lists every RFD in a table, sorted by number.
- `content/_lib/rfd.typ` defines `#rfd`.

## Build

`just build` compiles the site and runs `check.sh`. `just watch` rebuilds on
change. Only `@rookery/core` is used.

## Importing Oxide's public RFDs

`just import` fills `content/_lib/rfds/oxide/` with Oxide Computer's public
RFDs. It lists them from the public RFD API (no authentication), fetches each
one's AsciiDoc, converts it with `asciidoctor` and `pandoc` to Typst, prefixes
every label with the RFD's number so bodies can share one page, rewrites links
between public RFDs to `#hyperlink`, and writes `content/_lib/rfds/oxide.typ`,
which `all.typ` includes. An RFD that fails conversion or does not compile is
skipped with a `skip NNNN: ...` line. `just build` runs the import when
`oxide.typ` is absent.

The import needs network access. The RFD text is copyright Oxide Computer
Company: it is fetched, not redistributed, so the generated files are
gitignored. Images live in Oxide's private repository and are omitted; each
becomes an italic "image omitted" note. Author email addresses are dropped.

## Private RFDs

`PRIVATE` in `content/_lib/rfd.typ` lists ten RFDs treated as private: 21, 48,
52, 60, 63, 107, 116, 241, 532 and 576. Other public RFDs cite them 45 times
between them, so the boundary is exercised heavily, and they cover all three
RFD states in the corpus. Private RFDs render a "Private" badge.

`#rfd` binds named silos on every note: `public: (tags: ("public",))` and
`private: (fallback: true)`. It tags an RFD `public` unless it is in `PRIVATE`,
so the binding is an allow-list: anything not tagged `public` falls to
`private`.

Two builds come from the same source:

- `just build` is the internal site, every RFD, into `build/`.
- `just build-public` passes `--input rookery-silo=public`, builds into
  `build-public/` and runs `check-silos.sh`. Private RFDs have no page, and
  references to them keep their text and lose the link.

`check-silos.sh` proves, for each private RFD, that the internal build has its
page and the public build does not; that no public file links to it or carries
its `rfd:NNNN` id; and that the first eight words of a plain line of its body
appear nowhere in the public build. It also checks that `rfd/index.html`, the
tag-prefix index, lists none of them, and that public RFD 0001 is still there.

The public build also builds a Pagefind index (`pagefind --site
build-public/html`). Pagefind's fragment files are gzip-compressed, so a plain
grep cannot see into them; `check-silos.sh` decompresses each fragment and
asserts that no private RFD's id or body sample appears. A control asserts RFD
0001's id does appear, so an empty or broken index cannot pass vacuously.

`just check-error` compiles the public build with
`--input rookery-boundary=error`. That must fail with `references excluded
note`, because public RFDs cite private ones; the recipe succeeds only then.
