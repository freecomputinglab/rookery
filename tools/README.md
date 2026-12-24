# rookery tools

A Rust workspace for reading rookery ideas outside a Typst build.

- `rookery-api` (`crates/api`): the types of the static JSON API, version 1
  (`Manifest`, `Index`, `TagFile`, `Summary`, `Idea`, `Page`), its path
  encoding (`segment`, `index_path`, `idea_path`, `tag_path`) and the `bd watch`
  search grammar (`SearchQuery`, with `matches_summary` and `matches_idea`).
  The contract is `packages/core/0.2.1/readme.md`, section "JSON API".
  `Corpus` loads ideas from local files: `load_dir` walks a tree of loose
  serialized ideas (the course importer's output, say), `load_export` reads a
  static export's `ideas/*.json`.
- `rookery-tui` (`crates/tui`): a read-only terminal viewer over an export, a
  directory of loose idea files, or a site serving the API over HTTP.
- `rookery-server` (`crates/server`): an HTTP server for a built site or a
  directory of loose idea files, serving the static API and a search endpoint.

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

Both kinds of source are polled, once a second unless `--interval` says otherwise, and the screen follows: the
cursor stays on the same idea, the search and panes are kept, and a failed
reload leaves the previous ideas up with the error in the status line. An
export is re-read only when `index.json` changes.

The viewer reads `index.json` at start and each `ideas/<name>.json` only when
the details pane first shows it. `just tui tests/fixtures/site` from
`crates/tui` (or `just tui crates/tui/tests/fixtures/site` here) opens the
six-idea fixture the tests use.

## Server

```sh
just server path/to/site/build                 # a directory containing rookery/api/
just server path/to/ideas --bind 0.0.0.0:7878  # loose idea files, on every interface
```

It listens on `127.0.0.1:7878` unless `--bind` says otherwise, and logs one
line per request to stderr. A site directory is served from disk, HTML and
all. Any other directory is read as loose idea files, as the viewer reads
them, and gets the static API synthesized from its ideas; an API directory on
its own (`index.json` at its top) is refused, since its files would not sit at
their contract paths. Either way it serves:

- `rookery/api/manifest.json`, with `"search"` among its capabilities;
- `rookery/api/index.json`, `rookery/api/ideas/<name>.json` and
  `rookery/api/tags/<tag>.json`, as the contract encodes their names;
- `rookery/api/ideas?q=&limit=&offset=&full=`: the ideas matching `q` (the
  viewer's search grammar, words also matching `data`), by name, a page of
  `limit` (default 100, at most 1000) from `offset`, as summaries or, with
  `full=true`, whole ideas. A bad parameter is a 400 with `{"error": ".."}`.

Every API response carries an `ETag` and answers a matching `If-None-Match`
with 304. Once a second the server re-reads a site whose `index.json` changed,
or a loose directory, and a failed reload keeps the previous ideas served.

That makes a live editing loop, one terminal each:

```sh
rheo watch <project> --html
just server <project's HTML build dir>
just tui http://127.0.0.1:7878/
```

It has no writes, no auth and no TLS; put it behind a proxy to expose it.

## Live

Given an `http://` or `https://` URL, the viewer reads the JSON API over the
wire. The URL is the site's base; one ending in `rookery/api/` or
`rookery/api/manifest.json` works too.

```sh
just tui https://example.org/notes/     # a static host: Netlify, Pages, any file server
just tui http://127.0.0.1:7878/         # rookery-server, or rheo's own watch server
just tui https://example.org/notes/ --interval 60
```

It reads `manifest.json` first. A host advertising `"search"` (that is,
`rookery-server`) is asked for each query, 250 ms after the typing stops, and
sends 200 matching summaries at a time; the next 200 are asked for as the
cursor comes within 20 rows of the end, and the status line shows how many
of the matches have arrived (`shown/total`). Any other host is static: its
`index.json` is read once and filtered locally, as on disk. Either way a full
idea is fetched only when the details pane shows it, and kept.

The viewer then polls with `If-None-Match`/`If-Modified-Since`: the manifest
on a search host, the manifest and `index.json` on a static one. A 304
changes only the "checked" time in the status line; a change refreshes the
list and keeps the cursor on the same idea. The interval is `--interval
<secs>`: by default 1 s on loopback (`localhost`, `127.0.0.1`, `::1`), the
live-editing loop above, and 30 s anywhere else, where it is never under 5 s.
`R` polls at once.

It identifies itself as `rookery-tui/<version>`, honours the origin's
`robots.txt` (a `Disallow` covering `rookery/api/` refuses to start; a missing
file allows), stops reading any body at 10 MiB and reports it as an error,
and gives up on a request after 30 s. A failed request leaves the screen as it
was, with the error in the status line. It sends no credentials, so a site
behind authentication cannot be read, and it keeps nothing on disk.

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
| `R` | reload now |

In search mode every printable key, `q` included, types into the query, which
filters the list as it changes.

## Development

`just check` runs `cargo fmt --check`, clippy with `-D warnings`, and the
tests, none of which leave loopback. `just live` runs the ignored ones that
do, reading the site `ROOKERY_LIVE_URL` names.
The toolchain comes from the repo root's flake devShell.
