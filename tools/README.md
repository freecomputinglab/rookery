# rookery tools

A Rust workspace for reading rookery ideas outside a Typst build.

- `rookery-api` (`crates/api`): the types of the static JSON API, version 1
  (`Manifest`, `Index`, `TagFile`, `Summary`, `Idea`, `Page`), its path
  encoding (`segment`, `index_path`, `idea_path`, `tag_path`) and the `bd watch`
  search grammar (`SearchQuery`, with `matches_summary` and `matches_idea`).
  The contract is `core/0.2.1/readme.md`, section "JSON API".
  `Corpus` loads ideas from local files: `load_dir` walks a tree of loose
  serialized ideas (the course importer's output, say), `load_export` reads a
  static export's `ideas/*.json`.
- `rookery-tui` (`crates/tui`): a read-only terminal viewer over an export or a
  directory of loose idea files.

## Producing an export

In a rheo project, turn the export on where core's template is applied:

```typ
#show: rookery.with(export: true)
```

and build the site with rheo. The ideas land under `rookery/api/` in the
build directory: `manifest.json`, `index.json`, `ideas/<name>.json` and
`tags/<tag>.json`.

## Running the viewer

```sh
just tui path/to/site/build          # a directory containing rookery/api/
just tui path/to/site/build/rookery/api
```

A directory with no `rookery/api/index.json` is read as loose idea files:
every `*.json` under it that holds one idea (a `name` and a `tags` object).
Other JSON is counted as skipped, the importer's `lastmod.json`,
`robots-overrides.json` and `subscriptions.json` are ignored, and of two
ideas with one name the first in path order wins and the other counts as a
duplicate. The details pane shows the selected idea's file.

Both kinds of source are polled once a second and the screen follows: the
cursor stays on the same idea, the search and panes are kept, and a failed
reload leaves the previous ideas up with the error in the status line. An
export is re-read only when `index.json` changes.

The viewer reads `index.json` at start and each `ideas/<name>.json` only when
the details pane first shows it. `just tui tests/fixtures/site` from
`crates/tui` (or `just tui crates/tui/tests/fixtures/site` here) opens the
six-idea fixture the tests use.

## Keys

| keys | action |
|---|---|
| `q`, `Ctrl-C` | quit |
| `Esc` | close the help panel, else clear the search, else quit |
| `↑`, `k` / `↓`, `j` | previous / next idea, or scroll the details when they have focus |
| `←` | focus the idea list |
| `g`, `Home` / `G`, `End` | first / last idea |
| `→`, `l` | focus the details, showing them if hidden |
| `h`, `Enter` | hide or show the details pane |
| `Tab` | the other pane |
| `o` | flip between side-by-side and stacked |
| `s` | cycle order: by name, by created (newest first), grouped by first tag |
| `y` | copy the idea's name to the clipboard (OSC 52) |
| `/` | search; `"a phrase"` in quotes; `+word` keeps a tag starting with word; `!` negates either; Enter keeps, Esc clears |
| `?` | show or hide the help panel |

In search mode every printable key, `q` included, types into the query, which
filters the list as it changes.

## Development

`just check` runs `cargo fmt --check`, clippy with `-D warnings`, and the tests.
The toolchain comes from the repo root's flake devShell.
