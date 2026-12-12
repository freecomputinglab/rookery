---
id: rookery-release-0-2-0-02e6d741
short-id: '02'
title: release 0.2.0
created-at: 2026-12-11T11:36:40+01:00
priority: 4
labels:
- release-tangled
- human
deps: []
closed: true
closed-at: 2026-12-12T12:43:51+01:00
---
# Releases rookery 0.2.0 from Tangled

No rookery package is downloadable from the release host yet. Every package sits at `<pkg>/0.2.0/` in
`/home/lox/code/_tangled/fcl.ohrg.org/rookery`, and the tag-triggered `publish-packages` workflow is in place, but
no tag has been pushed. The release waits on rheo 0.7.0: readers, bower and waterline select rookery with
`[packages.rookery] releases = "fcl.ohrg.org/rookery"`, a shorthand only rheo 0.7.0 understands. The operator is
releasing rheo 0.7.0 separately.

## Solution

All nine packages at 0.2.0 are at
`https://releases.ohrg.org/tangled/fcl.ohrg.org/rookery/<name>-0.2.0/<name>-0.2.0.tar.gz`, each published by its own
pushed tag `<name>-0.2.0`.

## Method

**Before this:** rheo 0.7.0 is released, so `curl -sI https://releases.ohrg.org/tangled/fcl.ohrg.org/rheo/latest.txt`
names `v0.7.0` or later. `check` is green on rookery's `main`, on whichever engine `check.yml` uses by then (the
nixery trial `check-nixery.yml` may have replaced microvm). The spindle has the secrets `AWS_ACCESS_KEY_ID`,
`AWS_SECRET_ACCESS_KEY` and `R2_ENDPOINT`, and a manual `publish-packages` run builds all nine and uploads nothing.
That was confirmed on 2026-12-11.

**Actions:**
1. Pick the commit to release: the newest `main` commit with a green `check`. Every package's `typst.toml` should
   say `0.2.0`, and `just check-versions` should pass there.
2. Tag it, in `/home/lox/code/_tangled/fcl.ohrg.org/rookery`:
   `for p in core bibtex cfps meetings pinboard search slipshow timeline todos; do jj tag set $p-0.2.0 -r <commit>; done`.
3. Push the tags: `git push tangled --tags`. The only other local tag is `core-0.1.0`, which is already pushed.
4. Check that the nine `publish-packages` runs are green.
5. Check that each of the nine release URLs answers 200:
   `for p in core bibtex cfps meetings pinboard search slipshow timeline todos; do curl -s -o /dev/null -w "$p %{http_code}\n" https://releases.ohrg.org/tangled/fcl.ohrg.org/rookery/$p-0.2.0/$p-0.2.0.tar.gz; done`

**Then:** this unblocks bower's and waterline's "rookery 0.2.0 imports" birds and rookery's "site on rheo 0.7.0".

**Done when:** all nine URLs answer 200.