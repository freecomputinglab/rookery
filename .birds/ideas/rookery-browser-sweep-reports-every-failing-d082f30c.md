---
id: rookery-browser-sweep-reports-every-failing-d082f30c
short-id: d0
title: Browser sweep reports every failing suite
created-at: 2026-12-18T11:22:23+01:00
priority: 1
labels:
- fix-browser-harness-hang
- austringer
deps:
- blocked-by:rookery-refuse-link-cache-from-a-flight-c8ed6cd7
closed: true
closed-at: 2026-12-18T11:23:17+01:00
---
## Problem

The root `Justfile`'s `browser:` recipe (`rg -n '^browser:' Justfile`) runs each package's newest browser suites under `set -euo pipefail`, calling `node "$f"` directly in its loop. The first suite that fails stops the whole sweep. On a machine where one demo build is missing (for example `pinboard/0.2.1/demo/rheo/build/html/index.html`), the run exits at that suite and the search, slipshow and todos suites never run, so one missing build hides every other result.

## Steps

1. In the `browser:` recipe, keep `set -euo pipefail`, `shopt -s nullglob`, `found=0`, the newest-version selection and the closing "no suites yet" check. Add `failed=()` next to `found=0`.
2. Replace the bare `node "$f"` with:

   ```bash
   if ! node "$f"; then
       failed+=("$f")
   fi
   ```

3. After the loops and before the "no suites yet" check, add:

   ```bash
   if [ "${#failed[@]}" -gt 0 ]; then
       echo "browser: ${#failed[@]} suite(s) failed:" >&2
       printf '  %s\n' "${failed[@]}" >&2
       exit 1
   fi
   ```

4. Update the recipe's comment by one sentence: it runs every suite and fails at the end, naming each that failed.

## VERIFY

```bash
ROOKERY_BROWSER_ENGINES=chromium,firefox just browser; echo "exit=$?"
# every newest suite gets a "==> " line, even after one fails; a failure ends with the "suite(s) failed" list and exit=1
```

Touches: Justfile