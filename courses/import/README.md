# rookery-courses-import

A Rust workspace that scrapes university registrars and writes records for
`@rookery/courses` (see `courses/<version>/schema/course.schema.json`). It is
unversioned and has no `typst.toml`, so `just bump` and `just check-versions`
ignore it.

- `crates/registrar` is the school-agnostic model, the `Registrar` trait and an
  in-memory `MockRegistrar`.
- `crates/cli` is the `rookery-courses-import` binary: `schools`, `terms` and
  `search`, with `--mock` to register the offline mock school.

## Recipes

- `just check` formats, lints and tests the workspace.
- `just fmt` formats it.
- `just run -- --mock schools` runs the CLI.
- `just live` runs the `#[ignore]`d network tests against real registrars.

## Tests are offline

Tests never touch the network. Adapters test against recorded fixtures under
each crate's `tests/fixtures/`; anything that needs a live registrar is
`#[ignore]` and runs only through `just live`.
