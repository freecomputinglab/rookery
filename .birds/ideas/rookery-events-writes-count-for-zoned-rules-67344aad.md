---
id: rookery-events-writes-count-for-zoned-rules-67344aad
short-id: '673'
title: Events writes count for zoned rules
created-at: 2026-12-24T16:17:46+01:00
priority: 3
labels:
- feat-feeds-calendar-fixes
deps: []
closed: true
closed-at: 2026-12-24T16:19:54+01:00
---
## Goal

`@rookery/events` writes a recurring object that has a time zone with a `count` instead of a local `until`, so `@rheo/feeds` can lower it to valid iCalendar.

Why: JSCalendar (RFC 8984) gives `until` as a local date-time in the object's `timeZone`. iCalendar (RFC 5545 §3.3.10) requires `UNTIL` to be UTC whenever `DTSTART` carries a `TZID`. Neither rookery nor `@rheo/feeds` has a time-zone database, so a local `until` in an arbitrary IANA zone (e.g. `Europe/Lisbon`) cannot be converted. `@rheo/feeds` 0.1.3 will therefore fail the build on a zoned rule with a local `until` (it converts `UTC`-like zones and the fixed `Etc/GMT±N` zones itself, so rookery's `AoE` → `Etc/GMT+12` mapping is fine either way). Rookery already has a recurrence expander, so it can count the occurrences exactly: counting wall-clock occurrences from `start` to a wall-clock `until` does not depend on the zone's offset.

Rule: in a JSCalendar object rookery builds, when the object has a `timeZone` that is NOT `Etc/GMT±N` or UTC-like (`UTC`, `Etc/UTC`, `Etc/UCT`, `UCT`, `Etc/GMT`, `GMT`, `Etc/Zulu`, `Zulu`), each recurrence rule carrying `until` is rewritten to carry `count` instead, where `count` is the number of occurrences that rule generates from the object's `start` up to and including `until`. Objects without a `timeZone`, or with one of the excepted zones, keep `until` unchanged (feeds handles those). Simpler alternative if the exception list proves awkward: rewrite for every zoned object — still correct; state which you chose.

Paths are relative to the rookery project root. Read the rookery `CLAUDE.md` first (version policy: 0.x semver; a released version directory is never edited — `@rookery/events` 0.1.0 returned 404 from `https://releases.ohrg.org/tangled/fcl.ohrg.org/rookery/events-0.1.0/events-0.1.0.tar.gz` at filing, i.e. unreleased, so edit `events/0.1.0` in place; if it has since been released, cut a new version with the root `Justfile`'s `bump PKG OLD NEW` recipe instead and report).

## Facts (anchors run at filing)

- `rg -n '#let jscal-rule\(repeat\)' events` — one hit, `events/0.1.0/src/standard.typ` ~line 38. It builds one rule dictionary; `if "until" in r { out.insert("until", _until(r.until)) }` (~line 45). `_until` (~line 32) turns a bare date into `YYYY-MM-DDT23:59:59`. `jscal-rule` knows neither `start` nor the zone, so the rewrite cannot live there.
- `rg -n 'let tz = core.jscal-zone\(zone\)' events` — two hits in `standard.typ`: ~line 75 inside `#let jscal-event(` (which receives `start`, `zone`, `rules: ()` and does `if rules.len() > 0 { out.insert("recurrenceRules", rules) }`) and ~line 105 inside `#let jscal-task(`. Only `jscal-event` attaches rules (`occur.typ`'s `_task` rejects `recurrenceRules` on a Task), so the rewrite belongs in `jscal-event`, after `out` has `start` and `timeZone`.
- `rg -n '#let occurrences\(obj, from: none, to: none\)' events` — `events/0.1.0/src/occur.typ` ~line 202: takes a JSCalendar object and inclusive `datetime` bounds, returns instances sorted by start. The walk is `#let _expand(uid, r, start, first, last)` (~line 109), which honours `until`/`count` and counts `start` itself as the first occurrence. Check `occur.typ`'s imports before importing it from `standard.typ`: if `occur.typ` imports `standard.typ`, an import the other way is cyclic — then do the rewrite in the caller of `jscal-event` instead (`event-to-jscalendar`, ~line 150 of `standard.typ`, builds `rules: if "repeat" in e { (jscal-rule(e.repeat),) }`) or in a new small module both can import.
- Counting one rule: call `occurrences` on a copy of the built event with `recurrenceRules` set to just that rule and `recurrenceOverrides` removed (RFC 5545 `COUNT` counts generated instances before exclusions, so excluded dates must still count), `from:` the start, `to:` the rule's `until` parsed to a datetime. `count` = the returned length. Remove `until` from the rule and insert `count`.
- `courses/0.1.0/src/standard.typ` ~line 79 calls `@rookery/events:0.1.0`'s `jscal-rule` (import at ~line 13), and builds events through events' constructors, so this change reaches courses.
- Tests that assert a rule's `until` and will change only if their objects are zoned: `events/0.1.0/test/units.typ` ~line 126 (`until: "2027-12-10T23:59:59"`), `events/0.1.0/test/occur.typ` ~line 30, `courses/0.1.0/test/units.typ` lines ~105, 142, 155, 174 (one of these files asserts `"timeZone" not in m`, i.e. unzoned, so most should be unaffected). Run the tests and fix only what breaks for the reason above.
- Test commands: `cd events/0.1.0 && just test` (compiles `test/units.typ`, `test/occur.typ`, etc.); `cd courses/0.1.0 && just test`.

## Steps

1. Decide the rewrite site per the import check in Facts.
2. Implement the rule in Goal for `Event` objects with rules.
3. Add a unit test in `events/0.1.0/test/units.typ`: an event with `zone: "Europe/Lisbon"`, a weekly repeat on Mondays from 2027-03-01 18:00 with `until` 2027-06-28 produces a rule with `count: 18` and no `until` (verify the number by counting Mondays 2027-03-01..2027-06-28 inclusive — that is 18; adjust if your fixture differs and say how you counted). Add one asserting an unzoned event keeps `until`.
4. Note the behaviour in `events/0.1.0`'s readme where it describes the JSCalendar output (search `rg -n 'recurrenceRules\|until' events/0.1.0/readme.md`).

## Non-goals

- Do not add a time-zone database or offsets for IANA zones.
- Do not change how occurrences are expanded or rendered in rookery's own views.
- Do not touch `@rheo/feeds` (it lives in another repository).

Touches: events/0.1.0/src/standard.typ, events/0.1.0/test/units.typ, events/0.1.0/readme.md

## Verify

1. `cd events/0.1.0 && just test` succeeds.
2. `cd courses/0.1.0 && just test` succeeds.