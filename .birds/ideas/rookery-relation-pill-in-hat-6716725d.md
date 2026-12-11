---
id: rookery-relation-pill-in-hat-6716725d
short-id: '67'
title: Relation pill in hat
priority: 3
labels:
- feat-relation-hat-pill
deps: []
closed: true
---
## Goal

On a minted note page, the Backlinks section lists the note's `from:` parents and children first, each as a `div.idea-relation-row` flex row with a "parent"/"child" chip placed *beside* a folded `#window`. The chip pushes those windows to the right, so they no longer line up on the left with the ordinary backlink windows below them.

Change it so the parent/child rows are plain folded windows, exactly like ordinary backlinks, and the word "parent" or "child" appears as a **pill inside the window's own hat** (the `idea-tab` span holding the id permalink, the tag pills and the date), right after the tag pills and before the date. Two new document-wide flags on `#rookery`, `show-parent-tag` and `show-child-tag` (both booleans, default `true`), turn the pill off for each role. The rows are still listed (that is `display-parents`/`display-children`, unchanged); the new flags only control the pill.

All paths are relative to `core/0.1.1/` in the rookery repo (the flight root contains `core/0.1.1/`). `core` is pure Typst + CSS with no build step and no JavaScript.

Touches: core/0.1.1/src/permalink.typ, core/0.1.1/src/transclusion.typ, core/0.1.1/src/window.typ, core/0.1.1/src/state.typ, core/0.1.1/src/template.typ, core/0.1.1/.marrow.typ, core/0.1.1/src/core.css, core/0.1.1/demo/rheo/check.sh

## Design decisions (already made — do not revisit)

- **The pill is a new argument to the one shared hat function**, `_permalink-tab`, not a fake tag. It must NOT use `data-rookery="tag"` or `_tags-attr`, because tag pills feed tag filtering; it uses `data-rookery="relation"`, the attribute the chip already uses.
- **`#window` gains one plain named argument `relation: none`** (accepted values `none`, `"parent"`, `"child"`). It is call-site context — only `.marrow.typ` knows that a given window is a parent — so it is NOT added to the `display:` dictionary or `_DISPLAY-KEYS`, and has no state of its own. It follows the precedent of `#window`'s existing plain `backlink: true` parameter.
- **`show-parent-tag` / `show-child-tag` are document-wide `#rookery` parameters backed by state**, threaded exactly the way the existing `syndicate` parameter is (a plain bool param, a bool assert, a `state(...)` in `state.typ`, a `.update(...)` in the template, a `.final()` read in `.marrow.typ`). Do not route them through the `display:` dictionary machinery either.
- `.marrow.typ` decides the role: it passes `relation: "parent"` to a parent row's window only when `show-parent-tag` is true (otherwise `relation: none`), likewise for children.

## Steps

1. **`src/permalink.typ` — `_permalink-tab`.** Locate: `rg -n '#let _permalink-tab\(id, href: auto' core/0.1.1/src` (one hit, `permalink.typ` ~line 160). Add a parameter `relation: none` to the signature. In the single parenthesised expression in its body, between the tag-pill `+ (if shown.len() == 0 ...)` term and the `+ (if date == none ...)` term, add one more term:
   ```typ
   + (if relation == none { [] } else {
     html.elem("span", attrs: (class: _c("relation") + " " + _c("relation-" + relation), data-rookery: "relation"), relation)
   })
   ```
   Keep it inside the existing parentheses — the comment there explains that a leading `+` on its own line is parsed as unary plus.

2. **`src/transclusion.typ` — `_window-content`.** Locate: `rg -n '#let _window-content\(id, rec, shown' core/0.1.1/src` (one hit, ~line 110). Add a named parameter `relation: none` to its signature. Inside, in the window-summary hat — locate `rg -n 'let summary = html.elem\(' core/0.1.1/src/transclusion.typ` (one hit, ~line 196) — pass `relation: relation,` to the `_permalink-tab(` call there (next to `date: date,`). Do NOT touch the second `_permalink-tab(` call in this file (~line 509, a nested idea-box header) — it has no relation context.

