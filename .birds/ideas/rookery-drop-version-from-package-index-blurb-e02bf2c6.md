---
id: rookery-drop-version-from-package-index-blurb-e02bf2c6
short-id: e02
title: Drop version from package index blurb
created-at: 2026-12-23T17:53:26+01:00
priority: 1
labels:
- fix-site-wording
- austringer
deps: []
closed: true
closed-at: 2026-12-23T17:54:04+01:00
---
## Goal

`site/content/packages/index.typ` stays true as packages version independently. Line ~8 says the extension packages are "each released on its own at 0.2.0", but `courses` is at 0.1.0 and others are at 0.2.1/0.2.2.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

## Steps

1. `rg -n '0\.2\.0' site/content/packages/index.typ`.
2. Reword that sentence to drop the version, e.g. "each released on its own." Change nothing else.

## Touches

Touches: site/content/packages/index.typ

## Done when

`rg -n '0\.2\.0' site/content/packages/index.typ` prints nothing, and the site builds (`cd site && just build`, or read `site/Justfile` for its build recipe).