---
id: rookery-backgrounds-check-accepts-file-images-d309e825
short-id: d30
title: Backgrounds check accepts file images
created-at: 2026-12-18T10:59:09+01:00
priority: 2
labels:
- austringer
deps:
- blocked-by:rookery-cut-0-2-1-for-the-rehydrate-fixes-8c6d1ed8
closed: true
closed-at: 2026-12-18T11:00:52+01:00
---
## Problem

`slipshow/0.2.1/examples/backgrounds/check.sh` fails under rheo 0.7.0, which `site/` already uses. It passes under rheo 0.6.3, the version CI installs. The difference is in how images are emitted:

- **rheo 0.6.x** inlines images as `data:image/png;base64,...` and `data:image/jpeg;base64,...` URIs.
- **rheo 0.7.0** copies them out as files and links them with an `<img src>` that is relative to the page's depth. Measured: `build/html/content/pattern.png` and `content/texture.jpg` exist. `fullscreen.html` has `<div class="slip-bg"><img src="content/pattern.png" ...>`, and `nested/deep.html` has `<img src="../content/pattern.png" ...>`. Both resolve to the same file, so depth is handled correctly.

The script's section 4 (`grep -rq 'data:image/png;base64,'` and the JPEG twin) and section 5 (the Python block that pulls `data:image/png;base64,...` out of `fullscreen.html` and `nested/deep.html` and compares them) hard-require data URIs. Under 0.7.0 they print:

```
FAIL: no PNG data: URI anywhere in build/html
FAIL: no JPEG data: URI anywhere in build/html
FAIL: fullscreen.html carries no PNG data: URI
```

That failure stops `just examples` before `examples/dag` builds, and the slipshow browser deck suite reads `examples/dag`.

This bird edits the `0.2.1` copy only. `0.2.0` is released.

## Where

`rg -n -F 'no PNG data: URI anywhere' slipshow` gives one hit in `slipshow/0.2.1/examples/backgrounds/check.sh`, section 4 (around line 60). Section 5 is the block under the comment `# 5. THE DEPTH ASSERTION`.

## Steps

1. **Section 4.** Accept either form for each format. A format passes if `build/html` contains its data URI, OR if some built `.html` has an `<img src="...">` ending in that extension (`.png` or `.jpg`/`.jpeg`) whose path, resolved against that HTML file's directory, is an existing file. Keep the existing `url(` check exactly as it is.
2. **Section 5.** Keep the data-URI comparison when both pages carry one. Otherwise, take the first `slip-bg` `<img src>` ending in `.png` from `fullscreen.html` and from `nested/deep.html`, resolve each against its own page's directory, and assert that both exist and are the same file (`os.path.samefile`). On failure, print a `FAIL:` line naming the page.
3. Rewrite the comments above sections 4 and 5 in present tense: an image reaches the markup either inlined as a data URI or as a depth-relative file reference, and the depth assertion checks that both pages reach the same bytes. Follow `CLAUDE.md`'s comment rules: present tense, no history, and do not name rheo versions.
4. Change nothing else in the script.

## Non-goals

- Do not change `rheo.toml`, the content, or any other example.
- Do not touch `slipshow/0.2.0/`.

## VERIFY

From the flight root, with local rheo 0.7.0 (`direnv exec /home/lox/code/_tangled/fcl.ohrg.org/rookery <cmd>` if needed):

```bash
cd slipshow/0.2.1
rheo compile examples/backgrounds && examples/backgrounds/check.sh    # passes
just examples                                                          # every example passes, dag included
rm -rf examples/*/build
```

Touches: slipshow/0.2.1/examples/backgrounds/check.sh