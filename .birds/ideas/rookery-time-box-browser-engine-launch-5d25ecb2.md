---
id: rookery-time-box-browser-engine-launch-5d25ecb2
short-id: 5d
title: Time-box browser engine launch
created-at: 2026-12-18T11:21:03+01:00
priority: 2
labels:
- fix-browser-harness-hang
- austringer
deps: []
closed: true
closed-at: 2026-12-18T11:22:17+01:00
---
## Problem

`run` in `test/browser/harness.mjs` time-boxes an engine's FIRST PAGE (a 20-second `Promise.race` after `browser.newContext()`), but not the launch before it. The line `const browser = await launchers[engine].launch();` (`rg -n -F 'const browser = await launchers[engine].launch();' test`, one hit) has no timeout of its own. An engine that hangs while launching, rather than dying after launch, still hangs the whole suite forever, and every engine after it in `ENGINES` never runs.

## Steps

1. In `run`, replace `const browser = await launchers[engine].launch();` with a launch raced against the same 20-second budget the first-page probe uses:

   ```js
   const browser = await Promise.race([
     launchers[engine].launch(),
     new Promise((_, reject) =>
       setTimeout(
         () =>
           reject(
             new Error(
               `${engine} did not launch within 20s ` +
                 `(narrow the run with ROOKERY_BROWSER_ENGINES to skip it)`,
             ),
           ),
         20_000,
       ),
     ),
   ]);
   ```

2. That rejection happens BEFORE the `try`, so it must still be reported like any other engine failure. Read how `run` reports a failure from inside its `catch` (the `FAIL <suite> [<engine>]` line and the exit status) and make a launch timeout produce the same line and status. Move the launch inside the `try` only if `browser` is then guarded where the `catch`/`finally` closes it (`browser?.close()`).
3. Clear the timer once launch wins (keep the handle from `setTimeout` and `clearTimeout` it), so a passing run does not wait 20s at exit.
4. No other change. Do not reorder `ALL_ENGINES`.

## VERIFY

```bash
cd search/0.2.1/demo/rheo && just check && cd ../../../..
ROOKERY_BROWSER_ENGINES=chromium,firefox node search/0.2.1/test/browser/modal.mjs   # two "ok", exits promptly
ROOKERY_BROWSER_ENGINES=webkit node search/0.2.1/test/browser/modal.mjs; echo "exit=$?"   # FAIL line, exit=1, within ~20s
```

Touches: test/browser/harness.mjs