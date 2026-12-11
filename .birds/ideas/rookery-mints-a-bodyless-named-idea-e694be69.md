---
id: rookery-mints-a-bodyless-named-idea-e694be69
short-id: e6
title: Mints a bodyless named idea
priority: 3
labels:
- fix-bodyless-named-idea
deps: []
closed: true
---
## Problem

A site that declares an idea by name but with no body, for example

```typst
#let person = idea.with(tag: "person")
#person(<handelman-matthew>, title: [Matthew Handelman])
```

compiles with no error, but it mints no idea under that name. A later
`@maths:handelman-matthew` (or `@idea:handelman-matthew` under the default
prefix) then fails with "label `<…:handelman-matthew>` does not exist in the
document". Adding an empty body (`#person(<handelman-matthew>, title: [..])[]`)
makes it work. Authors write bodyless declarations constantly: people, stub
ideas, works with no notes yet. So the one-positional form must mint a named,
referenceable idea too.

## Root cause (already researched, do not re-derive)

`#idea` in `core/0.1.1/src/idea.typ` takes its name and body through a single
argument sink (`..args`, read as `let pos = args.pos()`). It then decides which
positional is which **by count alone**:

```typst
let (name, body) = if pos.len() == 0 {
  (none, [])
} else if pos.len() == 1 {
  (none, pos.at(0))
} else {
  (pos.at(0), pos.at(1))
}
let named = name != none
```

With exactly one positional, that value is always taken as the **body**, even
when it is a `label`. So `name` stays `none` and `named` is `false`. The id is
then derived from a title/body slug instead of `_pfx() + _norm(name)`, and the
hidden anchor near the end of `#idea` (`figure([], kind: "rheo-idea-anchor"` …
`#label(id)`) is attached under that derived id, not under the name the author
gave. The label value itself gets rendered as the body.

## The fix (decided)

In the `pos.len() == 1` branch, **discriminate on type**: if the lone
positional is a `label`, it is the name and the body is empty content `[]`.
Anything else (content, a string) keeps its current meaning as the body.

```typst
} else if pos.len() == 1 {
  if type(pos.at(0)) == label { (pos.at(0), []) } else { (none, pos.at(0)) }
}
```

Why only `label` and not `str`: string names are legal in the two-positional
form (`#idea("x")[]` appears in the tests), but a lone string is currently a
valid *body* (`#idea("some text")`). Reinterpreting it would silently change
existing documents. A label can never sensibly be a body, so treating a lone
label as a name breaks nothing.

The empty body `[]` is the same value the zero-positional branch already
uses. Empty-bodied named ideas are already supported: `units.typ` pins a
`_join` crash that `#idea("x")[]` once caused. So no downstream code needs to
change.

## Steps

1. Open `core/0.1.1/src/idea.typ`. Locate the branch:

   ```
   rg -n 'let \(name, body\) = if pos.len\(\) == 0' /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1
   ```

   One hit, `core/0.1.1/src/idea.typ` line ~151, inside `#let idea(level: 1, title: none` …
   Replace the `pos.len() == 1` arm as shown in *The fix* above.

2. Update the comment directly above the `assert(pos.len() <= 2` guard, the one
   beginning "Variadic, not a plain positional". Its sentence about the sink
   letting the body be absent currently mentions only `#idea(title: [T])` with
   zero positionals. Add that a lone label is read as the name with an empty
   body (`#idea(<x>, title: [T])`), and that a lone non-label stays the body.
   Follow the repo's comment style (`CLAUDE.md` → "Comment style"): describe
   the present shape and why. Do not say what it used to do, and never mention
   a bird or issue.

3. Open `core/0.1.1/test/units.typ`. Locate the fixture:

   ```
   rg -n 'three legal positional shapes' /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1
   ```

   One hit, `test/units.typ` line ~112, the section
   `// ---- #idea — the three legal positional shapes still compile`.
   Rename it to **four** shapes, extend its comment to list "a name with no
   body", and add inside the same `#context { … }` block:

   ```typst
   let _named-bodiless = idea(<idea-units-named-bodiless>, title: [Some Title])
   ```

4. Directly after that `#context { … }` block, add a new section that pins the
   actual regression: the bodyless named idea's label must resolve. The idea
   must be placed in the document (not only bound to a `let`) for its label to
   exist, so:

   ```typst
   // ---- #idea — a name with no body still mints its label ----------------
   #idea(<idea-units-minted-bodiless>, title: [Bodiless])
   #context assert.eq(
     query(label("idea:idea-units-minted-bodiless")).len(),
     1,
     message: "a bodyless #idea(<name>) must mint the label <idea:name>",
   )
   ```

   UNCERTAIN: this assumes the default prefix `idea` applies in `units.typ`,
   which is compiled without `#show: rookery`, and that exactly one element
   carries the label. Before trusting the assertion, confirm it FAILS
   without step 1's change (temporarily revert the arm, run `just test`, then
   restore it). If the count is not 1 with the fix in place (e.g. the
   anchor and the figure both carry it), assert `> 0` instead via
   `assert(query(…).len() > 0, message: …)`. If the prefix differs, read
   `_pfx()` in `core/0.1.1/src/state.typ` (`#let _pfx() = _prefix.final() + ":"`)
   and use whatever prefix the existing `<idea-units-legal-named>` fixture
   mints under.

## Non-goals

- Do NOT touch `core/0.1.0/`. It is a released version and has the same code;
  leave it as it is.
- Do NOT bump `typst.toml`'s version or create a `core/0.1.2/`. This is a fix in
  place to 0.1.1.
- Do NOT reinterpret a lone **string** positional as a name (see *The fix*).
- Do NOT change `ideate`, `hyperlink`, `window`, the registry (`data.typ`) or
  id derivation. The one-arm change above is the whole code fix.
- Do NOT add a README for `core`. None exists and none is needed here.

## VERIFY

1. `cd /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1 && just test` prints `units OK`.
2. With step 1's arm temporarily reverted, the same `just test` fails on the
   new "must mint the label" assertion. Restore the fix afterwards and re-run
   (1).
3. `rg -n 'type\(pos.at\(0\)\) == label' /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1/src/idea.typ`
   has one hit.
4. `cd /home/lox/code/_tangled/fcl.ohrg.org/rookery && just build` succeeds.

## Human follow-up (not part of VERIFY)

The downstream consumer is `waterline/sites/maths.ohrg.org`, whose `rheo.toml`
pulls `[packages.rookery]` from `https://github.com/freecomputinglab/rookery` on
branch `dev`. The flight's edits reach it only after this lands and is pushed to
`dev`, which the human does. Once it is pushed, `rheo compile .` in that site
should succeed with `#person(<handelman-matthew>, title: [Matthew Handelman])`
written without `[]`.

Touches: core/0.1.1/src/idea.typ, core/0.1.1/test/units.typ