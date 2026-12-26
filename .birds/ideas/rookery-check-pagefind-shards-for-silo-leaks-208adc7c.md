---
id: rookery-check-pagefind-shards-for-silo-leaks-208adc7c
short-id: '208'
title: Check Pagefind shards for silo leaks
created-at: 2026-12-26T18:13:10+01:00
priority: 2
labels:
- feat-search-pagefind
- silos
deps:
- blocked-by:rookery-silo-ten-rfds-private-8c44cd52
- blocked-by:rookery-pagefind-markup-on-minted-pages-7bc44a96
closed: true
closed-at: 2026-12-26T20:23:29+01:00
---
## Goal

Extend `example-rfd/`'s public-build leak check to cover a Pagefind full-text index. The public build gains a Pagefind step, and `example-rfd/check-silos.sh` proves that no private RFD's id or body text reached Pagefind's files.

The existing `grep -rlF` body check cannot see inside Pagefind's output: its fragment files are gzip-compressed, so a plain grep finds nothing and passes even when text leaked. Decompress each fragment first.

## Dependencies (must have landed; verify before starting)

- `rookery-silo-ten-rfds-private-8c44cd52` created `example-rfd/check-silos.sh` and the `build-public` recipe in `example-rfd/Justfile`. Restated: `build-public` runs `rheo compile . --html --input rookery-silo=public --build-dir build-public` and then `./check-silos.sh`. The script holds a copy of the `PRIVATE` list of ten RFD numbers, and for each one asserts absence of the page, of links, of its id string, and of an 8-word sample of its body (a grep over `build-public/html`).
- `rookery-pagefind-markup-on-minted-pages-7bc44a96` added `data-pagefind-body` and `data-pagefind-meta="id:<note id>"` to minted note pages, so Pagefind indexes note bodies and records each note's id.

Check with `test -x example-rfd/check-silos.sh && rg -n '^build-public' example-rfd/Justfile` and `rg -n 'data-pagefind-body' packages/core/0.2.2/.marrow.typ`. If either finds nothing, STOP and report which dependency is missing.

## Background (checked before filing)

- **Fragment format (pagefind 1.6.0, confirmed).** `<site>/pagefind/fragment/*.pf_fragment` are gzip files. `gzip -dc <file>` prints the literal prefix `pagefind_dcd` followed by one JSON object, for example `{"url":"/a.html","content":"alpha beta gamma delta.","word_count":4,"filters":{},"meta":{"id":"idea:foo-bar","title":"T"},"anchors":[]}`. `content` is the indexed text and `meta.id` is the note id. So decompressing and grepping is a faithful check of what Pagefind can return.
- Running Pagefind: `pagefind --site build-public/html` writes `build-public/html/pagefind/`. Pagefind is not in the repo's devShell yet. The root `flake.nix` lists tools in `devShells.default`'s `buildInputs = with pkgs; [` (`rg -n 'buildInputs = with pkgs' flake.nix`, one hit). The nixpkgs attribute is `pagefind`.

## Steps

1. Add `pagefind` to the root `flake.nix` `buildInputs` list, alphabetically between `nodejs` and `playwright-driver.browsers`.
2. In `example-rfd/Justfile`'s `build-public` recipe, run `pagefind --site build-public/html` after the `rheo compile` line and before `./check-silos.sh`.
3. In `example-rfd/check-silos.sh`, after the existing per-RFD checks, add a Pagefind block:
   - Require `build-public/html/pagefind/fragment` to exist with at least one `*.pf_fragment`, else fail with a clear message.
   - Decompress every fragment once into a temporary file: `for f in build-public/html/pagefind/fragment/*.pf_fragment; do gzip -dc "$f"; echo; done > "$tmp"`. Use `mktemp`, and `trap` to remove it.
   - For each number in `PRIVATE`: assert that the note-id string the script already checks in its id check does NOT appear in `$tmp` (reuse that exact string, don't invent a new format), and that the same 8-word body sample the script already computes does NOT appear (`grep -qF`). Skip the sample sub-check exactly when the existing check skips it.
   - Positive control: assert the id string for RFD 1 (the script already asserts `rfd/0001.html` exists, so use its id the same way) DOES appear in `$tmp`. Then the check cannot pass vacuously on an empty or broken index.
   - Include the Pagefind result in the script's one-line summary.
4. In `example-rfd/readme.md`'s "Private RFDs" section, add 2-3 sentences: the public build also builds a Pagefind index, the check decompresses its fragments because they are gzip-compressed, and the RFD 1 control guards against a vacuous pass.

## Non-goals

- Do NOT change anything under `packages/`.
- Do NOT use Pagefind's JS or Node API to query. Decompress and grep only.
- Do NOT add Pagefind to the internal `build` recipe.

## VERIFY

Run from `example-rfd/`. Network is needed if the RFDs are not yet imported. If `pagefind` is not on PATH, prefix each command with `nix shell nixpkgs#pagefind -c`.
1. `just build` exits 0.
2. `just build-public` exits 0, and its summary line mentions pagefind.
3. `ls build-public/html/pagefind/fragment | head -1` prints a `.pf_fragment` file.

Touches: flake.nix, example-rfd/Justfile, example-rfd/check-silos.sh, example-rfd/readme.md