---
id: rookery-ideas-tui-2a331316
short-id: 2a3
title: tools workspace + ideas TUI
created-at: 2026-12-23T15:10:16+01:00
priority: 2
labels:
- feat-tui
deps:
- blocked-by:rookery-export-ideas-json-asset-16fd5881
- blocked-by:rookery-courses-importer-scaffold-071e6573
closed: true
closed-at: 2026-12-24T10:45:53+01:00
---
## Goal

Create the `tools/` Rust workspace in the rookery repo with two crates. `rookery-api` (`tools/crates/api`) holds the JSON API types, path encoding and the search grammar, shared by the viewer and a later server. `rookery-tui` (`tools/crates/tui`) is a read-only terminal viewer for serialized rookery ideas whose keys and search follow the `bd watch` TUI of the birds CLI (`/` then `+tag` filters by tag). This bird reads a static API export from DISK. Later birds add loose idea files with live reload, a server with a search endpoint (`tools/crates/server`), and HTTP.

The input is the static JSON API core writes when a project sets `#show: rookery.with(export: true)`. The contract is in `core/0.2.1/readme.md`, section "JSON API" (read it first; it is authoritative). In short, under the site's `rookery/api/`:
- `manifest.json` = `{api: 1, schema, count, capabilities}`;
- `index.json` = `{api, count, ideas: [Summary]}`, where Summary = `{name, title, tags: [names], created, href}`;
- `ideas/<name>.json` = one full idea per `core/0.2.1/schema/idea.schema.json` (`name`, `title`, `tags` object name → value or null, `created`, `from`, `descends`, `href`, `body`, `data`);
- `tags/<tag>.json` = `{api, tag, count, ideas: [Summary]}`.

Path segments are percent-encoded: bytes outside `[A-Za-z0-9._-]` become `%XX`. The viewer is INCREMENTAL: it loads `index.json` at start and reads `ideas/<name>.json` only when an idea's details are shown, caching it.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Preconditions (stop and report if false): `rg -nF 'JSON API' core/0.2.1/readme.md` hits; `rg -nF --hidden 'rookery/api/' core/0.2.1/.marrow.typ` hits; root `flake.nix` lists `cargo` (added by the importer scaffold bird).

## Sources to port (read-only, never edit)

