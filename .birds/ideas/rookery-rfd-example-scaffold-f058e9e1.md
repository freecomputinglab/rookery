---
id: rookery-rfd-example-scaffold-f058e9e1
short-id: f0
title: RFD example scaffold
created-at: 2026-12-26T17:45:57+01:00
priority: 3
labels:
- silos
deps: []
closed: true
closed-at: 2026-12-26T19:57:55+01:00
---
## Goal

Create a second rookery example project, `example-rfd/`, that models an RFD (Request for Discussion) site like Oxide Computer's (https://rfd.shared.oxide.computer, source at https://github.com/oxidecomputer/rfd-site). This bird builds only the skeleton and the `#rfd` vocabulary, using two small invented RFDs. A later bird imports Oxide's public RFDs into it, and another silos some of them as private.

Replicate the **information architecture** only: numbered documents with a state, authors, labels and a discussion link, a list of all RFDs, and cross-references between RFDs. Do NOT copy Oxide's visual design, CSS, logos or fonts.

## Background

- The existing example to copy structure from is `example/`: `example/rheo.toml`, `example/Justfile`, `example/check.sh`, `example/.gitignore`, and `example/content/_lib/{prelude.typ,rookery.typ,template.typ}`. Read all of them first. `example/rheo.toml` sets `content_dir = "content"`, `[spine] exclude = ["_lib/**"]`, `prelude = "_lib/prelude.typ"`, and `[packages.rookery] path = "../packages"`.
- `example/content/_lib/rookery.typ` is the single file that imports versioned packages (`#import "@rookery/core:0.2.2": *` and others). This example needs **only core**: `#import "@rookery/core:0.2.2": *`.
- `#idea`'s signature: `rg -n '^#let idea\(' packages/core/0.2.2/src` (idea.typ ~72). It takes `title`, `tags`, `data`, a name passed positionally or by named argument (read the code to see how `name` is given; the parameter list ends with `..args`), and a body.
- The minted-page directory is `<idea-dir>` if set, else the id prefix: see `#let _dir()` (`rg -n '#let _dir\(\)' packages/core/0.2.2/src`, state.typ ~50). The prefix is set with `rookery.with(prefix: ..)` (`rg -n 'prefix == none or' packages/core/0.2.2/src/template.typ`).
- `#hyperlink("name")[text]` links to a named idea by bare name, with the prefix added internally (hyperlink.typ, `let id = _pfx() + n`).
- `ideas(tagged: none, match: "any", filter: none, sort: auto, ...)` returns idea records: `rg -n '#let ideas\(' packages/core/0.2.2/src` (data.typ ~307). Read its doc comment for the record shape.

## Design (decided)

- `#show: rookery.with(prefix: "rfd")` in the template, so ids are `rfd:<name>` and, if `_dir()` behaves as read, minted note pages land at `rfd/<name>.html`, matching Oxide's `/rfd/0001` URL shape. If the minted path turns out different, use the actual one everywhere below and say so in your report.
- Every RFD is an idea named by its zero-padded 4-digit number (`"0001"`), created by a decorator in `content/_lib/rfd.typ`:
  ```typ
  #let rfd(number: none, title: none, state: none, authors: (), labels: (), discussion: none, body) = ...
  ```
  It calls core's `idea` with name `pad4(number)`, title `[RFD #number: #title]`, tags `("rfd", "state-" + state, ..labels)`, and `data: (number: number, state: state, authors: authors, discussion: discussion)`. The body is a small header (state, authors joined by ", ", labels, and a "Discussion" link when `discussion != none`) followed by `body`. `state` must be one of `"prediscussion"`, `"ideation"`, `"discussion"`, `"published"`, `"committed"`, `"abandoned"`; otherwise panic.
- **All RFD ideas are placed on a single host vertebra, `content/all.typ`**, not one vertebra per RFD. Each RFD's canonical page is the per-note page rookery mints. Reason: a later bird excludes some RFDs per build, and rookery's exclusion removes minted pages, but a vertebra always emits its own page, which would leak an empty page for each excluded RFD.
- The RFD definitions live under `content/_lib/rfds/` (excluded from the spine), and the host includes them: `content/all.typ` contains `#include "_lib/rfds/sample.typ"`. Check whether `include` paths resolve relative to the including file; adjust if not.
- `content/index.typ` is the landing page: a table of all RFDs built from `ideas(tagged: "rfd")`, sorted by number, with columns number (linked with `#hyperlink`), title, state and authors.

## Steps

1. Create `example-rfd/rheo.toml` copied from `example/rheo.toml`, keeping `version`, `content_dir`, `formats = ["html"]`, `[spine]` and `[packages.rookery] path = "../packages"` with its comment.
2. Create `example-rfd/.gitignore` matching `example/.gitignore`.
3. Create `example-rfd/content/_lib/rookery.typ` (core import only), `content/_lib/template.typ` (a minimal `template` that applies `rookery.with(prefix: "rfd")`, modelled on `example/content/_lib/template.typ` with everything non-core removed), and `content/_lib/prelude.typ` that imports both plus `rfd.typ` and applies `#show: template`.
4. Create `content/_lib/rfd.typ` with `rfd` and a `pad4` helper as designed.
5. Create `content/_lib/rfds/sample.typ` with two invented RFDs: number 9001 ("Example Process", state `published`, label `process`) and 9002 ("Example Follow-up", state `discussion`). 9002's body references 9001 with `#hyperlink("9001")[RFD 9001]`. Invented text only. Numbers above 9000 never collide with Oxide's (theirs are at most 4 digits, below 1000).
6. Create `content/all.typ` (host) and `content/index.typ` (table) as designed.
7. Create `example-rfd/Justfile` with `default`, `watch` (`rheo watch . --open --html`) and `build` (`rheo compile . --html` then `./check.sh`), like `example/Justfile`.
8. Create executable `example-rfd/check.sh` (`set -euo pipefail`, style of `example/check.sh`) that asserts: `build/html/index.html` exists and contains `RFD 9001`; the minted page for 9001 exists (expected `build/html/rfd/9001.html`); 9002's minted page contains an `href` to 9001's page.
9. Create `example-rfd/readme.md`: what it models, that it copies structure not design, the page layout (host page, minted per-RFD pages, index), and `just build`.

## Non-goals

- Do NOT import or copy any Oxide RFD text. A later bird does that, at build time, without committing it.
- Do NOT add silos, `public`/`private` tags or boundary handling. A later bird does that.
- Do NOT use `kind:` on the ideas. Core kinds need schema registration; tags are enough here.
- Do NOT use any `@rookery` package other than core, and do NOT edit anything under `packages/` or `example/`.

## VERIFY

1. `cd example-rfd && just build` exits 0 (it runs `./check.sh`).
2. `test -f example-rfd/build/html/index.html` succeeds after the build.

Touches: example-rfd/rheo.toml, example-rfd/.gitignore, example-rfd/Justfile, example-rfd/check.sh, example-rfd/readme.md, example-rfd/content/index.typ, example-rfd/content/all.typ, example-rfd/content/_lib/prelude.typ, example-rfd/content/_lib/rookery.typ, example-rfd/content/_lib/template.typ, example-rfd/content/_lib/rfd.typ, example-rfd/content/_lib/rfds/sample.typ