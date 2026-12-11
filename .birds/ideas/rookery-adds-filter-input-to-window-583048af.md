---
id: rookery-adds-filter-input-to-window-583048af
short-id: '58'
title: Adds display-filter to window
priority: 3
labels:
- window-filter-input
deps:
- blocked-by:rookery-makes-link-row-windows-read-as-windows-9637af73
closed: true
---
## What

Give `#window` two new named arguments so a list of windows can carry its own
filter controls, with no extra function to learn:

```typst
#window(tagged: "post", unfurl: 0,
  display-filter: true,
  display-filter-tags: ("systems", "reviews", "general"))
```

- `display-filter: true` wraps everything that `#window` call emits in one container
  and puts a text box above the windows.
- `display-filter-tags: (..)` adds one toggle pill button per named tag, beside the
  text box.

This bird emits MARKUP AND CSS ONLY. `@rookery/core` ships no JavaScript, by
design (see the repo's CLAUDE.md). The behaviour is wired by `@rookery/search`'s
script in a separate bird. So the controls must stay HIDDEN until a script marks
the container ready — a page without that script must never show a filter box that
does nothing.

Touches: core/0.1.1/src/window.typ, core/0.1.1/src/core.css, core/0.1.1/demo/rheo/content/tags.typ, core/0.1.1/demo/rheo/check.sh

Paths are relative to the rookery repository root. This bird depends on
"Makes a window bottomed out to a link read as a window", which added a
`data-rookery-window-link` marker and `data-rookery-tags` to link rows and edited
core.css; that is why it flies first.

## The markup contract (the search bird's script reads exactly this)

HTML/EPUB targets only. When `display-filter: true`:

```html
<div class="idea-window-filter" data-rookery="window-filter">
  <div class="idea-window-filter-controls" data-rookery="window-filter-controls">
    <input type="search" data-rookery="window-filter-input"
           placeholder="Filter" aria-label="Filter">
    <!-- one per tag in display-filter-tags, in the given order: -->
    <button type="button" class="idea-tag idea-tag-systems"
            data-rookery="window-filter-pill" data-rookery-filter-tag="systems"
            aria-pressed="false">systems</button>
  </div>
  <!-- then every <figure> this #window call would have emitted, unchanged,
       plus the combined References block if the call emits one -->
</div>
```

Build class names through `_c(..)` (e.g. `_c("window-filter")`, `_c("tag")`,
`_c("tag-" + t)`) and wrap the outer div's attrs in `_themed(..)`, like every other
container this package emits, so a configured class prefix and the theme reach it.
Use `html.elem` for every element. On a paged target, `display-filter` does nothing:
emit the windows exactly as today.

## Background you need

- `#window` is defined in `core/0.1.1/src/window.typ`: `rg -n '^#let window\(' core/0.1.1/src`.
  Its named parameters are declared in that signature; unknown named args are
  rejected via `rg -n 'let unknown = args.named' core/0.1.1/src` (~line 200) —
  declaring the two new params in the signature is what makes them accepted.
- Argument asserts sit just after the signature, in the same style as
  `rg -n "#window's \`foldable\` must be a bool" core/0.1.1/src`.
- The output loop is `rg -n 'for id in full-ids' core/0.1.1/src` (~line 360). It
  emits one `figure(kind: WK, ..)` per window, and after the loop a combined
  bibliography block inside `if combine-bib {` (`rg -n '^  if combine-bib \{' core/0.1.1/src/window.typ`).
  Wrap the loop AND that trailing block together: bind them to one content value
  (e.g. `let out = { for ... ; if combine-bib {...} }`) and emit either `out` or
  the container holding the controls then `out`.
- `_target()` returns `"html"`, `"epub"`, or a paged target; see how
  `_window-link` in permalink.typ branches on it.

## Steps

1. Add parameters `display-filter: false` and `display-filter-tags: ()` to `#window`,
   with a comment each, placed right after the other `display-*` parameters in the
   signature (`rg -n '  display-label: auto,' core/0.1.1/src/window.typ`, one hit).
   They are named `display-*` to read as part of the same outward API, but they are
   PLAIN named arguments: do NOT add `filter` or `filter-tags` to `_DISPLAY-KEYS`
   (pure.typ), to the `display:` dictionary, to `_display-final`/`_resolve-display`,
   or to `#rookery`/`#idea`. They are not document-wide settings and do not default
   to `auto` — `display-filter-tags` is not even a boolean. The unit test that counts
   the display keys must keep passing unchanged.
2. Assert: `display-filter` is a bool; `display-filter-tags` is an array of strings;
   and a non-empty `display-filter-tags` with `display-filter: false` panics with a
   message beginning `@rookery/core: #window's \`display-filter-tags\` needs \`display-filter: true\``.
3. Restructure the output as described above so that, on HTML/EPUB with
   `display-filter: true`, it is wrapped in the container with the controls first.
   With `display-filter: false` (the default) the emitted content must be byte-for-byte
   what it is today — no wrapper.
4. core.css: add rules, with a short comment, that
   - hide the controls until a script marks the container ready:
     `[data-rookery="window-filter"]:not([data-rookery-ready]) > [data-rookery="window-filter-controls"] { display: none; }`;
   - lay the controls out as a wrapping flex row with a small gap and a bottom
     margin;
   - shape each pill like the tag pills in a window's tab (reuse the same
     properties as the `[data-rookery="tab"] > [data-rookery="tag"]` rule — find it
     with `rg -n '^\[data-rookery="tab"\] > \[data-rookery="tag"\] \{' core/0.1.1/src/core.css`,
     one hit, ~line 1563),
     plus `cursor: pointer`, a `border: none`, and a visibly different pressed state
     on `[aria-pressed="true"]` (e.g. an outline or stronger background);
   - give `[data-rookery="window-filter"] figure[hidden]` `display: none`.
5. Demo: in `core/0.1.1/demo/rheo/content/tags.typ` (a page already about tags;
   open it to see which tags its notes carry), add one
   `#window(tagged: .., unfurl: 0, display-filter: true, display-filter-tags: (..))`
   using two tags that notes on that page actually carry.
6. `core/0.1.1/demo/rheo/check.sh`: add checks, in the script's existing
   `note "..."` style, that the built `tags.html` contains
   `data-rookery="window-filter"`, `data-rookery="window-filter-input"`, and one
   `data-rookery-filter-tag="<tag>"` per tag used in step 5.

## Do NOT

- Do not write any JavaScript, and do not add `data-rookery-ready` from Typst.
- Do not change what a `#window` without `display-filter: true` emits.
- Do not add URL-state syncing or an any/all match option — deliberately out of
  scope.
- Do not touch `core/0.1.0/`, `.marrow.typ`, or the search package.

## VERIFY

From the rookery repo root:

1. `cd core/0.1.1 && just test` — prints `units OK`.
2. `cd core/0.1.1/demo/rheo && rheo compile . && bash check.sh` — exits 0, no
   `FAIL:` lines.
3. `rg -c 'data-rookery="window-filter"' core/0.1.1/demo/rheo/build/html/tags.html`
   prints 1.
4. `rg -l 'data-rookery="window-filter"' core/0.1.1/demo/rheo/build/html` lists
   `tags.html` and no other page.