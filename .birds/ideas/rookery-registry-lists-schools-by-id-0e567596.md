---
id: rookery-registry-lists-schools-by-id-0e567596
short-id: '0e5'
title: Registry lists schools by id
created-at: 2026-12-23T17:55:30+01:00
priority: 1
labels:
- feat-courses-import
- austringer
deps: []
closed: true
closed-at: 2026-12-23T17:57:00+01:00
---
## Goal

`Registry::schools()` returns schools sorted by id, so CLI output and tests do not depend on registration order; and a test pins that the importer's `USER_AGENT` carries no personal contact details.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`; edit `courses/import/crates/registrar/` only. Cargo via `nix develop "path:$PWD" -c bash -c 'cd courses/import && just check'`.

Facts:
- `Registry::schools` in `courses/import/crates/registrar/src/registrar.rs` (`rg -n 'fn schools' courses/import/crates/registrar/src`) maps `self.registrars` in insertion order. With NYU registered before the mock, `schools` lists nyu first.
- `USER_AGENT` lives in `courses/import/crates/registrar/src/lib.rs` (`rg -n 'USER_AGENT' courses/import/crates/registrar/src`), shape `rookery-courses-import/<ver> (course importer)`.

## Steps

1. Sort the `Vec<School>` in `schools()` by its id (`SchoolId`; derive or use its string form — check how `SchoolId` is defined).
2. Unit test in `registrar.rs`: register two registrars out of id order (e.g. reuse `MockRegistrar` with two ids if it supports that, else a tiny test-only `Registrar` impl) and assert `schools()` is id-sorted.
3. Unit test in `lib.rs`: `USER_AGENT` starts with `rookery-courses-import/`, and contains no `@` (no email address).

## Touches

Touches: courses/import/crates/registrar/src/registrar.rs, courses/import/crates/registrar/src/lib.rs

## Done when

`just check` in `courses/import` exits 0 with both new tests.