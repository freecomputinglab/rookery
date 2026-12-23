---
id: rookery-core-target-comment-drops-html-feature-a3606f64
short-id: a36
title: Core target comment drops html-feature claim
created-at: 2026-12-23T19:13:37+01:00
priority: 1
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-23T19:14:35+01:00
---
## Goal

The comment above `_rheo-ctx()` in `core/0.2.1/src/base.typ` (lines 6-7) says `std.target()` "REQUIRES `--features html`". That is false on typst 0.15.1: `#context std.target()` compiles without the flag and returns "paged". `courses/0.1.0/src/el.typ` relies on exactly that. Fix the comment so a reader does not wrap `target()` calls in needless guards.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Pure Typst; no build step.

## Steps

1. Read `core/0.2.1/src/base.typ` lines 1-25 (the `_rheo-ctx()` and `_target()` helpers).
2. Rewrite lines 6-7 to state only what holds: `std.target()` reports EPUB as "html", unlike rheo's context, and is used over a bare `target()` because that name is rheo-injected and bound in vertebra scope only. Drop the "REQUIRES `--features html`" clause. Follow the repo CLAUDE.md comment style.
3. Run `rg -n 'features html' core/0.2.1/src` and fix any other comment that makes the same claim about `target()` (not about `html.elem`, which really does need the flag).

## Touches

Touches: core/0.2.1/src/base.typ

## Done when

The claim is gone, `cd core/0.2.1 && just test` prints "units OK", and `printf '#context std.target()' > /tmp/t.typ && typst compile /tmp/t.typ /tmp/t.pdf` exits 0.