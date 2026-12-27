---
id: rookery-warn-that-the-pass-cost-profile-s-c223df5d
short-id: c22
title: Warn that the pass-cost profile's shares don't predict savings
created-at: 2026-12-27T12:20:05+01:00
priority: 2
labels:
- austringer
- docs
deps: []
closed: true
closed-at: 2026-12-27T12:20:44+01:00
---
`docs/spikes/pass-cost-profile.md` ranks the cost centres of the waterline cold build by share of summed self time per pass. Its verdict (lines 1–15) says core's recursive content walks "take most of the build's time". The later spike `docs/spikes/waterline-compile.md` prototyped fixes for those cost centres and measured wall time. It found that the `_outbound` walks (12% of pass 1) and `_promote-cites` (16.9% of pass 2) were worth about 0s of wall time once removed or narrowed. The reason is that Typst memoises closure calls and the shares are summed over 33 threads. Only the `_number-footnotes` hoist, the `todos()` tagged query and the `_is-vertebra` set lookup gave measurable savings.

A reader who takes the first spike's ranking as a to-do list would start with walks that save nothing.

Touches: docs/spikes/pass-cost-profile.md

Steps:
1. Read `docs/spikes/waterline-compile.md` from the flight. Its "Tried and rejected" material and its ranked speed-ups are the source for the note. Don't edit that file.
2. Directly under the `**Verdict:**` paragraph of `docs/spikes/pass-cost-profile.md`, add a short paragraph that starts with `**Read with:**`. It should say:
   - self-time share does not predict wall-time savings here, because Typst memoises closure calls and the shares are summed thread time;
   - `waterline-compile.md` measured fixes for these cost centres;
   - the walks and `_promote-cites` saved about nothing;
   - the gains came from the footnote hoist, the tagged `todos()` query and the `_is-vertebra` lookup.
   Link the file as `waterline-compile.md`, using the same link form the doc already uses for sibling spikes if it has one (`rg -n '\.md' docs/spikes/pass-cost-profile.md`).
3. Use at most four sentences, in the doc's plain declarative register. Don't change the existing verdict text or any numbers.

VERIFY:
- `rg -n 'Read with' docs/spikes/pass-cost-profile.md` shows exactly one hit, near the top.
- `jj diff --stat` in the flight lists only `docs/spikes/pass-cost-profile.md`.