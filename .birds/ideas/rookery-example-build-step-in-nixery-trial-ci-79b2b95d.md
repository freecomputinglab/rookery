---
id: rookery-example-build-step-in-nixery-trial-ci-79b2b95d
short-id: '79'
title: Example build step in nixery trial CI
created-at: 2026-12-18T10:37:40+01:00
priority: 2
labels:
- feat-example-site
- austringer
deps: []
closed: true
closed-at: 2026-12-18T10:37:59+01:00
---
## Problem

`.tangled/workflows/check-nixery.yml` is a trial copy of `.tangled/workflows/check.yml` that runs on the nixery engine. Its header says it keeps "Same step names, so the two runs compare one to one". `check.yml` now ends with a step named `all-packages example compiles`, which builds the repo-root `example/` rheo project. `check-nixery.yml` has no such step, so the two workflows no longer match step for step.

## Where

- The step to copy is in `check.yml`. Find it with `rg -n -F 'name: all-packages example compiles' .tangled/workflows` (one hit, in `check.yml`, around line 414). It is the last step and looks like this:

  ```yaml
  # Every package together, in one project: the example a reader copies.
  - name: all-packages example compiles
    command: |
      set -euo pipefail
      . ./.ci-env
      export PATH="$PWD/typst-x86_64-unknown-linux-musl:$PWD/rheo-bin:$PATH"
      cd example && just build
  ```

- The insertion point is in `check-nixery.yml`, after its last step. Find that step with `rg -n -F 'name: pinboard build, unit suite and rheo demo' .tangled/workflows/check-nixery.yml` (one hit, around line 465). Its `command:` block ends with the line `cd "$PINBOARD_DIR" && just build && just test-js && just check`.

## Steps

1. In `check-nixery.yml`, right after the pinboard step's last line, add one blank line and then this block, indented the same as the pinboard step:

   ```yaml
   # Every package together, in one project: the example a reader copies.
   - name: all-packages example compiles
     command: |
       set -euo pipefail
       [ -e /usr/bin/env ] || { mkdir -p /usr/bin; ln -s "$(command -v env)" /usr/bin/env; }
       . ./.ci-env
       export PATH="$PWD/typst-x86_64-unknown-linux-musl:$PWD/rheo-bin:$PATH"
       cd example && just build
   ```

   The `/usr/bin/env` line is the only difference from `check.yml`. Every nixery step carries it, because each container may start fresh and `just` recipes use `#!/usr/bin/env bash`. See the pinboard step just above.

2. Change nothing else.

## Non-goals

- Do not edit `check.yml`, `example/`, or any other step.
- Do not push, and do not trigger CI.

## VERIFY

From the flight root:

```bash
rg -c -F 'name: all-packages example compiles' .tangled/workflows/check-nixery.yml   # prints 1
rg -n -F 'name: ' .tangled/workflows/check-nixery.yml | tail -2                       # pinboard step, then the new step
python3 -c "import yaml,sys; yaml.safe_load(open('.tangled/workflows/check-nixery.yml'))" 2>/dev/null && echo yaml-ok || echo "no pyyaml; skip"
```

If PyYAML is missing, check by eye that the new block's indentation matches the pinboard step exactly.

Touches: .tangled/workflows/check-nixery.yml