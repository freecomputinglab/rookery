---
id: rookery-ignore-example-site-build-output-d1e7d2ba
short-id: d1
title: Ignore example site build output
created-at: 2026-12-18T10:36:42+01:00
priority: 3
labels:
- feat-example-site
- austringer
deps: []
closed: true
closed-at: 2026-12-18T10:37:11+01:00
---
## Problem

`example/` (repo root) is a rheo project. `cd example && just build` writes its HTML into `example/build/`. Nothing ignores that directory: the root `.gitignore` covers only `.direnv/**`, `.beads/**` and `.abacus/**`, and `example/` has no `.gitignore` of its own. jj snapshots untracked files automatically, so one local build puts the whole generated site (35 pages plus copied package assets) into the next commit.

Every package under `<pkg>/0.2.0/` already ignores its own outputs with a local `.gitignore`. For example, `search/0.2.0/.gitignore` lists `dist` and `build`.

## Steps

1. Create `example/.gitignore` containing exactly these two lines:

   ```
   # rheo's output for this project; `just build` regenerates it.
   build/
   ```

2. Change nothing else.

## Non-goals

- Do not edit the root `.gitignore`, any package's `.gitignore`, or any file under `example/content/`.
- Do not run a build and leave `example/build/` in the flight. If you build to check, delete `example/build/` before banking.

## VERIFY

From the flight root:

```bash
cat example/.gitignore                # shows the build/ line
(cd example && just build)            # exits 0
bd status <this bird>                 # still in_flight before you alight
rm -rf example/build
```

Touches: example/.gitignore