---
id: rookery-backfill-unreleased-old-package-versions-2c466026
short-id: 2c
title: Backfill unreleased old package versions
created-at: 2026-12-27T10:50:53+01:00
priority: 2
labels:
- refactor-flat-packages
- human
deps: []
closed: true
closed-at: 2026-12-27T16:02:55+01:00
---
Six `@rookery` package versions exist in this repo but were never published to releases.ohrg.org. Once the repo keeps only each package's latest source, those versions would disappear for good. They must be released while their directories are still on `main`, so this has to happen before the flatten.

## Solution

Every version directory that is not a package's newest has a tarball at `https://releases.ohrg.org/tangled/fcl.ohrg.org/rookery/<tag>/<tag>.tar.gz`. The newest in-tree versions (bibtex 0.2.2, cfps 0.2.3, core 0.2.2, courses 0.1.1, events 0.1.1, pinboard 0.2.3, search 0.2.3, slipshow 0.2.3, timeline 0.2.2, todos 0.2.3) are the current development versions and are not part of this. They get released through the normal process whenever you choose.

## Method

**What's missing** (checked at filing with a HEAD request per version dir; every other non-newest version returned 200):

| tag | note |
|---|---|
| `core-0.1.0` | A tag already exists (on the old `0.1.0 (#1)` commit) but there is no tarball. `just tag-release` refuses it ("tag already exists locally"). |
| `cfps-0.2.1` | imports todos/timeline/core at some version; check it's released or tag in order |
| `pinboard-0.2.1` | |
| `search-0.2.1` | |
| `slipshow-0.2.1` | |
| `todos-0.2.1` | imports search/slipshow 0.2.1 probably, so tag after those |

Reproduce the check:
```
cd packages; for m in */[0-9]*/typst.toml; do d=${m%/typst.toml}; t="${d%/*}-${d#*/}"; echo "$t $(curl -s -o /dev/null -w '%{http_code}' -I https://releases.ohrg.org/tangled/fcl.ohrg.org/rookery/$t/$t.tar.gz)"; done | grep -v 200
```

**How.** `just tag-release --dry-run <tags…>` first. It checks the manifest at `main@origin`, existing tags and releases, and that every rookery import is already released (it names the order it needs). Then run it for real, then watch the `publish-packages` workflow. `release-package.sh` builds each tag at its tagged commit (`pnpm install && pnpm run build` for search, slipshow, pinboard and todos), so a 0.2.1 package whose build has rotted will fail there. That hasn't been tried.

**Open decisions.**
- **`core-0.1.0`**: skip it (it predates the first Tangled release at 0.2.0, its CLAUDE.md note calls it frozen history, and nothing in-tree imports it), or publish it by deleting and re-pushing its tag, or by running `release-package.sh` against that tag by hand.
- Whether a 0.2.1 that fails to build is worth fixing, or can be left unreleased and lost.

**Done when.** The check command above prints only the newest in-tree versions (plus `core-0.1.0`, if you chose to skip it).

## Decision

Decided 2026-12-27:
- A 0.2.1 that fails to build at its tagged commit: leave it unreleased. It goes with the flatten.
- core-0.1.0: the operator uploads it to the bucket by hand. Its tag stays where it is. The archive is built the way `.tangled/scripts/release-package.sh` builds one: `tar -czf core-0.1.0.tar.gz -C packages/core/0.1.0 typst.toml .marrow.typ src/` (no build step), uploaded to key `tangled/fcl.ohrg.org/rookery/core-0.1.0/core-0.1.0.tar.gz`. The 0.2.1 tags still go through `just tag-release`.

## Outcome

2026-12-27: search, slipshow, pinboard, todos and cfps 0.2.1 were tagged on main@origin (c8c3e0fa) and published by publish-packages. All five built. core-0.1.0 was uploaded to the bucket by hand. It is byte-identical to the archive release-package.sh would build (sha256 7856f409…). The check command now lists only each package's newest version.