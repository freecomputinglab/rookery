---
id: rookery-decide-course-identity-across-registrar-bb3a2adf
short-id: bb
title: Decide course identity across registrar changes
created-at: 2026-12-23T17:57:28+01:00
priority: 2
labels:
- feat-courses-import
- human
deps: []
closed: true
closed-at: 2026-12-24T10:29:56+01:00
---
## Question

When a registrar changes what identifies a section between two importer runs, should the importer update the existing course file, or write a new one? Today it writes a new file and leaves the old one behind, with the owner's weeks and assignments still in it. This bird asks for that decision; the code change follows from the answer.

## How a course file is identified today

All code is under `courses/import/crates/record/src/`.

- **The registrar key.** `CourseRecord::from_detail` in `file.rs` sets `data.registrarKey` to the registrar's own id for the section. For FOSE registrars such as NYU that is `crn:<CRN>` (`crates/fose/src/parse.rs`, `format!("crn:{}", r.crn)`). The NYU fixture has `"crn":"2912"`, so its key is `crn:2912`.
- **The file name.** The idea `name` is `slugify("<school>-<term>-<code>-<section>")`, for example `nyu-1268-econ-ub-2-001`. `Store::path_for` in `store.rs` builds `<root>/<school>/<termCode>/<name>.json` from it.
- **The idea `name` is the course's rookery identity.** It sets the course's page href, and an owner's Typst file loads the JSON by path: `#course(json("courses/nyu/1268/econ-ub-2-001.json"))[notes]`. The fledgling UUID `id` was dropped on purpose (see the courses package bird), so nothing else is stable.
- **Saving.** `Store::save` first calls `Store::resolve`. That starts at `path_for`. If the file there has the same `registrarKey`, or none, the save merges into it. Registrar fields are replaced. `weeks`, `assignments` and `created` are kept. `updatedAt` moves only when registrar content changed. If the file there has a *different* key, `resolve` tries `<name>-2.json`, `-3`, … and takes the first that is free or has the same key. That suffixing exists so that two genuinely different sections that slugify alike do not overwrite each other.
- **No index.** The importer never looks a course up by key across the store. It only checks the one path computed from the current code and section.

## The cases

1. **The key changes, the code and section do not.** The registrar reissues the CRN for the same section. `path_for` hits the old file, its key differs, and `resolve` writes `econ-ub-2-001-2.json`. Result: two courses on the site, and the owner's weeks and assignments stay in the old file. The owner's Typst file still loads the old JSON, which stops refreshing.
2. **The code or section changes, the key does not.** Section `001` is renumbered `002`, or the course code is re-coded. `path_for` points somewhere new, so a fresh file is written there. The old file is orphaned the same way. Nothing notices that the key already lives in another file.
3. **Two different sections slugify alike** (different keys, same name). This gets `-2`, which is correct and should stay.
4. **A section disappears.** It is dropped from the registrar. Fledgling's scrape marks a dropped key's file `withdrawnAt` (`fledgling/crates/scrape/tests/scrape.rs`, `dropped_key_is_withdrawn_and_restored`). The robots-gated scrape bird ports that behaviour. In case 1 the old file would therefore end up withdrawn and the new one live.

## How fledgling handled it

Read-only reference: `/home/lox/code/_other/fledgling/crates/store/src/store.rs` and `docs/course-format.md`.

- Every record gets a UUIDv7 `id` on first write, and that `id` never changes. "Files keep their names and their places": after the first write, a change of `courseCode`, `name` or `termCode` neither moves nor duplicates the file.
- An in-memory `Index` maps `by_id` and `by_key` to paths. The key there is the tuple `(school, termCode, registrarKey)`, built by `fn registrar_key`. `fn resolve` looks up by id, then by key, and only then falls back to a fresh slug path with `-N` suffixing.
- So fledgling handled case 2, because the key was found wherever its file lived. It did not handle case 1 either: a new key is a new record.

## Options

- **A. Key change means a new section (keep today's behaviour, document it).** Cases 1 and 2 both give a new file. The old one is withdrawn by scrape once its key disappears. The owner moves weeks and assignments by hand and repoints their Typst file. Cheapest, and the most honest about the registrar being the authority.
- **B. Port fledgling's key index.** Build `(school, termCode, registrarKey) → path` by scanning the store's JSON files once per run, and have `resolve` look up by key before `path_for`. Files then never move after their first write, and case 2 merges into the existing file. Case 1 still behaves as in A. The idea `name` becomes "the slug at first write", which may stop matching the current code or section.
- **C. B, plus a stable rookery id.** Bring back a write-once id in `data`, as fledgling's `id` was. A hand edit or a key change can then be reconciled by id. This only helps if something supplies the mapping (an operator command such as `relink <old> <new>`), because nothing tells the importer two CRNs are the same section.
- **D. Heuristic merge for case 1.** Same school, term, code and section, with a different key, while the old key is absent from this run's results: treat it as the same section and rewrite the key. This automates case 1, but it can merge two sections that really are different (a cancelled 001 and a new 001), and that loses nothing visible until the owner notices.

## Decide

- Which option: A, B, C or D. B is the smallest change that fixes a real case. A is the floor.
- Under B or C, can the idea `name` (and so the href) drift from the course code after a renumbering? Or should a renumbering move the file and leave a redirect?
- Is CRN reissue within a term (case 1) common enough at NYU, or the schools you care about, to be worth more than A? This is an empirical question about the registrars, not about the code.
- Should withdrawing a section (scrape marks a dropped key `withdrawnAt`, via `Store::write_to` in `courses/import/crates/record/src/store.rs`) also move `data.updatedAt`, so the course shows as changed in feeds? Today it does not.

## Then

File the implementation bird for the chosen option against `courses/import/crates/record/src/store.rs` (and `file.rs` for C), and give it a test for each case above. Its test for case 3 must keep the existing `colliding_sections_get_separate_files` passing.
## Decided (2026-12-24)

Option B, a key index over `(school, termCode, registrarKey)`, looked up before the computed path. A file's name is fixed at first write and may drift from a later code or section; no redirects. A reissued CRN still makes a new file. Withdrawing a dropped section moves `updatedAt`. Bird "Importer finds a course by registrar key".
