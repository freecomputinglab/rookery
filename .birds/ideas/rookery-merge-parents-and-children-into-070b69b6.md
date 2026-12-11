---
id: rookery-merge-parents-and-children-into-070b69b6
short-id: '07'
title: Merge parents and children into backlinks
priority: 2
labels:
- feat-idea-from
deps: []
closed: true
---
Lists a note's `from:` parents and children at the top of its Backlinks section, each marked with a "parent" or "child" chip, instead of in separate Parents and Children sections.

Touches: core/0.1.1/.marrow.typ, core/0.1.1/src/core.css, core/0.1.1/src/state.typ, core/0.1.1/demo/rheo/check.sh, core/0.1.1/demo/rheo/content/relations.typ

## Why

`#idea(.., from: (<a>, <b>))` records the ideas a note was produced from. Its minted page's footer currently shows them in a Parents section, and each parent's page shows the produced note in a Children section. Both sit beside the Backlinks section. The operator wants ONE list: parents first, then children, then ordinary backlinks, all in the Backlinks section, with each parent and child entry visibly marked as such.

All of this lives in `core/0.1.1/.marrow.typ`, inside the per-note footer build. Package code is git-ignored: always search with `rg --hidden --no-ignore` from the rookery root. Anchors (each one hit as of filing):

- `let section(class, role, title, body)`: the helper that renders one footer section (a `div` plus an `h2`).
- `let backlinks-part = if not use-backlinks`: the Backlinks section. It renders `back` (note ids that link here) as one `window(back.map(..), folded: true, unfurl: 1)` call, then `back-pages` (page-level backlinks) as page rows.
- `let parents-part`: the Parents section, from `let parents = rec.at("from", default: ())`.
- `let children-part`: the Children section, from `let children = produced-from.at(id, default: ())`. `produced-from` is the inverse map built earlier in the file (`let produced-from = (:)`).
- `if context-part != [] or backlinks-part`: where the parts are joined into the footer.
- `use-backlinks`, `use-parents`, `use-children`: each resolves the note's own `display-*` override against the document-wide default.

Facts that shape the design:
- `from:` never adds to a note's `links`, so a parent is an ordinary backlink only if its body ALSO links here in prose. The same goes for a child. Nothing dedupes across the three lists today.
- `#window` (`core/0.1.1/src/window.typ`, `^#let window(`) has no parameter for a label or badge on its summary line. The folded summary is built in `core/0.1.1/src/transclusion.typ` (`data-rookery: "window-summary"`). Do NOT add one. The marker sits beside the window, not inside it (step 3).
- The tag-pill shape is declared once in `core/0.1.1/src/core.css` (anchor `border-radius: var(--idea-tag-radius`). The footer section title rule is `[data-rookery="footer-title"]`. The footer's descriptive comment block sits above `[data-rookery="footer"] {` and names the current sections.

## Steps

1. Build the merged entry list in `.marrow.typ`, in this order, each id appearing ONCE, kept in its first (highest) group:
   - parents: `rec.at("from", default: ())`, only if `use-parents`;
   - children: `produced-from.at(id, default: ())`, only if `use-children`;
   - other backlinks: `back`, only if `use-backlinks`, minus any id already listed as a parent or child.
   Keep each group's existing internal order.
2. Render ONE Backlinks section (same `section(_c("backlinks"), "backlinks", [Backlinks], ..)` call), emitted when any of the three groups OR `back-pages` (still gated by `use-backlinks`) is non-empty. The body is, in order: the marked parent rows, the marked child rows, then the unmarked backlinks exactly as today (one `window(.., folded: true, unfurl: 1)` call), then the page rows exactly as today.
3. A marked row is one id rendered as `html.elem("div", attrs: (class: _c("relation-row"), data-rookery: "relation-row", data-relation: "parent"), marker + window(<id without prefix>, folded: true, unfurl: 1))`, where `marker` is `html.elem("span", attrs: (class: _c("relation") + " " + _c("relation-parent"), data-rookery: "relation"), "parent")`. Use "child" and `relation-child` for children. Strip the prefix the way the existing calls do (`.trim(_pfx(), at: start)`). Before writing step 2, build the demo once and compare the markup of a one-id `window(..)` against the existing array call. If the array call adds a wrapper that the per-id calls lack, make the marked rows match it.
4. Delete `parents-part` and `children-part` and their `section(..)` calls. Remove them from the join at `if context-part != [] or backlinks-part`.
5. Keep `display-parents` / `display-children` and the whole state/template/idea/window chain for them unchanged in behaviour: they now decide whether parents/children are pulled into the Backlinks list. Rewrite the comment above `_display-parents` in `core/0.1.1/src/state.typ` (anchor `Whether \`.marrow.typ\` should render the Parents section`) to say exactly that. Do not change the 13-key count in `_DISPLAY-KEYS`.
6. CSS in `src/core.css`, next to the footer rules:
   - `[data-rookery="relation-row"]`: `display: flex; align-items: baseline; gap: ..`, so the chip sits on the summary's line, and the window takes the remaining width (`flex: 1; min-width: 0` on the window side).
   - `[data-rookery="relation"]`: a small chip in the tag-pill shape. Reuse `--idea-tag-radius` and the tag pill's padding/size custom properties, through new `--idea-relation-*` properties that fall back to the `--idea-tag-*` ones. Muted colour from `--idea-date-color`, no per-target colour. Lowercase text as emitted; no uppercase transform.
   - Update the footer's descriptive comment block so it names Context and Backlinks only, and says that Backlinks lists parents, then children, then other backlinks.
7. In `demo/rheo/content/relations.typ`, make `negative-mathematics`'s body ALSO link one parent in prose (append a sentence ending `.. after @idea:vienna-circle.` to the body that starts `Produced from the tension between`), so dedupe is exercised.
8. Rewrite `demo/rheo/check.sh`'s block `# 38. \`from:\`` (anchor `38. \`from:\``) for the new shape:
   - `ideas/negative-mathematics.html` has a Backlinks section containing a `data-relation="parent"` row linking `vienna-circle.html` and one linking `frankfurt-school.html`;
   - `vienna-circle.html` appears exactly ONCE in that page's footer (dedupe); grep the footer region, not the whole page;
   - each parent's page has a `data-relation="child"` row linking `negative-mathematics.html`;
   - no page emits `>Parents</h2>` or `>Children</h2>`;
   - `ideas/pinned.html` has no `data-rookery="relation-row"` at all.
   Use the block's existing `note "..."` style.
9. Comments follow this repo's style: present tense, no tracker ids, no history.

## Non-goals

- No marker anywhere else: not on the idea's own title, not in tag pills, not on `@idea:x` links, not in windows outside the footer.
- Do not change `#window`, `transclusion.typ`, `_permalink-tab`, or `@rookery/search`.
- Do not remove the `display-parents` / `display-children` flags.

## VERIFY

1. From `core/0.1.1`: `just test` prints `units OK`.
2. From `core/0.1.1/demo/rheo`: `just check` prints `demo/rheo OK`, including the rewritten block 38.
3. `rg --hidden --no-ignore -c '\[Parents\]|\[Children\]' core/0.1.1/.marrow.typ` reports no matches.