---
id: rookery-core-test-temp-directory-exists-only-ceecded3
short-id: ceec
title: Core test temp directory exists only while test runs
created-at: 2026-12-24T12:28:58+01:00
priority: 1
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-24T14:36:13+01:00
---
`core/0.2.1/Justfile` sets `tmp := \`mktemp -d\`` at top level, so every `just` call in core (even `just --list`, and each root walk) creates a temp directory, and `rm -rf {{tmp}}` in the test recipe is skipped when a paged check fails, leaking it.

Touches: core/0.2.1/Justfile

1. Delete the global `tmp :=` line and its comment.
2. Move the three paged-* lines into a shebang recipe (e.g. `paged:` with `#!/usr/bin/env bash`, `set -euo pipefail`, `tmp=$(mktemp -d)`, `trap 'rm -rf "$tmp"' EXIT`) writing PDFs to `"$tmp"/paged-*.pdf`, and have `test` call it where the lines were.
3. Keep line 1-2 (`export XDG_CACHE_HOME ...`) as is.

VERIFY: `cd core/0.2.1 && just test` passes; `ls -d /tmp/tmp.* | wc -l` is unchanged by `just --list`; `bd status <id>`.