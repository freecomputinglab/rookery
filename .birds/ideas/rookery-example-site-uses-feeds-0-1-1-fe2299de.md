---
id: rookery-example-site-uses-feeds-0-1-1-fe2299de
short-id: fe2
title: Example site uses feeds 0.1.1
created-at: 2026-12-23T18:40:52+01:00
priority: 2
labels:
- feat-courses-feeds
deps: []
closed: true
closed-at: 2026-12-24T10:33:35+01:00
---
## Goal

The example site imports `@rheo/feeds:0.1.1`, the version the core and courses readmes already document. Today `example/content/index.typ` imports `@rheo/feeds:0.1.0` (`rg -n '@rheo/feeds' example/content`).

Facts:
- 0.1.1 is released: `https://releases.ohrg.org/tangled/fcl.ohrg.org/rheo-packages/feeds-0.1.1/feeds-0.1.1.tar.gz` returns 200. Rheo serves `@rheo/*` from `~/.cache/typst/packages` and downloads a missing version from that bucket on first compile, so the first build fetches 0.1.1. Nothing needs installing.
- `feed`, `configure`, `items`, and the `categories` field are unchanged between 0.1.0 and 0.1.1. The source is `/home/lox/code/_tangled/fcl.ohrg.org/rheo/packages/feeds/0.1.1/` (read-only reference). 0.1.1 adds a guard for rheo contexts too old to carry `rheo-version`. `example/rheo.toml` is at 0.7.0, so that guard does not fire.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

## Steps

1. Change the `@rheo/feeds:0.1.0` import in `example/content/index.typ` to `0.1.1`. Change nothing else.
2. `rg -n '@rheo/feeds:0\.1\.0' --glob '*.typ' --glob '*.md' . -g '!**/build/**'` and repin any other hit in a NEWEST package dir or `example/`/`site/`. Leave older package version dirs alone.

## Touches

Touches: example/content/index.typ

## Done when

`cd example && just build` exits 0. `ls ~/.cache/typst/packages/rheo/feeds/` shows `0.1.1`. `build/html/feed.xml` still has 3 `<entry>` elements and `build/html/tags/meeting.xml` still has 2: count with `grep -o '<entry>' FILE | wc -l`, because the XML is a single line.