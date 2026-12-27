---
id: rookery-run-ci-on-rheo-0-7-1-e69163b0
short-id: e691
title: Run CI on rheo 0.7.1
created-at: 2026-12-27T10:40:21+01:00
priority: 2
labels:
- ci-rheo-071
deps: []
closed: true
closed-at: 2026-12-27T10:53:25+01:00
---
Runs CI on rheo 0.7.1 instead of 0.7.0. Both CI workflows download a pinned rheo release and check its sha256; the pin is 0.7.0 and the local toolchain is already 0.7.1.

## Steps

The same edit is made in BOTH `.tangled/workflows/check.yml` and `.tangled/workflows/check-nixery.yml`. Find the step in each with:

```
rg -n 'Install rheo 0.7.0' .tangled/workflows
```

(one hit per file, the step named `Install rheo 0.7.0 (the floor the demo projects need)`; around line 114 in check.yml and 152 in check-nixery.yml as of filing). Inside that step:

1. Change the step name to `Install rheo 0.7.1 (the floor the demo projects need)`.
2. Change the download URL from `.../rheo/v0.7.0/rheo-x86_64-unknown-linux-gnu.zip` to `.../rheo/v0.7.1/rheo-x86_64-unknown-linux-gnu.zip`.
3. Replace the `sha256="e9e10ce5..."` value with the v0.7.1 digest, which was computed at filing time by downloading that URL and hashing it:
   `2220629513fcc448265e581b8e39c4723990dfea8df30306ad57b9d5fc05058b`
   You may re-check it with `curl -fsSL https://releases.ohrg.org/tangled/fcl.ohrg.org/rheo/v0.7.1/rheo-x86_64-unknown-linux-gnu.zip | sha256sum`; if it differs, stop and report — do not guess.
4. Change the comment `# Digest of the v0.7.0 rheo-...` to say v0.7.1, and the trailing `# must print: rheo 0.7.0` to `rheo 0.7.1`.

The long comment block ABOVE the step (it explains each rheo feature's floor version and ends "from 0.7.0: so the version installed here is set by the demos' floor") stays as it is: 0.7.0 is still the floor the demos need, and 0.7.1 sits above it.

## Non-goals

- Do NOT edit any `rheo.toml` `version = "..."` line anywhere. rheo 0.7.1 warns that `rheo.toml version 0.7.0 does not match`, but that is a warning, not a failure, and bumping 33 manifests is a separate change.
- Do not touch the Typst install step, the pnpm step, or any other step.

## VERIFY

1. `rg -n 'v0\.7\.0|rheo 0\.7\.0' .tangled/workflows` prints nothing except lines in the explanatory comment block above the install step (the "from 0.7.0" sentence).
2. `rg -c '2220629513fcc448265e581b8e39c4723990dfea8df30306ad57b9d5fc05058b' .tangled/workflows` shows one hit in each of the two files.
3. `just check-versions` still passes from the repo root.

Touches: .tangled/workflows/check.yml, .tangled/workflows/check-nixery.yml