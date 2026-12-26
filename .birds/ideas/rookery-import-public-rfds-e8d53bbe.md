---
id: rookery-import-public-rfds-e8d53bbe
short-id: e8d5
title: Import public RFDs
created-at: 2026-12-26T17:45:57+01:00
priority: 3
labels:
- silos
deps:
- blocked-by:rookery-rfd-example-scaffold-f058e9e1
closed: true
closed-at: 2026-12-26T20:07:45+01:00
---
## Goal

Fill `example-rfd/` with Oxide Computer's **public** RFDs, fetched at build time from Oxide's public API and converted from AsciiDoc to Typst, so the example runs at real scale (86 public RFDs, 3 KB to 395 KB each, about 150 cross-references between them). Converted content is **never committed**: RFD text is Oxide's, so it is fetched into gitignored paths, like a build artifact.

## Background

- `example-rfd/` and its `#rfd` decorator come from an earlier bird in this batch ("RFD example scaffold"). Read `example-rfd/readme.md`, `example-rfd/content/_lib/rfd.typ` and `example-rfd/content/all.typ` first. The facts relied on here: `rfd(number:, title:, state:, authors:, labels:, discussion:, body)` mints an idea named by the zero-padded 4-digit number; every RFD is placed on the host vertebra `content/all.typ` via `#include` of files under `content/_lib/rfds/` (excluded from the spine); `#hyperlink("0021")[text]` links to RFD 21's minted page.
- **Public API, no authentication** (checked 2026-12-26):
  - `GET https://rfd-api.shared.oxide.computer/rfd` returns a JSON array of 86 objects with keys `rfd_number` (int), `title`, `state` (`published`, `discussion` or `committed`), `authors` (e.g. `"Jess Frazelle <jess@oxide.computer>; Bryan Cantrill <bryan@oxide.computer>"`), `labels` (comma-separated string or `null`), `discussion` (GitHub PR URL or `null`), `visibility`, and others.
  - `GET https://rfd-api.shared.oxide.computer/rfd/<NNNN>/raw` (4-digit zero-padded) returns the same object plus `content`: the full AsciiDoc source, starting with attribute lines like `:state: published` and a `= RFD 1 Requests for Discussion` title.
- AsciiDoc in public RFDs: 71 use `[bibliography]` sections (entries like `[[[rfd4, RFD 4]]] https://rfd.shared.oxide.computer/rfd/4`), 41 tables, 20 images, 19 footnotes. None use Mermaid or math.
- Conversion route (decided): `asciidoctor -b docbook5` to DocBook, then `pandoc -f docbook -t typst` (body only, no `--standalone`). pandoc has no AsciiDoc reader, but it reads DocBook and writes Typst.
- The repo devShell is `flake.nix` at the repo root. Its `buildInputs` list includes `python3` and `typst` (`rg -n '^\s+python3$' flake.nix`, one hit) but not `asciidoctor` or `pandoc`.

## Steps

1. Add `asciidoctor` and `pandoc` to `buildInputs` in `flake.nix`, next to `python3`. If they are not on `PATH` in your shell afterwards, run every later command through `nix develop -c <command>` from the repo root.
2. Write `example-rfd/scripts/import.py` (Python 3 standard library only, `urllib.request` for HTTP). For each RFD in the list response:
   1. Fetch `/rfd/<NNNN>/raw`, write `content` to a temp `.adoc`, run `asciidoctor -b docbook5 -o <tmp>.xml <tmp>.adoc`, then `pandoc -f docbook -t typst <tmp>.xml`.
   2. **Namespace labels.** All bodies end up on one page, so labels like `<rfd4>` or `<_introduction>` collide between RFDs. Prefix every label definition and reference with `r<NNNN>-`: `<name>` label tokens, `@name` references, and `label("name")` calls. Skip backslash-escaped `\<` and `\@`, which are literal text in pandoc output.
   3. **Images.** The images live in Oxide's private repo. Replace each `image("<path>" ...)` call with `[_(image omitted: <path>)_]`.
   4. **Validate.** Write the body to a temp file and run `typst compile <tmp>.typ /dev/null --format pdf`. If conversion or validation fails, print `skip NNNN: <first error line>` and continue.
   5. **Link RFDs.** After validation, rewrite links of the form `#link("https://rfd.shared.oxide.computer/rfd/<digits>...")` to `#hyperlink("<NNNN>")` when that RFD is in the imported set, keeping the `[text]` that follows. If a rewritten link had no `[text]`, append `[RFD <n>]`. Leave other links alone.
   6. Write `example-rfd/content/_lib/rfds/oxide/<NNNN>.body.typ` (the body) and `example-rfd/content/_lib/rfds/oxide/<NNNN>.typ`, containing `#rfd(number: <n>, title: "<title>", state: "<state>", authors: (<names>), labels: (<labels>), discussion: <"url" or none>)[#include "<NNNN>.body.typ"]`. Authors are **names only**: drop the `<email>` part and do not republish addresses. Labels are split on commas, trimmed, lowercased, spaces replaced by `-`. Escape `\` and `"` in Typst strings.
   7. Finally write `example-rfd/content/_lib/rfds/oxide.typ` with one `#include "oxide/<NNNN>.typ"` per converted RFD, sorted, and print `imported <k> of <total>, skipped <s>`.
3. Add `example-rfd/content/_lib/rfds/oxide/` and `example-rfd/content/_lib/rfds/oxide.typ` to `example-rfd/.gitignore`.
4. In `example-rfd/content/all.typ`, add `#include "_lib/rfds/oxide.typ"` after the sample include.
5. In `example-rfd/Justfile`, add `import: python3 scripts/import.py` and make `build` run `[ -f content/_lib/rfds/oxide.typ ] || just import` before compiling.
6. In `example-rfd/check.sh`, add checks that run only when `content/_lib/rfds/oxide.typ` exists: the minted page for RFD 1 exists (same directory as RFD 9001's, expected `build/html/rfd/0001.html`), and at least 10 files under `build/html/rfd/` contain an `href` to another `rfd/0` page.
7. In `example-rfd/readme.md`, add an "Importing Oxide's public RFDs" section: what `just import` does, that it needs network access, that the content is copyright Oxide Computer Company and is fetched, not redistributed (hence gitignored), and that images are omitted.

## Non-goals

- Do NOT commit any converted RFD content or add it to tracked files.
- Do NOT fetch anything requiring authentication, and do NOT try to retrieve private RFDs or images.
- Do NOT add silos or public/private handling. A later bird does that.
- Do NOT hand-fix individual converted RFDs. Fix the converter, or let it skip.

## VERIFY

Network access is required. If the API is unreachable, stop and report it rather than faking data.

1. `cd example-rfd && just import` prints `imported <k> of 86` with k at least 75.
2. `cd example-rfd && just build` exits 0 (this runs `check.sh`, including the new checks).

Touches: flake.nix, example-rfd/scripts/import.py, example-rfd/.gitignore, example-rfd/content/all.typ, example-rfd/Justfile, example-rfd/check.sh, example-rfd/readme.md