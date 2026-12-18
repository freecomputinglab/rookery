---
id: rookery-fail-fast-when-a-browser-engine-cannot-6a425cd7
short-id: 6a
title: Fail fast when a browser engine cannot open a page
created-at: 2026-12-18T11:13:03+01:00
priority: 3
labels:
- fix-browser-harness-hang
- austringer
deps: []
closed: true
closed-at: 2026-12-18T11:20:06+01:00
---
## Problem

A browser engine can launch and then die before it opens its first page. Playwright's `launch()` and `browser.newContext()` both succeed, the engine process aborts (WPE's `MiniBrowser` failing to create its EGL display is one way), and the first `context.newPage()` then waits on a browser that is already gone.

`test/browser/harness.mjs` has no timeout around that first page and does not listen for the browser disconnecting, so a dead engine turns into an endless hang. WebKit is first in `ALL_ENGINES`, so Chromium and Firefox never run either.

Why an engine dies is out of scope. This bird only makes the harness FAIL FAST with a clear message instead of hanging.

## Where

`run` in `test/browser/harness.mjs` (`rg -n -F 'const browser = await launchers[engine].launch();' test`, one hit, ~line 120). Its `try` block starts with `const context = await browser.newContext();`.

## Steps

1. Directly after `const context = await browser.newContext();`, add a probe that opens and closes one page within 20 seconds:

   ```js
   // An engine can launch and then die before its first page: WPE's
   // MiniBrowser aborting on EGL leaves `newPage` waiting forever. One
   // throwaway page, time-boxed, turns that into a failure naming the engine.
   const opened = await Promise.race([
     context.newPage().then(async (p) => { await p.close(); return true; }),
     new Promise((resolve) => setTimeout(() => resolve(false), 20_000)),
   ]);
   if (!opened) {
     throw new Error(
       `${engine} launched but could not open a page within 20s ` +
         `(narrow the run with ROOKERY_BROWSER_ENGINES to skip it)`,
     );
   }
   ```

   The existing `catch` already prints `FAIL <suite> [<engine>]: <message>`, closes the browser and exits 1. Change `await browser.close();` in that `catch` to `await browser.close().catch(() => {});`, so closing a dead browser cannot throw over the real error.
2. Change nothing else. In particular, do not change `ALL_ENGINES`, the CI comment, or how `ROOKERY_BROWSER_ENGINES` is parsed.

## Non-goals

- Do not try to fix why an engine dies, and do not touch `flake.nix`.
- Do not add a "skip broken engines" mode. Failing loudly is the point, and `ROOKERY_BROWSER_ENGINES` already narrows a run on purpose.

## VERIFY

In the repo devShell, with search's demo built (`cd search/0.2.1/demo/rheo && just check` if `node search/0.2.1/test/browser/modal.mjs` says the build is missing):

```bash
timeout 120 env ROOKERY_BROWSER_ENGINES=webkit node search/0.2.1/test/browser/modal.mjs; echo "exit=$?"
# expect: exit=1 within ~30s and a line 'FAIL ... [webkit]: webkit launched but could not open a page within 20s'
#   (if WebKit happens to work on the machine you are on, expect 'ok ... [webkit]' instead and say so)
ROOKERY_BROWSER_ENGINES=chromium,firefox node search/0.2.1/test/browser/modal.mjs   # ok on both
pgrep -af 'MiniBrowser|WPEWebProcess' | grep -v pgrep || echo "no stray webkit"
```


Touches: test/browser/harness.mjs