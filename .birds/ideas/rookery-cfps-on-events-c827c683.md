---
id: rookery-cfps-on-events-c827c683
short-id: c82
title: Cfps on events
created-at: 2026-12-24T09:52:22+01:00
priority: 1
labels:
- feat-events
- human
deps:
- blocked-by:rookery-events-package-and-kind-7b2b02cb
- blocked-by:rookery-cfps-kinds-f19db50e
closed: true
closed-at: 2026-12-24T12:33:20+01:00
---
A cfp records its deadline but has nowhere to say which event it calls for: the conference's three days in Lisbon, or the start of a post. Its JSCalendar `Task` (from the bird "Cfps kinds") therefore stands alone, and the agenda cannot show a call next to the event it leads to.

## Solution

`#cfp` takes `event:`, a reference to an `#event` note (a label, a bare name or an `idea:` id, normalized as `venue:` is). It is stored as a valued tag `cfp-event` holding the event note's name. `cfp-to-jscalendar` adds `relatedTo: {<event uid>: {"@type": "Relation"}}`, with no `relation` set, which RFC 8984 reads as an unspecified relationship. When the event note exists, the opportunity table gains a "Held" row, drawn as a reference to it so its title resolves and the event earns a backlink.

The called-for event is its own note rather than event arguments on the cfp. A conference is often called for several times (papers, workshops, a doctoral consortium), so all those cfps can name one event, and the event exports as an `Event` of its own instead of being folded into a Task that has no place for it.

## Method

- **No second deadline.** The deadline stays timeline's `deadline:`. `cfp-to-jscalendar` reads it through `todo-to-jscalendar`, and `close-on` and `cfp-state` are untouched.
- **The deadline's zone** (Anywhere-on-Earth calls) comes from timeline's `zone:` (the bird "Timeline stages carry a zone"), not from this bird.
- **`#venue` stays dateless.** A conference series is not a recurrence anyone can write a rule for, and a venue's rounds are already its cfps.
- **Where.** `cfps/0.2.2/src/cfp.typ` (the `cfp(` parameter list inside `#let cfps(kinds: (:))`, near `#let APPLY-KEY`), the converter from "Cfps kinds", `schema.json`'s `$defs/cfp` (add `cfp-event`, a string). `cfps/0.2.2` has no release tag (only `cfps-0.2.0` does), so edit in place. A cfp without `event:` renders and exports exactly as before.
- **Watch the name clash.** `cfp` already has a parameter called `kind`, the venue kind.
- **Decided: no `events` import.** `cfps` does not import `@rookery/events`. The "Held" row is a reference to the event note, so it shows the event's title (and earns the backlink); it does not read or show the event's dates. `cfp-event` is a plain tag and the Relation needs only the name.
- **Done when.** `cd cfps/0.2.2 && just test` passes, with a unit asserting the `cfp-event` tag and the `relatedTo` key, and a view check that the "Held" row links to the event note.

The operator confirmed this bird for an agent and asked that open choices follow the decisions already recorded this session (floating times; meetings fold into events with `on:` as start and `with:` as `who`; cfps does not import events; undated weeks are dropped).
