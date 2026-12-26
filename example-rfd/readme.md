# example-rfd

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
