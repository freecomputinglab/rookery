---
id: rookery-rfd-example-stops-tracking-python-e2992b34
short-id: e2
title: RFD example stops tracking Python bytecode
created-at: 2026-12-26T23:25:53+01:00
priority: 1
labels:
- austringer
- silos
deps: []
closed: true
closed-at: 2026-12-26T23:26:15+01:00
---
## Goal

`example-rfd/scripts/__pycache__/import.cpython-314.pyc` is committed (`jj file list | rg pycache` gives that one hit), so every `just import` modifies a tracked file. Ignore `__pycache__/` and stop tracking the file.

Touches: example-rfd/.gitignore, example-rfd/scripts/__pycache__/import.cpython-314.pyc

## Steps

1. Add a line `__pycache__/` to `example-rfd/.gitignore`.
2. Run `jj file untrack example-rfd/scripts/__pycache__/import.cpython-314.pyc` (check `jj file untrack --help` first). The file must already match an ignore rule for this to work, so do step 1 first.
3. Run `python3 example-rfd/scripts/import.py --help 2>/dev/null || true` (or any import of the module, which regenerates the `.pyc`), then confirm `jj status` does not list the `.pyc`.

## Done when

`jj file list | rg pycache` prints nothing, and `jj status` shows only `example-rfd/.gitignore` modified plus the `.pyc` removed.