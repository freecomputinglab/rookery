---
id: rookery-refuse-link-cache-from-a-flight-c8ed6cd7
short-id: c8
title: Refuse link-cache from a flight
created-at: 2026-12-18T11:21:03+01:00
priority: 2
labels:
- feat-link-cache
- austringer
deps:
- blocked-by:rookery-browser-recipe-runs-newest-versions-only-a23a78d3
closed: true
closed-at: 2026-12-18T11:22:51+01:00
---
## Problem

The root `Justfile`'s `link-cache` recipe (`rg -n '^link-cache:' Justfile`) ends with `ln -s "$PWD" "$target"`. `just` runs a recipe from the Justfile's own directory, so `$PWD` is whichever checkout ran it. Run from a birds flight (a path containing `/.birds/workspaces/`), it points Typst's whole `@rookery` namespace at that flight. The flight directory is deleted when the flight alights, which leaves the link dangling and every `@rookery/...` import failing with "package not found" until someone re-runs the recipe from the main checkout.

## Steps

1. In `link-cache`, before anything touches `$target` (directly after `set -euo pipefail`), refuse to run from a flight:

   ```bash
   case "$PWD" in
       */.birds/workspaces/*)
           echo "link-cache: run this from the main checkout, not a birds flight ($PWD is deleted when the flight lands)" >&2
           exit 1
           ;;
   esac
   ```

2. Add one sentence to the recipe's comment above `link-cache:`: it refuses to run from a birds flight, whose directory does not outlive the flight.
3. Change nothing else in the recipe or the Justfile.

## VERIFY

Use a throwaway cache so the real `~/.cache` is not touched:

```bash
XDG_CACHE_HOME=$(mktemp -d) just link-cache; echo "exit=$?"   # from inside the flight path: refusal message, exit=1, no rookery link created
just --show link-cache | rg -n 'birds/workspaces'               # one hit
```

Touches: Justfile