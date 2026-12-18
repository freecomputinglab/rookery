---
id: rookery-correct-url-message-in-backgrounds-check-92609acd
short-id: '926'
title: Correct url( message in backgrounds check
created-at: 2026-12-18T11:08:41+01:00
priority: 2
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-18T11:19:18+01:00
---
## Problem

`slipshow/0.2.1/examples/backgrounds/check.sh` now accepts an image that reaches the markup in either of two ways: inlined as a `data:` URI, or as an `<img src>` naming an existing file. Its section-4 comment already says so. But the failure message of the `url(` check still says only `data:` is allowed. Find it with `rg -n -F 'found a literal url( in the built HTML' slipshow/0.2.1` (one hit, ~line 80):

```
note "found a literal url( in the built HTML — an image background must be a data: URI"
```

`slipshow/0.2.1` is not released yet, so this edit belongs there.

## Steps

1. Change that message to exactly:
   `note "found a literal url( in the built HTML — an image background is a data: URI or an <img src>, never a CSS url(..)"`
2. Change nothing else.

## VERIFY

```bash
(cd slipshow/0.2.1 && rheo compile examples/backgrounds && examples/backgrounds/check.sh); rm -rf slipshow/0.2.1/examples/backgrounds/build
rg -n -F 'never a CSS url' slipshow/0.2.1/examples/backgrounds/check.sh    # one hit
```

Touches: slipshow/0.2.1/examples/backgrounds/check.sh