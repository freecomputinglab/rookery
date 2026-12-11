---
id: rookery-site-on-tangled-0-2-0-08ebe158
short-id: '08'
title: site on tangled 0.2.0
created-at: 2026-12-11T11:10:25+01:00
priority: 3
labels:
- site-0-2-0
deps: []
closed: false
---
# Presents rookery's packages as released 0.2.0 on Tangled, without the alpha warnings

Rookery's docs site (`site/` in `/home/lox/code/_tangled/fcl.ohrg.org/rookery`, a rheo project) still talks as if
rookery lived on GitHub with a `dev` branch of alpha packages. Rookery now lives at
`https://tangled.org/fcl.ohrg.org/rookery` with only `main`, and GitHub's `freecomputinglab/rookery` is a read-only
mirror. Every package restarts at 0.2.0. A release is downloadable at
`https://releases.ohrg.org/tangled/fcl.ohrg.org/rookery/<name>-<version>/<name>-<version>.tar.gz`, and rheo 0.7.0
selects it with `[packages.rookery] releases = "fcl.ohrg.org/rookery"`. The operator releases rheo 0.7.0 before
rookery 0.2.0, so the site may assume it.

## Goal

Readers see installation from releases (rheo ≥ 0.7.0), links to Tangled, and no "alpha / use at your own risk"
framing. The site builds with rheo 0.7.0.

## Decisions already made — do not re-derive

- The packages are no longer presented as alpha. Delete the warning and the `alpha-package` pill entirely, and
  don't replace them with a softer warning.
- Install config for readers: `[packages.rookery]` / `releases = "fcl.ohrg.org/rookery"`, rheo 0.7.0 or newer.
- The site itself keeps building from this checkout (`site/rheo.toml` `[packages.rookery] path = ".."`). Don't
  change that.
- **All prose you write or rewrite: load the `lachlanify` skill and write in that voice.** The site's register is
  short declarative sentences, second person where the page already addresses the reader, and present tense.

## Steps

Paths are relative to the repo root. Find every site by its anchor (`rg -n -F '<anchor>' <file>`), not by line
number.

1. **Packages index** `site/content/packages/index.typ`, `#idea(<alpha-packages>)`. Replace the whole idea:
   - Delete the alpha paragraph (anchor `The following packages are alpha software`) and the `dev` toml block
     (anchor `branch = "dev"`).
   - Write a short intro: these are the extension packages built on `@rookery/core`, each released on its own at
     0.2.0, all selected by the same `[packages.rookery] releases = "fcl.ohrg.org/rookery"` line (link to the
     getting-started setup with `@getting-started`, or whatever cross-reference form `reference.typ` uses for its
     `#setup` entries; check how other pages link to it).
   - Rename the label from `<alpha-packages>` to `<packages>`. Before renaming, run `rg -n 'alpha-packages' site`
     and update every reference.
   - Replace `#window(tagged: "alpha-package", limit: 1)` with a window over the new tag (step 2) that lists every
     package. Check `#window`'s parameters in `site/content/reference.typ` (`#reference(<window-reference>`); drop
     `limit: 1`.
2. **The eight package pages** `site/content/packages/{bibtex,cfps,meetings,pinboard,search,slipshow,timeline,todos}.typ`:
   in each opening `#idea(<rookery-…>, tag: "alpha-package", …)` (anchor `tag: "alpha-package"`, one per file),
   change the tag to `tag: "package"`.
3. **Tag colours** `site/content/_lib/template.typ`, the `TAG-COLORS` map: delete the `alpha-package:` entry and its
   two-line comment (anchor `Not a kind but a warning`). Run `rg -n 'tag-alpha-package' site` and delete the CSS
   custom property it names in `site/style.css` too. If `package` needs a pill colour to match the other kinds,
   add a `package:` entry in the same shape, reusing an existing CSS variable rather than inventing a palette.
4. **Source link** `site/content/_lib/template.typ`, the header `source-link` anchor (anchor
   `href: "https://github.com/freecomputinglab/rookery"`): point it at `https://tangled.org/fcl.ohrg.org/rookery`,
   change `aria-label: "Source on GitHub"` to `"Source on Tangled"`, and change the SVG to a neutral source mark,
   or Tangled's if one is easy to find. Update the comment above it (anchor `GitHub's own mark`) to match.
5. **Home page** `site/content/index.typ`: the link `https://github.com/freecomputinglab/rookery.ohrg.org`
   (text "itself a rookery") becomes `https://tangled.org/fcl.ohrg.org/rookery/tree/main/site`.
6. **Getting started** `site/content/reference.typ`, `#setup("getting-started"`: change
   `releases = "freecomputinglab/rookery"` to `releases = "fcl.ohrg.org/rookery"`, and say in one sentence that
   this needs rheo 0.7.0 or newer.
7. **Site pin** `site/rheo.toml`: `version = "0.6.4"` becomes `version = "0.7.0"`. In `site/build.sh`, the rheo
   download (anchor `releases/download/${RHEO_VERSION}`) moves to
   `https://releases.ohrg.org/tangled/fcl.ohrg.org/rheo/${RHEO_VERSION}/rheo-x86_64-unknown-linux-gnu.zip`, where
   `RHEO_VERSION` is `v0.7.0`. Keep the rest of the script.
8. **`site/readme.md`**: the `@rookery/core` link goes to the Tangled URL. Delete the stale paragraph about pinning
   to a remote branch (anchor `pins `@rookery/core` to a remote`) and its `releases = "freecomputinglab/rookery"`
   block. Replace them with one sentence: the site builds against this checkout's packages (`path = ".."`).

## Not this bird

- Fleshing out each package page's documentation (separate birds, which depend on this one).
- The footnote caution in `concepts.typ` and `reference.typ` (existing bird "Document import-free and note-style
  footnotes").
- Anything outside `site/`.

## Verify

```sh
rg -n 'alpha|branch = "dev"|freecomputinglab/rookery|0\.1\.[01]' site --glob '!build/**'   # no hits
rg -n 'tag: "package"' site/content/packages | wc -l                                       # 8
rg -n -F 'fcl.ohrg.org/rookery' site/content/reference.typ site/content/packages/index.typ  # hits in both
cd site && rheo compile . --html                                                            # succeeds
```

If the local `rheo` is older than 0.7.0 and refuses `version = "0.7.0"`, report that instead of reverting the pin.

Touches: site/content/packages/*.typ, site/content/_lib/template.typ, site/style.css, site/content/index.typ, site/content/reference.typ, site/rheo.toml, site/build.sh, site/readme.md