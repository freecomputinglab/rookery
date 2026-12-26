---
id: rookery-silo-ten-rfds-private-8c44cd52
short-id: 8c4
title: Silo ten RFDs private
created-at: 2026-12-26T17:45:57+01:00
priority: 3
labels:
- silos
deps:
- blocked-by:rookery-import-public-rfds-e8d53bbe
- blocked-by:rookery-named-silos-in-core-de2d4a4d
- blocked-by:rookery-silo-boundary-modes-8e3b5b76
closed: true
closed-at: 2026-12-26T20:15:33+01:00
---
## Goal

Simulate Oxide's private RFDs in `example-rfd/`. Treat ten real public RFDs as private, then build two sites from the same source:

- **internal**: every RFD, with private ones marked by a "Private" badge;
- **public**: only RFDs in the `public` silo, with the ten private RFDs absent and references to them degraded.

This is the end-to-end test of core's named silos and boundary modes, at the scale of a real RFD corpus.

## Background

- `example-rfd/` comes from two earlier birds in this batch: the scaffold (`#rfd` decorator in `content/_lib/rfd.typ`, host page `content/all.typ`, per-RFD minted pages expected at `build/html/rfd/<NNNN>.html`, `check.sh`) and the import (`just import` fetches 86 public Oxide RFDs into gitignored `content/_lib/rfds/oxide/`, and rewrites links between RFDs to `#hyperlink("<NNNN>")`). Read `example-rfd/readme.md` and `content/_lib/rfd.typ` first.
- **Named silos** (from an earlier core bird): `#idea` takes `silos:`, a dictionary of name to `(tags: (..), kinds: (..), fallback: bool)`. `--input rookery-silo=<names>` admits silos. Excluded ideas are absent (no minted page, no registry entry, no search row). `#hyperlink` to an excluded idea keeps its text and drops the link. Documented in the `## Silos` section of `packages/core/0.2.2/readme.md`; read it.
- **Boundary modes** (another earlier core bird): `--input rookery-boundary=error` makes any reference to an excluded idea panic with `references excluded note`. The default `strip` degrades silently.
- **The ten RFDs to make private** (decided). Chosen because other public RFDs cite them 45 times between them, so the boundary is exercised heavily, and because they cover all three states:
  `21` User Networking API, `48` Control Plane Requirements, `52` Quota Policies, `60` Storage Architecture Considerations, `63` Network Architecture, `107` Workflows Engine, `116` A Midsummer Night's Metric, `241` Holistic Boot, `532` Versioning for internal HTTP APIs, `576` Using LLMs at Oxide.

## Steps

1. In `example-rfd/content/_lib/rfd.typ`, add `#let PRIVATE = (21, 48, 52, 60, 63, 107, 116, 241, 532, 576)`. Make `rfd` add the tag `"public"` unless `number in PRIVATE`, and render a "Private" badge in the header when it is. Pass `silos: (public: (tags: ("public",)), private: (fallback: true))` to `idea`. This is an allow-list: anything not tagged `public` falls to `private`. Sample RFDs 9001 and 9002 are not in `PRIVATE`, so they are public.
2. Check for other ideas the example mints without `silos:`: anything calling core's `idea` directly, and the host or index pages if they create ideas. With `rookery-silo` set, core panics `minted without silos` for those. Bind `silos:` there too, or (preferred) make sure every idea goes through `rfd`.
3. In `example-rfd/Justfile`:
   - keep `build` as the internal build (no silo input) into `build/`;
   - add `build-public`: `rheo compile . --html --input rookery-silo=public --build-dir build-public`, then `./check-silos.sh`;
   - add `check-error`: run `rheo compile . --html --input rookery-silo=public --input rookery-boundary=error --build-dir build-error`, which must FAIL because public RFDs cite private ones. The recipe exits 0 only if that compile exits non-zero and its output contains `references excluded note`.
   Add `build-public/` and `build-error/` to `example-rfd/.gitignore`.
4. Write executable `example-rfd/check-silos.sh` (`set -euo pipefail`). It requires both `build/html` and `build-public/html` and asserts, for each number in `PRIVATE` (keep a copy of the list in the script, with a comment pointing at `rfd.typ`):
   1. `build/html/rfd/<NNNN>.html` exists (internal build has it);
   2. `build-public/html/rfd/<NNNN>.html` does NOT exist;
   3. `grep -rl 'rfd/<NNNN>.html' build-public/html` finds nothing (no links to it survive);
   4. `grep -rl 'rfd:<NNNN>' build-public/html` finds nothing (its id is not in any index or search data);
   5. **Body leak check**: take the first line of `content/_lib/rfds/oxide/<NNNN>.body.typ` that has at least 8 words and none of `#[]*_$\<@`, take its first 8 words, and assert `grep -rlF "<those 8 words>"` over `build-public/html` finds nothing. If no line qualifies, print a notice and skip that sub-check for that RFD.
   And once overall: `build-public/html/rfd/0001.html` exists (public content is still there).
   Print a one-line summary.
5. In `example-rfd/readme.md`, add a "Private RFDs" section: the `PRIVATE` list and why those ten, the two builds, the allow-list silos binding, what `check-silos.sh` proves, and the `check-error` recipe.

## Non-goals

- Do NOT change anything under `packages/`. If core's silos or boundary behaviour is wrong, stop and report it with a minimal reproduction.
- Do NOT spine-exclude private RFDs or split them into separate files to make checks pass. The point is that the core gate alone keeps them out.
- Do NOT commit imported RFD content.

## VERIFY

Network access is required for the import. Run from `example-rfd/`:

1. `just build` exits 0 (internal build, imports first if needed).
2. `just build-public` exits 0 (this runs `check-silos.sh`).
3. `just check-error` exits 0.

Touches: example-rfd/content/_lib/rfd.typ, example-rfd/Justfile, example-rfd/check-silos.sh, example-rfd/.gitignore, example-rfd/readme.md

## Also check: the prefix index page

Building `example-rfd` also mints `build/html/rfd/index.html`, a tag-prefix index page that the example does not link to. In the public build, check that this page lists no private RFD. Grep it for each private RFD's `rfd/<NNNN>` href as well as its `rfd:<NNNN>` id. Add that grep to `check-silos.sh`.