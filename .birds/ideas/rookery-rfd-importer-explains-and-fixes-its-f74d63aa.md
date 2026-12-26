---
id: rookery-rfd-importer-explains-and-fixes-its-f74d63aa
short-id: f74
title: RFD importer explains and fixes its skips
created-at: 2026-12-26T20:08:27+01:00
priority: 2
labels:
- austringer
- silos
deps: []
closed: true
closed-at: 2026-12-26T20:14:25+01:00
---
## Goal

`just import` in `example-rfd/` prints `imported 80 of 86, skipped 6`. Five skips read only `skip NNNN: Invalid XML:` (0083, 0289, 0479, 0619, 0634), so the cause is cut off, and 0088 fails with Typst's `expected comma`. Make the skip line show the real cause, fix whichever causes are the importer's own, and silence the table warning, so the example runs closer to the full public corpus.

## Background (checked)

- `example-rfd/scripts/import.py`, `first_line(msg)` (`rg -n 'def first_line' example-rfd/scripts`) returns the first non-empty stderr line. Pandoc's `Invalid XML:` is a header line, and the detail follows on the next line.
- `convert(number, tmp)` runs asciidoctor, then `prepare_docbook(...)` (our own rewrite of the DocBook XML: anchors to id-bearing phrases, `<xref>` to links, bibliographies to lists), then pandoc, then a `typst compile` check. "Invalid XML" coming from pandoc may well mean that `prepare_docbook` produced malformed XML. Check that before blaming the source.
- Pandoc wraps tables as `#align(center)[#table(...)]`. Under rheo's HTML export, Typst warns `align was ignored during HTML export` once per table (seen at `0003.body.typ:301` and `0004.body.typ:150`).
- `example-rfd/check.sh` (`rg -n 'linked=' example-rfd/check.sh`) accepts two href shapes, `rfd/0...` and `./0NNN`, because the shape was not pinned. Look in `build/html/rfd/0002.html` or any imported page to see which shape rheo actually emits for a `#hyperlink` between RFDs.
- Converted RFD content is Oxide's and is never committed. It lives in the gitignored `content/_lib/rfds/oxide/`. `ROOKERY_IMPORT_TMP` sets where the importer writes its temp files.
- Imports need network access to `https://rfd-api.shared.oxide.computer`, and `asciidoctor`/`pandoc` from the repo-root devShell.

Touches: example-rfd/scripts/import.py, example-rfd/check.sh

## Steps

1. Make the skip message carry the cause: when the first line ends with `:`, append the next non-empty line.
2. Run `just import` (with `ROOKERY_IMPORT_TMP` pointed at a scratch dir) and read the six causes. For each cause in `prepare_docbook`, or another of our own transforms, fix the transform. A cause in Oxide's source (invalid AsciiDoc) stays a skip. Do not special-case RFD numbers.
3. Strip pandoc's `#align(center)[...]` wrapper around tables in the post-processing, keeping the table itself. Check that the warning no longer appears in `just build` output.
4. Tighten `check.sh`'s cross-link grep to the single href shape rheo emits.

## Done when

`just import` skips fewer than six, or every remaining skip line names a cause in Oxide's source. `just build` exits 0 with no `align was ignored` warnings, and `jj status` shows only the two Touches files.