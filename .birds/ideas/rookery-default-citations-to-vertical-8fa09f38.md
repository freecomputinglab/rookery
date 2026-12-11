---
id: rookery-default-citations-to-vertical-8fa09f38
short-id: 8f
title: Default citations to vertical
priority: 3
labels:
- feat-citations-default-vertical
deps: []
closed: true
---
Touches: core/0.1.1/src/template.typ, core/0.1.1/src/state.typ, core/0.1.1/src/core.css, core/0.1.1/demo/sidenotes/content/lib.typ, core/0.1.1/demo/sidenotes/content/mixed.typ, core/0.1.1/demo/sidenotes/check.sh, core/0.1.1/demo/sidenotes/geom.sh, core/0.1.1/demo/rheo/check.sh

## Goal

In `@rookery/core`, `#show: rookery.with(..)` takes two margin-note settings, `footnotes:` ("vertical" | "horizontal") and `citations:` (`auto` | "vertical" | "horizontal"). Today `citations: auto`, the default, COPIES whatever `footnotes:` resolved to, so a site that sets only `footnotes: "horizontal"` also gets every `@key`/`#cite` citation as a margin note. That coupling is wrong. After this change:

- `citations: auto` resolves to `"vertical"`, always, whatever `footnotes:` says. Citations become margin notes ONLY when a project writes `citations: "horizontal"` explicitly.
- `footnotes:` keeps its current default (`"vertical"`) and behaviour. Do not change it.
- A citation written INSIDE a footnote (`#footnote[... @key ...]`) belongs to that footnote. Its full reference, which `_fn-side` (state.typ) gathers into a `data-rookery="sidenote-refs"` span at the end of the footnote's own margin note, must show whenever FOOTNOTES are horizontal, not only when citations are. Today core.css shows that span only under `citations: "horizontal"`, so under the new default a horizontal footnote would lose its trailing reference.

The motivating site is waterline's blog post `birdkeeping`: its template sets `footnotes: "horizontal"` and no `citations:`, and its one citation lives inside a footnote. It should keep that footnote, with its reference, in the margin, without the site ever opting citations into horizontal.

## Steps

1. **Break the coupling.** In `core/0.1.1/src/template.typ`, inside `#let rookery(`, find:

   ```
   rg -n 'if citations == auto \{ footnotes \}' core/0.1.1/src
   ```

   One hit, `template.typ:710` at filing. Replace that line with
   `let citations = if citations == auto { "vertical" } else { citations }`, and rewrite the two-line comment directly above it (it starts `// \`auto\` follows \`footnotes:\``) to say that `auto` means vertical: citations only go to the margin when a project asks for it, and a citation inside a footnote rides with that footnote regardless. Keep `citations: auto` as the parameter default (`rg -n '^  citations: auto,' core/0.1.1/src/template.typ`, one hit) and keep the assert that accepts `auto` (`rg -n 'citations == auto or citations == "vertical"' core/0.1.1/src`, one hit): do not change either.

2. **Fix the doc banner.** In the same file, the comment block above `#let rookery(` describes `citations:`. Find it with `rg -n '`auto` \(the default\) follows `footnotes:`' core/0.1.1/src` (one hit, template.typ:491). Rewrite that sentence and the one after it ("so a project setting only `footnotes:` keeps the old all-or-nothing behaviour") so they say: `auto` (the default) is vertical; set `citations: "horizontal"` to put citations in the margin; a citation written inside a `#footnote` is part of that footnote and shows its full reference at the end of the footnote's margin note whenever `footnotes:` is horizontal. Follow the repo CLAUDE.md comment style: describe the present, never "used to" / "no longer".

3. **Fix the state comment.** In `core/0.1.1/src/state.typ`, above `#let _citation-mode`, find `rg -n 'resolves to `_footnote-mode`' core/0.1.1/src` (one hit, state.typ:325). Rewrite that comment's clause so it says `citations: auto` (template.typ) resolves to "vertical", and the two states are independent. Leave the `state(...)` line itself untouched.

