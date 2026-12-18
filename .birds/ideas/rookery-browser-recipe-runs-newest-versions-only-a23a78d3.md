---
id: rookery-browser-recipe-runs-newest-versions-only-a23a78d3
short-id: a23
title: Browser recipe runs newest versions only
created-at: 2026-12-18T11:14:24+01:00
priority: 3
labels:
- fix-browser-harness-hang
- austringer
deps:
- blocked-by:rookery-link-cache-recipe-for-the-typst-dd230dc0
closed: true
closed-at: 2026-12-18T11:22:06+01:00
---
## Problem

The root `just browser` recipe runs every browser suite in the tree, every version included. Its loop is `for f in */*/test/browser/*.mjs; do` (`rg -n -F 'for f in */*/test/browser/*.mjs; do' Justfile`, one hit, in the `browser:` recipe). Now that `pinboard`, `search`, `slipshow` and `todos` each have both `0.2.0` and `0.2.1`, it runs the frozen `0.2.0` suites as well. Those need their own demo builds, which nobody keeps fresh. The operator's first run stopped at once:

```
==> pinboard/0.2.0/test/browser/board.mjs
browser: …/pinboard/0.2.0/demo/rheo/build/html/index.html is missing — run cd pinboard/0.2.0 && just check first
```

Only each package's NEWEST version is worked on. CI already picks the newest version dir per package for everything else (`.tangled/workflows/check.yml` writes `<PKG>_DIR` to `.ci-env`).

## Steps

1. In the `browser:` recipe of the root `Justfile`, replace the glob loop so that it runs only the suites under each package's newest version dir. Pick the newest with `sort -V`, which handles 0.2.10 vs 0.2.9 correctly:

   ```bash
   for pkg in */; do
       pkg="${pkg%/}"
       newest=$(ls -d "$pkg"/[0-9]*/ 2>/dev/null | sed 's#/$##' | sort -V | tail -n 1)
       [ -n "$newest" ] || continue
       for f in "$newest"/test/browser/*.mjs; do
           echo "==> $f"
           node "$f"
           found=1
       done
   done
   ```

   Keep `set -euo pipefail`, `shopt -s nullglob`, `found=0` and the closing "no suites yet" check as they are.
2. Update the recipe's comment by one sentence: it runs the suites of each package's newest version, as CI checks only the newest.

## Non-goals

- Do not touch any suite, `harness.mjs`, or the `0.2.0` dirs.

## VERIFY

```bash
just --show browser                                     # shows the newest-only loop
bash -c 'shopt -s nullglob; for pkg in */; do pkg="${pkg%/}"; n=$(ls -d "$pkg"/[0-9]*/ 2>/dev/null | sed "s#/\$##" | sort -V | tail -n 1); [ -n "$n" ] && ls "$n"/test/browser/*.mjs 2>/dev/null; done'
# expect exactly the 0.2.1 suites: pinboard/0.2.1 board, search/0.2.1 bar/modal/rehydrate, slipshow/0.2.1 deck, todos/0.2.1 graph — and no 0.2.0 path
```

Running the suites themselves is not part of VERIFY: they need built demos and a working browser.

Touches: Justfile