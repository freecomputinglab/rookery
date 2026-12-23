---
id: rookery-migrate-example-rheo-toml-to-0-7-3c4b64a2
short-id: 3c4
title: Migrate example rheo.toml to 0.7
created-at: 2026-12-23T17:43:53+01:00
priority: 1
labels:
- chore-example-rheo-migrate
- austringer
deps: []
closed: true
closed-at: 2026-12-23T17:44:30+01:00
---
## Goal

`example/rheo.toml` matches the installed rheo (0.7.0) so `cd example && just build` prints no version-mismatch warning. It declares `version = "0.6.3"` today.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

## Steps

1. `rheo --version` to confirm 0.7.x.
2. `rheo migrate example` (dry run; read what it would change), then `rheo migrate --apply example`.
3. If it changes anything beyond `rheo.toml` and the `version` key, report each change; keep them only if `just build` needs them.
4. Check other `rheo.toml` files in the repo with the same old version (`rg -l 'version = "0.6' --glob rheo.toml`) and list them in your report; do not migrate them (out of scope).

## Touches

Touches: example/rheo.toml

## Done when

`cd example && just build 2>&1 | grep -i 'version'` shows no mismatch warning, and the build exits 0.