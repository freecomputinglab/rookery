---
id: rookery-root-justfile-comment-describes-the-25f67e15
short-id: 25f
title: Root Justfile comment describes the present
created-at: 2026-12-24T12:26:34+01:00
priority: 0
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-24T12:28:37+01:00
---
Root `Justfile` line ~35 says "unlike the `rg` this recipe used to be written with", which is history, against CLAUDE.md's comment style.

Touches: Justfile

1. Reword the comment to state only why the recipe is written as it is now.

VERIFY: `just --list` parses; `bd status <id>`.
Also: the root `.gitignore` comment above `.beads/**` narrates history ("Tracking the export was tried here ... and reverted"). Touches: .gitignore too. Reword it to state only why `.beads/` is untracked now.
