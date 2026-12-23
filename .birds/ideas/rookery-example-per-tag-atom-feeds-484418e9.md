---
id: rookery-example-per-tag-atom-feeds-484418e9
short-id: '48'
title: Example per-tag Atom feeds
created-at: 2026-12-23T15:10:16+01:00
priority: 2
labels:
- feat-idea-feeds
deps:
- blocked-by:rookery-syndicate-updated-via-project-fn-2af049cc
closed: true
closed-at: 2026-12-23T17:42:44+01:00
---
## Goal

Show, in the `example/` site, that ANY rookery idea can be advertised as an Atom feed, including one feed per tag. This puts the core syndication beacon (`<feeds:item>`, emitted by `core/0.2.1/.marrow.typ` when `rookery.with(syndicate: ..)` is on) together with the `@rheo/feeds` package, which turns beacons into an Atom file. No package code changes: this bird wires up and documents what exists.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Depends on the bird that cut `core/0.2.1` and taught `syndicate:` to accept `(updated: fn)`; that bird must have landed (check `ls core/0.2.1/.marrow.typ`; if missing, stop and report).

Facts already established:

- Each beacon is `#metadata((id, title, page, published, updated, categories)) <feeds:item>`, where `categories` is the note's tag NAMES (`rec.tags.keys()`). So a per-tag feed is a filter on `categories`.
- `@rheo/feeds` source: `/home/lox/code/_tangled/fcl.ohrg.org/rheo/packages/feeds/0.1.1/` (read its `readme.md`: "configure" usage near the top, the `items(filter: ..)` source, and the section on sourcing from `@rookery/core`). Public API: `feed(path:, title:, base-url:, sources:, ..)`, `items(filter:, label-name: "feeds:item")`, `configure(feeds: (..))`. Filter example from its source: `items(filter: it => "note" in it.at("categories", default: ()))`.
- The example site resolves `@rookery/*` from this checkout (`example/rheo.toml`: `[packages.rookery] path = ".."`), so edits in the flight are what it compiles.
- `example/content/_lib/rookery.typ` is "the one place this project names a rookery version"; it currently pins `@rookery/core:0.2.0` etc. The core bump cascaded new patch dirs for dependents.

## Steps

1. Update every pin in `example/content/_lib/rookery.typ` to the NEWEST version dir of each package (`ls -d */*/` at repo root; pick the highest per package). Anchor: `rg -nF '@rookery/core:' example/content/_lib`, one hit.
2. In `example/content/_lib/template.typ`, the `show: rookery.with(` call (`rg -nF 'show: rookery.with(' example/content/_lib`, one hit): add `syndicate: (updated: updated-of),`. `updated-of` comes from `@rookery/timeline`, which `rookery.typ` already imports with `*`; if `template.typ` does not see it, import it there from the same timeline version.
3. In `example/content/index.typ`, import `@rheo/feeds:0.1.1` (`feed, configure, items`) and call `configure` with two feeds:
   - `feed(path: "feed.xml", title: "Rookery example — all ideas", base-url: "https://example.invalid", sources: (items(),))`
   - one per-tag feed for a tag that exists in the example content (pick one by reading `rg -n 'tag: "' example/content | head`), at `path: "tags/<tag>.xml"`, with `sources: (items(filter: it => "<tag>" in it.at("categories", default: ())),)`.

   If `@rheo/feeds:0.1.1` does not resolve under the installed rheo, use `0.1.0` (present in `~/.cache/typst/packages/rheo/feeds/0.1.0`) and say so in the report.
4. Add a section "Atom feeds" to `core/0.2.1/readme.md` (after the "Syndication" section the previous bird added) with this same two-feed snippet and one paragraph: categories are tag names, so `items(filter: ..)` on `categories` makes a feed per tag; a kind package (e.g. a future `@rookery/courses`) advertises its sections the same way.

## Non-goals

- No changes under any `src/` dir; no new package.
- Do not add a `.marrow.typ` to `example/`; `configure` from content is the documented path.
- Do not change `example/rheo.toml`.

## Verify

```
cd example && just build
```

exits 0. Then confirm that rheo's HTML output dir (printed by the build; usually under `example/build/`) contains `feed.xml` and `tags/<tag>.xml`, and that `rg -c '<entry>' <out>/tags/<tag>.xml` is at least 1 and no greater than the same count for `feed.xml`. From the repo root, `just check-versions` exits 0.

Touches: example/content/_lib/rookery.typ, example/content/_lib/template.typ, example/content/index.typ, core/0.2.1/readme.md