3. **`src/window.typ` — `#window`.** Locate the parameter list via `rg -n '  backlink: true,' core/0.1.1/src/window.typ` (one hit, ~line 144). Add `relation: none,` beside it. Add an assert near the other argument checks:
   ```typ
   assert(relation in (none, "parent", "child"),
     message: "@rookery/core: #window's `relation` must be none, \"parent\" or \"child\" — got " + repr(relation))
   ```
   Then forward it to the `_window-content(` call — locate `rg -n '#marker#_window-content\(id, rec' core/0.1.1/src/window.typ` (one hit, ~line 475) and append `, relation: relation` to its named arguments. If `#window` reaches `_window-content` through any other call in `src/` (`rg -n '_window-content\(' core/0.1.1/src`; there is another at `transclusion.typ` ~line 627 for nested windows), leave that other call alone — the pill belongs only to the outer window `.marrow.typ` asks for.
   The unknown-argument assert (`rg -n 'unknown.len\(\) == 0' core/0.1.1/src/window.typ`) needs no change, since `relation` is now a declared parameter; do not edit its message.

4. **`src/state.typ` — new state.** Locate: `rg -n '_display-children = state\(' core/0.1.1/src` (one hit, ~line 218). Directly after the `_display-parents`/`_display-children` pair, add:
   ```typ
   // Whether a parent/child window in a minted note's Backlinks wears a
   // "parent"/"child" pill in its hat. Default on, like the rows themselves.
   #let _show-parent-tag = state("rheo-idea-show-parent-tag", true)
   #let _show-child-tag = state("rheo-idea-show-child-tag", true)
   ```
   `src/lib.typ` re-exports `state.typ` with `*`, so nothing else is needed to export them.

5. **`src/template.typ` — thread the two flags like `syndicate`.** `rg -n 'syndicate' core/0.1.1/src/template.typ` lists every site (as of filing: 33, 137-138, 587, 677, 740). Mirror each one for both `show-parent-tag` and `show-child-tag`:
   - the inner function's positional parameter list (where `syndicate,` sits, ~line 33);
   - a `type(...) == bool` assert with a message in the same shape as `syndicate`'s (~line 137);
   - the `#rookery` named parameter with default `true` (where `syndicate: false,` sits, ~line 587);
   - the argument passed at the call site (~line 677, where `syndicate,` is passed positionally — keep the order identical to the parameter list);
   - `_show-parent-tag.update(show-parent-tag)` and `_show-child-tag.update(show-child-tag)` next to `_syndicate.update(syndicate)` (~line 740).

6. **`.marrow.typ` — use the hat pill instead of the chip row.**
   - Add `_show-parent-tag, _show-child-tag` to the long `#import "@rookery/core:0.1.1": ...` line (locate `rg -n '_display-parents, _display-children, _display-title' core/0.1.1/.marrow.typ`, one hit, line 92).
   - Next to `let display-parents = _display-parents.final()` (~line 112), add `let show-parent-tag = _show-parent-tag.final()` and `let show-child-tag = _show-child-tag.final()`.
   - Locate the chip helpers: `rg -n 'let marker\(role\)' core/0.1.1/.marrow.typ` (one hit, ~line 735; this text is deleted by this step). Delete both `let marker(role) = ...` and `let relation-row(bare-id, role) = ...` (the latter wraps `marker(role) + window(...)` in a `div` with `data-rookery: "relation-row"`). Replace them with:
     ```typ
     let relation-row(bare-id, role) = window(
       (bare-id,), folded: true, unfurl: 1,
       relation: if (role == "parent" and show-parent-tag) or (role == "child" and show-child-tag) { role } else { none },
     )
     ```
     The callers (`parent-rows` / `child-rows`, a few lines below) keep calling `relation-row(.., "parent")` / `relation-row(.., "child")` unchanged.
   - Update the comment just above `let parents = if not use-parents` (~line 714-720) where it says each entry is marked with a "parent"/"child" chip, so it says the window wears a "parent"/"child" pill in its hat (when `show-parent-tag`/`show-child-tag` allow). Follow the repo's comment style: describe the present only.

