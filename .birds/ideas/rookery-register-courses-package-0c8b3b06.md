---
id: rookery-register-courses-package-0c8b3b06
short-id: 0c
title: Register courses package
created-at: 2026-12-23T15:10:16+01:00
priority: 1
labels:
- feat-courses
deps:
- blocked-by:rookery-course-listing-and-section-feeds-ab1d4ca4
- blocked-by:rookery-example-per-tag-atom-feeds-484418e9
closed: true
closed-at: 2026-12-23T17:52:34+01:00
---
## Goal

Register the new `@rookery/courses` package (at `courses/0.1.0/`) everywhere this repo lists its packages, so it is documented, checked in CI, and exercised by the example site. A new package is otherwise invisible: the root `Justfile` and `scripts/versions.py` discover packages by glob (`*/*/typst.toml`), but these sites are maintained by hand.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Precondition: `courses/0.1.0/typst.toml` and `courses/0.1.0/Justfile` (with a `test` recipe) exist. If not, stop and report.

## Steps

1. `CLAUDE.md`:
   - The opening paragraph lists every package with a one-phrase gloss (it ends "…and venues with their calls and deadlines (`cfps`)"; anchor `rg -nF 'calls and deadlines (`cfps`)' CLAUDE.md`, one hit). Add "university course sections, imported from registrars (`courses`)".
   - The dependency graph code block: after the line `cfps      -> core, timeline, todos` (one hit) add `courses   -> core` (align the arrow with the other lines).
   - "Pure-Typst packages": the sentence beginning `` `core`, `timeline`, `meetings`, `bibtex` and `cfps` are pure Typst `` and the later list `` `core`/`timeline`/`meetings`/`bibtex`/`cfps` `` both gain `courses`; fix the count word ("five") wherever it counts the pure-Typst packages (`rg -n 'five' CLAUDE.md`). Leave counts that refer to something else alone.
   - Add one sentence noting that `courses/import/` beside `courses/0.1.0/` is an unversioned Rust workspace (the registrar importer), not a package version, and is ignored by `check-versions` because it has no `typst.toml`.
2. `.tangled/workflows/check.yml`: add a step after the step named `cfps unit fixture` (`rg -n 'name: cfps unit fixture' .tangled/workflows/check.yml`, one hit), copying its shape exactly:

   ```yaml
   - name: courses unit fixture
     command: |
       set -euo pipefail
       export PATH="$PWD/typst-x86_64-unknown-linux-musl:$PWD/rheo-bin:$PATH"
       . ./.ci-env
       cd "$COURSES_DIR" && just test
   ```

   `$COURSES_DIR` needs no new code: the step named `Resolve versions` writes a `<PKG>_DIR` line to `.ci-env` for every package with a `typst.toml` (comment near `rg -nF '<PKG>_DIR' .tangled/workflows/check.yml`). Add the same step after `cfps unit fixture` in `.tangled/workflows/check-nixery.yml` (`rg -n 'CFPS_DIR' .tangled/workflows/check-nixery.yml`, one hit), copying that file's own cfps step shape if it differs.
3. `example/content/_lib/rookery.typ`: add `#import "@rookery/courses:0.1.0": course, courses-table, course-sections, course-filter, course-updated`. Add `example/content/courses.typ` with two courses loaded from `example/content/courses/*.json` (copy `courses/0.1.0/test/fixtures/sample.json` and vary it), followed by `#courses-table()`. If `courses-table` etc. are not exported yet (a sibling bird adds them), import only `course` and omit the table.
4. `site/content/packages/courses.typ`: modelled on `site/content/packages/cfps.typ` (`#set document(title: "Rookery - @rookery/courses", date: ..)`, then `#idea(<rookery-courses>, tag: "package", title: [`@rookery/courses`])[..]` with a two-sentence description and an import snippet). Check whether `site/content/index.typ` or another site file lists packages (`rg -n 'rookery-cfps' site/content`) and add courses next to cfps wherever it appears.

## Non-goals

- No changes under `courses/0.1.0/src/` or any package `src/`.
- No CI step for the Rust importer.
- Do not bump any package version.

## Verify

```
just check-versions
cd courses/0.1.0 && just test
cd example && just build
```

(from the repo root) all exit 0, and the example build output contains a `courses.html` page. `rg -c 'courses unit fixture' .tangled/workflows/check.yml .tangled/workflows/check-nixery.yml` prints 1 for each file.

Touches: CLAUDE.md, .tangled/workflows/check.yml, .tangled/workflows/check-nixery.yml, example/content/_lib/rookery.typ, example/content/courses.typ, example/content/courses/, site/content/packages/courses.typ