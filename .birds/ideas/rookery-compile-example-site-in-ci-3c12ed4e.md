---
id: rookery-compile-example-site-in-ci-3c12ed4e
short-id: 3c
title: Compile example site in CI
created-at: 2026-12-12T13:03:33+01:00
priority: 3
labels:
- feat-example-site
deps:
- blocked-by:rookery-all-packages-example-site-463f348c
closed: true
closed-at: 2026-12-18T10:37:15+01:00
---
## Goal

Compile the all-packages example at `example/` in CI. `example/` is a rheo
project at the repo root that imports all nine `@rookery` packages. It has a
`Justfile` whose `build` recipe runs `rheo compile . --html`. It resolves
`@rookery` through `[packages.rookery] path = ".."` in `example/rheo.toml`.
The bird that creates it is this bird's dependency. Once it has landed,
`example/Justfile` and `example/rheo.toml` exist in the tree.

Touches: .tangled/workflows/check.yml

## Where

The CI workflow is `.tangled/workflows/check.yml`. Its last step builds
pinboard:

```
rg -n -F 'name: pinboard build, unit suite and rheo demo' .tangled/workflows
```

At filing this hit once, at line 406 of `check.yml`, in the step list under
`steps:`. The new step goes directly AFTER that step's `command:` block, at
the end of the file.

By the time this step runs, earlier steps have already done everything the
example needs:
- installed rheo 0.6.3 (the step named
  `Install rheo 0.6.3 (the floor the demo projects need)`);
- resolved the `@rookery` namespace (the step named
  `Resolve the @rookery namespace from this checkout`);
- installed `@rheo/rehydrate`;
- built `dist/` for search, todos, slipshow and pinboard in their own steps.

So the new step only compiles.

## Steps

1. Open `.tangled/workflows/check.yml` and read the pinboard step and the two
   steps above it, to match their indentation and shape exactly.
2. Append this step after the pinboard step. The comment line follows the
   style of the comments on the other steps:

   ```yaml
     # Every package together, in one project: the example a reader copies.
     - name: all-packages example compiles
       command: |
         set -euo pipefail
         . ./.ci-env
         export PATH="$PWD/typst-x86_64-unknown-linux-musl:$PWD/rheo-bin:$PATH"
         cd example && just build
   ```

   Match the existing indentation, not necessarily the indentation shown here.
3. If `example/rheo.toml` declares a `version` above `0.6.3`, stop and report
   it. Do not raise the rheo pin in CI.

## Non-goals

- Do NOT change any other step, the rheo or Typst pins, or their digests.
- Do NOT edit anything under `example/` or any package.
- Do NOT add HTML assertions. Compiling is the check for now.

## VERIFY

1. `python3 -c "import yaml,sys; d=yaml.safe_load(open('.tangled/workflows/check.yml')); n=[s['name'] for s in d['steps']]; print(n[-1]); assert n[-1]=='all-packages example compiles'"`
   prints the new step name. If PyYAML is unavailable, check instead with
   `rg -n -F 'name: all-packages example compiles' .tangled/workflows/check.yml`,
   which should give one hit after the pinboard step's line.
2. Run the step locally from the repo root. First build the four JS packages:
   `for p in search todos slipshow pinboard; do (cd $p/0.2.0 && just build) || exit 1; done`.
   Then run `cd example && just build`, which exits 0.