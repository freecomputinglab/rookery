---
id: rookery-site-on-rheo-0-7-0-3eded111
short-id: 3e
title: site on rheo 0.7.0
created-at: 2026-12-11T11:36:40+01:00
priority: 3
labels:
- site-0-2-0
deps:
- blocked-by:rookery-release-0-2-0-02e6d741
closed: true
closed-at: 2026-12-12T12:47:42+01:00
---
# Builds rookery's docs site with rheo 0.7.0

`site/` (in `/home/lox/code/_tangled/fcl.ohrg.org/rookery`) pins rheo 0.6.4 in `site/rheo.toml`, and `site/build.sh`
downloads that binary from GitHub releases. The site's install docs assume rheo 0.7.0, which serves its binaries
from releases.ohrg.org.

## Goal

The site declares and builds with rheo 0.7.0, downloaded from releases.ohrg.org.

## Before this

rheo 0.7.0 must be released. `curl -sI https://releases.ohrg.org/tangled/fcl.ohrg.org/rheo/v0.7.0/rheo-x86_64-unknown-linux-gnu.zip`
should answer 200, and the local `rheo --version` should say 0.7.0 or newer. If either fails, stop and report. This
bird depends on "release 0.2.0" (`rookery-release-0-2-0-02e6d741`), which itself waits on rheo 0.7.0.

## Steps

1. `site/rheo.toml`: change `version = "0.6.4"` (anchor `version = "0.6.4"`, line 1) to `version = "0.7.0"`.
2. `site/build.sh`, the "Download rheo binary" block (anchor `releases/download/${RHEO_VERSION}`): replace the
   GitHub URL with `https://releases.ohrg.org/tangled/fcl.ohrg.org/rheo/${RHEO_VERSION}/rheo-x86_64-unknown-linux-gnu.zip`.
   `RHEO_VERSION` is already `v` plus the `rheo.toml` version, so it becomes `v0.7.0`. Leave the rest of the
   script unchanged.
3. Run `cd site && rheo migrate` and see whether rheo 0.7.0 asks for any other `rheo.toml` change. Apply only what
   it reports for `site/rheo.toml`.

## Not this bird

Anything else in `site/`, and the package demos' own `rheo.toml` files (some still declare 0.6.2 and warn about it).

## Verify

```sh
rg -n -F 'version = "0.7.0"' site/rheo.toml                 # one hit
rg -n -F 'github.com/freecomputinglab/rheo' site/build.sh   # no hits
cd site && rm -rf build && bash build.sh                    # ends "Build completed successfully"
```

Touches: site/rheo.toml, site/build.sh