- **Keys, search, help, loop: the birds CLI**, `/home/lox/code/_tangled/fcl.ohrg.org/birds/src/watch/`:
  - `search.rs`: `SearchQuery::parse(input: &str) -> Self` (about 40 lines, std only) tokenizes plain words, `+prefix` (tag prefix), `!word`, `!+prefix`, `"quoted phrase"` (unclosed quote runs to end), lowercased; lone `!`/`+`/`""` ignored. Copy `parse` and its tests verbatim. REWRITE `matches` for ideas (it is coupled to birds' `BirdReport`/`TagKind`).
  - `keymap.rs`: `BINDINGS: &[(&str, &str)]`, the single source of truth the `?` help panel renders. Same pattern here.
  - `input.rs` (`handle_key`, `search_key`), `model.rs` (`InputMode`, `Overlay`), `terminal.rs` (raw-mode guard), `mod.rs` (`run_event_loop`, `POLL_INTERVAL` 100 ms), `render/` (`draw`, `draw_help`, TestBackend tests in `render/tests.rs`). Use these for structure; copy only what the bindings below need.
  - Stack: `ratatui = "0.30"` with crossterm via `ratatui::crossterm` (as birds does). No tokio.
- **Skeleton reference: fledgling**, `/home/lox/code/_other/fledgling/crates/fledgling/src/tui/{app,runtime,ui}.rs`: pure reducer `update(key) -> Vec<Effect>` plus reducer unit tests in `app.rs` `mod tests`. Use whichever of the two shapes is simpler. Nothing course-specific comes across.

## Key bindings (exactly this set; `BINDINGS` lists them in this order)

| keys | action |
|---|---|
| `q`, `Ctrl-C` | quit |
| `Esc` | close help panel, else clear the search, else quit |
| `↑`, `k` / `↓`, `j` | previous / next idea, or scroll the details when they have focus |
| `←` | focus the idea list |
| `g`, `Home` / `G`, `End` | first / last idea |
| `→`, `l` | focus the details, showing them if hidden |
| `h`, `Enter` | hide or show the details pane |
| `Tab` | the other pane |
| `o` | flip between side-by-side and stacked |
| `s` | cycle order: by name, by created (newest first), grouped by first tag |
| `y` | copy the idea's name to the clipboard (OSC 52, as birds does) |
| `/` | search; `"a phrase"` in quotes; `+word` keeps a tag starting with word; `!` negates either; Enter keeps, Esc clears |
| `?` | show or hide the help panel |

Search mode exactly as `bd watch`: printable chars (including `q`, `+`, `!`, `"`) append and re-filter live; Backspace deletes; Enter keeps the text and returns to normal mode; Esc clears and returns; Ctrl-C quits. The active query shows in the status line.

Matching, in `rookery-api` so the server reuses it, with two entry points. `matches_summary(&self, &Summary)`: every plain word is a substring of the lowercased `name` or `title`; every `+prefix` starts some tag name (so `+school-` matches `school-nyu`); no `!word` matches; no `!+prefix` prefixes any tag name. `matches_idea(&self, &Idea)`: the same, except plain words also search `serde_json::to_string(data)`. An empty query matches everything. The viewer filters on summaries; the server bird uses `matches_idea`.

Do NOT port birds' write actions or tree/fold keys (`p`, `+`/`-` priority, `d`, `a`, `c`, `e`, `r`, `t`, `z…`); this viewer never writes.

## Steps

1. `tools/Cargo.toml`: a workspace (`resolver = "3"`, `members = ["crates/*"]`, `[workspace.package] edition = "2024"`, `[workspace.dependencies]` with `ratatui = "0.30"`, `serde`, `serde_json`, `clap`, `anyhow`; versions from fledgling's root `Cargo.toml` where it has them). `tools/.gitignore`: `/target`.
2. `tools/crates/api` (package `rookery-api`, lib): serde types `Manifest`, `Index`, `TagFile`, `Summary`, `Idea` (`tags: BTreeMap<String, serde_json::Value>`, `data: Option<serde_json::Value>`), `Page` (the server's query response: `api, total, offset, limit, ideas`), and `Idea::summary()`. `segment(s) -> String` implements the encoding rule. `search.rs` holds the ported `SearchQuery::parse`, its ported tests, and `matches_summary`/`matches_idea`. Paths: `fn index_path()`, `fn idea_path(name)`, `fn tag_path(tag)`, all relative to `rookery/api/`.
3. `tools/crates/tui` (package `rookery-tui`, `[[bin]] name = "rookery-tui"`): a `Source` trait with `index() -> Result<Vec<Summary>>` and `idea(name) -> Result<Idea>`, implemented by `Local(PathBuf)`. That path is a site build dir containing `rookery/api/` or the `api` dir itself. Modules `keymap.rs`, `input.rs`, `app.rs` (state + detail cache), `render.rs`, `terminal.rs`, `main.rs` (`rookery-tui <path>`; on a missing `index.json`, error with a hint naming `rookery.with(export: true)`).
4. Details pane (loaded lazily from `idea(name)`, showing "loading…" until then): name, title, created, tags with values, `from`/`descends`, `href`, and `data` as pretty JSON. List rows: title (or name), created date, first three tag names.
5. Tests: `tools/crates/tui/tests/fixtures/site/rookery/api/` holds a hand-written export of six ideas with at least three tags, incl. `school-nyu`/`school-brown`, and one idea with `data` (manifest, index, ideas/*.json, tags/*.json). Api crate: `segment` cases (`"a b/c"` → `"a%20b%2Fc"`, `"é"` → `"%C3%A9"`) and the search tests: `+school` keeps both schools, `!+school-nyu` drops NYU, a quoted phrase matches a title, `matches_idea` finds a word that is only in `data`. Tui crate: `/` enters search, a `q` typed in search does not quit, Esc clears, `?` toggles help, opening details reads exactly one `ideas/*.json`. One TestBackend render test asserting a known title and the help panel text.
6. `tools/Justfile`: `default` echo only (the root `just build` runs every Justfile's default recipe), `check` (fmt check, clippy `-D warnings` on the workspace, test), `fmt`, `tui *ARGS` (`cargo run -p rookery-tui -- {{ARGS}}`). `tools/README.md`: the two crates, producing an export, running the viewer, the key table.

## Non-goals

- No loose-file directory source, no reload, no server, no network (follow-on birds).
- No writes of any kind; no invoking `rheo`.
- No changes to core, any Typst package, or CI; no `typst.toml` under `tools/`.

## Verify

From the repo root:

```
nix develop "path:$PWD" -c bash -c 'cd tools && just check'
just check-versions
```

both exit 0, and `cargo test` output (part of `just check`) includes the ported `SearchQuery::parse` tests and the new search/input/render tests.

Touches: tools/