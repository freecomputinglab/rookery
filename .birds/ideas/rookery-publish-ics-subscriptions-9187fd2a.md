---
id: rookery-publish-ics-subscriptions-9187fd2a
short-id: '918'
title: Publish ics subscriptions
created-at: 2026-12-24T09:52:22+01:00
priority: 1
labels:
- feat-idea-kinds
- human
deps:
- blocked-by:rookery-jscalendar-to-icalendar-text-0af204e4
- blocked-by:rookery-export-ideas-json-asset-16fd5881
closed: false
---
A todo, cfp or meeting can be converted to JSCalendar, and core can lower JSCalendar to iCalendar text (`jscalendar-ics`). Even so, nothing publishes a `.ics` file a calendar application could subscribe to. Atom covers "something new was written". A calendar subscription covers "something is due or happening". For dated kinds, the calendar is the subscription people actually want.

## Solution

A rheo build of a rookery project can opt in to writing one `.ics` file per configured selection, for example `calendars/todos.ics` for every todo with a deadline and `calendars/meetings.ics` for meetings. Each is built from `jscalendar-ics(events(kind: K, as: "standard"), stamp: ..)`. A project names them once, the way it names Atom feeds through `@rheo/feeds`'s `configure(feeds: ..)`.

## Method and context

- File output during a build goes through rheo's `asset(path, bytes)` builtin, which is available in `.marrow.typ`. Prior art is `search/0.2.2/.marrow.typ`'s `asset(_index-asset-path, ..)`. The bird "Static JSON API export" (short id `16`) designs the same mechanism for JSON files under `rookery/api/` (an opt-in on `#let rookery(` that reaches `.marrow.typ` through a `state`). Reuse its option shape rather than inventing a second one; that is why this bird waits for it.
- Decide where the option lives: on `#rookery(..)` in core (beside `syndicate:`), or in a project's own `.marrow.typ`.
- Decide what `stamp:` (DTSTAMP) is. Typst has no clock: either the project passes a build date, or core uses `sys.inputs` if rheo provides one (check rheo core's `docs/contract.md`).
- Decide whether courses join once `@rookery/events` exists (see the birds labelled `feat-events`).
- `@rheo/feeds` lives in another repository. If the right home for calendar configuration is feeds itself, file that there instead and close this as a pointer.