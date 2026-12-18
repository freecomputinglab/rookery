---
id: rookery-wait-for-persist-in-pinboard-reload-case-d1e24143
short-id: d1e2
title: Wait for persist in pinboard reload case
created-at: 2026-12-18T10:59:09+01:00
priority: 2
labels:
- austringer
deps:
- blocked-by:rookery-cut-0-2-1-for-the-rehydrate-fixes-8c6d1ed8
closed: true
closed-at: 2026-12-18T11:02:21+01:00
---
## Problem

`pinboard/0.2.1/test/browser/board.mjs` is flaky in Case 8, the case that checks an open card survives a reload. On Chromium it failed in 2 of 3 runs with `an open card's disclosure did not survive a reload`.

The cause is a race. The test clicks the card title, checks `open` synchronously, and calls `reopenPage.reload()` straight away. But the card's state is saved by `persist()` (in `pinboard/0.2.1/src/pinboard.js`), which runs from the `<details>` element's `toggle` event. Browsers fire `toggle` as a separate queued task after `open` changes, so the reload can run before the save. `persist()` writes, via `saveCard`, to `localStorage` key `rookery-pinboard:default` a JSON object shaped like `{ "<idea id>": { x, y, collapsed } }`. Case 7 in the same file seeds exactly that key.

This bird edits the `0.2.1` copy only. `0.2.0` is released and is not edited.

## Where

`rg -n -F "an open card's disclosure did not survive a reload" pinboard` gives one hit in `pinboard/0.2.1/test/browser/board.mjs`, about line 407, inside Case 8. A few lines above it:

```js
await counterargumentCard.locator(TITLE).click();
assert.equal(await isOpen(counterargumentCard), true, "clicking the title did not open counterargument");
await reopenPage.reload();
```

## Steps

1. Between that `assert.equal(... "clicking the title did not open counterargument")` line and `await reopenPage.reload();`, insert:

   ```js
   // `toggle` fires as its own task, so wait for `persist()` to have written
   // the open state before reloading.
   await reopenPage.waitForFunction(() => {
     const board = JSON.parse(localStorage.getItem("rookery-pinboard:default") ?? "{}");
     return board["idea:counterargument"]?.collapsed === false;
   });
   ```

2. **Case 6 has the same race.** The first worker measured it failing 3 of 5 runs on Chromium with `scene-one's closed state did not persist`, which stops the suite before Case 8. Find the reload with `rg -n -B1 'await assertPersisted\(page\);' pinboard/0.2.1/test/browser/board.mjs`: one hit, about line 354, directly after `await page.reload();`. Just before that `await page.reload();`, insert:

   ```js
   // The collapse toggles above persist from `toggle`, which fires as its own
   // task, so wait for all three closed states to be stored before reloading.
   await page.waitForFunction(() => {
     const board = JSON.parse(localStorage.getItem("rookery-pinboard:default") ?? "{}");
     return ["idea:outline", "idea:interview", "idea:scene-one"].every((id) => board[id]?.collapsed === true);
   });
   ```

3. Leave the other reloads alone. The one in Case 1 follows `clearStorage`, and the one in Case 7 follows a direct `localStorage.setItem`. Neither waits on a `toggle`.
4. Change nothing else.

## Non-goals

- Do not change `src/` or any case other than 6 and 8.
- Do not touch `pinboard/0.2.0/`.

## VERIFY

From the flight root, in the repo devShell (`direnv exec /home/lox/code/_tangled/fcl.ohrg.org/rookery <cmd>` if needed). WebKit hangs in this sandbox, so use Chromium and Firefox only:

```bash
(cd pinboard/0.2.1 && just check)       # builds the demo the suite reads
for i in 1 2 3 4 5; do ROOKERY_BROWSER_ENGINES=chromium,firefox node pinboard/0.2.1/test/browser/board.mjs || exit 1; done   # 5 clean runs
```

Touches: pinboard/0.2.1/test/browser/board.mjs