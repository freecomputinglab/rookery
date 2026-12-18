---
id: rookery-cut-0-2-1-for-the-rehydrate-fixes-8c6d1ed8
short-id: 8c
title: Cut 0.2.1 for the rehydrate fixes
created-at: 2026-12-18T10:47:01+01:00
priority: 4
labels:
- fix-search-rehydrate-wiring
- release-0-2-1
deps:
- blocked-by:rookery-module-local-rehydrate-wiring-elsewhere-6336cbc9
closed: true
closed-at: 2026-12-18T10:59:55+01:00
---
## Problem

Every rookery package at 0.2.0 is already released. Each `<name>-0.2.0` tarball is published at `https://releases.ohrg.org/tangled/fcl.ohrg.org/rookery/<name>-0.2.0/<name>-0.2.0.tar.gz` (all return HTTP 200). The release script skips a version that is already in the bucket, so an edit to a `<pkg>/0.2.0/` directory can never be published. The root `Justfile` comment above `bump` says the same thing: "an edit to an already-released directory can never be published again".

Two fixes were nevertheless made in place in released directories. Both stop a stale rehydrate pass from surviving rheo's live-reload morph.

- **`search/0.2.0/`**: `src/search.js` and `src/panel.js` gained a module-local `passes` WeakMap in their `wiring` helper, and a new browser suite `test/browser/rehydrate.mjs` was added.
- **`slipshow/0.2.0/src/slipshow.js`, `todos/0.2.0/src/todo-search.js`, `pinboard/0.2.0/src/pinboard.js`**: the same `wiring` change.

This bird ships those fixes as **0.2.1** patch releases and puts every `0.2.0` directory's `src/` back exactly as released.

## Facts already established (do not re-derive)

- For search, slipshow, todos and pinboard, the `src/` in each released tarball is byte-identical to what `<pkg>/0.2.0/src/` held before the fixes. Restoring `src/` from the tarball is therefore exact. `typst.toml` is NOT identical: it was edited on purpose after release, and the fixes never touched it. Leave every `0.2.0/typst.toml` alone.
- `just bump PKG OLD NEW` (implemented in `scripts/versions.py`) copies `PKG/OLD` to `PKG/NEW` and cascades through dependents. Running it once per package produces double cuts. This was rehearsed: bumping search cascades to `todos 0.2.1` and `cfps 0.2.1`, and then bumping slipshow cascades again to `todos 0.2.2` and `cfps 0.2.2`. The script has no flag to prevent this; its only flag is `--dry-run`. The plan below therefore uses the script for search and pinboard and cuts slipshow by hand. That rehearsal ended with `check-versions (policy) OK across 9 packages` and exactly these new directories: `search/0.2.1`, `todos/0.2.1`, `cfps/0.2.1`, `slipshow/0.2.1`, `pinboard/0.2.1`.
- CI picks the newest version directory of each package by itself. `.tangled/workflows/` needs no change.

## Steps

Run everything from the flight root, inside the repo's devShell (`direnv exec /home/lox/code/_tangled/fcl.ohrg.org/rookery <cmd>` if `just` is not on PATH).

1. **Precondition.** Confirm that all four fixes are present in the 0.2.0 sources before copying anything:

   ```bash
   rg -l 'const (passes|wirings) = new WeakMap' search/0.2.0/src slipshow/0.2.0/src todos/0.2.0/src pinboard/0.2.0/src
   ```

   This must list 5 files: `search.js`, `panel.js`, `slipshow.js`, `todo-search.js` and `pinboard.js`. In `todo-search.js` the registry is named `wirings`, because that file already exports a function called `passes`. If any is missing, STOP and report. Do not write the fix yourself.

2. **Cut search and pinboard with the script:**

   ```bash
   python3 scripts/versions.py bump search 0.2.0 0.2.1     # plan: search, todos, cfps -> 0.2.1
   python3 scripts/versions.py bump pinboard 0.2.0 0.2.1   # plan: pinboard -> 0.2.1
   ```

