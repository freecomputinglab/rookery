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
