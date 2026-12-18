---
id: rookery-module-local-rehydrate-wiring-elsewhere-6336cbc9
short-id: '63'
title: Module-local rehydrate wiring elsewhere
created-at: 2026-12-18T10:32:54+01:00
priority: 3
labels:
- fix-search-rehydrate-wiring
deps: []
closed: true
closed-at: 2026-12-18T10:57:29+01:00
---
## Problem

Three rookery packages get each rehydrate pass's AbortSignal from the same helper:

```js
const wiring = (key) =>
  globalThis.RheoRehydrate?.wiring?.(key) ?? new AbortController().signal;
```

`RheoRehydrate` (from `@rheo/rehydrate`) aborts the controller it last issued for `key`. The fallback aborts nothing. On first page load these packages' module scripts run before `rheo/rehydrate/lib.js`, a classic `defer` script placed later in the page. So the first pass always takes the fallback, and the next pass after a rheo dev-server morph cannot drop its listeners. In `@rookery/search` this was measured: the modal input went from 1 `input` listener to 2 after one morph, and a stale closure rendered the search preview into the wrong pane. `@rookery/search` is being fixed separately. This bird applies the same fix to the other three packages.

There is a second, smaller hazard. `RheoRehydrate`'s registry is one global `WeakMap` shared by every package, and `slipshow` keys its pass on `document`. So does `@rookery/search` today. When two packages share the `document` key, each one's pass aborts the other's listeners. A module-local registry removes that too.

Each package's own comment above the helper claims the fallback "is only reached on a rheo too old to have injected the helper". That is false. It is reached on every first load.

## Sites

Find them all with `rg -n 'RheoRehydrate\?\.wiring\?\.\(key\)' slipshow todos pinboard` from the repo root. That gives three hits, one per file:

- `slipshow/0.2.0/src/slipshow.js`, around line 82. It is called twice: `wiring(document);` inside `function teardown()` (around line 415, deliberately used for its abort only) and `const signal = wiring(document);` around line 448.
- `todos/0.2.0/src/todo-search.js`, around line 62. It is called as `const signal = wiring(container);` around line 112.
- `pinboard/0.2.0/src/pinboard.js`, around line 53. It is called as `const signal = wiring(board);` around line 89.

## Steps

1. In each of the three files, replace the two-line `const wiring = (key) => ...` definition with exactly:

   ```js
   const passes = new WeakMap();
   const wiring = (key) => {
     passes.get(key)?.abort();
     const controller = new AbortController();
     passes.set(key, controller);
     return controller.signal;
   };
   ```

   If a file already has a top-level `passes` binding (`rg -n '\bpasses\b' <file>` first), call this one `wirings` instead.
2. In each file, rewrite the comment block directly above the helper. Delete the parts that say `@rheo/rehydrate` keeps the bookkeeping, the "READ AT CALL TIME" paragraph, and the "fallback ... only reached on a rheo too old" claim. Keep any paragraphs above those that explain why a pass's listeners must be dropped. In their place write 3–5 present-tense lines that say:
   - the registry is this module's own, keyed by the object a pass wires (a `WeakMap`, so detached nodes are not held);
   - it does not use `RheoRehydrate.wiring`, because on first load this module runs before `@rheo/rehydrate`'s deferred script, so the first pass would get a signal nothing can abort;
   - (slipshow only) being module-local also keeps its `document` key apart from other packages that wire `document`.
   Follow `CLAUDE.md`'s comment rules: present tense, no history, no bird ids.
3. Leave the call sites alone. `teardown()` in slipshow still calls `wiring(document)` for its abort, which the new helper does.
4. Leave `todos/0.2.0/src/todos.js`'s use of `globalThis.RheoRehydrate?.only` alone. It is a different helper and not affected.

## Non-goals

- Do not touch `search/0.2.0/`. A separate bird fixes it.
- Do not add a shared helper module across packages. Each package keeps its own seven lines, since packages must not gain new imports of each other.
- Do not edit `@rheo/rehydrate`, `typst.toml` script order, or versions.

## VERIFY

From the repo root (`/home/lox/code/_tangled/fcl.ohrg.org/rookery`), in its devShell:

```bash
rg -n 'RheoRehydrate\?\.wiring' slipshow todos pinboard     # expect: no hits
(cd slipshow/0.2.0 && just test-js)
(cd todos/0.2.0 && just test-js)
(cd pinboard/0.2.0 && just test-js)
(cd pinboard/0.2.0 && just check)
just browser                                                  # every existing real-engine suite still passes
```

Read the `just browser` header in the root `Justfile`. If a suite reports that its demo build is missing, run that package's `just check` (or its demo's) first, as the message says.

Touches: slipshow/0.2.0/src/slipshow.js, todos/0.2.0/src/todo-search.js, pinboard/0.2.0/src/pinboard.js