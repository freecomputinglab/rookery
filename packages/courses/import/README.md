# rookery-courses-import

A Rust workspace that scrapes university registrars and writes records for
`@rookery/courses` (see `courses/<version>/schema.json`). It is
unversioned and has no `typst.toml`, so `just bump` and `just check-versions`
ignore it.

- `crates/record` is the course file and the store that reads and writes it.
- `crates/registrar` is the school-agnostic model, the `Registrar` trait and an
  in-memory `MockRegistrar`.
- `crates/scrape` walks a school's term into course files, gated by robots.txt.
- `crates/cli` is the `rookery-courses-import` binary: `schools`, `terms`,
  `search`, `save`, `catalog` and `scrape`, with `--mock` to register the
  offline mock school.

## Course files

A course file keeps its scalar facts in tags and the nested registrar material
(`meetings`, `registrarExtra`, plus the owner's `weeks` and `assignments`)
under `data`, at `data.schemaVersion` 2:

| tag | value |
| --- | --- |
| `course-school` | string (required) |
| `course-term` | string, the registrar's term code |
| `course-term-label` | string |
| `course-code` | string |
| `course-section` | string |
| `course-instructors` | array of strings, absent when there are none |
| `course-url` | string |
| `course-registrar-key` | string |
| `course-withdrawn` | date-time, present only while withdrawn |

A version-1 file, which kept these as `data` keys, is read as version 2 with
each value moved into its tag, and written back as version 2.

## Recipes

- `just check` formats, lints and tests the workspace.
- `just fmt` formats it.
- `just run -- --mock schools` runs the CLI.
- `just live` runs the `#[ignore]`d network tests against real registrars.

## Scraping politely

`scrape --school <id> --term <code> --out <dir> [--depth listing|details]`, with these flags:

- `--subject <S>` (repeatable): only these subjects; default is the whole term.
- `--limit <N>`: at most N details requests.
- `--delay-ms <MS>`: pause between details requests, default 250.
- `--max-age-days <D>`: skip sections whose details are younger than D days, default 7.
- `--refresh`: refetch details even when fresh.

The run lists every section of a term, saves a minimal file for each, marks sections
that vanished from the listing as withdrawn (and restores them if they
return), then at `details` depth fetches each section's description and
meetings, paced and retried. Saves merge with the file on disk, so an owner's
weeks and assignments survive. A section is matched to its file by registrar
key, wherever the file lives, so a section the registrar renumbers merges into
the file the owner has been annotating. A course file's name is fixed at first
write and can drift from a later code or section; the `course-code` and
`course-section` tags carry the current values. A reissued key is a new course
and gets a new file.

Robots first: before any request the registrar's `robots.txt` is consulted,
and the run refuses unless it allows bulk access. An unclear or disallowing
robots file is a human decision. Record it by hand in
`<out>/robots-overrides.json`, a JSON array of objects with `school`, `reason`
and `decidedAt` (an RFC 3339 time). The tool never writes that file. Nothing
pulls in bulk without robots permission or an override.

## Tests are offline

Tests never touch the network. Adapters test against recorded fixtures under
each crate's `tests/fixtures/`; anything that needs a live registrar is
`#[ignore]` and runs only through `just live`.
