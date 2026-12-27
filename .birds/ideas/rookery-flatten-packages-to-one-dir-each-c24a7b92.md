---
id: rookery-flatten-packages-to-one-dir-each-c24a7b92
short-id: c24
title: Flatten packages to one dir each
created-at: 2026-12-27T10:50:53+01:00
priority: 2
labels:
- refactor-flat-packages
deps:
- blocked-by:rookery-backfill-unreleased-old-package-versions-2c466026
- blocked-by:rookery-pin-ci-to-a-rheo-that-resolves-flat-dirs-e9438650
- blocked-by:rookery-create-examples-with-the-rfd-example-6ca4ff98
closed: true
closed-at: 2026-12-27T16:32:30+01:00
---
Flattens `packages/` so each package directory holds ONLY its current source, at `packages/<name>/`, instead of one subdirectory per version (`packages/<name>/<version>/`). Older versions stay available only as release tarballs at releases.ohrg.org. The version a package is at is whatever its `typst.toml` declares.

All paths are relative to the repo root. This is one atomic change: the tree doesn't build half-way through, so do every step before running VERIFY.

## Preconditions (stop and report if any fails)

1. Every in-repo `rheo.toml` reads `@rookery` through the namespace view: `rg -n '^path = ' --glob rheo.toml . | rg -v namespace/rookery` prints nothing. rheo resolves a path source as `<path>/<name>/<version>/`, which the view provides whatever shape `packages/` has, so rheo 0.7.1 builds the flat layout through it. A bird this one depends on made that switch.
2. `scripts/namespace-view.sh` exists. A bird this one depends on added it; it builds `.namespace/rookery/<name>/<version>` symlinks from manifests, and `scripts/scratch-cache.sh`, `just link-cache` and CI already use it.
3. Every version directory about to be deleted is released. Run:
   ```
   cd packages; for m in */[0-9]*/typst.toml; do d=${m%/typst.toml}; t="${d%/*}-${d#*/}"; echo "$t $(curl -s -o /dev/null -w '%{http_code}' -I https://releases.ohrg.org/tangled/fcl.ohrg.org/rookery/$t/$t.tar.gz)"; done | grep -v ' 200$'
   ```
   Allowed in the output: each package's NEWEST version (listed in step 1 below) and `core-0.1.0`. Any other 404 means stop and report.

## Steps

1. **Delete older versions, lift the newest.** As of filing, the newest per package and the dirs to drop are:

   | package | keep | drop |
   |---|---|---|
   | bibtex | 0.2.2 | 0.2.0 0.2.1 |
   | cfps | 0.2.3 | 0.2.0 0.2.1 0.2.2 |
   | core | 0.2.2 | 0.1.0 0.2.0 0.2.1 |
   | courses | 0.1.1 | 0.1.0 |
   | events | 0.1.1 | 0.1.0 |
   | pinboard | 0.2.3 | 0.2.0 0.2.1 0.2.2 |
   | search | 0.2.3 | 0.2.0 0.2.1 0.2.2 |
   | slipshow | 0.2.3 | 0.2.0 0.2.1 0.2.2 |
   | timeline | 0.2.2 | 0.2.0 0.2.1 |
   | todos | 0.2.3 | 0.2.0 0.2.1 0.2.2 |

   Re-derive it first (`ls -d packages/*/[0-9]*/ | sort -V`). If a newer version dir has appeared since filing, keep the newest and drop the rest. Then, per package, `rm -rf` the dropped dirs and move the kept dir's contents, hidden files included (`.marrow.typ`, `.gitignore`), up into `packages/<name>/`, then `rmdir` the empty version dir. First delete any `node_modules/`, `dist/` or `build/` inside the kept dir (all gitignored build output). `packages/courses/import/` is a Rust workspace beside courses' version dir, not a version. Leave it, and confirm nothing in `courses/0.1.1/` is named `import`.
2. **Fix depth-encoded relative paths** inside `packages/` (each now one level shallower):
   - every `rheo.toml` under `packages/` with `path = "../../../../../.namespace/rookery"` becomes `path = "../../../../.namespace/rookery"` (`rg -n 'path = ' --glob rheo.toml packages`);
   - every Justfile line `` `../../../scripts/scratch-cache.sh` `` becomes `` `../../scripts/scratch-cache.sh` `` (`rg -n 'scratch-cache' packages`);
   - every browser-suite import `"../../../../../test/browser/harness.mjs"` becomes `"../../../../test/browser/harness.mjs"` (`rg -n 'harness.mjs' packages`);
   - then `rg -n '\.\./\.\./\.\.' packages --glob '!node_modules'` and check each remaining hit: a path that climbed to the repo root or to `packages/` loses one `../`. Paths internal to a package (e.g. `../../src/lib.typ` from `test/pure/`) are unchanged.
