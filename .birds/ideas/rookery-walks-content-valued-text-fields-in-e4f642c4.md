---
id: rookery-walks-content-valued-text-fields-in-e4f642c4
short-id: e4
title: Walks content-valued text fields in plain-text walkers
priority: 3
labels:
- fix-plain-text-math-op
deps: []
closed: true
---
## Problem

Any idea whose body or title contains a math operator such as `log`, `max`, `arg`, `sin` or `lim` fails the whole compile:

```
error: element sequence has no method `replace`
  ┌─ src/pure.typ:467:37
  #let _body-plain-with(c, resolve) = _body-text-with(c, resolve).replace(regex("\s+"), " ").trim()
```

Found in the waterline site, where a titleless note minted by `#ideate` has the paragraph text `Setting $lambda = log w$ gives ...`. `#idea` derives that note's title from its body through `_derived-title` → `_body-plain-with` → `_body-text-with`.

**Cause (measured, not guessed).** Both plain-text walkers in `core/0.1.1/src/pure.typ` have a branch `c.has("text") { c.text }` that assumes every `text` field is a `str`. For `text` and `raw` it is. For `math.op` (what `log`, `max`, `sin` … are inside `$…$`), the `text` field is **content**. You can check this: a Typst file containing `#metadata(type($log x$.body.children.first().text)) <x>` reports `content`. Joining that content with the surrounding strings produces a content sequence, and the later `.replace(...)` call on it errors.

**Decision.** When `.text` is not a `str`, recurse into it with the same walker instead of returning it. That way `$lambda = log w$` contributes `λ = log w`, and a search for a word next to the math still finds the note. Dropping math entirely was considered and rejected: it throws away text the author wrote, and equations already reach the walkers through their `.body` field (the `has("body")` branch), so they are not dropped today.

Only `core/0.1.1` is in scope. `core/0.1.0` has the same lines but is the tagged release `core-0.1.0`, so leave it alone.

## Sites

All paths are relative to the package directory `core/0.1.1/` inside the flight.

1. **`_plain-with`** in `src/pure.typ` (around line 339). Anchor:
   `rg -n '\} else if c.has\("text"\) \{ c.text$' core/0.1.1/src` → one hit, the line `  } else if c.has("text") { c.text` inside `#let _plain-with(c, resolve) = {`.
2. **`_body-text-with`** in `src/pure.typ` (around line 447). Anchor:
   `rg -n 'c.has\("text"\) \{ c.text \} else if c.func\(\) == smartquote' core/0.1.1/src` → one hit, inside `#let _body-text-with(c, resolve) = {`.
3. **The banner comment above `_plain-with`** (around line 326). Anchor:
   `rg -n 'A math equation still contributes nothing' core/0.1.1/src` → one hit. This sentence is wrong (equations recurse through `.body`) and becomes more wrong after this change.
4. **Unit fixture** `test/units.typ`. Anchor:
   `rg -n 'assert.eq\(_derived-title\(\[Short body' core/0.1.1/test` → one hit (around line 617), in the `_derived-title` section. `_plain`, `_body-plain` and `_derived-title` are already imported at the top of that file.

If an anchor has no hit, widen the search to the flight root. If it still has none, report the miss and stop. Do not guess.

## Steps

1. At site 1, change the branch so a non-string `text` is walked:
   ```typst
   } else if c.has("text") { if type(c.text) == str { c.text } else { _plain-with(c.text, resolve) }
   ```
   Keep the surrounding `} else if …` chain exactly as it is.
2. At site 2, do the same with the body walker:
   ```typst
   } else if c.has("text") { if type(c.text) == str { c.text } else { _body-text-with(c.text, resolve) } } else if c.func() == smartquote {
   ```
3. At site 3, replace the sentence `A math equation still contributes nothing.` with one sentence saying that a `text` field is not always a string (`math.op`, i.e. `log`/`max`/`sin` inside math, carries content there), so a content-valued one is walked like any other content. Keep it short. The project's comment style describes the code as it stands, not its history.
4. At site 4, add these assertions directly after the `Short body.` assertion, under a one-line `//` comment saying they cover math operators:
   ```typst
   #assert.eq(_plain([Setting $lambda = log w$ works]), "Setting λ = log w works")
   #assert.eq(_body-plain([Setting $lambda = log w$ works.]), "Setting λ = log w works.")
   #assert.eq(_derived-title([Take $max x$ now.]), "Take max x now.")
   ```
   **Uncertainty:** the exact spacing around the math is not verified. Typst may or may not put spaces between `λ`, `=`, `log` and `w` in the walked text. If an assertion fails only on whitespace, run the expression through `#metadata(...) <x>` and `typst eval 'query(<x>).map(it => it.value)' --in test/units.typ --root . --features html` (or temporarily `#panic(repr(...))`), then set the expected string to what the walker actually produces, as long as it contains `log` (or `max`) and has no doubled spaces. If the call **errors** instead of returning a string, the fix is wrong. Do not weaken the test.

## Non-goals

- Do not touch `core/0.1.0/` (tagged release).
- Do not add special rendering for other math elements (`frac`, `attach`, `root`, …). They keep contributing whatever the existing branches give them.
- Do not change `_join`, `_derived-title-with` or any caller.
- Do not fix `demo/pure/ligaments.typ`. Its assertion `unfiltered ideas-view must bind the aggregate ideas key exactly once` already fails before this bird. Report it and leave it.

## VERIFY

Run from `core/0.1.1/` inside the flight:

1. `typst compile --features html --root . --format pdf test/units.typ /dev/null` exits 0. The new assertions are the proof.
2. `typst compile --features html --root . --format pdf --input rookery-exclude=c --input rookery-include=a test/inputs.typ /dev/null` exits 0.
3. `rg -n 'A math equation still contributes nothing' src` prints nothing.
4. `rg -c 'type\(c.text\) == str' src/pure.typ` prints `2`.

(`just test` also compiles `demo/pure/ligaments.typ`, which already fails as described in Non-goals. Do not use `just test` as the pass/fail signal.)

## Human follow-up after landing

Waterline resolves `@rookery` from this checkout at bookmark `dev` (its build logs `@rookery resolves from /home/lox/code/_tangled/fcl.ohrg.org/rookery at branch dev`). Once this lands and `dev` points at it, `just dev` in waterline should compile again. A flight cannot check that.

Touches: core/0.1.1/src/pure.typ, core/0.1.1/test/units.typ