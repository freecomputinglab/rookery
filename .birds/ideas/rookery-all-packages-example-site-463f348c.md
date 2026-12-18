---
id: rookery-all-packages-example-site-463f348c
short-id: '46'
title: All-packages example site
created-at: 2026-12-12T13:03:29+01:00
priority: 3
labels:
- feat-example-site
deps: []
closed: true
closed-at: 2026-12-18T10:36:06+01:00
---
## Goal

Create a new rheo project at `example/` (repo root, next to `site/`) that uses
**all nine** `@rookery` packages together in one small, invented rookery:
`core`, `search`, `timeline`, `todos`, `meetings`, `bibtex`, `slipshow`,
`pinboard` and `cfps`. No project in this repo does this today. Each package's
`demo/` exercises one or two packages, and `site/` documents all nine but only
uses `core` and `search` live. This example is meant to show how the packages
work together.

Touches: example/rheo.toml, example/Justfile, example/readme.md, example/content/**

## Where the shape comes from, and the privacy rule

The wiring copies the operator's personal rookery at
`/home/lox/code/waterline/rookery`. That repository is PRIVATE CONTENT.

- You MAY read these files for structure only (imports, show rules, config
  keys, function signatures): `/home/lox/code/waterline/rookery/rheo.toml`,
  `/home/lox/code/waterline/rookery/index.typ`, and files under
  `/home/lox/code/waterline/rookery/_lib/`.
- You MUST NOT open anything under `/home/lox/code/waterline/rookery/nest/`,
  and you MUST NOT open `references.bib`.
- You MUST NOT copy any note text, title, person name, venue, todo or meeting
  subject, citation key or tag value from waterline into `example/`. Every
  piece of content in `example/` is invented. Use a neutral theme, such as a
  fictional community garden, a reading group, or a small open-source project.
- Do not copy the waterline-only parts: fonts, `themes.css`, `palette.js`,
  the `templates/` dir, `@rheo/sitemap`, `@rheo/feeds`, `@rheo/contents-panel`,
  the reveal slide engine, the CSS-only `tabs` helper, and the `[inputs]` keys.

These waterline sites are the models. Each anchor was run at filing time and
hit exactly once. Line numbers are only hints.

| What | Find with | Landmark | Hint |
|---|---|---|---|
| One file importing every package | `rg -n 'import "@rookery/core:0.2.0": \*' /home/lox/code/waterline/rookery/_lib` | `_lib/rookery.typ`, whole file (9 lines) | line 2 |
| Prelude binds per-page constructors | `rg -n -F '= vertebra(ctx: rheo-context())' /home/lox/code/waterline/rookery/_lib` | `_lib/prelude.typ` | line 32 |
| Core show rule | `rg -n -F 'show: rookery.with(' /home/lox/code/waterline/rookery/_lib/template.typ` | inside the page show rule `vertebra` returns | line 1688 |
| Meetings constructor | `rg -n -F 'meeting: meetings(own, today: TODAY)' /home/lox/code/waterline/rookery/_lib` | inside `vertebra` | line 1998 |
| BibTeX reader | `rg -n -F '#let BIBTEX = bibtex(' /home/lox/code/waterline/rookery/_lib` | `_lib/template.typ` top level | line 1031 |
| cfps wrapper | `rg -n -F '#let cfps(' /home/lox/code/waterline/rookery/_lib` | `_lib/template.typ` | line 1071 |
| Timeline rail | `rg -n -F 'timeline-view((:), t, today: TODAY' /home/lox/code/waterline/rookery/_lib` | idea-page template | line 805 |
| Slipshow import | `rg -n -F 'slip, slip-rows, slipshow' /home/lox/code/waterline/rookery/_lib` | `_lib/slides.typ` | line 71 |
| Pinboard over a view | `rg -n -F 'rows => pinboard(' /home/lox/code/waterline/rookery/_lib` | `_lib/index.typ`, `index` function | line 64 |
| Todo table on the index | `rg -n -F 'context todo-table(' /home/lox/code/waterline/rookery/index.typ` | root `index.typ` | line 10 |

If an anchor has gone, widen the search to `/home/lox/code/waterline`. If it
is still missing, rely on the package readmes in this repo, which are the
authority on every signature. Do not guess an API.

## The wiring, already worked out

- Waterline puts all nine imports in one hub file, `_lib/rookery.typ`.
- `rheo.toml` sets `[spine] prelude = "_lib/prelude.typ"`. Rheo prepends the
  prelude to every page.
- The prelude does two things. First it calls
  `vertebra(ctx: rheo-context())`, which returns the per-page constructors
  `page`, `idea`, `todo`, `meeting` and `cfp`. Then it applies `#show: page`.
- `page` runs `show: rookery.with(..)`, including
  `bibliography: arguments(bytes(read("../references.bib")), style: ..)`.
- `meeting` is `meetings(own, today: TODAY)`. `cfp` comes from destructuring
  `cfps(kinds: ..)`.

Copy that shape, but keep it small: one `_lib/` with a hub, a prelude and a
template of a few dozen lines, not waterline's 2,000-line template.

## Steps

1. Read each package's readme for the signatures you will call:
   `core/0.2.0/readme.md`, `search/0.2.0/readme.md`, `timeline/0.2.0/readme.md`,
   `todos/0.2.0/readme.md`, `meetings/0.2.0/readme.md`,
   `bibtex/0.2.0/readme.md`, `slipshow/0.2.0/readme.md`,
   `pinboard/0.2.0/readme.md` and `cfps/0.2.0/readme.md`. Also read
   `site/rheo.toml` and `site/content/_lib/prelude.typ` for this repo's own
   prelude pattern. Two rules from the readmes matter here:
   - A project using `search` must import `@rookery/core` AND `@rookery/search`
     in its own files.
   - A project using `#todo-slipshow` must import `@rookery/slipshow:0.2.0` in
     its own files.
2. Write `example/rheo.toml` with these settings:
   - `version = "0.6.3"`. CI runs rheo 0.6.3, and the `path` source below
     needs at least 0.6.3. Do NOT use 0.7.0, because CI would reject it.
   - `content_dir = "content"`.
   - `formats = ["html"]`.
   - `[spine]` with `exclude = ["_lib/**"]` and
     `prelude = "_lib/prelude.typ"`.
   - `[packages.rookery]` with `path = ".."`, as `site/rheo.toml` does.
   - A comment above the `[packages.rookery]` table saying that a copy taken
     out of this repo replaces it with `releases = "fcl.ohrg.org/rookery"`,
     which needs rheo 0.7.0.
3. Write `example/content/_lib/rookery.typ`, a hub importing from all nine
   packages at `0.2.0`. `just check-versions` requires every
   `@rookery/x:0.2.0` spec to name an existing version, and all nine are at
   0.2.0.
4. Write `example/content/_lib/prelude.typ` and
   `example/content/_lib/template.typ`:
   - Pin `TODAY` to a fixed date (for example
     `datetime(year: 2026, month: 6, day: 1)`), so dated views build the same
     way every time. Do not read it from `sys.inputs`.
   - Apply `rookery.with(..)` with a bibliography read from
     `example/content/references.bib`.
   - Put a `search-modal` (or `search-bar`) in a header on every page.
5. Write `example/content/references.bib` with three or four invented entries.
6. Write the pages under `example/content/`. Each package must be visibly used
   at least once:
   - `index.typ`: a short intro, a `todo-table` over the todos, and a
     `filter-panel` (search) over the ideas.
   - Five to ten `#idea`s spread over two or three pages, with tags. Some
     should be dated through `timeline`. Some should cite the bib through
     `bibtex`'s `citation`.
   - Three or four `#todo`s with deps and a priority, and one
     `todo-slipshow` deck.
   - `meetings.typ`: two `#meeting`s, one before `TODAY` and one after.
   - `calls.typ`: one `venue` and two `#cfp`s, plus the cfps `panel`.
   - `board.typ`: a `pinboard` over a tag's ideas.
   - `deck.typ`: a `slipshow` built from a tag query.
   - A `timeline-view` somewhere, either a page of its own or the idea-page
     rail.
7. Write `example/Justfile` modelled on `site/Justfile`:
   - The `default` recipe only echoes usage. The root `just build` walks every
     nested Justfile and runs its default recipe, before the built packages
     have their `dist/`.
   - `watch` runs `rheo watch . --open --html`.
   - `build` runs `rheo compile . --html`.
8. Write `example/readme.md`, a few lines long. Say what the example shows and
   which page exercises which package, and give the `releases = ..` line for
   copying it out.
9. Follow the comment style in this repo's `CLAUDE.md` ("Comment style"):
   describe the present, no issue ids, one header comment per file.

## Non-goals

- Do NOT edit any package under `<pkg>/0.2.0/`. If a package needs a change to
  work here, stop and report it rather than patching it.
- Do NOT touch `.tangled/workflows/check.yml`. A separate bird adds the CI
  step.
- Do NOT edit `site/`.
- Do NOT add CSS beyond a handful of lines. The packages ship their own
  stylesheets.
- Do NOT add JS dependencies, `package.json` or a `flake.nix` to `example/`.

## VERIFY

Run from the repo root inside the flight:

1. Build the four packages that ship JS, so their `dist/` exists:
   `for p in search todos slipshow pinboard; do (cd $p/0.2.0 && just build) || exit 1; done`
2. `cd example && just build` exits 0, with no rheo or Typst errors.
3. `ls example/build/html/index.html example/build/html/meetings.html example/build/html/calls.html example/build/html/board.html example/build/html/deck.html`
   lists all five. If rheo uses a different output dir, use that one and
   report it.
4. `rg -o -N --no-filename '@rookery/[a-z]+:0\.2\.0' example/content | sort -u`
   prints nine lines, one for each package.
5. `just check-versions` passes.
6. Privacy check: `rg -n -i 'waterline' example/` prints nothing. Do not
   mention the private source anywhere in `example/`, readme included.