3. **Cut slipshow by hand** (do NOT run `bump` for slipshow):

   ```bash
   cp -r slipshow/0.2.0 slipshow/0.2.1
   sed -i 's/^version = "0.2.0"/version = "0.2.1"/' slipshow/0.2.1/typst.toml
   rg -l '@rookery/slipshow:0\.2\.0' slipshow/0.2.1 todos/0.2.1 | xargs sed -i 's#@rookery/slipshow:0\.2\.0#@rookery/slipshow:0.2.1#g'
   ```

   The last command repins slipshow's own readme and examples, plus `todos/0.2.1/src/deck.typ` and `todos/0.2.1/readme.md`. If `cp` created `slipshow/0.2.1/dist` or `node_modules`, that is fine: both are gitignored.

4. **Restore the released `0.2.0` sources** from the tarballs. This replaces `src/` only:

   ```bash
   tmp=$(mktemp -d)
   for p in search slipshow todos pinboard; do
     mkdir -p "$tmp/$p"
     curl -sfL "https://releases.ohrg.org/tangled/fcl.ohrg.org/rookery/$p-0.2.0/$p-0.2.0.tar.gz" | tar xz -C "$tmp/$p"
     rm -rf "$p/0.2.0/src" && cp -r "$tmp/$p/src" "$p/0.2.0/src"
   done
   rm search/0.2.0/test/browser/rehydrate.mjs
   ```

   `rehydrate.mjs` stays in `search/0.2.1/test/browser/`, which step 2 copied it into.

5. **Repin `example/` and `site/` to 0.2.1** for the five cut packages only:

   ```bash
   rg -l '@rookery/(search|todos|cfps|slipshow|pinboard):0\.2\.0' example site \
     | xargs sed -i -E 's#@rookery/(search|todos|cfps|slipshow|pinboard):0\.2\.0#@rookery/\1:0.2.1#g'
   ```

   Pins of `core`, `timeline`, `meetings` and `bibtex` stay at 0.2.0, because those packages did not change.

6. **`CLAUDE.md`**: find the line with `rg -n -F 'every package is at 0.2.0' CLAUDE.md` (one hit, in the "Versioning" section). Replace that sentence with: `The first Tangled release put every package at 0.2.0; search, slipshow, pinboard, todos and cfps have 0.2.1 patch releases.`

## Non-goals

- Do not push tags and do not publish anything. Tagging is the operator's job.
- Do not edit any `0.2.0/typst.toml`, any `0.2.0` directory outside `src/` (except deleting `search/0.2.0/test/browser/rehydrate.mjs`), `core`, `timeline`, `meetings`, `bibtex`, or `.tangled/`.
- Do not create any `0.2.2` directory. If one appears, you ran `bump` for slipshow: delete everything this bird created and start again.
- Do not touch bower (`~/code/_fcl/bower`). It is a separate repo with its own bird.

## VERIFY

```bash
just check-versions                                    # passes
ls -d */0.2.1 | sort                                   # exactly cfps pinboard search slipshow todos
for p in search slipshow todos pinboard; do t=$(mktemp -d); curl -sfL "https://releases.ohrg.org/tangled/fcl.ohrg.org/rookery/$p-0.2.0/$p-0.2.0.tar.gz" | tar xz -C $t; diff -r $t/src $p/0.2.0/src && echo "$p 0.2.0 src == release"; done
rg -l 'const (passes|wirings) = new WeakMap' */0.2.1/src | wc -l  # 5
(cd example && just build) && rm -rf example/build      # exits 0
(cd site && just build)                                  # exits 0; remove any output dir it creates if it is not gitignored
```

## Human follow-up (not VERIFY)

After landing, push the tags `search-0.2.1`, `slipshow-0.2.1`, `pinboard-0.2.1`, `todos-0.2.1` and `cfps-0.2.1`. Then check that each `https://releases.ohrg.org/tangled/fcl.ohrg.org/rookery/<tag>/<tag>.tar.gz` returns 200.

Touches: search/0.2.0/src/**, search/0.2.0/test/browser/rehydrate.mjs, slipshow/0.2.0/src/**, todos/0.2.0/src/**, pinboard/0.2.0/src/**, search/0.2.1/**, todos/0.2.1/**, cfps/0.2.1/**, slipshow/0.2.1/**, pinboard/0.2.1/**, example/content/**, site/content/**, CLAUDE.md