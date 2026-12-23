---
id: rookery-catalog-sitemap-lookup-is-robust-and-5364e5f5
short-id: '5364'
title: Catalog sitemap lookup is robust and robots-gated
created-at: 2026-12-23T17:58:09+01:00
priority: 1
labels:
- feat-courses-import
- austringer
deps: []
closed: true
closed-at: 2026-12-23T18:02:29+01:00
---
## Goal

The NYU catalog import (`rookery-courses-import catalog ...`) finds a subject page's `lastmod` in the sitemap even when the sitemap's `<loc>` differs in trailing slash or scheme, never gives up on the whole sitemap because one entry is malformed, and checks robots.txt for the sitemap URL as it does for the subject page.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Cargo via `nix develop "path:$PWD" -c bash -c 'cd courses/import && just check'`.

Facts:
- `sitemap_lastmod(xml, page_url)` in `courses/import/crates/catalog/src/parse.rs` (`rg -n 'fn sitemap_lastmod' courses/import/crates/catalog/src`) loops over `<url>` entries and does `if tag(entry, "loc")? == page_url`. The `?` returns `None` from the WHOLE function at the first entry with no `<loc>`, and the `==` is an exact string compare. A `None` makes `should_fetch` refetch every run.
- The CLI's `Catalog` arm in `courses/import/crates/cli/src/cli.rs` (`rg -n 'Catalog' courses/import/crates/cli/src/cli.rs`) checks robots for the subject page only; `CatalogSource::lastmod` in `courses/import/crates/catalog/src/lib.rs` fetches the sitemap with no robots check. The robots helper is `http::robots_access` in the fose crate (`rg -n 'fn robots_access' courses/import/crates`).

## Steps

1. In `sitemap_lastmod`, replace the `?` with a `let Some(loc) = tag(entry, "loc") else { continue };`, and compare normalized URLs: lowercase scheme and host, treat `http`/`https` as equal, strip one trailing `/` from both.
2. Before fetching the sitemap (in `CatalogSource::lastmod` or the CLI arm, whichever already holds the robots evaluator), check robots access for the sitemap path. On Disallowed, skip the lastmod shortcut and proceed as "fetch" (the subject page itself is already gated); print one line saying why.
3. Tests in `courses/import/crates/catalog/tests/` (find the existing parse test file): a sitemap whose first `<url>` lacks `<loc>`; one whose `<loc>` has a trailing slash the page URL lacks; one with `http://` vs `https://`. Each must return the lastmod.

## Touches

Touches: courses/import/crates/catalog/src/parse.rs, courses/import/crates/catalog/src/lib.rs, courses/import/crates/catalog/tests/, courses/import/crates/cli/src/cli.rs

## Done when

`just check` in `courses/import` exits 0 with the three new tests.