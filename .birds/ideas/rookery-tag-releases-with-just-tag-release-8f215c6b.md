---
id: rookery-tag-releases-with-just-tag-release-8f215c6b
short-id: 8f2
title: Tag releases with just tag-release
created-at: 2026-12-24T19:51:32+01:00
priority: 3
labels:
- feat-tag-release
deps: []
closed: true
closed-at: 2026-12-24T19:53:41+01:00
---
## Goal

Rookery gains a `just tag-release` recipe that cuts release tags for one or more package versions, so releasing no longer means hand-typing `git tag`/`git push` per package. It is modelled on rheo's `scripts/tag-release.sh` (in the sibling rheo repo, `/home/lox/code/_tangled/fcl.ohrg.org/rheo/scripts/tag-release.sh` — read it first; it is 40 lines), but tags packages, not a CLI version.

Background (rookery `CLAUDE.md`, `rg -n 'Releases are cut by pushing a tag' CLAUDE.md`, one hit ~line 101): a release is a pushed tag `<name>-<version>` (e.g. `core-0.2.0`); one tag releases one package version; the `publish-packages` workflow (`.tangled/workflows/publish-packages.yml`, triggered by `push` of tags `*-*`) runs `.tangled/scripts/release-package.sh`, which fails if `packages/<name>/<version>/typst.toml` is missing or does not declare that name and version, and skips a version already in the bucket. A release lands at `https://releases.ohrg.org/tangled/fcl.ohrg.org/rookery/<tag>/<tag>.tar.gz`. The git remote is named `origin` (`jj git remote list`). Packages live under `packages/<name>/<version>/`.

The immediate use: once the courses-0.1.0 PR is merged, `just tag-release events-0.1.0 courses-0.1.0` should tag both, in that order, because `@rookery/courses` 0.1.0 imports `@rookery/events:0.1.0`, which is unreleased.

Paths are relative to the rookery project root. Read rookery's `CLAUDE.md` (comment and style rules) first.

## Interface (decided)

```
just tag-release [--rev REV] [--dry-run] TAG [TAG ...]
```

- Each `TAG` is `<name>-<version>` (split on the LAST `-`; versions have no `-`). Tags are processed in the order given.
- `--rev` defaults to `main@origin`. It exists so the script can be checked against an unmerged branch (`--rev courses-0.1.0`); say in the help text that real releases tag `main@origin`.
- `--dry-run` runs every check and prints the plan, then stops before creating anything.

## Behaviour (decided)

1. `jj git fetch --remote origin`, then resolve `--rev` to a commit id with `jj log -r <rev> --no-graph -T commit_id` (fail clearly if it does not resolve to exactly one commit).
2. For each TAG, all read at that commit with `jj file show -r <commit> <path>` (never from the working copy):
   - `packages/<name>/<version>/typst.toml` exists and declares `name = "<name>"` and `version = "<version>"`, exactly the check `release-package.sh` makes (reuse its `manifest_field` sed idea, or `tomllib` if you write it in Python).
   - The tag does not already exist locally (`jj tag list <tag>` prints nothing) or on the remote (`git ls-remote --tags origin refs/tags/<tag>` prints nothing).
   - The release URL above does not already return 200 (`curl -s -o /dev/null -w '%{http_code}'`); if it does, refuse — that version is already published.
   - Every `@rookery/<dep>:<v>` import in the package's `src/` and `.marrow.typ` at that commit points at a version that is either already released (URL returns 200) or tagged EARLIER in this same invocation. Otherwise refuse, naming the dep and suggesting the order. `scripts/versions.py` already scans files for `@rookery/<name>:<v>` imports (see the `warn.append(... is not the newest in-tree ...` line, ~line 147); reuse its pattern rather than inventing a different regex. Imports of the package's own name do not count.
   Collect all failures across all TAGs and print them together before exiting non-zero, so one run shows every problem.
3. Print the plan: one line per tag, `<tag> -> <short commit> (<first line of the commit description>)`. With `--dry-run`, exit 0 here.
4. Create each tag as an annotated tag on the commit: `git tag -a <tag> -m "<tag>" <commit>` (rheo's script uses `git tag -a` too; jj's `jj tag set` makes lightweight tags only).
5. Ask once: `Push <tags> to origin? [y/N]`. On anything but `y`, print `not pushed; push later with: git push origin <tags>` and exit 0. On `y`, `git push origin <tags...>` and then print each release URL to check.

Write it as `scripts/tag-release.sh` (bash, `set -euo pipefail`, like rheo's) or `scripts/tag-release.py` if the import check is much cleaner in Python — your call; say which and why. The recipe in `Justfile` goes after `bump PKG OLD NEW *FLAGS:` (`rg -n '^bump PKG OLD NEW' Justfile`, one hit ~line 162), with a short comment above it in the file's style: `tag-release *args:` then the script call.

## Steps

1. Write the script per Interface and Behaviour.
2. Add the `tag-release` recipe to `Justfile`.
3. Update rookery `CLAUDE.md`'s release list (the "Releases are cut by pushing a tag" bullet, ~line 101): step 2 becomes "Run `just tag-release <name>-<version> [...]` (tags `main@origin`, checks the manifest, existing tags, existing releases and unreleased rookery imports, then asks before pushing). Several tags go in dependency order." Keep the other steps; keep the sentence "One tag releases one package version." Mention `--dry-run`.

## Non-goals

- Do NOT push any tag, and do NOT answer `y` to the push prompt. Do not create tags except in a throwaway check you delete immediately with `git tag -d` — prefer `--dry-run` for all checks.
- Do not change `.tangled/scripts/release-package.sh` or the workflows.
- No changelog handling (rookery has no per-package changelog).

Touches: scripts/tag-release.sh, Justfile, CLAUDE.md

## Verify

All with `--dry-run`, none creates a tag:

1. `just tag-release --dry-run --rev courses-0.1.0 events-0.1.0 courses-0.1.0` exits 0 and prints two plan lines (events first). If `courses-0.1.0` has been merged and `main@origin` now has `packages/events/0.1.0/`, the same without `--rev` also exits 0. If either tag already exists on the remote or the release is already 200 (it was released meanwhile), the run refuses with that reason — that is correct behaviour; report it.
2. `just tag-release --dry-run --rev courses-0.1.0 courses-0.1.0` (events omitted) exits non-zero naming `@rookery/events:0.1.0` as unreleased — unless events-0.1.0 has since been released.
3. `just tag-release --dry-run core-0.2.0` exits non-zero: already released (and the tag exists).
4. `just tag-release --dry-run nosuch-9.9.9` exits non-zero naming the missing manifest.
5. `jj tag list | grep -c 'courses-0.1.0\|events-0.1.0'` prints 0 afterwards (no tag was left behind).