---
id: rookery-decide-on-waterline-in-package-comments-73f26d3b
short-id: '73'
title: Decide on waterline in package comments
created-at: 2026-12-18T11:08:41+01:00
priority: 2
labels:
- human
- austringer
deps: []
closed: true
closed-at: 2026-12-18T11:36:39+01:00
---
## Problem

Five comments in package source name the operator's personal site, "waterline". These files ship in every release tarball, and the CSS and JS are copied into every built site that uses the package:

- `core/0.2.0/src/state.typ` ~709: `convergence on the real waterline build, not placement`
- `core/0.2.0/src/state.typ` ~878: `(327 on waterline)`, a count of titleless notes used to justify a cost.
- `core/0.2.0/src/core.css` ~1341: `MEASURED on waterline's ohrg.org index`, a 485px-viewport overflow measurement.
- `core/0.2.0/src/idea.typ` ~524: `on the real waterline build (1767`, the page count where a convergence failure reproduces.
- `search/0.2.1/src/search.css` ~711: `(waterline's 0.14 water gives its 0.07)`, a colour-mix example.

Each one is a measurement that justifies a constant, which `CLAUDE.md`'s comment style explicitly keeps ("Keep the measurement, drop the lab notebook"). So these comments follow the rules as written. The only question is whether a public package should name the site it was measured on. Demos, tests and `docs/` also mention waterline, but none of those ship.

## Decide

1. **Keep as is.** It is a public site, and the name tells a maintainer where to re-measure.
2. **Neutralise.** Replace the name with a description and keep the numbers: "a 1767-page site", "a large index at a 485px viewport", "a site whose hover fill is 0.14". Then `core` needs a 0.2.1 cut (`just bump core 0.2.0 0.2.1`). That cascades to every package, because all of them import core. Best folded into the next release, not cut for this alone. `search/0.2.1` is not released yet, so its line can change in place before you tag it.

## Then

For option 2, file or do the edit together with the next core release. If the search line is to change, change it before pushing `search-0.2.1`.

## Done when

The decision is recorded in this bird's `## Decision` section, and any edit it calls for is either landed or filed.

## Decision

Neutralise. Shipped package source names no site: keep each number, describe the site instead. `search/0.2.1/src/search.css` changes in this bird. The four `core` lines wait for core's next cut, in the bird "Drop site name from core comments".