---
id: rookery-design-changelogs-for-package-releases-969fcb98
short-id: '969'
title: Design changelogs for package releases in the docs
created-at: 2026-12-26T16:02:24+01:00
priority: 2
labels:
- design-changelogs
- human
- parked
deps: []
closed: false
---

> Parked 2026-12-26 by the operator: not now.

Rookery keeps no changelog. A release is a tag and a tarball. `.tangled/scripts/release-package.sh` publishes `<tag>.tar.gz` and nothing more, and the docs site (`site/content/`) has no page saying what changed between versions. Twenty tags exist (`jj tag list`), from `core-0.1.0` up to the 0.2.1/0.2.2 cut, and a third round of version dirs is already in-tree but untagged: core, timeline and bibtex at 0.2.2, the rest at 0.2.3, events and courses at 0.1.1. Someone upgrading `[packages.rookery]` today has to read `jj log` over `packages/<name>/` to find out whether a minor bump (breaking, under the 0.x semver rule in CLAUDE.md) affects them.

## Solution

There is a decided, written-down way to record what changed in each package version, and the rookery docs show it. That means a place readers can look (a page or pages on the site, possibly mirrored in the package readmes), a source of truth the entries live in, and a point in the release flow (`just bump` / `just tag-release`) where an entry gets written. The design gets recorded as a bird or a small set of birds that implement it. This bird is the design, not the implementation.

## Method

**What exists now**

- **Readme version sections, frozen at 0.2.0.** Three newest readmes carry one each, inherited from the alpha lineage and folded down to `0.2.0` by the docs birds: `packages/search/0.2.3/readme.md` (`## 0.2.0`, ~line 27), `packages/timeline/0.2.2/readme.md` (`## 0.2.0 — renamed from @rookery/core-dates`, ~line 16), `packages/todos/0.2.3/readme.md` (`## 0.2.0 — a todo's dates are one log`, ~line 97). The other seven readmes have none. The todos comments bird calls these "history by design" and leaves them alone.
- **One line on the site.** `site/content/packages/todos.typ` ~line 522: "The 0.2.0 release restarted the version numbers, and the alpha lineage up to 0.6.0 is retired."
- **Explicit non-goal so far.** The `just tag-release` bird (`.birds/ideas/rookery-tag-releases-with-just-tag-release-8f215c6b.md`) says "No changelog handling (rookery has no per-package changelog)."
- **The release machinery.** `Justfile` `bump` → `scripts/versions.py bump`, which copies a version dir and cascades patch dirs to dependents. `tag-release` → `scripts/tag-release.sh`, which tags `main@origin`, runs the checks and asks before pushing. `publish-packages` → `.tangled/scripts/release-package.sh`, which builds and uploads the tarball to the R2 `releases` bucket.
- **The docs site.** `site/` is a rheo project (`site/rheo.toml`, `content_dir = "content"`, `[packages.rookery] path = "../packages"`, so it renders the in-tree packages). The per-package pages are `site/content/packages/*.typ`. There are pages for bibtex, cfps, courses, meetings, pinboard, search, slipshow, timeline and todos, and none for core or events.

**Source of truth for the history.** To backfill, take the version-dir diffs. For example, `diff -r packages/search/0.2.2 packages/search/0.2.3`, or `jj log -r 'tags()'` for the cut points. Cascade patch dirs made by `just bump` often differ only in their exact pins, and an entry for those can say so mechanically.

**Open decisions**

- **Where entries live.** (a) A `CHANGELOG.md` per version dir, or per package at `packages/<name>/CHANGELOG.md` outside the versioned dirs. (b) A section in each readme, extending the existing `## 0.2.0` habit. (c) Rookery notes: a `#idea` per release (or a `todo`/`timeline` entry), so the changelog is itself a rookery and the site renders it with the packages' own views. (d) A single repo-level file.
- **Where readers see it.** A single site page (`site/content/changelog.typ`), a section at the foot of each package page, or both. If (c), decide whether the site queries the notes through `ideas()` rather than hand-maintaining a page.
- **How much of the release flow to automate.** Should `just bump` seed an empty entry for the new version (including the "pins moved to core X" line for cascaded dirs)? Should `tag-release` refuse a tag whose version has no entry? Should `release-package.sh` ship the entry in the tarball or as release notes?
- **Granularity.** One entry per package version, or one per release round (all tags pushed together) that lists each package's changes.
- **Backfill depth.** Start at the 0.2.0 Tangled release, or carry the alpha lineage (≤0.6.0) and core 0.1.0 as well.
- **The existing readme sections.** Keep, move into the new home, or delete.
- **Comment-style tension.** CLAUDE.md bans history in code comments. A changelog is the sanctioned home for history, and the design should say so in CLAUDE.md, so that the rule doesn't read as banning changelogs as well.

**Not in scope.** Writing the backfill itself, or changing the scripts. Those become the follow-up birds this design files.

**Done when.** The decisions above are recorded, in CLAUDE.md's Versioning section or a design note, and implementation birds exist for the chosen shape: `bd list | rg -i changelog` shows them.