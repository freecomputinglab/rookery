---
id: rookery-clear-the-first-page-probe-timer-e6f7ce57
short-id: e6f
title: Clear the first-page probe timer
created-at: 2026-12-18T11:22:38+01:00
priority: 1
labels:
- fix-browser-harness-hang
- austringer
deps: []
closed: true
closed-at: 2026-12-23T18:42:45+01:00
---
## Problem

`run` in `test/browser/harness.mjs` time-boxes each engine's first page with `Promise.race`, and the losing branch is `new Promise((resolve) => setTimeout(() => resolve(false), 20_000))` (`rg -n -F 'setTimeout(() => resolve(false), 20_000)' test`, one hit). Its timer is never cleared. When the page opens in time, the pending 20-second timer keeps node alive, so a passing chromium,firefox suite takes about 24s of wall time instead of exiting as soon as its checks finish. The engine-launch race just above it already does this correctly: it keeps `launchTimer` and calls `clearTimeout(launchTimer)` after the race.

## Steps

1. Give the first-page probe its own handle, e.g. `let probeTimer;`, declared next to the launch timer's `launchTimer`.
2. Change the losing branch to `new Promise((resolve) => { probeTimer = setTimeout(() => resolve(false), 20_000); })`.
3. Directly after `const opened = await Promise.race([...]);`, call `clearTimeout(probeTimer);`.
4. No other change.

## VERIFY

```bash
(cd search/0.2.1/demo/rheo && just check)
time ROOKERY_BROWSER_ENGINES=chromium,firefox node search/0.2.1/test/browser/modal.mjs   # two "ok", well under 20s real
ROOKERY_BROWSER_ENGINES=webkit node search/0.2.1/test/browser/modal.mjs; echo "exit=$?"   # still FAIL in ~20s, exit=1
```

Touches: test/browser/harness.mjs