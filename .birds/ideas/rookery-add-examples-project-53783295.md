---
id: rookery-add-examples-project-53783295
short-id: '537'
title: Add examples/project
created-at: 2026-12-27T10:40:22+01:00
priority: 2
labels:
- refactor-examples
deps:
- blocked-by:rookery-add-examples-research-af57097a
closed: true
closed-at: 2026-12-27T16:12:52+01:00
---
There's no example of the "planning" side of rookery: todos with dependencies, calls for papers with deadlines, dated history, and a hand-arranged board. Today all of that only shows up inside the root `example/`'s everything-at-once garden site (`work.typ`, `calls.typ`, `history.typ`, `board.typ`), and slipshow's `dag` fixture, which presents a todo DAG as a deck. Someone running a research project or a lab, who wants to see these working together, has nothing focused to copy.

## Solution

`examples/project/` is a rheo project using **core + todos + timeline + cfps + pinboard + search**. It models a small project's planning space: a few epics and todos with dependencies (the DAG view, `#todo-table` with ready/blocked pills), a venue or two with calls and deadlines (cfps, which are todos, so they appear in the same tables), a dated timeline of what happened and what's upcoming, and a pinboard for arranging a subset of notes by hand. Optionally, a `todo-slipshow` deck walks the DAG. It has a `readme.md` with a page-by-page table, a `check.sh` with a few output assertions, a Justfile, and a CI step in both workflows.

## Method

**Where.** New `examples/project/{rheo.toml,Justfile,check.sh,readme.md,content/…}`, with `rheo.toml` copied in shape from `examples/rfd/rheo.toml` (`path = "../../packages"`). Add a CI step to both `.tangled/workflows/check.yml` and `check-nixery.yml` after the todos and pinboard build steps (`cd examples/project && just build`), next to the `examples/research` step added by bird `rookery-add-examples-research-af57097a`.

**Source of truth.**
- `example/content/work.typ` (todos, dependencies, `todo-slipshow` deck), `calls.typ` (a venue, two calls, the cfp panel), `history.typ` (`timeline-view`, `timeline-upcoming`), `board.typ` (pinboard over a tag's notes), and `index.typ` (`todo-table`). Together these are most of this example already. Lift them, then give them a coherent subject.
- `packages/slipshow/0.2.3/test/dag/` (after bird `rookery-move-slipshow-demo-and-fixtures-into-6444be26` moves it there) has the DAG-as-deck corpus, plus `open-only.typ` slicing a corpus.
- `packages/todos/0.2.3/readme.md` and `packages/cfps/0.2.3/readme.md` cover the public surface. Per `CLAUDE.md`, `cfps` imports `todos` because a cfp *is* a todo.

**Context.** Depends on `examples/research` landing first only because both add CI steps in the same spot. `todos`, `pinboard`, `search` and `slipshow` (if a deck is included) need their `dist/` built before a local `just build`. `just check-versions` treats this project as a consumer: one core across all pins.

**Open decisions.**
- Subject matter: a real-feeling research project (e.g. "writing a paper": experiments, drafts, a target venue's CFP) or a continuation of the invented garden.
- Whether to include `events` meetings here too, or leave meetings to `examples/teaching`.
- Whether the slipshow DAG deck belongs here (it pulls in slipshow as a seventh package) or stays only as slipshow's test fixture.

**Done when.** `cd examples/project && just build` passes, including `check.sh`. `just check-versions` passes. The CI step is in both workflow files.

## Decision

Decided 2026-12-27:
- Subject: a real-feeling project for writing a paper. It covers experiments, drafts, a target venue's CFP with its deadline, and a submission epic whose todos depend on each other. The paper's topic may echo `examples/research` (hypertext and tools for thought) so the two examples read as one world. bibtex is not part of this example.
- Meetings: include `@rookery/events` meetings, such as advisor meetings and a co-author sync, on the project's timeline. Pin events' newest in-tree version. `examples/teaching` (bird da1) still keeps its own meetings and the meeting-feed check, so don't move that check here.
- DAG deck: include a `todo-slipshow` deck that walks the submission DAG. todos already imports slipshow, so it is in the closure anyway.
- So the package set is core + todos + timeline + cfps + pinboard + search + events + slipshow. Every pin must load exactly one core (`just check-versions`). The CI step comes after the search, slipshow, pinboard and todos build steps, because each needs its `dist/`.