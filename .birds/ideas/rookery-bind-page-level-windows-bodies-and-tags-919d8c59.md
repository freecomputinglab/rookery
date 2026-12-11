---
id: rookery-bind-page-level-windows-bodies-and-tags-919d8c59
short-id: '919'
title: Bind page-level windows' bodies and tags
priority: 3
labels:
- incremental-compile
deps:
- blocked-by:rookery-build-ligament-records-once-per-compile-c23f2ce5
closed: true
---
Binds a page's own windows to the bodies they transclude and the tags they select, so a narrowed `rheo watch` rebuild recompiles a page whose top-level `#window` shows a note that was reworded, or that a note joined by gaining a tag.

Touches: core/0.1.1/.marrow.typ, core/0.1.1/src/outline.typ

## Background

rheo (`/home/lox/code/_fcl/rheo`) can recompile only the edited vertebrae under `rheo watch` (`[watch] narrow = true`). It works from LIGAMENTS (rheo's `docs/contract.md`, "Ligaments"): each vertebra ATTACHES keys with values and BINDS keys; when an attached value changes, every vertebra binding that key recompiles. `@rookery/core` attaches per note `idea:<id>` (the record minus its body), `ideas` (the same, under one aggregate key), `idea-body:<id>`, `tag:<t>` (membership) and `backlinks:<x>`, in `_idea-ligaments` (`core/0.1.1/src/state.typ`). Package code is under hidden, git-ignored directories: always search with `rg --hidden --no-ignore`.

A `#window` written INSIDE a note is already fully bound: `_idea-ligaments` binds `idea:<x>` AND `idea-body:<x>` for every outbound target in `rec.links`, and `tag:<t>` for every tag selector in `rec.tag-links`.

A `#window` (or link/ref) written directly in a vertebra's prose, OUTSIDE any note, is handled by the PAGE BACKLINKS loop of `core/0.1.1/.marrow.typ`, and it binds only `idea:<target>`:

```
rg --hidden --no-ignore -n '_bind\(_LIG-IDEA \+ target, page: handle\)' core/0.1.1/.marrow.typ
```

One hit, line 239 as of filing, inside `for (handle, targets) in _page-links() {`. So:
1. a page-level `#window("x")` does not recompile when only `x`'s prose changes (no `idea-body:x` bind);
2. a page-level `#window(tagged: "t")` does not recompile when a new note gains tag `t`: `_page-links()` (`core/0.1.1/src/outline.typ`, `rg --hidden --no-ignore -n '#let _page-links\(' core/0.1.1/src/outline.typ`, one hit) resolves the selector to the ids matching NOW and drops the tag, so no `tag:t` bind is ever emitted for it.

Over-binding is safe (an unneeded recompile); under-binding is a stale page. The note-level code already over-binds `idea-body:` for plain links because a link and a transclusion cannot be told apart cheaply; do the same here.

## Steps

1. In `.marrow.typ`'s PAGE loop, beside the existing `_bind(_LIG-IDEA + target, page: handle)`, also emit `_bind(_LIG-IDEA-BODY + target, page: handle)`. `_LIG-IDEA-BODY` is already imported on the `#import "@rookery/core:0.1.1": ...` line near the top of `.marrow.typ`.
2. In `outline.typ`, add `_page-tag-selectors()` directly after `_page-links`. It walks the same `query(<rookery-window-mark>)` that `_page-links` walks (find `for el in query(<rookery-window-mark>)` inside `_page-links`), resolves each marker's handle the same way (`state("rheo-handle").at(el.location())`, skipping a non-string handle or one failing `_is-vertebra`), and returns a dictionary `handle -> array of (tagged: <value>, filtered: <bool>)` for every marker whose value carries a non-`none` `tagged`. Unlike `_page-links`, do NOT skip `backlink: false` markers: those still render the notes they select, so binding them is correct.
3. In `.marrow.typ`, after the PAGE loop, add a loop over `_page-tag-selectors()`: for a selector with `filtered: true`, bind `_LIG-IDEAS` on that handle (the filter is a predicate nobody can inspect, so the aggregate stands in for it); otherwise bind `_LIG-TAG + t` for each `t` in `_norm-tags(sel.tagged).keys()`. Add `_LIG-TAG`, `_LIG-IDEAS`, `_norm-tags` and `_page-tag-selectors` to `.marrow.typ`'s import line if they are not already on it (check with `rg --hidden --no-ignore -n '^#import "@rookery/core' core/0.1.1/.marrow.typ`).
4. These binds are emitted at bundle root with an explicit `page:`, which is how the existing PAGE loop does it. Do NOT move them into the vertebra's own flow: the comment above the existing bind records that an in-flow bind there measured a convergence failure.
5. Keep comments to one or two lines. Never mention the tracker (no "bird", ids or titles) in code.

## Non-goals

- Do not change `_page-links()`'s return value or the backlinks it computes.
- Do not touch `_idea-ligaments` or the note-level loops.
- Do not change which keys are attached.

## VERIFY

1. From `core/0.1.1`: `just test` prints `units OK`.
2. From `core/0.1.1/demo/rheo`: `just check`. It FAILS on the nest before this change too (footnote citation marker, three `.idea-page-refs` hat-clearance lines, a Knuth count). Pass means the same failure lines and no new ones; compare against the same command run in `/home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1/demo/rheo`.
3. `rg --hidden --no-ignore -n '_LIG-IDEA-BODY \+ target, page: handle' core/0.1.1/.marrow.typ` has one hit.
4. Orchestrator (not the worker): the waterline full-build gate. Copy `/home/lox/code/waterline/rookery` to `/tmp` without `build/`, point `[packages.rookery]` at the flight with `path =` (deleting `branch = "dev"`), compile `--html --input today=<date> --iterations`: exit 0, the same page count and 5 iterations as `dev` on the same tree, and byte-identical HTML.