7. **`src/core.css`.**
   - Delete the three `[data-rookery="relation-row"]` rules and their comments (locate `rg -n 'data-rookery="relation-row"' core/0.1.1/src/core.css`, three hits ~690-710, plus the comment block starting "A marked Backlinks entry" just above).
   - Keep the `[data-rookery="relation"] {` rule (~line 719) as the pill's look, but scope its selector to the hat — `[data-rookery="tab"] > [data-rookery="relation"]` — and change its `font-size` to `var(--idea-relation-size, var(--idea-tag-size, var(--idea-label-size, 0.57rem)))` so it matches the hat's tag pill height (the hat is a one-line flex row; see the `[data-rookery="tab"] > [data-rookery="tag"] { font-size: ... }` rule, locate `rg -n 'var\(--idea-label-size, 0.57rem\)' core/0.1.1/src/core.css`). Add `min-width: 0; overflow: hidden; text-overflow: ellipsis;` like the tag pill. Rewrite its comment to describe it as the "parent"/"child" pill in a window's hat, still muted like the date, still falling back to `--idea-tag-*` properties.

8. **`demo/rheo/check.sh` — check 38.** Locate: `rg -n '^# 38\.' core/0.1.1/demo/rheo/check.sh` (one hit, ~line 955). Within that block only:
   - The parent assertion currently greps the footer for `data-relation="parent">.*href=...$parent.html`. Replace with a check that, in the footer of `ideas/negative-mathematics.html`, a line contains both `href="[^"]*$parent\.html"` and `data-rookery="relation"[^>]*>parent<`. Because the pill and the link are both in the same `<span class="idea-tab">`, they may or may not land on the same output line: flatten first, e.g. `footer "$H/ideas/negative-mathematics.html" | tr -d '\n' | grep -qE "href=\"[^\"]*$parent\.html\"[^<]*(<[^>]*>[^<]*){0,40}data-rookery=\"relation\"[^>]*>parent<"`. If that proves brittle, assert the two facts separately: the footer links `$parent.html`, and the footer contains `data-rookery="relation"[^>]*>parent<`.
   - Do the same for the child assertion (`>child<`, in `ideas/$parent.html`, linking `negative-mathematics.html`).
   - Keep the vienna-circle count==1 assertion and the no-`Parents`/`Children`-h2 assertion as they are.
   - Replace the final `pinned.html` assertion with: `ideas/pinned.html` contains no `data-rookery="relation"` at all.
   - Add: no generated page contains `data-rookery="relation-row"` — `if grep -rq 'data-rookery="relation-row"' "$H"; then note "a page still renders a relation-row chip"; fi`.
   - Update the block's leading comment so it says "each window wearing a parent/child pill in its hat" instead of "marked with a data-relation chip".

## Non-goals

- Do NOT add `relation` / `show-*-tag` to the `display:` dictionary, `_DISPLAY-KEYS`, `#idea`, or the `display-*` flag lists in assert messages.
- Do NOT add the pill to `#idea`'s own card hat (`src/idea.typ`), the minted page's own hat (`.marrow.typ` ~line 424), or the nested idea-box hat (`transclusion.typ` ~line 509).
- Do NOT change which notes are listed or their order (parents, children, plain backlinks, pages) or the dedupe logic.
- Do NOT touch any other package (`search`, `todos`, …) or add a demo toggle test for `show-parent-tag: false` — the demo keeps the defaults.
- Do NOT run `jj` or `git`.

## Verify

Run from `core/0.1.1/demo/rheo` (`rheo` is on PATH; the demo resolves `@rookery/core` from the checkout it sits in):

1. `just check` exits 0 and prints no `note`-reported failure — in particular check 38 passes with the new assertions.
2. `grep -c 'data-rookery="relation"' build/html/ideas/negative-mathematics.html` (adjust `build/html` to whatever `$H` is set to at the top of `check.sh`) prints at least 2, and `grep -c 'data-rookery="relation-row"' build/html/ideas/negative-mathematics.html` prints 0.
3. `rg -n 'relation-row' ../../src ../../.marrow.typ` prints nothing.
4. `rg -n 'show-parent-tag' ../../src/template.typ` shows the param, the assert and the update.