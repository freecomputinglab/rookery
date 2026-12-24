---
id: rookery-scratch-package-caches-are-pruned-once-d8c7db4a
short-id: d8c7
title: Scratch package caches are pruned once their checkout is gone
created-at: 2026-12-24T12:33:05+01:00
priority: 0
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-24T14:37:34+01:00
---
`scripts/scratch-cache.sh` keeps one directory per checkout under `${TMPDIR:-/tmp}/rookery-cache/<cksum>`, whose `typst/packages/rookery` links that checkout. A flight's checkout is deleted when it alights, so those directories accumulate with dangling links.

Touches: scripts/scratch-cache.sh

1. At the start of each run, for every `"$base"/*/typst/packages/rookery` link whose target no longer exists (`[ ! -e "$link" ]`), `rm -rf` that `<key>` directory. Skip the current checkout's key.

VERIFY: create a scratch cache from a temp checkout copy, delete the copy, run `scripts/scratch-cache.sh` from the repo; the stale `<key>` dir is gone. `cd core/0.2.1 && just test` passes. `bd status <id>`.