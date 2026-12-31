---
id: rookery-git-ref-consumers-need-a-flat-aware-rheo-39f00c42
short-id: '39'
title: Git-ref consumers need a flat-aware rheo
created-at: 2026-12-27T16:23:08+01:00
priority: 1
labels:
- refactor-flat-packages
- austringer
deps: []
closed: true
closed-at: 2026-12-31T15:45:20+01:00
---
A project outside this repo that reads `@rookery` straight from a git ref (`[packages.rookery]` with `subdir = "packages"` in its `rheo.toml`) resolves `packages/<name>/<version>/` through rheo. Once `packages/` is flat (`packages/<name>/`), rheo 0.7.1 cannot read it; in-repo projects avoid this by reading the generated `.namespace/rookery` view, but a git-ref consumer gets the raw tree. The rheo changes that resolve flat dirs (rheo birds `rh-resolve-flat-package-dirs-05e43a95` and `rh-flat-dirs-in-the-package-path-view-8ecd36a5`) are retired on top of rheo v0.7.1 and ship with rheo's next release (rheo bird e8). Release consumers (`releases = "fcl.ohrg.org/rookery"`) are unaffected.

## Open decision

When rheo next releases: whether to raise CI's rheo pin and the in-repo `version =` floors to it, and whether to say in the readme/CLAUDE.md that git-ref consumers need that rheo. Until then a git-ref consumer pins a revision from before the flatten, or uses releases.

**Done when.** rheo has released flat-dir resolution and this repo says which rheo a git-ref consumer needs.