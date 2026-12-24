---
id: rookery-json-api-paths-survive-a-plain-static-46276b10
short-id: '462'
title: JSON API paths survive a plain static host
created-at: 2026-12-24T10:56:53+01:00
priority: 1
labels:
- feat-tui
- austringer
- human
deps: []
closed: true
closed-at: 2026-12-24T12:30:18+01:00
---
## Problem

Core's static JSON API export (`export: true`) writes file names with the percent-encoding already in them. `_api-segment` in `core/0.2.1/src/serial.typ` encodes bytes outside `[A-Za-z0-9._-]` as `%XX`, so the idea `cafe notes` is stored on disk literally as `rookery/api/ideas/cafe%20notes.json`. `core/0.2.1/readme.md` "JSON API" (~line 101) says "A static host serves them as-is". It doesn't: a plain static host decodes the request URL `…/cafe%20notes.json` to `cafe notes.json` and returns 404. A client has to double-encode (`cafe%2520notes.json`). `rookery-server` hides the problem by normalizing paths, and the upcoming HTTP client for the ideas TUI ("live over HTTP") has to pick a rule.

## Solution

Choose one of these and make the contract, the exporter and the tools agree:

- **Keep on-disk names encoded.** The contract then says a client must percent-encode the segment again in the URL. `rookery-server` accepts both forms.
- **Write decoded names on disk** (`cafe notes.json`). Clients encode once, as usual. This needs a safe-filename rule for `/`, control characters and the like, and still needs the case-collision note.
- **Use a different on-disk encoding** that survives a static host, for example `~XX` instead of `%XX`. URL and file name are then the same string.

## Decide

- Which of the three.

## Done when

- The readme's "JSON API" section states the rule.
- `core/0.2.1` `just test` passes.
- `tools/` `just check` passes, with a server test that fetches `cafe notes` by the URL a static host would need.
## Decision

Safe plain filenames on disk, by one safe-filename rule shared by core's `_api-segment` and rookery-server; a URL needs only ordinary single-level encoding. The readme states the rule.

The operator confirmed this bird for an agent.
