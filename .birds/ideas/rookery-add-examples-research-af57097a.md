---
id: rookery-add-examples-research-af57097a
short-id: af5
title: Add examples/research
created-at: 2026-12-27T10:40:22+01:00
priority: 2
labels:
- refactor-examples
deps:
- blocked-by:rookery-move-slipshow-demo-and-fixtures-into-6444be26
- blocked-by:rookery-create-examples-with-the-rfd-example-6ca4ff98
closed: true
closed-at: 2026-12-27T16:11:06+01:00
---
The repo has no example showing how the "research" packages fit together. The root `example/` crams all ten `@rookery` packages into one invented garden site, which shows that they can coexist but doesn't show anyone which ones to reach for. Meanwhile the useful research-side showcases are scattered across package versions: `@rookery/bibtex` 0.2.2 has a `demo/rheo` (five `.bib` entries swept into notes) that nothing checks and CI never builds, and the slipshow showcases that assert nothing were dropped when slipshow's checked fixtures moved to its `test/`. This bird adds the first of the new combination examples under the top-level `examples/` folder.

## Solution

`examples/research/` is a small rheo project using **core + bibtex + search + slipshow**: reading notes minted from a `.bib` file, written-up ideas that cite them, a search bar/panel over the lot, and a deck presenting a slice of the notes picked by a tag or search query. It has a `readme.md` saying what each page exercises (the root `example/readme.md` table is a good model), a `check.sh` with a handful of output assertions, a Justfile with `watch`/`build`, and a CI step in both workflows. `packages/bibtex/0.2.2/demo/` is deleted, and bibtex's readme points at the new example instead.

## Method

**Where.**
- New: `examples/research/{rheo.toml,Justfile,check.sh,readme.md,content/…}`. Copy the `rheo.toml` shape from `examples/rfd/rheo.toml` (`[packages.rookery] path = "../../packages"`, `version = "0.7.0"`, `content_dir = "content"`, `_lib/**` excluded from the spine).
- Delete `packages/bibtex/0.2.2/demo/`. Its readme section starting around line 263 (`rheo compile demo/rheo`, describing `demo/rheo/references.bib`'s five entries, `index.typ`'s `all()` sweep and `entry.typ`'s hand-claimed entry) needs rewriting to point at `examples/research`. Find it with `rg -n 'demo/rheo' packages/bibtex/0.2.2`.
- CI: add a step to both `.tangled/workflows/check.yml` and `check-nixery.yml` next to the `all-packages example compiles` step (`cd examples/research && just build`). It must come after the search and slipshow build steps, because `search` and `slipshow` need their `dist/`. Root `example/readme.md` makes the same point.

**Source of truth.**
- Corpus material: `packages/bibtex/0.2.2/demo/rheo/` (references.bib, content/index.typ with the `all()` sweep, content/entry.typ claiming one entry by hand). From slipshow, the checked fixtures now in `packages/slipshow/0.2.3/test/` (`mixed`, `search-order`, `backgrounds`) show the deck forms worth reusing: a mixed `#idea`/`#slip` deck and a deck ordered by an `@rookery/search` query.
- The root `example/content/_lib/` shows the prelude/hub pattern for importing several packages and applying one `rookery` show rule, and `beds.typ`/`soil.typ` show bibtex citations in notes.
- `just check-versions` checks every project under `examples/` as a consumer (via `scripts/versions.py`'s `consumers()`). All pins must load exactly one core, so pin each package's newest in-tree version.

**Context.** Bird `rookery-create-examples-with-the-rfd-example-6ca4ff98` creates `examples/` with `rfd`, and bird `rookery-move-slipshow-demo-and-fixtures-into-6444be26` moves slipshow's fixtures to `test/`. Both come before this one. The project builds against the checkout through `path`, so `search` and `slipshow` must be built (`just build` in each newest version dir) before `just build` here works locally.

**Open decisions.**
- What the corpus is about: invented (like Elderfield), or real readings (e.g. a few classic computing papers). Real ones read better, but the bib data is yours to pick.
- Whether to include `timeline` for dated reading notes, or keep strictly to the four packages.
- How heavy `check.sh` should be: a few presence checks (search index has N rows, the deck page has slips, a citation note page exists), or more.

**Done when.** `cd examples/research && just build` passes, including `check.sh`. `just check-versions` passes. `test -d packages/bibtex/0.2.2/demo` fails. The new CI step is in both workflow files.

## Decision

Decided 2026-12-27:
- Corpus: real readings on one theme, **hypertext and tools for thought**. It suits a notes-and-links package set, and the deck can present the lineage. These six go in `examples/research/content/references.bib`, with the citation keys shown. Check each DOI resolves (`curl -sI https://doi.org/<doi>`) before using it. If one doesn't, drop the `doi` field rather than guessing.
  - `bush1945` — Vannevar Bush, "As We May Think", *The Atlantic Monthly* 176(1):101–108, July 1945. No DOI; use `url = {https://www.theatlantic.com/magazine/archive/1945/07/as-we-may-think/303881/}`.
  - `licklider1960` — J. C. R. Licklider, "Man-Computer Symbiosis", *IRE Transactions on Human Factors in Electronics* HFE-1(1):4–11, March 1960, doi 10.1109/THFE2.1960.4503259.
  - `engelbart1962` — Douglas C. Engelbart, *Augmenting Human Intellect: A Conceptual Framework*, Summary Report AFOSR-3223, Stanford Research Institute, October 1962 (`@techreport`).
  - `nelson1965` — T. H. Nelson, "Complex Information Processing: A File Structure for the Complex, the Changing and the Indeterminate", *Proceedings of the 1965 20th National Conference* (ACM '65), 84–100, doi 10.1145/800197.806036 (`@inproceedings`).
  - `kay1977` — Alan Kay and Adele Goldberg, "Personal Dynamic Media", *Computer* 10(3):31–41, March 1977, doi 10.1109/C-M.1977.217672.
  - `bernerslee1989` — Tim Berners-Lee, *Information Management: A Proposal*, CERN, March 1989 (`@techreport` or `@misc`, `url = {https://www.w3.org/History/1989/proposal.html}`).
  Minted reading notes come from the `.bib` sweep. Write two or three ideas that cite several of them, for example "the trail" (Bush, Nelson), "augmentation rather than automation" (Licklider, Engelbart, Kay), and "links without a centre" (Nelson, Berners-Lee). The deck presents the chronological lineage, picked by a tag or a search query. Each note and idea needs only a short paragraph. The example demonstrates the packages, not scholarship.
- Packages: only core + bibtex + search + slipshow. No timeline.
- check.sh: a few presence checks: the search index row count, the deck page has slips, a citation note page exists.