3. **`scripts/versions.py`.** `packages()` (`rg -n '^def packages' scripts/versions.py`) globs `*/*/typst.toml` and takes the version from the directory name. Make it glob `PKGS.glob("*/typst.toml")` and read the version from the manifest (the module already parses manifests in `manifest()`), still returning `{pkg: [version]}`. Replace every `PKGS / pkg / ver` (and `/ newest(...)`) path with `PKGS / pkg` (`rg -n 'PKGS /' scripts`). Delete the cut-and-cascade machinery, which copies `PKG/OLD` to `PKG/NEW`: `bump_plan`, `sub_tree`, `cut`, `doc_files`, `doc_repins`, `uncut_notices`, `consumer_notices`, `bump`, and the `bump` branch of the CLI dispatch (`rg -n '^def |sys.argv' scripts/versions.py`). A later bird adds an in-place bump. Keep `check` and everything it calls. Fix the module docstring so it no longer describes cutting directories.
4. **`scripts/validate_schemas.py`**: `d = PKGS / pkg / ver` becomes `PKGS / pkg` (`rg -n 'PKGS /' scripts/validate_schemas.py`).
5. **Root `Justfile`**:
   - `check-versions`: the loop `for manifest in */*/typst.toml` becomes `*/typst.toml`; the rule "directory must be `name/version`" becomes "directory must be `name`"; the cross-package spec check `elif [ ! -d "$pkg/$ver" ]` becomes "the manifest at `$pkg/typst.toml` declares `$ver`", failing with `@rookery/$pkg:$ver, but $pkg/typst.toml declares <v>`; and `ls -d */*/typst.toml` becomes `*/typst.toml`. Rewrite the recipe's header comment to match (it says "`packages/<name>/<version>/` is the layout").
   - Delete the `bump PKG OLD NEW *FLAGS` recipe and its comment (`rg -n '^bump ' Justfile`).
   - `browser`: replace the newest-version-dir selection (`versions=("$pkg"/[0-9]*/)` … `sort -V | tail -n 1`) with `"$pkg"/test/browser/*.mjs` directly.
6. **CI**, both `.tangled/workflows/check.yml` and `check-nixery.yml`, step `Resolve the version of each package under test` (`rg -n 'Resolve the version of each' .tangled/workflows`): write `<PKG>_DIR=packages/<pkg>` for each `packages/*/typst.toml` (no sorting needed) and fix the comment above it.
7. **`.tangled/scripts/release-package.sh`**: in `publish_tag`, `dir="packages/$name/$version"` becomes `dir="packages/$name"`, keeping the check that its manifest declares `$version`. In `build_newest`, iterate `packages/*/typst.toml` and take each tag's version from the manifest. Fix the header comment. **`scripts/tag-release.sh`**: `dir=packages/$name/${BASH_REMATCH[2]}` becomes `dir=packages/$name`, keeping its manifest-declares-version check. Fix the header comments in `.tangled/workflows/publish-packages.yml` if they name version dirs.
8. **Stale path mentions** outside `CLAUDE.md` and `.birds/`: `rg -n '\b(bibtex|cfps|core|courses|events|pinboard|search|slipshow|timeline|todos)/[0-9]+\.[0-9]+\.[0-9]+/' --glob '!CLAUDE.md' --glob '!.birds/**' --glob '!node_modules' --glob '!dist' --glob '!build'`. Rewrite each to the flat path (`packages/core/0.2.2/readme.md` becomes `packages/core/readme.md`). A comment pointing at an OLDER version's file (e.g. `slipshow/0.2.0/demo/rheo/rheo.toml`) should point at the current equivalent if one exists, and otherwise drop the pointer. `@rookery/<pkg>:<x.y.z>` import specs are NOT paths: leave them alone.

## Non-goals

- Do not edit `CLAUDE.md` (a later bird rewrites its layout and versioning sections), any `@rookery/...:x.y.z` import spec, or any version number.
- Do not change any `schema.json` `$id` URL (it is an identifier, not a file path).
- Do not add a bump/release command; a later bird does.

## VERIFY

1. `ls -d packages/*/[0-9]*/ 2>/dev/null` prints nothing, and `ls packages/core/typst.toml packages/todos/typst.toml` succeeds.
2. `just check-versions` and `just validate-schemas` pass.
3. `cd packages/core && just test` passes, and `cd packages/search && just build && just test` passes.
4. `rm -rf .namespace && cd packages/core/test/rheo && just check` passes (a rheo `path` build through the view, against the flat layout).
5. `scripts/namespace-view.sh >/dev/null && ls .namespace/rookery/*/` shows exactly one version per package.

Touches: packages, scripts/versions.py, scripts/validate_schemas.py, scripts/tag-release.sh, Justfile, .tangled/workflows/check.yml, .tangled/workflows/check-nixery.yml, .tangled/scripts/release-package.sh, .tangled/workflows/publish-packages.yml, docs, tools