4. **Show a footnote's trailing references under footnote mode.** In `core/0.1.1/src/core.css`, find the comment `rg -n 'Typst emits this element in every mode; only' core/0.1.1/src` (one hit, core.css:1942 at filing), above the `[data-rookery="sidenote-refs"] {` base rule. The `@media (min-width: 769px)` block right after it contains TWO rules, each starting `:root:has([data-rookery="mode"][data-rookery-citations="horizontal"])` — one ending `[data-rookery="sidenote-refs"]`, one ending `[data-rookery="sidenote-ref"]`. In BOTH, change `data-rookery-citations="horizontal"` to `data-rookery-footnotes="horizontal"`. Change nothing else in those selectors. Update the comment above so it says `footnotes: "horizontal"` turns it on, since the span is part of the footnote's own margin note. Do NOT touch the separate rule `[data-rookery="sidenote"] [data-rookery-cite] {` (it hides a citation's own nested margin note inside a footnote and stays as is), nor any other `data-rookery-citations` rule in the file.

5. **Keep horizontal-citation coverage in the sidenotes demo.** In `core/0.1.1/demo/sidenotes/content/lib.typ`, find `rg -n '#let demo\(citations: auto' core/0.1.1/demo` (one hit). Change the default to `#let demo(citations: "horizontal", doc) = {`, so `index.typ` and `blocks.typ` keep exercising horizontal citations explicitly. Update the comment above it if it claims the default follows `footnotes:`.

6. **Make `mixed.typ` exercise the new default.** In `core/0.1.1/demo/sidenotes/content/mixed.typ`, find `rg -n 'demo.with\(citations: "vertical"\)' core/0.1.1/demo` (one hit). Change it to `#show: demo.with(citations: auto)` — `auto` passed through to `rookery()` now resolves to vertical, so the page's marker stays `data-rookery-citations="vertical"`. Then, inside the `#idea("mixed-note", ...)` body, AFTER the existing paragraph, add a second paragraph containing a footnote that cites Lamport, and whose text begins with the word `Citing` (check.sh keys on that word):

   ```
   A second paragraph whose footnote#footnote[Citing @lamport1994 inside a
   footnote, so its full reference rides at the end of this margin note even
   though citations on this page are vertical.] carries a citation of its own.
   ```

   Update the heading/prose of that page if it says citations are vertical "since this page sets `citations: \"vertical\"`" — say it is the default instead.

7. **Update `demo/sidenotes/geom.sh`.** Find the mixed page's JS comment `rg -n 'No sidenote-refs span computes visible here' core/0.1.1/demo` (one hit, geom.sh:290) and the Python check `rg -n 'citations: \\"vertical\\" never shows one' core/0.1.1/demo` (one hit, near geom.sh:569). Invert that check: every entry of `mx["refsSpans"]` must be `"block"` and the list must be non-empty (the new Lamport footnote's span), with a failure message saying a footnote's references follow `footnotes:`. Rewrite the JS comment to match. Also reword the comment block starting `# \`mixed.html\` (\`content/mixed.typ\`): \`citations: "vertical"\` overrides` (one hit) to say mixed.html leaves `citations:` at its default. Leave the other `mx[...]` assertions (footnote note block, citation note none, References visible, Footnotes none, link live) exactly as they are — the new default must still satisfy them. The JS `footnoteNote` query takes the FIRST non-cite sidenote in the box, which remains the existing footnote since you added the new one after it. Finally, the summary line printed at the end (`rg -n "geom: mixed.html's footnote note shows" core/0.1.1/demo`, one hit, geom.sh:643) may mention the override; reword it to "default" if so.

8. **Update `demo/sidenotes/check.sh` comments.** Find `rg -n 'the `citations: auto` default' core/0.1.1/demo/sidenotes` (one hit, check.sh:55) and reword the banner (f) so index.html's horizontal citations come from the demo wrapper's explicit `citations: "horizontal"` and mixed.html's vertical from the `auto` default. The assertions themselves (index.html citations "horizontal", mixed.html "vertical") stay unchanged. If the per-sidenote "Citing" loop (find `rg -n 'has_citing = "Citing" in sn_html' core/0.1.1/demo`) is restricted to one path and does not run on mixed.html, leave it restricted — do not widen it.

9. **Update `demo/rheo/check.sh`'s comment.** Find `rg -n 'follows$' core/0.1.1/demo/rheo/check.sh` or `rg -n 'checking the DEFAULT' core/0.1.1/demo/rheo` (one hit, check.sh:854). That project sets neither setting, so its assertion (`data-rookery-citations="vertical"`) is unchanged; reword the comment so it says `citations: auto` resolves to vertical, rather than that it follows `footnotes:`.

If any anchor above does not hit, widen the search to the repo root; if it is still missing, stop and report the miss — do not recreate or guess.

## Non-goals

- Do not change `footnotes:`'s default or its CSS.
- Do not add note-style (e.g. `chicago-notes`) bibliography detection — that is a separate spike; `chicago-notes` currently fails to compile under core and this bird does not touch that.
- Do not touch `.marrow.typ`: it reads `_citation-mode.final()`, which now simply holds "vertical" for an `auto` project.
- Do not touch `display-bibliography` logic; its `auto` already follows `_citation-mode`, so a vertical-citation page shows its References block, as intended.
- Do not edit anything outside this repository (waterline is a separate repo; see the follow-up below).

## VERIFY

Run from the repo root:

```
cd core/0.1.1/demo/sidenotes && just check
cd ../rheo && just check
```

Both must print no `FAIL:` lines and exit 0. Then:

```
grep -c 'data-rookery-citations="vertical"' core/0.1.1/demo/sidenotes/build/html/mixed.html
rg -n 'if citations == auto \{ "vertical" \}' core/0.1.1/src/template.typ
rg -n 'data-rookery-footnotes="horizontal"\]\)' core/0.1.1/src/core.css
```

The first prints at least 1; the second has one hit; the third's hits include the two sidenote-refs / sidenote-ref rules from step 4.

## Human follow-up after landing (not for the worker)

Waterline resolves `@rookery` from this repo's `dev` branch (`waterline/rookery/rheo.toml`: `repo = "/home/lox/code/_tangled/fcl.ohrg.org/rookery"`, `branch = "dev"`), so the flight's edits do not reach it until `dev` moves. After moving `dev`, reload `http://localhost:3000/ideas/birdkeeping.html`: its mode marker should read `data-rookery-footnotes="horizontal" data-rookery-citations="vertical"`, the Wajcman footnote should still sit in the margin with its reference at the end, and a References block should now appear under the note. Waterline's `_lib/template.typ` comment above `footnotes: "horizontal",` ("Footnotes and citations sit in the right margin on this site.") becomes stale and should say footnotes only.