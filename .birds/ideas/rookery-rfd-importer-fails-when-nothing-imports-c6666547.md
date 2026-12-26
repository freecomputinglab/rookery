---
id: rookery-rfd-importer-fails-when-nothing-imports-c6666547
short-id: c6
title: RFD importer fails when nothing imports
created-at: 2026-12-26T20:15:53+01:00
priority: 1
labels:
- austringer
- silos
deps: []
closed: true
closed-at: 2026-12-26T20:18:22+01:00
---
## Goal

`just import` in `example-rfd/` exits 0 even when every RFD fails. Run outside the devShell, without `asciidoctor`/`pandoc` on PATH, it prints `imported 0 of 86` with every RFD skipped for `No such file or directory: 'asciidoctor'`. It then writes an empty `oxide.typ`, so `just build` "succeeds" on an empty corpus, and `build` never re-imports because `oxide.typ` now exists. Fail fast instead.

## Background (checked)

- `example-rfd/scripts/import.py` ends `sys.exit(main())`, and `main()` returns nothing, so the exit status is always 0. `main` writes `oxide.typ` after the loop and prints `imported {len(bodies)} of {total}, skipped ...`.
- `example-rfd/Justfile`'s `build` recipe runs `just import` only when `content/_lib/rfds/oxide.typ` is absent.

Touches: example-rfd/scripts/import.py

## Steps

1. At the top of `main`, before any network call, check `shutil.which` for `asciidoctor`, `pandoc` and `typst`. If any is missing, print `import.py: missing <tool>; run inside the repo devShell` to stderr and return 1.
2. After the loop, if no RFD converted, print an error to stderr, write no `oxide.typ` (and no per-RFD files), and return 1. Otherwise return 0.

## Done when

`env PATH=/usr/bin:/bin python3 example-rfd/scripts/import.py` (or any PATH without asciidoctor) exits non-zero immediately and leaves `content/_lib/rfds/oxide.typ` untouched. Inside the devShell, `just import` still prints `imported 86 of 86, skipped 0` and exits 0.