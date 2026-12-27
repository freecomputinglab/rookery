---
id: rookery-add-examples-teaching-retire-example-da140f06
short-id: da1
title: Add examples/teaching, retire example/
created-at: 2026-12-27T10:40:22+01:00
priority: 2
labels:
- refactor-examples
- human
deps:
- blocked-by:rookery-add-examples-project-53783295
closed: true
closed-at: 2026-12-27T16:25:31+01:00
---
The root `example/` (the "Elderfield Community Garden") is the last example outside `examples/`. It's also the wrong kind of example: it imports all ten packages at once, so it shows they can coexist but not which combinations are worth reaching for. Once `examples/research` and `examples/project` exist, most of it is duplicated. What's left without a home is the teaching and calendar side (courses, meetings and their feeds), plus one real check: `example/check.sh` asserts that the meetings Atom feed resolves attendee names (`build/html/tags/meeting.xml` has "Meeting with Ines Calder" and never an empty "Meeting with ,").

## Solution

`examples/teaching/` is a rheo project using **core + courses + events + timeline + bibtex**: a course or two with sections (imported-registrar shape), meetings and other dated events, an upcoming view, and a readings list from a `.bib`. Its Atom feeds and calendars carry over from the garden. The meeting-feed assertion moves into its `check.sh`. The root `example/` is deleted, and the `all-packages example compiles` CI step becomes `teaching example compiles` (`cd examples/teaching && just build`). Every mention of the root example in docs and scripts is gone.

## Method

**Where.**
- New `examples/teaching/{rheo.toml,Justfile,check.sh,readme.md,content/…}`, `rheo.toml` shaped like `examples/rfd/rheo.toml` (`path = "../../packages"`).
- Delete `example/`.
- CI: in both `.tangled/workflows/check.yml` and `check-nixery.yml`, find `rg -n 'cd example && just build|all-packages example' .tangled/workflows`. Rename the step and retarget it. The comment above it ("Every package together, in one project: the example a reader copies.") needs rewriting.
- `scripts/versions.py`: `consumers()` (added by bird `rookery-create-examples-with-the-rfd-example-6ca4ff98`) includes `"example"` only while that dir exists. Drop that branch.
- `CLAUDE.md` and `README.md`: `rg -n '\bexample/' CLAUDE.md README.md docs` for leftovers. `CLAUDE.md`'s intro could also gain a sentence naming `examples/` and its four projects.

**Source of truth.**
- `example/content/courses.typ` and `example/content/courses/`, `meetings.typ`, `history.typ`, and `_lib/` (hub, prelude, `template.typ` reading `../references.bib`).
- `example/check.sh`: the two-assertion meeting-feed check to port.
- `example/readme.md`: the feed and calendar list (kinds/event.xml, calendars/event.ics, tags/meeting.xml, calendars/meeting.ics, kinds/course.xml) worth keeping in the new readme.
- Package readmes: `packages/courses/0.1.1/readme.md`, `packages/events/0.1.1/readme.md`. A parked bird, "Readings move to bibtex" (`73d`), is relevant if readings are part of a course.

**Context.** `examples/research` and `examples/project` come first, so nothing the garden demonstrates is lost when it goes. `example/` also uses `@rheo/feeds`, which rheo resolves from releases.ohrg.org (the reason CI's rheo floor is 0.7.0). Keep that import wherever the feed check lives.

**Open decisions.**
- Whether `bibtex` belongs here (readings per course) or should stay only in `research`. That depends on where parked bird `73d` lands.
- Whether anything from the garden not covered by the three new examples (e.g. the cfp panel on the front page, the all-ten hub) is worth keeping. Checking for that is part of this bird.
- What to call the CI step, and whether to add a root `just examples` recipe that builds every `examples/*` except `rfd`.

**Done when.** `test -d example` fails. `cd examples/teaching && just build` passes, including the ported meeting-feed assertions. `just check-versions` passes. `rg -n 'cd example\b|\bexample/' .tangled scripts CLAUDE.md README.md` finds nothing stale.