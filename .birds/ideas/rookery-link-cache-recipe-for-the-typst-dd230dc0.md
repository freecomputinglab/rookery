---
id: rookery-link-cache-recipe-for-the-typst-dd230dc0
short-id: dd
title: link-cache recipe for the typst namespace
created-at: 2026-12-18T11:08:41+01:00
priority: 3
labels:
- feat-link-cache
- austringer
deps: []
closed: true
closed-at: 2026-12-18T11:19:21+01:00
---
## Problem

Package tests and demos import `@rookery/<pkg>:<version>` by spec. Typst resolves those from `~/.cache/typst/packages/rookery/`, and nothing in the repo sets that up. On the operator's machine that directory currently holds only dangling `0.1.0` symlinks into a checkout that no longer exists. So `search/0.2.1`'s `just test` fails with "package not found @rookery/core:0.2.0" (it compiles `test/units.typ`, whose `src/` imports core by spec). The same goes for `parity.mjs` and for the unit tests of bibtex, cfps, meetings, slipshow and todos.

`CLAUDE.md` ("Local development against a live rheo project") documents a manual per-package `ln -s`. CI does something simpler that always matches the tree. Its step "Resolve the @rookery namespace from this checkout" (`.tangled/workflows/check.yml`, `rg -n -F 'ln -s "$PWD" "$cache/rookery"' .tangled`) links the WHOLE checkout as the `rookery` namespace, so every `<pkg>/<version>` dir resolves. The comments around that step explain why linking a single package into an existing directory goes wrong: `ln -sfn` writes a nested link instead.

## Steps

1. Add a recipe to the root `Justfile`, placed after the `browser` recipe, with a comment of 2–4 lines in the file's style:

   ```just
   # Points Typst's `@rookery` namespace at this checkout, as CI does, so every
   # `<pkg>/<version>` here resolves by spec. Refuses to replace a real directory
   # that holds anything but dangling links; move it aside first.
   link-cache:
       #!/usr/bin/env bash
       set -euo pipefail
       cache="${XDG_CACHE_HOME:-$HOME/.cache}/typst/packages"
       target="$cache/rookery"
       mkdir -p "$cache"
       if [ -L "$target" ]; then
           rm "$target"
       elif [ -d "$target" ]; then
           if find "$target" -mindepth 1 \( -type f -o \( -type l -exec test -e {} \; \) \) -print -quit | grep -q .; then
               echo "link-cache: $target holds real packages or live links; move it aside first" >&2
               exit 1
           fi
           rm -rf "$target"
       fi
       ln -s "$PWD" "$target"
       echo "link-cache: $target -> $PWD"
   ```

2. In `CLAUDE.md`'s "Local development against a live rheo project" section, add one sentence before the manual recipe saying that `just link-cache` links the whole checkout, as CI does, and that it is the usual way to set this up. Keep the manual per-package recipe, which is still right for linking a single package from a different checkout.

## Non-goals

- Do not RUN `just link-cache` against the real `~/.cache`. It changes machine state, and that is the operator's call. Test it under a temporary `XDG_CACHE_HOME` instead (VERIFY).
- Do not change CI.

## VERIFY

```bash
t=$(mktemp -d)
XDG_CACHE_HOME=$t just link-cache && test "$(readlink $t/typst/packages/rookery)" = "$PWD" && echo linked
mkdir -p $t/typst/packages/rookery2 && rm $t/typst/packages/rookery && mkdir -p $t/typst/packages/rookery/core && ln -s /nonexistent $t/typst/packages/rookery/core/0.1.0
XDG_CACHE_HOME=$t just link-cache && echo replaced-dangling
rm $t/typst/packages/rookery && mkdir -p $t/typst/packages/rookery/x && touch $t/typst/packages/rookery/x/f
XDG_CACHE_HOME=$t just link-cache; echo "exit=$? (expect 1)"
rm -rf $t
```

Touches: Justfile, CLAUDE.md