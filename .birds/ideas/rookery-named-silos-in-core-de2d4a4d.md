---
id: rookery-named-silos-in-core-de2d4a4d
short-id: de2
title: Named silos in core
created-at: 2026-12-26T17:45:56+01:00
priority: 4
labels:
- silos
deps: []
closed: true
closed-at: 2026-12-26T19:59:47+01:00
---
## Goal

Add **named silos** to `@rookery/core`: a per-build way to split a rookery's ideas into named groups (e.g. `public`, `private`) and compile only the admitted groups. This is an **allow-list**: the build names the silos it admits, and every idea is classified into exactly one silo. An idea that matches no silo lands in the silo marked `fallback`. If no fallback exists, the build panics. Forgetting to tag an idea must hide it, never publish it.

It is built on the exclusion gate core already has. An excluded idea is **absent**, not hidden: no figure, metadata, registry entry, label, minted page, search row, feed beacon or backlink.

## Background (already true in the code, read before starting)

- The gate lives in `#idea`, in `packages/core/0.2.2/src/idea.typ`. Find it with `rg -n 'THE EXCLUSION GATE' packages/core/0.2.2/src` (one hit, ~line 206). Below the comment, `let excluded = _resolve-excluded(exclude-tags)` then `if tags.keys().any(t => t in excluded) { return { ... } }`. The return branch pushes a named idea's id onto `_excluded-ids` so `#hyperlink`, `#window` and `#idea-body` can tell "excluded" from "typo".
- **The gate must stay context-free.** Read the long comment above it and `rg -n 'WHY THIS ONE MAY BE A' packages/core/0.2.2/src` (state.typ ~431). Structural walks look for the idea marker before realization, so the exclusion decision may read only plain arguments and `sys.inputs`, never a `state` or `#context`. So silos CANNOT be a `rookery.with(..)` option. They are a plain `#idea` argument that a consumer binds once in its prelude with `idea.with(silos: ..)`.
- `tags` at the gate already includes `base-tags` and `tag`: `rg -n 'let tags = _merge-base-tags' packages/core/0.2.2/src` (idea.typ ~157) runs before the gate. `#idea`'s signature (`rg -n '^#let idea\(' packages/core/0.2.2/src`, idea.typ ~72) already has `kind: none`.
- `_input-tags(key)` in `packages/core/0.2.2/src/base.typ` (`rg -n '#let _input-tags' packages/core/0.2.2/src`, ~103) reads a comma-separated `sys.inputs` key into an array. `_resolve-excluded` (~115) is right below it. Reuse `_input-tags`.
- Core 0.2.2 is the unreleased dev version (the newest release is 0.2.1, see the `## Versioning` section of the repo-root `CLAUDE.md`), so edit `packages/core/0.2.2` in place. Do not create a new version directory.

## API to implement (decided, do not redesign)

```typ
#let idea = idea.with(silos: (
  public:  (tags: ("public",)),
  private: (fallback: true),
))
```

- New `#idea` parameter `silos: none`. When not `none`, it is a dictionary from silo name to an entry with only these optional keys: `tags` (array of tag names), `kinds` (array of kind strings), `fallback` (bool). Any other key, or more than one `fallback: true`, panics with a message starting `@rookery/core: silos`.
- Selection comes from `--input rookery-silo=<name>[,<name>...]`, read with `_input-tags("rookery-silo")`. **No input (empty array) means no silo filtering**: dev builds see everything.
- Classification, only when a selection is active: walk `silos` in dictionary order. The idea's silo is the first entry where the idea's tag keys intersect `tags`, or `kind` is in `kinds`. If none matches, use the fallback entry's name. If there is no fallback, panic: `@rookery/core: silos: idea '<name or title>' matches no silo and no silo is marked fallback`.
- An idea is excluded when a selection is active and its silo is not in the selection.
- When a selection is active and `silos` is `none`, panic: `@rookery/core: silos: rookery-silo is set but this idea was minted without silos:`. This fails closed for any minting path the consumer forgot to bind.

## Steps

1. In `packages/core/0.2.2/src/base.typ`, below `_resolve-excluded`, add a pure function `_silo-excluded(silos, tag-keys, kind, who)` that returns `true` or `false` per the rules above (`who` is only used in panic messages). Validate the dictionary shape here. No `context`, no `state`.
2. In `idea.typ`, add `silos: none` to `#idea`'s parameters, next to `exclude-tags: ()`. Change the gate condition to `tags.keys().any(t => t in excluded) or _silo-excluded(silos, tags.keys(), kind, <name-or-title>)`, so silo exclusion takes the existing return branch unchanged.
3. Make sure `_silo-excluded` is reachable from `/src/lib.typ` the way `_resolve-excluded` is (test/inputs.typ imports `_input-tags, _resolve-excluded` from `/src/lib.typ`). Mirror however those two are exported.
4. Add `packages/core/0.2.2/test/silos.typ`, modelled on `test/inputs.typ` (same header style, `#import "/src/lib.typ": ...`, `assert.eq`). It is compiled with `--input rookery-silo=public`. Assert on `_silo-excluded`: a `public`-tagged idea is admitted, an untagged one goes to fallback `private` and is excluded, a `kinds` match works, and the first matching entry wins when an idea matches two. Then place one named idea tagged `public` and one untagged named idea using `idea.with(silos: ..)`, and assert inside `#context` that `_excluded-ids.final()` contains the untagged one's id and not the public one's.
5. In `packages/core/0.2.2/Justfile`, recipe `test:` (`rg -n 'rookery-exclude=c --input rookery-include=a' packages/core/0.2.2/Justfile`), add a line after that one:
   `typst compile --features html --root . --format pdf --input rookery-silo=public test/silos.typ /dev/null`
6. Panic cases. `packages/core/0.2.2/test/panics.sh` has `expect_panic() {   # $1 = file, $2 = substring` and cannot pass `--input`. Extend it so any arguments after `$2` are passed through to `typst compile` (`shift 2` then `"$@"`), keeping existing calls working. Add two fixtures and calls:
   - `test/panic-silos-unmatched.typ`: `silos: (public: (tags: ("public",)))` with no fallback, an untagged idea; call with `--input rookery-silo=public`, expect `matches no silo`.
   - `test/panic-silos-unbound.typ`: a plain `idea` with no `silos:`; call with `--input rookery-silo=public`, expect `minted without silos`.
7. Document it. In `packages/core/0.2.2/readme.md`, add a `## Silos` section immediately before `## Syndication` (`rg -n '^## Syndication' packages/core/0.2.2/readme.md`). Cover the `idea.with(silos: ..)` binding, `--input rookery-silo=`, the classification rules, the fallback and panic behaviour, and that excluded ideas are absent (link text from `#hyperlink` survives without the link; `#window` drops them). State the known limit: an `@idea:x` markup reference to an excluded idea is a hard Typst "label does not exist" error that cannot be intercepted, so links that may cross a silo must use `#hyperlink`, `#window` or `#idea-href`.

## Non-goals

- Do NOT change `exclude-tags`, `rookery-exclude`, `rookery-include` or `invisible-tags` behaviour. Silos sit beside them.
- Do NOT add a `rookery.with(silos: ..)` option or read silos from any `state`.
- Do NOT add boundary modes (error vs strip on references to excluded ideas). That is a separate bird.
- Do NOT touch any other package or `packages/core` versions other than 0.2.2.

## VERIFY

1. `cd packages/core/0.2.2 && just test` ends with `units OK`.
2. `cd packages/core/0.2.2 && sh test/panics.sh` exits 0 (it is also run by `just test`).
3. `rg -n '^## Silos' packages/core/0.2.2/readme.md` prints one hit.

Touches: packages/core/0.2.2/src/base.typ, packages/core/0.2.2/src/idea.typ, packages/core/0.2.2/src/lib.typ, packages/core/0.2.2/test/silos.typ, packages/core/0.2.2/test/panics.sh, packages/core/0.2.2/test/panic-silos-unmatched.typ, packages/core/0.2.2/test/panic-silos-unbound.typ, packages/core/0.2.2/Justfile, packages/core/0.2.2/readme.md